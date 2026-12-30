/* dndsrc [both]: a window whose label can be dragged; it offers a file list (and text with "both") */
#include <gtk/gtk.h>
static int both;
static GdkContentProvider *prep(GtkDragSource *s, double x, double y, gpointer u) {
  GValue v = G_VALUE_INIT; GSList *l = g_slist_append(NULL, g_file_new_for_path("/etc/hostname"));
  g_value_init(&v, GDK_TYPE_FILE_LIST); g_value_set_boxed(&v, l);
  GdkContentProvider *a = gdk_content_provider_new_for_value(&v);
  if (!both) return a;
  GdkContentProvider *p[2]; p[0] = a; p[1] = gdk_content_provider_new_typed(G_TYPE_STRING, "droptext");
  return gdk_content_provider_new_union(p, 2);
}
int main(int argc, char **argv) {
  gtk_init(); both = argc > 1;
  GtkWidget *w = gtk_window_new(); gtk_window_set_title(GTK_WINDOW(w), "dndsrc");
  gtk_window_set_default_size(GTK_WINDOW(w), 200, 100);
  GtkWidget *l = gtk_label_new("drag me"); gtk_window_set_child(GTK_WINDOW(w), l);
  GtkDragSource *s = gtk_drag_source_new(); gtk_drag_source_set_actions(s, GDK_ACTION_COPY);
  g_signal_connect(s, "prepare", G_CALLBACK(prep), NULL);
  gtk_widget_add_controller(l, GTK_EVENT_CONTROLLER(s));
  gtk_window_present(GTK_WINDOW(w));
  GMainLoop *m = g_main_loop_new(NULL, FALSE); g_main_loop_run(m); return 0;
}
