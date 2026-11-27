import re
p=r"C:\Users\egoro\Downloads\скрипты\визуал.lua"
lines=open(p,encoding="utf-8").read().split("\n")
for i,l in enumerate(lines,1):
    if re.search(r"ChatNick|chatNickColor", l):
        print(f"{i:5}: {l.strip()}")
