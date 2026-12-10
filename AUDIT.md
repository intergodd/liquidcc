# Технический аудит проекта LiquidCC

Дата аудита: 10 декабря 2026  
Целевая конфигурация: iPhone 11 (A13 Bionic, `arm64e`), iOS 18.0, Dopamine (rootless, `/var/jb`), Sileo, хост-разработка на Arch Linux, итоговый формат — `.deb` (`iphoneos-arm64`).

---

## 1. Какие компоненты уже реализованы

В репозитории `LiquidCC` на текущий момент присутствуют три независимых слоя:

1. **WebGL2-прототип (`prototype/`)**:
   - `prototype/index.html`, `prototype/style.css`, `prototype/app.js`, `prototype/glass.js`.
   - Автономный браузерный стенд раскладки Пункта управления (414 × 896 pt, 18 поверхностей) с SDF-геометрией скруглённых прямоугольников, преломлением по кромке, Френелем, бликами, режимом сравнения с обычным blur и синтетической текстурой фона.
   - Оптические формулы адаптированы из `Liquid (Gl)ass` (CC BY-NC 4.0, см. `docs/LiquidAss.md`).
   - Это **только визуальный стенд**, не связанный с системным Пунктом управления iOS.

2. **Нативное демо-приложение (`Engine/`, `Demo/`, `Performance/`, корневой `Makefile`, `control`)**:
   - `Performance/Profile.h` — политика бюджетов `LCEco` / `LCBalanced` / `LCUltra` с автоматическим понижением до `LCEco` при Low Power Mode, `thermalState >= Serious` или memory warning.
   - `Engine/GlassView.h`, `Engine/GlassView.m` — обёртка над публичным `UIVisualEffectView` + `CAGradientLayer` + `CAShapeLayer`, учитывает `Reduce Transparency` и `Increase Contrast`.
   - `Engine/GlassRenderer.h`, `Engine/GlassRenderer.m` — однопроходный рендерер на `MetalKit` (`MTKView`, `paused = YES`, `enableSetNeedsDisplay = YES`), компилирует `Engine/Resources/GlassShaders.metal` в рантайме через `newLibraryWithSource:options:error:`, принимает внешнюю `id<MTLTexture>` без захвата экрана.
   - `Engine/TextureManager.h`, `Engine/TextureManager.m` — генерирует исключительно синтетический калибровочный фон в памяти.
   - `Demo/main.m` — отдельное тестовое UIKit-приложение (`local.liquidcc.demo`, `ARCHS = arm64`). Не содержит хуков SpringBoard или ControlCenterUI.

3. **Экспериментальная нативная правка (`Native/`)**:
   - `Native/LiquidCC.patch` — патч поверх закреплённой ревизии `winaviation-tweaks/liquidass` (`3656bb1d3f09d3e1ed7ea5132ddf04a270934ea8`), модифицирующий `Shared/LGGlassKit.x`.
   - `Native/build-sileo.sh` — скрипт подготовки исходников LiquidAss, применения патча, ограничения метаданных `Depends` веткой `firmware (>= 18.0), firmware (<< 18.1)`, сборки rootless DEB (`arm64 arm64e`) и верификации структуры готового пакета.

4. **Скрипты проверки и документация (`scripts/`, `tests/`, `docs/`)**:
   - `scripts/check.sh` и `tests/profile.c` — юнит-тест 40 комбинаций `LCBudgetFor`, синтаксические проверки JS/bash/plist.
   - `scripts/check-browser.sh` и `tests/browser.cjs` — headless-проверки WebGL2-стенда в Chromium.
   - `docs/VERIFICATION.md`, `docs/LiquidAss.md`, `docs/LiquidAss-LICENSE.txt`, `Native/README.md`, `Native/LICENSE.txt`.

---

## 2. Какие компоненты действительно нужны

Для переноса визуального эффекта Liquid Glass на **штатный Пункт управления iOS 18.0** с сохранением всех оригинальных модулей, кнопок, жестов, ползунков, статус-бара и режима редактирования:

