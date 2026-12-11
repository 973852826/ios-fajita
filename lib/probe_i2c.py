#!/usr/bin/env python3
import re
base = "/mnt/c/Users/18160/mi8-ios/"
dts = open(base+"dtb/eq0/equuleus-p1-v2.1.dts", encoding="utf-8", errors="replace").read()

def block(addr):
    i = dts.find(addr)
    if i < 0: return None
    # back up to node name
    start = dts.rfind("\n\t", 0, i)
    end = dts.find("\n\t\t}", i)
    return dts[start:end+6]

for addr in ["i2c@a98000", "i2c@a90000", "i2c@a84000"]:
    b = block(addr)
    print("="*30, addr)
    if not b:
        print("  not found"); continue
    for line in b.splitlines():
        if re.search(r'compatible|reg =|clocks|clock-names|dmas|qcom,wrapper|qcom,qup|interrupt|status|pinctrl', line):
            print("  ", line.strip())
