#include "../Performance/Profile.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
 for(int p=-1;p<4;p++)for(int l=0;l<2;l++)for(int h=0;h<2;h++)for(int m=0;m<2;m++) {
  LCBudget b=LCBudgetFor(p,l,h,m);
  assert(b.blur>=8 && b.blur<=26);
  if(l||h||m)assert(!b.refraction && !b.aberration && b.blur==8);
 }
 assert(LCBudgetFor(LCBalanced,0,0,0).refraction);
 assert(!LCBudgetFor(LCBalanced,0,0,0).aberration);
 assert(LCBudgetFor(LCUltra,0,0,0).aberration);
 puts("PASS: 40 profile/environment combinations + Balanced/Ultra capabilities");
}
