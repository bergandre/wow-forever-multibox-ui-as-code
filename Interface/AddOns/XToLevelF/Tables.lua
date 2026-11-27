
XToLevelF = XToLevelF or {}

XToLevelF.AVERAGE_WINDOWS =
{
    [1] = "Blocky",
    [2] = "Classic"
}

XToLevelF.ZD_Table = 
{ 
	{1, 7, 5},
	{8, 9, 6},
	{10, 11, 7},
	{12, 15, 8},
	{16, 19, 9},
	{20, 29, 11},
	{30, 39, 12},
	{40, 44, 13},
	{45, 49, 14},
	{50, 54, 15},
	{55, 59, 16},
	{60, 80, 17}
}

XToLevelF.XP_CLASSIC_ZERO_DIFFERENCE = {
    {["level"] = 1, ["divider"] = 5},
    {["level"] = 8, ["divider"] = 6},
    {["level"] = 10, ["divider"] = 7},
    {["level"] = 12, ["divider"] = 8},
    {["level"] = 16, ["divider"] = 9},
    {["level"] = 20, ["divider"] = 11},
    {["level"] = 30, ["divider"] = 12},
    {["level"] = 40, ["divider"] = 13},
    {["level"] = 45, ["divider"] = 14},
    {["level"] = 50, ["divider"] = 15},
    {["level"] = 55, ["divider"] = 16},
    {["level"] = 60, ["divider"] = 17}
}

XToLevelF.BATTLEGROUND_NAMES =
{
    [1] = "Alterac Valley",
    [2] = "Warsong Gulch",
    [3] = "Arathi Basin",
    [4] = "Eye of the Storm",
    [5] = "Strand of the Ancients",
    [6] = "Isle of Conquest"
}
XToLevelF.BG_NAMES = XToLevelF.BATTLEGROUND_NAMES

XToLevelF.DISPLAY_LOCALES =
{
    ["enUS"] = "English",
    ["deDE"] = "Deutsch",
    ["frFR"] = "Français",
    ["esES"] = "Español",
    ["esMX"] = "Español (AL)",
    ["ruRU"] = "Русский",
    ["koKR"] = "한국어",
    ["zhCN"] = "简体中文",
    ["zhTW"] = "繁體中文",
    ["ptBR"] = "Português",
    ["dkDK"] = "Dansk",
}

XToLevelF.UNIT_CLASSIFICATIONS = {
    [1] = "normal",
    [2] = "rare",
    [3] = "elite",
    [4] = "rareelite",
    [5] = "worldboss",
    [6] = "minus",
    [7] = "trivial"
}

XToLevelF.REP_VALUES =
{
	["Hated"] = 		{-42000, -6000},
	["Hostile"] = 	 {-5999, -3000},
	["Unfriendly"] =   {-2999, 0},
	["Neutral"] = 	     {0, 2999},
	["Friendly"] = 	  {3000, 5999},
	["Honored"] = 	  9000,
	["Revered"] = 	 21000,
	["Exalted"] = 	 42000,
}

XToLevelF.REP_LEVELS =
{
	{ "Hated", 		-42000, 36000 },
	{ "Hostile", 	 -6000,  3000 },
	{ "Unfriendly",  -3000,  3000 },
	{ "Neutral", 	     0,  3000 },
	{ "Friendly", 	  3000,  6000 },
	{ "Honored", 	  9000, 12000 },
	{ "Revered", 	 21000, 21000 },
	{ "Exalted", 	 42000,  1000 },
}

XToLevelF.XP_TABLE = 
{
	[1] = 400,
	[2] = 900,
	[3] = 1400,
	[4] = 2100,
	[5] = 2800,
	[6] = 3600,
	[7] = 4500,
	[8] = 5400,
	[9] = 6500,
	[10] = 7600,
	[11] = 8800,
	[12] = 10100,
	[13] = 11400,
	[14] = 12900,
	[15] = 14400,
	[16] = 16000,
	[17] = 17700,
	[18] = 19400,
	[19] = 21300,
	[20] = 23200,
	[21] = 25200,
	[22] = 27300,
	[23] = 29400,
	[24] = 31700,
	[25] = 34000,
	[26] = 36400,
	[27] = 38900,
	[28] = 41400,
	[29] = 44300,
	[30] = 47400,
	[31] = 50800,
	[32] = 54500,
	[33] = 58600,
	[34] = 62800,
	[35] = 67100,
	[36] = 71600,
	[37] = 76100,
	[38] = 80800,
	[39] = 85700,
	[40] = 90700,
	[41] = 95800,
	[42] = 101000,
	[43] = 106300,
	[44] = 111800,
	[45] = 117500,
	[46] = 123200,
	[47] = 129100,
	[48] = 135100,
	[49] = 141200,
	[50] = 147500,
	[51] = 153900,
	[52] = 160400,
	[53] = 167100,
	[54] = 173900,
	[55] = 180800,
	[56] = 187900,
	[57] = 195000,
	[58] = 202300,
	[59] = 210000,
	[60] = 290000,
	[61] = 317000,
	[62] = 349000,
	[63] = 386000,
	[64] = 428000,
	[65] = 475000,
	[66] = 527000,
	[67] = 585000,
	[68] = 648000,
	[69] = 717000,
	[70] = 1523800,
	[71] = 1539600,
	[72] = 1555700,
	[73] = 1571800,
	[74] = 1587900,
	[75] = 1604200,
	[76] = 1620700,
	[77] = 1637400,
	[78] = 1653900,
	[79] = 1670800,
	[80] = 0
}

