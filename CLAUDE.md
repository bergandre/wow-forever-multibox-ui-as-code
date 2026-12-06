# WoW Forever addon settings

## Rule: keep this file current

Knowledge about this repo lives **in this repo**, not only in chat or personal memory. Whenever you
change or discover something a future session would need, update this file (or a doc it links to)
in the same session, before finishing:

- custom addon settings you set or edited (which addon, which profile/keys, what and why)
- symlinks / linkages between accounts, characters, installs or repos
- copies of settings from other installs (source → target, any renames)
- addons installed, removed or rejected, and why
- quirks of the Forever client or an addon version that cost time to find out

Keep entries short and factual; replace outdated entries instead of appending contradictions.

This repo IS the live game UI: the WoW Forever install links its folders here.

```
bottles/bottleNetV12/drive_c/Program Files (x86)/World of Warcraft/_forever_/
  Interface -> ~/repositories/wow-forever-addon-settings/Interface
  WTF       -> ~/repositories/wow-forever-addon-settings/WTF
```

After a WoW reinstall (last: 2026-11-18) the client recreates empty `Interface`/`WTF` dirs: with
WoW closed, move them aside and recreate both symlinks (`ln -s ~/repositories/.../Interface Interface`).
The repo's `Config.wtf` replaces the fresh default one.
WoW runs from **native Bottles** (Arch package, not flatpak; `bottles-cli run -b bottleNetV12 -p Battle.net`,
bottle in `~/.local/share/bottles/bottles/bottleNetV12`, runner ge-proton). In the bottle,
`Program Files (x86)/World of Warcraft` is a symlink to `/dataSSD/Games/World of Warcraft` (the real install).
If Bottles is ever the flatpak again, the sandbox must see the repos (`flatpak override --user
com.usebottles.bottles --filesystem=~/repositories/wow-forever-addon-settings
--filesystem=~/repositories/wow-screenshots`), else the game shows no addons.

**TSM Desktop App** = native Linux AppImage (since 1.0.x; feed
`desktop-backend.tradeskillmaster.com/app-updates/release/latest-linux.yml`):
`~/Applications/TradeSkillMaster-<ver>.AppImage`, symlink `TradeSkillMaster.AppImage`, command `tsm`
(`~/.local/bin`). Config `~/.config/tradeskillmaster/TSM.cfg`: `wowPath` = `/dataSSD/Games/World of Warcraft`
(the folder holding `_forever_`; was `~/Games/Wow` before the 2026-11-18 reinstall, edit with the app
closed). It writes `TradeSkillMaster_AppHelper/AppData.lua` (Forever-EU prices). Autostart entry is
created by the app itself (`runAtStartup`). The Wine/legacy installer in the bottle never worked.

**CurseForge app** = native AppImage: `~/Applications/CurseForge-<ver>.AppImage`, symlink `CurseForge.AppImage`,
command `curseforge` (`~/.local/bin`), launcher `curseforge.desktop`. Its self-update downloads the new versioned
file and deletes the old one, leaving the symlink dangling (2026-12-02, 1.327 → 1.328: app "gone") — repoint it:
`ln -sfn CurseForge-<new>.AppImage ~/Applications/CurseForge.AppImage`. TSM's update instead replaced the symlink
with the real file `TradeSkillMaster.AppImage`, so `tsm` kept working.

Edits here hit the game directly. Client: WoW Forever, `## Interface: 16001` (game ver 1.60.x);
many addons ship one TOC for 11509 / 16001 / 20506. Install addons via the CurseForge app with
the **Forever** flavor selected; not every Classic addon exists for Forever (e.g. Cell does not).

## Accounts and characters (realm folder `93`)

| Account dir      | Characters                                   | Role |
|------------------|----------------------------------------------|------|
| `120675253#1`    | Karums-Warrior (main), Opikol-*, Berg-Andre… | Warrior (Arms) |
| `120675253#2`    | Karums-Priest, Gniloe-Forever, Hypr-Land     | Healer in the multibox duo |
| `120675253#3`    | Invited-*, Tailoring/Mining/Skinning/Cooking/Scarcemats-Altchar, Herbalism-Altchair | storage alts (mail routing) |

