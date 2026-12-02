-- ------------------------------------------------------------------------------ --
--                                TradeSkillMaster                                --
--                          https://tradeskillmaster.com                          --
--    All Rights Reserved - Detailed license information included with addon.     --
-- ------------------------------------------------------------------------------ --

local LibTSMService = select(2, ...).LibTSMService
local Expiring = LibTSMService:InitInternal("Auction.Expiring")
local Scanner = LibTSMService:Include("Auction.Scanner")
local CallbackRegistry = LibTSMService:From("LibTSMUtil"):IncludeClassType("CallbackRegistry")
local AuctionHouse = LibTSMService:From("LibTSMWoW"):Include("API.AuctionHouse")
local SessionInfo = LibTSMService:From("LibTSMWoW"):Include("Util.SessionInfo")
local private = {
	storage = nil,
	callbacks = CallbackRegistry.NewList(),
}
local SECONDS_PER_HOUR = 60 * 60
local DURATION_ENUM_VALUES = {
	[1] = AuctionHouse.TIME_LEFT_HOURS[1] * SECONDS_PER_HOUR,
	[2] = AuctionHouse.TIME_LEFT_HOURS[2] * SECONDS_PER_HOUR,
	[3] = AuctionHouse.TIME_LEFT_HOURS[3] * SECONDS_PER_HOUR,
}



-- ============================================================================
-- Module Functions
-- ============================================================================

---Loads and sets the stored data table.
---@param expiresData table<string,number> Auction expires
function Expiring.Load(expiresData)
	private.storage = expiresData
end

---Starts auction expiring tracking.
function Expiring.Start()
	Scanner.RegisterThrottledIndexCallback(private.HandleThrottledAuctionsUpdate)
	AuctionHouse.SecureHookPost(private.PostAuctionHookHandler)
end

---Registers a callback for when the expires data changes.
---@param callback fun() The callback function
function Expiring.RegisterCallback(callback)
	private.callbacks:Add(callback)
end



-- ============================================================================
-- Private Helper Functions
-- ============================================================================

function private.HandleThrottledAuctionsUpdate()
	local nextExpire = nil
	local canRaiseExpire = false
	if LibTSMService.IsVanillaClassic() or LibTSMService.IsBCClassic() then
		local minDuration = Scanner.NewIndexQuery()
			:AutoRelease()
			:InTable("duration", DURATION_ENUM_VALUES)
			:Min("duration")
		if minDuration then
			nextExpire = floor(LibTSMService.GetTime() + DURATION_ENUM_VALUES[minDuration])
		end
	else
		nextExpire = Scanner.NewIndexQuery()
			:AutoRelease()
			:Equal("isSold", false)
			:Min("duration")
		canRaiseExpire = Scanner.IsIndexComplete()
	end

	-- Update expiring auctions
	local characterName = SessionInfo.GetCharacterName()
	local storedExpire = private.storage[characterName]
	if nextExpire and (storedExpire or math.huge) > nextExpire then
		private.SetNextExpire(nextExpire)
	elseif AuctionHouse.GetNumOwned() == 0 and storedExpire then
		private.SetNextExpire(nil)
	elseif canRaiseExpire and storedExpire and storedExpire > LibTSMService.GetTime() and nextExpire ~= storedExpire then
		private.SetNextExpire(nextExpire)
	end
end

function private.PostAuctionHookHandler(duration)
	local hours = AuctionHouse.DURATION_HOURS[duration]
	if not hours then
		error("Invalid duration: "..tostring(duration))
	end

	local characterName = SessionInfo.GetCharacterName()
	local nextExpire = floor(LibTSMService.GetTime() + hours * SECONDS_PER_HOUR)
	if (private.storage[characterName] or math.huge) < nextExpire then
		return
	end
	private.SetNextExpire(nextExpire)
end

function private.SetNextExpire(nextExpire)
	private.storage[SessionInfo.GetCharacterName()] = nextExpire
	private.callbacks:CallAll()
end
