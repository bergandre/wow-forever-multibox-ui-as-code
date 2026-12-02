#!/usr/bin/env python3
"""Route profession mats to the right character with TSM Mailing groups, on every account.

Nothing is routed to the crafter: mats wait on storage alts until you fetch them.
  Prof Mats - Tailoring -> Tailoring Altchar  cloth, bolts, silk + anything only Tailoring uses
  Prof Mats - Mining    -> Mining Altchar     ore, stone, bars, gems + smelting reagents
  Prof Mats - Herbs     -> Herbalism Altchair herbs
  Prof Mats - Skinning  -> Skinning Altchar   leather, hides, scales (Boophie Leather group, Forever
                                              *Hide/*Leather/*Scale names) + Leatherworking-only mats
  Prof Mats - Cooking   -> Cooking Altchar    meat, fish, eggs, spices + anything only Cooking uses
  Prof Mats - Scarce    -> Scarcemats Altchar Forever materials labelled "Scarce" in the tooltip, whatever profession uses them
  Prof Mats - Storage   -> Invited Undead     every other crafting mat: your professions' shared/other mats
                                              and mats of professions nobody here has (Alchemy, First Aid...)

Material types come from the Boophie Flipping Guide groups (original copy in the Anniversary repo,
so re-runs still know them after items were moved). TSM keeps an item when the target is the
character you are on, so the same config works on every character. Consumables (Boophie
{Consumables}: potions, food, drinks) are never grouped. Items that drop out of our groups go
back to their Boophie group.

In game: mailbox -> TSM Mailing tab -> Groups -> select the "Prof Mats" groups -> Send.
Re-run after skill-ups so mats of recipes that turned grey drop out of the groups.

Vendoring op "Vendor Junk" (Boophie materials/misc groups; NOT the base group = ungrouped items,
since TSM can't tell buff food from junk - plain food is sold by the PawnJunk addon).
It sells an item from your bags when
  - it is not above the "outgrown" level: RequiredLevel <= account's highest char level - OUTGROWN_GAP
    (anything with a higher level requirement is always kept), and
  - the AH is not worth it: vendor price >= 80% of AH market, or region sale rate < 30%,
    or (outgrown gear with a level requirement) no AH data at all, e.g. BoP quest rewards.
Soulbound items are allowed (outgrown quest gear is soulbound). Never sold: Prof Mats groups,
"Keep - Tools" (profession tools, class reagents), Boophie consumables, recipes, bags, pets,
quest items. TSM formulas can't read your character level, so the level is written per account
from BagBrother - re-run after leveling. The rule sits in keepQty (0 = sell all, 10000 = keep):
if TSM can't evaluate it, keepQty is invalid and TSM sells nothing (a bad vsMarketValue would sell
everything).
In game: vendor -> TSM Vendoring tab -> Groups -> select Boophie -> Ctrl+click
"Sell Groups" for a dry run (prints each item), plain click to sell.

Usage: python3 tsm-mail-mats.py [--dry-run] [--force]
  Writes only with WoW closed; --force skips that check - use it only when every account is at
  character select (SavedVariables load on entering the world and save on logout).
"""
import argparse, importlib.util, json, re, subprocess, sys, tempfile, time, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("tsm_analyze", ROOT / "tsm-analyze.py")
ta = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ta)

PROFS = ["Blacksmithing", "Cooking", "Mining", "Engineering", "Tailoring"]  # whose reagents get stored
PREFIX, OP_PREFIX = "Prof Mats - ", "Mats to "
# group suffix -> (mail target, op suffix)
ROUTES = {
    "Tailoring": ("Tailoring Altchar", "Tailoring"),
    "Mining": ("Mining Altchar", "Mining"),
    "Herbs": ("Herbalism Altchair", "Herbalism"),
    "Skinning": ("Skinning Altchar", "Skinning"),
    "Cooking": ("Cooking Altchar", "Cooking"),
    "Scarce": ("Scarcemats Altchar", "Scarce"),
    "Storage": ("Invited Undead", "Invited"),
}
# Forever materials whose tooltip carries the blue "Scarce" line get their own alt. The label is not in
# any addon data, so it is read from the Wowhead Forever tooltip of every Forever-only item
# (id >= FOREVER_MIN_ID) the TSM item cache or a recipe knows. Each answer is cached in SCARCE_CACHE
# (id -> [name, label]); a run only fetches items it has not seen yet.
SCARCE_LABEL = "Scarce"
SCARCE_CACHE = ROOT / "scarce-cache.json"
TOOLTIP_URL = "https://nether.wowhead.com/forever/tooltip/item/{}"
FOREVER_MIN_ID = 200000
SCARCE_CLASSES = {0, 5, 7, 12, 15}  # consumable, reagent, trade goods, quest, misc (gear can't be a material)


