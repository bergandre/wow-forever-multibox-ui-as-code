

local addonName, addonTable = ...
local ns = addonTable or (XToLevel and XToLevel._ns) or {}

local L = setmetatable({}, {
    __index = function(_, k)
        if ns and ns.L and ns.L[k] ~= nil then return ns.L[k] end
        if XToLevel and XToLevel.L and XToLevel.L[k] ~= nil then return XToLevel.L[k] end
        if _G and _G.L and _G.L[k] ~= nil then return _G.L[k] end
        return k
    end
})

XToLevel.Pet = {
	isActive = false,
	hasBeenActive = false,
	name = nil,
	level = nil,
	xp = nil,
	maxXP = nil,
	maxLevel = nil,
	killList = nil,
	killAverage = nil,
	killListLength = 100,
	
	nextMobName = nil, 
	
	
	Initialize = function(self)
		
		if not self:IsHunterPet() then
			self.isActive = false
			return false;
		end
        
        
        if not self:Update() then
			self.isActive = false
			return false
		end
        self.killAverage = nil
        
        
        if not XToLevel.db.char.pet.killList then
            XToLevel.db.char.pet.killList = { }
        end
        if not XToLevel.db.char.pet.killList[self.name] then
            XToLevel.db.char.pet.killList[self.name] = { }
        end
	end,
	
	
	Update = function(self)
		if not self:IsHunterPet() then
			return false;
		end
        
        local oldXP, oldLevel
        local output = {}
        
		oldXP = self.xp
        oldLevel = self.level
	
		self.name = UnitName("pet")
		
		if not self.name then
			return false
		end
		
		self.level = UnitLevel('pet')
		self.maxLevel = XToLevel.Player.level or UnitLevel('player')
		self.xp, self.maxXP = GetPetExperience()
		
		
		if self.level and self.maxLevel and self.level < self.maxLevel then
			self.isActive = true;
			self.hasBeenActive = true;
		else
			self.isActive = false;
		end
		
		if oldXP and self.xp then 
			output.xp = self.xp - oldXP
			
			
			
			if self.level and output.xp > 0 and output.xp < (XToLevel.Lib:PetXP(XToLevel.Player.level, self.level, XToLevel.Player.level) * 3) then
				self:AddKill(output.xp)
			end
        else
            output.xp = 0
		end
        if oldLevel and self.level and oldLevel == (self.level - 1) then
            output.gainedLevel = true
        else
            output.gainedLevel = false      
        end
		
		return output
	end,
    
    
    
    
    IsHunterPet = function(self)
        local hasUI, isHunterPet = HasPetUI();
		if hasUI then 
            if isHunterPet then
                return true;
            else
                return false;
            end
		else
            return false;
        end
    end,
		
	AddKill = function(self, xp)
		
		if not self.name then return end
		
		if not XToLevel.db.char.pet.killList then
			XToLevel.db.char.pet.killList = { }
		end
		if not XToLevel.db.char.pet.killList[self.name] then
			XToLevel.db.char.pet.killList[self.name] = {}
		end
		if xp > 0 then
			self.killAverage = nil
			table.insert(XToLevel.db.char.pet.killList[self.name], 1, xp)
			if(# XToLevel.db.char.pet.killList[self.name] > self.killListLength) then
				table.remove(XToLevel.db.char.pet.killList[self.name])
			end
		end
	end,
	
	
	GetAverageKillXP = function(self)
		if self.killAverage == nil then
			
			if self.name and XToLevel.db and XToLevel.db.char and XToLevel.db.char.pet and XToLevel.db.char.pet.killList and XToLevel.db.char.pet.killList[self.name] and (# XToLevel.db.char.pet.killList[self.name] > 0) then
				local total = 0
				local maxUsed = # XToLevel.db.char.pet.killList[self.name]
				local petKillListLength = (XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay and XToLevel.db.profile.averageDisplay.petKillListLength) or 10
				if type(petKillListLength) ~= "number" or petKillListLength <= 0 then
					petKillListLength = 10
				end
				if maxUsed > petKillListLength then
					maxUsed = petKillListLength
				end
				for index, value in ipairs(XToLevel.db.char.pet.killList[self.name]) do
					if index > maxUsed then
						break;
					end
					total = total + (value or 0)
				end
				if total > 0 and maxUsed > 0 then
					self.killAverage = (total / maxUsed);
				else
					
					if self.level then
						local playerLevel = (XToLevel.Player and XToLevel.Player.level) or UnitLevel('player')
						self.killAverage = XToLevel.Lib:PetXP(playerLevel, self.level, playerLevel)
						XToLevel.db.char.pet.killList[self.name] = { }
						table.insert(XToLevel.db.char.pet.killList[self.name], tonumber(self.killAverage))
					else
						
						self.killAverage = 0
					end
				end
			else
				
				if self.level then
					local playerLevel = (XToLevel.Player and XToLevel.Player.level) or UnitLevel('player')
					self.killAverage = XToLevel.Lib:PetXP(playerLevel, self.level, playerLevel)
				else
					self.killAverage = 0
				end
			end
		end
		return self.killAverage
	end,
		
	GetAverageKillsRemaining = function(self)
		local xpRemaining, killsRemaining, avgKillXp;

		xpRemaining = (self.maxXP or 0) - (self.xp or 0)
		avgKillXp = self:GetAverageKillXP()
		if avgKillXp and avgKillXp > 0 then
			killsRemaining = ceil(xpRemaining / avgKillXp);
		else
			killsRemaining = 0 
		end
		
		return killsRemaining;
	end,
	
	
	GetProgressAsPercentage = function(self, fractions)
       if type(fractions) ~= "number" or fractions <= 0 then
            fractions = 0
        end
        return XToLevel.Lib:round((self.xp or 0) / (self.maxXP or 1) * 100, fractions)
    end,
	
	
	GetProgressAsBars = function(self, fractions)
	   if type(fractions) ~= "number" or fractions <= 0 then
            fractions = 0
        end
        local barsRemaining = ceil((100 - ((self.xp or 0) / (self.maxXP or 1) * 100)) / 5, fractions)
        return barsRemaining
	end,
	
	GetXpRemaining = function(self)
		return (self.maxXP or 0) - (self.xp or 0)
	end,
	
	
	ClearKillList = function (self, initialValue)
		XToLevel.db.char.pet.killList = { }
        if self.name and initialValue ~= nil and tonumber(initialValue) > 0 then
            XToLevel.db.char.pet.killList[self.name] = { tonumber(initialValue) }
        end
	end,
	
	
	GetMobName = function(self)
		if self.nextMobName then
			local name = self.nextMobName
			self.nextMobName = nil
			return name
		else
			return strlower(L["Kills"])
		end
	end,
	
	
	GetName = function(self)
		if not self.name then
			self.name = UnitName("pet")
		end
		return self.name 
	end,
    
    
    
    
    ClearKills = function(self)
        XToLevel.db.char.pet.killList = { }
        self.killAverage = nil;
    end,
    
    
    
    SetKillAverageLength = function(self, newValue)
    	if XToLevel.db and XToLevel.db.profile and XToLevel.db.profile.averageDisplay then
    		XToLevel.db.profile.averageDisplay.petKillListLength = newValue
    	end
    	self.killAverage = nil
    	XToLevel.Average:Update()
    	XToLevel.LDB:Update()
    end,
};