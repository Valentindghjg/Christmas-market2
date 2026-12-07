--!strict
-- CM2-AUDITFIX1a: the post-tutorial phase, held toasts and the timing (shared/PostTutorial.lua).
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local PostTutorial = require(Shared:WaitForChild("PostTutorial"))
	local UiTheme = require(Shared:WaitForChild("UiTheme"))
	local expect = t.expect

	t.test("phases", function()
		expect.equal(PostTutorial.phase("Stock", 0, 100), "Tutorial")
		expect.equal(PostTutorial.phase("Done", nil, 100), "Free")
		local expected = {
			{ 0, "Done" },
			{ 4.9, "Done" },
			{ 5, "Goal" },
			{ 10.9, "Goal" },
			{ 11, "Toast" },
			{ 16.9, "Toast" },
			{ 17, "Free" },
		}
		for _, step in { "Done", "Skipped" } do
			for _, case in expected do
				expect.equal(PostTutorial.phase(step, 100, 100 + (case[1] :: number)), case[2])
			end
		end
		expect.equal(PostTutorial.phase("Skipped", nil, 100), "Free")
	end)

	t.test("holds", function()
		for _, phase in { "Tutorial", "Done", "Goal" } :: { PostTutorial.Phase } do
			expect.truthy(PostTutorial.holds("starterBoostToast", phase))
			expect.falsy(PostTutorial.holds("welcomeGiftToast", phase))
		end
		for _, phase in { "Toast", "Free" } :: { PostTutorial.Phase } do
			expect.falsy(PostTutorial.holds("starterBoostToast", phase))
			expect.falsy(PostTutorial.holds("welcomeGiftToast", phase))
		end
	end)

	t.test("timing matches the bar", function()
		expect.equal(PostTutorial.Timing.goalAt, UiTheme.TutorialBar.doneSeconds)
	end)
end
