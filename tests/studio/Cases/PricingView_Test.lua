--!strict
-- CM2-G7: the Pricing tab's pure text and step helpers.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local Localization = require(Shared:WaitForChild("Localization"))
	local PricingView = require(Shared:WaitForChild("PricingView"))
	local PricingService = require(game:GetService("ServerScriptService").Server.Services.PricingService)
	local expect = t.expect

	local function en(key: string, ...: any): string
		return Localization.format("en", key, ...)
	end

	t.test("shows the server values on the card", function()
		local state = BusinessState.new("personal:42", 42)
		state.mediumPrices.DouglasFir = 146
		local entry = PricingService.summary(state).species[1]
		expect.equal(entry.speciesId, "DouglasFir")
		local card = PricingView.card(entry, en)
		expect.truthy(card)
		expect.equal(card.name, "Douglas Fir")
		expect.equal(card.price, "$146")
		expect.equal(card.sentiment, "Fair price. Most shoppers pay it gladly.")
		expect.equal(card.wholesaleTypical, "Wholesale medium: $28. Typical price: $140.")
		expect.equal(card.margin, "Your margin on a medium tree is $118 (81%).")
		expect.equal(card.sizes, "Small $117 (profit $96), medium $146 (profit $118), large $190 (profit $149).")
		expect.equal(PricingView.card({ speciesId = "DouglasFir" }, en), nil)
	end)

	t.test("clamps step targets into the server bounds", function()
		expect.equal(PricingView.stepTarget(146, 5, 70, 350), 151)
		expect.equal(PricingView.stepTarget(146, -1, 70, 350), 145)
		expect.equal(PricingView.stepTarget(72, -5, 70, 350), 70)
		expect.equal(PricingView.stepTarget(348, 5, 70, 350), 350)
		expect.equal(PricingView.stepTarget(50, 1, 80, 400), 80)
	end)

	t.test("words the auto switch, the rule and errors", function()
		expect.equal(PricingView.autoText(true, en), "Automatic pricing is on.")
		expect.equal(PricingView.autoText(false, en), "Automatic pricing is off.")
		expect.equal(PricingView.autoText(nil, en), "Automatic pricing is off.")
		expect.equal(PricingView.ruleText(en), "Medium price per tree. Small 80%, large 130%.")
		expect.equal(PricingView.errorText("InvalidPrice", en), "That price is outside the allowed range.")
		expect.equal(PricingView.errorText("RateLimited", en), "Too many requests. Please wait.")
	end)

	t.test("sends today's pricing requests through a fake remote (CM2-LMSTYLE-a)", function()
		local calls = {}
		local function fake(action: string, payload: { [string]: any }): any
			table.insert(calls, { action = action, payload = payload })
			return { ok = true }
		end
		local response = PricingView.requestSetPrice(fake, "DouglasFir", 45)
		expect.equal(response.ok, true)
		expect.equal(calls[1].action, "Pricing.SetMediumPrice")
		expect.equal(calls[1].payload.speciesId, "DouglasFir")
		expect.equal(calls[1].payload.mediumPrice, 45)
		local fields = 0
		for _ in pairs(calls[1].payload) do
			fields += 1
		end
		expect.equal(fields, 2)
		for index, automatic in ipairs({ false, "nil", true }) do
			PricingView.requestAuto(fake, if automatic == "nil" then nil else automatic)
			local call = calls[1 + index]
			expect.equal(call.action, "Pricing.SetAuto")
			expect.equal(call.payload.enabled, automatic ~= true)
			local count = 0
			for _ in pairs(call.payload) do
				count += 1
			end
			expect.equal(count, 1)
		end
		expect.equal(#calls, 4)
	end)
end