XToLevelF.TOOLTIP_COLOR_PROFILES = {
    ["Default"] = {
        timerData = { r = 0.75, g = 0.75, b = 0.75 },
        timerTTL = { r = 0.96, g = 0.96, b = 0.82 },
        timerElapsed = { r = 0.55, g = 0.82, b = 1.00 },
        timerTotalPlayed = { r = 0.55, g = 0.82, b = 1.00 },
        timerLevelPlayed = { r = 0.55, g = 0.82, b = 1.00 },
        timerCombat = { r = 1.00, g = 0.72, b = 0.42 },
        timerOocMovement = { r = 0.92, g = 0.82, b = 0.45 },
        timerIdle = { r = 0.75, g = 0.75, b = 0.75 },
        timerEfficiency = { r = 0.75, g = 0.75, b = 0.75 },
        timerMovement = { r = 0.55, g = 0.80, b = 0.85 },
        timerUnknown = { r = 0.82, g = 0.72, b = 0.52 },
        timerTotalXP = { r = 0.80, g = 0.88, b = 0.80 },
        timerXPPerHour = { r = 0.80, g = 0.88, b = 0.80 },
        timerXPNeeded = { r = 0.80, g = 0.88, b = 0.80 },
        playerKills = { r = 0.85, g = 0.70, b = 0.70 },
        playerQuests = { r = 0.72, g = 0.85, b = 0.72 },
        playerDungeons = { r = 0.78, g = 0.75, b = 0.90 },
        playerBGs = { r = 0.88, g = 0.72, b = 0.65 },
        playerExperience = { r = 0.65, g = 0.85, b = 0.80 },
        petDetails = { r = 0.75, g = 0.85, b = 0.65 },
    },
    ["P2"] = {
        timerData = { r = 0.88, g = 0.92, b = 0.96 },
        timerTTL = { r = 1.00, g = 0.84, b = 0.38 },
        timerElapsed = { r = 0.45, g = 0.78, b = 0.95 },
        timerTotalPlayed = { r = 0.48, g = 0.76, b = 0.96 },
        timerLevelPlayed = { r = 0.55, g = 0.75, b = 1.00 },
        timerCombat = { r = 0.96, g = 0.55, b = 0.50 },
        timerOocMovement = { r = 0.94, g = 0.76, b = 0.38 },
        timerIdle = { r = 0.68, g = 0.72, b = 0.78 },
        timerEfficiency = { r = 0.45, g = 0.88, b = 0.65 },
        timerMovement = { r = 0.40, g = 0.82, b = 0.82 },
        timerUnknown = { r = 0.85, g = 0.72, b = 0.45 },
        timerTotalXP = { r = 0.65, g = 0.92, b = 0.75 },
        timerXPPerHour = { r = 0.60, g = 0.90, b = 0.70 },
        timerXPNeeded = { r = 0.90, g = 0.88, b = 0.65 },
        playerKills = { r = 0.92, g = 0.60, b = 0.60 },
        playerQuests = { r = 0.60, g = 0.88, b = 0.65 },
        playerDungeons = { r = 0.78, g = 0.65, b = 0.95 },
        playerBGs = { r = 0.92, g = 0.62, b = 0.48 },
        playerExperience = { r = 0.50, g = 0.85, b = 0.82 },
        petDetails = { r = 0.68, g = 0.88, b = 0.60 },
    },
    ["P3"] = {
        timerData = { r = 0.95, g = 0.96, b = 1.00 },
        timerTTL = { r = 1.00, g = 0.92, b = 0.25 },
        timerElapsed = { r = 0.35, g = 0.88, b = 1.00 },
        timerTotalPlayed = { r = 0.40, g = 0.85, b = 1.00 },
        timerLevelPlayed = { r = 0.45, g = 0.82, b = 1.00 },
        timerCombat = { r = 1.00, g = 0.50, b = 0.35 },
        timerOocMovement = { r = 1.00, g = 0.82, b = 0.28 },
        timerIdle = { r = 0.80, g = 0.85, b = 0.90 },
        timerEfficiency = { r = 0.35, g = 0.98, b = 0.55 },
        timerMovement = { r = 0.25, g = 0.92, b = 0.92 },
        timerUnknown = { r = 0.95, g = 0.72, b = 0.42 },
        timerTotalXP = { r = 0.50, g = 0.98, b = 0.72 },
        timerXPPerHour = { r = 0.45, g = 1.00, b = 0.65 },
        timerXPNeeded = { r = 1.00, g = 0.95, b = 0.45 },
        playerKills = { r = 1.00, g = 0.48, b = 0.48 },
        playerQuests = { r = 0.42, g = 0.98, b = 0.52 },
        playerDungeons = { r = 0.88, g = 0.58, b = 1.00 },
        playerBGs = { r = 1.00, g = 0.65, b = 0.35 },
        playerExperience = { r = 0.32, g = 0.95, b = 0.95 },
        petDetails = { r = 0.78, g = 0.98, b = 0.48 },
    },
}

if XToLevel then
    XToLevel.Tables = XToLevelF
    XToLevel.TOOLTIP_COLOR_PROFILES = XToLevelF.TOOLTIP_COLOR_PROFILES
end