**Обязательно нужны:**
- **Системный слой композитинга материала без захвата экрана** — механизм, работающий в пространстве системного композитора (`CABackdropLayer` + системный фильтр в `backboardd` / `QuartzCore`), либо корректный fallback на штатный `MTMaterialView` / публичный UIKit-материал при недоступности шейдера.
- **Минимальные и проверенные хуки `ControlCenterUI` под iOS 18.0** — подключение декоративного стеклянного слоя *под* штатным контентом модулей и ползунков без перехвата касаний (`userInteractionEnabled = NO`), без вмешательства в `accessibility`, hit-testing, long press, раскрытие модулей, многостраничность и режим редактирования.
- **Надёжный механизм отката и диагностики** — подтверждение работоспособности рендерера `backboardd` до скрытия штатного `MTMaterialView`, защита от циклов перезапуска `backboardd`, чистое отключение и удаление через Sileo.
- **Воспроизводимый macOS-пайплайн сборки** с Apple Xcode / Clang для корректной сборки `arm64e` (PAC) rootless DEB.

**Не нужны для финального твика (оставить как вспомогательные/стендовые):**
- WebGL2/HTML-макет (`prototype/`) — полезен только как референс оптики, в DEB твика не входит.
- Отдельное демо-приложение (`Demo/main.m`, `Engine/TextureManager.m`) — пригодно только для изолированного теста Metal-шейдера на устройстве, но не решает задачу интеграции в штатный Control Center.
- Редактор раскладки, собственные страницы, кнопка питания и перестройка UI из `Control26` — `Control26` создавался как бэкпорт раскладки и редактора для iOS 16; в iOS 18.0 многостраничность, свободное размещение и изменение размера модулей уже встроены в саму систему, поэтому перенос логики `Control26` приведёт к конфликтам со штатным CC iOS 18.0.

---

## 3. Как `Control26`, `LiquidAss` и `LiquidGlassKit` формируют стеклянный материал

### 3.1. `Liquid (Gl)ass` (`work/liquidass`)
Использует **двухпроцессную архитектуру** без чтения пикселей экрана из клиентского процесса:
- **Процесс `backboardd` (`LiquidAssBackboardd/Tweak.mm`, `LGSymbolResolver.mm`)**:
  - При старте `backboardd` ищет образ `QuartzCore` в памяти, динамически разрешает внутренние функции и структуры (`CAInternAtomWithCString`, `add_filter`, `stop_encoders`, таблицу фильтров, vtable фильтра `gaussianBlur`, смещение `MTLCommandBuffer` внутри `MetalContext`).
  - Регистрирует набор кастомных типов `CAFilter` из `Shared/LGHostRegistry.h` (например, `dylv.liquidglass.cc`, `dylv.liquidglass.tabbar`, а также их `.dark`, `.refresh` и `.r0..r16` варианты для динамического радиуса).
  - Перехватывает вызовы рендера и расчёта границ (`edgeInfo` / `render`) и выполняет собственный Metal-шейдер (преломление по кромке SDF, дисперсия, тинт, размытие) непосредственно над входной и выходной текстурами композитора `QuartzCore`.
  - Имеет встроенный `safe-mode`: после 3 быстрых перезапусков `backboardd` за 60 секунд автоматически отключает хуки до следующей перезагрузки.
- **Процесс `SpringBoard` / `UIKit` (`Shared/LGLiveBackdropView.m`, `Shared/LGGlassKit.x`, `Hooks/ControlCenter.x`)**:
  - `LGLiveBackdropView` использует приватный `CABackdropLayer` с флагами `layerUsesCoreImageFilters = NO`, `windowServerAware = NO`, `ignoresScreenClip = YES` и вешает на него `CAFilter` соответствующего типа (`filterWithType:`), а поверх добавляет краевой блик (`CAGradientLayer` + маска `CALayer`, опционально реагирующий на `CoreMotion`) и тонкую обводку.
  - `Hooks/ControlCenter.x` регистрирует хост `"ControlCenter"` для `MTMaterialView` внутри `CCUIContentModuleContainerView`, `CCUIContinuousSliderView`, `MRUContinuousSliderView` (исключая `SBElastic*` для Volume HUD), синхронизирует скругления и ограничивает радиус размытия полноэкранного фона `CCUIModularControlCenterOverlayViewController`.