def scarce_items(recipes):
    """item id -> name for every known Forever item labelled Scarce."""
    cache = json.loads(SCARCE_CACHE.read_text()) if SCARCE_CACHE.exists() else {}
    cand = {i for i, v in ta.load_item_info().items() if v["class"] in SCARCE_CLASSES} | set(recipes)
    todo = sorted(i for i in cand if i >= FOREVER_MIN_ID and str(i) not in cache)
    try:
        for i in todo:
            req = urllib.request.Request(TOOLTIP_URL.format(i), headers={"User-Agent": "Mozilla/5.0"})
            d = json.load(urllib.request.urlopen(req, timeout=20))
            label = re.search(r"<!--ndstart-->(.*?)<!--ndend-->", d.get("tooltip", ""))
            cache[str(i)] = [d.get("name"), re.sub(r"<[^>]+>", "", label.group(1)) if label else ""]
            time.sleep(0.25)
    except (OSError, ValueError) as e:  # offline / blocked: go on with what is cached
        print(f"scarce check: {len(todo)} new items not looked up ({e})", file=sys.stderr)
    if todo:
        SCARCE_CACHE.write_text("{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(cache[k])}" for k in sorted(cache, key=int)) + "\n}\n")
    return {int(i): name for i, (name, label) in cache.items() if label == SCARCE_LABEL}


BOOPHIE = "Boophie: Flipping Guide"
CONSUMABLES = BOOPHIE + "`{Consumables}"
TYPE_ROUTE = {  # Boophie material subgroup -> route
    "Cloth": "Tailoring", "Bolts": "Tailoring", "Silks": "Tailoring",
    "Ore": "Mining", "Stone": "Mining", "Bars": "Mining", "Gems": "Mining",
    "Herbs": "Herbs", "Leather": "Skinning",
    "Food / Meat / Fish": "Cooking",
}
PROF_ROUTE = {"Tailoring": "Tailoring", "Mining": "Mining", "Cooking": "Cooking"}  # only-used-by profession -> route
BOOPHIE_SRC = Path.home() / "repositories/wow_anniversary_tbc/WTF/Account/120675253#1/SavedVariables/TradeSkillMaster.lua"

VENDOR_OP = "Vendor Junk"
GEAR_VENDOR_OP = "Vendor Outgrown Gear"
KEEP_GROUP = "Keep - Tools"
OUTGROWN_GAP = 10  # gear this many levels below the account's highest character counts as outgrown
NO_VENDOR = [CONSUMABLES, BOOPHIE + "`Recipes", BOOPHIE + "`{Other}`Quest Items", BOOPHIE + "`{Other}`Profession",
             BOOPHIE + "`{Other}`Bags", BOOPHIE + "`{Other}`Pets", BOOPHIE + "`{Other}`Quivers"]
