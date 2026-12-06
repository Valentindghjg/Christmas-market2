--!strict
return function(t)
	local Localization =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Localization"))
	local expect = t.expect

	-- A word is a token with a letter, format codes removed (CM2-KID2, CM2-KID3).
	local function words(text: string): number
		local count = 0
		for token in string.gmatch((string.gsub(text, "%%%a", "")), "%S+") do
			if string.find(token, "[%a\128-\255]") then
				count += 1
			end
		end
		return count
	end

	t.test("demand keys", function()
		for _, key in ipairs({ "demandHigh", "demandNormal", "demandLow" }) do
			expect.truthy(Localization.get("en", key) ~= key)
			expect.truthy(Localization.get("de", key) ~= key)
		end
		expect.equal(Localization.get("en", "demandHigh"), "High demand")
		expect.equal(Localization.get("de", "demandLow"), "Wenig Nachfrage")
	end)

	t.test("returns German translations", function()
		expect.equal(Localization.get("de", "cash"), "Geld")
	end)

	t.test("falls back to English then key", function()
		expect.equal(Localization.get("fr", "cash"), "Cash")
		expect.equal(Localization.get("de", "missingKey"), "missingKey")
	end)

	t.test("compact stocking header (CM2-UVF10)", function()
		expect.equal(
			Localization.format("en", "stockingHeaderCompact", "Douglas Fir", 12, 12, 12),
			"Douglas Fir · S 12 · M 12 · L 12"
		)
		expect.equal(
			Localization.format("de", "stockingHeaderCompact", "Douglas Fir", 12, 12, 12),
			"Douglas Fir · K 12 · M 12 · G 12"
		)
	end)

	-- CM2-VIBE4f: the stocking bar's segmented sizes, plaque, waiting count, toggles and stepper.
	t.test("stocking keys (CM2-VIBE4f)", function()
		local expected = {
			stockingSizeSegment = { "%s · %d", "%s · %d" },
			sizeShortSmall = { "S", "K" },
			sizeShortMedium = { "M", "M" },
			sizeShortLarge = { "L", "G" },
			stockingPlacing = { "Placing %s", "Platziere %s" },
			stockingWaiting = { "%d trees waiting", "%d Bäume warten" },
			stockingRowOn = { "Row", "Reihe" },
			stockingRowOff = { "Row", "Reihe" },
			stockingStoreOn = { "Return", "Zurück" },
			stockingStoreOff = { "Return", "Zurück" },
			stockingStoreAction = { "Return tree", "Baum zurück" },
			stockingGap = { "Spacing %s", "Abstand %s" },
			stockingRowHint = {
				"Up to %d in a row",
				"Bis zu %d in einer Reihe",
			},
		}
		for key, texts in pairs(expected) do
			expect.equal(Localization.Strings.en[key], texts[1])
			expect.equal(Localization.Strings.de[key], texts[2])
		end
		expect.equal(Localization.format("en", "stockingSizeSegment", "S", 3), "S · 3")
		expect.equal(Localization.format("de", "stockingWaiting", 4), "4 Bäume warten")
	end)

	-- The spec requires localized keys rather than hardcoded prose in both languages.
	t.test("defines every key in both languages", function()
		for key in pairs(Localization.Strings.en) do
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		for key in pairs(Localization.Strings.de) do
			expect.equal(type(Localization.Strings.en[key]), "string")
		end
	end)

	-- CM2-46b: the shop chrome, every product name and every description in both languages.
	t.test("has every shop key in English and German", function()
		local ShopConfig =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ShopConfig"))
		local keys = {
			"shopButton",
			"shopTitle",
			"shopPrice",
			"shopBuy",
			"shopOwned",
			"shopComingSoon",
			"shopBoostActive",
			"shopLoading",
			"shopClose",
			"shopPromptOpen",
			"shopErrorComingSoon",
			"shopErrorOwned",
			"shopErrorNoSave",
			"shopErrorBoostFull",
			"shopErrorBusy",
			"shopErrorUnavailable",
			"shopDescStarterPack",
			"shopDescPassCashX2",
			"shopDescPassReputationX2",
			"shopDescPassInstantDelivery",
			"shopDescPassVip",
			"shopDescCash",
			"shopDescBoostCashX2",
			"shopDescBoostRested",
			"shopDescSpecialTree",
			"shopDescEventTree",
			"shopDescEventDecorPack",
			"shopDescPremiumDecor",
		}
		for _, id in ipairs(ShopConfig.Categories) do
			table.insert(keys, "shopCategory" .. id)
		end
		for _, product in ipairs(ShopConfig.Products) do
			local nameKey, descKey = ShopConfig.textKeys(product)
			table.insert(keys, nameKey)
			table.insert(keys, descKey)
		end
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
	end)

	-- CM2-UVF8: cash packs read "Adds $1,200 ..." in both languages.
	t.test("formats the cash pack description with a dollar sign", function()
		local expected = "Adds $1,200 to the save you are playing."
		expect.equal(Localization.format("en", "shopDescCash", "1,200"), expected)
		expect.equal(Localization.format("de", "shopDescCash", "1,200"), expected)
	end)

	t.test("formats templates and tolerates bad arguments", function()
		expect.equal(Localization.format("de", "orderAccepted", 32), "Bestellung angenommen: 32 $")
		expect.equal(Localization.format("en", "orderAccepted", "not a number"), "Order accepted: $%d")
	end)

	-- CM2-S1/R3: every save error code has a player-facing text in both languages.
	t.test("has an English text for every save error code", function()
		for code, key in pairs(Localization.SaveErrorKeys) do
			expect.equal(type(code), "string")
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
			expect.equal(Localization.saveErrorKey(code), key)
		end
		expect.equal(type(Localization.Strings.en.saveErrorUnknown), "string")
		expect.equal(type(Localization.Strings.de.saveErrorUnknown), "string")
		expect.equal(Localization.saveErrorKey("NoSuchCode"), "saveErrorUnknown")
		expect.equal(Localization.saveErrorKey(nil), "saveErrorUnknown")
	end)

	-- CM2-S1 fix round 1: a reason suffix after ":" stays in CompanyError for diagnostics.
	t.test("maps error codes with a reason suffix", function()
		expect.equal(Localization.saveErrorKey("LoadFailed:Throttled"), "saveErrorLoadFailed")
		expect.equal(Localization.saveErrorKey("SaveFailed:x"), "saveErrorSaveFailed")
		expect.equal(Localization.saveErrorKey("ServerShuttingDown"), "saveErrorLoadFailed")
		expect.equal(Localization.saveErrorKey("Nope"), "saveErrorUnknown")
		expect.equal(Localization.saveErrorKey(nil), "saveErrorUnknown")
	end)

	-- CM2-S2: the co-op error and UI keys of plan step 10.
	t.test("has every co-op UI key in English and German", function()
		local keys = {
			"saveErrorOwnerOnly",
			"saveErrorNotMember",
			"saveErrorRemoved",
			"saveErrorInviteInvalid",
			"saveErrorSaveFull",
			"saveErrorJoinLocked",
			"saveErrorOwnerCannotLeave",
			"saveErrorCannotRemoveOwner",
			"saveErrorNotActive",
			"saveErrorSizeTooSmall",
			"saveErrorSoloNoCode",
			"saveErrorCodeUnavailable",
			"saveErrorInUse",
			"saveSizeSolo",
			"saveSizeDuo",
			"saveSizeTrio",
			"saveSizeQuad",
			"saveRowSolo",
			"saveRowCoopOwner",
			"saveRowCoopMember",
			"sharedSaveName",
			"sharedSaveNameUnknown",
			"saveLeave",
			"joinCodePlaceholder",
			"joinButton",
			"teamButton",
			"teamTitle",
			"teamSeats",
			"teamCode",
			"teamCodeHint",
			"teamNoCode",
			"teamCodePending",
			"teamNewCode",
			"teamRemove",
			"teamRemoveConfirm",
			"teamLeave",
			"teamLeaveConfirm",
			"teamOwnerTag",
			"teamMemberTag",
			"teamOnline",
			"teamOffline",
			"teamUnknownPlayer",
			"teamClose",
			"hudSharedSaveStatus",
			"hudSharedSaveStatusUnknown",
		}
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		expect.equal(Localization.saveErrorKey("InvalidInviteCode"), "saveErrorInviteInvalid")
		expect.equal(Localization.saveErrorKey("RemovedFromSave"), "saveErrorRemoved")
		expect.equal(Localization.saveErrorKey("InvalidSize"), "saveErrorUnknown")
		expect.equal(Localization.saveErrorKey("InvalidUserId"), "saveErrorUnknown")
		expect.equal(Localization.format("en", "sharedSaveName", "Kim"), "Shared lot from Kim")
		expect.equal(Localization.format("en", "teamSeats", 2, 4), "2 of 4 seats")
	end)

	t.test("has every cross-server and finder key in English and German", function()
		local errorKeys = {
			SaveInUseElsewhere = "saveErrorElsewhere",
			ServerFull = "saveErrorServerFull",
			SaveServerGone = "saveErrorServerGone",
			TeleportFailed = "saveErrorTeleportFailed",
			TeleportUnavailable = "saveErrorTeleportUnavailable",
			SaveNotElsewhere = "saveErrorNotElsewhere",
			ListingGone = "saveErrorListingGone",
			OwnListing = "saveErrorOwnListing",
		}
		for code, key in pairs(errorKeys) do
			expect.equal(Localization.saveErrorKey(code), key)
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		local keys = {
			"saveRowElsewhere",
			"saveRowElsewhereUnknown",
			"saveJoinServer",
			"teleportJoining",
			"finderButton",
			"finderOpen",
			"finderTitle",
			"finderHint",
			"finderEmpty",
			"finderSeats",
			"finderJoin",
			"finderStart",
			"finderStartHint",
			"finderOwnListing",
			"finderStop",
		}
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		expect.equal(Localization.saveErrorKey("ServerFull:3"), "saveErrorServerFull")
		expect.equal(Localization.saveErrorKey("InvalidTeleportTarget"), "saveErrorUnknown")
		expect.equal(Localization.format("en", "saveRowElsewhere", "Kim"), "Being played by Kim")
		expect.equal(Localization.format("en", "finderSeats", 1, 3), "1 of 3 seats")
	end)

	-- CM2-40: the HUD and Lot Manager keys exist in both languages, and the tab list is complete.
	t.test("has every HUD and Lot Manager key in English and German", function()
		local UiTheme = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("UiTheme"))
		local keys = {
			"tabSupplier",
			"lotManagerButton",
			"lotManagerTitle",
			"lotManagerClose",
			"lotManagerTabSoon",
			"lotManagerTabError",
			"hudCash",
			"hudReputation",
			"hudDay",
			"hudDayUnknown",
			"hudDayClock",
			"teamButton",
			"finderButton",
			"miniAdventTitle",
			"miniAdventSub",
			"miniDailyTitle",
			"miniDailySub",
			"hudLotOpen",
			"hudLotPaused",
			"hudLotClosed",
			"orderAcceptedTruck",
			"finderStartHint",
		}
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		for _, tab in ipairs(UiTheme.LotManagerTabs) do
			expect.equal(type(Localization.Strings.en[tab.labelKey]), "string")
			expect.equal(type(Localization.Strings.de[tab.labelKey]), "string")
		end
		local ids = {}
		for _, tab in ipairs(UiTheme.LotManagerTabs) do
			table.insert(ids, tab.id)
		end
		expect.equal(table.concat(ids, ","), "Supplier,Catalog,Pricing,Employees,Land,Analytics")
		expect.equal(Localization.format("en", "hudCash", "1,615"), "$1,615")
		expect.equal(Localization.format("en", "hudDayClock", 2, "14:30"), "Day 2 · 14:30")
		expect.equal(Localization.format("de", "hudDayClock", 2, "14:30"), "Tag 2 · 14:30")
	end)

	t.test("formats the supplier size line", function()
		expect.equal(Localization.format("en", "supplierSizeLine", "Small", 5, 6), "Small · 5–6 ft")
		expect.equal(Localization.format("de", "supplierSizeLine", "Klein", 5, 6), "Klein · 5–6 Fuß")
	end)

	-- CM2-G14: every stocking error code has a sentence in both languages.
	t.test("has a sentence for every stocking error", function()
		local Stocking = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Stocking"))
		local codes = 0
		for code, key in pairs(Stocking.ErrorKeys) do
			codes += 1
			expect.equal(type(code), "string")
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		expect.equal(codes, 13)
		expect.equal(
			Localization.format("en", "stockingHeader", "Douglas Fir", 1, 2, 3),
			"Douglas Fir · 1 Small · 2 Medium · 3 Large"
		)
		expect.equal(Localization.format("en", "bayArriving", "0:25"), "Delivery arriving 0:25")
	end)

	-- CM2-G7: the Pricing tab keys.
	t.test("has every pricing key in English and German", function()
		local keys = {
			"pricingRule",
			"pricingAutoOn",
			"pricingAutoOff",
			"pricingAutoHint",
			"pricingWholesaleTypical",
			"pricingMargin",
			"pricingSizes",
			"pricingPrice",
			"pricingStep",
			"pricingModeAuto",
			"pricingModeManual",
			"pricingSummaryLine",
			"pricingSaved",
			"pricingErrorInvalid",
			"pricingSentimentBargain",
			"pricingSentimentFair",
			"pricingSentimentPricey",
			"pricingSentimentTooHigh",
		}
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		expect.equal(Localization.format("en", "pricingStep", -5), "-5")
		expect.equal(Localization.format("en", "pricingStep", 5), "+5")
	end)

	-- CM2-25/26 part b: the Employees tab and the break-area mode.
	t.test("has every staff and break-area key in English and German", function()
		local keys = {
			"staffHiredCount",
			"staffCashier",
			"staffLotWorker",
			"staffLotManager",
			"staffCashierRole",
			"staffLotWorkerRole",
			"staffLotManagerRole",
			"staffLotWorker2", -- CM2-STAFF2
			"staffLotWorker2Role",
			"staffCashier2", -- CM2-G9d-b
			"staffCashier3",
			"staffCashier2Role",
			"staffCashier3Role",
			"staffLockedHq2",
			"landUnlockCheckoutStations",
			"staffCost",
			"staffHire",
			"staffHireConfirm",
			"staffHired",
			"staffLocked",
			"staffLockedShort",
			"staffCapacityFull",
			"staffStatus",
			"staffWorking",
			"staffOnTheWay",
			"staffResting",
			"staffArriving",
			"staffNoCashier",
			"staffNoWages",
			"breakAreaTitle",
			"breakAreaMove",
			"breakAreaHint",
			"breakAreaRotate",
			"breakAreaPlace",
			"breakAreaCancel",
			"breakAreaMoved",
			"breakAreaTrees",
			"breakAreaCardHint",
			"staffSummaryLine",
			"staffSummaryCost",
			"landNeedsTitle",
			"landGetsTitle",
			"landLine",
			"landCostLine",
		}
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		expect.equal(Localization.format("en", "staffHiredCount", 0, 2), "0 / 2 hired")
		expect.equal(Localization.format("en", "staffCost", "1,200"), "One-time cost: $1,200")
		expect.equal(Localization.format("en", "staffHireConfirm", "1,200"), "Confirm $1,200")
		expect.equal(Localization.format("en", "staffStatus", 85, "Working"), "Energy 85% · Working")
		expect.equal(Localization.format("de", "staffStatus", 85, "Arbeitet"), "Energie 85% · Arbeitet")
	end)

	-- CM2-46a: the Robux shop notices.
	t.test("has the shop notice keys in English and German", function()
		for _, key in ipairs({ "shopThanks", "shopPassActive" }) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
		expect.equal(Localization.get("en", "shopPassActive"), "Thanks! Pass active.")
		expect.equal(Localization.get("de", "shopPassActive"), "Danke! Pass aktiv.")
	end)

	-- CM2-49: the guided tutorial's hints and Skip button.
	t.test("has every tutorial key in English and German", function()
		local keys = {
			"tutorialOrder",
			"tutorialDelivery",
			"tutorialStock",
			"tutorialStockPrompt",
			"tutorialPlace",
			"tutorialCheckoutWait",
			"tutorialCheckout",
			"tutorialDone",
			"tutorialSkip",
			"tutorialSkipConfirm",
			"tutorialSkipFailed",
			"tutorialArrow",
			-- CM2-TUT5
			"tutorialComputerPrompt",
			"tutorialPickUp",
			"tutorialNet",
			"tutorialNetHold",
			"tutorialLoad",
		}
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
	end)

	-- CM2-32/33a: the Layout tile and its mode are back; the tutorial hint stays gone (CM2-NOLAYOUT).
	t.test("has the Layout mode keys (CM2-32/33a)", function()
		local keys = {
			"layoutTile",
			"layoutTitle",
			"layoutPick",
			"layoutEmpty",
			"layoutMove",
			"layoutPutAway",
			"layoutDone",
			"layoutMovedToast",
			"layoutGone",
		}
		for _, language in ipairs({ "en", "de" }) do
			for _, key in ipairs(keys) do
				expect.equal(type(Localization.Strings[language][key]), "string")
			end
			expect.equal(Localization.Strings[language].tutorialLayoutTile, nil)
		end
		expect.equal(Localization.get("en", "layoutTile"), "Layout")
		expect.equal(Localization.get("de", "layoutTile"), "Aufbau")
		expect.equal(Localization.get("en", "tutorialStockPrompt"), "Press Stock!") -- CM2-TUT5, CM2-POLISH-2
		expect.equal(Localization.get("de", "tutorialStockPrompt"), "Drücke Stock!")
	end)

	-- CM2-G12b: the leaderboard screens.
	t.test("has every leaderboard key in English and German", function()
		local keys = { "lbYou", "lbEmpty", "lbUnknownPlayer", "lbNoRank", "lbReputation", "lbHours", "lbRobux" }
		for _, key in ipairs(keys) do
			expect.equal(type(Localization.Strings.en[key]), "string")
			expect.equal(type(Localization.Strings.de[key]), "string")
		end
	end)

	-- CM2-43: the launch is English-only whatever the Roblox locale is; DE stays for the later switch.
	t.test("launches in English and keeps German for the later switch", function()
		expect.equal(Localization.LaunchLanguage, "en")
		expect.equal(type(Localization.Strings.de.cash), "string")
	end)

	-- CM2-43: every English string is a full sentence or label; none is a loose fragment that the
	-- UI would have to glue to another string.
	t.test("every English string is a whole text without a dangling edge", function()
		for key, text in pairs(Localization.Strings.en) do
			expect.equal(type(text), "string")
			expect.truthy(#text > 0)
			expect.equal(text, (string.gsub(text, "^%s+", "")))
			expect.equal(text, (string.gsub(text, "%s+$", "")))
			-- CM2-SPAWN: "+ New save" is a whole button label (mockup #s2), not a fragment; so is the order
			-- column's "+ 3 more" line (CM2-UIREF-LMb).
			if key ~= "savePanelNew" and key ~= "cartLinesMore" then
				expect.falsy(string.find(text, "^[,;·+]%s"))
			end
			expect.falsy(string.find(text, "[,;:·]$"))
			expect.falsy(string.find(text, "%s%.%s*$"))
			if string.find(key, "^saveError") then
				expect.truthy(string.find(text, "[%.!?]$") ~= nil)
			end
		end
	end)

	-- CM2-KID2: the HUD reads at a glance.
	t.test("keeps HUD labels within 3 words and hints within 6", function()
		local function matching(prefixes: { string }): { string }
			local keys = {}
			for key in pairs(Localization.Strings.en) do
				for _, prefix in ipairs(prefixes) do
					if string.sub(key, 1, #prefix) == prefix then
						table.insert(keys, key)
						break
					end
				end
			end
			return keys
		end
		local labels = matching({
			"hudLot",
			"hudDay",
			"mini",
			"hudSharedCompany",
			"computer",
			"promptComputer",
			"radio",
			"promptRadio",
		})
		for _, key in ipairs({
			"lotManagerButton",
			"shopButton",
			"questsButton",
			"questsButtonCount",
			"adventButton",
			"adventButtonCount",
			"eventButton",
			"savesButton",
			"teamButton",
			"finderButton",
			"musicButton",
			"offerFrom",
			"loading",
		}) do
			table.insert(labels, key)
		end
		local hints = matching({
			"hudGoal",
			"hudSharedSaveStatus",
			"questOrder",
			"questSell",
		})
		for _, key in ipairs({
			"hudChooseSave",
			"saveLoading",
			"hudSaveStatus",
			"questSalesCash",
			"questProgress",
			"tutorialComputer",
		}) do
			table.insert(hints, key)
		end
		for limit, keys in pairs({ [3] = labels, [6] = hints }) do
			for _, language in ipairs({ "en", "de" }) do
				for _, key in ipairs(keys) do
					local text = Localization.Strings[language][key]
					expect.equal(type(text), "string")
					if words(text) > limit then
						error(string.format("%s %s has more than %d words: %s", language, key, limit, text))
					end
				end
			end
		end
	end)

	-- CM2-KID3: tutorial steps and toasts read at a glance (<= 5 words), stocking hints <= 6, errors <= 8.
	-- Every key falls into the first class that matches; DEFERRED prefixes belong to a later task, which
	-- removes its prefix from the list when it shortens the texts.
	t.test("keeps panel texts within the kid-simple limits (CM2-KID3)", function()
		local TOAST_PREFIXES = { "tutorial", "adventGot", "dailyClaimed", "review" }
		local TOAST_KEYS = {
			-- CM2-VIP: toasts through tell
			vipArrived = true,
			vipThanks = true,
			vipGone = true,
			vipSentAway = true, -- CM2-VIPDISMISS
			vipPaidStays = true, -- CM2-VIPDISMISS
			seasonWinterOpened = true, -- CM2-SEASON2-c
			orderPlacedToast = true,
			orderAcceptedTruck = true,
			soldBackToast = true,
			shopThanks = true,
			shopSpecialThanks = true, -- CM2-V2-SPT
			shopPassActive = true,
			likeSent = true,
			plotPickerTakenToast = true,
			eventBought = true,
			stockingStored = true,
			breakAreaMoved = true,
			stockingPlacedMany = true,
			stockingPlacedOne = true,
			questComplete = true,
			rebirthDoneToast = true, -- CM2-REBIRTH
			-- CM2-SHOPAPPEAL-a: the offer's top lines and buttons.
			offerWhyShortfall = true,
			offerWhyBusy = true,
			offerWhyTired = true,
			offerWhyStarter = true,
			offerWhySpecial = true,
			offerNotNow = true,
			offerGetCash = true,
			-- CM2-SHOPAPPEAL-b: the HUD "+" and the shop cards' value lines.
			hudCashPlus = true,
			shopValueMinutes = true,
			shopValueHours = true,
			shopValueCashX2 = true,
			shopValueWait = true,
			shopValueTree = true,
			-- CM2-SHOPAPPEAL-c: the purchase toast and the celebration title.
			socialToastGot = true,
			celebrateGot = true,
		}
		local HINT_PREFIXES = { "stockingHint", "saveSize" }
		local HINT_KEYS = {
			stockingRowHint = true,
			stockingStoreHint = true,
			breakAreaHint = true,
			adventHint = true,
			eventHint = true,
			shopPromptOpen = true,
			-- Save, team, finder and teleport hints (CM2-KID3c).
			savePickerHint = true,
			savePickerEmpty = true,
			saveRowCoopOwner = true,
			saveRowCoopMember = true,
			saveRowElsewhereUnknown = true,
			-- Save card summary (CM2-SAVESTAT).
			saveRowStats = true,
			saveRowStatsNew = true,
			saveDeleteWarning = true,
			saveDeleteInstruction = true,
			teamCodeHint = true,
			teamCodePending = true,
			teamNoCode = true,
			finderHint = true,
			finderEmpty = true,
			finderStartHint = true,
			finderOwnListing = true,
			teleportJoining = true,
			-- Join from the air (CM2-SPAWN).
			plotPickerFreeLine = true,
			plotPickerTakenLine = true,
			plotPickerHint = true,
			savePanelHint = true,
			savePanelFirstHint = true,
			savePanelEmpty = true,
			savePanelDeleteAsk = true,
		}
		-- Panel labels of the shop, quest, Advent and Event panels (CM2-KID3b): tabs, buttons, titles.
		local LABEL_PREFIXES = { "shopCategory", "eventTitle", "eventItem", "lmCatalog", "lmStats" }
		local LABEL_KEYS = {
			shopBuy = true,
			shopOwned = true,
			shopComingSoon = true,
			shopClose = true,
			shopLoading = true,
			questsButton = true,
			questsTitle = true,
			questsClose = true,
			dailyHeader = true,
			dailyClaim = true,
			dailyGroupJoinButton = true,
			questClaim = true,
			questDone = true,
			questLocked = true,
			adventButton = true,
			adventTitle = true,
			adventClose = true,
			eventButton = true,
			eventClose = true,
			eventBoughtButton = true,
			-- Save picker, team, finder and teleport labels (CM2-KID3c).
			savePickerTitle = true,
			saveRowLastPlayed = true,
			saveRowActive = true,
			saveRowSolo = true,
			saveRowElsewhere = true,
			savePlay = true,
			saveRename = true,
			saveDelete = true,
			saveNew = true,
			saveNamePlaceholder = true,
			saveRenameConfirm = true,
			saveCancel = true,
			saveBack = true,
			savesButton = true,
			saveDeleteTitle = true,
			saveDeleteConfirm = true,
			saveLoading = true,
			saveLeave = true,
			saveJoinServer = true,
			teamButton = true,
			teamTitle = true,
			teamSeats = true,
			teamCode = true,
			teamNewCode = true,
			teamRemove = true,
			teamRemoveConfirm = true,
			teamLeave = true,
			teamLeaveConfirm = true,
			teamOwnerTag = true,
			teamMemberTag = true,
			teamOnline = true,
			teamOffline = true,
			teamUnknownPlayer = true,
			teamClose = true,
			finderButton = true,
			finderOpen = true,
			finderTitle = true,
			finderSeats = true,
			finderJoin = true,
			finderStart = true,
			finderStop = true,
			-- Join from the air (CM2-SPAWN).
			plotPickerTitle = true,
			plotPickerNumber = true,
			plotPickerLotLabel = true,
			plotPickerFree = true,
			plotPickerTaken = true,
			plotPickerFull = true,
			plotPickerPick = true,
			plotPickerElsewhere = true,
			plotPickerPrev = true,
			plotPickerNext = true,
			plotPickerBack = true,
			plotPickerMoving = true,
			savePanelTitle = true,
			savePanelTitleFirst = true,
			savePanelTabSolo = true,
			savePanelTabDuo = true,
			savePanelTabTrio = true,
			savePanelTabQuad = true,
			savePanelStart = true,
			savePanelNew = true,
			savePanelRename = true,
			savePanelBack = true,
			savePanelTeamOf = true,
			savePanelDelete = true,
			savePanelKeep = true,
			-- Lot Manager tiles and window (CM2-UIREF-LM).
			tabSupplier = true,
			pricing = true,
			employees = true,
			land = true,
			lotManagerTitle = true,
			lotManagerClose = true,
			-- Supplier centre labels (CM2-UIREF-LMb)
			cartTitle = true,
			cartTotal = true,
			addRecommended = true,
			recommendTitle = true,
			rarityCommon = true,
			rarityUncommon = true,
			rarityRare = true,
			-- CM2-REBIRTH: the rebirth card and confirm window
			rebirthTitle = true,
			rebirthButton = true,
			rebirthYes = true,
			rebirthNo = true,
			-- CM2-SHOPAPPEAL-c: the celebration card's buttons.
			celebratePlace = true,
			celebrateOrder = true,
		}
		local DEFERRED = {}
		-- Exempt keys (error or legal text only); each needs a reason.
		local ALLOW: { [string]: boolean } = {}
		-- Product names and descriptions must equal the Creator Hub product text (RELEASE_CHECKLIST part C).
		local ALLOW_PREFIXES = { "shopName", "shopDesc" }
		local function hasPrefix(key: string, prefixes: { string }): boolean
			for _, prefix in ipairs(prefixes) do
				if string.sub(key, 1, #prefix) == prefix then
					return true
				end
			end
			return false
		end
		for _, language in ipairs({ "en", "de" }) do
			for key, text in pairs(Localization.Strings[language]) do
				-- CM2-SPAWN: every join text has a class of its own; the lot tap texts are gone.
				if hasPrefix(key, { "lotTap" }) then
					error(string.format("%s %s should be gone", language, key))
				elseif hasPrefix(key, { "plotPicker", "savePanel" }) then
					if not (LABEL_KEYS[key] or HINT_KEYS[key] or TOAST_KEYS[key]) then
						error(string.format("%s %s has no word class", language, key))
					end
				end
				local limit = 8
				if hasPrefix(key, LABEL_PREFIXES) or LABEL_KEYS[key] then
					limit = 3
				elseif hasPrefix(key, TOAST_PREFIXES) or TOAST_KEYS[key] then
					limit = 5
				elseif hasPrefix(key, HINT_PREFIXES) or HINT_KEYS[key] then
					limit = 6
				elseif hasPrefix(key, DEFERRED) or hasPrefix(key, ALLOW_PREFIXES) or ALLOW[key] then
					limit = math.huge
				end
				if words(text) > limit then
					error(string.format("%s %s has more than %d words: %s", language, key, limit, text))
				end
			end
		end
	end)

	-- CM2-OFFERPOP: the popup shows no pressure wording (GAME_DESIGN 11 "no dark patterns"); whole words only.
	t.test("offer text has no urgency words", function()
		local ShopConfig =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ShopConfig"))
		local banned = {
			"now",
			"hurry",
			"limited",
			"last",
			"chance",
			"only",
			"today",
			"expires",
			"ends",
			"left",
			"quick",
			"fast",
			"miss",
			"jetzt",
			"schnell",
			"nur",
			"heute",
			"letzte",
			"begrenzt",
			"verpasse",
			"endet",
		}
		local keys = {
			"offerFrom",
			"shopBuy",
			"shopPrice",
			"closeGlyph",
			-- CM2-SHOPAPPEAL-a
			"offerWhyShortfall",
			"offerWhyBusy",
			"offerWhyTired",
			"offerWhyStarter",
			"offerWhySpecial",
			"offerNotNow",
			"offerGetCash",
		}
		-- "Not now" is a refusal, not pressure: offerNotNow may use now / jetzt.
		local exempt: { [string]: { string } } = { offerNotNow = { "now", "jetzt" } }
		for _, product in ipairs(ShopConfig.Products) do
			if product.id > 0 and product.ready then
				local nameKey, descKey = ShopConfig.textKeys(product)
				table.insert(keys, nameKey)
				table.insert(keys, descKey)
			end
		end
		for _, language in ipairs({ "en", "de" }) do
			for _, key in ipairs(keys) do
				local text = string.lower(Localization.Strings[language][key])
				for word in string.gmatch(text, "[%a\128-\255]+") do
					local allowed = exempt[key] ~= nil and table.find(exempt[key], word) ~= nil
					if table.find(banned, word) ~= nil and not allowed then
						error(string.format("%s %s has the urgency word %s: %s", language, key, word, text))
					end
				end
			end
		end
	end)

	-- CM2-SHOPAPPEAL-a: the offer keys in both languages, at a glance (<= 5 words), no urgency words.
	t.test("offer keys", function()
		local expected = {
			offerWhyShortfall = { "Need more cash?", "Mehr Geld nötig?" },
			offerWhyBusy = { "Busy market!", "Viel los!" },
			offerWhyTired = { "Your team is tired", "Dein Team ist müde" },
			offerWhyStarter = { "Great start!", "Toller Start!" },
			offerWhySpecial = { "Sells for about %s", "Bringt etwa %s" },
			offerNotNow = { "Not now", "Nicht jetzt" },
			offerGetCash = { "Get cash", "Geld holen" },
		}
		local urgent = { "hurry", "limited", "last", "chance", "only", "today", "left", "jetzt", "now", "nur", "heute" }
		for key, texts in pairs(expected) do
			for index, language in ipairs({ "en", "de" }) do
				local text = Localization.Strings[language][key]
				expect.equal(text, texts[index])
				if words(text) > 5 then
					error(string.format("%s %s has more than 5 words: %s", language, key, text))
				end
				if key ~= "offerNotNow" then
					for word in string.gmatch(string.lower(text), "[%a\128-\255]+") do
						if table.find(urgent, word) ~= nil then
							error(string.format("%s %s has the urgency word %s: %s", language, key, word, text))
						end
					end
				end
			end
		end
		expect.equal(Localization.format("en", "offerWhySpecial", "$1,740"), "Sells for about $1,740")
	end)

	-- CM2-SHOPAPPEAL-c: the purchase toast and celebration keys in both languages with their %s slots.
	t.test("social keys", function()
		local slots = { socialToastGot = 2, celebrateGot = 1, celebratePlace = 0, celebrateOrder = 0 }
		for key, count in pairs(slots) do
			for _, language in ipairs({ "en", "de" }) do
				local text = Localization.Strings[language][key]
				expect.equal(type(text), "string")
				local _, found = string.gsub(text, "%%s", "")
				if found ~= count then
					error(string.format("%s %s has %d %%s, expected %d: %s", language, key, found, count, text))
				end
			end
		end
		expect.equal(Localization.format("en", "socialToastGot", "Ava", "Village Express"), "Ava got Village Express!")
	end)

	-- CM2-43: strings the UI used to build from fragments are single keys now.
	t.test("composed UI texts are single keys", function()
		expect.equal(Localization.format("en", "supplierBuyRowInfo", 21, 5), "$21 each · 5 left")
		expect.equal(Localization.format("en", "cartLinesMore", 2), "+ 2 more")
		expect.equal(Localization.format("en", "dailyCardCash", 3, "50"), "Day 3\n$50")
		expect.equal(Localization.format("en", "dailyCardReputation", 7, 2), "Day 7\n+2 ★")
		expect.equal(Localization.format("en", "adventDoorOpen", 4), "4\nOpen")
		expect.equal(Localization.format("en", "adventDoorOpened", 4), "4\nOpened")
		expect.equal(Localization.format("en", "adventDoorLocked", 4), "4\nLocked")
		for _, key in ipairs({ "cartMore", "dailyDay", "dailyRewardCash" }) do
			expect.equal(Localization.Strings.en[key], nil)
			expect.equal(Localization.Strings.de[key], nil)
		end
	end)

	-- CM2-ONB4: every ladder kind has its goal text, plus the collect line (word limit: "hudGoal" prefix).
	t.test("goal keys exist", function()
		local GameConfig =
			require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GameConfig"))
		local keys = { "hudGoalCollect" }
		for _, goal in ipairs(GameConfig.Goals.Ladder) do
			table.insert(keys, "hudGoal" .. goal.kind)
		end
		for _, key in ipairs(keys) do
			expect.truthy(type(Localization.Strings.en[key]) == "string")
			expect.truthy(type(Localization.Strings.de[key]) == "string")
		end
	end)

	-- CM2-REBIRTH: every rebirth text exists in en and de.
	t.test("rebirth keys", function()
		for _, key in ipairs({
			"rebirthTitle",
			"rebirthButton",
			"rebirthYes",
			"rebirthNo",
			"rebirthAsk",
			"rebirthDoneToast",
			"rebirthReloadFailed",
			"rebirthCount",
			"rebirthBonusLine",
			"rebirthKeepLine",
			"rebirthLocked",
			"rebirthMax",
			"rebirthErrorOwner",
			"rebirthErrorTeam",
			"rebirthErrorDecor",
			"rebirthErrorFailed",
		}) do
			for _, language in ipairs({ "en", "de" }) do
				local text = Localization.Strings[language][key]
				expect.equal(type(text), "string")
				expect.truthy(text ~= key)
				expect.truthy(Localization.get(language, key) ~= key)
			end
		end
		expect.equal(Localization.format("en", "rebirthAsk", "1.5"), "Market starts new. Money x1.5 forever.")
		expect.equal(Localization.format("en", "rebirthCount", 1, 10), "Restarts: 1 of 10")
	end)

	-- CM2-32/33b: the HQ texts of layout mode.
	t.test("hq move keys", function()
		local expected = {
			layoutHqTitle = { "Headquarters", "Hauptquartier" },
			layoutHintHq = { "Move or turn. Then Done.", "Verschieben oder drehen. Dann Fertig." },
			hqMovedToast = { "HQ moved!", "HQ verschoben!" },
			hqBusy = { "Wait until the checkout is free", "Warte, bis die Kasse frei ist" },
			hqUnreachable = { "Customers could not reach the checkout", "Kunden kämen nicht zur Kasse" },
		}
		for key, texts in pairs(expected) do
			expect.equal(Localization.Strings.en[key], texts[1])
			expect.equal(Localization.Strings.de[key], texts[2])
		end
	end)

	-- CM2-LAYOUT5: the layout hints and pick reasons fit the bar (en <= 49 characters).
	t.test("has the LAYOUT5 keys", function()
		local keys = {
			"layoutHintClick",
			"layoutHintTap",
			"layoutHintSelected",
			"layoutHintHq",
			"layoutReasonFixed",
			"layoutReasonNotYours",
			"layoutReasonOutside",
			"layoutReasonGround",
			"layoutReasonBusy",
		}
		for _, key in ipairs(keys) do
			for _, language in ipairs({ "en", "de" }) do
				local text = Localization.Strings[language][key]
				expect.equal(type(text), "string")
				expect.truthy(#text > 0)
			end
			expect.truthy(#(Localization.Strings.en[key] :: string) <= 49)
		end
	end)

	-- CM2-POLISH (c): the 44 px phone action tile holds 6 letters at 12 px ("Layout" reads whole in Studio).
	t.test("phone action tile labels fit (CM2-POLISH)", function()
		for _, key in ipairs({ "layoutTile", "decorateTile" }) do
			for _, language in ipairs({ "en", "de" }) do
				local text = Localization.Strings[language][key]
				expect.equal(type(text), "string")
				expect.truthy((utf8.len(text :: string) :: number) <= 6)
			end
		end
	end)

	t.test("singular count keys (CM2-POLISH-2)", function()
		for _, language in ipairs({ "en", "de" }) do
			for _, key in ipairs({ "miniAdventSubOne", "returnAdventOne", "stockingWaitingOne" }) do
				local text = Localization.Strings[language][key]
				expect.equal(type(text), "string")
				expect.equal(string.find(text, "%", 1, true), nil)
			end
			local named = Localization.Strings[language].adventKidDecorNamed
			expect.equal(type(named), "string")
			local _, count = string.gsub(named, "%%", "")
			expect.equal(count, 1)
			expect.truthy(string.find(named, "%s", 1, true) ~= nil)
		end
	end)

	t.test("shared hints are input-neutral (CM2-POLISH-2)", function()
		local keys = {
			"tutorialComputerPrompt",
			"tutorialOrder",
			"tutorialStockPrompt",
			"tutorialCheckout",
			"tutorialSkipConfirm",
			"teamRemoveConfirm",
			"teamLeaveConfirm",
			"saveErrorElsewhere",
			"saveErrorNotElsewhere",
			"tutorialPlace",
		}
		for _, key in ipairs(keys) do
			local text = Localization.Strings.en[key]
			expect.equal(type(text), "string")
			expect.equal(string.find(" " .. text .. " ", "%WTap%W"), nil)
		end
	end)
end
