-- ----------------------------------------------------------------------------
-- Theme "Atlas Nav": the look Atlas Nav has always had, and the default. Cool dark panels, a blue accent the player can
-- change, rounded boxes, Inter. It has no fields of its own: everything is the default of NavTheme.lua and Nav.lua.
-- ----------------------------------------------------------------------------
local _G = getfenv(0)
local AtlasLoot = _G.AtlasLoot
local Theme = AtlasLoot.GUI.NavTheme
local AL = AtlasLoot.Locales
if not Theme then return end

Theme.Register("nav", {
	name = AL["Atlas Nav"],
	description = AL["Cool dark panels with a blue accent colour, rounded corners and the Inter font."],
})
