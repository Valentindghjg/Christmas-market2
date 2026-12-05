-- Winter market texts (CM2-SEASON2-a, docs/plans/CM2-SEASON2-a.md): in Winter no en text outside
-- the allowlist names trees or Christmas; overrides keep their format; Christmas and German stay.
return function(t)
	local Shared = game:GetService("ReplicatedStorage").Shared
	local Localization = require(Shared.Localization)
	local LocalizationWinter = require(Shared.LocalizationWinter)
	local MarketSeason = require(Shared.MarketSeason)
	local expect = t.expect

	-- Every case leaves the module season cleared, also on failure.
	local function test(name: string, fn: () -> ())
		t.test(name, function()
			local ok, err = pcall(fn)
			MarketSeason.setCurrent(nil)
			if not ok then
				error(err, 0)
			end
		end)
	end

	local function allowlisted(key: string): boolean
		for _, prefix in LocalizationWinter.Allowlist do
			if string.sub(key, 1, #prefix) == prefix then
				return true
			end
		end
		return false
	end

	local function specifiers(text: string): string
		local list = {}
		for spec in string.gmatch(text, "%%[%-%d%.]*[%a%%]") do
			table.insert(list, spec)
		end
		return table.concat(list, " ")
	end

	local function wordCount(text: string): number
		local count = 0
		for _ in string.gmatch(text, "%S+") do
			count += 1
		end
		return count
	end

	test("no tree or Christmas text in Winter", function()
		MarketSeason.setCurrent("Winter")
		for key in pairs(Localization.Strings.en) do
			if not allowlisted(key) then
				local text = string.lower(Localization.get("en", key))
				expect.equal(string.find(text, "tree", 1, true) == nil and key or text, key)
				expect.equal(string.find(text, "christmas", 1, true) == nil and key or text, key)
			end
		end
	end)

	test("overrides keep format specifiers", function()
		for key, text in pairs(LocalizationWinter.en) do
			local base = Localization.Strings.en[key]
			expect.equal(type(base) == "string" and key or "missing " .. key, key)
			expect.equal(key .. " " .. specifiers(text), key .. " " .. specifiers(base))
		end
	end)

	test("fixed winter texts", function()
		MarketSeason.setCurrent("Winter")
		expect.equal(Localization.get("en", "supplier"), "Winter Supplier")
		expect.equal(Localization.get("en", "promptNet"), "Wrap it!")
		expect.equal(Localization.get("en", "landNetTitle"), "Wrapping Machine")
		expect.equal(Localization.get("en", "lotSignDefault"), "Winter Market")
		expect.equal(Localization.get("en", "mapWelcome"), "Winter Market Village")
		expect.equal(Localization.get("en", "goodLabel"), "%s · %s · $%d")
	end)

	test("Christmas and German unchanged", function()
		expect.equal(Localization.get("en", "supplier"), "Tree Supplier")
		expect.equal(Localization.get("en", "landNetTitle"), Localization.Strings.en.landNetTitle)
		MarketSeason.setCurrent("Winter")
		expect.equal(Localization.get("de", "supplier"), Localization.Strings.de.supplier)
		for key, text in pairs(LocalizationWinter.NewKeys.de) do
			expect.equal(Localization.Strings.de[key], text)
		end
	end)

	test("overrides are whole texts", function()
		for key, text in pairs(LocalizationWinter.en) do
			expect.equal(text ~= "" and key or "empty " .. key, key)
			expect.equal(string.match(text, "^%s") == nil and string.match(text, "%s$") == nil and key or text, key)
			local base = Localization.Strings.en[key]
			expect.equal(wordCount(text) <= wordCount(base) + 1 and key or text, key)
		end
	end)
end
