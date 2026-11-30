#!/usr/bin/env python3
"""Checks the string catalogs before a release: every language has every string, nothing is
left marked for review, and each translation keeps the same %@ / %lld placeholders as English.
Run: python3 Tools/check_localizations.py ColorBuddySwift/*.xcstrings (exits 1 on problems)."""
import collections
import json
import re
import sys
PH=re.compile(r'%(?:\d\$)?(?:lld|ld|@|d|f|s)')
def norm(s): return sorted(re.sub(r'\d\$','',x) for x in PH.findall(s))
def units(loc):
    """Yield (path, value) for a plain string or each plural/device variation."""
    if 'stringUnit' in loc: yield ('', loc['stringUnit'])
    # Siri phrase sets (AppShortcuts): every phrase of the set is checked together.
    if 'stringSet' in loc:
        ss = loc['stringSet']
        yield ('', {'state': ss.get('state'), 'value': ' | '.join(ss.get('values', []))})
    for kind,vars_ in loc.get('variations',{}).items():
        for name,sub in vars_.items():
            for p,u in units(sub): yield (f'{kind}.{name}{p}', u)
problems = 0
for f in sys.argv[1:]:
    d=json.load(open(f)); src=d.get('sourceLanguage','en'); S=d['strings']
    langs=sorted({l for v in S.values() for l in v.get('localizations',{})}-{src})
    missing=collections.Counter(); states=collections.Counter(); ph=[]; stale=0; identical=collections.Counter()
    for k,v in S.items():
        if v.get('shouldTranslate') is False or not k.strip(): continue
        if v.get('extractionState')=='stale': stale+=1
        locs=v.get('localizations',{})
        srcunits=dict(units(locs[src])) if src in locs else {'':{'value':k}}
        for l in langs:
            if l not in locs: missing[l]+=1; continue
            for path,u in units(locs[l]):
                if u.get('state')!='translated': states[(l,u.get('state'))]+=1
                s=srcunits.get(path) or srcunits.get('') or next(iter(srcunits.values()))
                if norm(s['value'])!=norm(u['value']) and not path.startswith('plural.zero') and not path.startswith('plural.one'):
                    ph.append((l,k[:45],path,u['value'][:60]))
    print(f'{f}: {len(S)} strings, langs {langs}, stale {stale}')
    print('  missing', dict(missing)); print('  not-translated states', dict(states))
    print('  placeholder mismatches', len(ph)); [print('   ',x) for x in ph[:20]]
    problems += sum(missing.values()) + sum(states.values()) + len(ph) + stale
sys.exit(1 if problems else 0)
