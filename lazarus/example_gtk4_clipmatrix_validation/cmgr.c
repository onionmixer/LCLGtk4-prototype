/* cmgr: owns the CLIPBOARD_MANAGER selection and logs the conversion requests it receives
   (a client that wants its clipboard to survive its exit asks for SAVE_TARGETS).
   Requests are refused (property None) so nothing is stored. Usage: cmgr <seconds> */
#include <X11/Xlib.h>
#include <X11/Xatom.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

int main(int argc, char **argv) {
  int secs = argc > 1 ? atoi(argv[1]) : 10;
  Display *d = XOpenDisplay(NULL);
  if (!d) { fprintf(stderr, "cmgr: no display\n"); return 2; }
  Window w = XCreateSimpleWindow(d, DefaultRootWindow(d), 0, 0, 1, 1, 0, 0, 0);
  Atom mgr = XInternAtom(d, "CLIPBOARD_MANAGER", False);
  XSetSelectionOwner(d, mgr, w, CurrentTime);
  XFlush(d);
  if (XGetSelectionOwner(d, mgr) != w) { printf("CMGR not-owner\n"); return 3; }
  printf("CMGR ready\n"); fflush(stdout);
  time_t end = time(NULL) + secs;
  while (time(NULL) < end) {
    while (XPending(d)) {
      XEvent e; XNextEvent(d, &e);
      if (e.type == SelectionRequest) {
        XSelectionRequestEvent *r = &e.xselectionrequest;
        char *t = XGetAtomName(d, r->target);
        printf("CMGR request target=%s\n", t ? t : "?"); fflush(stdout);
        if (t) XFree(t);
        XEvent n; n.xselection.type = SelectionNotify; n.xselection.display = d;
        n.xselection.requestor = r->requestor; n.xselection.selection = r->selection;
        n.xselection.target = r->target; n.xselection.property = None; n.xselection.time = r->time;
        XSendEvent(d, r->requestor, False, 0, &n); XFlush(d);
      }
    }
    usleep(20000);
  }
  printf("CMGR end\n");
  return 0;
}
