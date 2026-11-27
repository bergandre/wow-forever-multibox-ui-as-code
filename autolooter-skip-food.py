#!/usr/bin/env python3
"""AutoLooter: loot everything except food & drink (they stay on the corpse), on every account.

How: "Loot everything" off, the Type module (a loot whitelist) gets every item type ticked except
Consumable / Food & Drink. Every non-Consumable class also gets "(Legacy Types)" = true, which
AutoLooter uses as a fallback for subtypes missing from its list, so odd subtypes still get looted.
Never set it on Consumable: AutoLooter does `t[subtype] or t["(Legacy Types)"]`, so it would
override the Food & Drink = false. Money, currency, quest items, greens+ and >= 4g items are looted
by AutoLooter's other modules anyway. Ignored items are printed to chat with their type.

Needs the game's own Auto Loot OFF (AutoLooter does nothing while it is on).
Usage: python3 autolooter-skip-food.py   (with WoW closed)
"""
import subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent

if subprocess.run(["pgrep", "-f", "Wow.exe"], capture_output=True).returncode == 0:
    sys.exit("WoW is running - close all clients first (it overwrites SavedVariables on logout).")

LUA = r'''
local path = arg[1]
local f = assert(io.open(path, "rb")); local src = f:read("a"); f:close()
local crlf = src:find("\r\n", 1, true) ~= nil
local env = {}; assert(load(src:gsub("\r", ""), "sv", "t", env))()
local db = env.AutoLooterDB

-- full type list as AutoLooter builds it from the AH categories (Forever client, Nov 2026)
local TYPES = {
  Armor = { "Idols", "Totems", "Librams", "Cloth", "Plate", "Cosmetic", "Leather", "Mail", "Shields", "Miscellaneous" },
  Weapon = { "Fist Weapons", "Bows", "Staves", "Daggers", "One-Handed Maces", "Two-Handed Axes", "Miscellaneous",
    "Thrown", "Two-Handed Swords", "Guns", "Fishing Pole", "Crossbows", "One-Handed Swords", "Polearms",
    "Two-Handed Maces", "One-Handed Axes", "Wands" },
  Container = { "Bag", "Mining Bag", "Engineering Bag", "Enchanting Bag", "Herb Bag", "Reagent Bag",
    "Leatherworking Bag", "Trinket Bag", "Cooking Bag", "Soul Bag" },
  Consumable = { "Scrolls", "Food & Drink", "Explosives", "Elixirs", "Temporary", "Draughts", "Potions", "Devices",
    "Permanent", "Bandages", "Flasks", "Other" },
  ["Trade Goods"] = { "Cloth", "Metal & Stone", "Herb", "Elemental", "Parts", "Cooking", "Leather", "Enchanting", "Other" },
  Recipe = { "Leatherworking", "Tailoring", "Blacksmithing", "Cooking", "Book", "Alchemy", "Engineering", "First Aid", "Enchanting" },
  Miscellaneous = { "Holiday", "Mount", "Junk", "Pet", "Reagent", "Other" },
  Quest = { "Quest" }, Reagent = { "Reagent" }, Key = { "Lockpick", "Key" }, Quiver = { "Quiver", "Ammo Pouch" },
  Projectile = { "Arrow", "Bullet" },
  -- classes the AH list may lack: only the fallback
  Gem = {}, ["Item Enhancement"] = {}, Glyph = {}, ["Battle Pets"] = {}, Profession = {},
}
local SKIP_CLASS, SKIP_SUB = "Consumable", "Food & Drink"

for _, p in pairs(db.profiles or {}) do
  p.lootAll = false
  p.printoutIgnored = true
  p.printoutType = true
  p.typeTable = p.typeTable or {}
  for class, subs in pairs(TYPES) do
    local t = p.typeTable[class] or {}
    for _, s in ipairs(subs) do t[s] = not (class == SKIP_CLASS and s == SKIP_SUB) end
    if class ~= SKIP_CLASS then t["(Legacy Types)"] = true else t["(Legacy Types)"] = nil end
    p.typeTable[class] = t
  end
end

local out = {}
local function w(s) out[#out + 1] = s end
local function val(v)
  local t = type(v)
  if t == "string" then return (string.format("%q", v):gsub("\\\n", "\\n")) end
  if t == "number" then
    if math.type(v) == "integer" then return string.format("%d", v) end
    return string.format("%.17g", v)  -- never %q for numbers: Lua 5.4+ writes hex floats
  end
  return tostring(v)
end
local function ser(t)
  w("{\n")
  local n = #t
  for i = 1, n do if type(t[i]) == "table" then ser(t[i]); w(",\n") else w(val(t[i]) .. ",\n") end end
  local keys = {}
  for k in pairs(t) do if not (math.type(k) == "integer" and k >= 1 and k <= n) then keys[#keys + 1] = k end end
  table.sort(keys, function(a, b) if type(a) == type(b) then return a < b end return type(a) == "number" end)
  for _, k in ipairs(keys) do
    w("[" .. val(k) .. "] = ")
    if type(t[k]) == "table" then ser(t[k]); w(",\n") else w(val(t[k]) .. ",\n") end
  end
  w("}")
end
w("\nAutoLooterDB = "); ser(db); w("\n")
local text = table.concat(out)
assert(load(text, "check", "t", {}))
if crlf then text = text:gsub("\n", "\r\n") end
f = assert(io.open(path, "wb")); f:write(text); f:close()
print("ok")
'''

for sv in sorted(ROOT.glob("WTF/Account/*/SavedVariables/AutoLooter.lua")):
    if sv.is_symlink():
        continue  # shared from #1, already written
    bak = sv.with_suffix(".lua.skipfood.bak")
    bak.write_bytes(sv.read_bytes())
    r = subprocess.run(["lua", "-", str(sv)], input=LUA, capture_output=True, text=True)
    print(f"{sv.relative_to(ROOT)}: {r.stdout.strip() or r.stderr.strip()}")
    if r.returncode:
        bak.replace(sv)
        sys.exit("failed - restored backup")
