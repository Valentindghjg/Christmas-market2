--!strict
-- CM2-HOTFIX1-A: the pure helpers of the target-car marker.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local DeliverTarget = require(Shared:WaitForChild("DeliverTarget"))
	local expect = t.expect

	t.test("orderOf, pulse, bounce", function()
		expect.equal(DeliverTarget.orderOf(3), 3)
		local invalid: { any } = { 0, -1, 2.5, "3" }
		for _, value in invalid do
			expect.equal(DeliverTarget.orderOf(value), nil)
		end
		expect.equal(DeliverTarget.orderOf(nil), nil)
		for step = 0, 200 do
			local time = step * 0.037
			local pulse = DeliverTarget.pulse(time)
			expect.truthy(pulse >= 0.3 and pulse <= 0.8)
			local bounce = DeliverTarget.bounce(time)
			expect.truthy(bounce >= -0.6 and bounce <= 0.6)
		end
		-- Amendment 1: the target label's width.
		expect.truthy(DeliverTarget.labelWidth("#12 · Deliver here!", 21, 130) >= 19 * 21 * 0.6)
		local german = DeliverTarget.labelWidth("#12 · Hier abliefern!", 21, 130)
		expect.truthy(german >= 21 * 21 * 0.6 and german <= 300)
		expect.equal(DeliverTarget.labelWidth("#1", 21, 130), 169)
		expect.equal(DeliverTarget.labelWidth(string.rep("x", 40), 21, 130), 300)
	end)

	-- Amendment 2: a weak store lost entries in a GC cycle, so a dimmed label stayed dimmed (H7).
	t.test("originals survive GC and restoreAll restores every label", function()
		local store = DeliverTarget.newOriginals()
		expect.equal(getmetatable(store), nil)
		store[{}] = { textTransparency = 0 }
		pcall(collectgarbage, "collect")
		local count = 0
		for _ in pairs(store) do
			count += 1
		end
		expect.equal(count, 1)

		local labels = DeliverTarget.newOriginals()
		local a = { TextTransparency = 0.55 }
		local b = { TextTransparency = 0.55 }
		labels[a] = { textTransparency = 0 }
		labels[b] = { textTransparency = 0 }
		local restored = DeliverTarget.restoreAll(labels, function(label: any, original: any)
			label.TextTransparency = original.textTransparency
		end)
		expect.equal(restored, 2)
		expect.equal(a.TextTransparency, 0)
		expect.equal(b.TextTransparency, 0)
		expect.equal(next(labels), nil)
	end)

	-- Amendment 3: a skinned car label shows its text in KitText; dim and restore reach it.
	t.test("skinned label restores KitText", function()
		local kit = {
			TextTransparency = 0,
			IsA = function(_: any, className: string): boolean
				return className == "TextLabel"
			end,
		}
		local skinned = {
			TextTransparency = 1,
			FindFirstChild = function(_: any, name: string): any
				return if name == "KitText" then kit else nil
			end,
		}
		local plain = {
			TextTransparency = 0,
			FindFirstChild = function(): any
				return nil
			end,
		}
		expect.equal(DeliverTarget.textTransparency(skinned), 0)
		expect.equal(DeliverTarget.textTransparency(plain), 0)
		local store: { [any]: any } = {
			[skinned] = { textTransparency = DeliverTarget.textTransparency(skinned) },
			[plain] = { textTransparency = DeliverTarget.textTransparency(plain) },
		}
		DeliverTarget.setTextTransparency(skinned, 0.55)
		DeliverTarget.setTextTransparency(plain, 0.55)
		expect.equal(kit.TextTransparency, 0.55)
		local restored = DeliverTarget.restoreAll(store, function(label: any, original: any)
			DeliverTarget.setTextTransparency(label, original.textTransparency)
		end)
		expect.equal(restored, 2)
		expect.equal(kit.TextTransparency, 0)
		expect.equal(plain.TextTransparency, 0)
	end)
end