HEARTHSTONE = 6948
# Forever XP food (+5% kill XP + Well Fed): never vendor, mail or post. Boophie's Food group carries
# Auctioning "#Default", so a Post Scan sold 3 Curiously Tasty Omelets on 2026-11-21.
KEEP_FOOD = [3727, 3665]  # Hot Lion Chops, Curiously Tasty Omelet
# The priest's mana drink. Also a Cooking mat (Sunny Tea), so it was mailed to Cooking Altchar.
KEEP_DRINK = [1645]  # Moonberry Juice
# Sharpening stones buff the warrior's weapon - never vendor or mail (Rough, Coarse, Heavy, Solid, Dense, Elemental)
KEEP_WEAPON_BUFF = [2862, 2863, 2871, 7964, 12404, 18262]
AH_OP, AH_TARGET = "Gear to AH", "Invited Undead"  # the AH character
AH_GROUPS = [BOOPHIE + "`Gear"]  # BoE gear only; mats stay manual (selling them is the user's call)
AH_MIN = "10s"
# Whole item kinds mailed to the AH char (all of them, any char) and posted there with SELL_OP.
# Mage "Comprehension" scrolls (SoD runes reused on Forever, icon 237446): useless to non-mages.
# IDs from the TSM item cache; 213548 / 213564 are in AppData near them but unnamed - not added.
AH_ITEMS_PREFIX, AH_ITEMS_OP = "AH - ", "Items to AH"
AH_ITEMS = {"Mage Scrolls": [211780, 211784, 211785, 211786, 211787, 211853, 211854, 211855,
                             213543, 213544, 213545, 213546, 213547, 281015, 281016, 281017, 281018],
            # Ornate Bronze, Heavy Bronze, Iron, Strong Iron, Steel, Reinforced Steel, Mithril, Thorium, Eternium
            "Lockboxes": [4632, 4633, 4634, 4636, 4637, 4638, 5758, 5759, 5760]}
AH_ITEMS_MAIL_ONLY = ["Lockboxes"]  # mailed to the AH char but not posted (no Auctioning op)
# Auctioning op on the storage groups of professions the user chose to sell (Tailoring postponed,
# 2026-11-20). #Default undercuts down to 25% of market - too cheap for dumping 500 Silk.
SELL_OP, SELL_ROUTES = "Sell Mats", ["Tailoring"]
MKT = "first(dbmarket,dbregionmarketavg)"
SELL_PRICES = {"minPrice": f"max(0.8*{MKT},vendorsell)", "normalPrice": MKT,
               "maxPrice": f"1.5*{MKT}", "postCap": "200"}  # 200 per post scan: sell big stacks in batches

# Potions are never mailed (the old "Potions to AH" cap left the mains potionless, dropped
# 2026-11-23): every tier of the kinds an account's main uses sits in KEEP_GROUP (no ops). Kinds
# the main doesn't use stay in their Boophie group. The old groups/ops are still cleaned up by prefix.
POTION_PREFIX, POTION_OP_PREFIX = "Potions - ", "Potions to AH"
POTIONS = {  # kind -> item ids, lowest tier first
    "health": [118, 858, 929, 1710, 3928, 13446],
    "mana": [2455, 3385, 3827, 6149, 13443, 13444],
}
POTION_KINDS = {"120675253#1": ["health"], "120675253#2": ["health", "mana"]}  # warrior / priest


MAX_AUTO_QUALITY = 2  # green; blue and better is never vendored or mailed automatically (unknown quality = keep)
NOT_ABOVE_GREEN = f"ifgt(first(itemquality, 3), {MAX_AUTO_QUALITY}, 10000, "  # TSM ItemQuality: 2 green, 3 blue


def vendor_keep_qty(outgrown_level):
    """Non-gear groups. TSM custom string: 0 = sell the whole stack, 10000 = keep it."""
    keep, sell = "10000", "0"
    no_ah_data = f"ifgte(first(requiredlevel, 0), 1, 0c, 9999g)"  # unknown market: sell outgrown gear, keep the rest
    return (NOT_ABOVE_GREEN + f"ifgt(first(requiredlevel, 0), {outgrown_level}, {keep}, "
            f"ifgte(first(vendorsell, 0c), 0.8 * first(dbmarket, dbregionmarketavg, {no_ah_data}), {sell}, "
            f"iflt(first(dbregionsalerate, 1), 0.3, {sell}, {keep}))))")


def gear_vendor_keep_qty(outgrown_level):
    """Boophie Gear groups, BoE only (op has sellSoulbound = false; soulbound greens are judged by
    the PawnJunk addon). Sells outgrown green-or-lower gear unless "Gear to AH" mails it."""
    keep, sell = "10000", "0"
    market = "first(dbmarket, dbregionmarketavg, 0c)"
    return (NOT_ABOVE_GREEN + f"ifgt(first(requiredlevel, 0), {outgrown_level}, {keep}, "
            f"iflt({market}, {AH_MIN}, {sell}, "
            f"iflt(first(dbregionsalerate, 0), 0.3, {sell}, "
            f"ifgte(first(vendorsell, 0c), 0.8 * {market}, {sell}, {keep})))))")


