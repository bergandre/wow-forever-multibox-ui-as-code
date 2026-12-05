AtlasLoot.AtlasLootDBDefaults = {
	profile = {
		-- tooltip
		showTooltipInfoGlobal = false,
		showIDsInTT = false,
		showItemLvlInTT = true,
		showCompanionLearnedInfo = true,
		showLvlRange = true,
		enableBossLevel = false,
		showMinEnterLvl = false,
		enableWoWHeadIntegration = true,
		useEnglishWoWHead = false,
		enableAutoSelect = true,
		enableAutoSelectBoss = true,
		showDropRate = true,
		enableAtlasMapIntegration = true,
		enableColorsInNames = true,
		ContentPhase = {
			enableOnLootTable = true,
			enableOnItems = true,
			enableOnCrafting = true,
			enableOnSets = true,
			enableTT = true,
		},
		Tooltip = { -- Core\Tooltip.lua
			tooltip = "AtlasLootTooltip",
			useGameTooltip = true,
		},
		GUI = { -- GUI\GUI.lua
			point = { "CENTER" },
			DefaultFrameLocked = false,
			selected = { "AtlasLootContinued_DungeonsAndRaids", "Deadmines", 1, 0 },
			selectedGameVersion = AtlasLoot:GetGameVersion(),
			classFilter = false,
			autoselect = true,
			ExpansionIcon = true,
			style = "nav", -- "nav" (Atlas Nav, GUI\Nav.lua, the default) or "legacy" (the classic window)
			nav = {
				accent = { r = 0.357, g = 0.553, b = 0.937 },
				-- the look of the Atlas Nav windows, see NavTheme.lua: Forever Bronze on Forever, Atlas Nav elsewhere
				theme = AtlasLoot.IS_FOREVER and "foreverbronze" or "nav",
				-- how Atlas Nav lists the dungeons of Dungeons and Raids: "name" or "level"
				dungeonSort = "name",
				-- the height of the loot rows of the Forever Bronze layout: "compact" (one line) or "normal" (two lines)
				rowSize = "compact",
			},
			mainFrame = {
				bgColor = { r = 0.45, g = 0.45, b = 0.45, a = 1 },
				scale = 1,
				title = {
					bgColor = { r = 0.05, g = 0.05, b = 0.05, a = 1 },
					textColor = { r = 1, g = 1, b = 1, a = 1 },
					size = 12,
					font = "Friz Quadrata TT",
				},
			},
			contentTopBar = {
				bgColor = { r = 0.05, g = 0.05, b = 0.05, a = 0.7 },
				useContentColor = true,
				font = {
					color = { r = 1, g = 1, b = 1, a = 1 },
					size = 16,
					font = "Friz Quadrata TT",
				},
			},
			content = {
				showBgImage = false,
				bgColor = { r = 0, g = 0, b = 0, a = 0.9 },
			},
			contentBottomBar = {
				bgColor = { r = 0.05, g = 0.05, b = 0.05, a = 0.5 },
				useContentColor = false,
			},
		},
		OptionsFrame = {
			point = { "CENTER", nil, "CENTER", 0, 0 },
		},
		Map = { -- Map\
			point = { "CENTER" },
			locked = false,
		},
		WorldMap = {
			showbutton = true,
			buttonOnTitleBar = true,
		},
		minimap = { -- only read once to hand over to global.minimap (AtlasLoot:GetMinimapDB); older versions use it
			shown = true,
			locked = false,
			minimapPos = 218,
		},
		Button = { -- Button / ClickHandler
			["*"] = {
				types = {
					["*"] = false
				}
			}
		},
		Addons = {},
	},
	global = {
		minimap = { -- account wide, see AtlasLoot:GetMinimapDB
			shown = true,
			locked = false,
			minimapPos = 218,
		},
		Addons = {},
		VendorPrice = {},
		Changelog = { -- Core\Changelog.lua; lastSeen is the id of the newest changelog entry the player has been shown
			autoShow = true,
		},
	}
}
