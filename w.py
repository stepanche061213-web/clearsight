import re
p=r"C:\Users\egoro\Downloads\скрипты\визуал.lua"
lines=open(p,encoding="utf-8").read().split("\n")
for i,l in enumerate(lines,1):
    if re.match(r"^local function OpusPart\dBuild\(\)$", l) or re.match(r"^OpusPart\dBuild\(\)$", l):
        print(f"{i:5}: {l}")