### 3.2. `Control26` (`work/nano-tweaks/Control26` и `shared/NanoGlass.h`)
- **Собственного Metal-конвейера преломления не имеет.**
- В `shared/NanoGlass.h` функция `NGApply` проверяет в рантайме наличие класса `LGLiveBackdropView` (от установленного `LiquidAss`). Если он найден, создаётся `LGLiveBackdropView` с фильтром `"dylv.liquidglass.tabbar"`, а штатный `UIVisualEffectView` временно отключается.
- Без установленного и работающего `LiquidAss` `Control26` остаётся на обычных UIKit/CoreAnimation слоях.
- Целевая ОС `Control26` по README и `control` — iOS 15–16; его хуки перестраивают CC под стиль iOS 18/26 и не предназначены для сохранения штатного CC iOS 18.0.

### 3.3. `LiquidGlassKit` (`work/LiquidGlassKit`)
- Библиотека на **Swift 6.2+** (iOS 13–18), рассчитанная на встраивание в приложения, а не в системный SpringBoard-твик.
- Для фона использует `CABackdropLayer` + `IOSurface` (`ZeroCopyBridge.swift`) либо публичный захват корневого view (`drawHierarchy`), что противоречит требованию не захватывать содержимое экрана.
- В локальной копии `work/LiquidGlassKit` отсутствует файл `LICENSE` (указана только строка `Copyright © 2025 DnV1eX`), что не позволяет законно заимствовать код без явной лицензии автора. В `LiquidCC` код `LiquidGlassKit` не включён.

---

## 4. Какие ограничения существуют на iOS 18.0

1. **Отсутствие нативного API Liquid Glass**: `UIGlassEffect` и `_UILiquidLensView` появились только в iOS 26. На iOS 18.0 воспроизведение эффекта возможно только через сторонний рендер-конвейер (например, кастомный `CAFilter` в `backboardd`) либо приближённую стилизацию UIKit/CoreAnimation.
2. **Неподтверждённая работа шейдера `LiquidAss` на iOS 18**:
   - В `work/liquidass/changelogs/0.1.0b.md` автор прямо указал: `added ios 14 through ios 17 (havent got the shader on iOS 18 to work)`.
   - В более поздних ченджлогах (`0.1.1b`, `0.1.1-2b`) подтверждения починки iOS 18 нет.
   - Анализ `LiquidAssBackboardd/Tweak.mm` (строки 2137–2152) и `LGSymbolResolver.mm` показывает основные точки потенциального отказа на iOS 18.0:
     - сканирование инструкций AArch64 в `QuartzCore` для `CAInternAtomWithCString`, `add_filter`, `stop_encoders`, `filter_table`, `gaussian` vtable и `MetalContext` command-buffer offset может не найти паттерн на бинарнике `QuartzCore` iOS 18.0;
     - смещения полей внутренних структур захардкожены по мажорной версии ОС (`g_filterAtomOffset = 0x18`, `g_sourceTextureOffset = 0x60`, `g_destinationTextureOffset = 0x60`, `g_contextDestSurfaceOffset = 0x108` для `osv.majorVersion >= 18`) и не верифицированы на реальной сборке iOS 18.0;
     - на A13 (`arm64e`) требуется корректная работа с PAC-подписями указателей (`ptrauth_calls`, `g_useHookPath = true`).
3. **Изменения `ControlCenterUI` в iOS 18.0**:
   - В iOS 18 Control Center получил многостраничность, произвольный размер модулей (1×1, 2×1, 2×2, 4×2) и новый режим редактирования.
   - Классы, на которые опирается `Hooks/ControlCenter.x` (`CCUIContentModuleContainerView`, `CCUIContentModuleContentContainerView`, `CCUIButtonModuleView`, `CCUIContinuousSliderView`, `MRUContinuousSliderView`, `CCUIModularControlCenterOverlayViewController`, `MTMaterialView`), и их точная иерархия на конкретной сборке iOS 18.0 **ещё не подтверждены** дампом заголовков или рантайм-инспекцией с устройства.
   - Строка состояния (статус-бар) внутри Пункта управления в `Hooks/ControlCenter.x` отдельно не обрабатывается.
