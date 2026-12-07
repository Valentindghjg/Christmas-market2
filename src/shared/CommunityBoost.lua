--!strict
-- Community boost (CM2-COMMBOOST, docs/plans/CM2-COMMBOOST.md): pure guard, group and pop-up
-- gate checks. The profile field `communityBoostAt` (whole Unix seconds of the claim, nil = not
-- claimed) is the once-per-player guard. The server (CommunityBoostService) checks membership;
-- the client pop-up (CommunityPopup.client.lua) owns the timer and the Roblox calls.
local OfferRotation = require(script.Parent.OfferRotation)

local CommunityBoost = {}

local function isFiniteInteger(value: unknown): boolean
	return type(value) == "number"
		and value == value
		and value ~= math.huge
		and value ~= -math.huge
		and value == math.floor(value)
end

-- True for nil (not claimed) or a whole finite number >= 0.
function CommunityBoost.isGuard(value: unknown): boolean
	if value == nil then
		return true
	end
	return isFiniteInteger(value) and (value :: number) >= 0
end

-- True only when groupId is a whole number > 0 and an entry of `groups` (ipairs) is a table
-- with Id == groupId (the GroupService:GetGroupsAsync result shape).
function CommunityBoost.inGroups(groups: unknown, groupId: number): boolean
	if not isFiniteInteger(groupId) or groupId <= 0 then
		return false
	end
	if type(groups) ~= "table" then
		return false
	end
	for _, entry in ipairs(groups :: { any }) do
		if type(entry) == "table" and entry.Id == groupId then
			return true
		end
	end
	return false
end

export type PopupState = {
	groupId: unknown,
	claimed: boolean,
	shown: boolean,
	playSeconds: number,
	threshold: number,
	companyReady: boolean,
	hasPlot: boolean,
	tutorialStep: unknown,
	modal: string?,
	baseLayer: boolean,
	computerOpen: boolean,
	modeBar: boolean?, -- CM2-HOTFIX3: a mode bar (layout, decor place, stocking, break area) shows
	afterTutorial: boolean?, -- CM2-AUDITFIX1a: forwarded to OfferRotation.gate
	toastOpen: boolean?, -- CM2-AUDITFIX1a: forwarded to OfferRotation.gate
}

-- Why the pop-up does not show, or "Show" (mode bars as the offer pop-up). The first reason in this order wins.
function CommunityBoost.popupGate(s: PopupState): string
	if type(s.groupId) ~= "number" or (s.groupId :: number) <= 0 then
		return "NoGroup"
	end
	if s.claimed then
		return "Claimed"
	end
	if s.shown then
		return "Shown"
	end
	if s.playSeconds < s.threshold then
		return "Waiting"
	end
	return OfferRotation.gate({
		companyReady = s.companyReady,
		hasPlot = s.hasPlot,
		tutorialStep = s.tutorialStep,
		modal = s.modal,
		baseLayer = s.baseLayer,
		computerOpen = s.computerOpen,
		modeBar = s.modeBar == true,
		afterTutorial = s.afterTutorial,
		toastOpen = s.toastOpen,
	})
end

return CommunityBoost
