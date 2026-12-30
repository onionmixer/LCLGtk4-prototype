#!/usr/bin/env python3
"""compare.py <outdir> [--gate] [--unstable file] [--json file]
Compares the gtk4 and qt5 logs of run.py. Verdict of a cell: A = hang, crash or exception; W = GTK warning (result equal); R = the result differs;
F = the runs of one widget set differ among themselves (flaky) and share no result with the other; E = only the events differ; ok.
Cells listed in known.txt (pattern, verdicts, reason, fingerprint) are counted apart; with a fingerprint the cell counts as known only while
the gtk4 result is the one the user accepted. --gate: exit 1 when an A or R (or F) cell is not in known.txt."""
import argparse, collections, fnmatch, hashlib, json, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import cells as C
WARN = re.compile(r'(critical|warning|assertion|Runtime error|An unhandled)', re.I)
def load(p):
    if not os.path.exists(p): return None
    t = open(p, encoding='utf-8', errors='replace').read().split('\n'); err = open(p + '.err', encoding='utf-8', errors='replace').read().split('\n') if os.path.exists(p + '.err') else []
    return t, err
def norm_s(l):  # scenario programs: drop the event counters
    l = re.sub(r' (ev|n)=[\d/]+', '', l); return re.sub(r' top=\d+', '', l).rstrip()
def parse(prog, t, err):
    ex = next((l.split()[1] for l in reversed(t) if l.startswith('PROCEXIT')), 'none')
    exc = [l for l in t if l.startswith('EXC') or 'EXCEPTION' in l]
    if prog == 'matrix':
        res = [l[2:] for l in t if l.startswith('S ')]; ev = [l[2:] for l in t if l.startswith('E ')]; end = 'END' in t; ime = 'IMEFAIL' in t
    else:
        res = [norm_s(l) for l in t if l and not l.startswith((' ', '>', 'PROCEXIT', 'EXC', 'DONE')) or l.startswith('  CLICK')]; ev = [l for l in t if l.startswith('  ')]; end = 'DONE' in t; ime = False
    w = collections.Counter(re.sub(r'\([^)]*:\d+\)|0x[0-9a-f]+|\d\d:\d\d:\d\d\.\d+|\*\* ', '', l).strip() for l in err if WARN.search(l))
    fail = None
    if ex != '0': fail = 'hang' if ex in ('124', '-9', '137') else 'exit ' + ex
    elif exc: fail = 'exception'
    elif not end: fail = 'no END'
    return dict(res=res, ev=ev, fail=fail, warn=w, ime=ime)
TOK = re.compile(r'\w+="[^"]*"\S*|\S+')
def diffline(g, q):
    for a, b in zip(g, q):
        if a != b:   # the step and the fields that differ
            i, x, y = min(len(re.match(r'[^|]*\|? ?', a).group()), 60), TOK.findall(a.split('|', 1)[-1]), TOK.findall(b.split('|', 1)[-1])
            if '|' in a and '|' in b and len(x) == len(y): return a[:i] + ' '.join(t for t, u in zip(x, y) if t != u), b[:i] + ' '.join(u for t, u in zip(x, y) if t != u)
            return a, b
    return (g[len(q)], '(nothing)') if len(g) > len(q) else ('(nothing)', q[len(g)])
