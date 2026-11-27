#!/usr/bin/env python3
"""Approximate gold value per character: gold + items (bags/bank/mail/AH) priced at
max(realm AH market - 5% cut, vendor); soulbound = vendor. Vendor prices come from the TSM item
cache (TSMItemInfoDB: base64 -> raw deflate -> CBOR). Equipped gear is not counted. -v = top items."""
import base64, struct, subprocess, sys, zlib
from collections import defaultdict
from pathlib import Path

REPO = Path(__file__).resolve().parent
sys.path.insert(0, str(REPO))
import importlib.util
spec = importlib.util.spec_from_file_location("ta", REPO / "tsm-analyze.py")
ta = importlib.util.module_from_spec(spec); spec.loader.exec_module(ta)

SV1 = REPO / "WTF/Account/120675253#1/SavedVariables/TradeSkillMaster.lua"


item_info = ta.load_item_info


def money_by_char():
    lua = r'''local f=io.open(arg[1],"rb"); local s=f:read("a"):gsub("\r",""); f:close(); local e={}; load(s,"sv","t",e)()
local db=e.TradeSkillMasterDB; local own={}
for _,k in pairs(db._syncAccountKey or {}) do own[k]=true end
for sk,acc in pairs(db._syncOwner or {}) do if own[acc] then
  local m=db["s@"..sk.."@internalData@money"]; if m then print(sk:match("^(.-) %- ").."\t"..m) end end end'''
    out = {}
    for sv in sorted(REPO.glob("WTF/Account/*/SavedVariables/TradeSkillMaster.lua")):
        for line in subprocess.run(["lua", "-", str(sv)], input=lua, capture_output=True, text=True, check=True).stdout.splitlines():
            c, m = line.split("\t"); out[c] = int(m)
    return out


inv, prices, info, cash = ta.load_inventory(), ta.load_prices(), item_info(), money_by_char()
names = ta.load_names()
G = lambda c: f"{c/10000:,.1f}g"

per = defaultdict(lambda: {"vendor": 0, "market": 0, "items": []})
for iid, d in inv.items():
    inf = info.get(iid, {})
    vend = max(inf.get("vendor") or 0, 0)
    p = prices.get(iid, {})
    mkt = p.get("marketValue") or p.get("regionMarketValue")
    rate = p.get("regionSalePercent")
    soulbound = inf.get("bop") == 1
    ah = 0 if (soulbound or not mkt) else mkt * 0.95
    unit = max(vend, ah)
    for where, q in d["where"].items():
        char, loc = where.split("/")
        per[char]["vendor"] += vend * q
        per[char]["market"] += unit * q
        per[char]["items"].append((unit * q, q, iid, inf.get("name") or names.get(iid, f"item {iid}"), loc, unit, vend, mkt, rate))

chars = sorted(set(per) | set(cash), key=lambda c: -(per[c]["market"] + cash.get(c, 0)))
tot = [0, 0, 0]
print(f"{'Character':24} {'gold':>10} {'items@AH':>10} {'items@vendor':>13} {'total':>10}")
for c in chars:
    g, m, v = cash.get(c, 0), per[c]["market"], per[c]["vendor"]
    tot[0] += g; tot[1] += m; tot[2] += v
    print(f"{c:24} {G(g):>10} {G(m):>10} {G(v):>13} {G(g+m):>10}")
print(f"{'TOTAL':24} {G(tot[0]):>10} {G(tot[1]):>10} {G(tot[2]):>13} {G(tot[0]+tot[1]):>10}")

if "-v" in sys.argv:
    for c in chars:
        print(f"\n== {c}")
        for val, q, iid, n, loc, unit, vend, mkt, rate in sorted(per[c]["items"], reverse=True)[:12]:
            r = f"{rate:.0%}" if rate is not None else "-"
            print(f"  {G(val):>9}  {q:>4}x {n} [{loc}] (AH {G(mkt or 0)}, vendor {G(vend)}, sale {r})")
