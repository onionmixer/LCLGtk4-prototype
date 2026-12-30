"""The cells of the matrix (PLAN_GTK4_TEST_MATRIX.md section 4). A cell = (id, program, environment, needs input method)."""
import os
HERE = os.path.dirname(os.path.abspath(__file__))
CTLS = 'edit spin fspin comboedit combolist memo listbox checklist listview treeview button checkbox radio trackbar grid pagecontrol editbutton scrollbox iconview custom'.split()
TEXT = 'edit spin fspin comboedit memo editbutton'.split()
ROWS = 'listbox checklist listview treeview grid iconview'.split()
# keys without modifiers, Tab, the standard shortcuts, Alt+mnemonic
NAV = 'Up Down Left Right Home End Prior Next'.split()
KEYS = 'Return KP_Enter Escape Delete BackSpace Insert space a F2 F4 Tab shift+Tab ctrl+a ctrl+c ctrl+x ctrl+v ctrl+z alt+g alt+l'.split()

def pt(c, s):
    """the row heights differ between the widget sets: address rows, not pixels"""
    if c in ROWS: return s.replace(':c', ':r3').replace('20,30/70,70', 'r1/r4').replace('50,50/160', 'r3/160')
    if c == 'memo': return s.replace(':c', ':r1').replace('20,30/70,70', 'r0/r1').replace('50,50/160', 'r1/160')
    return s