def main():
    a = argparse.ArgumentParser(); a.add_argument('out'); a.add_argument('--gate', action='store_true'); a.add_argument('--unstable'); a.add_argument('--json'); a.add_argument('-q', action='store_true'); o = a.parse_args()
    known = []
    kp = os.path.join(HERE, 'known.txt')
    if os.path.exists(kp):
        for l in open(kp, encoding='utf-8'):
            if l.strip() and not l.startswith('#'): f = l.rstrip('\n').split('\t'); known.append((f[0], f[1], f[2] if len(f) > 2 else '', f[3] if len(f) > 3 else ''))   # pattern or "stderr:<text>", verdicts, reason, fingerprint of the gtk4 result
    R = {}; W = collections.defaultdict(list)
    for cid, prog, env, ime in C.cells():
        D = {}
        for ws in ('gtk4', 'qt5'):
            D[ws] = []; n = 1
            while True:
                x = load(os.path.join(o.out, ws, cid.replace('/', '_') + f'.{n}'))
                if x is None: break
                D[ws].append(parse(prog, *x)); n += 1
        if not D['gtk4'] or not D['qt5']: continue
        g, q = D['gtk4'], D['qt5']; v = 'ok'; info = ''
        if any(x['ime'] for x in g + q): v = 'IME'; info = 'input method not active'
        gf = [x['fail'] for x in g if x['fail']]; qf = [x['fail'] for x in q if x['fail']]
        gw = sum((x['warn'] for x in g), collections.Counter())
        gk = [json.dumps(x['res'], ensure_ascii=False) for x in g if not x['fail']]; qk = [json.dumps(x['res'], ensure_ascii=False) for x in q if not x['fail']]
        fl = len(set(gk)) > 1 or len(set(qk)) > 1
        if v == 'IME': pass
        elif gf and qf: v = 'B'; info = f'both fail: gtk4 {gf[0]}, qt5 {qf[0]}'
        elif gf: v = 'A'; info = f'gtk4 {gf[0]} {len(gf)}/{len(g)}' + (f'; qt5 {qf[0]} {len(qf)}/{len(q)}' if qf else '')
        elif qf and not qk: v = 'Q'; info = f'qt5 {qf[0]}'
        elif not set(gk) & set(qk):
            v = 'F' if fl else 'R'; x = diffline(json.loads(collections.Counter(gk).most_common(1)[0][0]), json.loads(collections.Counter(qk).most_common(1)[0][0])); info = f'gtk4 [{x[0]}]  qt5 [{x[1]}]'
        elif fl: v = 'f'; info = f'flaky, {len(set(gk))} gtk4 results, {len(set(qk))} qt5 results, one in common'
        elif not any(x['ev'] == y['ev'] for x in g for y in q): v = 'E'; x = diffline(g[0]['ev'], q[0]['ev']); info = f'gtk4 [{x[0]}]  qt5 [{x[1]}]'
        gw = [w for w in gw if not any(p.startswith('stderr:') and p[7:] in w for p, _, _, _ in known)]
        for w in gw: W[w].append(cid)
        if gw and v in ('ok', 'E', 'f'): v = 'W'; info = 'gtk4 stderr: ' + gw[0][:160]
        h = hashlib.sha1(collections.Counter(gk).most_common(1)[0][0].encode()).hexdigest()[:8] if gk else '-'
        k = next((r for p, vs, r, fp in known if v in vs and fp in ('', h) and fnmatch.fnmatch(cid, p)), None)
        if k is None and any(fp and v in vs and fnmatch.fnmatch(cid, p) for p, vs, r, fp in known): info = 'KNOWN CELL, NEW RESULT ' + info
        R[cid] = dict(v=v, info=info, known=k, env=env, prog=prog, h=h)
    if o.json: json.dump(R, open(o.json, 'w'), ensure_ascii=False, indent=0)
    if o.unstable: open(o.unstable, 'w').write('\n'.join(c for c, r in R.items() if r['v'] in 'Ff'))
    T = collections.defaultdict(collections.Counter)
    for c, r in R.items(): T[c.split('/')[0]][r['v'] + ('*' if r['known'] is not None else '')] += 1
    print('verdicts: A hang/crash/exception, W GTK warning, R result differs, F flaky and different, f flaky but a common result, E only events differ, B both fail, Q only qt5 fails, IME input method not active; * = known')
    for s in sorted(T): print(f'  {s:8}', dict(T[s]))
    bad = [c for c, r in R.items() if r['v'] in ('A', 'R', 'F', 'W') and r['known'] is None]
    print(f'cells={len(R)} ok={sum(r["v"] in ("ok", "f") for r in R.values())} events-only={sum(r["v"] == "E" for r in R.values())} known={sum(r["known"] is not None for r in R.values())} FAIL={len(bad)}')
    if not o.q:
        for w, l in sorted(W.items(), key=lambda x: -len(x[1])): print(f'WARNING in {len(l)} cells: {w[:200]}   e.g. {l[0]}')
        for c in bad: print(f'{R[c]["v"]} {c}: {R[c]["info"][:300]}')
    if o.gate: sys.exit(1 if bad else 0)
main()
