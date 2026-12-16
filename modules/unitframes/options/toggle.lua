--[[
	Project....: LUI NextGenWoWUserInterface
	File.......: toggle.lua
	Description: Toggle Functions
]]

---@class LUIAddon
local LUI = select(2, ...)

---@class LUI.Unitframes
local module = LUI:GetModule("Unitframes")

---@class oUF
local oUF = LUI.oUF

local MAX_BOSS_FRAMES = _G.MAX_BOSS_FRAMES

local UnregisterStateDriver = _G.UnregisterStateDriver
local GetNumSubgroupMembers = _G.GetNumSubgroupMembers
local RegisterStateDriver = _G.RegisterStateDriver
local GetNumGroupMembers = _G.GetNumGroupMembers
local InCombatLockdown = _G.InCombatLockdown
local IsAddOnLoaded = C_AddOns.IsAddOnLoaded
local GetCVarBool = _G.GetCVarBool
local UnitLevel = _G.UnitLevel
local IsInRaid = _G.IsInRaid
local SetCVar = _G.SetCVar

local supportsClassPower = module.supportsClassPower

local iconlist = {
	PvP = {"PvPIndicator"},
	Combat = {"CombatIndicator"},
	Resting = {"RestingIndicator"},
	Leader = {"LeaderIndicator", "AssistantIndicator"},
	Role = {"GroupRoleIndicator"},
	Raid = {"RaidTargetIndicator"},
	ReadyCheck = {"ReadyCheckIndicator"},
}

local indicatorDBKeys = {
	PvP = "PvPIndicator",
	Combat = "CombatIndicator",
	Resting = "RestingIndicator",
	Leader = "LeaderIndicator",
	Role = "GroupRoleIndicator",
	Raid = "RaidMarkerIndicator",
	ReadyCheck = "ReadyCheckIndicator",
}

if module.supportsPetHappiness then
	iconlist.Happiness = {"Happiness"}
	indicatorDBKeys.Happiness = "HappinessIndicator"
end

local function GetFrameHeight(dbUnit)
	return tonumber(dbUnit and dbUnit.Height) or 1
end

local function GetFootprintHeight(dbUnit)
	return module.GetUnitFrameFootprintHeight(dbUnit)
end

local function GetVerticalStackPadding(dbUnit)
	return (tonumber(dbUnit and dbUnit.Padding) or 0) + module.GetUnitFrameStackOverflow(dbUnit)
end

local function GetOpposite(dir)
	if dir == "RIGHT" then
		return "LEFT"
	elseif dir == "LEFT" then
		return "RIGHT"
	elseif dir == "BOTTOM" then
		return "TOP"
	elseif dir == "TOP" then
		return "BOTTOM"
	end
end

local function SpawnGroupHeader(name, unit, capacity, ...)
	if not LUI.IsForever then
		return oUF:SpawnHeader(name, nil, ...)
	end

	-- The beta's restricted compiler is unavailable. Supply an ordinary
	-- out-of-combat layout callback for the preallocated native header.
	local function Configure(frame, styleUnit)
		local settings = module.db.profile[styleUnit]
		local width = settings.Width
		if unit == "raid" and name:find("oUF_LUI_raid_40_", 1, true) then
			width = (5 * width - 3 * settings.GroupPadding) / 8
		end
		frame:SetSize(width, GetFrameHeight(settings))
		if styleUnit ~= unit then
			frame:SetPoint(settings.Point, frame:GetParent(), settings.RelativePoint, settings.X, settings.Y)
		end
	end

	return module:SpawnPreconfiguredHeader(name, unit, capacity, Configure, ...)
end

local raidLabelHeaders = {}
local raidLabelMedia = LibStub("LibSharedMedia-3.0")

local function SetRaidGroupLabelText(label, text, width, packed)
	local settings = module.db.profile.raid.GroupLabel
	label:SetFont(raidLabelMedia:Fetch("font", settings.Font), settings.Size, settings.Outline)
	label:SetText(packed and (GROUP.." 8–8") or text)
	label:SetWidth(0)
	local textWidth = label:GetStringWidth()
	if textWidth > width and width > 0 then
		label:SetFont(raidLabelMedia:Fetch("font", settings.Font), settings.Size * width / textWidth, settings.Outline)
	end
	label:SetWidth(width)
	label:SetText(text)
end

local function GetRaidFrameGroup(frame)
	local unit = frame:GetAttribute("unit")
	if issecretvalue(unit) or type(unit) ~= "string" then return end
	local index = tonumber(unit:match("^raid(%d+)$"))
	if not index then return end
	local group = select(3, GetRaidRosterInfo(index))
	if not issecretvalue(group) and type(group) == "number" then return group end
end

local function UpdateRaidGroupLabelVisibility(header)
	local label = header.LUIGroupLabel
	if not label then return end
	local settings = module.db.profile.raid.GroupLabel
	local first = header:GetAttribute("child1")
	local shown = settings and settings.Enable and IsInRaid() and first and first:IsShown() or false
	label:SetShown(shown)
	if shown and header.LUIRaidPacked then
		local firstGroup = GetRaidFrameGroup(first)
		local lastGroup = firstGroup
		for index = 5, 2, -1 do
			local child = header:GetAttribute("child"..index)
			if child and child:IsShown() then
				lastGroup = GetRaidFrameGroup(child) or firstGroup
				break
			end
		end
		local text = RAID
		if firstGroup then
			text = GROUP.." "..firstGroup
			if lastGroup ~= firstGroup then text = text.."–"..lastGroup end
		end
		if label:GetText() ~= text then label:SetText(text) end
	end
end

-- Only label text and visibility change on roster events; secure header layout stays untouched.
local raidLabelEvents = CreateFrame("Frame")
raidLabelEvents:RegisterEvent("GROUP_ROSTER_UPDATE")
raidLabelEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
raidLabelEvents:SetScript("OnEvent", function()
	C_Timer.After(0, function()
		for header in pairs(raidLabelHeaders) do
			UpdateRaidGroupLabelVisibility(header)
		end
	end)
end)

function module:ConfigureRaidGroupLabel(anchor, group, width, point, preview, packed)
	anchor.LUIRaidPacked = packed and not preview or false
	local settings = self.db.profile.raid.GroupLabel
	local label = anchor.LUIGroupLabel
	if not settings or not settings.Enable then
		if label then label:Hide() end
		return
	end
	if not label then
		label = anchor:CreateFontString(nil, "OVERLAY")
		anchor.LUIGroupLabel = label
		label:SetWordWrap(false)
		label:SetNonSpaceWrap(false)
		label:SetJustifyH("CENTER")
		label:SetShadowColor(0, 0, 0, 1)
		label:SetShadowOffset(1, -1)
		if not preview then
			raidLabelHeaders[anchor] = true
			anchor:HookScript("OnShow", function(header)
				C_Timer.After(0, function() UpdateRaidGroupLabelVisibility(header) end)
			end)
		end
	end

	label:SetTextColor(settings.Color.r, settings.Color.g, settings.Color.b)
	SetRaidGroupLabelText(label, GROUP.." "..group, width, anchor.LUIRaidPacked)
	label:ClearAllPoints()
	local topOverflow, bottomOverflow = self.GetUnitFrameVerticalOverflow(self.db.profile.raid)
	local spacing = settings.Spacing
	-- Header point is the edge from which its children grow, not the screen anchor.
	point = point or "TOP"
	if point:find("TOP") then
		label:SetPoint("BOTTOM", anchor, "TOP", 0, spacing + topOverflow)
	elseif point:find("BOTTOM") then
		label:SetPoint("TOP", anchor, "BOTTOM", 0, -spacing - bottomOverflow)
	elseif point == "LEFT" then
		label:SetPoint("RIGHT", anchor, "LEFT", -spacing, 0)
	else
		label:SetPoint("LEFT", anchor, "RIGHT", spacing, 0)
	end
	if preview then
		label:Show()
	else
		UpdateRaidGroupLabelVisibility(anchor)
	end
