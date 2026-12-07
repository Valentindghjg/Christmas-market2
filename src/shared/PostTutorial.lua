--!strict
-- One pop-up at a time after the tutorial (CM2-AUDITFIX1a, docs/plans/CM2-AUDITFIX1a.md; audit
-- AU-08). Pure phase math: the client (UiKit) records when the tutorial reached Done or Skipped and
-- asks for the phase; the goal card, held toasts and the pop-ups wait for their phase.
local PostTutorial = {}

export type Phase = "Tutorial" | "Done" | "Goal" | "Toast" | "Free"

-- Seconds after Done (PROVISIONAL): the completion text until goalAt (equals
-- UiTheme.TutorialBar.doneSeconds), the goal card until toastAt, held toasts until freeAt, then
-- daily rewards, offers and the community pop-up.
PostTutorial.Timing = table.freeze({ goalAt = 5, toastAt = 11, freeAt = 17 })

-- Toast keys that wait for the "Toast" phase.
PostTutorial.HeldToasts = table.freeze({ starterBoostToast = true }) :: { [string]: boolean }

function PostTutorial.phase(step: unknown, doneAt: number?, now: number): Phase
	if step ~= "Done" and step ~= "Skipped" then
		return "Tutorial"
	end
	if doneAt == nil then
		return "Free"
	end
	local t = now - doneAt
	local timing = PostTutorial.Timing
	if t < timing.goalAt then
		return "Done"
	end
	if t < timing.toastAt then
		return "Goal"
	end
	if t < timing.freeAt then
		return "Toast"
	end
	return "Free"
end

function PostTutorial.toastAllowed(phase: Phase): boolean
	return phase == "Toast" or phase == "Free"
end

function PostTutorial.popupAllowed(phase: Phase): boolean
	return phase == "Free"
end

function PostTutorial.holds(key: string, phase: Phase): boolean
	return PostTutorial.HeldToasts[key] == true and not PostTutorial.toastAllowed(phase)
end

return PostTutorial
