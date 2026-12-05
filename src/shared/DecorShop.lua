--!strict
-- Cash decor shop catalog and gate (CM2-DECO1, docs/plans/CM2-DECO1.md). Pure lookups over
-- GameConfig.DecorShop. An item is on sale only while the config switch is on AND its model
-- ArtAssets/Decor/<id> exists (R1); a Studio test may force the gate (R6). Requires only
-- GameConfig and ArtLibrary: AdventCalendar requires this module, so it must not require back.
local ArtLibrary = require(script.Parent.ArtLibrary)
local GameConfig = require(script.Parent.GameConfig)

local DecorShop = {}

export type Item = { id: string, price: number, sizeX: number, sizeZ: number, height: number }

function DecorShop.item(id: unknown): Item?
	if type(id) ~= "string" then
		return nil
	end
	for _, entry in ipairs(GameConfig.DecorShop.Items) do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

function DecorShop.isItem(id: unknown): boolean
	return DecorShop.item(id) ~= nil
end

-- CM2-DECORECON-b: Robux decor (GameConfig.PremiumDecor.Ids), granted by a receipt; never isItem.
function DecorShop.isPremium(id: unknown): boolean
	if type(id) ~= "string" then
		return false
	end
	return table.find(GameConfig.PremiumDecor.Ids, id) ~= nil
end

function DecorShop.nameKey(id: string): string
	if DecorShop.isPremium(id) then
		return "shopName" .. id
	end
	return "decorName" .. id
end

-- CM2-DECORECON-b A3: id -> count from a crate view ({ items = {{ id, count }} }, the client
-- summary's decorCrate). Keeps only string ids with a finite count >= 0; anything else is skipped.
function DecorShop.crateCounts(crate: unknown): { [string]: number }
	local counts: { [string]: number } = {}
	if type(crate) ~= "table" then
		return counts
	end
	local items = (crate :: any).items
	if type(items) ~= "table" then
		return counts
	end
	for _, entry in ipairs(items) do
		if type(entry) == "table" then
			local id = entry.id
			local count = entry.count
			if
				type(id) == "string"
				and type(count) == "number"
				and count == count
				and count >= 0
				and count < math.huge
			then
				counts[id] = count
			end
		end
	end
	return counts
end

function DecorShop.artPath(id: string): string
	return GameConfig.DecorShop.ArtFolder .. "/" .. id
end

-- force true/false overrides the gate (Studio test only); nil = switch AND model.
function DecorShop.isOnSale(id: unknown, artRoot: Instance?, force: boolean?): boolean
	if not DecorShop.isItem(id) then
		return false
	end
	if force == true then
		return true
	end
	if force == false then
		return false
	end
	return GameConfig.DecorShop.Enabled == true and ArtLibrary.find(artRoot, DecorShop.artPath(id :: string)) ~= nil
end

return DecorShop
