------------------------------------------------------------------------
--	oUF LUI Layout
--	Version 3.6.1
-- 	Date: 08/30/2011
--	DO NOT USE THIS LAYOUT WITHOUT LUI
------------------------------------------------------------------------

---@class LUIAddon
local LUI = select(2, ...)

---@class LUI.Unitframes
local module = LUI:GetModule("Unitframes")
local Media = LibStub("LibSharedMedia-3.0")

---@class oUF
local oUF = LUI.oUF

local UnitPowerMax = _G.UnitPowerMax
local UnitIsUnit, UnitIsGhost, UnitIsDead = _G.UnitIsUnit, _G.UnitIsGhost, _G.UnitIsDead
local UnitIsPVP = _G.UnitIsPVP
local UnitIsConnected, UnitIsAFK = _G.UnitIsConnected, _G.UnitIsAFK
local UnitPowerType, GetUnitPowerBarTextureInfo = _G.UnitPowerType, _G.GetUnitPowerBarTextureInfo
local UnitHasVehicleUI = _G.UnitHasVehicleUI
local UnitClass, GetPVPTimer = _G.UnitClass, _G.GetPVPTimer
local format = string.format
local floor = math.floor

local function GetUnitClassColor(unit)
	local _, class = UnitClass(unit)
	if class == nil then return end
	if issecretvalue(class) then return C_ClassColor.GetClassColor(class) end
	return module.colors.class[class] or C_ClassColor.GetClassColor(class)
end

local function BarInterpolation(enabled)
	return enabled and Enum.StatusBarInterpolation.ExponentialEaseOut
		or Enum.StatusBarInterpolation.Immediate
end

local function PostUpdateGroupIndicator(element)
	local unit = element.__owner.__unit
	if issecretvalue(unit) or type(unit) ~= "string" then return end
	local isPlayer = unit == "player" or UnitIsUnit(unit, "player")
	if issecretvalue(isPlayer) or not isPlayer then return end

	-- Leader flags can outlive the final member leaving a party. Only gate the
	-- player's own indicator; a solo player's target can lead another group.
	local homeGroup = IsInGroup(LE_PARTY_CATEGORY_HOME)
	local instanceGroup = IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
	if not issecretvalue(homeGroup) and not homeGroup
		and not issecretvalue(instanceGroup) and not instanceGroup then
		element:Hide()
	end
end

local function UpdatePvPIndicator(self, event, unit)
	if unit and unit ~= self.__unit then return end
	unit = unit or self.__unit
	local icon = self.PvPIndicator
	local faction = UnitFactionGroup(unit)
	if unit == "player" and UnitIsMercenary(unit) then
		if faction == "Horde" then
			faction = "Alliance"
		elseif faction == "Alliance" then
			faction = "Horde"
		end
	end

	if UnitIsPVPFreeForAll(unit) then
		faction = "FFA"
		icon:SetAlpha(1)
	elseif faction == "Horde" or faction == "Alliance" then
		-- Retail 12.1.0's oUF path inverts this test. Let the native widget
		-- consume the flag directly, including a restricted PvP boolean.
		icon:SetAlphaFromBoolean(UnitIsPVP(unit), 1, 0)
	else
		icon:SetAlpha(0)
	end
	if faction == "FFA" or faction == "Horde" or faction == "Alliance" then
		icon:SetTexture("Interface\\TargetingFrame\\UI-PVP-" .. faction)
		icon:SetTexCoord(0, 0.65625, 0, 0.65625)
	end
	icon:Show()
end

local function UpdatePortrait(self, event, unit)
	local frameUnit = self.__unit
	if issecretvalue(frameUnit) or not frameUnit then return end
	if not issecretvalue(unit) and unit and unit ~= frameUnit
		and C_Secrets.CanCompareUnitTokens(frameUnit, unit) then
		local isSameUnit = UnitIsUnit(frameUnit, unit)
		if not issecretvalue(isSameUnit) and not isSameUnit then return end
	end
	-- An event's unit comparison can be secret during combat/model changes.
	-- Refresh this frame's own model when the event cannot be ruled out.
	unit = frameUnit
	local element = self.Portrait
	if element.PreUpdate then element:PreUpdate(unit) end

	local connected, visible = UnitIsConnected(unit), UnitIsVisible(unit)
	local guid = UnitGUID(unit)
	-- PlayerModel:SetUnit requires a declassified identity.
	local unavailable = issecretvalue(guid)
		or (not issecretvalue(connected) and not connected)
		or (not issecretvalue(visible) and not visible)
	local changed = event ~= "OnUpdate" or element.LUIPortraitUnavailable ~= unavailable
	if not changed and not issecretvalue(guid) and not issecretvalue(element.LUIPortraitGUID) then
		changed = element.LUIPortraitGUID ~= guid
	end

	if changed then
		if unavailable then
			element:SetCamDistanceScale(0.25)
			element:SetPortraitZoom(0)
			element:SetPosition(0, 0, 0.25)
			element:ClearModel()
			element:SetModel("Interface\\Buttons\\TalkToMeQuestionMark.m2")
		else
			element:SetCamDistanceScale(1)
			element:SetPortraitZoom(1)
			element:SetPosition(0, 0, 0)
			element:ClearModel()
			element:SetUnit(unit)
		end
		element.LUIPortraitGUID = guid
		element.LUIPortraitUnavailable = unavailable
	end

	if element.PostUpdate then return element:PostUpdate(unit, changed) end
end

local function UpdatePortraitRestrictions(self, event)
	if self:IsElementEnabled("Portrait") and not self:IsElementPaused("Portrait") then
		return UpdatePortrait(self, event)
	end
end

local CastbarSecondsFormatter = C_StringUtil.CreateSecondsFormatter()
CastbarSecondsFormatter:SetDefaultAbbreviation(Enum.SecondsFormatterAbbreviation.OneLetter)
CastbarSecondsFormatter:SetMinInterval(Enum.SecondsFormatterInterval.Seconds)
CastbarSecondsFormatter:SetMillisecondsThreshold(60)

local ADDITIONAL_POWER_BAR_INDEX = Enum.PowerType.Mana
local MAX_TOTEMS = _G.MAX_TOTEMS
local MAX_CLASS_POWER_POINTS = 10

local supportsClassPower = module.supportsClassPower

------------------------------------------------------------------------
--	Textures and Medias
------------------------------------------------------------------------

local mediaPath = [=[Interface\Addons\LUI\media\]=]

local highlightTex = mediaPath..[=[statusbars\highlightTex.tga]=]
local normTex = mediaPath..[=[statusbars\ufNameplates.tga]=]
local buttonTex = mediaPath..[=[buttons\ufAura.tga]=]
local aggroTex = mediaPath..[=[textures\ufAggro.tga]=]
local glowTex = LUI.Media.glowTex
local blankTex = LUI.Media.blank

local backdrop = {
	bgFile = blankTex,
	insets = {top = -1, left = -1, bottom = -1, right = -1},
}

local backdrop2 = {
	bgFile = blankTex,
	edgeFile = blankTex,
	tile = false, tileSize = 0, edgeSize = 1,
	insets = {top = -1, left = -1, bottom = -1, right = -1},
}

local PercentFormats = {
	["Absolut & Percent"] = true,
	["Absolut Short & Percent"] = true,
	["Standard & Percent"] = true,
	["Standard Short & Percent"] = true,
}

local PercentCurve = C_CurveUtil.CreateCurve()
PercentCurve:SetType(Enum.LuaCurveType.Linear)
PercentCurve:AddPoint(0, 0)
PercentCurve:AddPoint(1, 100)

-- We cannot compare Health/Power values to know if something is full or not.
-- However we can have a curve that is 1 for everything below 100% using HealthPercent/PowerPercent and use the result as an alpha value to control visibility.
local NotFullCurve = C_CurveUtil.CreateCurve()
NotFullCurve:SetType(Enum.LuaCurveType.Step)
NotFullCurve:AddPoint(0.999, 1)
NotFullCurve:AddPoint(1, 0)

local PowerActiveCurve = C_CurveUtil.CreateCurve()
PowerActiveCurve:SetType(Enum.LuaCurveType.Step)
PowerActiveCurve:AddPoint(0, 0)
PowerActiveCurve:AddPoint(0.001, 1)
PowerActiveCurve:AddPoint(0.999, 1)
PowerActiveCurve:AddPoint(1, 0)

-- Visibility depends only on the two saved options, not on current power.
-- Reuse these four possible curves across all units and power updates.
local PowerTextCurves = { [0] = PowerActiveCurve }
local function GetPowerTextCurve(text)
	local key = (text.ShowEmpty and 2 or 0) + (text.ShowFull and 1 or 0)
	local curve = PowerTextCurves[key]
	if not curve then
		curve = C_CurveUtil.CreateCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		curve:AddPoint(0, text.ShowEmpty and 1 or 0)
		curve:AddPoint(0.001, 1)
		curve:AddPoint(0.999, 1)
		curve:AddPoint(1, text.ShowFull and 1 or 0)
		PowerTextCurves[key] = curve
	end
	return curve
end

local function GetPowerTextAlpha(unit, displayType, text)
	-- These saved options make the text visible at every power value.
	if text.ShowEmpty and text.ShowFull then return 1 end
	return UnitPowerPercent(unit, displayType, false, GetPowerTextCurve(text))
end

-- Show only when full
local IsFullCurve = C_CurveUtil.CreateCurve()
IsFullCurve:SetType(Enum.LuaCurveType.Step)
IsFullCurve:AddPoint(0.999, 0)
IsFullCurve:AddPoint(1, 1)

-- Native curve evaluation accepts restricted shield values without Lua comparisons.
local function SetFontString(parent, fontName, fontHeight, fontStyle)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(fontName, fontHeight, fontStyle or "")
	fs:SetJustifyH("LEFT")
	fs:SetShadowColor(0, 0, 0)
	fs:SetShadowOffset(1.25, -1.25)
	return fs
end

local function GetUnitFrameTooltipUnit(self)
	local unit = self:GetAttribute("unit")
	if type(unit) == "string" and not issecretvalue(unit) then
		return unit
	end

	unit = self.__unit
	if type(unit) == "string" and not issecretvalue(unit) then
		return unit
	end
end

local function UpdateUnitFrameTooltip(self)
	if LUI:TooltipHasWidgets(GameTooltip) then return end
	local unit = GetUnitFrameTooltipUnit(self)
	if not unit then return end

	GameTooltip_SetDefaultAnchor(GameTooltip, self)
	local hasTooltip = GameTooltip:SetUnit(unit, true)
	if not issecretvalue(hasTooltip) and hasTooltip then
		GameTooltip:Show()
		self.UpdateTooltip = UpdateUnitFrameTooltip
	else
		self.UpdateTooltip = nil
	end
end

local function UnitFrame_OnEnter(self)
	UpdateUnitFrameTooltip(self)
	if self.Highlight then self.Highlight:Show() end
end

local function UnitFrame_OnLeave(self)
	self.UpdateTooltip = nil
	if GameTooltip:IsOwned(self) and not LUI:TooltipHasWidgets(GameTooltip) then
		GameTooltip:FadeOut()
	end
	if self.Highlight then self.Highlight:Hide() end
end

local function UpdateHealthDisplay(self, unit, current, max)
	if self.__unit ~= unit then return end
	local health = self.Health

	local unitConnected = UnitIsConnected(unit)
	local unitGhost = UnitIsGhost(unit)
	local unitDead = UnitIsDead(unit)
	local unitAFK = UnitIsAFK(unit)

	if not issecretvalue(unitConnected) and not unitConnected then
		health.value:SetText(health.value.ShowDead and "|cffD7BEA5<Offline>|r" or "")
		health.valuePercent:SetText(health.valuePercent.ShowDead and "|cffD7BEA5<Offline>|r" or "")
		health.valueMissing:SetText("")
	elseif not issecretvalue(unitGhost) and unitGhost then
		health.value:SetText(health.value.ShowDead and "|cffD7BEA5<Ghost>|r" or "")
		health.valuePercent:SetText(health.valuePercent.ShowDead and "|cffD7BEA5<Ghost>|r" or "")
		health.valueMissing:SetText("")
	elseif not issecretvalue(unitDead) and unitDead then
		health.value:SetText(health.value.ShowDead and "|cffD7BEA5<Dead>|r" or "")
		health.valuePercent:SetText(health.valuePercent.ShowDead and "|cffD7BEA5<Dead>|r" or "")
		health.valueMissing:SetText("")
	else
		-- Only query native curves used by enabled texts. The results may be
		-- restricted; pass them to widgets without inspecting their values.
		local healthPercent
		if health.valuePercent.Enable or (health.value.Enable and PercentFormats[health.value.Format]) then
			healthPercent = health.values:EvaluateCurrentHealthPercent(PercentCurve)
		end
		local notFullAlpha
		if (health.value.Enable and not health.value.ShowAlways)
			or (health.valuePercent.Enable and not health.valuePercent.ShowAlways)
			or (health.valueMissing.Enable and not health.valueMissing.ShowAlways) then
			notFullAlpha = health.values:EvaluateCurrentHealthPercent(NotFullCurve)
		end

		if self.Info.OnlyWhenFull then
			self.Info:SetAlpha(health.values:EvaluateCurrentHealthPercent(IsFullCurve))
		else
			self.Info:SetAlpha(1)
		end

		if health.value.Enable == true then
			if health.value.Format == "Absolut" then
				health.value:SetFormattedText("%s/%s", current, max)
			elseif health.value.Format == "Absolut & Percent" then
				health.value:SetFormattedText("%s/%s | %.1f%%", current, max, healthPercent)
			elseif health.value.Format == "Absolut Short" then
				health.value:SetFormattedText("%s/%s", AbbreviateNumbers(current), AbbreviateNumbers(max))
			elseif health.value.Format == "Absolut Short & Percent" then
				health.value:SetFormattedText("%s/%s | %.1f%%", AbbreviateNumbers(current), AbbreviateNumbers(max), healthPercent)
			elseif health.value.Format == "Standard" then
				health.value:SetFormattedText("%s", current)
			elseif health.value.Format == "Standard & Percent" then
				health.value:SetFormattedText("%s | %.1f%%", current, healthPercent)
			elseif health.value.Format == "Standard Short" then
				health.value:SetFormattedText("%s", AbbreviateNumbers(current))
			elseif health.value.Format == "Standard Short & Percent" then
				health.value:SetFormattedText("%s | %.1f%%", AbbreviateNumbers(current), healthPercent)
			else
				health.value:SetFormattedText("%s", current)
			end

			health.value:SetAlpha(health.value.ShowAlways and 1 or notFullAlpha)
		else
			health.value:SetText("")
		end

		if health.valuePercent.Enable == true then
			health.valuePercent:SetFormattedText("%.1f%%", healthPercent)
			health.valuePercent:SetAlpha(health.valuePercent.ShowAlways and 1 or notFullAlpha)
		else
			health.valuePercent:SetText("")
		end

		if health.valueMissing.Enable == true then
			local healthMissing = UnitHealthMissing(unit)
			if health.valueMissing.ShortValue == true then
				health.valueMissing:SetFormattedText("-%s", AbbreviateNumbers(healthMissing))
			else
				health.valueMissing:SetFormattedText("-%s", healthMissing)
			end
			health.valueMissing:SetAlpha(health.valueMissing.ShowAlways and 1 or notFullAlpha)
		else
			health.valueMissing:SetText("")
		end
	end

	if not issecretvalue(unitAFK) and unitAFK then
		if health.value.ShowDead == true then
			health.value:SetText("|cffffffff<AFK>|r")
		end
		if health.valuePercent.ShowDead == true then
			health.valuePercent:SetText("|cffffffff<AFK>|r")
		end
	end
end

-- Keep opacity independent from background brightness. The second texture is
-- allocated with the bar, never in a color-update callback. For restricted RGB,
-- native additive blending applies the multiplier without Lua color arithmetic.
local function CreateBarBackground(bar, layer)
	local bg = bar:CreateTexture(nil, layer or "BORDER", nil, 0)
	bg:SetAllPoints(bar)
	bg:SetBlendMode("BLEND")
	bg.LUIColor = bar:CreateTexture(nil, layer or "BORDER", nil, 1)
	bg.LUIColor:SetAllPoints(bg)
	bg.LUIColor:SetBlendMode("ADD")
	bg.LUIColor:SetAlpha(0)
	return bg
end

local function ConfigureBarBackground(bg, settings)
	local texture = Media:Fetch("statusbar", settings.TextureBG)
	bg:SetTexture(texture)
	bg.LUIColor:SetTexture(texture)
	bg.LUIBaseAlpha = settings.BGAlpha
	bg.multiplier = settings.BGMultiplier
	bg.invert = settings.BGInvert
	bg:SetAlpha(settings.BGAlpha)
end

