#!/usr/bin/env python3
"""run.py <outdir> [-w gtk4,qt5] [-n runs] [-j jobs] [-f regex] [--resume]
Runs the cells: one process on its own Xvfb per cell. Log: <outdir>/<ws>/<cell with _>.<run>"""
import argparse, concurrent.futures as cf, itertools, os, re, shutil, signal, subprocess, sys, tempfile, time
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import cells as C
ROOT = os.path.abspath(os.path.join(HERE, '../../..')); B = os.path.join(ROOT, 'scratch/matrix'); TMP = os.path.join(ROOT, 'scratch/tmp')
PROFILE = '[Groups/0]\nName=Default\nDefault Layout=us\nDefaultIM=hangul\n\n[Groups/0/Items/0]\nName=keyboard-us\nLayout=\n\n[Groups/0/Items/1]\nName=hangul\nLayout=\n\n[GroupOrder]\n0=Default\n'
IME_SH = 'fcitx5 --disable=wayland,waylandim,kimpanel,notificationitem,notifications >"$MX_W/fcitx.log" 2>&1 & FP=$!\nfor i in $(seq 1 60); do sleep 0.2; [ -n "$(fcitx5-remote 2>/dev/null | grep -x "[0-9]")" ] && break; done; sleep 0.4\ntimeout "$MX_TMO" "$MX_BIN" 2>"$MX_ERR"; rc=$?\nkill $FP 2>/dev/null; wait $FP 2>/dev/null; exit $rc\n'
DISPLAYS = itertools.count(2000 + os.getpid() % 50 * 1000)
def one(ws, cell, n, out):
    cid, prog, env, ime = cell; base = os.path.join(out, ws, cid.replace('/', '_') + f'.{n}')
    w = tempfile.mkdtemp(prefix='mx.', dir=TMP)
    e = {k: v for k, v in os.environ.items() if k not in ('XAUTHORITY', 'WAYLAND_DISPLAY', 'DBUS_SESSION_BUS_ADDRESS', 'DISPLAY', 'QT_QPA_PLATFORMTHEME', 'QT_STYLE_OVERRIDE', 'GTK_THEME')}
    for d in ('run', 'config/fcitx5', 'cache', 'data'): os.makedirs(os.path.join(w, d), mode=0o700)
    e.update(GDK_BACKEND='x11', QT_QPA_PLATFORM='xcb', GSK_RENDERER='cairo', NO_AT_BRIDGE='1', GTK_A11Y='none', LANG='C.UTF-8', TMPDIR=TMP, XDG_SESSION_TYPE='x11', MX_TMP=os.path.join(w, 'clip'),
             XDG_RUNTIME_DIR=w + '/run', XDG_CONFIG_HOME=w + '/config', XDG_CACHE_HOME=w + '/cache', XDG_DATA_HOME=w + '/data')
    e.update(env)
    xv = None; rc = -1
    try:
        for attempt in range(5):   # every run gets a display number of its own: a server that ends removes the socket of a new one with the same number
            d = str(next(DISPLAYS))
            if os.path.exists(f'/tmp/.X{d}-lock') or os.path.exists(f'/tmp/.X11-unix/X{d}'): continue
            xv = subprocess.Popen(['Xvfb', ':' + d, '-ac', '-screen', '0', '1200x900x24', '-nolisten', 'tcp'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            try:
                for i in range(100):
                    if xv.poll() is not None or subprocess.run(['xdpyinfo', '-display', ':' + d], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=20).returncode == 0: break
                    time.sleep(0.05)
            except subprocess.TimeoutExpired: xv.kill(); xv.wait(); continue   # the server does not answer: another one
            if xv.poll() is None: break
        else: raise RuntimeError('no Xvfb')
        e['DISPLAY'] = ':' + d; binp = os.path.join(B, 'bin', f'{prog}_{ws}')
        if ime:
            open(w + '/config/fcitx5/profile', 'w').write(PROFILE)
            # one state for all input contexts: every GTK4 text widget has a context of its own, qt5 has one per window, and with the
            # default (ShareInputState=No) the next edit starts in Latin only under gtk4 - a fact of the platform, not a cell
            open(w + '/config/fcitx5/config', 'w').write('[Behavior]\nShareInputState=All\n')
            e.update(GTK_IM_MODULE='fcitx', QT_IM_MODULE='fcitx', XMODIFIERS='@im=fcitx', MX_W=w, MX_BIN=binp, MX_ERR=base + '.err', MX_TMO='60')
            cmd = ['dbus-run-session', '--config-file=' + HERE + '/session.conf', '--', 'bash', '-c', IME_SH]
        else:
            e.update(GTK_IM_MODULE='gtk-im-context-simple', QT_IM_MODULE='simple'); cmd = ['timeout', '45', binp]
        with open(base, 'wb') as fo, open(base + ('.sh' if ime else '.err'), 'wb') as fe:
            p = subprocess.Popen(cmd, stdout=fo, stderr=fe, env=e, cwd=w, start_new_session=True)
            try: rc = p.wait(100)
            except subprocess.TimeoutExpired: os.killpg(p.pid, signal.SIGKILL); rc = p.wait()
            fo.write(f'PROCEXIT {rc}\n'.encode())
    except Exception as x:
        open(base, 'a').write(f'RUNNER {x!r}\n')
    finally:
        if xv and xv.poll() is None:
            xv.terminate()
            try: xv.wait(10)
            except subprocess.TimeoutExpired: xv.kill(); xv.wait()
        if ime and os.path.exists(base + '.sh') and os.path.getsize(base + '.sh') == 0: os.unlink(base + '.sh')
        for i in range(10):   # xdg-document-portal has a FUSE mount in run/doc; while that ends, rmtree can raise in spite of ignore_errors
            try: shutil.rmtree(w, ignore_errors=True)
            except OSError: pass
            if not os.path.exists(w): break
            time.sleep(0.2)
    return rc
def main():
    a = argparse.ArgumentParser(); a.add_argument('out'); a.add_argument('-w', default='gtk4,qt5'); a.add_argument('-n', type=int, default=2); a.add_argument('-s', type=int, default=1, help='number of the first run')
    a.add_argument('-j', type=int, default=12); a.add_argument('-f', default=''); a.add_argument('-l', help='file with cell ids'); a.add_argument('--resume', action='store_true'); o = a.parse_args()
    out = os.path.abspath(o.out); L = [c for c in C.cells() if re.search(o.f, c[0])]
    if o.l: S = set(open(o.l).read().split()); L = [c for c in L if c[0] in S]
    J = []
    for ws in o.w.split(','):
        os.makedirs(os.path.join(out, ws), exist_ok=True)
        for c in L:
            for n in range(o.s, o.s + o.n):
                f = os.path.join(out, ws, c[0].replace('/', '_') + f'.{n}')
                if o.resume and os.path.exists(f) and 'PROCEXIT 0' in open(f, errors='replace').read(): continue
                J.append((ws, c, n))
    t = time.time(); bad = 0; done = 0
    # the input method cells are heavier: they run after the others with fewer jobs
    for jobs, k in ((o.j, False), (max(1, o.j // 2), True)):
        with cf.ThreadPoolExecutor(jobs) as ex:
            for rc in ex.map(lambda j: one(j[0], j[1], j[2], out), [j for j in J if j[1][3] == k]):
                bad += rc != 0; done += 1
                if done % 1000 == 0: print(f'{done}/{len(J)} {time.time() - t:.0f}s', flush=True)
    print(f'cells={len(L)} runs={len(J)} nonzero-exit={bad} seconds={time.time() - t:.0f}')
main()
