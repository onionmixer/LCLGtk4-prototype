#!/usr/bin/env python3
# dragsrc.py <copy|move|link joined by +> <files|remote|text|both> <logfile>
# A GTK4 window (title "p9src") whose whole area is a drag source. Used by msgmatrix p8-drop.
import sys, gi
gi.require_version('Gtk', '4.0'); gi.require_version('Gdk', '4.0')
from gi.repository import Gtk, Gdk, GLib
acts, kind, logname = sys.argv[1], sys.argv[2], sys.argv[3]
log = open(logname, 'w', buffering=1)
amap = {'copy': Gdk.DragAction.COPY, 'move': Gdk.DragAction.MOVE, 'link': Gdk.DragAction.LINK}
mask = Gdk.DragAction(0)
for n in acts.split('+'):
    mask |= amap[n]
URIS = {'files': b'file:///tmp/p9%20a.txt\r\nfile:///tmp/p9b.txt\r\n',
        'remote': b'sftp://example.invalid/dir/r.txt\r\nfile:///tmp/p9b.txt\r\n'}
def prepare(src, x, y):
    log.write('prepare\n')
    if kind == 'text':
        return Gdk.ContentProvider.new_for_bytes('text/plain;charset=utf-8', GLib.Bytes.new(b'/tmp/p9b.txt'))
    if kind == 'both':
        return Gdk.ContentProvider.new_union([
            Gdk.ContentProvider.new_for_bytes('text/uri-list', GLib.Bytes.new(URIS['files'])),
            Gdk.ContentProvider.new_for_bytes('text/plain;charset=utf-8', GLib.Bytes.new(b'/tmp/p9b.txt'))])
    return Gdk.ContentProvider.new_for_bytes('text/uri-list', GLib.Bytes.new(URIS[kind]))
def names(a):
    return '+'.join(n for n, v in amap.items() if a & v) or 'none'
def begin(src, drag): log.write('begin\n')
def end(src, drag, delete): log.write('end delete=%s selected=%s\n' % (delete, names(drag.get_selected_action())))
def cancel(src, drag, reason):
    log.write('cancel reason=%s\n' % reason.value_nick); return False
app = Gtk.Application(application_id=None)
def activate(app):
    w = Gtk.ApplicationWindow(application=app, title='p9src'); w.set_default_size(200, 200); w.set_decorated(False)
    lab = Gtk.Label(label='drag me'); lab.set_hexpand(True); lab.set_vexpand(True); w.set_child(lab)
    s = Gtk.DragSource(); s.set_actions(mask)
    s.connect('prepare', prepare); s.connect('drag-begin', begin); s.connect('drag-end', end); s.connect('drag-cancel', cancel)
    lab.add_controller(s); w.present(); log.write('shown mask=%s\n' % names(mask))
    GLib.timeout_add_seconds(25, app.quit)
app.connect('activate', activate); app.run([])