local function UpdateBarBackground(bg, r, g, b, healthInvert)
	local alpha = bg.LUIBaseAlpha or 1
	local mu = bg.multiplier or 1
	if not issecretvalue(r) and not issecretvalue(g) and not issecretvalue(b) then
		bg.LUIColor:SetAlpha(0)
		if bg.invert then
			if healthInvert then
				bg:SetVertexColor(r + (1-r) * mu, g + (1-g) * mu, b + (1-b) * mu)
			else
				bg:SetVertexColor((1-r) * mu, (1-g) * mu, (1-b) * mu)
			end
		else
			bg:SetVertexColor(r * mu, g * mu, b * mu)
		end
		bg:SetAlpha(alpha)
	else
		-- BLEND reserves the configured opacity, ADD supplies only the color.
		-- Both layers use the same media texture, including its per-pixel alpha.
		local base, tint = 0, mu
		if bg.invert and healthInvert then
			base, tint = mu, 1 - mu
		end
		-- A power-color complement cannot be calculated from restricted RGB.
		-- Retain normal shading in that case, rather than inspecting secret values.
		bg:SetVertexColor(base, base, base)
		bg:SetAlpha(alpha)
		bg.LUIColor:SetVertexColor(r, g, b)
		bg.LUIColor:SetAlpha(alpha * tint)
	end
end

local function SetHealthTextColor(health, text, unit, classColor, healthColor)
	if not text or not text.Enable then return classColor, healthColor end

	if text.color == "By Class" then
		if classColor == nil then classColor = GetUnitClassColor(unit) or false end
		if classColor then
			text:SetTextColor(classColor:GetRGB())
		else
			text:SetTextColor(1, 1, 1)
		end
	elseif text.color == "Individual" then
		text:SetTextColor(text.colorIndividual.r, text.colorIndividual.g, text.colorIndividual.b)
	else
		if healthColor == nil then
			healthColor = health.values:EvaluateCurrentHealthPercent(health.__owner.colors.health:GetCurve())
		end
		text:SetTextColor(healthColor:GetRGB())
	end
	return classColor, healthColor
end

local function PostUpdateHealthColor(health, unit, color)
	local useProfileColor = health.color == "Individual" and color == nil
	local r, g, b
	if color then
		r, g, b = color:GetRGB()
	elseif useProfileColor then
		r, g, b = health.colorIndividual.r, health.colorIndividual.g, health.colorIndividual.b
		health:SetStatusBarColor(r, g, b)
	else
		r, g, b = health:GetStatusBarColor()
	end

	UpdateBarBackground(health.bg, r, g, b, true)

	-- Share native color lookups within this update only; never cache unit data
	-- across events or inspect restricted color components.
	local classColor, healthColor
	classColor, healthColor = SetHealthTextColor(health, health.value, unit, classColor, healthColor)
	classColor, healthColor = SetHealthTextColor(health, health.valuePercent, unit, classColor, healthColor)
	classColor, healthColor = SetHealthTextColor(health, health.valueMissing, unit, classColor, healthColor)
	SetHealthTextColor(health, health.absorbText, unit, classColor, healthColor)
end

local function SetPowerTextColor(text, unit, classColor, r, g, b)
	if not text or not text.Enable then return classColor end

	if text.color == "By Class" then
		if classColor == nil then classColor = GetUnitClassColor(unit) or false end
		if classColor then
			text:SetTextColor(classColor:GetRGB())
		else
			text:SetTextColor(r, g, b)
		end
	elseif text.color == "Individual" then
		text:SetTextColor(text.colorIndividual.r, text.colorIndividual.g, text.colorIndividual.b)
	else
		text:SetTextColor(r, g, b)
	end
	return classColor
end

local function UpdatePowerDisplay(self, unit, current, min, max, displayType)
	if self.__unit ~= unit then return end
	local power = self.Power
	power.LUIDisplayType = displayType

	local unitConnected = UnitIsConnected(unit)
	local disconnected = not issecretvalue(unitConnected) and not unitConnected
	local unitGhost = UnitIsGhost(unit)
	local unitDead = UnitIsDead(unit)

	if disconnected or (not issecretvalue(unitGhost) and unitGhost) or (not issecretvalue(unitDead) and unitDead) then
		power.valueMissing:SetText("")
		power.valuePercent:SetText("")
		power.value:SetText("")
		return
	end

	local powerPercent
	if power.valuePercent.Enable or (power.value.Enable and PercentFormats[power.value.Format]) then
		powerPercent = UnitPowerPercent(unit, displayType, false, PercentCurve)
	end

	if power.value.Enable == true then
		if power.value.Format == "Absolut" then
			power.value:SetFormattedText("%s/%s", current, max)
		elseif power.value.Format == "Absolut & Percent" then
			power.value:SetFormattedText("%s/%s | %.1f%%", current, max, powerPercent)
		elseif power.value.Format == "Absolut Short" then
			power.value:SetFormattedText("%s/%s", AbbreviateNumbers(current), AbbreviateNumbers(max))
		elseif power.value.Format == "Absolut Short & Percent" then
			power.value:SetFormattedText("%s/%s | %.1f%%", AbbreviateNumbers(current), AbbreviateNumbers(max), powerPercent)
		elseif power.value.Format == "Standard" then
			power.value:SetFormattedText("%s", current)
		elseif power.value.Format == "Standard & Percent" then
			power.value:SetFormattedText("%s | %.1f%%", current, powerPercent)
		elseif power.value.Format == "Standard Short" then
			power.value:SetFormattedText("%s", AbbreviateNumbers(current))
		elseif power.value.Format == "Standard Short & Percent" then
			power.value:SetFormattedText("%s | %.1f%%", AbbreviateNumbers(current), powerPercent)
		else
			power.value:SetFormattedText("%s", current)
		end

		power.value:SetAlpha(GetPowerTextAlpha(unit, displayType, power.value))
	else
		power.value:SetText("")
	end

	if power.valuePercent.Enable == true then
		power.valuePercent:SetFormattedText("%.1f%%", powerPercent)
		power.valuePercent:SetAlpha(GetPowerTextAlpha(unit, displayType, power.valuePercent))
	else
		power.valuePercent:SetText("")
	end

	if power.valueMissing.Enable == true then
		local powerMissing = UnitPowerMissing(unit, displayType)
		if power.valueMissing.ShortValue == true then
			power.valueMissing:SetFormattedText("-%s", AbbreviateNumbers(powerMissing))
		else
			power.valueMissing:SetFormattedText("-%s", powerMissing)
		end

		power.valueMissing:SetAlpha(GetPowerTextAlpha(unit, displayType, power.valueMissing))
	else
		power.valueMissing:SetText("")
	end
end

local function GetPowerTypeColor(power, unit)
	local colors = power.__owner.colors.power
	local displayType = power.LUIDisplayType
	local color = displayType and colors[displayType]
	if not color then
		local powerType, token, r, g, b = UnitPowerType(unit)
		if not issecretvalue(token) then color = colors[token] end
		if not color then
			if issecretvalue(r) or issecretvalue(g) or issecretvalue(b) then
				return r, g, b
			elseif r ~= nil and g ~= nil and b ~= nil then
				if r > 1 or g > 1 or b > 1 then r, g, b = r / 255, g / 255, b / 255 end
				return r, g, b
			elseif not issecretvalue(powerType) then
				color = colors[powerType] or colors.MANA
			end
		end
	end
	if color then return color:GetRGB() end
end

local function UsesPowerTypeColor(text)
	return text and text.Enable and text.color == "By Type"
end

local function PostUpdatePowerColor(power, unit)
	local r, g, b
	if power.color == "Individual" then
		r, g, b = power.colorIndividual.r, power.colorIndividual.g, power.colorIndividual.b
		power:SetStatusBarColor(r, g, b)
	else
		-- oUF has already selected and applied the current Blizzard color. Read
		-- it back from the StatusBar and forward it without inspecting or doing
		-- arithmetic on callback RGB values, which may be secret on Retail.
		r, g, b = power:GetStatusBarColor()
	end

	UpdateBarBackground(power.bg, r, g, b)

	-- Texts have their own color mode. "By Type" must follow the displayed
	-- resource even when the bar uses an individual or class color.
	if UsesPowerTypeColor(power.value) or UsesPowerTypeColor(power.valuePercent) or UsesPowerTypeColor(power.valueMissing) then
		local typeR, typeG, typeB = GetPowerTypeColor(power, unit)
		if issecretvalue(typeR) or typeR ~= nil then r, g, b = typeR, typeG, typeB end
	end

	local classColor
	classColor = SetPowerTextColor(power.value, unit, classColor, r, g, b)
	classColor = SetPowerTextColor(power.valuePercent, unit, classColor, r, g, b)
	SetPowerTextColor(power.valueMissing, unit, classColor, r, g, b)
end

-- Keep LUI's secret-safe color handling outside the bundled oUF element.
-- These are the three color modes exposed by the PowerBar options.
local function UpdatePowerColor(self, event, unit)
	if self.__unit ~= unit then return end
	local power = self.Power
	local color, r, g, b
	if power.color == "By Class" then
		if UnitIsPlayer(unit) or UnitInPartyIsAI(unit) then
			color = GetUnitClassColor(unit)
		end
	elseif power.color == "By Type" then
		r, g, b = GetPowerTypeColor(power, unit)
	end
	if color then
		power:SetStatusBarColor(color:GetRGB())
	elseif issecretvalue(r) or r ~= nil then
		power:SetStatusBarColor(r, g, b)
	end
	PostUpdatePowerColor(power, unit)
end

-- oUF 14 owns the Health and Power status-bar values. LUI only formats
-- the values passed by oUF and applies presentation in PostUpdateColor.
-- Mirror the native absorb value into the part clipped to filled health.
-- The frame anchors handle overlap; no arithmetic on health/absorb values.
local function UpdateAbsorbBackfill(health)
	local backfill = health.AbsorbBackfill
	if not backfill then return end
	local amount = health.values:GetDamageAbsorbs()
	backfill:SetWidth(health:GetWidth())
	backfill:SetMinMaxValues(0, health.values:GetMaximumHealth())
	backfill:SetValue(amount)
end

local function UpdateAbsorbText(health, unit)
	local text = health.absorbText
	if not text or not text.Enable then return end

	-- Query the current total directly, including on absorb-only events.
	unit = unit or health.__owner.__unit
	local amount = UnitGetTotalAbsorbs(unit)
	local value
	if text.ShortValue then
		value = AbbreviateNumbers(amount)
	else
		value = BreakUpLargeNumbers(amount)
	end
	text:SetFormattedText("%s%s", text.Prefix, value)
	text:SetAlpha(text.Opacity or 1)
	-- Native status-bar clamping opens the text clip for any positive absorb.
	-- Only the saved option is tested in Lua; the shield value stays opaque.
	if text.ShowEmpty then
		text.VisibilityBar:SetValue(1)
	else
		text.VisibilityBar:SetValue(amount)
	end
end

local function AbsorbTextEvent(self, event, unit)
	if unit ~= self.__unit then return end
	-- Keep text updates independent of shield-bar creation and event order.
	UpdateAbsorbText(self.Health, unit)
end

local function PostUpdateHealth(health, unit, current, max, lossPerc)
	UpdateAbsorbBackfill(health)
	UpdateHealthDisplay(health.__owner, unit, current, max)
	UpdateAbsorbText(health, unit)
end

local function PostUpdatePower(power, unit, current, min, max, displayType)
	UpdatePowerDisplay(power.__owner, unit, current, min, max, displayType)

	-- oUF's native Power element calls Show() on every update. Keep the
	-- element active so LUI's power texts continue to receive secret-safe
	-- updates, but hide the actual bar when it is disabled in the layout.
	if power.LUIEnabled == false then
		power:Hide()
	end
end

--- Castbar callback after a cast starts
---@param castbar ufCastbar
---@param unit UnitId
local function PostCastStart(castbar, unit)
	if castbar.Colors.Individual == true then
		castbar:GetStatusBarTexture():SetVertexColor(castbar.Colors.Bar.r, castbar.Colors.Bar.g, castbar.Colors.Bar.b, castbar.Colors.Bar.a)
		castbar.bg:SetVertexColor(castbar.Colors.Background.r, castbar.Colors.Background.g, castbar.Colors.Background.b, castbar.Colors.Background.a)
	else
		if unit == "pet" then unit = "player" end
		local color = GetUnitClassColor(unit)
		if color then
			local r, g, b = color:GetRGB()
			castbar:GetStatusBarTexture():SetVertexColor(r, g, b, 0.68)
		else
			castbar:GetStatusBarTexture():SetVertexColor(castbar.Colors.Bar.r, castbar.Colors.Bar.g, castbar.Colors.Bar.b, 0.68)
		end
		castbar.bg:SetVertexColor(0.15, 0.15, 0.15, 0.75)
	end
end

local function ShouldShowCastbar(castbar, eventUnit)
	local owner = castbar.__owner
	local frameUnit = owner and owner.__unit
	local isPlayerFrame = owner and (owner.__realUnit or frameUnit) == "player"
	if isPlayerFrame and module:UsesBlizzardSpecialCastbar() then
		castbar:Hide()
		return false
	end
	-- The player frame can display the vehicle while cast events still name
	-- "player". oUF registers both units during that switch.
	if isPlayerFrame and frameUnit == "vehicle" and eventUnit == "player" then return true end
	if not frameUnit or frameUnit ~= eventUnit then return false end

	if frameUnit ~= "player" and C_Secrets.CanCompareUnitTokens(frameUnit, "player") then
		local isPlayer = UnitIsUnit(frameUnit, "player")
		if not issecretvalue(isPlayer) and isPlayer then
			castbar:Hide()
			return false
		end
	end

	return true
end

