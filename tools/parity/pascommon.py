#!/usr/bin/env python3
"""Shared Pascal source helpers for the gtk4-vs-qt5 parity surface tools (read-only)."""
import re, os, glob

LCL = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'lazarus', 'lcl')
LCL = os.path.normpath(LCL)
WS = {'gtk2': 'interfaces/gtk2', 'qt5': 'interfaces/qt5', 'gtk4': 'interfaces/gtk4'}

def read(path):
    with open(path, encoding='latin-1') as f:
        return f.read()

def strip_comments(src):
    """Remove { } (* *) // comments, keep strings and line structure.
    Compiler directives {$...} are removed too (both branches of an IFDEF stay visible)."""
    out = []
    i, n = 0, len(src)
    while i < n:
        c = src[i]
        if c == "'":
            j = i + 1
            while j < n and src[j] != "'" and src[j] != '\n':
                j += 1
            out.append(src[i:j + 1]); i = j + 1
        elif c == '{':
            j = src.find('}', i)
            if j < 0: j = n
            out.append('\n' * src.count('\n', i, j)); i = j + 1
        elif c == '(' and src.startswith('(*', i):
            j = src.find('*)', i)
            if j < 0: j = n
            out.append('\n' * src.count('\n', i, j)); i = j + 2
        elif c == '/' and src.startswith('//', i):
            j = src.find('\n', i)
            if j < 0: j = n
            i = j
        else:
            out.append(c); i += 1
    return ''.join(out)

def sources(reldir, exts=('.pas', '.pp', '.inc'), recursive=False):
    base = os.path.join(LCL, reldir)
    res = []
    if recursive:
        for d, _, fs in os.walk(base):
            for f in fs:
                if f.endswith(exts): res.append(os.path.join(d, f))
    else:
        for f in os.listdir(base):
            if f.endswith(exts): res.append(os.path.join(base, f))
    return sorted(res)

CLASS_RE = re.compile(r'^[ \t]*(T\w+)[ \t]*=[ \t]*class[ \t]*(?:\([ \t]*(\w+)[^)]*\))?(?![ \t]*(?:of\b|;))', re.I | re.M)

def parse_classes(src_nc):
    """Yield (name, parent, body, start_line) for class declarations in comment-stripped source.
    Body ends at the first line that is exactly 'end;' at the declaration's nesting (heuristic:
    first 'end;' line whose indentation is <= the class line indentation + 2)."""
    for m in CLASS_RE.finditer(src_nc):
        name, parent = m.group(1), m.group(2)
        line_start = src_nc.rfind('\n', 0, m.start()) + 1
        indent = len(m.group(0)) - len(m.group(0).lstrip(' \t\n'))
        rest = src_nc[m.end():]
        # forward declaration "TFoo = class;" is excluded by the regex
        em = re.search(r'^[ \t]*end[ \t]*;', rest, re.I | re.M)
        first_line_rest = rest.split('\n', 1)[0]
        if first_line_rest.strip() == ';':
            body = ''
        elif em:
            body = rest[:em.start()]
        else:
            body = ''
        yield name, parent, body, src_nc.count('\n', 0, m.start()) + 1

METH_RE = re.compile(r'\b(class[ \t]+)?(procedure|function|constructor|destructor)[ \t]+(\w+)([^;]*(?:\([^)]*\))?[^;]*);((?:[ \t\n]*(?:virtual|override|abstract|overload|static|inline|reintroduce|cdecl|dynamic)[ \t]*;)*)', re.I)

def parse_methods(body):
    """Return dict lname -> dict(name, isclass, directives set)."""
    res = {}
    for m in METH_RE.finditer(body):
        dirs = set(x.lower() for x in re.findall(r'\w+', m.group(5)))
        nm = m.group(3)
        e = res.setdefault(nm.lower(), {'name': nm, 'isclass': bool(m.group(1)), 'dirs': set()})
        e['dirs'] |= dirs
    return res

IMPL_RE = re.compile(r'^[ \t]*(class[ \t]+)?(procedure|function|constructor|destructor)[ \t]+(\w+)\.(\w+)\b', re.I | re.M)
TOP_RE = re.compile(r'^(?:class[ \t]+)?(?:procedure|function|constructor|destructor)[ \t]+\w|^(?:initialization|finalization|end\.)', re.I | re.M)

def parse_impls(path):
    """Return list of (cls, method, start_line, end_line, nstmt, text) for Class.Method implementations.
    The body runs to the next column-0 routine header (nested routines are indented in these sources)."""
    raw = read(path)
    nc = strip_comments(raw)
    res = []
    tops = [m.start() for m in TOP_RE.finditer(nc)]
    for m in IMPL_RE.finditer(nc):
        if m.start() != nc.rfind('\n', 0, m.start()) + 1 + (len(m.group(0)) - len(m.group(0).lstrip())):
            pass
        col0 = (m.start() == 0) or nc[m.start() - 1] == '\n'
        if not col0 or m.group(0)[0] in ' \t':
            continue
        nxt = [t for t in tops if t > m.start()]
        end = nxt[0] if nxt else len(nc)
        text = nc[m.start():end]
        # statements: text after the routine's main 'begin' (last column-0 begin)
        bm = None
        for b in re.finditer(r'^begin\b', text, re.I | re.M):
            bm = b
        stm = text[bm.end():] if bm else ''
        stm = re.sub(r'^end[ \t]*;[ \t\n]*$', '', stm.rstrip(), flags=re.I | re.M)
        lines = [l.strip() for l in stm.split('\n') if l.strip()]
        if lines and re.fullmatch(r'end[ \t]*;?', lines[-1], re.I): lines = lines[:-1]
        sl = nc.count('\n', 0, m.start()) + 1
        res.append((m.group(3), m.group(4), sl, sl + text.rstrip().count('\n'), len(lines), lines))
    return res

def classify(lines):
    """Triage label for a routine body (list of stripped statement lines)."""
    j = ' '.join(lines).lower()
    j = re.sub(r'\s+', ' ', j)
    if not lines: return 'EMPTY'
    if re.fullmatch(r'(result ?:= ?[^;]+; ?)+', j) and 'inherited' not in j and '(' not in j:
        return 'CONST'
    if re.fullmatch(r'(result ?:= ?)?inherited[^;]*; ?', j): return 'INHERITED'
    if len(lines) <= 3: return 'SHORT'
    return 'IMPL'
