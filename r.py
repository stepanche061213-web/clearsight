import re
p=r"C:\Windows\Temp\opencode\backup_parts_before.lua"
lines=open(p,encoding="utf-8").read().split("\n")
ranges=[(2898,3126),(3131,3518),(3523,3978),(3983,4581),(4586,5135),(5140,5833)]
for a,b in ranges:
    for i in range(a-1,b):
        l=lines[i]
        ind=len(l)-len(l.lstrip("\t"))
        if re.search(r"(^|[^A-Za-z_])return([^A-Za-z_]|$)", l) and ind<=2 and not l.strip().startswith("--"):
            print(f"{i+1:5} d{ind}: {l.strip()[:110]}")