4. **Ограничение «без захвата экрана»**:
   - Исключает любые обходные пути вроде `UIGraphicsImageRenderer` / `drawViewHierarchyInRect:` / `ReplayKit` / `IOSurface` снимков экрана. Единственный корректный системный путь для реального преломления — композитинг в `QuartzCore` (`backboardd`).

---

## 5. Анализ корректности существующей правки `Native/LiquidCC.patch`

Патч `Native/LiquidCC.patch` (57 строк, модифицирует `Shared/LGGlassKit.x`) применяется чисто к закреплённой ревизии `3656bb1d3f09d3e1ed7ea5132ddf04a270934ea8` и корректно изолирует касания и VoiceOver (`userInteractionEnabled = NO`, `accessibilityElementsHidden = YES`).

Однако аудит кода выявил **пять существенных технических ограничений/дефектов** этой правки:

1. **Не решает проблему шейдера на iOS 18.0**:
   - Патч меняет только выбор имени фильтра в SpringBoard (`ControlCenter` → `TabBar`, т.е. `dylv.liquidglass.tabbar`), но вообще не затрагивает `LiquidAssBackboardd`. Если шейдер `backboardd` не активируется на iOS 18.0, смена профиля не даст визуального эффекта.
2. **Побочный эффект масштабирования (`wantScale = 1.0`)**:
   - В `work/liquidass/Shared/LGLiveBackdropView.m` (строки 615–621) для `LGHostIdentifierTabBar` жёстко задан `wantScale = 1.0`, тогда как для `ControlCenter` использовался динамический масштаб `LGScaleForSize(...)` (0.25–0.75 по бюджету площади `8000 pt²`).
   - В Пункте управления одновременно отображается 10–18 стеклянных модулей; принудительный `scale = 1.0` на всех модулях способен заметно увеличить нагрузку на память и GPU A13.
3. **Рассогласование настроек в `LiquidAssPrefs`**:
   - Включение/выключение остаётся на ключе `ControlCenter.Enabled`, и полноэкранный фон читает `ControlCenter.FullscreenBackdrop*`, но оптические параметры фильтра (`Blur`, `Refraction`, `Bezel`, `Tint`) читаются по `filterType` (`TabBar.*`), поэтому слайдеры раздела Control Center в настройках перестают влиять на материал модулей.
4. **Неполнота проверки fallback (`lgFilterAttached`)**:
   - В `Native/LiquidCC.patch` проверяется `!glass || !glass.lgFilterAttached || glass.layer.filters.count == 0`.
   - Если `CAFilter +filterWithType:` в SpringBoard возвращает объект для незарегистрированного или неработающего в `backboardd` фильтра, то `lgFilterAttached` всё равно становится `YES`, `layer.filters.count == 1`, а `LGInjectGlassIntoMaterialGroupType` уже выставил `mat.hidden = YES` — штатный фон окажется скрыт при пустом/прозрачном стекле.
   - Обратный случай: если `filterWithType:` вернул `nil` на старте до завершения `registerCustomFilter()` в `backboardd`, патч немедленно удаляет `glass` (`LGRemoveGlassFromMaterial`), из-за чего запланированные в `LGLiveBackdropView.m` повторы через `1.5, 3.0, 5.0, 8.0, 12.0` сек теряют `weakGlass` и не сработают до следующего `layoutSubviews`.
5. **Отсутствие изоляции пакета**:
   - `Native/build-sileo.sh` сохраняет идентификатор `dylv.liquidass` и собирает все 20+ хуков LiquidAss (`Dock`, `Keyboard`, `Spotlight`, `Alerts`, `TabBar`, `LiquidAssRWB` и т.д.). Установка такого DEB заменит оригинальный `LiquidAss` и затронет всю систему, а не только Пункт управления.

