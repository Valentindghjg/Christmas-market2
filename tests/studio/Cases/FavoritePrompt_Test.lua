--!strict
-- CM2-FAVPROMPT: the favorite prompt fires for goal 2 only, once per session.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local FavoritePrompt = require(Shared:WaitForChild("FavoritePrompt"))
	local expect = t.expect

	t.test("only step 2 prompts", function()
		expect.equal(FavoritePrompt.shouldPrompt(1, false), false)
		expect.equal(FavoritePrompt.shouldPrompt(2, false), true)
		expect.equal(FavoritePrompt.shouldPrompt(3, false), false)
	end)

	t.test("not twice", function()
		expect.equal(FavoritePrompt.shouldPrompt(2, true), false)
	end)
end
