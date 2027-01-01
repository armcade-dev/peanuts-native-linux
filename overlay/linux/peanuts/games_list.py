#!/usr/bin/env python3
# The games an AppImage can prepare and run, one a line, for a frontend to tell before it starts anything:
#   games_list.py <AppDir>     <title ID> TAB <versions: numbers, by commas> TAB <the same as the game shows them, ?: not known> TAB <name>
# A version is the one of the update a file holds (0: none): those scripts/peanuts_build.py accepts, its check_profile's rule. Left out: a title without a host
# in the AppDir, and a collection's own programs (an ID that does not end in 000), which Prepare does not take
import re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def row(tid):
    name, builds = '', {}
    for line in (ROOT / 'games' / tid / 'game.tsv').read_text(encoding='utf-8').splitlines():
        f = line.split('\t')
        if f[0] == 'name' and len(f) > 1: name = name or f[1].strip()
        if f[0] == 'build' and len(f) > 2 and re.fullmatch(r'v\d+', f[1]): builds[int(f[1][1:])] = f[2].strip()
    if not name or not builds: raise SystemExit(f'[RED] games/{tid}/game.tsv: no name or no build row')
    if any(',' in d for d in builds.values()): raise SystemExit(f'[RED] games/{tid}/game.tsv: a comma in a version')
    return '\t'.join((tid, ','.join(map(str, sorted(builds))), ','.join(builds[v] or '?' for v in sorted(builds)), name))


print('# title_id\tversions\tdisplay_versions\tname')
for host in sorted(Path(sys.argv[1], 'usr/bin').glob('nxhost_*000')):
    print(row(host.name.removeprefix('nxhost_')))
