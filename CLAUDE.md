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

Edits here hit the game directly. Client: WoW Forever, `## Interface: 16001` (game ver 1.60.x);
many addons ship one TOC for 11509 / 16001 / 20506. Install addons via the CurseForge app with
the **Forever** flavor selected; not every Classic addon exists for Forever (e.g. Cell does not).

## Accounts and characters (realm folder `93`)

| Account dir      | Characters                                   | Role |
|------------------|----------------------------------------------|------|
| `120675253#1`    | Karums-Warrior (main), Opikol-*, Berg-Andre… | Warrior (Arms) |
| `120675253#2`    | Karums-Priest, Gniloe-Forever, Hypr-Land     | Healer in the multibox duo |
| `120675253#3`    | Invited-*, Tailoring/Mining/Skinning/Cooking-Altchar, Herbalism-Altchair | storage alts (mail routing) |

Warrior + priest are multiboxed together (dungeons as a duo). Priest macros use `focus` = warrior.
Hyper + key → the WoW on the top monitor (DP-2) is done by Hyprland: `~/repositories/dotfiles/hypr/wow.lua`
(focus target → send key → focus back). If hyper keys stop working: check
`$XDG_RUNTIME_DIR/hypr/*/hyprland.log` for `Lua error`, run `hyprctl reload` to reset the script state.
Stuck `cursor:no_warps = true` = a send job died halfway (fixed 2026-11-17 with pcall + `finish()`).
WoW on a hidden workspace stalls (no frames → Vulkan present blocks → movement/loading freeze):
fixed in `dotfiles/hypr/hyprland.lua` with window rule `render_unfocused = true` (class
`steam_proton`, title `World of Warcraft`) + `misc.render_unfocused_fps = 60` (default 15).

## Editing SavedVariables safely

- `WTF/Account/<acc>/SavedVariables/<Addon>.lua` = account-wide, `.../93/<Char>/SavedVariables/` = per-char.
- The game writes SavedVariables on **logout and on `/reload`** — `/reload` saves the in-memory
  state first, so it overwrites file edits. Before editing a file: that account's characters must be
  at **character select** (or the client closed). Check with `pgrep -fa Wow.exe` (3 clients usual).
- Back up to the scratchpad before editing; validate after: `luac -p file.lua` and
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
    `C_Map.GetBestMapForUnit` → nil. No addon can record a dungeon route (tested 2026-11-17).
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
- Raid marks (Skull/Cross): built-in Keybindings → Raid Target, no macro needed (party sees them).
- Decursive installed for dispels. Clique (click-casting) recommended, not installed yet.
- User prefers existing addons over writing custom ones (a custom PartyAuras addon was tried and dropped).

## Other repos

- `~/repositories/wow_anniversary_tbc` — TBC Anniversary UI (same layout). Old addon settings
  (Plater, UnitFramesPlus, Clique, BigDebuffs…) can be copied from its `WTF`.

## Scripts here

