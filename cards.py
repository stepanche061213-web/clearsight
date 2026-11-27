import re
p=r"C:\Users\egoro\Downloads\скрипты\визуал.lua"
lines=open(p,encoding="utf-8").read().split("\n")
for i,l in enumerate(lines,1):
    m=re.search(r'addCard\(\s*(\w+)\s*,\s*"([^"]+)"', l)
    if m: print(f"{i:5} {m.group(1):12} {m.group(2)}")
