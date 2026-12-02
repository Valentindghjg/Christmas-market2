--!strict
-- Save milestones for the onboarding funnel (CM2-ONB1, docs/plans/CM2-ONB1.md): a mixin that
-- CompanyStateService installs. _withSession captures a mark before a section runs and diffs it
-- afterwards; "Sold" (a sale) and "Ordered" (a supplier order) go to the handler. CM2-ONB3B adds the
-- save's first sale with the cash the section gained. No state change.
local CompanyMilestones = {}

-- The comparable part of a state: the sales count, the cash and the newest history entry.
function CompanyMilestones.mark(state: any): { sales: number, cash: number, last: any? }
	local sales = state.sales
	local cash = state.cash
	local history = state.history
	local last = if type(history) == "table" then history[#history] else nil
	return {
		sales = if type(sales) == "number" then sales else 0,
		cash = if type(cash) == "number" then cash else 0,
		last = if type(last) == "table" then last else nil,
	}
end

-- The milestones reached since `before`, "Sold" first.
function CompanyMilestones.diff(before: { sales: number, cash: number, last: any? }, state: any): { string }
	local names: { string } = {}
	local sales = state.sales
	if type(sales) == "number" and sales > before.sales then
		table.insert(names, "Sold")
	end
	local history = state.history
	if type(history) == "table" then
		for index = #history, 1, -1 do
			local entry = history[index]
			if rawequal(entry, before.last) then
				break
			end
			if type(entry) == "table" and entry.kind == "OrderPlaced" then
				table.insert(names, "Ordered")
				break
			end
		end
	end
	return names
end

-- The cash gained in a section that made the save's first sale (sales 0 -> positive), else nil.
function CompanyMilestones.firstSale(before: { sales: number, cash: number, last: any? }, state: any): number?
	local sales = state.sales
	if before.sales ~= 0 or type(sales) ~= "number" or sales <= 0 then
		return nil
	end
	local cashNow = if type(state.cash) == "number" then state.cash else 0
	return math.max(0, math.floor(cashNow - before.cash))
end

function CompanyMilestones.install(CompanyStateService)
	function CompanyStateService:setMilestoneHandler(handler: (companyId: string, milestone: string) -> ())
		self._milestoneChanged = handler
	end

	function CompanyStateService:setFirstSaleHandler(handler: (companyId: string, amount: number) -> ())
		self._firstSaleChanged = handler
	end

	-- _withSession: notifies the milestones the section reached since `before`, and the first sale.
	function CompanyStateService:_syncMilestones(
		companyId: string,
		session,
		before: { sales: number, cash: number, last: any? }
	)
		if self._sessions[companyId] ~= session then
			return
		end
		local handler = self._milestoneChanged
		if handler ~= nil then
			for _, name in CompanyMilestones.diff(before, session.state) do
				local ok, err = pcall(handler, companyId, name)
				if not ok then
					warn(
						string.format("[ChristmasMarket2] milestone notify failed for %s: %s", companyId, tostring(err))
					)
				end
			end
		end
		local firstSaleHandler = self._firstSaleChanged
		if firstSaleHandler ~= nil then
			local amount = CompanyMilestones.firstSale(before, session.state)
			if amount ~= nil then
				local ok, err = pcall(firstSaleHandler, companyId, amount)
				if not ok then
					warn(
						string.format(
							"[ChristmasMarket2] first sale notify failed for %s: %s",
							companyId,
							tostring(err)
						)
					)
				end
			end
		end
	end
end

return CompanyMilestones
