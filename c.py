import re
p=r"C:\Users\egoro\Downloads\скрипты\визуал.lua"
lines=open(p,encoding="utf-8").read().split("\n")
for i,l in enumerate(lines,1):
    if re.search(r"MAX_SPEED|3\.5|108|0\.35|bestDist = |FillTransparency|1\.5\)|Volume", l):
        print(f"{i:5}: {l.rstrip()[:120]}")
