-- Position handling for Blizzard frames that are not exposed by Edit Mode.

---@class LUIAddon
local LUI = select(2, ...)

---@class LUI.UIElements
local module = LUI:GetModule("UI Elements")

local InCombatLockdown = _G.InCombatLockdown
local originalPoints = {}
local settingPosition = false
local pendingRestore = false

local managedFrames = {
	QueueEye = {
		frame = "QueueStatusButton",
		editModeSystem = LUI.IsRetail and "GroupFinder" or nil,
		point = "TOPRIGHT",
		relativePoint = "TOPRIGHT",
	},
	ZoneObjectives = {
		frame = "UIWidgetTopCenterContainerFrame",
		point = "TOP",
		relativePoint = "TOP",
	},
	CaptureBar = {
		frame = "UIWidgetBelowMinimapContainerFrame",
		point = "TOPRIGHT",
		relativePoint = "TOPRIGHT",
	},
	GroupLoot = {
		frame = "GroupLootContainer",
		point = "BOTTOM",
		relativePoint = "BOTTOM",
	},
	TicketStatus = {
		frame = "TicketStatusFrame",
		point = "TOPRIGHT",
		relativePoint = "TOPRIGHT",
	},
}

local combatFrame = CreateFrame("Frame")
combatFrame:SetScript("OnEvent", function(self)
	self:UnregisterEvent("PLAYER_REGEN_ENABLED")
	if pendingRestore or not module:IsEnabled() then
		pendingRestore = false
		module:RestoreManagedFrames()
	else
		module:Refresh()
	end
end)

local function QueueAfterCombat(restore)
	pendingRestore = restore == true
	combatFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
end

local function CapturePoints(frame)
	local points = {}
	for index = 1, frame:GetNumPoints() do
		points[index] = {frame:GetPoint(index)}
	end
	return points
end

local function RestorePoints(frame, points)
	frame:ClearAllPoints()
	for _, point in ipairs(points or {}) do
		frame:SetPoint(unpack(point))
	end
end

local function GetFrame(key)
	local definition = managedFrames[key]
	return definition and _G[definition.frame]
end

local function CanPosition(frame)
	if not frame or (issecretvalue and issecretvalue(frame)) then return false end
	for _, name in ipairs({"IsForbidden", "HasAnySecretAspect", "HasAnyForbiddenAspects", "HasAccessConstraints"}) do
		local ok, restricted = pcall(function()
			if frame[name] then return frame[name](frame) end
			return false
		end)
		if not ok or (issecretvalue and issecretvalue(restricted)) or restricted ~= false then return false end
	end
	return true
end

function module:IsElementManagedByEditMode(key)
	local definition = managedFrames[key]
	if not definition or not definition.editModeSystem then return false end

	-- The enum can exist before the frame registers with Edit Mode.
	local systems = Enum and Enum.EditModeSystem
	local system = systems and systems[definition.editModeSystem]
	local frame = GetFrame(key)
	return system ~= nil and frame ~= nil and frame.system == system
end

local eyePositionPending = false
function module:QueueEyePosition()
	if eyePositionPending then return end
	eyePositionPending = true
	C_Timer.After(0, function()
		eyePositionPending = false
		if not module:IsEnabled() then return end
		if InCombatLockdown() then QueueAfterCombat(false); return end
		module:PositionManagedFrame("QueueEye")
	end)
end

function module:RestoreManagedFrame(key)
	if module:IsElementManagedByEditMode(key) then
		originalPoints[key] = nil
		return
	end
	local frame = GetFrame(key)
	local points = originalPoints[key]
	if not frame or not points then return end
	if not CanPosition(frame) then return end

	settingPosition = true
	RestorePoints(frame, points)
	settingPosition = false
	originalPoints[key] = nil
end

function module:RestoreManagedFrames()
	if InCombatLockdown() then
		QueueAfterCombat(true)
		return
	end
	for key in pairs(managedFrames) do
		module:RestoreManagedFrame(key)
	end