def ah_keep_qty(outgrown_level):
    """Mailing keepQty: 0 = mail the stack to the AH char, 10000 = keep. Exact complement of
    gear_vendor_keep_qty on outgrown green-or-lower gear: worth >= AH_MIN, sells (rate >= 30%), and
    vendor < 80% of market. Soulbound gear is never mailed (TSM counts only mailable bag items)."""
    keep, send = "10000", "0"
    market = "first(dbmarket, dbregionmarketavg, 0c)"
    return (NOT_ABOVE_GREEN + f"ifgt(first(requiredlevel, 0), {outgrown_level}, {keep}, "
            f"iflt({market}, {AH_MIN}, {keep}, "
            f"iflt(first(dbregionsalerate, 0), 0.3, {keep}, "
            f"ifgte(first(vendorsell, 0c), 0.8 * {market}, {keep}, {send})))))")


def account_mains():
    """account dir -> (highest-level character, its level).

    Characters come from BagBrother, levels from NovaInstanceTracker: on a real logout BagBrother saves a
    wrong level on Forever (warrior 66 / priest 42 at real level 48, 2026-11-28), right only after /reload.
    BagBrother's level is the fallback when NovaInstanceTracker doesn't know the character."""
    lua = ('dofile(arg[1]) for _, chars in pairs(BrotherBags or {}) do if type(chars) == "table" then '
           'for n, d in pairs(chars) do if type(d) == "table" and tonumber(d.level) then print(n .. "\\t" .. d.level) end '
           'end end end')
    mains = {}
    for bb in ROOT.glob("WTF/Account/*/SavedVariables/BagBrother.lua"):
        out = subprocess.run(["lua", "-", str(bb)], input=lua, capture_output=True, text=True).stdout
        chars = {n: int(l) for n, _, l in (line.partition("\t") for line in out.splitlines())}
        nit = bb.with_name("NovaInstanceTracker.lua")
        if nit.exists():
            txt = nit.read_text(encoding="utf-8", errors="ignore")
            for m in re.finditer(r'\["level"\] = (\d+),', txt):
                names = re.findall(r'\n\["([A-Z][^"]+)"\] = \{', txt[max(0, m.start() - 4000):m.start()])
                if names and names[-1] in chars:
                    chars[names[-1]] = int(m.group(1))
        mains[bb.parent.parent.name] = max(chars.items(), key=lambda c: c[1], default=("", 0))
    return mains


def tsm_items(path):
    """item id -> group path from a TradeSkillMaster.lua."""
    lua = 'local env={} assert(load(io.open(arg[1]):read("a"):gsub("\\r",""),"sv","t",env))() ' \
          'for k,v in pairs(env.TradeSkillMasterDB["p@Default@userData@items"]) do print(k:match("^i:(%d+)$"), v) end'
    out = subprocess.run(["lua", "-", str(path)], input=lua, capture_output=True, text=True, check=True).stdout
    return {int(a): b for a, b in (l.split("\t", 1) for l in out.splitlines()) if a != "nil"}


def boophie_groups():
    """Original Boophie item -> group map (falls back to account #1 if the Anniversary repo is missing)."""
    src = BOOPHIE_SRC if BOOPHIE_SRC.exists() else ta.TSM_SV
    return {i: g for i, g in tsm_items(src).items() if g.startswith(BOOPHIE)}


