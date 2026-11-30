--!strict
-- CM2-KID1: the nearest free lot after the auto-claim countdown.
return function(t)
	local LotChoice = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("LotChoice"))
	local expect = t.expect

	local function distances(map: { [string]: number })
		return function(plotId: string): number?
			return map[plotId]
		end
	end

	t.test("picks the nearest free plot", function()
		local plots = {
			{ plotId = "Plot_01", number = 1, free = true },
			{ plotId = "Plot_02", number = 2, free = false },
			{ plotId = "Plot_03", number = 3, free = true },
		}
		local chosen = LotChoice.nearest(plots, distances({ Plot_01 = 50, Plot_02 = 5, Plot_03 = 20 }))
		expect.equal(chosen, "Plot_03")
	end)

	t.test("breaks a tie by the lower number", function()
		local plots = {
			{ plotId = "Plot_04", number = 4, free = true },
			{ plotId = "Plot_02", number = 2, free = true },
		}
		local chosen = LotChoice.nearest(plots, distances({ Plot_04 = 10, Plot_02 = 10 }))
		expect.equal(chosen, "Plot_02")
	end)

	t.test("returns nil when no plot is free", function()
		local plots = {
			{ plotId = "Plot_01", number = 1, free = false },
			{ plotId = "Plot_02", number = 2, free = false },
		}
		expect.equal(LotChoice.nearest(plots, distances({ Plot_01 = 1, Plot_02 = 2 })), nil)
	end)

	t.test("skips plots without a distance", function()
		local plots = {
			{ plotId = "Plot_01", number = 1, free = true },
			{ plotId = "Plot_02", number = 2, free = true },
		}
		expect.equal(LotChoice.nearest(plots, distances({ Plot_02 = 40 })), "Plot_02")
	end)
end