---

## 6. Какие графические API доступны на целевой версии (iOS 18.0, A13 Bionic)

| Категория | API / Технология | Доступность на iOS 18.0 (A13) | Применимость для LiquidCC |
| --- | --- | --- | --- |
| **Публичный UIKit** | `UIVisualEffectView`, `UIBlurEffect` (`SystemUltraThinMaterial`, `SystemThinMaterial`, `SystemMaterial`) | Доступно | Безопасный fallback, но без контроля `blurRadius` и без преломления кромки |
| **Публичный CoreAnimation** | `CALayer`, `CAGradientLayer`, `CAShapeLayer`, `kCACornerCurveContinuous` | Доступно | Краевой блик, тонкая обводка, плавное скругление (squircle) |
| **Публичный Metal / MetalKit** | `MTLDevice`, `MTKView`, `MTLGPUFamilyApple6` (A13), runtime-компиляция MSL (`newLibraryWithSource:options:error:`) | Доступно | Работает в отдельном демо-стенде (`Engine/GlassRenderer.m`) и внутри `backboardd` при наличии текстуры композитора |
| **Приватный QuartzCore / MaterialKit** | `CABackdropLayer`, `CAFilter`, `MTMaterialView` | Присутствуют в iOS 18 (конкретные ключи/сигнатуры требуют проверки на устройстве) | Основа композитинга штатного Control Center и клиентской части LiquidAss |
| **Внутренние символы `QuartzCore` в `backboardd`** | `CAInternAtomWithCString`, `filter_table`, `gaussianBlur` vtable, `MetalContext` | Наличие/смещения на iOS 18.0 **не подтверждены** | Требуются для реального преломления без захвата экрана |
| **Нативный Liquid Glass Apple** | `UIGlassEffect`, `_UILiquidLensView` | **Недоступно** (только iOS 26+) | Нельзя использовать на iOS 18.0 |

---

## 7. Зависимости сборки и лицензионные требования

### 7.1. Для экспериментального пакета `Native/build-sileo.sh` (`dylv.liquidass` + `LiquidCC.patch`)
- **ОС и компилятор**: macOS + Xcode Command Line Tools (`xcrun`, Apple `clang` / `clang++` с поддержкой `arm64e` PAC).
- **Theos**: `roothide/theos` (с подмодулями) — используется в официальном workflow `winaviation-tweaks/liquidass` и обеспечивает работу `USE_DEPS := 1` и `AltList`.
- **SDK**: `iPhoneOS16.5.sdk` из `theos/sdks` (содержит приватные заголовки, включая `Preferences.framework` для `LiquidAssPrefs`). Номер SDK относится к этапу сборки, не гарантирует совместимость рантайма с iOS 18.0.
- **Фреймворки/библиотеки**: `UIKit`, `QuartzCore`, `CoreText`, `CoreGraphics`, `CoreMotion`, `Metal`, `CoreFoundation`, приватный `Preferences`, дополнительный `AltList` (`com.opa334.altlist`).
- **Инструменты хоста**: `git`, `python3`, GNU `make` (`gmake`), `ldid`, `dpkg-deb` (пакет `dpkg` из Homebrew), `lipo` (из Xcode).
- **Рантайм-зависимости DEB**: `mobilesubstrate (>= 0.9.5000)` (в Dopamine предоставляется ElleKit), `firmware (>= 18.0), firmware (<< 18.1)`, `preferenceloader`, `com.opa334.altlist`.

### 7.2. Для демо-приложения `LiquidCCDemo` (корневой `Makefile`)
- **Theos**: `theos/theos` (rootless).
- **SDK**: iOS 18+ SDK (встроенный в Xcode на `macos-15` runner) для `TARGET = iphone:clang:latest:18.0`.
- **Фреймворки**: только публичные `UIKit`, `QuartzCore`, `Metal`, `MetalKit`.
- **Архитектура**: `arm64` (отдельное приложение, не твик SpringBoard).