def classify():
    ta.CHAR_PROFS = ta.load_char_professions()
    skill = {p: ta.best_skill(p) for p in PROFS}
    recipes, names, btype = ta.load_recipes(), ta.load_names(), boophie_groups()
    used, used_profs = {}, {}  # item -> [reason], {professions}
    for iid, uses in recipes.items():
        for u in uses:
            s = skill.get(u["prof"])
            if s is None or u["grey"] <= s:
                continue  # not our profession, or the recipe is grey already
            used.setdefault(iid, []).append(f'{u["prof"]} {u["recipe"]} ({u["learn"]})')
            used_profs.setdefault(iid, set()).add(u["prof"])
    # Ore follows its bar (smelting recipes), even when the smelt itself is grey
    pat = re.compile(r'\[(\d+)\]\s*=\s*\{\s*(\d+),\s*7,\s*\d+,\s*\d+,\s*\d+,\s*\{([^}]*)\}')
    for _spell, product, reag in pat.findall(ta.ATLAS_RECIPES.read_text(encoding="utf-8")):
        product = int(product)
        if product in used:
            for r in (int(x) for x in reag.split(",") if x.strip()):
                used.setdefault(r, []).append(f"smelts into {names.get(product, product)}")
                used_profs.setdefault(r, set()).add("Mining")

    route = {}  # item -> (route, reason)
    for iid, g in btype.items():  # material types that have a home, used or not
        sub = g.split("`")[2] if g.startswith(BOOPHIE + "`[Materials]`") else None
        if sub in TYPE_ROUTE and iid not in route:
            route[iid] = (TYPE_ROUTE[sub], f"type {sub}")
    for iid, why in used.items():
        if iid in route:
            continue
        if iid not in btype and re.search(r"\b(Hide|Leather|Scales?)$", names.get(iid, "")):
            route[iid] = ("Skinning", "Forever leather/hide (by name)")  # Boophie doesn't know Forever items
            continue
        profs = used_profs.get(iid, set())
        r = PROF_ROUTE.get(next(iter(profs))) if len(profs) == 1 else None
        route[iid] = (r or "Storage", why[0])
    # Leatherworking-only mats (feathers, salts...) go with the leather to the skinning alt, although
    # nobody here levels Leatherworking
    for iid, uses in recipes.items():
        if iid not in route and uses and all(u["prof"] == "Leatherworking" for u in uses):
            route[iid] = ("Skinning", f'Leatherworking-only: {uses[0]["recipe"]} ({uses[0]["learn"]})')
    # Everything else that is a crafting mat (Boophie [Materials], or any recipe uses it) -> general storage
    for iid, g in btype.items():
        if iid not in route and g.startswith(BOOPHIE + "`[Materials]`"):
            route[iid] = ("Storage", "other crafting mat (" + g.split("`")[-1] + ")")
    for iid, uses in recipes.items():
        if iid not in route and uses:
            route[iid] = ("Storage", f'other crafting mat: {uses[0]["prof"]} {uses[0]["recipe"]}')
    # Consumables stay where they are (potions, food, drinks are used, not stored) - except Cooking
    # reagents: Boophie files raw fish (Raw Rockscale Cod...) under {Consumables}`Food
    cook_mats = set()
    for iid in [i for i in route if btype.get(i, "").startswith(CONSUMABLES)]:
        if "Cooking" in used_profs.get(iid, ()):
            route[iid] = ("Cooking", route[iid][1])
            cook_mats.add(iid)
        else:
            del route[iid]
    for iid, name in scarce_items(recipes).items():  # last word: scarce mats have their own alt, used by a recipe or not
        route[iid] = ("Scarce", "Forever scarce material")
        names.setdefault(iid, name)
    return skill, names, btype, route, cook_mats


def lua_lit(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, dict):
        return "{" + "".join(f"[{lua_lit(k)}] = {lua_lit(x)}," for k, x in v.items()) + "}"
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"'
    return str(v)