def cells():
    out = []
    def add(sec, name, ctl, steps, opt='', ime=False):
        out.append((f'{sec}/{ctl}/{name}', 'matrix', {'MX_CTL': ctl, 'MX_STEPS': steps, 'MX_OPT': opt}, ime))
    # K: one key, basic state (navigation keys twice)
    for c in CTLS:
        for k in NAV: add('K', k, c, f'k:{k} k:{k}')
        for k in KEYS:
            pre = 'pclip:12 ' if k == 'ctrl+v' else ''
            add('K', k, c, pre + f'k:{k}' + (' clip' if k in ('ctrl+c', 'ctrl+x') else ''))
    # C: states
    for c in TEXT:
        for k in 'a 7 Delete BackSpace Left Right Home End ctrl+c ctrl+x ctrl+v'.split():
            add('C.sel', k, c, ('pclip:12 ' if k == 'ctrl+v' else '') + f'k:{k}' + (' clip' if k in ('ctrl+c', 'ctrl+x') else ''), 'sel=0:2')
        for k in 'a 7 Delete BackSpace Up Down ctrl+v ctrl+x'.split():
            add('C.ro', k, c, ('pclip:12 ' if k == 'ctrl+v' else '') + f'k:{k}', 'ro,sel=0:2')
    for c in ('comboedit', 'combolist'):
        for k in 'Return Escape Up Down Home End Prior Next Tab a t space F4'.split(): add('C.open', k, c, f'drop k:{k} k:Return')
    for c in CTLS:
        add('C.dis', 'mouse', c, pt(c, 'm:c wd:c'), 'dis'); add('C.dis', 'Tab', c, 'k:Tab', 'dis')
        for st in ('panel', 'page', 'box'):
            for k in 'Tab shift+Tab Return Escape Down Next'.split(): add('C.' + st, k, c, f'k:{k}', st)
            add('C.' + st, 'mouse', c, pt(c, 'm:c'), st + ',before')
        for k, vk in (('Down', 40), ('Return', 13), ('Escape', 27), ('Tab', 9), ('a', 65), ('space', 32), ('Delete', 46)):
            add('C.eat', k, c, f'k:{k}', f'eat={vk}')
        for k, vk in (('Down', 40), ('Return', 13), ('Escape', 27), ('F2', 113)): add('C.move', k, c, f'k:{k} k:b', f'move={vk}')
        for k, vk in (('Down', 40), ('Return', 13), ('F2', 113)): add('C.goto', k, c, f'k:{k} k:Tab', f'page,goto={vk}')
    # E: editing sequences
    for c in TEXT:
        num = c in ('spin', 'fspin'); w, x = ('34', '9') if num else ('xy z', 'q')
        w = w.replace(' ', '_')
        E = [('type', f'k:End t:{w}'), ('type-undo', f'k:End t:{w} k:ctrl+z k:ctrl+z'), ('all-type', f'k:ctrl+a t:{w}'), ('all-type-undo', f'k:ctrl+a t:{w} k:ctrl+z k:ctrl+z'),
             ('copy-paste', 'k:ctrl+a k:ctrl+c k:End k:ctrl+v clip'), ('cut-paste', 'k:ctrl+a k:ctrl+x clip k:ctrl+v'), ('cut-undo', 'k:ctrl+a k:ctrl+x k:ctrl+z'),
             ('paste-undo', 'pclip:12 k:End k:ctrl+v k:ctrl+z'), ('all-paste-undo', 'pclip:12 k:ctrl+a k:ctrl+v k:ctrl+z k:ctrl+z'), ('all-paste-type-undo', f'pclip:12 k:ctrl+a k:ctrl+v k:{x} k:ctrl+z k:ctrl+z'),
             ('paste-lines', 'pclip:1\\n2 k:End k:ctrl+v'), ('code-text-undo', f'k:End k:{x} text:77 k:ctrl+z'), ('code-text-type', f'text:77 k:{x} k:End k:{x}'),
             ('bs-many', 'k:End k:BackSpace k:BackSpace k:BackSpace k:ctrl+z'), ('del-many', 'k:Home k:Delete k:Delete k:ctrl+z'), ('shift-sel-type', f'k:Home k:shift+Right k:shift+Right k:{x}'),
             ('shift-end-del', 'k:Home k:shift+End k:Delete'), ('dbl-type', f'dm:10,50 k:{x}'), ('type-tab', f'k:End k:{x} k:Tab'), ('type-return', f'k:End k:{x} k:Return'), ('type-escape', f'k:End k:{x} k:Escape'),
             ('tab-back', 'k:Tab k:shift+Tab')]
        for n, s in E: add('E', n, c, s)
    for n, s in [('type', 't:xy k:Return'), ('type-escape', 't:xy k:Escape'), ('F2', 'k:F2 k:End t:xy k:Return'), ('type-tab', 't:xy k:Tab'), ('type-down', 't:xy k:Down'), ('F2-undo', 'k:F2 k:End t:xy k:ctrl+z'), ('click-type', 'm:r3 m:r3 t:xy k:Return')]:
        add('E', n, 'grid', s, 'editing')
    # M: mouse
    for c in CTLS:
        for n, s, o in [('click', 'm:c', 'before'), ('dblclick', 'dm:c', 'before'), ('right', 'rm:c', 'before'), ('right-menu', 'rm:c k:Down k:Return', 'before,menu'), ('wheel', 'wd:c wd:c wu:c', ''), ('wheel-nofocus', 'wd:c', 'before'),
                        ('drag', 'drag:20,30/70,70', 'before'), ('leave', 'm:c m:@after k:Down', 'before'), ('press-out', 'drag:50,50/160,50', 'before')]:
            add('M', n, c, pt(c, s), o)
        if c in 'listbox checklist listview treeview grid pagecontrol iconview memo'.split():
            for n, s in [('row1', 'm:r1 k:Down'), ('row3', 'm:r3 k:Up'), ('shift-row', 'm:r1 sm:r3'), ('ctrl-row', 'm:r1 cm:r3'), ('drag-rows', 'drag:r1/r3'), ('dbl-row', 'dm:r1')]: add('M', n, c, s, 'before')
    for n, s in [('row1', 'm:r1 k:Down'), ('shift-row', 'm:r1 sm:r3'), ('ctrl-row', 'm:r1 cm:r3'), ('drag-rows', 'drag:r1/r3')]: add('M', n, 'listext', s, 'before')
    for c in ('comboedit', 'combolist'): add('M', 'open-button', c, 'm:95,50 k:Down k:Return', 'before'); add('M', 'open-outside', c, 'drop m:@after', '')
    for c in ('spin', 'fspin'): add('M', 'up-button', c, 'm:95,25', 'before'); add('M', 'down-button', c, 'm:95,75', 'before')
    # I: input method (private fcitx5, Hangul)
    for c in TEXT + ['grid']:
        for n, s in [('word', 'k:g k:k k:s k:r k:m k:f'), ('space', 'k:g k:k k:s k:space k:r k:m k:f k:space'), ('backspace', 'k:g k:k k:s k:BackSpace k:BackSpace k:BackSpace k:BackSpace'), ('return', 'k:g k:k k:s k:Return'), ('return-fast', 't:gks k:Return'),
                     ('escape', 'k:g k:k k:s k:Escape'), ('tab', 'k:g k:k k:s k:Tab k:g'), ('left', 'k:g k:k k:s k:Left k:g k:k'), ('down', 'k:g k:k k:s k:Down'), ('home', 'k:g k:k k:s k:Home k:g k:k'),
                     ('click-away', 'k:g k:k k:s m:@after k:g'), ('focus-code', 'k:g k:k k:s f:after k:g'), ('sel-type', 'k:ctrl+a k:g k:k k:s'), ('undo', 'k:g k:k k:s k:space k:ctrl+z'), ('digit', 'k:g k:k k:s k:1'), ('paste', 'pclip:12 k:g k:k k:s k:ctrl+v')]:
            add('I', n, c, 'ime ' + s, 'editing' if c == 'grid' else '', True)
    for c in ('combolist', 'listbox', 'button', 'custom', 'treeview'): add('I', 'letters', c, 'imeq k:g k:k k:s k:space', '', True)
    # S: the scenarios of the earlier rounds (scenarios/scenarios.tsv)
    for l in open(os.path.join(HERE, 'scenarios', 'scenarios.tsv'), encoding='utf-8'):
        f = l.rstrip('\n').split('\t')
        out.append((f'S/{f[0]}/{f[1]}', f[0], dict(e.split('=', 1) for e in f[2:]), False))
    ids = [c[0] for c in out]; assert len(ids) == len(set(ids)), 'duplicate cell ids'
    return out
if __name__ == '__main__':
    import collections
    L = cells(); print(len(L), dict(collections.Counter(i[0].split('/')[0] for i in L)))
