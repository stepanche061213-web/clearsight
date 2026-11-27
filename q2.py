import re
p=r"C:\Users\egoro\Downloads\AyuGram Desktop\cracked-bycracked by Home0crack.txt"
lines=open(p,encoding="utf-8",errors="replace").read().split("\n")
pats=["Slider","slider","ColorPicker","Dropdown","CreateSettings","Settings","Слайдер","Цвет","Выпадающ","function make","local function","----------"]
for i,l in enumerate(lines,1):
    s=l.strip()
    if re.match(r"^-- ?-{3,}", s) or re.match(r"^local function [A-Za-z_]+", l) or re.match(r"^function [A-Za-z_]+", l):
        print(f"{i:5}: {s[:100]}")