LUA_APPLY = r'''
local path, plan_path = arg[1], arg[2]
local f = assert(io.open(path, "rb")); local src = f:read("a"); f:close()
local crlf = src:find("\r\n", 1, true) ~= nil
local env = {}; assert(load(src:gsub("\r", ""), "sv", "t", env))()
local plan = assert(load("return " .. assert(io.open(plan_path)):read("a")))()
local db = env.TradeSkillMasterDB
local P = "p@Default@userData@"
local items, groups, ops = db[P .. "items"], db[P .. "groups"], db[P .. "operations"]
local function starts(s, p) return type(s) == "string" and s:sub(1, #p) == p end

-- drop everything a previous run created
for name in pairs(ops.Mailing) do
  if starts(name, plan.op_prefix) or starts(name, plan.potion.op_prefix) then ops.Mailing[name] = nil end
end
for name in pairs(groups) do
  if starts(name, plan.prefix) or starts(name, plan.potion.prefix) or starts(name, plan.ah_items.prefix)
    or name == plan.keep_group then groups[name] = nil end
end
local restored = 0
for k, v in pairs(items) do
  if v == plan.keep_group then items[k] = nil end
  if starts(v, plan.prefix) or starts(v, plan.potion.prefix) or starts(v, plan.ah_items.prefix) then
    local id = tonumber(k:match("^i:(%d+)$"))
    items[k] = id and plan.restore[id] or nil
    if items[k] then restored = restored + 1 end
  end
end
-- operations + groups (keep Boophie sniping/shopping on the moved mats)
for group, r in pairs(plan.routes) do
  ops.Mailing[r.op] = { ignoreFactionrealm = {}, restock = false, maxQty = "10", relationships = {},
    maxQtyEnabled = false, target = r.target, ignorePlayer = {}, restockSources = { guild = false, bank = false },
    keepQty = "0" }
  -- override = true everywhere: a top-level group without it inherits the base group's ops
  groups[group] = { Mailing = { r.op, override = true }, Sniper = { "Boophie Snipe", override = true },
    Shopping = { "#Default", override = true }, Auctioning = { override = true }, Crafting = { override = true },
    Warehousing = { override = true }, Vendoring = { override = true } }
end
-- Auctioning op for the sold professions' groups: copy of #Default with market-based prices
local s = {}
for k, v in pairs(assert(ops.Auctioning["#Default"], "no #Default Auctioning op")) do s[k] = v end
s.ignoreFactionrealm, s.ignorePlayer, s.relationships = {}, {}, {}
for k, v in pairs(plan.sell.prices) do s[k] = v end
ops.Auctioning[plan.sell.op] = s
for _, group in pairs(plan.sell.groups) do groups[group].Auctioning = { plan.sell.op, override = true } end
local moved, skipped = 0, 0
for id, group in pairs(plan.items) do
  local key = "i:" .. id
  if starts(items[key], plan.skip) and not plan.cook_mats[id] then skipped = skipped + 1
  else items[key] = group; moved = moved + 1 end
end

-- vendoring: junk op + gear op, rule lives in keepQty (invalid formula -> keepQty nil -> nothing sold)
local function vendor_op(keep_qty, soulbound)
  return { ignoreFactionrealm = {}, ignorePlayer = {}, relationships = {},
    enableBuy = false, enableSell = true, sellSoulbound = soulbound, sellAfterExpired = "0",
    keepQty = keep_qty, restockQty = "0",
    restockSources = { alts = false, ah = false, bank = false, guild = false, alts_ah = false, mail = false },
    vsMarketValue = "dbmarket", vsMaxMarketValue = "0c", vsDestroyValue = "dbmarket", vsMaxDestroyValue = "0c" }
end
ops.Vendoring[plan.vendor.op] = vendor_op(plan.vendor.keep_qty, true)
-- soulbound gear is PawnJunk's job (Pawn compares it with what you wear); TSM only sells BoE gear
ops.Vendoring[plan.vendor.gear_op] = vendor_op(plan.vendor.gear_keep_qty, false)
groups[plan.keep_group] = { Mailing = { override = true }, Sniper = { override = true }, Shopping = { override = true },
  Auctioning = { override = true }, Crafting = { override = true }, Warehousing = { override = true },
  Vendoring = { override = true } }
for id in pairs(plan.keep_items) do items["i:" .. id] = plan.keep_group end
local vendored = 0
for name, g in pairs(groups) do
  if name == "" then
    -- ungrouped items: TSM can't tell buff food from junk (Hot Lion Chops got sold), so no vendoring
    g.Vendoring = {}
  elseif starts(name, plan.boophie) then
    local off = false
    for _, p in ipairs(plan.no_vendor) do if starts(name, p) then off = true end end
    local gear = false
    for _, p in ipairs(plan.ah.groups) do if starts(name, p) then gear = true end end
    g.Vendoring = off and { override = true } or { gear and plan.vendor.gear_op or plan.vendor.op, override = true }
    if not off then vendored = vendored + 1 end
  end
end
print(string.format("vendoring on %d groups, keepQty = %s", vendored, plan.vendor.keep_qty))

-- AH: mail outgrown, sellable BoE gear to the AH char (rule in keepQty: invalid -> op skipped)
ops.Mailing[plan.ah.op] = { ignoreFactionrealm = {}, restock = false, maxQty = "10", relationships = {},
  maxQtyEnabled = false, target = plan.ah.target, ignorePlayer = {}, restockSources = { guild = false, bank = false },
  keepQty = plan.ah.keep_qty }
local ah = 0
for name, g in pairs(groups) do
  local on = false
  for _, p in ipairs(plan.ah.groups) do if starts(name, p) then on = true end end
  if on then g.Mailing = { plan.ah.op, override = true }; ah = ah + 1 end
end
print(string.format("AH mail on %d groups -> %s", ah, plan.ah.target))

-- whole item kinds -> AH char, posted there with the market-based sell op
ops.Mailing[plan.ah_items.op] = { ignoreFactionrealm = {}, restock = false, maxQty = "10", relationships = {},
  maxQtyEnabled = false, target = plan.ah.target, ignorePlayer = {}, restockSources = { guild = false, bank = false },
  keepQty = "0" }
local ah_items = 0
for group, ids in pairs(plan.ah_items.groups) do
  groups[group] = { Mailing = { plan.ah_items.op, override = true }, Sniper = { override = true },
    Shopping = { override = true }, Auctioning = { plan.sell.op, override = true }, Crafting = { override = true },
    Warehousing = { override = true }, Vendoring = { override = true } }
  for _, g in pairs(plan.ah_items.mail_only) do if g == group then groups[group].Auctioning = { override = true } end end
  for _, id in pairs(ids) do items["i:" .. id] = group; ah_items = ah_items + 1 end
end
print(string.format("AH items: %d grouped -> %s", ah_items, plan.ah.target))

-- serializer in the client's SavedVariables style
local out = {}
local function w(s) out[#out + 1] = s end
local function val(v)
  local t = type(v)
  if t == "string" then return string.format("%q", v):gsub("\\\n", "\\n")
  elseif t == "number" then
    if math.type(v) == "integer" then return string.format("%d", v) end
    if v ~= v or v == math.huge or v == -math.huge then return "0" end
    return string.format("%.17g", v)
  else return tostring(v) end
end
local function ser(t)
  w("{\n")
  local n = #t
  for i = 1, n do
    local v = t[i]
    if type(v) == "table" then ser(v); w(",\n") else w(val(v) .. ",\n") end
  end
  local keys = {}
  for k in pairs(t) do
    if not (math.type(k) == "integer" and k >= 1 and k <= n) then keys[#keys + 1] = k end
  end
  table.sort(keys, function(a, b)
    if type(a) == type(b) then return a < b end
    return type(a) == "number"
  end)
  for _, k in ipairs(keys) do
    w("[" .. val(k) .. "] = ")
    local v = t[k]
    if type(v) == "table" then ser(v); w(",\n") else w(val(v) .. ",\n") end
  end
  w("}")
end
w("\n")
for _, g in ipairs({ "TradeSkillMasterDB", "TSMItemInfoDB" }) do
  if env[g] ~= nil then w(g .. " = "); if type(env[g]) == "table" then ser(env[g]) else w(val(env[g])) end; w("\n") end
end
local text = table.concat(out)
assert(load(text, "check", "t", {}))  -- must still parse
if crlf then text = text:gsub("\n", "\r\n") end
f = assert(io.open(path, "wb")); f:write(text); f:close()
print(string.format("grouped %d items, skipped %d consumables (%d old assignments reset)", moved, skipped, restored))
'''


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dry-run", action="store_true", help="only print the classification")
    ap.add_argument("--force", action="store_true", help="write although Wow.exe runs (all chars at character select)")
    args = ap.parse_args()

    skill, names, btype, route, cook_mats = classify()
    print("Skills: " + ", ".join(f"{p} {s}" for p, s in skill.items()))
    inv = ta.load_inventory()
    mains = account_mains()
    for r, (target, _op) in ROUTES.items():
        ids = [i for i, (rr, _) in route.items() if rr == r]
        owned = sorted((i for i in ids if i in inv), key=lambda i: names.get(i, ""))
        print(f"\n{PREFIX}{r} -> {target}: {len(ids)} items in group, {len(owned)} owned")
        for i in owned:
            where = ", ".join(f"{w} {n}" for w, n in sorted(inv[i]["where"].items()))
            print(f"  {names.get(i, f'item {i}')} ({i}) - {where} | {route[i][1]}")
    if args.dry_run:
        return
    if not args.force and subprocess.run(["pgrep", "-f", "Wow.exe"], capture_output=True).returncode == 0:
        sys.exit("\nWoW is running - close all clients first (TSM overwrites the file on logout).")

    keep_items = {i: True for i in [*ta.TOOLS, *ta.CLASS_REAGENTS, HEARTHSTONE, *KEEP_FOOD, *KEEP_DRINK, *KEEP_WEAPON_BUFF]}
    for i in keep_items:
        route.pop(i, None)
    potion_items = {acc: [i for k in kinds for i in POTIONS[k]] for acc, kinds in POTION_KINDS.items()}
    levels = {acc: lvl for acc, (_name, lvl) in mains.items()}
    for sv in sorted(ROOT.glob("WTF/Account/*/SavedVariables/TradeSkillMaster.lua")):
        acc = sv.parent.parent.name
        outgrown = max(0, levels.get(acc, 0) - OUTGROWN_GAP)
        acc_keep = {**keep_items, **{i: True for i in potion_items.get(acc, [])}}
        potion = {"prefix": POTION_PREFIX, "op_prefix": POTION_OP_PREFIX}  # cleanup of the old potion cap
        plan = {"prefix": PREFIX, "op_prefix": OP_PREFIX, "skip": CONSUMABLES, "restore": btype,
                "cook_mats": {i: True for i in cook_mats}, "potion": potion,
                "routes": {PREFIX + r: {"target": t, "op": OP_PREFIX + o} for r, (t, o) in ROUTES.items()},
                "items": {i: PREFIX + r for i, (r, _) in route.items()},
                "keep_group": KEEP_GROUP, "keep_items": acc_keep, "boophie": BOOPHIE,
                "no_vendor": {n + 1: p for n, p in enumerate(NO_VENDOR)},
                "vendor": {"op": VENDOR_OP, "keep_qty": vendor_keep_qty(outgrown),
                           "gear_op": GEAR_VENDOR_OP, "gear_keep_qty": gear_vendor_keep_qty(outgrown)},
                "sell": {"op": SELL_OP, "prices": SELL_PRICES,
                         "groups": {n + 1: PREFIX + r for n, r in enumerate(SELL_ROUTES)}},
                "ah": {"op": AH_OP, "target": AH_TARGET, "keep_qty": ah_keep_qty(outgrown),
                       "groups": {n + 1: g for n, g in enumerate(AH_GROUPS)}},
                "ah_items": {"prefix": AH_ITEMS_PREFIX, "op": AH_ITEMS_OP,
                             "mail_only": {n + 1: AH_ITEMS_PREFIX + g for n, g in enumerate(AH_ITEMS_MAIL_ONLY)},
                             "groups": {AH_ITEMS_PREFIX + g: {n + 1: i for n, i in enumerate(ids)}
                                        for g, ids in AH_ITEMS.items()}}}
        tmp = tempfile.NamedTemporaryFile("w", suffix=".lua", delete=False)  # plan as a Lua table literal
        tmp.write(lua_lit(plan)); tmp.close()
        bak = sv.with_suffix(".lua.mailmats.bak")
        bak.write_bytes(sv.read_bytes())
        r = subprocess.run(["lua", "-", str(sv), tmp.name], input=LUA_APPLY, capture_output=True, text=True)
        Path(tmp.name).unlink()
        print(f"{acc} (highest level {levels.get(acc, 0)}, outgrown <= {outgrown}): " + (r.stdout.strip() or r.stderr.strip()))
        if r.returncode:
            bak.replace(sv)
            sys.exit("failed - restored backup")


if __name__ == "__main__":
    main()
