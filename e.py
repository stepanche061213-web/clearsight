import re
p=r"C:\Users\egoro\Downloads\скрипты\визуал.lua"
lines=open(p,encoding="utf-8").read().split("\n")
for i,l in enumerate(lines,1):
    if 2600<=i<=2830 and re.search(r"Highlight|espCache|Tracer|tracer|BillboardGui|TextLabel|FillTransparency|OutlineColor|Lifetime|Thickness|line", l):
        print(f"{i:5}: {l.rstrip()[:130]}")
