
Grid2DB = {
["namespaces"] = {
["Grid2Frame"] = {
["profiles"] = {
["Hypr Land"] = {
["iconSize"] = 18,
["displayZoomedIcons"] = true,
["frameWidth"] = 62,
["frameHeight"] = 62,
},
["Karums Priest"] = {
["iconSize"] = 18,
["frameHeight"] = 62,
["displayZoomedIcons"] = true,
["frameWidth"] = 91,
},
},
},
["Grid2Layout"] = {
["profiles"] = {
["Karums Priest"] = {
["BackgroundTexture"] = "None",
["Spacing"] = 9,
["anchor"] = "CENTER",
["PosY"] = -209.9075919405277,
["PosX"] = -49.12383547842183,
},
},
},
},
["profileKeys"] = {
["Hypr Land"] = "Hypr Land",
["Karums Priest"] = "Karums Priest",
},
["profiles"] = {
["Hypr Land"] = {
["indicators"] = {
["power-bar-color"] = {
["type"] = "bar-color",
},
["text-down"] = {
["type"] = "text",
["location"] = {
["y"] = 4,
["relPoint"] = "BOTTOM",
["point"] = "BOTTOM",
["x"] = 0,
},
["level"] = 6,
["textlength"] = 6,
["fontSize"] = 10,
},
["icon-left"] = {
["type"] = "icon",
["location"] = {
["y"] = 0,
["relPoint"] = "LEFT",
["point"] = "LEFT",
["x"] = -2,
},
["level"] = 8,
["fontSize"] = 8,
["size"] = 12,
},
["border"] = {
["type"] = "border",
["color1"] = {
["a"] = 0,
["r"] = 0,
["g"] = 0,
["b"] = 0,
},
},
["text-down-color"] = {
["type"] = "text-color",
},
["icon-center"] = {
["type"] = "icon",
["location"] = {
["y"] = 0,
["relPoint"] = "CENTER",
["point"] = "CENTER",
["x"] = 0,
},
["level"] = 9,
["fontSize"] = 8,
["size"] = 20,
},
["icon-right"] = {
["type"] = "icon",
["location"] = {
["y"] = 0,
["relPoint"] = "RIGHT",
["point"] = "RIGHT",
["x"] = 2,
},
["level"] = 8,
["fontSize"] = 8,
["size"] = 12,
},
["health-bar"] = {
{
["horTile"] = "REPEAT",
["reverse"] = true,
["color"] = {
["a"] = 0.7,
["r"] = 1,
["g"] = 0,
["b"] = 0.737,
},
["verTile"] = "REPEAT",
["texture"] = "Grid2 Shield",
},
{
["color"] = {
["a"] = 0.5,
},
},
{
["horTile"] = "REPEAT",
["color"] = {
["a"] = 0.7,
},
["verTile"] = "REPEAT",
["prevBar"] = 1,
["texture"] = "Grid2 Shield",
},
{
["color"] = {
["a"] = 1,
["r"] = 0.965,
["g"] = 0.992,
["b"] = 1,
},
["glowLine"] = 6,
["prevBar"] = -1,
["texture"] = "Grid2 GlowH",
},
["location"] = {
["y"] = 0,
["relPoint"] = "CENTER",
["point"] = "CENTER",
["x"] = 0,
},
["type"] = "multibar",
["textureColor"] = {
["a"] = 1,
},
["level"] = 3,
},
["debuffs-icons"] = {
["fontSize"] = 9,
["borderOpacity"] = 1,
["disableCooldown"] = true,
["fontJustifyV"] = "TOP",
["borderSize"] = 1,
["iconSize"] = 26,
["level"] = 8,
["tooltipAnchor"] = "ANCHOR_BOTTOMRIGHT",
["type"] = "icons",
["enableCooldownText"] = true,
["reverseCooldown"] = true,
["color1"] = {
["a"] = 1,
["b"] = 1,
["g"] = 1,
["r"] = 1,
},
["maxIcons"] = 1,
["ctFontSize"] = 10,
["tooltipEnabled"] = true,
["location"] = {
["y"] = -2,
["relPoint"] = "CENTER",
["point"] = "CENTER",
["x"] = 0,
},
["fontJustifyH"] = "RIGHT",
["useStatusColor"] = true,
["smartCenter"] = true,
},
["alpha"] = {
["type"] = "alpha",
},
["buffs-icons"] = {
["tooltipAnchor"] = "ANCHOR_TOPRIGHT",
["fontSize"] = 9,
["enableCooldownText"] = true,
["tooltipEnabled"] = true,
["reverseCooldown"] = true,
["color1"] = {
["a"] = 1,
["b"] = 0,
["g"] = 0,
["r"] = 0,
},
["fontJustifyV"] = "TOP",
["borderSize"] = 1,
["ctFontSize"] = 10,
["borderOpacity"] = 1,
["location"] = {
["y"] = 0,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["x"] = 0,
},
["level"] = 8,
["type"] = "icons",
["fontJustifyH"] = "RIGHT",
},
["health-bar-color"] = {
["type"] = "multibar-color",
},
["corner-bottom"] = {
["type"] = "square",
["location"] = {
["y"] = 5,
["relPoint"] = "BOTTOM",
["point"] = "BOTTOM",
["x"] = 0,
},
["level"] = 9,
["size"] = 7,
["color1"] = {
["a"] = 1,
["r"] = 1,
["g"] = 1,
["b"] = 1,
},
},
["power-bar"] = {
["type"] = "bar",
["backColor"] = {
["a"] = 1,
["b"] = 0,
["g"] = 0,
["r"] = 0,
},
["color1"] = {
["a"] = 1,
["r"] = 0,
["g"] = 0,
["b"] = 0,
},
["hideWhenInactive"] = true,
["height"] = 4,
["orientation"] = "HORIZONTAL",
["location"] = {
["y"] = -1,
["relPoint"] = "BOTTOM",
["point"] = "BOTTOM",
["x"] = 0,
},
["level"] = 5,
["backTexture"] = "Grid2 Flat",
["texture"] = "Gradient",
},
["text-up"] = {
["type"] = "text",
["textlength"] = 6,
["location"] = {
["y"] = -8,
["relPoint"] = "TOP",
["point"] = "TOP",
["x"] = 0,
},
["level"] = 7,
["percent"] = true,
["fontSize"] = 9,
},
["text-up-color"] = {
["type"] = "text-color",
},
["tooltip"] = {
["showDefault"] = true,
["type"] = "tooltip",
},
["background"] = {
["type"] = "background",
},
},
["statusMap"] = {
["icon-right"] = {
["dungeon-role"] = 150,
},
["icon-left"] = {
["raid-icon-player"] = 155,
},
["power-bar-color"] = {
["power"] = 51,
},
["text-down"] = {
["name"] = 99,
},
["health-bar"] = {
["heal-absorbs"] = 2,
["shields"] = 4,
["shields-overflow"] = 5,
["health-current"] = 1,
["heals-incoming"] = 3,
},
["debuffs-icons"] = {
["debuffs-Relevant"] = 50,
},
["health-bar-color"] = {
["classcolor"] = 50,
},
["buffs-icons"] = {
["buffs-Relevant"] = 100,
},
["text-down-color"] = {
["classcolor"] = 99,
},
["alpha"] = {
["range"] = 99,
},
["corner-bottom"] = {
["threat"] = 99,
},
["border"] = {
["target"] = 50,
["debuffs-DispellableByMe"] = 51,
},
["text-up"] = {
["charmed"] = 70,
["feign-death"] = 96,
["death"] = 97,
["vehicle"] = 93,
["health-current"] = 65,
["offline"] = 95,
},
["power-bar"] = {
["power"] = 50,
},
["text-up-color"] = {
["charmed"] = 93,
["feign-death"] = 96,
["death"] = 98,
["classcolor"] = 65,
["offline"] = 97,
["vehicle"] = 95,
},
["icon-center"] = {
["phased"] = 50,
["resurrection"] = 54,
["death"] = 53,
["ready-check"] = 55,
["offline"] = 52,
["summon"] = 51,
},
},
["versions"] = {
["Grid2"] = 200,
},
["__template"] = "Classic",
["statuses"] = {
["dungeon-role"] = {
["hideInCombat"] = true,
},
["debuffs-Relevant"] = {
["type"] = "mdebuffs",
["colors"] = {
},
["aura_filter"] = {
["excludeSatedDebuffs"] = true,
["sortRule"] = 3,
},
},
["buffs-Relevant"] = {
["type"] = "mbuffs",
["aura_filter"] = {
["filter"] = "HELPFUL|RAID_IN_COMBAT",
["sortRule"] = 3,
},
["color1"] = {
["a"] = 1,
["r"] = 0,
["g"] = 1,
["b"] = 0,
},
},
["heals-incoming"] = {
["includePlayerHeals"] = true,
},
},
},
["Karums Priest"] = {
["hideBlizzard"] = {
["party"] = true,
},
["indicators"] = {
["power-bar-color"] = {
["type"] = "bar-color",
},
["text-down"] = {
["type"] = "text",
["location"] = {
["y"] = 4,
["relPoint"] = "BOTTOM",
["point"] = "BOTTOM",
["x"] = 0,
},
["level"] = 6,
["textlength"] = 6,
["fontSize"] = 10,
},
["icon-left"] = {
["type"] = "icon",
["location"] = {
["y"] = 0,
["relPoint"] = "LEFT",
["point"] = "LEFT",
["x"] = -2,
},
["level"] = 8,
["fontSize"] = 8,
["size"] = 12,
},
["border"] = {
["color1"] = {
["a"] = 0,
["b"] = 0,
["g"] = 0,
["r"] = 0,
},
["type"] = "border",
},
["text-down-color"] = {
["type"] = "text-color",
},
["icon-center"] = {
["type"] = "icon",
["location"] = {
["y"] = 0,
["relPoint"] = "CENTER",
["point"] = "CENTER",
["x"] = 0,
},
["level"] = 9,
["fontSize"] = 8,
["size"] = 20,
},
["corner-shield"] = {
["type"] = "icon",
["enableCooldownText"] = true,
["borderSize"] = 2,
["ctFontSize"] = 10,
["location"] = {
["y"] = -1,
["relPoint"] = "TOPRIGHT",
["point"] = "TOPRIGHT",
["x"] = -1,
},
["useStatusColor"] = true,
["level"] = 9,
["fontSize"] = 8,
["size"] = 18,
},
["icon-right"] = {
["type"] = "icon",
["location"] = {
["y"] = 0,
["relPoint"] = "RIGHT",
["point"] = "RIGHT",
["x"] = 2,
},
["level"] = 8,
["fontSize"] = 8,
["size"] = 12,
},
["health-bar"] = {
{
["horTile"] = "REPEAT",
["reverse"] = true,
["color"] = {
["a"] = 0.7,
["b"] = 0.737,
["g"] = 0,
["r"] = 1,
},
["texture"] = "Grid2 Shield",
["verTile"] = "REPEAT",
},
{
["color"] = {
["a"] = 0.5,
},
},
{
["horTile"] = "REPEAT",
["color"] = {
["a"] = 0.7,
},
["texture"] = "Grid2 Shield",
["prevBar"] = 1,
["verTile"] = "REPEAT",
},
{
["color"] = {
["a"] = 1,
["b"] = 1,
["g"] = 0.992,
["r"] = 0.965,
},
["prevBar"] = -1,
["glowLine"] = 6,
["texture"] = "Grid2 GlowH",
},
["location"] = {
["y"] = 0,
["relPoint"] = "CENTER",
["point"] = "CENTER",
["x"] = 0,
},
["type"] = "multibar",
["level"] = 3,
["textureColor"] = {
["a"] = 1,
},
},
["debuffs-icons"] = {
["fontSize"] = 9,
["borderOpacity"] = 1,
["disableCooldown"] = true,
["fontJustifyV"] = "TOP",
["borderSize"] = 1,
["iconSize"] = 18,
["level"] = 8,
["tooltipAnchor"] = "ANCHOR_BOTTOMRIGHT",
["type"] = "icons",
["enableCooldownText"] = true,
["reverseCooldown"] = true,
["color1"] = {
["a"] = 1,
["r"] = 1,
["g"] = 1,
["b"] = 1,
},
["maxIcons"] = 3,
["ctFontSize"] = 10,
["smartCenter"] = true,
["location"] = {
["y"] = -2,
["relPoint"] = "CENTER",
["point"] = "CENTER",
["x"] = 0,
},
["useStatusColor"] = true,
["fontJustifyH"] = "RIGHT",
["tooltipEnabled"] = true,
},
["alpha"] = {
["type"] = "alpha",
},
["buffs-icons"] = {
["tooltipAnchor"] = "ANCHOR_TOPRIGHT",
["fontSize"] = 9,
["reverseCooldown"] = true,
["enableCooldownText"] = true,
["tooltipEnabled"] = true,
["fontJustifyH"] = "RIGHT",
["type"] = "icons",
["fontJustifyV"] = "TOP",
["maxIcons"] = 3,
["borderSize"] = 1,
["ctFontSize"] = 10,
["location"] = {
["y"] = 6,
["relPoint"] = "BOTTOMLEFT",
["point"] = "BOTTOMLEFT",
["x"] = 0,
},
["iconSize"] = 12,
["level"] = 8,
["color1"] = {
["a"] = 1,
["r"] = 0,
["g"] = 0,
["b"] = 0,
},
["borderOpacity"] = 1,
},
["background"] = {
["type"] = "background",
},
["corner-renew"] = {
["type"] = "icon",
["enableCooldownText"] = true,
["borderSize"] = 2,
["ctFontSize"] = 10,
["location"] = {
["y"] = -1,
["relPoint"] = "TOPLEFT",
["point"] = "TOPLEFT",
["x"] = 1,
},
["useStatusColor"] = true,
["level"] = 9,
["fontSize"] = 8,
["size"] = 18,
},
["corner-bottom"] = {
["type"] = "square",
["location"] = {
["y"] = 5,
["relPoint"] = "BOTTOM",
["point"] = "BOTTOM",
["x"] = 0,
},
["level"] = 9,
["color1"] = {
["a"] = 1,
["b"] = 1,
["g"] = 1,
["r"] = 1,
},
["size"] = 7,
},
["tooltip"] = {
["showDefault"] = true,
["type"] = "tooltip",
},
["text-up"] = {
["type"] = "text",
["fontSize"] = 9,
["location"] = {
["y"] = -8,
["relPoint"] = "TOP",
["point"] = "TOP",
["x"] = 0,
},
["level"] = 7,
["percent"] = true,
["textlength"] = 6,
},
["text-up-color"] = {
["type"] = "text-color",
},
["power-bar"] = {
["type"] = "bar",
["backColor"] = {
["a"] = 1,
["r"] = 0,
["g"] = 0,
["b"] = 0,
},
["color1"] = {
["a"] = 1,
["b"] = 0,
["g"] = 0,
["r"] = 0,
},
["hideWhenInactive"] = true,
["location"] = {
["y"] = -1,
["relPoint"] = "BOTTOM",
["point"] = "BOTTOM",
["x"] = 0,
},
["backTexture"] = "Grid2 Flat",
["orientation"] = "HORIZONTAL",
["level"] = 5,
["height"] = 4,
["texture"] = "Gradient",
},
["health-bar-color"] = {
["type"] = "multibar-color",
},
},
["statusMap"] = {
["power-bar-color"] = {
["power"] = 51,
},
["text-down"] = {
["name"] = 99,
},
["icon-left"] = {
["raid-icon-player"] = 155,
},
["health-bar-color"] = {
["classcolor"] = 50,
},
["text-down-color"] = {
["classcolor"] = 99,
},
["icon-center"] = {
["phased"] = 50,
["resurrection"] = 54,
["death"] = 53,
["ready-check"] = 55,
["offline"] = 52,
["summon"] = 51,
},
["corner-shield"] = {
["debuff-WeakenedSoul"] = 50,
["buff-PWShield"] = 60,
},
["icon-right"] = {
["dungeon-role"] = 150,
},
["health-bar"] = {
["heal-absorbs"] = 2,
["shields"] = 4,
["health-current"] = 1,
["heals-incoming"] = 3,
["shields-overflow"] = 5,
},
["debuffs-icons"] = {
["debuffs-Relevant"] = 50,
},
["alpha"] = {
["range"] = 99,
},
["buffs-icons"] = {
["buffs-Relevant"] = 100,
},
["corner-renew"] = {
["buff-Renew-mine"] = 60,
["buff-Renew-other"] = 50,
},
["corner-bottom"] = {
["threat"] = 99,
},
["text-up"] = {
["charmed"] = 70,
["feign-death"] = 96,
["death"] = 97,
["vehicle"] = 93,
["health-current"] = 65,
["offline"] = 95,
},
["power-bar"] = {
["power"] = 50,
},
["text-up-color"] = {
["charmed"] = 93,
["feign-death"] = 96,
["death"] = 98,
["classcolor"] = 65,
["offline"] = 97,
["vehicle"] = 95,
},
["border"] = {
["target"] = 50,
["debuffs-DispellableByMe"] = 51,
},
},
["statuses"] = {
["buffs-Relevant"] = {
["type"] = "mbuffs",
["color1"] = {
["a"] = 1,
["b"] = 0,
["g"] = 1,
["r"] = 0,
},
["aura_filter"] = {
["sortRule"] = 3,
["filter"] = "HELPFUL|RAID_IN_COMBAT",
},
},
["dungeon-role"] = {
["hideInCombat"] = true,
},
["heals-incoming"] = {
["includePlayerHeals"] = true,
},
["debuff-WeakenedSoul"] = {
["type"] = "mdebuffs",
["colors"] = {
["None"] = {
["a"] = 1,
["b"] = 0,
["g"] = 0,
["r"] = 1,
},
},
["auras"] = {
6788,
},
},
["buff-Renew-mine"] = {
["color1"] = {
["a"] = 1,
["b"] = 0,
["g"] = 1,
["r"] = 0,
},
["type"] = "mbuff",
["aura_filter"] = {
["filter"] = "HELPFUL|PLAYER",
},
["auras"] = {
139,
6074,
6075,
6076,
6077,
6078,
10927,
10928,
10929,
25315,
},
},
["buff-PWShield"] = {
["type"] = "mbuff",
["color1"] = {
["a"] = 1,
["b"] = 0,
["g"] = 0.85,
["r"] = 1,
},
["auras"] = {
17,
592,
600,
3747,
6065,
6066,
10898,
10899,
10900,
10901,
},
},
["buff-Renew-other"] = {
["color1"] = {
["a"] = 1,
["b"] = 0.5,
["g"] = 0.5,
["r"] = 0.5,
},
["type"] = "mbuff",
["aura_filter"] = {
["filter"] = "HELPFUL|!PLAYER",
},
["auras"] = {
139,
6074,
6075,
6076,
6077,
6078,
10927,
10928,
10929,
25315,
},
},
["debuffs-Relevant"] = {
["type"] = "mdebuffs",
["colors"] = {
},
["aura_filter"] = {
["sortRule"] = 3,
["excludeSatedDebuffs"] = true,
},
},
},
["versions"] = {
["Grid2"] = 200,
},
["__template"] = "Classic",
["themes"] = {
["indicators"] = {
[0] = {
},
},
},
},
},
}
