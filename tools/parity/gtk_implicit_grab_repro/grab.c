#include <gtk/gtk.h>
#include <string.h>
static const char *mode = "none";
static GtkWidget *A, *B, *C, *E, *win;
static void L(const char *fmt, ...) { va_list ap; va_start(ap, fmt); vfprintf(stdout, fmt, ap); va_end(ap); fputc('\n', stdout); fflush(stdout); }
static gboolean fix_idle(gpointer w) {
  if (!strcmp(mode, "sens")) { gtk_widget_set_sensitive(GTK_WIDGET(w), FALSE); gtk_widget_set_sensitive(GTK_WIDGET(w), TRUE); L("FIX sens toggled on %s", gtk_widget_get_name(GTK_WIDGET(w))); }
  if (!strcmp(mode, "cvis")) { gtk_widget_set_child_visible(GTK_WIDGET(w), FALSE); gtk_widget_set_child_visible(GTK_WIDGET(w), TRUE); L("FIX child-visible toggled on %s", gtk_widget_get_name(GTK_WIDGET(w))); }
  return G_SOURCE_REMOVE;
}
static gboolean legacy(GtkEventControllerLegacy *c, GdkEvent *ev, gpointer d) {
  GdkEventType t = gdk_event_get_event_type(ev);
  GtkWidget *w = gtk_event_controller_get_widget(GTK_EVENT_CONTROLLER(c));
  if (t == GDK_BUTTON_PRESS || t == GDK_BUTTON_RELEASE) {
    double x, y; gdk_event_get_position(ev, &x, &y);
    guint b = gdk_button_event_get_button(ev);
    L("EV %s %s btn=%u state=%04x pos=%.0f,%.0f", gtk_widget_get_name(w), t == GDK_BUTTON_PRESS ? "press" : "release", b, gdk_event_get_modifier_state(ev) & 0x1f00, x, y);
    if (t == GDK_BUTTON_RELEASE && b >= 8 && strcmp(mode, "none")) {
      if (strstr(mode, "now")) { gtk_widget_set_sensitive(w, FALSE); gtk_widget_set_sensitive(w, TRUE); L("FIX sens toggled now on %s", gtk_widget_get_name(w)); }
      else g_idle_add(fix_idle, w);
    }
  }
  return FALSE;
}
static void add(GtkWidget *w) { GtkEventController *c = gtk_event_controller_legacy_new(); gtk_event_controller_set_propagation_phase(c, GTK_PHASE_CAPTURE); g_signal_connect(c, "event", G_CALLBACK(legacy), NULL); gtk_widget_add_controller(w, c); }
static void clicked(GtkButton *b, gpointer d) { L("CLICKED button C"); }
static void fenter(GtkEventControllerFocus *c, gpointer d) { L("FOCUS enter %s", gtk_widget_get_name(gtk_event_controller_get_widget(GTK_EVENT_CONTROLLER(c)))); }
static void fleave(GtkEventControllerFocus *c, gpointer d) { L("FOCUS leave %s", gtk_widget_get_name(gtk_event_controller_get_widget(GTK_EVENT_CONTROLLER(c)))); }
static void nfocus(GObject *o, GParamSpec *p, gpointer d) { GtkWidget *f = gtk_root_get_focus(GTK_ROOT(o)); L("ROOT focus -> %s", f ? gtk_widget_get_name(f) : "(null)"); }
static void sflags(GtkWidget *w, GtkStateFlags old, gpointer d) { L("STATE %s %04x -> %04x", gtk_widget_get_name(w), old, gtk_widget_get_state_flags(w)); }
static void activate(GtkApplication *app, gpointer d) {
  win = gtk_application_window_new(app); gtk_window_set_decorated(GTK_WINDOW(win), FALSE); gtk_window_set_default_size(GTK_WINDOW(win), 600, 300);
  GtkWidget *fx = gtk_fixed_new(); gtk_window_set_child(GTK_WINDOW(win), fx);
  A = gtk_drawing_area_new(); gtk_widget_set_name(A, "A"); gtk_widget_set_size_request(A, 150, 100); gtk_widget_set_focusable(A, TRUE); gtk_fixed_put(GTK_FIXED(fx), A, 10, 10);
  B = gtk_drawing_area_new(); gtk_widget_set_name(B, "B"); gtk_widget_set_size_request(B, 150, 100); gtk_fixed_put(GTK_FIXED(fx), B, 200, 10);
  C = gtk_button_new_with_label("C"); gtk_widget_set_name(C, "C"); gtk_widget_set_size_request(C, 150, 60); gtk_fixed_put(GTK_FIXED(fx), C, 400, 10);
  E = gtk_entry_new(); gtk_widget_set_name(E, "E"); gtk_widget_set_size_request(E, 150, 30); gtk_fixed_put(GTK_FIXED(fx), E, 10, 150);
  add(win); gtk_widget_set_name(win, "win"); add(A); add(B); add(C); add(E);
  g_signal_connect(C, "clicked", G_CALLBACK(clicked), NULL);
  GtkEventController *f = gtk_event_controller_focus_new(); g_signal_connect(f, "enter", G_CALLBACK(fenter), NULL); g_signal_connect(f, "leave", G_CALLBACK(fleave), NULL); gtk_widget_add_controller(A, f);
  f = gtk_event_controller_focus_new(); g_signal_connect(f, "enter", G_CALLBACK(fenter), NULL); g_signal_connect(f, "leave", G_CALLBACK(fleave), NULL); gtk_widget_add_controller(E, f);
  g_signal_connect(win, "notify::focus-widget", G_CALLBACK(nfocus), NULL);
  g_signal_connect(A, "state-flags-changed", G_CALLBACK(sflags), NULL);
  g_signal_connect(E, "state-flags-changed", G_CALLBACK(sflags), NULL);
  gtk_window_present(GTK_WINDOW(win));
}
int main(int argc, char **argv) { if (argc > 1) mode = argv[1]; GtkApplication *app = gtk_application_new("org.test.grab", G_APPLICATION_NON_UNIQUE); g_signal_connect(app, "activate", G_CALLBACK(activate), NULL); return g_application_run(G_APPLICATION(app), 1, argv); }
