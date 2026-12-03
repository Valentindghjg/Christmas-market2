--!strict
return function(t)
	local Protocol = require(game:GetService("ReplicatedStorage").Shared.Protocol)
	local expect = t.expect

	local function validate(action: string, payload)
		return Protocol.validateRequest({ version = 1, requestId = "progress_1234", action = action, payload = payload })
	end

	-- CM2-G9a: a lot expansion names its target level.
	t.test("accepts a lot expansion with its target level", function()
		expect.truthy(validate(Protocol.Actions.ProgressionBuyLotExpansion, { level = 1 }))
		local ok, reason = validate(Protocol.Actions.ProgressionBuyLotExpansion, {})
		expect.falsy(ok)
		expect.equal(reason, "UnexpectedField")
	end)

	t.test("only accepts configured HQ ids", function()
		local ok, reason = validate(Protocol.Actions.ProgressionBuyHQ, { level = 5 })
		expect.falsy(ok)
		expect.equal(reason, "InvalidHQ")
		expect.falsy(validate(Protocol.Actions.ProgressionBuyHQ, { hqId = "FreeMoney" }))
		expect.truthy(validate(Protocol.Actions.ProgressionBuyHQ, { level = 2 }))
	end)

	t.test("accepts only target payloads", function()
		expect.truthy(validate(Protocol.Actions.ProgressionBuyParking, { tier = 2 }))
		local tierOk, tierReason = validate(Protocol.Actions.ProgressionBuyParking, { tier = 1 })
		expect.falsy(tierOk)
		expect.equal(tierReason, "InvalidTier")
		local levelOk, levelReason = validate(Protocol.Actions.ProgressionBuyLotExpansion, { level = 7 })
		expect.falsy(levelOk)
		expect.equal(levelReason, "InvalidLevel")
		local extraOk, extraReason = validate(Protocol.Actions.ProgressionBuyLotExpansion, { level = 1, extra = 1 })
		expect.falsy(extraOk)
		expect.equal(extraReason, "UnexpectedField")
	end)

	-- CM2-NET4: the electric netting machine has one level; Order.Drop is validated like Order.Carry.
	t.test("electric payloads", function()
		local buy = Protocol.Actions.ProgressionBuyElectricNetter
		expect.equal(buy, "Progression.BuyElectricNetter")
		expect.truthy(validate(buy, { level = 1 }))
		local highOk, highReason = validate(buy, { level = 2 })
		expect.falsy(highOk)
		expect.equal(highReason, "InvalidLevel")
		local extraOk, extraReason = validate(buy, { level = 1, cash = 0 })
		expect.falsy(extraOk)
		expect.equal(extraReason, "UnexpectedField")
		local drop = Protocol.Actions.OrderDrop
		expect.equal(drop, "Order.Drop")
		expect.truthy(validate(drop, { orderNumber = 3 }))
		local _, dropExtra = validate(drop, { orderNumber = 3, slot = 1 })
		expect.equal(dropExtra, "UnexpectedField")
		local _, fractional = validate(drop, { orderNumber = 1.5 })
		expect.equal(fractional, "InvalidOrderNumber")
		local _, carryExtra = validate(Protocol.Actions.OrderCarry, { orderNumber = 3, slot = 1 })
		expect.equal(dropExtra, carryExtra)
	end)
end
