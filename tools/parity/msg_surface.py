#!/usr/bin/env python3
"""Message surface: where each widgetset mentions LCL message constants / notification codes and
LCLMessageGlue senders (comment-stripped, case-insensitive). Read-only.
Output: name, kind, count gtk2, qt5, gtk4, then file:line lists with --sites NAME."""
import re, os, sys, collections
from pascommon import *

PREFIX = r'(?:LM|CM|CN|CBN|EN|BN|LBN|STN|NM|TCN|LVN|TVN|HDN|UDN|MCN|DTN|SB|SC|WM|SIZE|WA|HT|SW|SWP|MK)_[A-Za-z0-9_]+'
GLUE = r'LCLSend\w+|SendSimpleMessage|DeliverMessage|LCLMessageGlue\.\w+|NotifyApplicationUserInput|LCLIntf\.PostMessage|PostMessage|SendMessage'

def known_constants():
    """names defined in lmessages.pp / lcltype.pp / controls.pp so that widgetset-local identifiers are excluded"""
    names = {}
    for f in ('lmessages.pp', 'lcltype.pp', 'controls.pp'):
        nc = strip_comments(read(os.path.join(LCL, f)))
        for m in re.finditer(r'^[ \t]*(' + PREFIX + r')[ \t]*=', nc, re.I | re.M):
            names.setdefault(m.group(1).upper(), m.group(1))
    return names

def scan(w, pat):
    res = collections.defaultdict(list)
    for p in sources(WS[w], recursive=(w == 'gtk2')):
        if 'gtk4bindings' in p or p.endswith('qt56.pas'): continue
        nc = strip_comments(read(p))
        for m in re.finditer(r'(?<![\w.])(' + pat + r')\b', nc, re.I):
            res[m.group(1).upper()].append('%s:%d' % (os.path.basename(p), nc.count('\n', 0, m.start()) + 1))
    return res

if __name__ == '__main__':
    kc = known_constants()
    d = {w: scan(w, PREFIX) for w in WS}
    g = {w: scan(w, GLUE) for w in WS}
    if '--sites' in sys.argv:
        n = sys.argv[sys.argv.index('--sites') + 1].upper()
        for w in WS: print(w, ' '.join(d[w].get(n, []) + g[w].get(n, [])))
        sys.exit(0)
    print('## constants defined in lmessages/lcltype/controls: %d' % len(kc))
    allk = sorted(set(k for w in WS for k in d[w]) & set(kc))
    for k in allk:
        print('\t'.join([kc[k], 'const'] + [str(len(d[w].get(k, []))) for w in ('gtk2', 'qt5', 'gtk4')]))
    for k in sorted(set(k for w in WS for k in g[w])):
        print('\t'.join([k, 'glue'] + [str(len(g[w].get(k, []))) for w in ('gtk2', 'qt5', 'gtk4')]))