end

function module:PositionManagedFrame(key)
	local definition = managedFrames[key]
	local config = definition and module.db.profile[key]
	local frame = GetFrame(key)
	if not definition or not config or not frame then return end
	if module:IsElementManagedByEditMode(key) then
		originalPoints[key] = nil
		return
	end
	if InCombatLockdown() then QueueAfterCombat(false); return end
	if not CanPosition(frame) then return end

	if key == "QueueEye" then
		if config.ManagePosition and not module:IsHooked(frame, "SetPoint") then
			module:SecureHook(frame, "SetPoint", function()
				if settingPosition or not module:IsEnabled() or not module.db.profile.QueueEye.ManagePosition then return end
				if module:IsElementManagedByEditMode(key) then return end
				-- Let the native layout finish. Keep its latest anchor for restore;
				-- do not run a full UI Elements/style refresh from this callback.
				if not InCombatLockdown() and CanPosition(frame) then originalPoints.QueueEye = CapturePoints(frame) end
				module:QueueEyePosition()
			end)
		end
	elseif config.ManagePosition and not module:IsHooked(frame, "SetPoint") then
		module:SecureHook(frame, "SetPoint", function()
			-- A native layout change only affects this managed frame. Avoid
			-- repositioning every other frame and preview from this callback.
			if not settingPosition and module:IsEnabled() and module.db.profile[key].ManagePosition then
				module:PositionManagedFrame(key)
			end
		end)
	end

	if not config.ManagePosition then
		module:RestoreManagedFrame(key)
		return
	end

	originalPoints[key] = originalPoints[key] or CapturePoints(frame)
	settingPosition = true
	frame:ClearAllPoints()
	frame:SetPoint(definition.point, UIParent, definition.relativePoint, config.X, config.Y)
	settingPosition = false
end

function module:Refresh()
	module:RefreshDarkButtons()
	if InCombatLockdown() then
		QueueAfterCombat(false)
		return
	end
	for key in pairs(managedFrames) do
		module:PositionManagedFrame(key)
	end
	module:PositionPreviews()
end

function module:PositionPreview(key)
	local preview = module.previews and module.previews[key]
	local definition = managedFrames[key]
	local config = definition and module.db.profile[key]
	if not preview or not config then return end
	if module:IsElementManagedByEditMode(key) then
		preview:Hide()
		return
	end
	preview:ClearAllPoints()
	preview:SetPoint(definition.point, UIParent, definition.relativePoint, config.X, config.Y)
end

function module:PositionPreviews()
	for key, preview in pairs(module.previews or {}) do
		if preview:IsShown() then module:PositionPreview(key) end
	end
end

function module:CreatePreview(key, labelText)
	module.previews = module.previews or {}
	if module.previews[key] then return module.previews[key] end

	local preview = CreateFrame("Frame", "LUI"..key.."Preview", UIParent)
	preview:SetSize(260, 48)
	if key == "QueueEye" then preview:SetSize(80, 48) end
	preview:SetFrameStrata("DIALOG")
	LUI:ApplyFrameBackdrop(preview, {
		bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
		edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
		edgeSize = 14,
		insets = {left = 3, right = 3, top = 3, bottom = 3},
	})
	LUI:SetFrameBackgroundColor(preview, 0, 0, 0, 0.8)
	LUI:SetFrameBorderColor(preview, 1, 0.82, 0, 1)
	local label = preview:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	label:SetPoint("CENTER")
	label:SetText(labelText)
	preview:Hide()
	module.previews[key] = preview
	return preview
end

function module:TogglePreview(key, labelText)
	if module:IsElementManagedByEditMode(key) then return end
	local preview = module:CreatePreview(key, labelText)
	if preview:IsShown() then
		preview:Hide()
	else
		module:PositionPreview(key)
		preview:Show()
	end
end

function module:HidePreviews()
	for _, preview in pairs(module.previews or {}) do preview:Hide() end
end
