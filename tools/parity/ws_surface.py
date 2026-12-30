#!/usr/bin/env python3
"""WS surface: for every LCL component class, which widgetset class actually implements each
TWS* virtual method (registration + Pascal inheritance + LCL-parent fallback, as wslclclasses does).
Usage: ws_surface.py [--tsv]   (read-only)"""
import re, os, sys, collections
from pascommon import *

def lcl_hierarchy():
    par = {}
    for d in ('', 'widgetset'):
        for p in sources(d, exts=('.pp', '.pas')):
            nc = strip_comments(read(p))
            for name, parent, body, ln in parse_classes(nc):
                par.setdefault(name.lower(), (name, (parent or 'TObject')))
    for p in sources('include'):
        pass
    return par

def ws_base():
    """TWS* classes in lcl/widgetset: name -> (Name, parent, methods{lname: info}, file)"""
    res = {}
    for p in sources('widgetset', exts=('.pp', '.pas')):
        nc = strip_comments(read(p))
        impl = re.search(r'^implementation\b', nc, re.I | re.M)
        intf = nc[:impl.start()] if impl else nc
        for name, parent, body, ln in parse_classes(intf):
            res[name.lower()] = (name, parent, parse_methods(body), os.path.basename(p))
    return res

def ws_impl(wsname):
    """Widgetset WS classes: lname -> (Name, parent, methods, file, line); impl bodies: (cls,meth)->(file,line,n,label)"""
    classes, bodies = {}, {}
    for p in sources(WS[wsname]):
        raw = read(p)
        nc = strip_comments(raw)
        for name, parent, body, ln in parse_classes(nc):
            if parent and name.lower() not in classes:
                classes[name.lower()] = (name, parent, parse_methods(body), os.path.basename(p), ln)
        for cls, meth, sl, el, n, lines in parse_impls(p):
            bodies[(cls.lower(), meth.lower())] = (os.path.basename(p), sl, n, classify(lines))
    return classes, bodies

def registrations(wsname):
    reg = collections.OrderedDict()
    for p in sources(WS[wsname]):
        nc = strip_comments(read(p))
        for m in re.finditer(r'\bRegisterWSComponent[ \t\n]*\([ \t\n]*(\w+)[ \t\n]*,[ \t\n]*(\w+)', nc, re.I):
            reg[m.group(1).lower()] = (m.group(1), m.group(2), os.path.basename(p), nc.count('\n', 0, m.start()) + 1)
    return reg

def main():
    lcl = lcl_hierarchy()
    base = ws_base()
    data = {w: (ws_impl(w), registrations(w)) for w in WS}

    def lcl_chain(c):
        seen = []
        c = c.lower()
        while c in lcl and c not in seen:
            seen.append(c); c = lcl[c][1].lower()
        return seen

    def base_of(w, wscls):
        """Walk Pascal parents of a widgetset WS class until a lcl/widgetset TWS class; return (chain, base)."""
        classes = data[w][0][0]
        chain = []
        c = wscls.lower()
        while c in classes and c not in base:
            chain.append(c); c = classes[c][1].lower()
        return chain, (c if c in base else None)

    def base_methods(b):
        """virtual class methods visible from TWS base b (walking TWS parents): lname -> (Name, declaring base)"""
        res = collections.OrderedDict()
        c = b
        while c in base:
            for ln, info in base[c][2].items():
                if 'virtual' in info['dirs'] or 'override' in info['dirs']:
                    res.setdefault(ln, (info['name'], base[c][0]))
            c = (base[c][1] or '').lower()
        return res

    def resolve(w, lclcls, meth):
        """Return (wsclass, file, line, n, label) of the nearest widgetset implementation, or None (TWS default)."""
        (classes, bodies), reg = data[w]
        for c in lcl_chain(lclcls):
            if c in reg:
                chain, _ = base_of(w, reg[c][1])
                for k in chain:
                    if meth in classes[k][2]:
                        b = bodies.get((k, meth))
                        return (classes[k][0],) + (b if b else (classes[k][3], classes[k][4], -1, 'DECL_ONLY'))
        return None

    # the TWS base for an LCL class: from any widgetset registration, else skip
    allreg = collections.OrderedDict()
    for w in WS:
        for k, v in data[w][1].items():
            allreg.setdefault(k, v[0])
    rows = []
    summary = []
    for k, name in allreg.items():
        b = None
        for w in ('qt5', 'gtk2', 'gtk4'):
            if k in data[w][1]:
                _, b = base_of(w, data[w][1][k][1])
                if b is None and data[w][1][k][1].lower() in base: b = data[w][1][k][1].lower()
                if b: break
        if not b: 
            summary.append((name, '?', {w: data[w][1].get(k, ('', '-'))[1] for w in WS})); continue
        summary.append((name, base[b][0], {w: data[w][1].get(k, ('', '-'))[1] for w in WS}))
        for ml, (mname, decl) in base_methods(b).items():
            r = {w: resolve(w, k, ml) for w in WS}
            rows.append((name, base[b][0], mname, decl, r))
    return lcl, base, data, summary, rows

def fmt(r):
    if r is None: return '-'
    return '%s[%s:%s %s/%s]' % (r[0], r[1], r[2], r[4], r[3])

if __name__ == '__main__':
    lcl, base, data, summary, rows = main()
    print('## registrations (LCL class -> WS class)')
    for name, b, d in summary:
        print('%s\t%s\tgtk2=%s\tqt5=%s\tgtk4=%s' % (name, b, d['gtk2'], d['qt5'], d['gtk4']))
    print('## counts: ' + ' '.join('%s=%d' % (w, len(data[w][1])) for w in WS), 'methods rows=%d' % len(rows))
    print('## method resolution (LCL class, TWS base, method, declared in, gtk2, qt5, gtk4)')
    for name, b, m, decl, r in rows:
        print('\t'.join([name, b, m, decl, fmt(r['gtk2']), fmt(r['qt5']), fmt(r['gtk4'])]))