-- Additional mana and encounter power can be active together. Lay out every
-- visible overlay in one pass so their show/hide callbacks cannot undo each other.
local function UpdatePlayerPowerLayout(player)
	if not player or not player.Power then return end
	local db = module.db.profile.player
	local overlays = {}
	local function Position(bar, settings)
		if not bar then return end
		bar:ClearAllPoints()
		bar:SetSize(settings.Width, settings.Height)
		bar:SetPoint("TOPLEFT", player, "TOPLEFT", settings.X, settings.Y)
		if settings.Enable and settings.OverPower and bar:IsShown() then
			overlays[#overlays + 1] = bar
		end
	end
	Position(player.AdditionalPower, db.AdditionalPowerBar)
	Position(player.AlternativePower, db.AlternativePowerBar)
	Position(player.LUIPetAlternativePower, db.AlternativePowerBar)

	local count = #overlays
	local height = db.PowerBar.Height
	local gap = count > 0 and math.min(2, math.max(0, (height - count - 1) / count)) or 0
	local rowHeight = math.max(1, (height - count * gap) / (count + 1))
	player.Power:SetHeight(rowHeight)
	local previous = player.Power
	for _, bar in ipairs(overlays) do
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", previous, "BOTTOMLEFT", 0, -gap)
		bar:SetPoint("TOPRIGHT", previous, "BOTTOMRIGHT", 0, -gap)
		bar:SetHeight(rowHeight)
		previous = bar
	end
end

local function PostUpdateAlternativePower(altpowerbar, unit, cur, min, max)
	local classColor = module.colors.class[LUI.playerClass] or C_ClassColor.GetClassColor(LUI.playerClass)
	local color = classColor and {classColor:GetRGB()} or {1, 1, 1}
	local tex, r, g, b = GetUnitPowerBarTextureInfo(unit, 3)

	if altpowerbar.color == "By Class" then
		altpowerbar:GetStatusBarTexture():SetVertexColor(unpack(color))
	elseif altpowerbar.color == "Individual" then
		altpowerbar:GetStatusBarTexture():SetVertexColor(altpowerbar.colorIndividual.r, altpowerbar.colorIndividual.g, altpowerbar.colorIndividual.b)
	elseif tex then
		altpowerbar:GetStatusBarTexture():SetVertexColor(r, g, b)
	end

	r, g, b = altpowerbar:GetStatusBarTexture():GetVertexColor()
	UpdateBarBackground(altpowerbar.bg, r, g, b)

	if altpowerbar.Text then
		if altpowerbar.Text.Enable and altpowerbar:IsShown() then
			if altpowerbar.Text.Format == "Absolut" then
				altpowerbar.Text:SetFormattedText("%s/%s", cur, max)
			elseif altpowerbar.Text.Format == "Percent" then
				altpowerbar.Text:SetFormattedText("%.1f%%", UnitPowerPercent(unit, Enum.PowerType.Alternate, false, PercentCurve))
			elseif altpowerbar.Text.Format == "Standard" then
				altpowerbar.Text:SetFormattedText("%s", cur)
			end

			if altpowerbar.Text.ShowAlways == false then
				altpowerbar.Text:SetAlpha(UnitPowerPercent(unit, Enum.PowerType.Alternate, false, PowerActiveCurve))
			else
				altpowerbar.Text:SetAlpha(1)
			end

			if altpowerbar.Text.color == "By Class" then
				altpowerbar.Text:SetTextColor(unpack(color))
			elseif altpowerbar.Text.color == "Individual" then
				altpowerbar.Text:SetTextColor(altpowerbar.Text.colorIndividual.r, altpowerbar.Text.colorIndividual.g, altpowerbar.Text.colorIndividual.b)
			else
				altpowerbar.Text:SetTextColor(r, g, b)
			end

		else
			altpowerbar.Text:SetText("")
		end
	end
end

local function PostUpdateAdditionalPowerColor(additionalpower)
	local r, g, b
	if additionalpower.color == "Individual" then
		r, g, b = additionalpower.colorIndividual.r, additionalpower.colorIndividual.g, additionalpower.colorIndividual.b
		additionalpower:SetStatusBarColor(r, g, b)
	elseif additionalpower.color == "By Class" then
		local _, class = UnitClass("player")
		local color = class ~= nil and (issecretvalue(class) and C_ClassColor.GetClassColor(class) or module.colors.class[class])
		if color then
			r, g, b = color:GetRGB()
		else
			r, g, b = 1, 1, 1
		end
		additionalpower:SetStatusBarColor(r, g, b)
	elseif additionalpower.color == "By Type" then
		r, g, b = module.colors.power.MANA:GetRGB()
		additionalpower:SetStatusBarColor(r, g, b)
	else
		-- UpdateAdditionalPowerColor applies the native mana gradient first.
		r, g, b = additionalpower:GetStatusBarColor()
	end

	if additionalpower.bg then
		UpdateBarBackground(additionalpower.bg, r, g, b)
	end
end

local function UpdateAdditionalPowerColor(self, event, unit, powerType)
	-- oUF removes Private when loading finishes. Use the public comparison
	-- gate here, just as in the player castbar's unit check.
	if not unit or powerType ~= "MANA" or not C_Secrets.CanCompareUnitTokens(unit, "player") then return end
	local isPlayer = UnitIsUnit(unit, "player")
	if issecretvalue(isPlayer) or not isPlayer then return end
	local power = self.AdditionalPower
	local color = power.colorPower and self.colors.power[Enum.PowerType.Mana]
	if color then
		if power.colorPowerSmooth and color:GetCurve() then
			color = UnitPowerPercent(unit, Enum.PowerType.Mana, true, color:GetCurve())
		end
		power:SetStatusBarColor(color:GetRGB())
	end
	PostUpdateAdditionalPowerColor(power)
end

local function PostUpdateAdditionalPower(additionalpower, cur, max)
	local text = additionalpower.value
	if text and text.Enable then
		if text.Format == "Absolut" then
			text:SetFormattedText("%s/%s", cur, max)
		elseif text.Format == "Percent" then
			text:SetFormattedText("%.1f%%", UnitPowerPercent("player", ADDITIONAL_POWER_BAR_INDEX, false, PercentCurve))
		else
			text:SetFormattedText("%s", cur)
		end

		if text.HideIfFullMana then
			text:SetAlpha(UnitPowerPercent("player", ADDITIONAL_POWER_BAR_INDEX, false, NotFullCurve))
		else
			text:SetAlpha(1)
		end

		if text.color == "By Class" then
			local color = GetUnitClassColor("player")
			if color then
				text:SetTextColor(color:GetRGB())
			else
				text:SetTextColor(1, 1, 1)
			end
		elseif text.color == "By Type" then
			text:SetTextColor(module.colors.power.MANA:GetRGB())
		else
			text:SetTextColor(text.colorIndividual.r, text.colorIndividual.g, text.colorIndividual.b)
		end
	elseif text then
		text:SetText("")
	end
end

local function Reposition(V2Tex)
	local to = V2Tex.to
	local from = V2Tex.from
	if not to or not from then return end

	local toL, toR = to:GetLeft(), to:GetRight()
	local toT, toB = to:GetTop(), to:GetBottom()
	local toCX, toCY = to:GetCenter()
	local toS = to:GetEffectiveScale()

	local fromL, fromR = from:GetLeft(), from:GetRight()
	local fromT, fromB = from:GetTop(), from:GetBottom()
	local fromCX, fromCY = from:GetCenter()
	local fromS = from:GetEffectiveScale()

	if not (toL and toR and toT and toB and toCX and toCY and toS and fromL and fromR and fromT and fromB and fromCX and fromCY and fromS) then return end

	toL, toR = toL * toS, toR * toS
	toT, toB = toT * toS, toB * toS
	toCX, toCY = toCX * toS, toCY * toS

	fromL, fromR = fromL * fromS, fromR * fromS
	--fromT, fromB = fromT * fromS, fromB * fromS
	fromCX, fromCY = fromCX * fromS, fromCY * fromS

	local magicValue = to:GetWidth() / 6

	V2Tex:ClearAllPoints()
	V2Tex.Vertical:ClearAllPoints()
	V2Tex.Horizontal:ClearAllPoints()
	V2Tex.Horizontal2:ClearAllPoints()
	V2Tex.Dot:ClearAllPoints()

	V2Tex:Show()
	V2Tex.Vertical:Show()
	V2Tex.Horizontal:Show()
	V2Tex.Horizontal2:Show()
	V2Tex.Dot:Show()

	if fromL > toR - magicValue then
		V2Tex.Dot:SetPoint("CENTER", V2Tex.Horizontal2, "RIGHT")

		V2Tex.Horizontal2:SetPoint("LEFT", from, "RIGHT")
		V2Tex.Horizontal2:SetWidth(fromL - toR + magicValue)

		if fromCY < toB then
			V2Tex.Vertical:SetPoint("TOPLEFT", V2Tex, "TOPLEFT")
			V2Tex.Vertical:SetPoint("BOTTOMLEFT", V2Tex, "BOTTOMLEFT")

			V2Tex.Horizontal:SetPoint("BOTTOMLEFT", V2Tex, "BOTTOMLEFT")
			V2Tex.Horizontal:SetPoint("BOTTOMRIGHT", V2Tex, "BOTTOMRIGHT")

			V2Tex:SetPoint("TOPLEFT", to, "BOTTOMRIGHT", -magicValue, 0)
			V2Tex:SetPoint("BOTTOMRIGHT", from, "LEFT", 0, -1)
		elseif fromCY > toT then
			V2Tex.Vertical:SetPoint("TOPLEFT", V2Tex, "TOPLEFT")
			V2Tex.Vertical:SetPoint("BOTTOMLEFT", V2Tex, "BOTTOMLEFT")

			V2Tex.Horizontal:SetPoint("TOPLEFT", V2Tex, "TOPLEFT")
			V2Tex.Horizontal:SetPoint("TOPRIGHT", V2Tex, "TOPRIGHT")

			V2Tex:SetPoint("BOTTOMLEFT", to, "TOPRIGHT", -magicValue, 0)
			V2Tex:SetPoint("TOPRIGHT", from, "LEFT", 0, 1)
		elseif fromCY > toCY then
			V2Tex.Vertical:Hide()

			V2Tex.Horizontal:SetPoint("TOPLEFT", V2Tex, "TOPLEFT")
			V2Tex.Horizontal:SetPoint("TOPRIGHT", V2Tex, "TOPRIGHT")

			V2Tex:SetPoint("TOPLEFT", to, "RIGHT", 0, 1)
			V2Tex:SetPoint("BOTTOMRIGHT", from, "LEFT", 0, -1)
		else
			V2Tex.Vertical:Hide()

			V2Tex.Horizontal:SetPoint("BOTTOMLEFT", V2Tex, "BOTTOMLEFT")
			V2Tex.Horizontal:SetPoint("BOTTOMRIGHT", V2Tex, "BOTTOMRIGHT")

			V2Tex:SetPoint("BOTTOMLEFT", to, "RIGHT", 0, -1)
			V2Tex:SetPoint("TOPRIGHT", from, "LEFT", 0, 1)
		end
	elseif toL > fromR - magicValue then
		V2Tex.Dot:SetPoint("CENTER", V2Tex.Horizontal2, "LEFT")

		V2Tex.Horizontal2:SetPoint("RIGHT", from, "LEFT")
		V2Tex.Horizontal2:SetWidth(toL - fromR + magicValue)

		if fromCY < toB then
			V2Tex.Vertical:SetPoint("TOPRIGHT", V2Tex, "TOPRIGHT")
			V2Tex.Vertical:SetPoint("BOTTOMRIGHT", V2Tex, "BOTTOMRIGHT")

			V2Tex.Horizontal:SetPoint("BOTTOMLEFT", V2Tex, "BOTTOMLEFT")
			V2Tex.Horizontal:SetPoint("BOTTOMRIGHT", V2Tex, "BOTTOMRIGHT")

			V2Tex:SetPoint("TOPRIGHT", to, "BOTTOMLEFT", magicValue, 0)
			V2Tex:SetPoint("BOTTOMLEFT", from, "RIGHT", 0, -1)
		elseif fromCY > toT then
			V2Tex.Vertical:SetPoint("TOPRIGHT", V2Tex, "TOPRIGHT")
			V2Tex.Vertical:SetPoint("BOTTOMRIGHT", V2Tex, "BOTTOMRIGHT")

			V2Tex.Horizontal:SetPoint("TOPLEFT", V2Tex, "TOPLEFT")
			V2Tex.Horizontal:SetPoint("TOPRIGHT", V2Tex, "TOPRIGHT")

			V2Tex:SetPoint("BOTTOMRIGHT", to, "TOPLEFT", magicValue, 0)
			V2Tex:SetPoint("TOPLEFT", from, "RIGHT", 0, 1)
		elseif fromCY > toCY then
			V2Tex.Vertical:Hide()

			V2Tex.Horizontal:SetPoint("TOPLEFT", V2Tex, "TOPLEFT")
			V2Tex.Horizontal:SetPoint("TOPRIGHT", V2Tex, "TOPRIGHT")

			V2Tex:SetPoint("TOPRIGHT", to, "LEFT", 0, 1)
			V2Tex:SetPoint("BOTTOMLEFT", from, "RIGHT", 0, -1)
		else
			V2Tex.Vertical:Hide()

			V2Tex.Horizontal:SetPoint("BOTTOMLEFT", V2Tex, "BOTTOMLEFT")
			V2Tex.Horizontal:SetPoint("BOTTOMRIGHT", V2Tex, "BOTTOMRIGHT")

			V2Tex:SetPoint("BOTTOMRIGHT", to, "LEFT", 0, -1)
			V2Tex:SetPoint("TOPLEFT", from, "RIGHT", 0, 1)
		end
	else
		V2Tex.Vertical:SetPoint("TOP", V2Tex, "TOP")
		V2Tex.Vertical:SetPoint("BOTTOM", V2Tex, "BOTTOM")

		V2Tex.Horizontal:Hide()
		V2Tex.Horizontal2:Hide()
		V2Tex.Dot:Hide()

		if toCX > fromCX then
			if toCY > fromCY then
				V2Tex:SetPoint("TOPRIGHT", to, "BOTTOM")
				V2Tex:SetPoint("BOTTOMLEFT", from, "TOP")
			else
				V2Tex:SetPoint("BOTTOMRIGHT", to, "TOP")
				V2Tex:SetPoint("TOPLEFT", from, "BOTTOM")
			end
		else
			if toCY > fromCY then
				V2Tex:SetPoint("TOPLEFT", to, "BOTTOM")
				V2Tex:SetPoint("BOTTOMRIGHT", from, "TOP")
			else
				V2Tex:SetPoint("BOTTOMLEFT", to, "TOP")
				V2Tex:SetPoint("TOPRIGHT", from, "BOTTOM")
			end
		end
	end

	if module:IsHooked(from, "Show") then module:Unhook(from, "Show") end
end

------------------------------------------------------------------------
--	Create/Style Funcs
--	They are stored in the module so the LUI options can easily
--	access them
------------------------------------------------------------------------

module.funcs = {
	Health = function(self, unit, oufdb)
		if not self.Health then
			self.Health = CreateFrame("StatusBar", nil, self)
			self.Health:SetFrameLevel(self:GetFrameLevel() + 2)
			self.Health.bg = CreateBarBackground(self.Health)
		end
		
		self.Health:SetHeight(oufdb.HealthBar.Height)
		self.Health:SetStatusBarTexture(Media:Fetch("statusbar", oufdb.HealthBar.Texture))
		self.Health:SetWidth(oufdb.HealthBar.Width)
		self.Health:ClearAllPoints()
		self.Health:SetPoint("TOPLEFT", self, "TOPLEFT", oufdb.HealthBar.X, oufdb.HealthBar.Y)

		if unit == "raid" then
			self.Health:ClearAllPoints()
			self.Health:SetWidth(oufdb.HealthBar.Width * self:GetWidth() / oufdb.Width) -- needed for 25/40 man raid width downscaling!
			self.Health:SetPoint("TOPLEFT", self, "TOPLEFT", oufdb.HealthBar.X * self:GetWidth() / oufdb.Width, oufdb.HealthBar.Y) -- needed for 25/40 man raid width downscaling!
		end
		

		ConfigureBarBackground(self.Health.bg, oufdb.HealthBar)

		local colorMode = oufdb.HealthBar.Color
		local tapping = (unit == "target") and oufdb.HealthBar.Tapping or false

		self.Health.color = colorMode
		self.Health.colorIndividual = oufdb.HealthBar.IndividualColor
		self.Health.colorDisconnected = false
		self.Health.colorThreat = false
		self.Health.colorSelection = false
		self.Health.colorClass = colorMode == "By Class"
		self.Health.colorClassNPC = false
		self.Health.colorClassPet = false
		self.Health.colorSmooth = colorMode == "Gradient"
		self.Health.colorHealth = false
		self.Health.smoothing = BarInterpolation(oufdb.HealthBar.Smooth)
		self.Health.frequentUpdates = true

		if self.Health.SetColorTapping then
			self.Health:SetColorTapping(tapping)
		else
			self.Health.colorTapping = tapping
		end

		local reaction = colorMode == "By Class"
		if self.Health.SetColorReaction then
			self.Health:SetColorReaction(reaction)
		else
			self.Health.colorReaction = reaction
		end

		if colorMode == "Individual" then
			local color = oufdb.HealthBar.IndividualColor
			self.Health:SetStatusBarColor(color.r, color.g, color.b)
		end
	end,
	Power = function(self, unit, oufdb)
		if not self.Power then
			self.Power = CreateFrame("StatusBar", nil, self)
			self.Power:SetFrameLevel(self:GetFrameLevel() + 2)
			self.Power.bg = CreateBarBackground(self.Power)
		end

		self.Power:SetHeight(oufdb.PowerBar.Height)
		self.Power:SetWidth(oufdb.PowerBar.Width)
		self.Power:SetStatusBarTexture(Media:Fetch("statusbar", oufdb.PowerBar.Texture))
		self.Power:ClearAllPoints()
		self.Power:SetPoint("TOPLEFT", self, "TOPLEFT", oufdb.PowerBar.X, oufdb.PowerBar.Y)

		if unit == "raid" then
			self.Power:ClearAllPoints()
			self.Power:SetWidth(oufdb.PowerBar.Width * self:GetWidth() / oufdb.Width) -- needed for 25/40 man raid width downscaling!
			self.Power:SetPoint("TOPLEFT", self, "TOPLEFT", oufdb.PowerBar.X * self:GetWidth() / oufdb.Width, oufdb.PowerBar.Y) -- needed for 25/40 man raid width downscaling!
		end

		ConfigureBarBackground(self.Power.bg, oufdb.PowerBar)

		local colorMode = oufdb.PowerBar.Color
		self.Power.color = colorMode
		self.Power.UpdateColor = UpdatePowerColor
		self.Power.colorIndividual = oufdb.PowerBar.IndividualColor
		self.Power.colorTapping = false
		self.Power.colorDisconnected = false
		self.Power.colorThreat = false
		self.Power.colorSelection = false
		self.Power.colorReaction = false
		self.Power.colorPower = colorMode == "By Type"
		self.Power.colorPowerSmooth = false
		self.Power.colorClass = colorMode == "By Class"
		self.Power.colorClassNPC = false
		self.Power.colorClassPet = false
		self.Power.displayAltPower = true
		self.Power.displayAltPowerOnly = false
		self.Power.smoothing = BarInterpolation(oufdb.PowerBar.Smooth)
		self.Power.frequentUpdates = true
		self.Power.LUIEnabled = oufdb.PowerBar.Enable == true

		if colorMode == "Individual" then
			local color = oufdb.PowerBar.IndividualColor
			self.Power:SetStatusBarColor(color.r, color.g, color.b)
		elseif colorMode == "By Class" then
			self.Power:SetStatusBarColor(module.colors.power.MANA:GetRGB())
		end

		if self.Power.LUIEnabled then
			self.Power:Show()
		else
			self.Power:Hide()
		end
	end,
	FrameBackdrop = function(self, unit, oufdb)
		if not self.FrameBackdrop then self.FrameBackdrop = CreateFrame("Frame", nil, self) end

		self.FrameBackdrop:ClearAllPoints()
		self.FrameBackdrop:SetPoint("TOPLEFT", self, "TOPLEFT", oufdb.Backdrop.Padding.Left, oufdb.Backdrop.Padding.Top)
		self.FrameBackdrop:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", oufdb.Backdrop.Padding.Right, oufdb.Backdrop.Padding.Bottom)
		self.FrameBackdrop:SetFrameStrata(self:GetFrameStrata())
		self.FrameBackdrop:SetFrameLevel(self:GetFrameLevel())
		LUI:ApplyFrameBackdrop(self.FrameBackdrop, {
			bgFile = Media:Fetch("background", oufdb.Backdrop.Texture),
			edgeFile = Media:Fetch("border", oufdb.Border.EdgeFile),
			edgeSize = oufdb.Border.EdgeSize,
			insets = {
				left = oufdb.Border.Insets.Left,
				right = oufdb.Border.Insets.Right,
				top = oufdb.Border.Insets.Top,
				bottom = oufdb.Border.Insets.Bottom
			}
		})
		LUI:SetFrameBackgroundColor(self.FrameBackdrop, oufdb.Backdrop.Color.r, oufdb.Backdrop.Color.g, oufdb.Backdrop.Color.b, oufdb.Backdrop.Color.a)
		LUI:SetFrameBorderColor(self.FrameBackdrop, oufdb.Border.Color.r, oufdb.Border.Color.g, oufdb.Border.Color.b, oufdb.Border.Color.a)
	end,

	--texts
	RaidGroupText = function(self, unit, oufdb)
		local settings = oufdb.RaidGroupText
		if not settings then return end

		local text = self.RaidGroupText
		if not settings.Enable then
			if text then
				self:Untag(text)
				text:SetText("")
				text:Hide()
			end
			return
		end

		if not text then
			text = SetFontString(self.Overlay, Media:Fetch("font", settings.Font), settings.Size, settings.Outline)
			self.RaidGroupText = text
		end
		text:SetFont(Media:Fetch("font", settings.Font), settings.Size, settings.Outline)
		text:SetTextColor(settings.IndividualColor.r, settings.IndividualColor.g, settings.IndividualColor.b)
		text:ClearAllPoints()
		text:SetPoint(settings.Point, self, settings.RelativePoint, settings.X, settings.Y)
		if self.LUIPreview or module.previewStyleUnit then
			self:Untag(text)
			text:SetText(GROUP.." 3")
		else
			-- The conditional prefix disappears with the group number outside raids.
			self:Tag(text, "["..GROUP.." $>lui:raidgroup]")
			text:UpdateTag()
		end
		text:Show()
	end,

	Info = function(self, unit, oufdb)
		if not self.Info then self.Info = SetFontString(self.Overlay, Media:Fetch("font", oufdb.NameText.Font), oufdb.NameText.Size, oufdb.NameText.Outline) end
		self.Info:SetFont(Media:Fetch("font", oufdb.NameText.Font), oufdb.NameText.Size, oufdb.NameText.Outline)
		self.Info:SetTextColor(oufdb.NameText.IndividualColor.r, oufdb.NameText.IndividualColor.g, oufdb.NameText.IndividualColor.b)
		self.Info:ClearAllPoints()
		self.Info:SetPoint(oufdb.NameText.Point, self, oufdb.NameText.RelativePoint, oufdb.NameText.X, oufdb.NameText.Y)

		if oufdb.NameText.Enable == true then
			self.Info:Show()
		else
			self.Info:Hide()
		end

		for k, v in pairs(oufdb.NameText) do
			self.Info[k] = v
		end
		self:FormatName()
	end,
	RaidInfo = function(self, unit, oufdb)
		if not self.Info then
			self.Info = SetFontString(self.Overlay, Media:Fetch("font", oufdb.NameText.Font), oufdb.NameText.Size, oufdb.NameText.Outline)
		end
		self.Info:SetTextColor(oufdb.NameText.IndividualColor.r, oufdb.NameText.IndividualColor.g, oufdb.NameText.IndividualColor.b)
		self.Info:SetFont(Media:Fetch("font", oufdb.NameText.Font), oufdb.NameText.Size, oufdb.NameText.Outline)
		self.Info:ClearAllPoints()
		self.Info:SetPoint(oufdb.NameText.Point, self, oufdb.NameText.RelativePoint, oufdb.NameText.X, oufdb.NameText.Y)

		if oufdb.NameText.Enable == true then
			self.Info:Show()
		else
			self.Info:Hide()
		end

		for k, v in pairs(oufdb.NameText) do
			self.Info[k] = v
		end

		self:FormatRaidName()
	end,

	HealthValue = function(self, unit, oufdb)
		if not self.Health.value then self.Health.value = SetFontString(self.Overlay, Media:Fetch("font", oufdb.HealthText.Font), oufdb.HealthText.Size, oufdb.HealthText.Outline) end
		self.Health.value:SetFont(Media:Fetch("font", oufdb.HealthText.Font), oufdb.HealthText.Size, oufdb.HealthText.Outline)
		self.Health.value:ClearAllPoints()
		self.Health.value:SetPoint(oufdb.HealthText.Point, self, oufdb.HealthText.RelativePoint, oufdb.HealthText.X, oufdb.HealthText.Y)

		if oufdb.HealthText.Enable == true then
			self.Health.value:Show()
		else
			self.Health.value:Hide()
		end

		self.Health.value.Enable = oufdb.HealthText.Enable
		self.Health.value.ShowAlways = oufdb.HealthText.ShowAlways
		self.Health.value.ShowDead = oufdb.HealthText.ShowDead
		self.Health.value.Format = oufdb.HealthText.Format
		self.Health.value.color = oufdb.HealthText.Color
		self.Health.value.colorIndividual = oufdb.HealthText.IndividualColor
	end,
	AbsorbText = function(self, unit, oufdb)
		local settings = oufdb.AbsorbText
		local health = self.Health
		local text = health.absorbText
		if not settings or not settings.Enable then
			if text then text.Enable = false; text:Hide() end
			self:UnregisterEvent("UNIT_ABSORB_AMOUNT_CHANGED", AbsorbTextEvent)
			return
		end

		if not text then
			local visibility = CreateFrame("StatusBar", nil, self.Overlay)
			visibility:SetMinMaxValues(0, 1)
			visibility:SetStatusBarTexture(LUI.Media.blank)
			visibility:GetStatusBarTexture():SetAlpha(0)
			visibility:SetValue(0)

			local clip = CreateFrame("Frame", nil, visibility)
			clip:SetAllPoints(visibility:GetStatusBarTexture())
			clip:SetClipsChildren(true)
			text = SetFontString(clip, Media:Fetch("font", settings.Font), settings.Size, settings.Outline)
			text.VisibilityBar = visibility
			health.absorbText = text
		end
		-- Keep the clipping area centered around the configured text anchor.
		-- Its generous bounds leave room for the prefix and font outline.
		local visibility = text.VisibilityBar
		visibility:SetSize(math.max(1024, self:GetWidth() * 4), settings.Size * 4)
		visibility:ClearAllPoints()
		visibility:SetPoint("CENTER", self, settings.RelativePoint, settings.X, settings.Y)
		text:SetFont(Media:Fetch("font", settings.Font), settings.Size, settings.Outline)
		text:ClearAllPoints()
		text:SetPoint(settings.Point, visibility, "CENTER")
		text.Enable = true
		text.Opacity = settings.Opacity or 1
		text.ShortValue, text.ShowEmpty, text.Prefix = settings.ShortValue, settings.ShowEmpty, settings.Prefix
		text.color, text.colorIndividual = settings.Color, settings.IndividualColor
		text:Show()
		self:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED", AbsorbTextEvent)
	end,
	HealthPercent = function(self, unit, oufdb)
		if not self.Health.valuePercent then self.Health.valuePercent = SetFontString(self.Overlay, Media:Fetch("font", oufdb.HealthPercentText.Font), oufdb.HealthPercentText.Size, oufdb.HealthPercentText.Outline) end
		self.Health.valuePercent:SetFont(Media:Fetch("font", oufdb.HealthPercentText.Font), oufdb.HealthPercentText.Size, oufdb.HealthPercentText.Outline)
		self.Health.valuePercent:ClearAllPoints()
		self.Health.valuePercent:SetPoint(oufdb.HealthPercentText.Point, self, oufdb.HealthPercentText.RelativePoint, oufdb.HealthPercentText.X, oufdb.HealthPercentText.Y)

		if oufdb.HealthPercentText.Enable == true then
			self.Health.valuePercent:Show()
		else
			self.Health.valuePercent:Hide()
		end

		self.Health.valuePercent.Enable = oufdb.HealthPercentText.Enable
		self.Health.valuePercent.ShowAlways = oufdb.HealthPercentText.ShowAlways
		self.Health.valuePercent.ShowDead = oufdb.HealthPercentText.ShowDead
		self.Health.valuePercent.color = oufdb.HealthPercentText.Color
		self.Health.valuePercent.colorIndividual = oufdb.HealthPercentText.IndividualColor
	end,
	HealthMissing = function(self, unit, oufdb)
		if not self.Health.valueMissing then self.Health.valueMissing = SetFontString(self.Overlay, Media:Fetch("font", oufdb.HealthMissingText.Font), oufdb.HealthMissingText.Size, oufdb.HealthMissingText.Outline) end
		self.Health.valueMissing:SetFont(Media:Fetch("font", oufdb.HealthMissingText.Font), oufdb.HealthMissingText.Size, oufdb.HealthMissingText.Outline)
		self.Health.valueMissing:ClearAllPoints()
		self.Health.valueMissing:SetPoint(oufdb.HealthMissingText.Point, self, oufdb.HealthMissingText.RelativePoint, oufdb.HealthMissingText.X, oufdb.HealthMissingText.Y)

		if oufdb.HealthMissingText.Enable == true then
			self.Health.valueMissing:Show()
		else
			self.Health.valueMissing:Hide()
		end

		self.Health.valueMissing.Enable = oufdb.HealthMissingText.Enable
		self.Health.valueMissing.ShowAlways = oufdb.HealthMissingText.ShowAlways
		self.Health.valueMissing.ShortValue = oufdb.HealthMissingText.ShortValue
		self.Health.valueMissing.color = oufdb.HealthMissingText.Color
		self.Health.valueMissing.colorIndividual = oufdb.HealthMissingText.IndividualColor
	end,

	PowerValue = function(self, unit, oufdb)
		if not self.Power.value then self.Power.value = SetFontString(self.Overlay, Media:Fetch("font", oufdb.PowerText.Font), oufdb.PowerText.Size, oufdb.PowerText.Outline) end
		self.Power.value:SetFont(Media:Fetch("font", oufdb.PowerText.Font), oufdb.PowerText.Size, oufdb.PowerText.Outline)
		self.Power.value:ClearAllPoints()
		self.Power.value:SetPoint(oufdb.PowerText.Point, self, oufdb.PowerText.RelativePoint, oufdb.PowerText.X, oufdb.PowerText.Y)

		if oufdb.PowerText.Enable == true then
			self.Power.value:Show()
		else
			self.Power.value:Hide()
		end

		self.Power.value.Enable = oufdb.PowerText.Enable
		self.Power.value.ShowFull = oufdb.PowerText.ShowFull
		self.Power.value.ShowEmpty = oufdb.PowerText.ShowEmpty
		self.Power.value.Format = oufdb.PowerText.Format
		self.Power.value.color = oufdb.PowerText.Color
		self.Power.value.colorIndividual = oufdb.PowerText.IndividualColor
	end,
	PowerPercent = function(self, unit, oufdb)
		if not self.Power.valuePercent then self.Power.valuePercent = SetFontString(self.Overlay, Media:Fetch("font", oufdb.PowerPercentText.Font), oufdb.PowerPercentText.Size, oufdb.PowerPercentText.Outline) end
		self.Power.valuePercent:SetFont(Media:Fetch("font", oufdb.PowerPercentText.Font), oufdb.PowerPercentText.Size, oufdb.PowerPercentText.Outline)
		self.Power.valuePercent:ClearAllPoints()
		self.Power.valuePercent:SetPoint(oufdb.PowerPercentText.Point, self, oufdb.PowerPercentText.RelativePoint, oufdb.PowerPercentText.X, oufdb.PowerPercentText.Y)

		if oufdb.PowerPercentText.Enable == true then
			self.Power.valuePercent:Show()
		else
			self.Power.valuePercent:Hide()
		end

		self.Power.valuePercent.Enable = oufdb.PowerPercentText.Enable
		self.Power.valuePercent.ShowFull = oufdb.PowerPercentText.ShowFull
		self.Power.valuePercent.ShowEmpty = oufdb.PowerPercentText.ShowEmpty
		self.Power.valuePercent.color = oufdb.PowerPercentText.Color
		self.Power.valuePercent.colorIndividual = oufdb.PowerPercentText.IndividualColor
	end,
	PowerMissing = function(self, unit, oufdb)
		if not self.Power.valueMissing then self.Power.valueMissing = SetFontString(self.Overlay, Media:Fetch("font", oufdb.PowerMissingText.Font), oufdb.PowerMissingText.Size, oufdb.PowerMissingText.Outline) end
		self.Power.valueMissing:SetFont(Media:Fetch("font", oufdb.PowerMissingText.Font), oufdb.PowerMissingText.Size, oufdb.PowerMissingText.Outline)
		self.Power.valueMissing:ClearAllPoints()
		self.Power.valueMissing:SetPoint(oufdb.PowerMissingText.Point, self, oufdb.PowerMissingText.RelativePoint, oufdb.PowerMissingText.X, oufdb.PowerMissingText.Y)

		if oufdb.PowerMissingText.Enable == true then
			self.Power.valueMissing:Show()
		else
			self.Power.valueMissing:Hide()
		end

		self.Power.valueMissing.Enable = oufdb.PowerMissingText.Enable
		self.Power.valueMissing.ShowFull = oufdb.PowerMissingText.ShowFull
		self.Power.valueMissing.ShowEmpty = oufdb.PowerMissingText.ShowEmpty
		self.Power.valueMissing.ShortValue = oufdb.PowerMissingText.ShortValue
		self.Power.valueMissing.color = oufdb.PowerMissingText.Color
		self.Power.valueMissing.colorIndividual = oufdb.PowerMissingText.IndividualColor
	end,

	-- Indicators
	LeaderIndicator = function(self, unit, oufdb)
		if not self.LeaderIndicator then
			self.LeaderIndicator = self.Overlay:CreateTexture(nil, "OVERLAY")
			self.AssistantIndicator = self.Overlay:CreateTexture(nil, "OVERLAY")
			self.LeaderIndicator.PostUpdate = PostUpdateGroupIndicator
			self.AssistantIndicator.PostUpdate = PostUpdateGroupIndicator
		end

		self.LeaderIndicator:SetHeight(oufdb.LeaderIndicator.Size)
		self.LeaderIndicator:SetWidth(oufdb.LeaderIndicator.Size)
		self.LeaderIndicator:ClearAllPoints()
		self.LeaderIndicator:SetPoint(oufdb.LeaderIndicator.Point, self, oufdb.LeaderIndicator.Point, oufdb.LeaderIndicator.X, oufdb.LeaderIndicator.Y)

		self.AssistantIndicator:SetHeight(oufdb.LeaderIndicator.Size)
		self.AssistantIndicator:SetWidth(oufdb.LeaderIndicator.Size)
		self.AssistantIndicator:ClearAllPoints()
		self.AssistantIndicator:SetPoint(oufdb.LeaderIndicator.Point, self, oufdb.LeaderIndicator.Point, oufdb.LeaderIndicator.X, oufdb.LeaderIndicator.Y)
	end,
	RaidTargetIndicator = function(self, unit, oufdb)
		if not self.RaidTargetIndicator then
			self.RaidTargetIndicator = self.Overlay:CreateTexture(nil, "OVERLAY")
			self.RaidTargetIndicator:SetTexture("Interface\\AddOns\\LUI\\media\\textures\\icons\\raidicons.blp")
		end

		self.RaidTargetIndicator:SetHeight(oufdb.RaidMarkerIndicator.Size)
		self.RaidTargetIndicator:SetWidth(oufdb.RaidMarkerIndicator.Size)
		self.RaidTargetIndicator:ClearAllPoints()
		self.RaidTargetIndicator:SetPoint(oufdb.RaidMarkerIndicator.Point, self, oufdb.RaidMarkerIndicator.Point, oufdb.RaidMarkerIndicator.X, oufdb.RaidMarkerIndicator.Y)
	end,
	GroupRoleIndicator = function(self, unit, oufdb)
		if not self.GroupRoleIndicator then self.GroupRoleIndicator = self.Overlay:CreateTexture(nil, "OVERLAY") end

		self.GroupRoleIndicator:SetHeight(oufdb.GroupRoleIndicator.Size)
		self.GroupRoleIndicator:SetWidth(oufdb.GroupRoleIndicator.Size)
		self.GroupRoleIndicator:ClearAllPoints()
		self.GroupRoleIndicator:SetPoint(oufdb.GroupRoleIndicator.Point, self, oufdb.GroupRoleIndicator.Point, oufdb.GroupRoleIndicator.X, oufdb.GroupRoleIndicator.Y)
	end,
	PvPIndicator = function(self, unit, oufdb)
		if not self.PvPIndicator then
			self.PvPIndicator = self.Overlay:CreateTexture(nil, "OVERLAY")
			self.PvPIndicator.useAtlasSize = false
			if LUI.IsRetail and select(4, GetBuildInfo()) < 120105 then
				self.PvPIndicator.Override = UpdatePvPIndicator
			elseif LUI.IsRetail then
				-- oUF's Retail atlas update still requests its native size.
				self.PvPIndicator.PostUpdate = function(icon)
					icon:SetSize(icon.LUISize, icon.LUISize)
				end
			end
			if unit == "player" then
				self.PvPIndicator.Timer = SetFontString(self.Overlay, Media:Fetch("font", oufdb.PvPText.Font), oufdb.PvPText.Size, oufdb.PvPText.Outline)
				local elapsedSinceUpdate = 0
				self.Health:HookScript("OnUpdate", function(_, elapsed)
					local icon = self.PvPIndicator
					elapsedSinceUpdate = elapsedSinceUpdate + elapsed
					if elapsedSinceUpdate < 0.2 then return end
					elapsedSinceUpdate = 0

					local settings = module.db.profile.player
					local isPVP
					if settings.PvPIndicator.Enable and settings.PvPText.Enable then
						isPVP = UnitIsPVP(unit)
					end
					if not issecretvalue(isPVP) and isPVP then
						local timer = GetPVPTimer()
						if not issecretvalue(timer) and timer ~= 301000 and timer ~= -1 then
							local seconds = floor(timer / 1000)
							if icon.LUITimerSeconds ~= seconds then
								icon.Timer:SetFormattedText("%d:%.2d", floor(seconds / 60), seconds % 60)
								icon.LUITimerSeconds = seconds
							end
							icon.Timer:Show()
							return
						end
					end
					icon.LUITimerSeconds = nil
					if icon.Timer:IsShown() then icon.Timer:Hide() end
				end)
			end
		end

		self.PvPIndicator.LUISize = oufdb.PvPIndicator.Size
		self.PvPIndicator:SetHeight(oufdb.PvPIndicator.Size)
		self.PvPIndicator:SetWidth(oufdb.PvPIndicator.Size)
		self.PvPIndicator:ClearAllPoints()
		self.PvPIndicator:SetPoint(oufdb.PvPIndicator.Point, self, oufdb.PvPIndicator.Point, oufdb.PvPIndicator.X, oufdb.PvPIndicator.Y)

		if self.PvPIndicator.Timer then
			self.PvPIndicator.Timer:SetFont(Media:Fetch("font", oufdb.PvPText.Font), oufdb.PvPText.Size, oufdb.PvPText.Outline)
			self.PvPIndicator.Timer:SetPoint("CENTER", self.PvPIndicator, "CENTER", oufdb.PvPText.X, oufdb.PvPText.Y)
			self.PvPIndicator.Timer:SetTextColor(oufdb.PvPText.Color.r, oufdb.PvPText.Color.g, oufdb.PvPText.Color.b)

			if oufdb.PvPIndicator.Enable and oufdb.PvPText.Enable then
				self.PvPIndicator.Timer:Show()
			else
				self.PvPIndicator.Timer:Hide()
			end
		end
	end,
	Happiness = function(self, unit, oufdb)
		if not module.supportsPetHappiness or unit ~= "pet" then return end
		if not self.Happiness then
			self.Happiness = self.Overlay:CreateTexture(nil, "OVERLAY")
			self.Happiness:Hide()
		end
		-- oUF supplies the native happiness atlas and controls its visibility.
		local settings = oufdb.HappinessIndicator
		self.Happiness:SetSize(settings.Size, settings.Size)
		self.Happiness:ClearAllPoints()
		self.Happiness:SetPoint(settings.Point, self, settings.Point, settings.X, settings.Y)
	end,
	RestingIndicator = function(self, unit, oufdb)
		if not self.RestingIndicator then self.RestingIndicator = self.Overlay:CreateTexture(nil, "OVERLAY") end

		self.RestingIndicator:SetHeight(oufdb.RestingIndicator.Size)
		self.RestingIndicator:SetWidth(oufdb.RestingIndicator.Size)
		self.RestingIndicator:ClearAllPoints()
		self.RestingIndicator:SetPoint(oufdb.RestingIndicator.Point, self, oufdb.RestingIndicator.Point, oufdb.RestingIndicator.X, oufdb.RestingIndicator.Y)
	end,
	CombatIndicator = function(self, unit, oufdb)
		if not self.CombatIndicator then self.CombatIndicator = self.Overlay:CreateTexture(nil, "OVERLAY") end

		self.CombatIndicator:SetHeight(oufdb.CombatIndicator.Size)
		self.CombatIndicator:SetWidth(oufdb.CombatIndicator.Size)
		self.CombatIndicator:ClearAllPoints()
		self.CombatIndicator:SetPoint(oufdb.CombatIndicator.Point, self, oufdb.CombatIndicator.Point, oufdb.CombatIndicator.X, oufdb.CombatIndicator.Y)
	end,
	ReadyCheckIndicator = function(self, unit, oufdb)
		if not self.ReadyCheckIndicator then self.ReadyCheckIndicator = self.Overlay:CreateTexture(nil, "OVERLAY") end

		self.ReadyCheckIndicator:SetHeight(oufdb.ReadyCheckIndicator.Size)
		self.ReadyCheckIndicator:SetWidth(oufdb.ReadyCheckIndicator.Size)
		self.ReadyCheckIndicator:ClearAllPoints()
		self.ReadyCheckIndicator:SetPoint(oufdb.ReadyCheckIndicator.Point, self, oufdb.ReadyCheckIndicator.Point, oufdb.ReadyCheckIndicator.X, oufdb.ReadyCheckIndicator.Y)
	end,

	Runes = function(self, unit, oufdb)
		if not self.Runes then
			self.Runes = CreateFrame("Frame", nil, self)
			self.Runes:SetFrameLevel(self:GetFrameLevel() + 6)
				
			for i = 1, 6 do
				self.Runes[i] = CreateFrame("StatusBar", nil, self.Runes)
				LUI:ApplyFrameBackdrop(self.Runes[i], backdrop)
				LUI:SetFrameBackgroundColor(self.Runes[i], 0.08, 0.08, 0.08)
				self.Runes[i]:RegisterEvent("RUNE_POWER_UPDATE")

			end

			self.Runes.FrameBackdrop = CreateFrame("Frame", nil, self.Runes)
			self.Runes.FrameBackdrop:SetPoint("TOPLEFT", self.Runes, "TOPLEFT", -3.5, 3)
			self.Runes.FrameBackdrop:SetPoint("BOTTOMRIGHT", self.Runes, "BOTTOMRIGHT", 3.5, -3)
			self.Runes.FrameBackdrop:SetFrameLevel(self.Runes:GetFrameLevel() - 1)
			LUI:ApplyFrameBackdrop(self.Runes.FrameBackdrop, {
				edgeFile = glowTex, edgeSize = 5,
				insets = {left = 3, right = 3, top = 3, bottom = 3}
			})
			LUI:SetFrameBackgroundColor(self.Runes.FrameBackdrop, 0, 0, 0, 0)
			LUI:SetFrameBorderColor(self.Runes.FrameBackdrop, 0, 0, 0)
		end

		local x = oufdb.RunesBar.Lock and 0 or oufdb.RunesBar.X
		local y = oufdb.RunesBar.Lock and 0.5 or oufdb.RunesBar.Y

		self.Runes:SetHeight(oufdb.RunesBar.Height)
		self.Runes:SetWidth(oufdb.RunesBar.Width)
		self.Runes:ClearAllPoints()
		self.Runes:SetPoint("BOTTOMLEFT", self, "TOPLEFT", x, y)
		self.Runes:SetShown(oufdb.RunesBar.Enable)

		for i = 1, 6 do
			local runeType = (_G.GetRuneType) and _G.GetRuneType(i) or 1
			self.Runes[i]:SetStatusBarTexture(Media:Fetch("statusbar", oufdb.RunesBar.Texture))
			local color = module.colors.runes[runeType] or module.colors.power.RUNES
			self.Runes[i]:GetStatusBarTexture():SetVertexColor(color:GetRGB())
			self.Runes[i]:SetSize(math.max(1, (oufdb.RunesBar.Width - 5 * oufdb.RunesBar.Padding) / 6), oufdb.RunesBar.Height)

			self.Runes[i]:ClearAllPoints()
			local runePoints = {0, 1, 6, 3, 2, 5}
			if runePoints[i] == 0 then
				self.Runes[i]:SetPoint("LEFT", self.Runes, "LEFT", 0, 0)
			else
				self.Runes[i]:SetPoint("LEFT", self.Runes[runePoints[i]], "RIGHT", oufdb.RunesBar.Padding, 0)
			end
		end
	end,

	Totems = function(self, unit, oufdb)
		local priorities = UnitClassBase("player") == "SHAMAN"
			and _G.SHAMAN_TOTEM_PRIORITIES
			or _G.STANDARD_TOTEM_PRIORITIES
		if not self.Totems then
			self.Totems = CreateFrame("Frame", nil, self)
			self.Totems:SetFrameLevel(self:GetFrameLevel() + 6)

			for i = 1, MAX_TOTEMS do
				local bar = CreateFrame("StatusBar", nil, self.Totems)
				LUI:ApplyFrameBackdrop(bar, backdrop)
				LUI:SetFrameBackgroundColor(bar, 0, 0, 0)
				bar:SetMinMaxValues(0, 1)
				bar:SetValue(1)
				bar.slot = i

				bar.bg = bar:CreateTexture(nil, "BORDER")
				bar.bg:SetAllPoints(bar)
				bar.bg:SetTexture(normTex)

				bar.icon = bar:CreateTexture(nil, "OVERLAY")
				bar.icon:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT")
				bar.icon:SetSize(oufdb.TotemsBar.Height * oufdb.TotemsBar.IconScale, oufdb.TotemsBar.Height * oufdb.TotemsBar.IconScale)
				bar.Icon = bar.icon

				local cooldown = CreateFrame("Cooldown", nil, bar, "CooldownFrameTemplate")
				cooldown:SetAllPoints(bar)
				cooldown:SetHideCountdownNumbers(false)
				bar.Cooldown = cooldown

				local btn = CreateFrame("Button", nil, bar, "SecureActionButtonTemplate")
				btn:RegisterForClicks("AnyUp")
				btn:SetAllPoints(bar)
				btn:SetAttribute("unit", "player")
				btn:SetAttribute("type", "destroytotem")
				local slot = i
				for candidate = 1, MAX_TOTEMS do
					if priorities[candidate] == i then
						slot = candidate
						break
					end
				end
				btn:SetAttribute("totem-slot", slot)

				self.Totems[i] = bar
				self.Totems[i].btn = btn
			end
			
			
			self.Totems.FrameBackdrop = CreateFrame("Frame", nil, self.Totems)
			self.Totems.FrameBackdrop:SetPoint("TOPLEFT", self.Totems, "TOPLEFT", -3.5, 3)
			self.Totems.FrameBackdrop:SetPoint("BOTTOMRIGHT", self.Totems, "BOTTOMRIGHT", 3.5, -3)
			self.Totems.FrameBackdrop:SetFrameLevel(self.Totems:GetFrameLevel() - 1)
			LUI:ApplyFrameBackdrop(self.Totems.FrameBackdrop, {
				edgeFile = glowTex, edgeSize = 5,
				insets = {left = 3, right = 3, top = 3, bottom = 3}
			})
			LUI:SetFrameBackgroundColor(self.Totems.FrameBackdrop, 0, 0, 0, 0)
			LUI:SetFrameBorderColor(self.Totems.FrameBackdrop, 0, 0, 0)
		end
		-- oUF updates the icon/cooldown; the status bar needs its own native
		-- duration binding. Do not inspect haveTotem or the duration's values.
		self.Totems.PostUpdate = function(element, slot, haveTotem, name, icon, duration)
			local bar = element[priorities[slot]]
			if duration ~= nil then
				bar:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection.RemainingTime)
			else
				bar:SetValue(0)
			end
		end

		local x = oufdb.TotemsBar.Lock and 0 or oufdb.TotemsBar.X
		local y = oufdb.TotemsBar.Lock and 0.5 or oufdb.TotemsBar.Y

		self.Totems:ClearAllPoints()
		self.Totems:SetSize(oufdb.TotemsBar.Width, oufdb.TotemsBar.Height)
		self.Totems:SetPoint("BOTTOMLEFT", self, "TOPLEFT", x, y)

		local totemPoints = {0, 1, 2, 3}

		for i = 1, MAX_TOTEMS do
			local bar = self.Totems[i]
			bar:SetStatusBarTexture(Media:Fetch("statusbar", oufdb.TotemsBar.Texture))
			bar:SetHeight(oufdb.TotemsBar.Height)
			bar:SetWidth(math.max(1, (oufdb.TotemsBar.Width - 3 * oufdb.TotemsBar.Padding) / 4))
			bar.icon:SetSize(oufdb.TotemsBar.Height * oufdb.TotemsBar.IconScale, oufdb.TotemsBar.Height * oufdb.TotemsBar.IconScale)

			bar:ClearAllPoints()
			if totemPoints[i] == 0 then
				bar:SetPoint("LEFT", self.Totems, "LEFT", 0, 0)
			else
				bar:SetPoint("LEFT", self.Totems[totemPoints[i]], "RIGHT", oufdb.TotemsBar.Padding, 0)
			end

			local multiplier = oufdb.TotemsBar.Multiplier
			bar.bg:SetVertexColor(multiplier, multiplier, multiplier)
		end
	end,
	ClassPower = function(self, unit, oufdb)
		local classPower = self.ClassPower
		if not classPower then
			classPower = CreateFrame("Frame", nil, self)
			classPower:Hide()
			classPower:SetFrameLevel(self:GetFrameLevel() + 6)
			LUI:ApplyFrameBackdrop(classPower, {
				bgFile = "Interface/Tooltips/UI-Tooltip-Background",
				edgeFile = glowTex, tile = false, tileSize = 0, edgeSize = 1,
			})
			LUI:SetFrameBorderColor(classPower, 0, 0, 0)
			classPower.multiplier = 0.35
			classPower.Count = 1
			self.ClassPower = classPower
		end

		classPower.MaxCount = MAX_CLASS_POWER_POINTS
		for i = #classPower + 1, classPower.MaxCount do
			local classPoint = CreateFrame("StatusBar", nil, classPower)
			LUI:ApplyFrameBackdrop(classPoint, backdrop)
			LUI:SetFrameBackgroundColor(classPoint, 0.08, 0.08, 0.08)
			classPoint:SetMinMaxValues(0, 1)
			classPoint:SetValue(0)
			classPower[i] = classPoint
		end

		local x = oufdb.ClassPowerBar.Lock and 0 or oufdb.ClassPowerBar.X
		local y = oufdb.ClassPowerBar.Lock and 0.5 or oufdb.ClassPowerBar.Y

		classPower:SetHeight(oufdb.ClassPowerBar.Height)
		classPower:SetWidth(oufdb.ClassPowerBar.Width)
		classPower:ClearAllPoints()
		classPower:SetPoint("BOTTOMLEFT", self, "TOPLEFT", x, y)

		local function UpdateClassPowerLayout(element, count)
			count = math.max(1, math.min(count or element.Count or 1, element.MaxCount))
			element.Count = count
			local padding = oufdb.ClassPowerBar.Padding
			local pointWidth = math.max(1, (oufdb.ClassPowerBar.Width - (count - 1) * padding) / count)

			for i = 1, element.MaxCount do
				local classPoint = element[i] ---@type StatusBar
				classPoint:SetStatusBarTexture(Media:Fetch("statusbar", oufdb.ClassPowerBar.Texture))
				classPoint:SetSize(pointWidth, oufdb.ClassPowerBar.Height)
				classPoint:ClearAllPoints()
				if i == 1 then
					classPoint:SetPoint("LEFT", element, "LEFT", 0, 0)
				else
					classPoint:SetPoint("LEFT", element[i-1], "RIGHT", padding, 0)
				end
				classPoint:SetShown(i <= count)
			end
		end

		function classPower:UpdateBackdropColor(color)
			color = color or self.LUIColor or module.colors.class[LUI.playerClass]
			self.LUIColor = color
			local r, g, b = color:GetRGB()
			LUI:SetFrameBackgroundColor(self, r, g, b, self.multiplier)
		end

		classPower.UpdateTexture = UpdateClassPowerLayout
		classPower.PostUpdate = function(element, current, max, hasCurrentChanged, hasMaxChanged)
			if max and not issecretvalue(max) and max > 0 and (hasMaxChanged or element.Count ~= max) then
				element:UpdateTexture(max)
			end
			-- oUF rounds away fractions below 0.1 when deciding which points are
			-- active. Preserve those values using the bars' native [0, 1] clamp.
			if hasCurrentChanged and not issecretvalue(current) and not issecretvalue(max) then
				for i = 1, math.min(max or 0, element.MaxCount) do
					element[i]:SetValue(current - i + 1)
				end
			end
		end
		classPower.PostUpdateColor = function(element, color)
			if color then element:UpdateBackdropColor(color) end
		end

		function self.ClassPower.PostVisibility(element, enabled)
			if enabled then
				self.ClassPower:Show()
			else
				self.ClassPower:Hide()
			end
		end

		classPower:UpdateBackdropColor()

		module:PrepareForeverComboPoints(self)
		classPower:UpdateTexture(classPower.Count)
		if not oufdb.ClassPowerBar.Enable then
			classPower:Hide()
		elseif classPower.ForceUpdate and self:IsElementEnabled("ClassPower") then
			classPower:ForceUpdate()
		end
	end,
	AlternativePower = function(self, unit, oufdb)
		local isPreview = self.LUIPreview or module.previewStyleUnit ~= nil
		local player = (unit == "player" or isPreview) and self or oUF_LUI_player
		if not self.AlternativePower then
			self.AlternativePower = CreateFrame("StatusBar", nil, self)
			self.AlternativePower:Hide()
			if unit == "pet" and not isPreview then self.AlternativePower:SetParent(oUF_LUI_player) end

			self.AlternativePower.bg = CreateBarBackground(self.AlternativePower)

			self.AlternativePower.SetPosition = function()
				UpdatePlayerPowerLayout(player)
			end

			self.AlternativePower:SetScript("OnShow", self.AlternativePower.SetPosition)
			self.AlternativePower:SetScript("OnHide", self.AlternativePower.SetPosition)

			self.AlternativePower.Text = SetFontString(self.AlternativePower, Media:Fetch("font", module.db.profile.player.AlternativePowerText.Font), module.db.profile.player.AlternativePowerText.Size, module.db.profile.player.AlternativePowerText.Outline)
		end

		if unit == "pet" and not isPreview and player then
			player.LUIPetAlternativePower = self.AlternativePower
		end

		self.AlternativePower:SetHeight(module.db.profile.player.AlternativePowerBar.Height)
		self.AlternativePower:SetWidth(module.db.profile.player.AlternativePowerBar.Width)
		self.AlternativePower:SetStatusBarTexture(Media:Fetch("statusbar", module.db.profile.player.AlternativePowerBar.Texture))

		ConfigureBarBackground(self.AlternativePower.bg, module.db.profile.player.AlternativePowerBar)
		self.AlternativePower.smoothing = BarInterpolation(module.db.profile.player.AlternativePowerBar.Smooth)
		self.AlternativePower.color = module.db.profile.player.AlternativePowerBar.Color
		self.AlternativePower.colorIndividual = module.db.profile.player.AlternativePowerBar.IndividualColor
		
		self.AlternativePower.Text:SetFont(Media:Fetch("font", module.db.profile.player.AlternativePowerText.Font), module.db.profile.player.AlternativePowerText.Size, module.db.profile.player.AlternativePowerText.Outline)
		self.AlternativePower.Text:ClearAllPoints()
		self.AlternativePower.Text:SetPoint("CENTER", self.AlternativePower, "CENTER", module.db.profile.player.AlternativePowerText.X, module.db.profile.player.AlternativePowerText.Y)

		self.AlternativePower.Text.Enable = module.db.profile.player.AlternativePowerText.Enable
		self.AlternativePower.Text.Format = module.db.profile.player.AlternativePowerText.Format
		self.AlternativePower.Text.color = module.db.profile.player.AlternativePowerText.Color
		self.AlternativePower.Text.colorIndividual = module.db.profile.player.AlternativePowerText.IndividualColor

		if module.db.profile.player.AlternativePowerText.Enable then
			self.AlternativePower.Text:Show()
		else
			self.AlternativePower.Text:Hide()
		end

		self.AlternativePower.PostUpdate = PostUpdateAlternativePower

		self.AlternativePower.SetPosition()
	end,
	AdditionalPower = function(self, unit, oufdb)
		if not self.AdditionalPower then
			local AdditionalPower = CreateFrame("StatusBar", nil, self)
			AdditionalPower:Hide()
			-- Blizzard's default pairs only include lunar power for druids.
			-- Give oUF a private copy so mana also remains visible in bear/cat form.
			AdditionalPower.displayPairs = CopyTable(_G.ALT_POWER_BAR_PAIR_DISPLAY_INFO or {})
			AdditionalPower.displayPairs.DRUID = AdditionalPower.displayPairs.DRUID or {}
			AdditionalPower.displayPairs.DRUID[Enum.PowerType.Rage] = true
			AdditionalPower.displayPairs.DRUID[Enum.PowerType.Energy] = true

			local bg = CreateBarBackground(AdditionalPower, "BACKGROUND")
			
			self.AdditionalPower = AdditionalPower
			self.AdditionalPower.bg = bg

			self.AdditionalPower.value = SetFontString(self.AdditionalPower, Media:Fetch("font", oufdb.AdditionalPowerText.Font), oufdb.AdditionalPowerText.Size, oufdb.AdditionalPowerText.Outline)
			
			self.AdditionalPower.SetPosition = function()
				UpdatePlayerPowerLayout(self)
			end

			self.AdditionalPower:SetScript("OnShow", self.AdditionalPower.SetPosition)
			self.AdditionalPower:SetScript("OnHide", self.AdditionalPower.SetPosition)

			self.AdditionalPower.PostUpdate = PostUpdateAdditionalPower
			self.AdditionalPower.PostUpdateColor = PostUpdateAdditionalPowerColor
			self.AdditionalPower.UpdateColor = UpdateAdditionalPowerColor
		end

		self.AdditionalPower:SetHeight(oufdb.AdditionalPowerBar.Height)
		self.AdditionalPower:SetWidth(oufdb.AdditionalPowerBar.Width)
		self.AdditionalPower:SetStatusBarTexture(Media:Fetch("statusbar", oufdb.AdditionalPowerBar.Texture))
		self.AdditionalPower.smoothing = BarInterpolation(oufdb.AdditionalPowerBar.Smooth)

		self.AdditionalPower.value:SetFont(Media:Fetch("font", oufdb.AdditionalPowerText.Font), oufdb.AdditionalPowerText.Size, oufdb.AdditionalPowerText.Outline)
		self.AdditionalPower.value:ClearAllPoints()
		self.AdditionalPower.value:SetPoint(oufdb.AdditionalPowerText.Point, self.AdditionalPower, oufdb.AdditionalPowerText.RelativePoint, oufdb.AdditionalPowerText.X, oufdb.AdditionalPowerText.Y)

		if oufdb.AdditionalPowerText.Enable == true then
			self.AdditionalPower.value:Show()
		else
			self.AdditionalPower.value:Hide()
		end

		self.AdditionalPower.color = oufdb.AdditionalPowerBar.Color
		self.AdditionalPower.colorIndividual = oufdb.AdditionalPowerBar.IndividualColor
		self.AdditionalPower.colorPower = oufdb.AdditionalPowerBar.Color == "By Type" or oufdb.AdditionalPowerBar.Color == "Gradient"
		self.AdditionalPower.colorPowerSmooth = oufdb.AdditionalPowerBar.Color == "Gradient"
		self.AdditionalPower.value.Enable = oufdb.AdditionalPowerText.Enable
		self.AdditionalPower.value.Format = oufdb.AdditionalPowerText.Format
		self.AdditionalPower.value.HideIfFullMana = oufdb.AdditionalPowerText.HideIfFullMana
		self.AdditionalPower.value.color = oufdb.AdditionalPowerText.Color
		self.AdditionalPower.value.colorIndividual = oufdb.AdditionalPowerText.IndividualColor

		ConfigureBarBackground(self.AdditionalPower.bg, oufdb.AdditionalPowerBar)
		PostUpdateAdditionalPowerColor(self.AdditionalPower)

		-- oUF owns visibility and its event registrations. Showing the bar here
		-- would reveal it in mana form again whenever the options are refreshed.
		if not oufdb.AdditionalPowerBar.Enable then
			self.AdditionalPower:Hide()
		end
		self.AdditionalPower.SetPosition()
	end,

	-- others
	Portrait = function(self, unit, oufdb)
		if not self.Portrait then
			self.Portrait = CreateFrame("PlayerModel", nil, self)
			self.Portrait:SetFrameLevel(self:GetFrameLevel() + 5)
		end
		self.Portrait.Override = UpdatePortrait
		self:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED", UpdatePortraitRestrictions, true)

		self.Portrait:SetHeight(oufdb.Portrait.Height)
		self.Portrait:SetWidth(oufdb.Portrait.Width * self:GetWidth() / oufdb.Width) -- needed for 25/40 man raid width downscaling!
		self.Portrait:SetAlpha(oufdb.Portrait.Alpha)
		self.Portrait:ClearAllPoints()
		self.Portrait:SetPoint("TOPLEFT", self, "TOPLEFT", oufdb.Portrait.X * self:GetWidth() / oufdb.Width, oufdb.Portrait.Y) -- needed for 25/40 man raid width downscaling!
	end,

	Buffs = function(self, unit, oufdb)
		if not self.Buffs then self.Buffs = CreateFrame("Frame", nil, self) end

		self.Buffs:SetHeight(oufdb.Aura.Buffs.Size)
		self.Buffs:SetWidth(oufdb.Width)
		self.Buffs.size = oufdb.Aura.Buffs.Size
		self.Buffs.spacing = oufdb.Aura.Buffs.Spacing
		self.Buffs.num = oufdb.Aura.Buffs.Num

		for i = 1, #self.Buffs do
			local button = self.Buffs[i]
			if button and button:IsShown() then
				button:SetWidth(oufdb.Aura.Buffs.Size)
				button:SetHeight(oufdb.Aura.Buffs.Size)
			elseif not button then
				break
			end
		end

		self.Buffs:ClearAllPoints()
		self.Buffs:SetPoint(oufdb.Aura.Buffs.InitialAnchor, self, oufdb.Aura.Buffs.InitialAnchor, oufdb.Aura.Buffs.X, oufdb.Aura.Buffs.Y)
		self.Buffs.initialAnchor = oufdb.Aura.Buffs.InitialAnchor
		self.Buffs["growth-y"] = oufdb.Aura.Buffs.GrowthY
		self.Buffs["growth-x"] = oufdb.Aura.Buffs.GrowthX
		self.Buffs.onlyShowPlayer = oufdb.Aura.Buffs.PlayerOnly
		self.Buffs.includePet = oufdb.Aura.Buffs.IncludePet
		self.Buffs.showStealableBuffs = (unit ~= "player" and (LUI.MAGE or LUI.SHAMAN))
		self.Buffs.showAuraType = oufdb.Aura.Buffs.ColorByType
		self.Buffs.showAuratimer = oufdb.Aura.Buffs.AuraTimer
		self.Buffs.disableCooldown = oufdb.Aura.Buffs.DisableCooldown
		self.Buffs.cooldownReverse = oufdb.Aura.Buffs.CooldownReverse

		if not self.Buffs.createdButtons then self.Buffs.createdButtons = 0 end
		if not self.Buffs.anchoredButtons then self.Buffs.anchoredButtons = 0 end
	end,
	Debuffs = function(self, unit, oufdb)
		if not self.Debuffs then self.Debuffs = CreateFrame("AuraContainer", nil, self, "CustomAuraContainerTemplate") end

		self.Debuffs:SetHeight(oufdb.Aura.Debuffs.Size)
		self.Debuffs:SetWidth(oufdb.Width)
		self.Debuffs.size = oufdb.Aura.Debuffs.Size
		self.Debuffs.spacing = oufdb.Aura.Debuffs.Spacing
		self.Debuffs.num = oufdb.Aura.Debuffs.Num
		if not self.Debuffs.hasDebuffGroup then
			self.Debuffs:AddAuraGroup("debuffs", "HARMFUL|PLAYER", {
				maxFrameCount = oufdb.Aura.Debuffs.Num,
				layout = {
						elementWidth = oufdb.Aura.Debuffs.Size,
						elementHeight = oufdb.Aura.Debuffs.Size,
						elementSpacing = oufdb.Aura.Debuffs.Spacing,
						lineSpacing = oufdb.Aura.Debuffs.Spacing,
				},
				initializeFrame = function(button)
					button:SetSize(oufdb.Aura.Debuffs.Size, oufdb.Aura.Debuffs.Size)

					local icon = button:CreateTexture(nil, "ARTWORK")
					icon:SetAllPoints(button)
					button:SetIcon(icon)

					local cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
					cooldown:SetAllPoints(button)
					cooldown:SetHideCountdownNumbers(false)
					cooldown:SetMinimumCountdownDuration(0)
					cooldown:SetReverse(oufdb.Aura.Debuffs.CooldownReverse)

					button:SetDurationCooldown(cooldown)
				end,
			})

			self.Debuffs.hasDebuffGroup = true
		end

		self.Debuffs:SetUnit(unit)
		self.Debuffs:UpdateAllAuras()
		for i = 1, #self.Debuffs do
			local button = self.Debuffs[i]
			if button and button:IsShown() then
				button:SetWidth(oufdb.Aura.Debuffs.Size)
				button:SetHeight(oufdb.Aura.Debuffs.Size)
			elseif not button then
				break
			end
		end

		self.Debuffs:ClearAllPoints()
		self.Debuffs:SetPoint(oufdb.Aura.Debuffs.InitialAnchor, self, oufdb.Aura.Debuffs.InitialAnchor, oufdb.Aura.Debuffs.X, oufdb.Aura.Debuffs.Y)
		self.Debuffs.initialAnchor = oufdb.Aura.Debuffs.InitialAnchor
		self.Debuffs["growth-y"] = oufdb.Aura.Debuffs.GrowthY
		self.Debuffs["growth-x"] = oufdb.Aura.Debuffs.GrowthX
		self.Debuffs.onlyShowPlayer = oufdb.Aura.Debuffs.PlayerOnly
		self.Debuffs.includePet = oufdb.Aura.Debuffs.IncludePet
		self.Debuffs.fadeOthers = oufdb.Aura.Debuffs.FadeOthers
		self.Debuffs.showStealableBuffs = (unit ~= "player" and (LUI.MAGE or LUI.SHAMAN))
		self.Debuffs.showAuraType = oufdb.Aura.Debuffs.ColorByType
		self.Debuffs.showAuratimer = oufdb.Aura.Debuffs.AuraTimer
		self.Debuffs.disableCooldown = oufdb.Aura.Debuffs.DisableCooldown
		self.Debuffs.cooldownReverse = oufdb.Aura.Debuffs.CooldownReverse

		if not self.Debuffs.createdButtons then self.Debuffs.createdButtons = 0 end
		if not self.Debuffs.anchoredButtons then self.Debuffs.anchoredButtons = 0 end
	end,

	CombatFeedbackText = function(self, unit, oufdb)
		if not self.CombatFeedbackText then
			self.CombatFeedbackText = SetFontString(self.Health, Media:Fetch("font", oufdb.CombatFeedback.Font), oufdb.CombatFeedback.Size, oufdb.CombatFeedback.Outline)
		else
			self.CombatFeedbackText:SetFont(Media:Fetch("font", oufdb.CombatFeedback.Font), oufdb.CombatFeedback.Size, oufdb.CombatFeedback.Outline)
		end
		self.CombatFeedbackText:ClearAllPoints()
		self.CombatFeedbackText:SetPoint(oufdb.CombatFeedback.Point, self, oufdb.CombatFeedback.RelativePoint, oufdb.CombatFeedback.X, oufdb.CombatFeedback.Y)
		self.CombatFeedbackText.colors = module.colors.CombatText
		self.CombatFeedbackText.origHeight = oufdb.CombatFeedback.Size
		self.CombatFeedbackText.maxAlpha = oufdb.CombatFeedback.MaxAlpha

		if oufdb.CombatFeedback.Enable == true then
			self.CombatFeedbackText.ignoreImmune = not oufdb.CombatFeedback.ShowImmune
			self.CombatFeedbackText.ignoreDamage = not oufdb.CombatFeedback.ShowDamage
			self.CombatFeedbackText.ignoreHeal = not oufdb.CombatFeedback.ShowHeal
			self.CombatFeedbackText.ignoreEnergize = not oufdb.CombatFeedback.ShowEnergize
			self.CombatFeedbackText.ignoreOther = not oufdb.CombatFeedback.ShowOther
		else
			self.CombatFeedbackText.ignoreImmune = true
			self.CombatFeedbackText.ignoreDamage = true
			self.CombatFeedbackText.ignoreHeal = true
			self.CombatFeedbackText.ignoreEnergize = true
			self.CombatFeedbackText.ignoreOther = true
			self.CombatFeedbackText:Hide()
		end
	end,

	Castbar = function(self, unit, oufdb)
		-- Castbars are not supported for *target units as they do not have any event-driven updates.
		if not unit or unit:match(".+target$") then return end

		local castbar = self.Castbar
		if not castbar then
			self.Castbar = CreateFrame("StatusBar", self:GetName().."_Castbar", self)
			castbar = self.Castbar
			castbar:SetFrameLevel(self:GetFrameLevel() + 6)

			castbar.bg = castbar:CreateTexture(nil, "BORDER")
			castbar.bg:SetAllPoints(castbar)

			castbar.Backdrop = CreateFrame("Frame", nil, castbar)
			castbar.Backdrop:SetPoint("TOPLEFT", castbar, "TOPLEFT", -4, 4)
			castbar.Backdrop:SetPoint("BOTTOMRIGHT", castbar, "BOTTOMRIGHT", 4, -4)
			castbar.Backdrop:SetFrameLevel(math.max(castbar:GetFrameLevel() - 1, 0))

			-- oUF applies the secret not-interruptible state through
			-- SetAlphaFromBoolean. The shield frame is therefore styled here but
			-- its visibility remains controlled by Blizzard/oUF.
			castbar.Shield = CreateFrame("Frame", nil, castbar)
			castbar.Shield:SetAllPoints(castbar)
			castbar.Shield:SetFrameLevel(castbar:GetFrameLevel() + 1)
			castbar.Shield.Fill = castbar.Shield:CreateTexture(nil, "ARTWORK")
			castbar.Shield.Fill:SetAllPoints(castbar.Shield)
			castbar.Shield.Label = SetFontString(castbar.Shield, Media:Fetch("font", oufdb.Castbar.NameText.Font), oufdb.Castbar.NameText.Size)
			castbar.Shield.Label:SetPoint("CENTER", castbar.Shield, "CENTER", 0, 0)
			castbar.Shield.Label:SetText("** Shielded **")
			castbar.Shield:SetAlpha(0)

			castbar.Time = SetFontString(castbar, Media:Fetch("font", oufdb.Castbar.TimeText.Font), oufdb.Castbar.TimeText.Size)
			castbar.Time:SetJustifyH("RIGHT")
			castbar.Time.formatter = CastbarSecondsFormatter

			castbar.Text = SetFontString(castbar, Media:Fetch("font", oufdb.Castbar.NameText.Font), oufdb.Castbar.NameText.Size)

			castbar.PostCastStart = PostCastStart

			if unit == "player" then
				castbar.SafeZone = castbar:CreateTexture(nil, "ARTWORK")
				castbar.SafeZone:SetTexture(normTex)
			end

			castbar.Icon = castbar:CreateTexture(nil, "ARTWORK")
			castbar.Icon:SetTexCoord(0, 1, 0, 1)
			if unit == "player" or unit == "target" or unit == "focus" or unit == "pet" then
				castbar.Icon:SetHeight(28.5)
				castbar.Icon:SetWidth(28.5)
				castbar.Icon:SetPoint("LEFT", -41.5, 0)
			else
				castbar.Icon = castbar:CreateTexture(nil, "ARTWORK")
				castbar.Icon:SetHeight(20)
				castbar.Icon:SetWidth(20)
				if unit:match("^arena%d*$") then
					castbar.Icon:SetPoint("RIGHT", 30, 0)
				else
					castbar.Icon:SetPoint("LEFT", -30, 0)
				end
			end

			castbar.IconOverlay = castbar:CreateTexture(nil, "OVERLAY")
			castbar.IconOverlay:SetPoint("TOPLEFT", castbar.Icon, "TOPLEFT", -1.5, 1)
			castbar.IconOverlay:SetPoint("BOTTOMRIGHT", castbar.Icon, "BOTTOMRIGHT", 1, -1)
			castbar.IconOverlay:SetTexture(buttonTex)
			castbar.IconOverlay:SetVertexColor(1, 1, 1)

			end
		castbar.ShouldShow = ShouldShowCastbar
		if unit == "player" then
			module:PrepareBlizzardCastbar(self)
		end

		castbar:SetStatusBarTexture(Media:Fetch("statusbar", oufdb.Castbar.General.Texture))
		castbar:SetHeight(oufdb.Castbar.General.Height)
		castbar:SetWidth(oufdb.Castbar.General.Width)
		castbar:ClearAllPoints()
		if unit == "player" or unit == "target" then
			castbar:SetPoint(oufdb.Castbar.General.Point, UIParent, oufdb.Castbar.General.Point, oufdb.Castbar.General.X, oufdb.Castbar.General.Y)
		else
			castbar:SetPoint(oufdb.Castbar.General.Point, self, oufdb.Castbar.General.RelativePoint, oufdb.Castbar.General.X, oufdb.Castbar.General.Y)
		end

		castbar.bg:SetTexture(Media:Fetch("statusbar", oufdb.Castbar.General.TextureBG))

		-- Normalize numeric strings saved by older versions of the input control.
		oufdb.Castbar.Border.Thickness = tonumber(oufdb.Castbar.Border.Thickness) or 4
		oufdb.Castbar.Shield.Thickness = tonumber(oufdb.Castbar.Shield.Thickness) or 4

		LUI:ApplyFrameBackdrop(castbar.Backdrop, {
			edgeFile = Media:Fetch("border", oufdb.Castbar.Border.Texture),
			edgeSize = oufdb.Castbar.Border.Thickness,
			insets = {
				left = oufdb.Castbar.Border.Inset.left,
				right = oufdb.Castbar.Border.Inset.right,
				top = oufdb.Castbar.Border.Inset.top,
				bottom = oufdb.Castbar.Border.Inset.bottom
			}
		})
		LUI:SetFrameBackgroundColor(castbar.Backdrop, 0, 0, 0, 0)
		LUI:SetFrameBorderColor(castbar.Backdrop, oufdb.Castbar.Colors.Border.r, oufdb.Castbar.Colors.Border.g, oufdb.Castbar.Colors.Border.b, oufdb.Castbar.Colors.Border.a)

		local shieldColor = oufdb.Castbar.Shield.IndividualColor and oufdb.Castbar.Shield.BarColor or oufdb.Castbar.Colors.Shield
		local shieldBorderColor = oufdb.Castbar.Shield.IndividualBorder and oufdb.Castbar.Shield.Color or oufdb.Castbar.Colors.Border
		castbar.Shield.Fill:SetColorTexture(shieldColor.r, shieldColor.g, shieldColor.b, shieldColor.a)
		LUI:ApplyFrameBackdrop(castbar.Shield, {
			edgeFile = Media:Fetch("border", oufdb.Castbar.Shield.Texture),
			edgeSize = oufdb.Castbar.Shield.Thickness,
			insets = {
				left = oufdb.Castbar.Shield.Inset.left,
				right = oufdb.Castbar.Shield.Inset.right,
				top = oufdb.Castbar.Shield.Inset.top,
				bottom = oufdb.Castbar.Shield.Inset.bottom
			}
		})
		LUI:SetFrameBackgroundColor(castbar.Shield, 0, 0, 0, 0)
		if oufdb.Castbar.Shield.Border then
			LUI:SetFrameBorderColor(castbar.Shield, shieldBorderColor.r, shieldBorderColor.g, shieldBorderColor.b, shieldBorderColor.a)
		else
			LUI:SetFrameBorderColor(castbar.Shield, 0, 0, 0, 0)
		end
		castbar.Shield.Label:SetFont(Media:Fetch("font", oufdb.Castbar.NameText.Font), oufdb.Castbar.NameText.Size, oufdb.Castbar.NameText.Outline)
		castbar.Shield.Label:SetTextColor(oufdb.Castbar.Colors.Name.r, oufdb.Castbar.Colors.Name.g, oufdb.Castbar.Colors.Name.b)
		castbar.Shield.Label:SetShown(oufdb.Castbar.Shield.Text == true)
		castbar.Shield:SetShown(oufdb.Castbar.General.Shield == true and oufdb.Castbar.Shield.Enable == true)

		-- Both icons inherit oUF's native interruptibility alpha from Shield.
		-- Allocate only when selected and reuse them on later settings changes.
		local icons = oufdb.Castbar.Shield.Icons
		for _, side in ipairs({"LEFT", "RIGHT"}) do
			local left = side == "LEFT"
			local key = left and "LeftIcon" or "RightIcon"
			local show = icons.Position == side or icons.Position == "BOTH"
			local icon = castbar.Shield[key]
			if show and not icon then
				icon = castbar.Shield:CreateTexture(nil, "OVERLAY")
				icon:SetTexture([[Interface\CastingBar\UI-CastingBar-Small-Shield]])
				castbar.Shield[key] = icon
			end
			if icon then
				icon:SetShown(show)
				if show then
					icon:SetSize(icons.Size, icons.Size)
					icon:ClearAllPoints()
					icon:SetPoint(left and "RIGHT" or "LEFT", castbar.Shield, side, left and -icons.X or icons.X, icons.Y)
				end
			end
		end

		castbar.Colors = {
			Individual = oufdb.Castbar.General.IndividualColor,
			Bar = oufdb.Castbar.Colors.Bar,
			Background = oufdb.Castbar.Colors.Background,
			Border = oufdb.Castbar.Colors.Border,
		}
		castbar.Shielded = {
			Enable = oufdb.Castbar.General.Shield and oufdb.Castbar.Shield.Enable,
			IndividualColor = oufdb.Castbar.Shield.IndividualColor,
			BarColor = oufdb.Castbar.Shield.BarColor,
			IndividualBorder = oufdb.Castbar.Shield.IndividualBorder,
			Text = oufdb.Castbar.Shield.Text,
			Color = oufdb.Castbar.Shield.Color,
			Texture = oufdb.Castbar.Shield.Texture,
			Thick = oufdb.Castbar.Shield.Thickness,
			Inset = {
				L = oufdb.Castbar.Shield.Inset.left,
				R = oufdb.Castbar.Shield.Inset.right,
				T = oufdb.Castbar.Shield.Inset.top,
				B = oufdb.Castbar.Shield.Inset.bottom,
			},
		}
		castbar.Time:SetFont(Media:Fetch("font", oufdb.Castbar.TimeText.Font), oufdb.Castbar.TimeText.Size, oufdb.Castbar.TimeText.Outline)
		castbar.Time:ClearAllPoints()
		castbar.Time:SetPoint("RIGHT", castbar, "RIGHT", oufdb.Castbar.TimeText.OffsetX, oufdb.Castbar.TimeText.OffsetY)
		castbar.Time:SetTextColor(oufdb.Castbar.Colors.Time.r, oufdb.Castbar.Colors.Time.g, oufdb.Castbar.Colors.Time.b)
		castbar.Time.ShowMax = oufdb.Castbar.TimeText.ShowMax

		if oufdb.Castbar.TimeText.Enable == true then
			castbar.Time:Show()
		else
			castbar.Time:Hide()
		end

		castbar.Text:SetFont(Media:Fetch("font", oufdb.Castbar.NameText.Font), oufdb.Castbar.NameText.Size, oufdb.Castbar.NameText.Outline)
		castbar.Text:ClearAllPoints()
		castbar.Text:SetPoint("LEFT", castbar, "LEFT", oufdb.Castbar.NameText.OffsetX, oufdb.Castbar.NameText.OffsetY)
		if oufdb.Castbar.Shield.Text == true and oufdb.Castbar.General.Shield == true and oufdb.Castbar.Shield.Enable == true then
			castbar.Text:SetPoint("RIGHT", castbar.Shield.Label, "LEFT", -6, oufdb.Castbar.NameText.OffsetY)
		elseif oufdb.Castbar.TimeText.Enable == true then
			castbar.Text:SetPoint("RIGHT", castbar.Time, "LEFT", -6, oufdb.Castbar.NameText.OffsetY)
		else
			castbar.Text:SetPoint("RIGHT", castbar, "RIGHT", -5, oufdb.Castbar.NameText.OffsetY)
		end
		castbar.Text:SetWordWrap(false)
		castbar.Text:SetTextColor(oufdb.Castbar.Colors.Name.r, oufdb.Castbar.Colors.Name.g, oufdb.Castbar.Colors.Name.b)

		if oufdb.Castbar.NameText.Enable == true then
			castbar.Text:Show()
		else
			castbar.Text:Hide()
		end

		if unit == "player" then
			-- oUF 14 calculates the player safe-zone width from the current
			-- network latency using the retail DurationObject castbar path.
			local defaultLatencyColor = module.defaults.profile.player.Castbar.Colors.Latency
			local latencyColor = oufdb.Castbar.Colors.Latency
			if type(latencyColor) ~= "table" then
				latencyColor = defaultLatencyColor
			end
			if oufdb.Castbar.General.Latency == true and castbar.SafeZone then
				castbar.SafeZone:Show()
				if oufdb.Castbar.General.IndividualColor == true and latencyColor then
					castbar.SafeZone:SetVertexColor(latencyColor.r, latencyColor.g, latencyColor.b, latencyColor.a)
				elseif defaultLatencyColor then
					castbar.SafeZone:SetVertexColor(defaultLatencyColor.r, defaultLatencyColor.g, defaultLatencyColor.b, defaultLatencyColor.a)
				end
			elseif castbar.SafeZone then
				castbar.SafeZone:Hide()
			end
		end

		if oufdb.Castbar.General.Icon then
			castbar.Icon:Show()
			castbar.IconOverlay:Show()
		else
			castbar.Icon:Hide()
			castbar.IconOverlay:Hide()
		end
	end,

	AggroGlow = function(self, unit, oufdb)
		if self.ThreatIndicator then return end

		self.ThreatIndicator = CreateFrame("Frame", nil, self)
		self.ThreatIndicator:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
		self.ThreatIndicator:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
		self.ThreatIndicator:SetFrameLevel(self.Health:GetFrameLevel() - 1)

		for i = 1, 8 do
			self.ThreatIndicator[i] = self.ThreatIndicator:CreateTexture(nil, "BACKGROUND")
			self.ThreatIndicator[i]:SetTexture(aggroTex)
			self.ThreatIndicator[i]:SetWidth(20)
			self.ThreatIndicator[i]:SetHeight(20)
		end

		-- topleft corner
		self.ThreatIndicator[1]:SetTexCoord(0, 1/3, 0, 1/3)
		self.ThreatIndicator[1]:SetPoint("TOPLEFT", self.ThreatIndicator, -8, 8)

		-- topright corner
		self.ThreatIndicator[2]:SetTexCoord(2/3, 1, 0, 1/3)
		self.ThreatIndicator[2]:SetPoint("TOPRIGHT", self.ThreatIndicator, 8, 8)

		-- bottomleft corner
		self.ThreatIndicator[3]:SetTexCoord(0, 1/3, 2/3, 1)
		self.ThreatIndicator[3]:SetPoint("BOTTOMLEFT", self.ThreatIndicator, -8, -8)

		-- bottomright corner
		self.ThreatIndicator[4]:SetTexCoord(2/3, 1, 2/3, 1)
		self.ThreatIndicator[4]:SetPoint("BOTTOMRIGHT", self.ThreatIndicator, 8, -8)

		-- top edge
		self.ThreatIndicator[5]:SetTexCoord(1/3, 2/3, 0, 1/3)
		self.ThreatIndicator[5]:SetPoint("TOPLEFT", self.ThreatIndicator[1], "TOPRIGHT")
		self.ThreatIndicator[5]:SetPoint("TOPRIGHT", self.ThreatIndicator[2], "TOPLEFT")

		-- bottom edge
		self.ThreatIndicator[6]:SetTexCoord(1/3, 2/3, 2/3, 1)
		self.ThreatIndicator[6]:SetPoint("BOTTOMLEFT", self.ThreatIndicator[3], "BOTTOMRIGHT")
		self.ThreatIndicator[6]:SetPoint("BOTTOMRIGHT", self.ThreatIndicator[4], "BOTTOMLEFT")

		-- left edge
		self.ThreatIndicator[7]:SetTexCoord(0, 1/3, 1/3, 2/3)
		self.ThreatIndicator[7]:SetPoint("TOPLEFT", self.ThreatIndicator[1], "BOTTOMLEFT")
		self.ThreatIndicator[7]:SetPoint("BOTTOMLEFT", self.ThreatIndicator[3], "TOPLEFT")

		-- right edge
		self.ThreatIndicator[8]:SetTexCoord(2/3, 1, 1/3, 2/3)
		self.ThreatIndicator[8]:SetPoint("TOPRIGHT", self.ThreatIndicator[2], "BOTTOMRIGHT")
		self.ThreatIndicator[8]:SetPoint("BOTTOMRIGHT", self.ThreatIndicator[4], "TOPRIGHT")

		self.ThreatIndicator.PostUpdate = function(element, updatedUnit, status, color)
			if not color then return end
			local r, g, b = color:GetRGB()
			for i = 1, 8 do
				element[i]:SetVertexColor(r, g, b)
			end
		end
	end,

	HealthPrediction = function(self, unit, oufdb)
		local db = oufdb.HealthPredictionBar
		local health = self.Health
		if not db.Enable then
			if health.HealingPlayer then health.HealingPlayer:SetAlpha(0) end
			if health.HealingOther then health.HealingOther:SetAlpha(0) end
			return
		end

		if not health.HealingPlayer then
			health.HealingPlayer = CreateFrame("StatusBar", nil, health)
			health.HealingOther = CreateFrame("StatusBar", nil, health)
		end

		local myBar, otherBar = health.HealingPlayer, health.HealingOther
		local width = oufdb.HealthBar.Width * self:GetWidth() / oufdb.Width
		local texture = Media:Fetch("statusbar", db.Texture)

		myBar:SetAlpha(1)
		myBar:SetWidth(width)
		myBar:SetStatusBarTexture(texture)
		myBar:GetStatusBarTexture():SetVertexColor(db.MyColor.r, db.MyColor.g, db.MyColor.b, db.MyColor.a)
		myBar:ClearAllPoints()
		myBar:SetPoint("TOPLEFT", health:GetStatusBarTexture(), "TOPRIGHT", 0, 0)
		myBar:SetPoint("BOTTOMLEFT", health:GetStatusBarTexture(), "BOTTOMRIGHT", 0, 0)

		otherBar:SetAlpha(1)
		otherBar:SetWidth(width)
		otherBar:SetStatusBarTexture(texture)
		otherBar:GetStatusBarTexture():SetVertexColor(db.OtherColor.r, db.OtherColor.g, db.OtherColor.b, db.OtherColor.a)
		otherBar:ClearAllPoints()
		otherBar:SetPoint("TOPLEFT", myBar:GetStatusBarTexture(), "TOPRIGHT", 0, 0)
		otherBar:SetPoint("BOTTOMLEFT", myBar:GetStatusBarTexture(), "BOTTOMRIGHT", 0, 0)
	end,

	TotalAbsorb = function(self, unit, oufdb)
		local db = oufdb.TotalAbsorbBar
		local health = self.Health
		if not db.Enable then
			if health.AbsorbContainer then health.AbsorbContainer:SetAlpha(0) end
			return
		end

		if not health.AbsorbContainer then
			local container = CreateFrame("Frame", nil, health)
			container:SetAllPoints(health)
			container:SetClipsChildren(true)
			health.AbsorbContainer = container

			local filledClip = CreateFrame("Frame", nil, container)
			filledClip:SetPoint("TOPLEFT", health, "TOPLEFT")
			filledClip:SetPoint("BOTTOMRIGHT", health:GetStatusBarTexture(), "BOTTOMRIGHT")
			filledClip:SetClipsChildren(true)

			health.DamageAbsorb = CreateFrame("StatusBar", nil, container)
			health.AbsorbBackfill = CreateFrame("StatusBar", nil, filledClip)
		end

		-- Keep the full shield amount available; geometry clips it to the frame.
		health.damageAbsorbClampMode = Enum.UnitDamageAbsorbClampMode.MaximumHealth
		health.AbsorbContainer:SetAlpha(1)

		local absorb = health.DamageAbsorb
		local backfill = health.AbsorbBackfill
		local texture = Media:Fetch("statusbar", db.Texture)
		for _, bar in ipairs({absorb, backfill}) do
			bar:SetWidth(health:GetWidth())
			bar:SetStatusBarTexture(texture)
			bar:GetStatusBarTexture():SetVertexColor(db.MyColor.r, db.MyColor.g, db.MyColor.b, db.MyColor.a)
			bar:ClearAllPoints()
		end

		-- Normal prediction: extend from the current health fill into empty space.
		absorb:SetReverseFill(false)
		absorb:SetPoint("TOPLEFT", health:GetStatusBarTexture(), "TOPRIGHT")
		absorb:SetPoint("BOTTOMLEFT", health:GetStatusBarTexture(), "BOTTOMRIGHT")

		-- Only the shield portion exceeding that empty space overlaps filled health.
		-- The parent clips this mirrored segment at the current health edge.
		backfill:SetReverseFill(true)
		backfill:SetPoint("TOPRIGHT", health, "TOPRIGHT")
		backfill:SetPoint("BOTTOMRIGHT", health, "BOTTOMRIGHT")

		if not health.OverDamageAbsorbIndicator then
			local overflow = health.AbsorbContainer:CreateTexture(nil, "OVERLAY")
			overflow:SetPoint("TOPRIGHT", health, "TOPRIGHT", 0, 0)
			overflow:SetPoint("BOTTOMRIGHT", health, "BOTTOMRIGHT", 0, 0)
			overflow:SetWidth(8)
			health.OverDamageAbsorbIndicator = overflow
		end
	end,

	V2Textures = function(from, to)
		if not from.V2Tex then
			local V2Tex = CreateFrame("Frame", nil, from)

			V2Tex.Horizontal = CreateFrame("Frame", nil, V2Tex)
			V2Tex.Horizontal:SetFrameLevel(from:GetFrameLevel())
			V2Tex.Horizontal:SetHeight(2)
			LUI:ApplyFrameBackdrop(V2Tex.Horizontal, backdrop2)
			LUI:SetFrameBackgroundColor(V2Tex.Horizontal, 0, 0, 0, 1)
			LUI:SetFrameBorderColor(V2Tex.Horizontal, 0.1, 0.1, 0.1, 1)
			V2Tex.Horizontal:Show()

			V2Tex.Vertical = CreateFrame("Frame", nil, V2Tex)
			V2Tex.Vertical:SetFrameLevel(from:GetFrameLevel())
			V2Tex.Vertical:SetWidth(2)
			LUI:ApplyFrameBackdrop(V2Tex.Vertical, backdrop2)
			LUI:SetFrameBackgroundColor(V2Tex.Vertical, 0, 0, 0, 1)
			LUI:SetFrameBorderColor(V2Tex.Vertical, 0.1, 0.1, 0.1, 1)
			V2Tex.Vertical:Show()

			V2Tex.Horizontal2 = CreateFrame("Frame", nil, V2Tex)
			V2Tex.Horizontal2:SetFrameLevel(from:GetFrameLevel())
			V2Tex.Horizontal2:SetHeight(2)
			LUI:ApplyFrameBackdrop(V2Tex.Horizontal2, backdrop2)
			LUI:SetFrameBackgroundColor(V2Tex.Horizontal2, 0, 0, 0, 1)
			LUI:SetFrameBorderColor(V2Tex.Horizontal2, 0.1, 0.1, 0.1, 1)
			V2Tex.Horizontal2:Show()

			V2Tex.Dot = CreateFrame("Frame", nil, V2Tex)
			V2Tex.Dot:SetFrameLevel(from:GetFrameLevel())
			V2Tex.Dot:SetHeight(6)
			V2Tex.Dot:SetWidth(6)
			LUI:ApplyFrameBackdrop(V2Tex.Dot, backdrop2)
			LUI:SetFrameBackgroundColor(V2Tex.Dot, 0, 0, 0, 1)
			LUI:SetFrameBorderColor(V2Tex.Dot, 0.1, 0.1, 0.1, 1)
			V2Tex.Dot:Show()

			-- needed for the options
			from.V2Tex = V2Tex
			if to then
    			to._V2Tex = V2Tex
			end

			V2Tex.from = from
			V2Tex.to = to

			V2Tex.Reposition = Reposition

			module:SecureHook(from, "Show", function() V2Tex:Reposition() end)
		end

		from.V2Tex:Reposition()
	end,
}

