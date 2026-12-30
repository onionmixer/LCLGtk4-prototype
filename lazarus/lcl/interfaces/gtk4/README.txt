GTK4 widgetset for the LCL
==========================

State (2026-12): in use for the Lazarus IDE and for applications. It started as a
copy of the gtk3 widgetset; behaviour follows the qt5 widgetset where gtk2 and
qt5 differ. Developed and tested with GTK 4.6.9 and FPC 3.2.2, mostly on X11.

Build:  make bigide LCL_PLATFORM=gtk4   (in the Lazarus directory)

Units
  gtk4int.pas, gtk4object.inc        TGtk4WidgetSet
  gtk4winapi*.inc, gtk4lclintf*.inc  WinAPI and LCLIntf functions
  gtk4widgets.pas                    TGtk4Widget and its descendants
  gtk4objects.pas                    fonts, brushes, pens, bitmaps, device contexts
  gtk4private.pas, gtk4procs.pas     GObject helper classes, helper functions
  gtk4themes.pas                     theme services
  gtk4ws*.pp                         widgetset classes of the LCL controls
  gtk4bindings/                      bindings; the units are prefixed with "laz"
                                     (lazgtk4.pas) to avoid clashes with fpc packages.
                                     lazgtk4_compat.pas has the functions that are new
                                     in GTK4

Limits
  - Wayland: no window positions, so popup windows may be misplaced; no
    SetCursorPos; no drag images.
  - No shaped windows (SetWindowRgn) and no MDI.
  - Characters typed in edits, spin edits and editable combo boxes give OnKeyPress
    and OnUTF8KeyPress but no OnKeyDown, because the input method sees them first.