Warrior + priest are multiboxed together (dungeons as a duo). Priest macros use `focus` = warrior.
Hyper + key → the WoW on the top monitor (DP-2) is done by Hyprland: `~/repositories/dotfiles/hypr/wow.lua`
(focus target → send key → focus back). Mouse input can't be forwarded, so it arrives as keys
(`send_as`): mouse back/forward → F5/F6 (F11/F12 until 2026-11-23, now the wheel tilt in WoW), hyper + wheel up/down → PAGEUP/PAGEDOWN (since 2026-11-23;
Hyprland's `mouse_down` = wheel up). If hyper keys stop working: check
`$XDG_RUNTIME_DIR/hypr/*/hyprland.log` for `Lua error`, run `hyprctl reload` to reset the script state.
Stuck `cursor:no_warps = true` = a send job died halfway (fixed 2026-11-17 with pcall + `finish()`).
Binds dead until a restart (2026-11-22): the bottom WoW (under the cursor) grabs keyboard focus back
within ~30 ms even with `follow_mouse = 0` (likely a Wine cursor clip); it only lets go once the
cursor leaves it. `wow.lua` now moves the cursor onto the target when focus is taken (`pull_focus`)
and puts it back in `finish()`. Debug: `touch /tmp/wow-trace.on` → `/tmp/wow-trace.log`.
Single monitor (TV, DP-2 unplugged; since 2026-11-23): no WoW on the top monitor → the target is the
other WoW than the focused one (remembered for presses from non-WoW windows). Both WoWs must be
**stacked on one workspace** as same-size floating windows (hyper + F6 in the WoW to play does it):
focusing a window on a hidden workspace shows that workspace, while focusing a floating window under
another one doesn't raise it (tested). Needs `follow_mouse = 0` during the send (the script sets it),
else the top WoW takes focus straight back.
`hyprctl dispatch` with the Lua config takes a Lua function: `hyprctl dispatch 'function() … end'`.
WoW on a hidden workspace stalls (no frames → Vulkan present blocks → movement/loading freeze):
fixed in `dotfiles/hypr/hyprland.lua` with window rule `render_unfocused = true` (class
`steam_proton`, title `World of Warcraft`) + `misc.render_unfocused_fps = 60` (default 15).

## Editing SavedVariables safely

- `WTF/Account/<acc>/SavedVariables/<Addon>.lua` = account-wide, `.../93/<Char>/SavedVariables/` = per-char.
- The game writes SavedVariables on **logout and on `/reload`** — `/reload` saves the in-memory
  state first, so it overwrites file edits. Before editing a file: that account's characters must be
  at **character select** (or the client closed). Check with `pgrep -fa Wow.exe` (3 clients usual).
- Validate after editing: `luac -p file.lua` and
  `lua -e "dofile('file.lua') ..."` to inspect tables.
- Profile keys: Grid2 and Plater both use `"Karums Priest"` (space, no realm) on Forever.
- `link-ui-settings.sh`: symlinks shared addon SavedVariables from `#1` into `#2`/`#3`
  (list `SHARED`). Run with WoW closed. Grid2 and Plater are NOT in that list (per-account files).
- Settings changed in-game survive addon updates (they live in SavedVariables, not in the addon folder).

## Healing / UI setup (Nov 2026)

- **Grid2** = party/raid frames (HealBot was tried, didn't show frames; Cell not on Forever).
  Custom statuses in priest + warrior profiles (warrior is a copy of priest):
  `buff-Renew-mine` (green) / `buff-Renew-other` (gray) on `corner-renew` (top-left);
  `buff-PWShield` (yellow) then `debuff-WeakenedSoul` (red) on `corner-shield` (top-right) —
  empty corner = can shield. Debuff center icons maxIcons=3, generic buffs bottom-left.
  Grid2 here is the "midnight" port: statuses `mbuff`/`mbuffs`/`mdebuffs` with `auras = {spellIDs}`
  (list all ranks) and `aura_filter.filter` = Blizzard filter string. Caster filter is only
  `PLAYER` / `!PLAYER` — no filtering by caster name.
  **Quirk:** a single `icon` indicator uses only its highest-priority aura status
  (`GridIndicatorAuras.lua` `GetStatusAurasFilter`); lower ones mapped to it are ignored. So
  mine/other on one corner doesn't work (Weakened Soul under PW:Shield is likewise dead). Warrior's
  `corner-renew` therefore maps only `buff-Renew-other`, filter `HELPFUL` (any caster), green.
- **Plater** = nameplates. Profiles copied from the Anniversary repo; `Default` = old paladin
  profile `FreamhOld`, old Default kept as `Default (TBC)`. Execute range: built-in mod
  **Forever = Plater "midnight" code path** (`DF.IsForeverWow()` → `IS_WOW_PROJECT_MIDNIGHT`,
  plus the new aura-container API). Consequences:
  - `unitFrame.InExecuteRange` is never set → builtin `Execute Range [Plater]` mod does nothing
    (disabled). Custom mod **`Execute Green`** (warrior, `hook_data`) wraps
    `Plater.GetHealthCutoffValue` to force a 20% range and recolors Plater's own execute zone
    texture (`healthBar.executeRange`, faded in by Plater only in range) green on OVERLAY;
    `health_cutoff_alpha = 0.85`. Not yet confirmed in-game.
  - Aura tracklist matches **by spell ID only** — by-name entries (`[id] = true`) don't work.
    `aura_tracker.debuff_tracked` (any caster, tracking stays **Automatic**) lists every rank with
    `= false`: warrior = SW:P ranks; priest = Rend + Sunder Armor ranks.
  - Builtin mod `Players Targeting a Target [Plater]` spams errors (GUIDs are "secret" values,
    comparing them taints) → disable it in every profile.
  - Global `GetSpellInfo` doesn't exist on Forever (use `C_Spell.GetSpellInfo` in `/run` tests).
  - Inside instances the player position is hidden: `UnitPosition` → nil (only instance ID),
    `C_Map.GetBestMapForUnit` → nil, and `GetPlayerFacing` → nil too (tested 2026-12-06 in instance 229,
Blackrock Spire), so dead reckoning from facing + speed is out as well. No addon can record a dungeon
route (tested 2026-11-17) — **but the combat log file has positions**: with `/console advancedCombatLogging 1`
then `/combatlog` (two separate chat lines; typed on one line the CVar became `"1/combatlog"`), each event in
`_forever_/Logs/WoWCombatLog-<date>.txt` carries the advanced unit's world `x,y,uiMapID(0),facing`
(e.g. `SWING_DAMAGE_LANDED` on the player = player position; tested 2026-12-06, BRS, log version 22).
  Threat colors (`tank.colors` / `dps.colors`): gray = fine (tank holds it), orange = act,
  yellow = threat switching, teal = (DPS/healer) mob is on someone else / the warrior. `tank_threat_colors` forces tank colors on Classic clients (auto-detect = Defensive
  Stance only): warrior `true` (tanks the duo in Battle Stance), priest `false`. Warrior macro
  `/run Plater.ToggleThreatColorMode()` flips tank↔DPS colors in groups with a real tank (works).
  Plater files were edited with a load→modify→serialize Lua script (keeps data exact; never
  format numbers with `%q` on Lua 5.4+, it writes hex floats).
  **Quirk:** edits to Plater.lua got overwritten twice by a client that was still in-world on
  that account (priest copy; warrior edit at 16:08). Before editing, confirm the account just did
  a full logout save: `find WTF/Account/<acc>/SavedVariables -name '*.lua' -mmin -15 | wc -l`
  should be ~40+. After the next login/logout, re-check the values are still there.
- **TitanVertical** (custom, `Interface/AddOns/TitanVertical`, 2026-11-19): Titan has no vertical
  bars, so this hooks `Titan_G.bars.Justify` and re-stacks the **Top bar's** plugins in a column
  centered on the left screen edge (Waybar is on the overlay layer and covers the top of fullscreen
  WoW), on the Top bar's skin: stone body tiled at native scale + gold-line border (top/right/bottom). The Top bar stays on for Titan (keeps buffs/minimap
  pushed down) but is set invisible + click-through. Relies on Titan internals (9.2.5).
- **Edit Mode exists on Forever** (layouts in `edit-mode-cache-account.txt`, system 6 = AuraFrame):
  buffs/debuffs are moved in Esc → Edit Mode (Buff Frame / Debuff Frame), no Raven-like addon
  needed. No installed addon repositions `BuffFrame` (checked 2026-11-22).
- **LayerSwap** (1.14.69) is patched locally (2026-11-22, reapplied 2026-12-03 after the update from 1.14.45; lines
  marked `-- local edit`, 12 of them, lost on addon update — the patched file is in git, reapply from `git diff`): no hourly-limit hold (`Who.capLeft` → 0, moves still counted), no combat/after-combat/dead/flight
  block (`Who.fightLeft`, `Who.dead`, `Who.fightStart`, `grounded`), `SWAP_COOLDOWN` 10 → 1 s. Hosting permanently off (`setHosting` forces `false`, login no longer
  turns Host on, `LayerSwapDB.hosting = false` at load; since 1.14.69 also `Host.onAfterSwap` (1.14.62: a swap turned Host on
  for 4 min) and `Who.fightInvite` (1.14.59: an open invite was declined when a fight started / on death) return at once). Group and
  instance checks kept (the game can't swap there). Syntax-check with `luac5.1` (Lua 5.5 `luac` rejects
  the stock file).
- Raid marks (Skull/Cross): built-in Keybindings → Raid Target, no macro needed (party sees them).
- Decursive installed for dispels. Clique (click-casting) recommended, not installed yet.
- User prefers existing addons over writing custom ones (a custom PartyAuras addon was tried and dropped).

## Other repos

- `~/repositories/wow_anniversary_tbc` — TBC Anniversary UI (same layout). Old addon settings
  (Plater, UnitFramesPlus, Clique, BigDebuffs…) can be copied from its `WTF`.

## Scripts here

- Profession skills per char: TSM `playerProfessions` misses some (priest's Herbalism + Skinning);
  the complete source is `ZygorGuidesViewerForever.lua` → `SkillsKnown` (level/max) in each account.
  **But** Zygor is disabled on Karums-Warrior/-Priest (seen 2026-11-20), so its `SkillsKnown` is frozen
  (warrior 11.11, priest 18.11) — check the file date. NovaInstanceTracker stores prof names only, no skill.
- `tsm-*.py`, `tsm-export-inventory.lua`, `inventory.json` — TSM analysis/sync (run with WoW closed
  when they write SavedVariables). `tsm-analyze.py --item` for item questions.
- `tsm-wealth.py [-v]` — gold + item value per character (vault note `wealth.md`). Vendor prices
  come from TSM's item cache `TSMItemInfoDB.data` = base64 → raw deflate (`zlib` wbits −15) → CBOR
  array, 15 fields per item (vendorSell = 6th, isBOP = 12th). Equipped gear isn't in TSM data.
- `tsm-mail-mats.py` — profession-mat mail routing for TSM Mailing, written into all 3 accounts'
  TSM (profile `Default`). Storage alts by material type: `Prof Mats - Tailoring` (cloth/bolts/silk
  + Tailoring-only mats) → `Tailoring Altchar`; `- Mining` (ore/stone/bars/gems) → `Mining Altchar`;
  `- Herbs` → `Herbalism Altchair`; `- Skinning` (leather/hides/scales, Forever `*Hide/*Leather/*Scale` items, Leatherworking-only mats) → `Skinning Altchar`;
  `- Cooking` (meat/fish + Cooking-only mats) → `Cooking Altchar`; `- Scarce` (since 2026-11-25: Forever materials with the blue
  "Scarce" tooltip line — detected, not listed: each run reads the Wowhead tooltip of Forever items (id ≥ 200000) from the TSM
  item cache + recipes that aren't in `scarce-cache.json` yet; 9 so far: Stranglevine, Frilled Lichen, Rosecap, Pyrite, Bauxite,
  Pitchblende, Pristine Leather/Hide/Scale; wins over every other route) → `Scarcemats Altchar`; `- Storage` (every other crafting mat, incl. other professions' like
  Alchemy/First Aid) → `Invited Undead` (general unsorted storage). AtlasLoot grey 0 = unknown (most
  Forever recipes): tsm-analyze estimates grey = learn + 100 (shown `~`). Ops are `Mats to <X>`. Nothing auto-routes to the
  crafter: the user doesn't always level professions, so mats wait in storage until fetched. Material types come from the Boophie groups in
  the Anniversary repo's TSM file. TSM keeps items whose target is the current char, so one config
  works everywhere. Boophie `{Consumables}` items are skipped (except Cooking reagents: Boophie files
  raw fish like Raw Rockscale Cod under `{Consumables}`Food`); items leaving our groups go back to
  their Boophie group.
  Potions are never mailed (since 2026-11-23; the old `Potions - Keep/Excess` cap → `Invited Undead`
  left the mains potionless): all tiers of health (account #1) / health + mana (#2) potions sit in
  `Keep - Tools` (`POTION_KINDS`); a run removes the old `Potions - …` groups and `Potions to AH` ops.
  Re-run after skill-ups. `--dry-run` prints the split; `--force` writes
  while Wow.exe runs (only when every account is at character select: SVs load on entering world).
  Same script adds Vendoring op `Vendor Junk` on the base group (ungrouped items) + Boophie
  gear/materials/misc groups (not consumables, recipes, quest items, profession, bags, pets,
  quivers). Sells when RequiredLevel ≤ account's highest char level − 10 (level from NovaInstanceTracker since
  2026-11-28: BagBrother's `level` is wrong after a real logout on Forever — warrior 66 / priest 42 at real 48,
  right only after `/reload` — which pushed the vendor cutoff 18 levels too high; TSM formulas
  can't read player level → re-run after leveling) AND (vendor ≥ 80% AH market, or region sale
  rate < 30%, or outgrown gear with no AH data). `sellSoulbound = true`. Rule sits in `keepQty`
  (0 sell / 10000 keep) because an invalid keepQty sells nothing, while an invalid `vsMarketValue`
  would sell everything. Blue+ (`itemquality` > 2) is never auto-sold or auto-mailed: the user
  handles those. Boophie `Gear` groups use op `Vendor Outgrown Gear` (`sellSoulbound = false`, BoE
  only: outgrown green-or-lower gear is sold unless `Gear to AH` mails it). Soulbound greens are
  the **PawnJunk** addon's job (`Interface/AddOns/PawnJunk`, custom, written 2026-11-19): on a
  vendor visit it lists soulbound green weapons/armor that Pawn's `PawnIsItemAnUpgrade` rates as
  neither upgrade nor best item. Since 2026-11-20 also **BoE** greens (ungrouped BoE gear fell
  through both TSM and PawnJunk, e.g. the priest's Knight's Legguards) when `TSM_API` says the AH
  isn't worth it (same rule as the TSM vendor ops: vendor ≥ 80% market or sale rate < 30%; no TSM →
  BoE kept); `/pawnjunk sell`, `/pawnjunk auto` (per char toggle, default on for new chars),
  max 12 per visit (buyback). It also sells outgrown (req level ≤ yours − 10) **plain food**: Food & Drink
  whose tooltip "Use:" text is only "Restores X health/mana … Must remain seated…"; buff food (Well
  Fed, XP…) is kept; skips `Raw …` and TSM `Prof Mats`/`Keep` items. The TSM base group (ungrouped
  items) has no vendoring since TSM can't tell buff food from junk (it sold Hot Lion Chops).
  Priest's Scrap "Low Consumables" (`consumable = true`) should be off for the same reason. Skips trinkets and 1H/shields under a 2H (and the reverse), which
  Pawn doesn't score. Pawn's `PawnIsInitialized` is a file local: use `PawnIsReady()`. TSM formulas can't call other addons (no public source-registration API).
  Scrap also auto-sells its per-char junk list (`Scrap_CharSets.list`); on 2026-11-19 the priest's
  list held Medium Leather (2319), a kept BS mat and Rough Sharpening Stone (2862).
  Group `Keep - Tools` (also `KEEP_FOOD`: Forever +5% kill-XP food — Hot Lion Chops 3727, Curiously Tasty Omelet 3665 (Boophie `Food` has Auctioning `#Default`, so a Post Scan sold omelets on 2026-11-21); `KEEP_DRINK`: Moonberry Juice 1645, the priest's water, also a Cooking mat so it got mailed to Cooking Altchar (2026-11-22); `KEEP_WEAPON_BUFF`: sharpening stones, the warrior's weapon buff) (profession tools, class reagents, Hearthstone) has
  no ops. TSM top-level groups need `override = true` or they inherit the base group's ops.
  Mailing op `Gear to AH` on Boophie `Gear` groups → `Invited Undead` (the AH char): outgrown gear
  (same cutoff) with AH value ≥ 10s, region sale rate ≥ 30%, vendor < 80% of market (so disjoint
  from the vendor rule). Rule in keepQty (invalid → op skipped). Soulbound gear is never mailed
  (TSM counts mailable bag items only). Mats are deliberately NOT auto-sent to the AH: the user
  decides per profession, mailing from the storage alt by hand. Ungrouped gear isn't covered.
  Professions the user sells (`SELL_ROUTES`, now Tailoring since 2026-11-20) get Auctioning op
  `Sell Mats` on their `Prof Mats - …` group (post from the storage alt): min 80% market, normal
  = market, postCap 200. Without it the Post Scan says "Skipped: No assigned operation" (the
  groups have `override = true` with no Auctioning op; `#Default` would undercut to 25%).
  `AH_ITEMS` = whole item kinds mailed (all, op `Items to AH`) to `Invited Undead` and posted with
  `Sell Mats`: group `AH - Mage Scrolls` = Forever mage Comprehension scrolls (17 IDs from the TSM
  item cache, icon 237446; new scrolls must be added by ID). `AH - Lockboxes` (since 2026-11-28, 9 Classic
  lockbox IDs, Ornate Bronze → Eternium) is in `AH_ITEMS_MAIL_ONLY`: mailed to `Invited Undead`, no Auctioning op.
  On 2026-11-21 `Sell Mats` + the sharpening-stone keep were missing on all accounts (an earlier
  run got overwritten by in-world clients): after a run, check `Sell Mats` exists in each TSM file.
  TSM char names use a space (`Karums Warrior`), not a hyphen.
- `autolooter-skip-food.py` — AutoLooter on all accounts: `lootAll = false`, Type whitelist = every
  type except `Consumable / Food & Drink` (Forever food subtype, verified in game on 2026-11-17 with
  `C_Item.GetItemInfoInstant(117)`), `(Legacy Types)` fallback on all non-Consumable classes,
  ignored items printed with type. AutoLooter only acts when the game's **Auto Loot is off**
  (`Loot(_, autoloot)` returns early otherwise); SpeedyAutoLoot only speeds up Blizzard autoloot.
  BlackList (ignore list) has no enable toggle: it turns on when the list is non-empty.
  The AutoLooter.lua files are per account (not symlinked, despite `link-ui-settings.sh`).
  Catch: a corpse with food left on it can't be skinned until looted by hand.
- WoW skills live in the **`wow` plugin**: `~/.claude/skills/wow/` (dotfiles repo, auto-loads as
  `wow@skills-dir`): `/wow:profession-plan`, `/wow:dungeon-quests`, `/wow:dungeon-cheatsheet`, `/wow:notes`, `/wow:quest-items`, `/wow:talents` (Forever talent trees with hover from method.gg embeds), `/wow:creator-transcripts` (water-free digest of WoW YouTubers' videos); gear option notes (`<Spec>/Weapons.md`) are checked with `notes/gear_options.py --note` (scans FDJ + AtlasLoot, flags missing options). Scripts read this
  repo via `WOW_REPO` (default `~/repositories/wow-forever-addon-settings`). Notes go to the Obsidian
  vault `~/Documents/obsidian/gaming/Wow_FOREVER/` (`wow_forever.md` in its root = table of contents since 2026-11-25, a `dataviewjs` block that builds the tree on its own: fixed sections Characters, Catch-up, Dungeons, Professions, Reference (root notes), Creator videos, then any new top folder; one line per folder = main note (named like the folder) + other notes inline, `notes/` merged into its dungeon, cards + `map/` skipped; one folder per dungeon — multi-wing ones nest: `dungeons/Scarlet Monastery/<Wing>/`, files without prefix — `dungeons/<Dungeon>/` holds only the main note (TLDR + interactive map + links); `notes/` = quests + loot notes, `map/` = map data (boss/trash banner source), image, generated map; `art/`; shared `items/`, `abilities/` (incl. player warrior abilities/talents) and `npcs/` cards — every mention in a note is an icon link to its card (`wow:notes` rule, `linkify.py`); the `wowmap-jump` plugin also opens cards from `data-wm-open` in HTML blocks; since 2026-11-21 also `characters/<Char>/` (hub note with
  a `## Catch-up` table = source of skill/gear numbers, spec folders `<Spec>/` with `Leveling`, `Rotation`, `Weapons` option tables, `Talents` trees — names repeat, so linked by full vault path + alias),
  `professions/<prof>/` (gathering: note + `maps/`, gather-zones writes there; crafting, Blacksmithing since 2026-11-24, Cooking since 2026-11-25 (no `materials.md`):
  `leveling.md` + generated `recipes.md` + `materials.md` (+ hand-written `blacksmithing/imperial-plate.md`, 2026-11-30: Tanaris quest plans, checklist), linked by full vault path — rules and the Wowhead data cache in
  the plugin's `profession-plan/SKILL.md`; shared `merchants-favor.md` (crates on hand, vendors) + `favor-and-reputation.md` (since 2026-11-30: Durotar Supply and Logistics mechanics, standing, plan to Honored); `profession-benchmarks.md` stays in
  `professions/`), `catchup/` (lean `catchup.md` embedding each `<Char>#Catch-up`, plus `PLAN40.md`)). Boss pin clicks → banner need the vault plugin `.obsidian/plugins/wowmap-jump` (notes can't run JS; plain `#id` links get eaten by Obsidian's image click).
  Quest completion is not in SavedVariables; dungeon-quests prints an in-game `/run` check macro.
  Exception: the custom **QuestLedger** addon (`Interface/AddOns/QuestLedger`, 2026-11-19) saves per
  char completed quest IDs, quest log and bag quest items on logout / `/reload` / turn-in; used by
  `/wow:quest-items` (leftover quest items → safe to delete?). **Quirk:** on a real logout (not
  `/reload`) Forever already returns 0 completed quests and empty bags, which wiped the data; since
  2026-11-20 the addon skips a snapshot with 0 completed quests (keeps the last good one).
  Since 2026-11-21 it also saves `actionBars` (slot → `spell:/item:/macro:<name>`, slots 1-180; stance pages
  Battle 73-84, Defensive 85-96, Berserker 97-108). Dual spec keeps bars per spec: only the active spec's set is saved.
  Wowhead Forever (`wowhead.com/forever/item=<id>`) has Forever-only items, but WebFetch/curl can't
  see its quest tabs (JS + bot check): use Claude in Chrome and read `window.g_listviews`.
  Item tooltips do work with plain curl: `nether.wowhead.com/forever/tooltip/item/<id>` (JSON; 621 fetched in a row at
  0.25 s spacing on 2026-11-25, no bot check) — the source of the "Scarce" label.
  Wowhead list pages (`/forever/spells/professions/<prof>`, `/forever/items/recipes/<prof>`) give every recipe with real
  Forever skill colours in one `g_listviews` read. Fetching ~100 item pages in a loop from inside the page tripped the
  "confirm you are human" check (2026-11-24) — one page per navigation only. Even so it appeared after ~40 item pages in a row (2026-11-25): ~30 per session.
  Classic Wowhead (`www.wowhead.com/classic/npc=<id>`, `/classic/zone=<id>`) answers plain curl with the short UA
  `Mozilla/5.0` (a full Chrome UA string gets 403, as does everything under `/forever/`): the NPC page's `abilities`
  listview = the mob's spell IDs, the zone page's `npcs` listview = every mob of a dungeon. Used for Zul'Farrak
  (2026-11-29), which has no method.gg Forever guide (22 dungeons there, none above Uldaman) — `tactics.py` falls
  back to it by itself. Site slugs for ZF: `zulfarrak` (foreverchanges, warcrafttavern Classic). Forever spell
  tooltips of Classic mobs show nonsense damage numbers (Icicle "6552 Frost damage") — don't quote them.
  `forever-xp.com/quests/<id>/` works with plain curl (objectives, chain, route verdict, Forever-only
  quests too; Questie Forever data) — good fallback when Chrome is down; it has no per-item pages
  for quest items (tested 2026-11-23).
  FDJ also ships the client's dungeon maps: `ForeverDungeonJournal/Media/Maps/<Name><floor>.blp` (1024², map area
  1002x668; Pillow reads BLP) — `FDJ.DUNGEON_MAPS` boss pins are fractions of that area (used for Uldaman, 2026-11-24).
  Best local Forever quest data: `Interface/AddOns/ForeverDungeonJournal/Data/Dungeons.lua` (per-dungeon
  quests: faction, givers, levels, rewards, warnings) + `QuestChains.lua` (prereqs, e.g. Horde
  Return of the Ring → Nogg's Ring Redo) — fills Zygor's gaps.
  **RestedXP guides** (all Forever ones, plain text, current version): `Interface/AddOns/RXPGuides/Guides/forever/RestedXP-Skyborne.lua`
  (split on `RXPGuides.RegisterGuide(`, `#group`/`#name`, steps `.accept/.turnin/.abandon <id>`). The guide cache
  in account `RXPGuides.lua` (`RXPDB…guides`, deflate) is stale (v24, old route without Riverglades): don't use it.
  Dungeon steps (`.dungeon ULDA`, `KS`…) only show when that dungeon is ticked in the RXP profile
  (`RXPSettings.profiles[<p>].dungeons`, account file; profiles are per account, so the priest's `Karums Warrior`
  profile in `#2` is NOT the warrior's): 2026-11-26 warrior had DM/SM/ST/ULDA, priest none → guides split.
  Char progress: `93/<Char>/SavedVariables/RXPGuides.lua` → `RXPCData.guideProgress` / `guideMetaData` (route order via `next`).
  Zygor dungeon quest guides skip class quests (e.g. warrior Brutal Armor). `yt-dlp` is installed
  (search works; auto-subs often HTTP 429).
- Session themes: `claude-dungeon` / `claude-prof` (aliases in `dotfiles/zsh/.aliases`) start
  Claude with terminal theme `custom:wow-dungeon` / `custom:wow-profession` (`dotfiles/claude/themes`,
  symlinked to `~/.claude/themes`) via `--settings`, so the global theme stays `auto`. Mod
  `dotfiles/claude/mods/wow-session-theme` (`--plugin-dir`) adds a band above the prompt + desktop look.
- YouTube transcripts that work: Claude in Chrome → open video, expand description, click
  "Show transcript", then `get_page_text`. Caption `baseUrl` fetch returns empty. Skill
  **`/wow:creator-transcripts`** (`~/.claude/skills/wow/skills/creator-transcripts`) automates it (JS that
  puts the transcript as the only page text; the JS tool truncates results at ~1k chars) and
  digests creators' videos without the filler. Channel IDs (Kargoz, Solheim ×2) are in the skill. Chrome has a
  user-set YouTube blocklist policy (`/etc/{opt/chrome,chromium}/policies/managed/block-youtube.json`);
  the user moves it to `/etc/opt/chrome/policies/disabled/` (needs sudo in a real terminal) and
  restarts Chrome.

## Commits

Conventional commits, English. Large `dump` commits of WTF state are normal here.
The repo is **public** (README.md is the public face). Client chat logs (`chat-cache.*`,
`chat-frontend-cache.*`) hold whispers and are gitignored; they were purged from history on 2026-11-15
(filter-branch + force-push). Per-character `Prat-3.0.lua` (chat scrollback, incl. whispers) is
gitignored too and was purged the same way on 2026-11-17; account-wide Prat settings stay tracked.
Keep anything private (chat, emails, real names) out of commits.
