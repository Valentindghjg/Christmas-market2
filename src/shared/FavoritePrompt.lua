--!strict
-- CM2-FAVPROMPT: when to ask the player once per session to favorite the experience. Pure, no
-- Roblox services; no reward is attached.
local FavoritePrompt = {}

local PROMPT_STEP = 2

function FavoritePrompt.shouldPrompt(collectedStep: number, alreadyPrompted: boolean): boolean
	return collectedStep == PROMPT_STEP and not alreadyPrompted
end

return FavoritePrompt
