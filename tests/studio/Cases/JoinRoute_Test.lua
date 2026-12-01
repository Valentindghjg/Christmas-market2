--!strict
-- CM2-SPAWNc: the route after a refused Save.Start in the save panel.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local JoinRoute = require(Shared:WaitForChild("JoinRoute"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local expect = t.expect

	t.test("a start without a held lot goes to the lot picker on NoHold", function()
		expect.equal(JoinRoute.afterStartFailure("NoHold", false, false), "NeedLot")
		expect.equal(JoinRoute.afterStartFailure("InternalError", false, false), "Error")
		expect.equal(JoinRoute.afterStartFailure("SaveInUseElsewhere", false, false), "Teleport")
		expect.equal(JoinRoute.afterStartFailure(nil, false, false), "Error")
	end)

	t.test("a start with a held lot holds it again once", function()
		expect.equal(JoinRoute.afterStartFailure("NoHold", true, false), "Rehold")
		expect.equal(JoinRoute.afterStartFailure("InternalError", true, false), "Rehold")
		expect.equal(JoinRoute.afterStartFailure("NoHold", true, true), "Error")
		expect.equal(JoinRoute.afterStartFailure("PlotTaken", true, false), "Lost")
		expect.equal(JoinRoute.afterStartFailure("SaveInUseElsewhere", true, true), "Teleport")
	end)

	t.test("NoHold has its own readable text", function()
		local key = Localization.saveErrorKey("NoHold")
		expect.equal(key, "saveErrorNoHold")
		expect.truthy(key ~= "saveErrorUnknown")
		expect.truthy(Localization.Strings.en[key])
		expect.truthy(Localization.Strings.de[key])
	end)
end
