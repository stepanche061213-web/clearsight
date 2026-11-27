import re
p=r"C:\Users\egoro\Downloads\скрипты\визуал.lua"
lines=open(p,encoding="utf-8").read().split("\n")
for i,l in enumerate(lines,1):
    if 3510<=i<=3990 and re.search(r"CFG\.|addCard|p3Active|AuraSpiral|AuraEnergy|AuraOreon|helix|oreon|bottomRing|bottomDisk", l):
        print(f"{i:5}: {l.rstrip()[:120]}")