- Profession skills per char: TSM `playerProfessions` misses some (priest's Herbalism + Skinning);
  the complete source is `ZygorGuidesViewerForever.lua` → `SkillsKnown` (level/max) in each account.
- `tsm-*.py`, `tsm-export-inventory.lua`, `inventory.json` — TSM analysis/sync (run with WoW closed
  when they write SavedVariables). `tsm-analyze.py --item` for item questions.
- `tsm-mail-mats.py` — profession-mat mail routing for TSM Mailing, written into all 3 accounts'
  TSM (profile `Default`). Storage alts by material type: `Prof Mats - Tailoring` (cloth/bolts/silk
  + Tailoring-only mats) → `Tailoring Altchar`; `- Mining` (ore/stone/bars/gems) → `Mining Altchar`;
  `- Herbs` → `Herbalism Altchair`; `- Skinning` (leather/hides/scales) → `Skinning Altchar`;
  `- Cooking` (meat/fish + Cooking-only mats) → `Cooking Altchar`; `- Storage` (other mats of not-yet-grey BS/Eng recipes)
  → `Invited Undead` (general unsorted storage). Ops are `Mats to <X>`. Nothing auto-routes to the
  crafter: the user doesn't always level professions, so mats wait in storage until fetched. Material types come from the Boophie groups in
  the Anniversary repo's TSM file. TSM keeps items whose target is the current char, so one config
  works everywhere. Boophie `{Consumables}` items are skipped (except Cooking reagents: Boophie files
  raw fish like Raw Rockscale Cod under `{Consumables}`Food`); items leaving our groups go back to
  their Boophie group.
  Potion cap (accounts #1 health, #2 health + mana): `Potions - Keep` = best usable tier the main
  char owns, op `Potions to AH (keep 3)`; `Potions - Excess` = lower tiers + kinds the char doesn't
  use, op `Potions to AH` (keep 0) → `Invited Undead`. Better tiers stay ungrouped until a re-run.
  Tier required levels are Classic values (not checked on Forever). Re-run after skill-ups. `--dry-run` prints the split; `--force` writes
  while Wow.exe runs (only when every account is at character select: SVs load on entering world).
  Same script adds Vendoring op `Vendor Junk` on the base group (ungrouped items) + Boophie
  gear/materials/misc groups (not consumables, recipes, quest items, profession, bags, pets,
  quivers). Sells when RequiredLevel ≤ account's highest char level − 10 (BagBrother; TSM formulas
  can't read player level → re-run after leveling) AND (vendor ≥ 80% AH market, or region sale
  rate < 30%, or outgrown gear with no AH data). `sellSoulbound = true`. Rule sits in `keepQty`
  (0 sell / 10000 keep) because an invalid keepQty sells nothing, while an invalid `vsMarketValue`
  would sell everything. Blue+ (`itemquality` > 2) is never auto-sold or auto-mailed: the user
  handles those. Boophie `Gear` groups use op `Vendor Outgrown Gear` (`sellSoulbound = false`, BoE
  only: outgrown green-or-lower gear is sold unless `Gear to AH` mails it). Soulbound greens are
  the **PawnJunk** addon's job (`Interface/AddOns/PawnJunk`, custom, written 2026-11-19): on a
  vendor visit it lists soulbound green weapons/armor that Pawn's `PawnIsItemAnUpgrade` rates as
  neither upgrade nor best item; `/pawnjunk sell`, `/pawnjunk auto` (per char, default off),
  max 12 per visit (buyback). Skips trinkets and 1H/shields under a 2H (and the reverse), which
  Pawn doesn't score. TSM formulas can't call other addons (no public source-registration API).
  Scrap also auto-sells its per-char junk list (`Scrap_CharSets.list`); on 2026-11-19 the priest's
  list held Medium Leather (2319), a kept BS mat.
  Group `Keep - Tools` (profession tools, class reagents, Hearthstone) has
  no ops. TSM top-level groups need `override = true` or they inherit the base group's ops.
  Mailing op `Gear to AH` on Boophie `Gear` groups → `Invited Undead` (the AH char): outgrown gear
  (same cutoff) with AH value ≥ 10s, region sale rate ≥ 30%, vendor < 80% of market (so disjoint
  from the vendor rule). Rule in keepQty (invalid → op skipped). Soulbound gear is never mailed
  (TSM counts mailable bag items only). Mats are deliberately NOT auto-sent to the AH: the user
  decides per profession, mailing from the storage alt by hand. Ungrouped gear isn't covered.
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
  `wow@skills-dir`): `/wow:profession-plan`, `/wow:dungeon-quests`, `/wow:dungeon-cheatsheet`, `/wow:notes`, `/wow:quest-items`. Scripts read this
  repo via `WOW_REPO` (default `~/repositories/wow-forever-addon-settings`). Notes go to the Obsidian
  vault `~/Documents/obsidian/gaming/Wow_FOREVER/` (one folder per dungeon: `dungeons/<Dungeon>/` holds only the main note (TLDR + interactive map + links); `notes/` = quests + loot notes, `map/` = map data (boss/trash banner source), image, generated map; `art/`; shared `items/` and `abilities/` cards). Boss pin clicks → banner need the vault plugin `.obsidian/plugins/wowmap-jump` (notes can't run JS; plain `#id` links get eaten by Obsidian's image click).
  Quest completion is not in SavedVariables; dungeon-quests prints an in-game `/run` check macro.
  Exception: the custom **QuestLedger** addon (`Interface/AddOns/QuestLedger`, 2026-11-19) saves per
  char completed quest IDs, quest log and bag quest items on logout / `/reload` / turn-in; used by
  `/wow:quest-items` (leftover quest items → safe to delete?).
  Wowhead Forever (`wowhead.com/forever/item=<id>`) has Forever-only items, but WebFetch/curl can't
  see its quest tabs (JS + bot check): use Claude in Chrome and read `window.g_listviews`.
  Best local Forever quest data: `Interface/AddOns/ForeverDungeonJournal/Data/Dungeons.lua` (per-dungeon
  quests: faction, givers, levels, rewards, warnings) + `QuestChains.lua` (prereqs, e.g. Horde
  Return of the Ring → Nogg's Ring Redo) — fills Zygor's gaps.
  Zygor dungeon quest guides skip class quests (e.g. warrior Brutal Armor). `yt-dlp` is installed
  (search works; auto-subs often HTTP 429).
- Session themes: `claude-dungeon` / `claude-prof` (aliases in `dotfiles/zsh/.aliases`) start
  Claude with terminal theme `custom:wow-dungeon` / `custom:wow-profession` (`dotfiles/claude/themes`,
  symlinked to `~/.claude/themes`) via `--settings`, so the global theme stays `auto`. Mod
  `dotfiles/claude/mods/wow-session-theme` (`--plugin-dir`) adds a band above the prompt + desktop look.
- YouTube transcripts that work: Claude in Chrome → open video, expand description, click
  "Show transcript", then `get_page_text`. Caption `baseUrl` fetch returns empty. Chrome has a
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
