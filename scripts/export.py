from pathlib import Path
import zipfile,shutil
r=Path(__file__).resolve().parents[1]
out=r.parent/'outputs'
out.mkdir(exist_ok=True)
p=r/'prototype'
html=(p/'index.html').read_text().replace('<link rel="stylesheet" href="style.css">','<style>'+(p/'style.css').read_text()+'</style>')
shader=(p/'glass.js').read_text().replace('export const ','const ').replace('export function ','function ').replace('export class ','class ')
app=(p/'app.js').read_text().split('\n',1)[1]
(out/'LiquidCC-preview.html').write_text(html.replace('<script type="module" src="app.js"></script>','<script type="module">'+shader+'\n'+app+'</script>'))
shutil.copyfile(r/'README.md',out/'LiquidCC-README.md')
with zipfile.ZipFile(out/'LiquidCC-source.zip','w',zipfile.ZIP_DEFLATED) as z:
 for f in sorted(r.rglob('*')):
  if f.is_file() and not set(f.relative_to(r).parts)&{'work','.theos','packages','node_modules','.git'}:z.write(f,f.relative_to(r.parent))