### 7.3. Лицензии
- `Liquid (Gl)ass` (`winaviation-tweaks/liquidass`): **CC BY-NC 4.0** (только некоммерческое использование, обязательны указание автора, ссылка на лицензию и описание изменений; файл `Native/LICENSE.txt` и `docs/LiquidAss-LICENSE.txt` сохранены). Включает `LiquidAssRWB/Tweak.x` (OwnGoal Studio, **MIT**).
- `Control26` (`nanoonsjs/nano-tweaks`): явного файла `LICENSE` в репозитории нет; код не копируется в `LiquidCC`, использован только как референс выбора профиля `TabBar`.
- `LiquidGlassKit` (`DnV1eX/LiquidGlassKit`): явного файла `LICENSE` нет (`Copyright © 2025 DnV1eX`); код в `LiquidCC` не включён.

---

## 8. Сборка через Arch Linux vs macOS GitHub Actions

- **Arch Linux (локальная среда)**:
  - В текущей системе найдены `clang`, `make`, `git`, `perl`, `python3`, но **отсутствуют** `THEOS`, `iPhoneOS*.sdk`, `xcrun`, `ldid`.
  - Даже при установке Theos на Linux официальная документация Theos (`theos.dev/docs/rootless`) предупреждает об ограничениях кросс-компиляции `arm64e` (современный PAC ABI) вне macOS/Xcode.
  - На Arch Linux целесообразно выполнять локальные проверки (`scripts/check.sh`, `Native/build-sileo.sh --prepare-only`, браузерный стенд), но **не финальную сборку `arm64e` твика**.
- **macOS GitHub Actions (`macos-15` / `macos-latest`)**:
  - **Полностью рабочий и воспроизводимый маршрут**, подтверждённый workflow самих upstream-проектов (`work/liquidass/.github/workflows/main.yml` и `work/nano-tweaks/.github/workflows/build.yml`).
  - Предоставляет реальный Apple Xcode + `xcrun clang` для нативной генерации `arm64` и `arm64e` (PAC) срезов.
  - В этом репозитории подготовлен готовый workflow `.github/workflows/build-macos.yml`, собирающий оба артефакта (`Native/build-sileo.sh` и `LiquidCCDemo`) и проверяющий структуру DEB через `dpkg-deb` и `lipo`.

---

## 9. Что реально работает, что не проверено и что требуется дальше

### Что реально работает сейчас (подтверждено локально)
- WebGL2-стенд (`prototype/`) и его автоматизированные тесты в headless Chromium (`docs/VERIFICATION.md`).
- Логика профилей производительности (`Performance/Profile.h`, 40 комбинаций в `tests/profile.c`).
- Синтаксис JS, bash-скриптов и `Demo/Resources/Info.plist` (`scripts/check.sh`).
- Чистое применение `Native/LiquidCC.patch` к ревизии `3656bb1d3f09d3e1ed7ea5132ddf04a270934ea8` (`bash Native/build-sileo.sh --prepare-only`).
- Подготовлена конфигурация CI для сборки на macOS в GitHub Actions (`.github/workflows/build-macos.yml`).

### Что ещё НЕ проверено
- Фактическая компиляция `LiquidCCDemo` (`Engine/*`, `Demo/main.m`, `GlassShaders.metal`) компилятором Apple Clang / Metal SDK.
- Фактическая сборка `.deb` через `Native/build-sileo.sh` на macOS runner (до первого запуска GitHub Actions).
- Работа `LiquidAssBackboardd` и `LGSymbolResolver` на реальной сборке **iOS 18.0 (iPhone 11, A13, arm64e)**.
- Соответствие иерархии `ControlCenterUI` iOS 18.0 классам в `Hooks/ControlCenter.x` (включая многостраничность, ресайз модулей и режим редактирования).
- Визуальное качество, отсутствие артефактов, FPS/frame-time, расход памяти и батареи на A13.
- Установка, отключение, respring и удаление DEB через Sileo.

