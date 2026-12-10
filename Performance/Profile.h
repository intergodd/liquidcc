#pragma once
#include <stdbool.h>
typedef enum { LCEco, LCBalanced, LCUltra } LCProfile;
typedef struct { float blur, highlight; bool refraction, aberration; } LCBudget;
static inline LCBudget LCBudgetFor(int profile, bool lowPower, bool hot, bool memoryPressure) {
    if (profile < 0 || profile > 2) profile = LCBalanced;
    if (lowPower || hot || memoryPressure) profile = LCEco;
    const LCBudget budgets[] = {{8, .15f, false, false}, {18, .28f, true, false}, {26, .4f, true, true}};
    return budgets[profile];
}
