#!/usr/bin/env python3
"""TWidgetSet surface: every virtual of TWidgetSet (interfacebase.pp + winapih.inc + lclintfh.inc)
with the body triage of the gtk2/qt5/gtk4 override. Read-only."""
import re, os, sys, collections
from pascommon import *

CLS = {'gtk2': ('tgtk2widgetset',), 'qt5': ('tqtwidgetset',), 'gtk4': ('tgtk4widgetset',)}

def base_methods():
    res = collections.OrderedDict()
    def add(path, tag, text=None):
        nc = strip_comments(read(path)) if text is None else text
        for m in re.finditer(r'^[ \t]*(?:class[ \t]+)?(procedure|function)[ \t]+(\w+)\b([^;]*(?:\([^)]*\))?[^;]*);([^\n]*)', nc, re.I | re.M):
            tail = m.group(4).lower()
            res.setdefault(m.group(2).lower(), (m.group(2), tag, 'virtual' in tail or 'abstract' in tail or tag != 'interfacebase'))
    add(os.path.join(LCL, 'include', 'winapih.inc'), 'winapi')
    add(os.path.join(LCL, 'include', 'lclintfh.inc'), 'lclintf')
    nc = strip_comments(read(os.path.join(LCL, 'interfacebase.pp')))
    for name, parent, body, ln in parse_classes(nc):
        if name.lower() == 'twidgetset':
            add(None, 'interfacebase', body)
    return res

def impls(w):
    res = {}
    for p in sources(WS[w]):
        for cls, meth, sl, el, n, lines in parse_impls(p):
            if cls.lower() in CLS[w]:
                res[meth.lower()] = (os.path.basename(p), sl, n, classify(lines), lines)
    return res

def base_impl():
    res = {}
    for f in ('include/intfbasewinapi.inc', 'include/intfbaselcl.inc', 'include/interfacebase.inc'):
        p = os.path.join(LCL, f)
        if not os.path.exists(p): continue
        for cls, meth, sl, el, n, lines in parse_impls(p):
            if cls.lower() == 'twidgetset':
                res[meth.lower()] = (os.path.basename(p), sl, n, classify(lines), lines)
    return res

if __name__ == '__main__':
    base = base_methods(); bi = base_impl()
    d = {w: impls(w) for w in WS}
    def f(x): return '-' if x is None else '%s:%d %s/%d' % (x[0], x[1], x[3], x[2])
    print('## base=%d' % len(base) + ''.join(' %s=%d' % (w, len(d[w])) for w in WS))
    for k, (name, tag, virt) in base.items():
        print('\t'.join([name, tag, f(bi.get(k)), f(d['gtk2'].get(k)), f(d['qt5'].get(k)), f(d['gtk4'].get(k))]))
    print('## not in base list (widgetset-only members)')
    for w in WS:
        for k, v in d[w].items():
            if k not in base: print('\t'.join(['@' + w, k, f(v)]))
    if '--bodies' in sys.argv:
        print('## trivial gtk4 bodies')
        for k, v in d['gtk4'].items():
            if v[3] in ('EMPTY', 'CONST', 'INHERITED', 'SHORT'):
                print('%s [%s:%d %s] %s' % (k, v[0], v[1], v[3], ' '.join(v[4])))
