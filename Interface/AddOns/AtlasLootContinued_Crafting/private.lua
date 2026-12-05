local addonname, private = ...
local AtlasLoot = _G.AtlasLoot

private.ALCHEMY_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Alchemy",
    [AtlasLoot.BC_VERSION_NUM]          = "AlchemyBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "AlchemyWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "AlchemyForever",
}

private.BLACKSMITHING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Blacksmithing",
    [AtlasLoot.BC_VERSION_NUM]          = "BlacksmithingBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "BlacksmithingWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "BlacksmithingForever",
}

private.ENCHANTING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Enchanting",
    [AtlasLoot.BC_VERSION_NUM]          = "EnchantingBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "EnchantingWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "EnchantingForever",
}

private.ENGINEERING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Engineering",
    [AtlasLoot.BC_VERSION_NUM]          = "EngineeringBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "EngineeringWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "EngineeringForever",
}

private.TAILORING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Tailoring",
    [AtlasLoot.BC_VERSION_NUM]          = "TailoringBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "TailoringWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "TailoringForever",
}

private.LEATHERWORKING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Leatherworking",
    [AtlasLoot.BC_VERSION_NUM]          = "LeatherworkingBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "LeatherworkingWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "LeatherworkingForever",
}

private.JEWELCRAFTING_LINK = {
    [AtlasLoot.BC_VERSION_NUM]          = "JewelcraftingBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "JewelcraftingWrath",
}

private.MINING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Mining",
    [AtlasLoot.BC_VERSION_NUM]          = "MiningBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "MiningWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "MiningForever",
}

private.HERBALISM_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Herbalism",
    [AtlasLoot.BC_VERSION_NUM]          = "HerbalismBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "HerbalismWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "HerbalismForever",
}

private.SKINNING_LINK = {
    [AtlasLoot.FOREVER_VERSION_NUM]     = "SkinningForever",
}

private.COOKING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Cooking",
    [AtlasLoot.BC_VERSION_NUM]          = "CookingBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "CookingWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "CookingForever",
}

private.FIRSTAID_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "FirstAid",
    [AtlasLoot.BC_VERSION_NUM]          = "FirstAidBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "FirstAidWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "FirstAidForever",
}

private.FISHING_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "Fishing",
    [AtlasLoot.BC_VERSION_NUM]          = "FishingBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "FishingWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "FishingForever",
}

private.ROGUE_POISONS_LINK = {
    [AtlasLoot.CLASSIC_VERSION_NUM]     = "RoguePoisons",
    [AtlasLoot.BC_VERSION_NUM]          = "RoguePoisonsBC",
    [AtlasLoot.WRATH_VERSION_NUM]       = "RoguePoisonsWrath",
    [AtlasLoot.FOREVER_VERSION_NUM]     = "RoguePoisonsForever",
}

private.INSCRIPTION_LINK = {
    [AtlasLoot.WRATH_VERSION_NUM]       = "InscriptionWrath",
}