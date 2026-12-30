/* prints a fingerprint of the X cursor that is shown now (XFixes) */
#include <X11/Xlib.h>
#include <X11/extensions/Xfixes.h>
#include <stdio.h>
int main(void) {
  Display *d = XOpenDisplay(0); if (!d) return 1;
  XFixesCursorImage *c = XFixesGetCursorImage(d);
  if (!c) { puts("none"); return 0; }
  unsigned long h = 5381; int i;
  for (i = 0; i < c->width * c->height; i++) h = h * 33 + (c->pixels[i] & 0xffffffffUL);
  printf("%dx%d-%08lx\n", c->width, c->height, h & 0xffffffffUL);
  return 0;
}
