import re
p=r"C:\Users\egoro\Downloads\скрипты\визуал.lua"
lines=open(p,encoding="utf-8").read().split("\n")
for i,l in enumerate(lines,1):
    if "KeyCode" in l and i>2890:
        print(f"{i:5}: {l.strip()[:120]}")
