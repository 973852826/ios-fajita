#!/usr/bin/env python3
import re
base = "/mnt/c/Users/18160/mi8-ios/"
dts = open(base+"dtb/eq0/equuleus-p1-v2.1.dts", encoding="utf-8", errors="replace").read()

# locate clock controller node
for m in re.finditer(r'([A-Za-z0-9_@\-\.]*clock[A-Za-z0-9_@\-\.]*)\s*\{', dts):
    print("CC node:", m.group(1), "at", dts[:m.start()].count("\n"))

# dump clock entries referencing 0x64/0x68 (xo indices)
for line in dts.splitlines():
    if re.search(r'0x64\b|0x68\b|0x5e\b|gcc-qup|qup_i2c|se11|se7|wrapper', line):
        print(line.strip()[:160])
