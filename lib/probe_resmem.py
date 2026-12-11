#!/usr/bin/env python3
import re
base = "/mnt/c/Users/18160/mi8-ios/"
dts = open(base+"dtb/eq0/equuleus-p1-v2.1.dts", encoding="utf-8", errors="replace").read()

# reserved-memory block
m = re.search(r'reserved-memory\s*\{(.*?)\n\t\};', dts, re.S)
if not m:
    print("no reserved-memory block"); raise SystemExit
blk = m.group(1)
print("=== reserved-memory reg (name: base size) ===")
for node in re.finditer(r'([A-Za-z0-9_@\-\.]+)\s*\{(.*?)\n\t\t\};', blk, re.S):
    name, body = node.group(1), node.group(2)
    rm = re.search(r'reg\s*=\s*<([^>]+)>', body)
    if not rm: continue
    toks = [t for t in rm.group(1).replace(',',' ').split()]
    vals=[]
    for t in toks:
        vals.append(int(t,16) if t.lower().startswith('0x') else int(t))
    if len(vals)>=4:
        b=(vals[0]<<32)|vals[1]; s=(vals[2]<<32)|vals[3]
    elif len(vals)==2:
        b,s=vals[0],vals[1]
    else: continue
    tag = "  >4G" if b>=0x100000000 or (b+s)>=0x100000000 else "  <4G"
    print(f"{tag} {name:28s} 0x{b:010x}  size 0x{s:010x} end=0x{b+s:010x}")

# also list memory@ nodes
print("=== memory@ nodes ===")
for mm in re.finditer(r'memory@([0-9a-fA-F]+)\s*\{(.*?)\n\s*\};', dts, re.S):
    print("  memory@", mm.group(1), re.search(r'reg\s*=\s*<([^>]+)>', mm.group(2)).group(1))