### Что необходимо для получения рабочего нативного визуального эффекта на iOS 18.0
1. **Запустить сборку на macOS GitHub Actions** и получить диагностический DEB (`Native/build-sileo.sh`) + `LiquidCCDemo` DEB.
2. **Диагностика `backboardd` на iOS 18.0**:
   - С включённым `Debug.Logging.Enabled` снять `/var/mobile/Library/Accessibility/liquidglass.log` после запуска на устройстве.
   - Проверить, какие именно символы (`CAInternAtomWithCString`, `add_filter`, `stop_encoders`, `filter_table`, `gaussian` vtable slots, `MetalContext` cmdBuf offset) разрешились, а какие — нет.
   - При несовпадении паттернов/смещений структур (`g_sourceTextureOffset`, `g_destinationTextureOffset`, `g_contextDestSurfaceOffset`) обновить `LGSymbolResolver.mm` и смещения в `LiquidAssBackboardd/Tweak.mm` строго под подтверждённый бинарник `QuartzCore` iOS 18.0.
3. **Аудит и адаптация хуков `ControlCenterUI` iOS 18.0**:
   - Подтвердить имена классов контейнеров модулей, ползунков, страниц и режима редактирования на iOS 18.0.
   - Убрать подмену профиля `ControlCenter` → `TabBar` с принудительным `wantScale = 1.0`: вместо этого настроить собственный профиль `ControlCenter` в `LGHostRegistry.h` с нужной оптикой и контролируемым масштабом (`LGScaleForSize`) и синхронизацией настроек.
4. **Честный fallback до скрытия `MTMaterialView`**:
   - Скрывать штатный `MTMaterialView` только после подтверждения от `backboardd`, что кастомный фильтр реально зарегистрирован и активен (например, через Darwin-уведомление/флаг готовности, без чтения экрана). При ошибке `backboardd` оставлять штатный материал нетронутым.
5. **Изоляция пакета**:
   - Выделить самостоятельный идентификатор пакета и режим «только Control Center» (отключить лишние системные хуки или сделать отдельный минимальный твик), чтобы не конфликтовать с полноценным `dylv.liquidass`.

---

## 10. Как проверить производительность и совместимость без изменения механизмов безопасности устройства

Все проверки выполняются строго штатными средствами пользователя и встроенной диагностикой, без модификации механизмов защиты iOS:

1. **Предварительная проверка артефакта до установки**:
   - Проверить метаданные DEB (`dpkg-deb -I`), архитектуру (`iphoneos-arm64`), пути установки (`/var/jb/...`) и наличие среза `arm64e` в бинарниках (`lipo -info` на macOS CI).
2. **Проверка среды на устройстве (вручную)**:
   - Убедиться в точной сборке iOS 18.0, актуальной ветке Dopamine rootless и работе загрузки твиков; иметь понимание, как штатно отключить загрузку твиков в приложении Dopamine при необходимости.
3. **Функциональная регрессия штатного Control Center**:
   - Проверить все модули (Wi-Fi, Bluetooth, Авиарежим, Сотовая связь, Фонарик, Камера, Фокусирование, Медиа/AirPlay, Запись экрана, сторонние контролы), оба ползунка (яркость/громкость), статус-бар, свайпы между страницами, длительные нажатия и раскрытие модулей, режим редактирования (добавление, удаление, перемещение, изменение размера).
   - Проверить светлую и тёмную темы, `Reduce Transparency`, `Reduce Motion`, `Increase Contrast`, `VoiceOver` и поворот экрана.
4. **Профилирование производительности на A13**:
   - Включить встроенный профайлер `Hooks/ControlCenter.x` (`[CCPROF]` для `fullscreen`, `dimSync`, `glassRefresh`, `moduleRound`, `sliderRound`) и проанализировать p50/p95/пики в логе.
   - Проверить поведение при `Low Power Mode`, при нагреве устройства и после серии из 50–100 открытий/закрытий шторки (отсутствие роста памяти и отсутствие фоновых кадров при закрытой шторке).
5. **Проверка чистого отката**:
   - Отключить твик в настройках / удалить пакет через Sileo, выполнить штатный respring и убедиться в полном возврате оригинального Пункта управления iOS 18.0.