------------------------------------------------------------------------
--	Style Func
------------------------------------------------------------------------

local function SetStyle(self, unit, isSingle)
	local runtimeUnit = unit
	local previewStyleUnit = module.previewStyleUnit
	if previewStyleUnit then unit = previewStyleUnit end
	local oufdb

	if unit == "vehicle" then
		oufdb = module.db.profile.player
	elseif unit == unit:match("arena%d") then
		oufdb = module.db.profile.arena
	elseif unit == unit:match("arena%dtarget") then
		oufdb = module.db.profile.arenatarget
	elseif unit == unit:match("arena%dpet") then
		oufdb = module.db.profile.arenapet

	elseif unit == unit:match("boss%d") then
		oufdb = module.db.profile.boss
	elseif unit == unit:match("boss%dtarget") then
		oufdb = module.db.profile.bosstarget
	
	else
		oufdb = module.db.profile[unit]
	end


	-- Keep the complete unit frame above world nameplates, including its backdrop.
	self:SetFrameStrata("MEDIUM")
	self.colors = module.colors
	self:RegisterForClicks("AnyUp")

	self:SetScript("OnEnter", UnitFrame_OnEnter)
	self:SetScript("OnLeave", UnitFrame_OnLeave)

	self.MoveableFrames = ((isSingle and not unit:match("%d")) or unit == "party" or unit == "maintank" or unit == unit:match("%a+1"))

	self.SpellRange = true
	self.BarFade = false

	if isSingle then
		self:SetHeight(oufdb.Height)
		self:SetWidth(oufdb.Width)
	end

	------------------------------------------------------------------------
	--	Bars
	------------------------------------------------------------------------

	module.funcs.Health(self, unit, oufdb)
	module.funcs.Power(self, unit, oufdb)
	module.funcs.FrameBackdrop(self, unit, oufdb)

	if oufdb.HealthPredictionBar then module.funcs.HealthPrediction(self, unit, oufdb) end
	if oufdb.TotalAbsorbBar then module.funcs.TotalAbsorb(self, unit, oufdb) end

	------------------------------------------------------------------------
	--	Texts
	------------------------------------------------------------------------

	-- creating a frame as anchor for icons, texts etc
	self.Overlay = CreateFrame("Frame", nil, self)
	self.Overlay:SetFrameLevel(self:GetFrameLevel() + 8)
	self.Overlay:SetAllPoints(self.Health)

	if unit ~= "raid" then
		module.funcs.Info(self, unit, oufdb)
	else
		module.funcs.RaidInfo(self, unit, oufdb)
	end

	module.funcs.RaidGroupText(self, unit, oufdb)
	module.funcs.HealthValue(self, unit, oufdb)
	module.funcs.HealthPercent(self, unit, oufdb)
	module.funcs.HealthMissing(self, unit, oufdb)
	module.funcs.AbsorbText(self, unit, oufdb)

	module.funcs.PowerValue(self, unit, oufdb)
	module.funcs.PowerPercent(self, unit, oufdb)
	module.funcs.PowerMissing(self, unit, oufdb)

	------------------------------------------------------------------------
	--	Indicators
	------------------------------------------------------------------------

	if oufdb.LeaderIndicator and oufdb.LeaderIndicator.Enable then module.funcs.LeaderIndicator(self, unit, oufdb) end
	if oufdb.RaidMarkerIndicator and oufdb.RaidMarkerIndicator.Enable then module.funcs.RaidTargetIndicator(self, unit, oufdb) end
	if oufdb.GroupRoleIndicator and oufdb.GroupRoleIndicator.Enable then module.funcs.GroupRoleIndicator(self, unit, oufdb) end
	if oufdb.PvPIndicator and oufdb.PvPIndicator.Enable then module.funcs.PvPIndicator(self, unit, oufdb) end
	if oufdb.RestingIndicator and oufdb.RestingIndicator.Enable then module.funcs.RestingIndicator(self, unit, oufdb) end
	if oufdb.CombatIndicator and oufdb.CombatIndicator.Enable then module.funcs.CombatIndicator(self, unit, oufdb) end
	if oufdb.DispelIndicator and oufdb.DispelIndicator.Enable then module.funcs.DispelIndicator(self, runtimeUnit, oufdb) end
	if oufdb.ReadyCheckIndicator and oufdb.ReadyCheckIndicator.Enable then module.funcs.ReadyCheckIndicator(self, unit, oufdb) end
	if module.supportsPetHappiness and unit == "pet" and oufdb.HappinessIndicator.Enable then module.funcs.Happiness(self, unit, oufdb) end

	------------------------------------------------------------------------
	--	Player Specific Items
	------------------------------------------------------------------------

	if unit == "player" then
		
		if LUI.DEATHKNIGHT and oufdb.RunesBar.Enable then
			module.funcs.Runes(self, unit, oufdb)
		end
		if supportsClassPower and oufdb.ClassPowerBar.Enable then
			module.funcs.ClassPower(self, unit, oufdb)
		end
		if module.supportsAdditionalPower and oufdb.AdditionalPowerBar.Enable then
			module.funcs.AdditionalPower(self, unit, oufdb)
		end
		if LUI.SHAMAN and oufdb.TotemsBar.Enable then
			module.funcs.Totems(self, unit, oufdb)
		end
	end
	
		------------------------------------------------------------------------
	--	Other
	------------------------------------------------------------------------
	
	if oufdb.Portrait.Enable then module.funcs.Portrait(self, previewStyleUnit and runtimeUnit or unit, oufdb) end

	if unit == "player" or unit == "pet" then
		if module.db.profile.player.AlternativePowerBar.Enable then module.funcs.AlternativePower(self, unit, oufdb) end
	end

	if oufdb.Aura then
		if oufdb.Aura.Buffs.Enable then
			module.funcs.Buffs(self, previewStyleUnit and runtimeUnit or unit, oufdb)
		elseif self.Buffs then
			if self.Buffs.SetEnabled then self.Buffs:SetEnabled(false) end
			self.Buffs:Hide()
		end
		if oufdb.Aura.Debuffs.Enable then
			module.funcs.Debuffs(self, previewStyleUnit and runtimeUnit or unit, oufdb)
		elseif self.Debuffs then
			if self.Debuffs.SetEnabled then self.Debuffs:SetEnabled(false) end
			self.Debuffs:Hide()
		end
	end

	if oufdb.CombatFeedback then module.funcs.CombatFeedbackText(self, unit, oufdb) end
	if module:UnitSupportsCastbar(unit) and oufdb.Castbar and oufdb.Castbar.General.Enable then
		module.funcs.Castbar(self, unit, oufdb)
	end
	if oufdb.Border.Aggro then module.funcs.AggroGlow(self, unit, oufdb) end

	if unit == "targettarget" and module.db.profile.Settings.ShowV2Textures then
		module.funcs.V2Textures(self, oUF_LUI_target)
	elseif unit == "targettargettarget" and module.db.profile.Settings.ShowV2Textures then
		module.funcs.V2Textures(self, oUF_LUI_targettarget)
	elseif unit == "focustarget" and module.db.profile.Settings.ShowV2Textures then
		module.funcs.V2Textures(self, oUF_LUI_focus)
	elseif unit == "focus" and module.db.profile.Settings.ShowV2Textures then
		module.funcs.V2Textures(self, oUF_LUI_player)
	elseif (unit == unit:match("arena%dtarget") and module.db.profile.Settings.ShowV2ArenaTextures) or (unit == unit:match("boss%dtarget") and module.db.profile.Settings.ShowV2BossTextures) then
		module.funcs.V2Textures(self, _G["oUF_LUI_"..unit:match("%a+%d")])
	elseif unit == "partytarget" and module.db.profile.Settings.ShowV2PartyTextures then
		module.funcs.V2Textures(self, self:GetParent())
	end

	self.Highlight = self.Health:CreateTexture(nil, "OVERLAY")
	self.Highlight:SetAllPoints(self)
	self.Highlight:SetTexture(highlightTex)
	self.Highlight:SetVertexColor(1,1,1,.1)
	self.Highlight:SetBlendMode("ADD")
	self.Highlight:Hide()

	self:RegisterEvent("PLAYER_FLAGS_CHANGED", function(self) self.Health:ForceUpdate() end)
	-- oUF owns world-entry, pet/vehicle changes and each element's events.
	-- A second world-entry refresh or periodic full pet update repeats that work.

		if unit == "raid" or (unit == "party" and oufdb.RangeFade) then
		self.Range = {
			insideAlpha = 1,
			outsideAlpha = 0.5
		}
	end
	self.Health.Override = nil
	self.Power.Override = nil
	self.Health.PostUpdate = PostUpdateHealth
	self.Health.PostUpdateColor = PostUpdateHealthColor
	self.Power.PostUpdate = PostUpdatePower
	self.Power.PostUpdateColor = PostUpdatePowerColor

	self.LUIStyleUnit = unit
	self.__unit = previewStyleUnit and runtimeUnit or unit
	if previewStyleUnit then
		self.LUIPreview = true
		self.LUIPreviewUnit = runtimeUnit
	end

	if oufdb.Enable == false then self:Disable() end

	return self
end

oUF:RegisterStyle("LUI", SetStyle)