end

local pendingUnitToggles = {}
local pendingToggleFrame = CreateFrame("Frame")

pendingToggleFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")

	local queued = pendingUnitToggles
	pendingUnitToggles = {}

	for unit, request in pairs(queued) do
		module.ToggleUnit(unit, request.override)
	end
	module:RefreshAnchors()
end)

local ToggleMT = {
	__index = function(self)
		return self.Default
	end,
	__call = function(self, unit, override)
		-- Enabling or disabling oUF frames can touch secure state drivers.
		-- Defer the complete unit refresh until combat has ended.
		if InCombatLockdown() then
			pendingUnitToggles[unit] = {override = override}
			pendingToggleFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
			return
		end

		oUF:SetActiveStyle("LUI")
		self[unit](override, unit)
	end,
}

-- Castbars for *target units are no longer supported as they had no event-driven updates 
function module:UnitSupportsCastbar(unit)
	-- Castbars are controlled by each unit's Castbar.General.Enable setting.
	-- The former global Settings.Castbars switch duplicated that control and
	-- could silently keep every per-unit castbar disabled after its UI was gone.
	return not unit:match(".+target$")
end

module.ToggleUnit = setmetatable({
	Default = function(override, unit)
		local dbUnit = module.db.profile[unit]
		local x = dbUnit.X / dbUnit.Scale
		local y = dbUnit.Y / dbUnit.Scale

		if override == nil then override = dbUnit.Enable end

		if override then
			if _G["oUF_LUI_"..unit] then
				_G["oUF_LUI_"..unit]:Enable()
				_G["oUF_LUI_"..unit]:UpdateAllElements('refreshUnit')
				_G["oUF_LUI_"..unit]:ClearAllPoints()
				_G["oUF_LUI_"..unit]:SetScale(dbUnit.Scale)
				module:PositionFrame(_G["oUF_LUI_"..unit], dbUnit, x, y)
			else
				local f = oUF:Spawn(unit, "oUF_LUI_"..unit)
				f:SetScale(dbUnit.Scale)
				module:PositionFrame(f, dbUnit, x, y)
			end

		else
			if _G["oUF_LUI_"..unit] then _G["oUF_LUI_"..unit]:Disable() end
		end

		module.ApplySettings(unit)
	end,

	boss = function(override)
		local dbUnit = module.db.profile.boss
		if override == nil then override = dbUnit.Enable end

		if override then
			local x = dbUnit.X / dbUnit.Scale
			local y = dbUnit.Y / dbUnit.Scale
			local frameHeight = GetFrameHeight(dbUnit)
			local footprintHeight = GetFootprintHeight(dbUnit)
			local verticalPadding = GetVerticalStackPadding(dbUnit)

			local growdir = dbUnit.GrowDirection
			local opposite = GetOpposite(growdir)

			if oUF_LUI_boss then
				oUF_LUI_boss:SetScale(dbUnit.Scale)
				oUF_LUI_boss:ClearAllPoints()
				module:PositionFrame(oUF_LUI_boss, dbUnit, x, y)
				oUF_LUI_boss:SetWidth(dbUnit.Width)
				oUF_LUI_boss:SetHeight(footprintHeight)
				oUF_LUI_boss:SetAttribute("Height", footprintHeight)
				oUF_LUI_boss:SetAttribute("Padding", dbUnit.Padding)
				oUF_LUI_boss:Show()

				for i = 1, MAX_BOSS_FRAMES do
					_G["oUF_LUI_boss"..i]:Enable()
					_G["oUF_LUI_boss"..i]:UpdateAllElements('refreshUnit')
					_G["oUF_LUI_boss"..i]:ClearAllPoints()
					if i == 1 then
						local point = (growdir == "LEFT" or growdir == "TOP") and "BOTTOMRIGHT" or "TOPLEFT"
						_G["oUF_LUI_boss"..i]:SetPoint(point, oUF_LUI_boss, point, 0, 0)
					else
						if growdir == "LEFT" then
							_G["oUF_LUI_boss"..i]:SetPoint(opposite, _G["oUF_LUI_boss"..i-1], growdir, - dbUnit.Padding, 0)
						elseif growdir == "RIGHT" then
							_G["oUF_LUI_boss"..i]:SetPoint(opposite, _G["oUF_LUI_boss"..i-1], growdir, dbUnit.Padding, 0)
						elseif growdir == "TOP" then
							_G["oUF_LUI_boss"..i]:SetPoint(opposite, _G["oUF_LUI_boss"..i-1], growdir, 0, verticalPadding)
						else
							_G["oUF_LUI_boss"..i]:SetPoint(opposite, _G["oUF_LUI_boss"..i-1], growdir, 0, - verticalPadding)
						end
					end
				end
			else
				local bossParent = CreateFrame("Frame", "oUF_LUI_boss", UIParent)
				bossParent:SetScale(dbUnit.Scale)
				module:PositionFrame(bossParent, dbUnit, x, y)
				bossParent:SetWidth(dbUnit.Width)
				bossParent:SetHeight(footprintHeight)
				bossParent:SetAttribute("Height", footprintHeight)
				bossParent:SetAttribute("Padding", dbUnit.Padding)
				bossParent:Show()

				-- The Forever beta lacks the compiler used by custom secure snippets.
				-- Keep this invisible anchor fixed; child frames still use unit watches.
				if not LUI.IsForever then
					local handler = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
					handler:SetFrameRef("boss", bossParent)
					handler:SetAttribute("_onstate-resize", [[
						local parent = self:GetFrameRef("boss")
						local padding = parent:GetAttribute("Padding")
						local height = parent:GetAttribute("Height")
						parent:SetHeight(newstate * height + (newstate - 1) * padding)
					]])
					RegisterStateDriver(handler, "resize", "[@boss4,exists] 4; [@boss3,exists] 3; [@boss2,exists] 2; 1")
					bossParent.handler = handler
				end

				local boss = {}
				for i = 1, MAX_BOSS_FRAMES do
					boss[i] = oUF:Spawn("boss"..i, "oUF_LUI_boss"..i)
					boss[i]:SetParent(bossParent)
					if i == 1 then
						local point = (growdir == "LEFT" or growdir == "TOP") and "BOTTOMRIGHT" or "TOPLEFT"
						boss[i]:SetPoint(point, bossParent, point, 0, 0)
					else
						if growdir == "LEFT" then
							boss[i]:SetPoint(opposite, boss[i-1], growdir, - dbUnit.Padding, 0)
						elseif growdir == "RIGHT" then
							boss[i]:SetPoint(opposite, boss[i-1], growdir, dbUnit.Padding, 0)
						elseif growdir == "TOP" then
							boss[i]:SetPoint(opposite, boss[i-1], growdir, 0, verticalPadding)
						else
							boss[i]:SetPoint(opposite, boss[i-1], growdir, 0, - verticalPadding)
						end
					end
				end
			end

			module.ToggleUnit("bosstarget")
		else
			if oUF_LUI_boss then
				oUF_LUI_boss:Hide()
				for i = 1, MAX_BOSS_FRAMES do
					if _G["oUF_LUI_boss"..i] then _G["oUF_LUI_boss"..i]:Disable() end
				end
			end

			module.ToggleUnit("bosstarget", false)
		end
	end,

	bosstarget = function(override)
		local dbUnit = module.db.profile.bosstarget
		if override == nil then override = dbUnit.Enable end

		if override and dbUnit.Enable then
			if _G.oUF_LUI_bosstarget1 then
				for i = 1, MAX_BOSS_FRAMES do
					if _G["oUF_LUI_bosstarget"..i] then
						_G["oUF_LUI_bosstarget"..i]:Enable()
						_G["oUF_LUI_bosstarget"..i]:ClearAllPoints()
						_G["oUF_LUI_bosstarget"..i]:SetPoint(dbUnit.Point, _G["oUF_LUI_boss"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
					end
				end
			else
				for i = 1, MAX_BOSS_FRAMES do
					oUF:Spawn("boss"..i.."target", "oUF_LUI_bosstarget"..i):SetPoint(dbUnit.Point, _G["oUF_LUI_boss"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
					_G["oUF_LUI_bosstarget"..i]:SetParent(_G["oUF_LUI_boss"..i])
				end
			end
		else
			for i = 1, MAX_BOSS_FRAMES do
				if _G["oUF_LUI_bosstarget"..i] then _G["oUF_LUI_bosstarget"..i]:Disable() end
			end
		end
	end,

	party = function(override)
		local dbUnit = module.db.profile.party
		if override == nil then override = dbUnit.Enable end

		if override then
			local x = dbUnit.X / dbUnit.Scale
			local y = dbUnit.Y / dbUnit.Scale

			local growdir = dbUnit.GrowDirection
			local opposite = GetOpposite(growdir)

			local dbParty = module.db.profile.party
			local dbPartyTarget = module.db.profile.partytarget
			local dbPartyPet = module.db.profile.partypet
			local partyHeight = GetFrameHeight(dbParty)
			local partyTargetHeight = GetFrameHeight(dbPartyTarget)
			local partyPetHeight = GetFrameHeight(dbPartyPet)
			local partyVerticalPadding = GetVerticalStackPadding(dbParty)

			if oUF_LUI_party then
				oUF_LUI_party:SetScale(dbUnit.Scale)
				oUF_LUI_party:ClearAllPoints()
				module:PositionFrame(oUF_LUI_party, dbUnit, x, y)
				oUF_LUI_party:SetAttribute("point", opposite)
				oUF_LUI_party:SetAttribute("xOffset", growdir == "LEFT" and - dbUnit.Padding or dbUnit.Padding)
				oUF_LUI_party:SetAttribute("yOffset", growdir == "BOTTOM" and - partyVerticalPadding or partyVerticalPadding)
				oUF_LUI_party:SetAttribute("showPlayer", dbUnit.ShowPlayer)
				oUF_LUI_party:SetAttribute("oUF-initialConfigFunction", [[
					local unit = ...
					if unit == "party" then
						self:SetHeight(]]..partyHeight..[[)
						self:SetWidth(]]..dbParty.Width..[[)
					elseif unit == "partytarget" then
						self:SetHeight(]]..partyTargetHeight..[[)
						self:SetWidth(]]..dbPartyTarget.Width..[[)
						self:SetPoint("]]..dbPartyTarget.Point..[[", self:GetParent(), "]]..dbPartyTarget.RelativePoint..[[", ]]..dbPartyTarget.X..[[, ]]..dbPartyTarget.Y..[[)
					elseif unit == "partypet" then
						self:SetHeight(]]..partyPetHeight..[[)
						self:SetWidth(]]..dbPartyPet.Width..[[)
						self:SetPoint("]]..dbPartyPet.Point..[[", self:GetParent(), "]]..dbPartyPet.RelativePoint..[[", ]]..dbPartyPet.X..[[, ]]..dbPartyPet.Y..[[)
					end
				]])

				for i = 1, 5 do
					if _G["oUF_LUI_partyUnitButton"..i] then
						_G["oUF_LUI_partyUnitButton"..i]:Enable()
						_G["oUF_LUI_partyUnitButton"..i]:UpdateAllElements('refreshUnit')
					end
				end
				oUF_LUI_party.handler:GetScript("OnEvent")(oUF_LUI_party.handler)
			else
				local party = SpawnGroupHeader("oUF_LUI_party", "party", 5,
					"showParty", true,
					"showPlayer", dbUnit.ShowPlayer,
					"showSolo", false,
					"template", "oUF_LUI_party",
					"point", opposite,
					"xOffset", growdir == "LEFT" and - dbUnit.Padding or dbUnit.Padding,
					"yOffset", growdir == "BOTTOM" and - partyVerticalPadding or partyVerticalPadding,
					"oUF-initialConfigFunction", [[
						local unit = ...
						if unit == "party" then
							self:SetHeight(]]..partyHeight..[[)
							self:SetWidth(]]..dbParty.Width..[[)
						elseif unit == "partytarget" then
							self:SetHeight(]]..partyTargetHeight..[[)
							self:SetWidth(]]..dbPartyTarget.Width..[[)
							self:SetPoint("]]..dbPartyTarget.Point..[[", self:GetParent(), "]]..dbPartyTarget.RelativePoint..[[", ]]..dbPartyTarget.X..[[, ]]..dbPartyTarget.Y..[[)
						elseif unit == "partypet" then
							self:SetHeight(]]..partyPetHeight..[[)
							self:SetWidth(]]..dbPartyPet.Width..[[)
							self:SetPoint("]]..dbPartyPet.Point..[[", self:GetParent(), "]]..dbPartyPet.RelativePoint..[[", ]]..dbPartyPet.X..[[, ]]..dbPartyPet.Y..[[)
						end
					]]
				)

				party:SetScale(dbUnit.Scale)
				module:PositionFrame(party, dbUnit, x, y)

				local handler = CreateFrame("Frame")
				handler:RegisterEvent("PLAYER_ENTERING_WORLD")
				handler:RegisterEvent("GROUP_ROSTER_UPDATE")
				handler:SetScript("OnEvent", function(self, event)
					if InCombatLockdown() then
						self:RegisterEvent("PLAYER_REGEN_ENABLED")
						return
					end

					self:UnregisterEvent("PLAYER_REGEN_ENABLED")

					if dbUnit.Enable then
						if dbUnit.ShowInRaid and UnitInParty("player") then
							party:Show()
						else
							if not IsInRaid() and UnitInParty("player") then
								party:Show()
							else
								local numraid = GetNumGroupMembers()
								local numparty = GetNumSubgroupMembers()
								if dbUnit.ShowInRealParty and UnitInParty("player") then
									if IsInRaid() then
										party:Hide()
									end
								else
									if numraid > 0 and numraid <= 5 then
										party:Show()
									else
										party:Hide()
									end
								end
							end
						end
					else
						party:Hide()
					end
				end)
				party.handler = handler
				handler:GetScript("OnEvent")(handler)
			end

			SetCVar("useCompactPartyFrames", nil)

			module.ToggleUnit("partytarget")
			module.ToggleUnit("partypet")
		else
			if oUF_LUI_party then
				for i = 1, 5 do
					if _G["oUF_LUI_partyUnitButton"..i] then
						_G["oUF_LUI_partyUnitButton"..i]:Disable()
						_G["oUF_LUI_partyUnitButton"..i]:Hide()
					end
				end
				oUF_LUI_party:Hide()
			end

			module.ToggleUnit("partytarget", false)
			module.ToggleUnit("partypet", false)
		end
	end,

	partytarget = function(override)
		local dbUnit = module.db.profile.partytarget
		if override == nil then override = dbUnit.Enable end

		if override and dbUnit.Enable then
			for i = 1, 5 do
				if _G["oUF_LUI_partyUnitButton"..i.."target"] then
					_G["oUF_LUI_partyUnitButton"..i.."target"]:Enable()
					_G["oUF_LUI_partyUnitButton"..i.."target"]:UpdateAllElements('refreshUnit')
					_G["oUF_LUI_partyUnitButton"..i.."target"]:ClearAllPoints()
					_G["oUF_LUI_partyUnitButton"..i.."target"]:SetPoint(dbUnit.Point, _G["oUF_LUI_partyUnitButton"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
				end
			end
		else
			for i = 1, 5 do
				if _G["oUF_LUI_partyUnitButton"..i.."target"] then _G["oUF_LUI_partyUnitButton"..i.."target"]:Disable() end
			end
		end
	end,

	partypet = function(override)
		local dbUnit = module.db.profile.partypet
		if override == nil then override = dbUnit.Enable end

		if override and dbUnit.Enable then
			for i = 1, 5 do
				if _G["oUF_LUI_partyUnitButton"..i.."pet"] then
					_G["oUF_LUI_partyUnitButton"..i.."pet"]:Enable()
					_G["oUF_LUI_partyUnitButton"..i.."pet"]:UpdateAllElements('refreshUnit')
					_G["oUF_LUI_partyUnitButton"..i.."pet"]:ClearAllPoints()
					_G["oUF_LUI_partyUnitButton"..i.."pet"]:SetPoint(dbUnit.Point, _G["oUF_LUI_partyUnitButton"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
				end
			end
		else
			for i = 1, 5 do
				if _G["oUF_LUI_partyUnitButton"..i.."pet"] then _G["oUF_LUI_partyUnitButton"..i.."pet"]:Disable() end
			end
		end
	end,

	arena = function(override)
		local dbUnit = module.db.profile.arena
		if override == nil then override = dbUnit.Enable end

		if override then
			local x = dbUnit.X / dbUnit.Scale
			local y = dbUnit.Y / dbUnit.Scale
			local frameHeight = GetFrameHeight(dbUnit)
			local footprintHeight = GetFootprintHeight(dbUnit)
			local verticalPadding = GetVerticalStackPadding(dbUnit)

			local growdir = dbUnit.GrowDirection
			local opposite = GetOpposite(growdir)

			if oUF_LUI_arena then
				oUF_LUI_arena:SetScale(dbUnit.Scale)
				oUF_LUI_arena:ClearAllPoints()
				module:PositionFrame(oUF_LUI_arena, dbUnit, x, y)
				oUF_LUI_arena:SetWidth(dbUnit.Width)
				oUF_LUI_arena:SetHeight(footprintHeight)
				oUF_LUI_arena:SetAttribute("Height", footprintHeight)
				oUF_LUI_arena:SetAttribute("Padding", dbUnit.Padding)
				oUF_LUI_arena:Show()

				for i = 1, 5 do
					_G["oUF_LUI_arena"..i]:Enable()
					_G["oUF_LUI_arena"..i]:ClearAllPoints()
					_G["oUF_LUI_arena"..i]:UpdateAllElements('refreshUnit')
					if i == 1 then
						local point = (growdir == "LEFT" or growdir == "TOP") and "BOTTOMRIGHT" or "TOPLEFT"
						_G["oUF_LUI_arena"..i]:SetPoint(point, oUF_LUI_arena, point, 0, 0)
					else
						if growdir == "LEFT" then
							_G["oUF_LUI_arena"..i]:SetPoint(opposite, _G["oUF_LUI_arena"..i-1], growdir, - dbUnit.Padding, 0)
						elseif growdir == "RIGHT" then
							_G["oUF_LUI_arena"..i]:SetPoint(opposite, _G["oUF_LUI_arena"..i-1], growdir, dbUnit.Padding, 0)
						elseif growdir == "TOP" then
							_G["oUF_LUI_arena"..i]:SetPoint(opposite, _G["oUF_LUI_arena"..i-1], growdir, 0, verticalPadding)
						else
							_G["oUF_LUI_arena"..i]:SetPoint(opposite, _G["oUF_LUI_arena"..i-1], growdir, 0, - verticalPadding)
						end
					end
				end
			else
				local arenaParent = CreateFrame("Frame", "oUF_LUI_arena", UIParent)
				arenaParent:SetScale(dbUnit.Scale)
				module:PositionFrame(arenaParent, dbUnit, x, y)
				arenaParent:SetWidth(dbUnit.Width)
				arenaParent:SetHeight(footprintHeight)
				arenaParent:SetAttribute("Height", footprintHeight)
				arenaParent:SetAttribute("Padding", dbUnit.Padding)
				arenaParent:Show()

				-- The Forever beta lacks the compiler used by custom secure snippets.
				-- Keep this invisible anchor fixed; child frames still use unit watches.
				if not LUI.IsForever then
					local handler = CreateFrame("Frame", nil, UIParent, "SecureHandlerStateTemplate")
					handler:SetFrameRef("arena", arenaParent)
					handler:SetAttribute("_onstate-resize", [[
						local parent = self:GetFrameRef("arena")
						local padding = parent:GetAttribute("Padding")
						local height = parent:GetAttribute("Height")
						parent:SetHeight(newstate * height + (newstate - 1) * padding)
					]])
					RegisterStateDriver(handler, "resize", "[@arena5,exists] 5; [@arena4,exists] 4; [@arena3,exists] 3; [@arena2,exists] 2; 1")
					arenaParent.handler = handler
				end

				local arena = {}
				for i = 1, 5 do
					arena[i] = oUF:Spawn("arena"..i, "oUF_LUI_arena"..i)
					arena[i]:SetParent(arenaParent)
					if i == 1 then
						local point = (growdir == "LEFT" or growdir == "TOP") and "BOTTOMRIGHT" or "TOPLEFT"
						arena[i]:SetPoint(point, arenaParent, point, 0, 0)
					else
						if growdir == "LEFT" then
							arena[i]:SetPoint(opposite, arena[i-1], growdir, - dbUnit.Padding, 0)
						elseif growdir == "RIGHT" then
							arena[i]:SetPoint(opposite, arena[i-1], growdir, dbUnit.Padding, 0)
						elseif growdir == "TOP" then
							arena[i]:SetPoint(opposite, arena[i-1], growdir, 0, verticalPadding)
						else
							arena[i]:SetPoint(opposite, arena[i-1], growdir, 0, - verticalPadding)
						end
					end
				end
			end

			module.ToggleUnit("arenatarget")
			module.ToggleUnit("arenapet")
		else
			if dbUnit.UseBlizzard == true then
				if not GetCVarBool("showArenaEnemyFrames") then
					print("Notice: Blizzard's Arena frames are disabled under the Unit Frames section of your Interface options")
				end
			end

			if oUF_LUI_arena then
				oUF_LUI_arena:Hide()
				for i = 1, 5 do
					if _G["oUF_LUI_arena"..i] then _G["oUF_LUI_arena"..i]:Disable() end
				end
			end

			module.ToggleUnit("arenatarget", false)
			module.ToggleUnit("arenapet", false)
		end
	end,

	arenatarget = function(override)
		local dbUnit = module.db.profile.arenatarget
		if override == nil then override = dbUnit.Enable end

		if override and dbUnit.Enable then
			for i = 1, 5 do
				if _G["oUF_LUI_arenatarget"..i] then
					_G["oUF_LUI_arenatarget"..i]:Enable()
					_G["oUF_LUI_arenatarget"..i]:UpdateAllElements('refreshUnit')
					_G["oUF_LUI_arenatarget"..i]:ClearAllPoints()
					_G["oUF_LUI_arenatarget"..i]:SetPoint(dbUnit.Point, _G["oUF_LUI_arena"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
				else
					oUF:Spawn("arena"..i.."target", "oUF_LUI_arenatarget"..i):SetPoint(dbUnit.Point, _G["oUF_LUI_arena"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
					_G["oUF_LUI_arenatarget"..i]:SetParent(_G["oUF_LUI_arena"..i])
				end
			end
		else
			for i = 1, 5 do
				if _G["oUF_LUI_arenatarget"..i] then _G["oUF_LUI_arenatarget"..i]:Disable() end
			end
		end
	end,

	arenapet = function(override)
		local dbUnit = module.db.profile.arenapet
		if override == nil then override = dbUnit.Enable end

		if override and dbUnit.Enable then
			for i = 1, 5 do
				if _G["oUF_LUI_arenapet"..i] then
					_G["oUF_LUI_arenapet"..i]:Enable()
					_G["oUF_LUI_arenapet"..i]:UpdateAllElements('refreshUnit')
					_G["oUF_LUI_arenapet"..i]:ClearAllPoints()
					_G["oUF_LUI_arenapet"..i]:SetPoint(dbUnit.Point, _G["oUF_LUI_arena"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
				else
					oUF:Spawn("arena"..i.."pet", "oUF_LUI_arenapet"..i):SetPoint(dbUnit.Point, _G["oUF_LUI_arena"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
					_G["oUF_LUI_arenapet"..i]:SetParent(_G["oUF_LUI_arena"..i])
				end
			end
		else
			for i = 1, 5 do
				if _G["oUF_LUI_arenapet"..i] then _G["oUF_LUI_arenapet"..i]:Disable() end
			end
		end
	end,

	maintank = function(override)
		local dbUnit = module.db.profile.maintank
		if override == nil then override = dbUnit.Enable end

		if override then
			local x = dbUnit.X / dbUnit.Scale
			local y = dbUnit.Y / dbUnit.Scale

			local growdir = dbUnit.GrowDirection
			local opposite = GetOpposite(growdir)

			local dbTank = module.db.profile.maintank
			local dbTankTarget = module.db.profile.maintanktarget
			local dbTankToT = module.db.profile.maintanktargettarget
			local tankHeight = GetFrameHeight(dbTank)
			local tankTargetHeight = GetFrameHeight(dbTankTarget)
			local tankToTHeight = GetFrameHeight(dbTankToT)
			local tankVerticalPadding = GetVerticalStackPadding(dbTank)

			if oUF_LUI_maintank then
				oUF_LUI_maintank:SetScale(dbUnit.Scale)
				oUF_LUI_maintank:ClearAllPoints()
				module:PositionFrame(oUF_LUI_maintank, dbUnit, x, y)
				oUF_LUI_maintank:SetAttribute("point", opposite)
				oUF_LUI_maintank:SetAttribute("xOffset", growdir == "LEFT" and - dbUnit.Padding or dbUnit.Padding)
				oUF_LUI_maintank:SetAttribute("yOffset", growdir == "BOTTOM" and - tankVerticalPadding or tankVerticalPadding)
				oUF_LUI_maintank:SetAttribute("oUF-initialConfigFunction", [[
					local unit = ...
					if unit == "maintanktargettarget" then
						self:SetHeight(]]..tankToTHeight..[[)
						self:SetWidth(]]..dbTankToT.Width..[[)
						self:SetPoint("]]..dbTankToT.Point..[[", self:GetParent(), "]]..dbTankToT.RelativePoint..[[", ]]..dbTankToT.X..[[, ]]..dbTankToT.Y..[[)
					elseif unit == "maintanktarget" then
						self:SetHeight(]]..tankTargetHeight..[[)
						self:SetWidth(]]..dbTankTarget.Width..[[)
						self:SetPoint("]]..dbTankTarget.Point..[[", self:GetParent(), "]]..dbTankTarget.RelativePoint..[[", ]]..dbTankTarget.X..[[, ]]..dbTankTarget.Y..[[)
					elseif unit == "maintank" then
						self:SetHeight(]]..tankHeight..[[)
						self:SetWidth(]]..dbTank.Width..[[)
					end
				]])
				oUF_LUI_maintank:Show()

				for i = 1, 4 do
					if _G["oUF_LUI_maintankUnitButton"..i] then
						_G["oUF_LUI_maintankUnitButton"..i]:Enable()
						_G["oUF_LUI_maintankUnitButton"..i]:ClearAllPoints()
						_G["oUF_LUI_maintankUnitButton"..i]:UpdateAllElements('refreshUnit')
					end
				end
			else
				local tank = SpawnGroupHeader("oUF_LUI_maintank", "maintank", 4,
					"showRaid", true,
					"groupFilter", "MAINTANK",
					"template", "oUF_LUI_maintank",
					"showPlayer", true,
					"unitsPerColumn", 4,
					"point", opposite,
					"xOffset", growdir == "LEFT" and - dbUnit.Padding or dbUnit.Padding,
					"yOffset", growdir == "BOTTOM" and - tankVerticalPadding or tankVerticalPadding,
					"oUF-initialConfigFunction", [[
						local unit = ...
						if unit == "maintanktargettarget" then
							self:SetHeight(]]..tankToTHeight..[[)
							self:SetWidth(]]..dbTankToT.Width..[[)
							self:SetPoint("]]..dbTankToT.Point..[[", self:GetParent(), "]]..dbTankToT.RelativePoint..[[", ]]..dbTankToT.X..[[, ]]..dbTankToT.Y..[[)
						elseif unit == "maintanktarget" then
							self:SetHeight(]]..tankTargetHeight..[[)
							self:SetWidth(]]..dbTankTarget.Width..[[)
							self:SetPoint("]]..dbTankTarget.Point..[[", self:GetParent(), "]]..dbTankTarget.RelativePoint..[[", ]]..dbTankTarget.X..[[, ]]..dbTankTarget.Y..[[)
						elseif unit == "maintank" then
							self:SetHeight(]]..tankHeight..[[)
							self:SetWidth(]]..dbTank.Width..[[)
						end
					]]
				)

				tank:SetScale(dbUnit.Scale)
				module:PositionFrame(tank, dbUnit, x, y)
				tank:Show()
			end

			module.ToggleUnit("maintanktarget")
		else
			if oUF_LUI_maintank then
				oUF_LUI_maintank:Hide()
				for i = 1, 4 do
					if _G["oUF_LUI_maintankUnitButton"..i] then _G["oUF_LUI_maintankUnitButton"..i]:Disable() end
					if _G["oUF_LUI_maintankUnitButton"..i.."target"] then _G["oUF_LUI_maintankUnitButton"..i.."target"]:Disable() end
					if _G["oUF_LUI_maintankUnitButton"..i.."targettarget"] then _G["oUF_LUI_maintankUnitButton"..i.."targettarget"]:Disable() end
				end
			end

			module.ToggleUnit("maintanktarget", false)
		end
	end,

	maintanktarget = function(override)
		local dbUnit = module.db.profile.maintanktarget
		if override == nil then override = dbUnit.Enable end

		if override and dbUnit.Enable then
			for i = 1, 4 do
				if _G["oUF_LUI_maintankUnitButton"..i.."target"] then
					_G["oUF_LUI_maintankUnitButton"..i.."target"]:ClearAllPoints()
					_G["oUF_LUI_maintankUnitButton"..i.."target"]:SetPoint(dbUnit.Point, _G["oUF_LUI_maintankUnitButton"..i], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
					_G["oUF_LUI_maintankUnitButton"..i.."target"]:Enable()
					_G["oUF_LUI_maintankUnitButton"..i.."target"]:UpdateAllElements('refreshUnit')
				end
			end

			module.ToggleUnit("maintanktargettarget")
		else
			for i = 1, 4 do
				if _G["oUF_LUI_maintankUnitButton"..i.."target"] then _G["oUF_LUI_maintankUnitButton"..i.."target"]:Disable() end
			end

			module.ToggleUnit("maintanktargettarget", false)
		end
	end,

	maintanktargettarget = function(override)
		local dbUnit = module.db.profile.maintanktargettarget
		if override == nil then override = dbUnit.Enable end

		if override and dbUnit.Enable and dbUnit.Enable then
			for i = 1, 4 do
				if _G["oUF_LUI_maintankUnitButton"..i.."targettarget"] then
					_G["oUF_LUI_maintankUnitButton"..i.."targettarget"]:ClearAllPoints()
					_G["oUF_LUI_maintankUnitButton"..i.."targettarget"]:SetPoint(dbUnit.Point, _G["oUF_LUI_maintankUnitButton"..i.."target"], dbUnit.RelativePoint, dbUnit.X, dbUnit.Y)
					_G["oUF_LUI_maintankUnitButton"..i.."targettarget"]:Enable()
					_G["oUF_LUI_maintankUnitButton"..i.."targettarget"]:UpdateAllElements('refreshUnit')
				end
			end
		else
			for i = 1, 4 do
				if _G["oUF_LUI_maintankUnitButton"..i.."targettarget"] then _G["oUF_LUI_maintankUnitButton"..i.."targettarget"]:Disable() end
			end
		end
	end,

	raid = function(override)
		local dbUnit = module.db.profile.raid
		if override == nil then override = dbUnit.Enable end

		if override then
			local frameHeight = GetFrameHeight(dbUnit)
			local footprintHeight = GetFootprintHeight(dbUnit)
			local raidVerticalPadding = GetVerticalStackPadding(dbUnit)
			if IsAddOnLoaded("Plexus") or IsAddOnLoaded("Grid2") or IsAddOnLoaded("VuhDo") or IsAddOnLoaded("HealBot") or IsAddOnLoaded("DandersFrames") then
				return
			end
			if oUF_LUI_raid then
				oUF_LUI_raid:SetWidth(dbUnit.Width * 5 + dbUnit.GroupPadding * 4)
				oUF_LUI_raid:SetHeight(footprintHeight * 5 + dbUnit.Padding * 4)

				for i = 1, 5 do
					local header = _G["oUF_LUI_raid_25_"..i]
					if i ~= 1 then
						header:SetPoint("TOPLEFT", _G["oUF_LUI_raid_25_"..i-1], "TOPRIGHT", dbUnit.GroupPadding, 0)
					end
					header:SetAttribute("yOffset", - raidVerticalPadding)
					header:SetAttribute("oUF-initialConfigFunction", [[
						self:SetHeight(]]..frameHeight..[[)
						self:SetWidth(]]..dbUnit.Width..[[)
					]])
					for j = 1, 5 do
						local frame = _G["oUF_LUI_raid_25_"..i.."UnitButton"..j]
						if frame then
							frame:Enable()
							frame:UpdateAllElements('refreshUnit')
						end
					end
				end

				local width40 = (5 * dbUnit.Width - 3 * dbUnit.GroupPadding) / 8

				for i = 1, 8 do
					local header = _G["oUF_LUI_raid_40_"..i]
					if i ~= 1 then
						header:SetPoint("TOPLEFT", _G["oUF_LUI_raid_40_"..i-1], "TOPRIGHT", dbUnit.GroupPadding, 0)
					end
					header:SetAttribute("yOffset", - raidVerticalPadding)
					header:SetAttribute("oUF-initialConfigFunction", [[
						self:SetHeight(]]..frameHeight..[[)
						self:SetWidth(]]..width40..[[)
					]])
					for j = 1, 5 do
						local frame = _G["oUF_LUI_raid_40_"..i.."UnitButton"..j]
						if frame then
							frame:Enable()
							frame:UpdateAllElements('refreshUnit')
						end
					end
				end

				oUF_LUI_raid:ClearAllPoints()
				module:PositionFrame(oUF_LUI_raid, dbUnit)
				oUF_LUI_raid:Show()

				RegisterStateDriver(oUF_LUI_raid_25, "visibility", "[@raid26,exists] hide; show")
				RegisterStateDriver(oUF_LUI_raid_40, "visibility", "[@raid26,exists] show; hide")
			else
				local raidAnchor = CreateFrame("Frame", "oUF_LUI_raid", UIParent)
				raidAnchor:SetWidth(dbUnit.Width * 5 + dbUnit.GroupPadding * 4)
				raidAnchor:SetHeight(footprintHeight * 5 + dbUnit.Padding * 4)
				module:PositionFrame(raidAnchor, dbUnit)

				local raid25 = CreateFrame("Frame", "oUF_LUI_raid_25", raidAnchor, "SecureHandlerStateTemplate")
				raid25:SetWidth(1)
				raid25:SetHeight(1)
				raid25:SetPoint("TOPLEFT", raidAnchor, "TOPLEFT", 0, 0)
				RegisterStateDriver(raid25, "visibility", "[@raid26,exists] hide; show")
				local raid25table = {}
				for i = 1, 5 do
					raid25table[i] = SpawnGroupHeader("oUF_LUI_raid_25_"..i, "raid", 5,
						"showRaid", true,
						"showPlayer", true,
						"showSolo", true,
						"groupFilter", "1,2,3,4,5,6,7,8",
						"groupBy", "GROUP",
						"groupingOrder", "1,2,3,4,5,6,7,8",
						"startingIndex", (i - 1) * 5 + 1,
						"unitsPerColumn", 5,
						"maxColumns", 1,
						"yOffset", - raidVerticalPadding,
						"oUF-initialConfigFunction", [[
							self:SetHeight(]]..frameHeight..[[)
							self:SetWidth(]]..dbUnit.Width..[[)
						]]
					)
					raid25table[i]:SetParent(raid25)
					raid25table[i]:Show()
					if i == 1 then
						raid25table[i]:SetPoint("TOPLEFT", raid25, "TOPLEFT", 0, 0)
					else
						raid25table[i]:SetPoint("TOPLEFT", raid25table[i-1], "TOPRIGHT", dbUnit.GroupPadding, 0)
					end
				end

				local raid40 = CreateFrame("Frame", "oUF_LUI_raid_40", raidAnchor, "SecureHandlerStateTemplate")
				raid40:SetWidth(1)
				raid40:SetHeight(1)
				raid40:SetPoint("TOPLEFT", raidAnchor, "TOPLEFT", 0, 0)
				RegisterStateDriver(raid40, "visibility", "[@raid26,exists] show; hide")

				local width40 = (5 * dbUnit.Width - 3 * dbUnit.GroupPadding) / 8

				local raid40table = {}
				for i = 1, 8 do
					raid40table[i] = SpawnGroupHeader("oUF_LUI_raid_40_"..i, "raid", 5,
						"showRaid", true,
						"showPlayer", true,
						"showSolo", true,
						"groupFilter", tostring(i),
						"yOffset", - raidVerticalPadding,
						"oUF-initialConfigFunction", [[
							self:SetHeight(]]..frameHeight..[[)
							self:SetWidth(]]..width40..[[)
						]]
					)
					raid40table[i]:SetParent(raid40)
					raid40table[i]:Show()
					if i == 1 then
						raid40table[i]:SetPoint("TOPLEFT", raid40, "TOPLEFT", 0, 0)
					else
						raid40table[i]:SetPoint("TOPLEFT", raid40table[i-1], "TOPRIGHT", dbUnit.GroupPadding, 0)
					end
				end
			end

			for _, size in ipairs({25, 40}) do
				local count = size == 25 and 5 or 8
				local width = size == 25 and dbUnit.Width or (5 * dbUnit.Width - 3 * dbUnit.GroupPadding) / 8
				for group = 1, count do
					local header = _G["oUF_LUI_raid_"..size.."_"..group]
					module:ConfigureRaidGroupLabel(header, group, width, header:GetAttribute("point"), false, size == 25)
				end
			end
			oUF:DisableBlizzard("raid")

		else
			if oUF_LUI_raid then
				for i = 1, 5 do
					for j = 1, 5 do
						local frame = _G["oUF_LUI_raid_25_"..i.."UnitButton"..j]
						if frame then frame:Disable() end
					end
				end

				for i = 1, 8 do
					for j = 1, 5 do
						local frame = _G["oUF_LUI_raid_40_"..i.."UnitButton"..j]
						if frame then frame:Disable() end
					end
				end

				if oUF_LUI_raid_25 then
					UnregisterStateDriver(oUF_LUI_raid_25, "visibility")
					oUF_LUI_raid_25:Hide()
				end
				if oUF_LUI_raid_40 then
					UnregisterStateDriver(oUF_LUI_raid_40, "visibility")
					oUF_LUI_raid_40:Hide()
				end

				oUF_LUI_raid:Hide()
			end
		end
	end,
}, ToggleMT)

local pendingUnitSettings = {}
local pendingSettingsFrame = CreateFrame("Frame")

pendingSettingsFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")

	local queued = pendingUnitSettings
	pendingUnitSettings = {}

	for unit, force in pairs(queued) do
		module.ApplySettings(unit, force)
	end
	if module.RefreshUnitframePreview then module:RefreshUnitframePreview() end
end)

local function ApplyIndicators(frame, styleUnit, dbUnit, update)
	if dbUnit.DispelIndicator then
		module.funcs.DispelIndicator(frame, frame.LUIPreviewUnit or frame.__unit, dbUnit)
		-- The indicator may be the first aura container added after spawn.
		if dbUnit.DispelIndicator.Enable then frame:EnableElement("Auras") end
	end
	for key, icons in pairs(iconlist) do
		local indicatorDB = dbUnit[indicatorDBKeys[key]]
		if indicatorDB then
			if indicatorDB.Enable then
				module.funcs[icons[1]](frame, styleUnit, dbUnit)
				for _, icon in pairs(icons) do
					frame:EnableElement(icon)
					if frame[icon] then
						frame[icon]:Show()
						if update and frame[icon].ForceUpdate then frame[icon]:ForceUpdate() end
					end
				end
			else
				for _, icon in pairs(icons) do
					frame:DisableElement(icon)
					if frame[icon] then frame[icon]:Hide() end
				end
			end
		end
	end
end

-- Indicator edits do not need to rebuild bars, auras or active castbar previews.
module.ApplyIndicatorSettings = function(unit)
	if InCombatLockdown() then
		pendingUnitSettings[unit] = pendingUnitSettings[unit] or false
		pendingSettingsFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	local dbUnit = module.db.profile[unit]
	for _, framename in pairs(module.framelist[unit]) do
		local frame = _G[framename]
		if frame then
			ApplyIndicators(frame, frame.LUIStyleUnit or frame.__unit, dbUnit, true)
		end
	end
end

module.ApplySettings = function(unit, force)
	-- Unitframes are protected. Option changes may update the database in
	-- combat, but every frame mutation must wait until combat lockdown ends.
	if InCombatLockdown() then
		pendingUnitSettings[unit] = force or pendingUnitSettings[unit] or false
		pendingSettingsFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
		return
	end

	local dbUnit = module.db.profile[unit]

	for _, framename in pairs(module.framelist[unit]) do
		local frame = _G[framename]

		if frame and (dbUnit.Enable ~= false or force or frame.LUIPreview) then
			local styleUnit = frame.LUIStyleUnit or frame.__unit
			local runtimeUnit = frame.LUIPreviewUnit or frame.__unit
			if framename:find("oUF_LUI_raid_40") or frame.LUIRaidWidePreview then
				frame:SetWidth((dbUnit.Width * 5 - dbUnit.GroupPadding * 3) / 8)
			else
				frame:SetWidth(dbUnit.Width)
			end
			frame:SetHeight(dbUnit.Height)

			-- bars
			module.funcs.Health(frame, styleUnit, dbUnit)
			module.funcs.Power(frame, styleUnit, dbUnit)
			module.funcs.FrameBackdrop(frame, styleUnit, dbUnit)

			-- texts
			if unit == "raid" then
				module.funcs.RaidInfo(frame, styleUnit, dbUnit)
			else
				module.funcs.Info(frame, styleUnit, dbUnit)
			end

			module.funcs.RaidGroupText(frame, styleUnit, dbUnit)
			module.funcs.HealthValue(frame, styleUnit, dbUnit)
			module.funcs.HealthPercent(frame, styleUnit, dbUnit)
			module.funcs.HealthMissing(frame, styleUnit, dbUnit)
			module.funcs.AbsorbText(frame, styleUnit, dbUnit)

			module.funcs.PowerValue(frame, styleUnit, dbUnit)
			module.funcs.PowerPercent(frame, styleUnit, dbUnit)
			module.funcs.PowerMissing(frame, styleUnit, dbUnit)

			-- icons
			ApplyIndicators(frame, styleUnit, dbUnit)

			-- player specific
			if unit == "player" then

				-- runes
				if LUI.DEATHKNIGHT then
					module.funcs.Runes(frame, styleUnit, module.db.profile.player)
					if dbUnit.RunesBar.Enable then
						frame:EnableElement("Runes")
					else
						frame:DisableElement("Runes")
						frame.Runes:Hide()
					end
				end

				-- ClassPower
				if supportsClassPower then
					module.funcs.ClassPower(frame, styleUnit, module.db.profile.player)
					if dbUnit.ClassPowerBar.Enable then
						frame:EnableElement("ClassPower")
					else
						frame:DisableElement("ClassPower")
						frame.ClassPower:Hide()
					end
				end

				-- Totems
				if LUI.SHAMAN then
					module.funcs.Totems(frame, styleUnit, module.db.profile.player)
					if dbUnit.TotemsBar.Enable then
						frame:EnableElement("Totems")
						frame.Totems:Show()
					else
						frame:DisableElement("Totems")
						frame.Totems:Hide()
					end
				end

				-- Additional Power
				if module.supportsAdditionalPower then
					module.funcs.AdditionalPower(frame, styleUnit, module.db.profile.player)
					if dbUnit.AdditionalPowerBar.Enable then
						frame:EnableElement("AdditionalPower")
					else
						frame:DisableElement("AdditionalPower")
						frame.AdditionalPower.SetPosition()
					end
				end
			end

			-- portrait
			if dbUnit.Portrait and dbUnit.Portrait.Enable then
				module.funcs.Portrait(frame, runtimeUnit, dbUnit)
				frame:EnableElement("Portrait")
				frame.Portrait:Show()
			else
				if frame.Portrait then
					frame:DisableElement("Portrait")
					frame.Portrait:Hide()
				end
			end

			-- alt power
			if unit == "player" or unit == "pet" then
				if module.db.profile.player.AlternativePowerBar.Enable then
					module.funcs.AlternativePower(frame, styleUnit, dbUnit)
					frame:EnableElement("AlternativePower")
					frame.AlternativePower.SetPosition()
				else
					if frame.AlternativePower then
						frame:DisableElement("AlternativePower")
						frame.AlternativePower.SetPosition()
					end
				end
			end

			-- auras
			if dbUnit.Aura then
				if dbUnit.Aura.Buffs.Enable then
					module.funcs.Buffs(frame, runtimeUnit, dbUnit)
				else
					if frame.Buffs then frame.Buffs:Hide() end
				end

				if dbUnit.Aura.Debuffs.Enable then
					module.funcs.Debuffs(frame, runtimeUnit, dbUnit)
				else
					if frame.Debuffs then frame.Debuffs:Hide() end
				end

				-- Buffs/Debuffs are Blizzard AuraContainers in 12.1, not oUF elements.
				if frame.Buffs and frame.Buffs.SetEnabled then
					frame.Buffs:SetEnabled(dbUnit.Aura.Buffs.Enable == true)
				end
				if frame.Debuffs and frame.Debuffs.SetEnabled then
					frame.Debuffs:SetEnabled(dbUnit.Aura.Debuffs.Enable == true)
				end
			end

			-- combat feedback text
			if dbUnit.CombatFeedback then
				module.funcs.CombatFeedbackText(frame, styleUnit, dbUnit)
				frame:UpdateCombatFeedback()
			end

			-- castbar
			if dbUnit.Castbar then
				if module:UnitSupportsCastbar(unit) and dbUnit.Castbar.General.Enable then
					module.funcs.Castbar(frame, styleUnit, dbUnit)
					frame:EnableElement("Castbar")
				else
					frame:DisableElement("Castbar")
					if frame.Castbar then frame.Castbar:Hide() end
				end
			end

			-- aggro glow
			if dbUnit.Border.Aggro then
				module.funcs.AggroGlow(frame, styleUnit, dbUnit)
				frame:EnableElement("ThreatIndicator")
			else
				frame:DisableElement("ThreatIndicator")
			end

			-- heal prediction
			if dbUnit.HealthPredictionBar then
				module.funcs.HealthPrediction(frame, styleUnit, dbUnit)
			end
			if dbUnit.TotalAbsorbBar then
				module.funcs.TotalAbsorb(frame, styleUnit, dbUnit)
			end
			if dbUnit.HealthPredictionBar or dbUnit.TotalAbsorbBar then
				frame:DisableElement("Health")
				frame:EnableElement("Health")
			end

			-- Range fading can be switched on after the frame was created. The
			-- original layout only registered the element during initial spawn.
			local useRange = unit == "raid" or (unit == "party" and dbUnit.RangeFade)
			if useRange then
				frame.Range = frame.Range or {insideAlpha = 1, outsideAlpha = 0.5}
				frame:EnableElement("Range")
			else
				frame:DisableElement("Range")
				frame:SetAlpha(1)
			end
			module:ConfigureFading(frame, dbUnit)

			if unit == "targettarget" or unit == "targettargettarget" or unit == "focustarget" or unit == "focus" then
				if not frame.V2Tex then
					if unit == "targettarget" then
						module.funcs.V2Textures(frame, oUF_LUI_target)
					elseif unit == "targettargettarget" then
						module.funcs.V2Textures(frame, oUF_LUI_targettarget)
					elseif unit == "focustarget" then
						module.funcs.V2Textures(frame, oUF_LUI_focus)
					elseif unit == "focus" then
						module.funcs.V2Textures(frame, oUF_LUI_player)
					end
				end
				frame.V2Tex:Reposition()
				if module.db.profile.Settings.ShowV2Textures then frame.V2Tex:Show() else frame.V2Tex:Hide() end
			elseif unit == "partytarget" then
				if not frame.V2Tex then module.funcs.V2Textures(frame, _G["oUF_LUI_partyUnitButton"..frame:GetName():match("%d")]) end
				frame.V2Tex:Reposition()
				if module.db.profile.Settings.ShowV2PartyTextures then frame.V2Tex:Show() else frame.V2Tex:Hide() end
			elseif unit == "arenatarget" then
				if not frame.V2Tex then module.funcs.V2Textures(frame, _G["oUF_LUI_arena"..frame:GetName():match("%d")]) end
				frame.V2Tex:Reposition()
				if module.db.profile.Settings.ShowV2ArenaTextures then frame.V2Tex:Show() else frame.V2Tex:Hide() end
			elseif unit == "bosstarget" then
				if not frame.V2Tex then module.funcs.V2Textures(frame, _G["oUF_LUI_boss"..frame:GetName():match("%d")]) end
				frame.V2Tex:Reposition()
				if module.db.profile.Settings.ShowV2BossTextures then frame.V2Tex:Show() else frame.V2Tex:Hide() end
			end

			LUI.Profiler.TraceScope(frame, unit, "Unitframes", 2)
			frame:UpdateAllElements('refreshUnit')
			if unit == "arena" and module.UpdateArenaPreparation then
				module:UpdateArenaPreparation(frame)
			end
		elseif frame then
			module:DisableFading(frame)
		end
	end
end
