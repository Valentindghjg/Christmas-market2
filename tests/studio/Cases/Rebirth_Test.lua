--!strict
-- CM2-REBIRTH: the rebirth record (schema 33): multiplier, validation, paid-cash backfill and
-- notes, the Land card view and the panel's done key.
return function(t)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local BusinessState = require(Shared:WaitForChild("BusinessState"))
	local GameConfig = require(Shared:WaitForChild("GameConfig"))
	local Rebirth = require(Shared:WaitForChild("Rebirth"))
	local expect = t.expect

	local MAX_PAID = GameConfig.Rebirth.MaxPaidCash

	t.test("multiplier per count and cap", function()
		expect.equal(Rebirth.multiplierFor(0), 1)
		expect.equal(Rebirth.multiplierFor(1), 1.5)
		expect.equal(Rebirth.multiplierFor(2), 2)
		expect.equal(Rebirth.multiplierFor(10), 6)
		expect.equal(Rebirth.multiplier({ rebirth = { count = 3, paidCash = 0 } }), 2.5)
		expect.equal(Rebirth.multiplier({}), 1)
		expect.equal(Rebirth.format(1.5), "1.5")
		expect.equal(Rebirth.format(2), "2")
	end)

	t.test("isValid", function()
		expect.truthy(Rebirth.isValid({ count = 0, paidCash = 0 }))
		expect.truthy(Rebirth.isValid({ count = 10, paidCash = MAX_PAID }))
		-- A8: a newer build's record stays valid.
		expect.truthy(Rebirth.isValid({ count = 11, paidCash = 0 }))
		expect.truthy(Rebirth.isValid({ count = 0, paidCash = MAX_PAID + 1 }))
		expect.truthy(Rebirth.isValid({ count = 0, paidCash = 0, extra = true }))
		expect.truthy(Rebirth.isValid({ count = Rebirth.STORED_MAX_COUNT, paidCash = 0 }))
		expect.falsy(Rebirth.isValid({ count = 1001, paidCash = 0 }))
		expect.falsy(Rebirth.isValid({ count = -1, paidCash = 0 }))
		expect.falsy(Rebirth.isValid({ count = 1.5, paidCash = 0 }))
		expect.falsy(Rebirth.isValid({ count = 0 / 0, paidCash = 0 }))
		expect.falsy(Rebirth.isValid({ count = 0, paidCash = -1 }))
		expect.falsy(Rebirth.isValid({ count = 0, paidCash = 0 / 0 }))
		expect.falsy(Rebirth.isValid({ count = 0 }))
		expect.falsy(Rebirth.isValid({ paidCash = 0 }))
		expect.falsy(Rebirth.isValid(nil))
	end)

	t.test("newer build record", function()
		local record = { count = 15, paidCash = 5, future = { a = 1 } }
		expect.truthy(Rebirth.isValid(record))
		local state = BusinessState.new("save:rb", 42)
		state.progression.hqLevel = 4
		state.rebirth = record
		expect.equal(Rebirth.multiplier(state), 6)
		local view = Rebirth.view(state, true)
		expect.equal(view.count, 10)
		expect.equal(view.reason, "Max")
		expect.equal(view.eligible, false)
		expect.equal(view.nextMultiplier, nil)
		record.paidCash = 2e9
		Rebirth.notePaidCash(state, 100)
		expect.equal(record.paidCash, 2e9)
		expect.equal(record.future.a, 1)
	end)

	t.test("backfill paid cash", function()
		expect.equal(
			Rebirth.backfillPaidCash({ owned = { CashPinecone = 2, StarterPack = 1, BoostCashX2 = 5 } }),
			22400
		)
		-- Bad counts are ignored.
		expect.equal(
			Rebirth.backfillPaidCash({ owned = { CashPinecone = 1.5, StarterPack = -1, CashSleigh = "2" } }),
			0
		)
		expect.equal(Rebirth.backfillPaidCash({ owned = { CashPinecone = 0 / 0, CashSleigh = 1 } }), 5000)
		expect.equal(Rebirth.backfillPaidCash({ owned = { CashMountain = 1e9 } }), MAX_PAID)
		expect.equal(Rebirth.backfillPaidCash(nil), 0)
		expect.equal(Rebirth.backfillPaidCash("x"), 0)
		expect.equal(Rebirth.backfillPaidCash({}), 0)
	end)

	t.test("notePaidCash caps", function()
		local state: any = { rebirth = { count = 0, paidCash = 0 } }
		Rebirth.notePaidCash(state, 1200)
		expect.equal(state.rebirth.paidCash, 1200)
		Rebirth.notePaidCash(state, 0)
		Rebirth.notePaidCash(state, -50)
		Rebirth.notePaidCash(state, 0 / 0)
		expect.equal(state.rebirth.paidCash, 1200)
		state.rebirth.paidCash = MAX_PAID - 100
		Rebirth.notePaidCash(state, 5000)
		expect.equal(state.rebirth.paidCash, MAX_PAID)
		-- A missing record is ignored.
		local bare: any = {}
		Rebirth.notePaidCash(bare, 1200)
		expect.equal(bare.rebirth, nil)
	end)

	t.test("view", function()
		local state = BusinessState.new("save:rb", 42)
		state.progression.hqLevel = 3
		local locked = Rebirth.view(state, true)
		expect.equal(locked.reason, "HqLocked")
		expect.equal(locked.eligible, false)
		expect.equal(locked.count, 0)
		expect.equal(locked.max, 10)
		expect.equal(locked.multiplier, 1)
		expect.equal(locked.nextMultiplier, 1.5)
		expect.equal(locked.requiredHqLevel, 4)
		state.progression.hqLevel = 4
		local open = Rebirth.view(state, true)
		expect.equal(open.reason, nil)
		expect.equal(open.eligible, true)
		local member = Rebirth.view(state, false)
		expect.equal(member.reason, "OwnerOnly")
		expect.equal(member.eligible, false)
		state.rebirth.count = 10
		local top = Rebirth.view(state, false)
		expect.equal(top.reason, "Max")
		expect.equal(top.eligible, false)
		expect.equal(top.multiplier, 6)
		expect.equal(top.nextMultiplier, nil)
	end)

	t.test("done key", function()
		expect.equal(Rebirth.doneKey({ reloaded = true }), "rebirthDoneToast")
		expect.equal(Rebirth.doneKey({}), "rebirthDoneToast")
		expect.equal(Rebirth.doneKey(nil), "rebirthDoneToast")
		expect.equal(Rebirth.doneKey({ reloaded = false }), "rebirthReloadFailed")
	end)
end
