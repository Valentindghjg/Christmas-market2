--!strict
-- The season's good for each tree species slot (CM2-SEASON2-a, docs/plans/CM2-SEASON2.md S3, S5,
-- "The 16 goods"). In Winter a slot shows its good (name, model path, icon); in Christmas, and
-- for species without a slot, the tree. Wholesale, retail, sizes, rarity and unlocks stay the
-- slot's (GameConfig.Trees). Every `season` argument is optional, default MarketSeason.current().
local GameConfig = require(script.Parent.GameConfig)
local Localization = require(script.Parent.Localization)
local MarketSeason = require(script.Parent.MarketSeason)
local TreeArt = require(script.Parent.TreeArt)
local UiTheme = require(script.Parent.UiTheme)

local MarketGoods = {}

local GOODS_PREFIX = "Goods/"

-- Slot (species ID) -> its Winter good, in GameConfig.SpeciesOrder order.
MarketGoods.Goods = {
	DouglasFir = { id = "FirewoodBundle", snake = "firewood_bundle" },
	FrasierFir = { id = "WoolScarf", snake = "wool_scarf" },
	NobleFir = { id = "SnowShovel", snake = "snow_shovel" },
	BlueSpruce = { id = "WoodenSled", snake = "wooden_sled" },
	BalsamFir = { id = "KnitMittens", snake = "knit_mittens" },
	NorwaySpruce = { id = "SnowBoots", snake = "snow_boots" },
	EasternWhitePine = { id = "IceSkates", snake = "ice_skates" },
	ConcolorFir = { id = "Snowshoes", snake = "snowshoes" },
	SerbianSpruce = { id = "WinterJacket", snake = "winter_jacket" },
	NordmannFir = { id = "Toboggan", snake = "toboggan" },
	KoreanFir = { id = "SkiSet", snake = "ski_set" },
	SpanishFir = { id = "Snowboard", snake = "snowboard" },
	GoldenSpruce = { id = "SparklerBox", snake = "sparkler_box" },
	BlueIceCypress = { id = "RocketBundle", snake = "rocket_bundle" },
	WeepingBlueAtlasCedar = { id = "FireworkFountain", snake = "firework_fountain" },
	GiantNobleFir = { id = "FireworkBattery", snake = "firework_battery" },
} :: { [string]: { id: string, snake: string } }

local function seasonOf(season: unknown): string
	if season == nil then
		return MarketSeason.current()
	end
	return MarketSeason.normalize(season)
end

-- The good shown for the slot in that season: its GoodId in Winter, else nil.
function MarketGoods.goodId(speciesId: unknown, season: unknown?): string?
	if type(speciesId) ~= "string" or seasonOf(season) ~= "Winter" then
		return nil
	end
	local good = MarketGoods.Goods[speciesId]
	return if good then good.id else nil
end

function MarketGoods.name(speciesId: unknown, season: unknown?): string
	local id = MarketGoods.goodId(speciesId, season)
	if id ~= nil then
		return Localization.get(Localization.LaunchLanguage, "goodName" .. id)
	end
	local tree = if type(speciesId) == "string" then GameConfig.Trees[speciesId] else nil
	if tree ~= nil then
		return tree.displayName
	end
	return tostring(speciesId)
end

function MarketGoods.shortName(speciesId: unknown, season: unknown?): string
	local id = MarketGoods.goodId(speciesId, season)
	if id ~= nil then
		local key = "goodShort" .. id
		if Localization.Strings.en[key] ~= nil then
			return Localization.get(Localization.LaunchLanguage, key)
		end
		return MarketGoods.name(speciesId, season)
	end
	return GameConfig.speciesShortName(speciesId)
end

function MarketGoods.artPath(speciesId: unknown, sizeId: unknown, season: unknown?): string
	local id = MarketGoods.goodId(speciesId, season)
	if id ~= nil then
		return GOODS_PREFIX .. id
	end
	return TreeArt.path(speciesId, sizeId)
end

-- TreeArt.choose for the season: a good uses its Goods/<GoodId> template, else the tree.
function MarketGoods.choose(
	root: any,
	find: (any, string) -> (any, string?),
	role: string,
	speciesId: unknown,
	sizeId: unknown,
	season: unknown?
): TreeArt.Choice
	local id = MarketGoods.goodId(speciesId, season)
	if id == nil then
		return TreeArt.choose(root, find, role, speciesId, sizeId)
	end
	local artPath = GOODS_PREFIX .. id
	local scale = TreeArt.primitiveScale(role, sizeId)
	local template, code = find(root, artPath)
	if template ~= nil then
		return { role = role, path = artPath, mode = "Art", template = template, code = nil, primitiveScale = scale }
	end
	return {
		role = role,
		path = artPath,
		mode = "Primitive",
		template = nil,
		code = code or "MissingArtAsset",
		primitiveScale = scale,
	}
end

function MarketGoods.isGoodPath(path: unknown): boolean
	return type(path) == "string" and string.sub(path, 1, #GOODS_PREFIX) == GOODS_PREFIX
end

-- True for a world model built from a good (its TreeArtPath attribute).
function MarketGoods.isGoodModel(model: any): boolean
	if model == nil then
		return false
	end
	return MarketGoods.isGoodPath(model:GetAttribute("TreeArtPath"))
end

-- A good on display or pickup scales by size (GoodsScale); everything else as TreeArt.artScale.
function MarketGoods.artScale(role: string, sizeId: unknown, artHeight: number, path: unknown): number
	if MarketGoods.isGoodPath(path) and (role == "Display" or role == "Pickup") then
		return GameConfig.MarketSeason.GoodsScale[TreeArt.sizeOf(sizeId)]
	end
	return TreeArt.artScale(role, sizeId, artHeight)
end

-- UI icon name. CM2-SEASON2-c: a good shows "good_<snake>" (UiTheme.PendingArt art_good_<snake>,
-- falling back to the gift glyph until the picture is cut).
function MarketGoods.icon(speciesId: unknown, season: unknown?): string
	if MarketGoods.goodId(speciesId, season) ~= nil then
		return "good_" .. MarketGoods.Goods[speciesId :: string].snake
	end
	local icon = if type(speciesId) == "string" then UiTheme.SpeciesIcons[speciesId] else nil
	return icon or "tree"
end

-- CM2-PLACEGHOST for the season: a tree uses TreeArt.ghostTemplate; a good its Goods/<GoodId>
-- template when it has 1 to TreeArt.GHOST_MAX_PARTS parts, else nil (the caller shows the
-- cylinder). The ghost is scaled by `ghostScale`.
function MarketGoods.ghostTemplate(
	root: any,
	find: (any, string) -> (any, string?),
	speciesId: unknown,
	sizeId: unknown,
	partCount: (any) -> number
): any?
	local id = MarketGoods.goodId(speciesId)
	if id == nil then
		return TreeArt.ghostTemplate(root, find, speciesId, sizeId, partCount)
	end
	local template = find(root, GOODS_PREFIX .. id)
	if template == nil then
		return nil
	end
	local n = partCount(template)
	if n < 1 or n > TreeArt.GHOST_MAX_PARTS then
		return nil
	end
	return template
end

-- CM2-SEASON2-a: the ghost's scale, as placed: a good by size (GoodsScale), a tree as TreeArt.ghostScale.
function MarketGoods.ghostScale(speciesId: unknown, sizeId: unknown, artHeight: number, season: string?): number
	if MarketGoods.goodId(speciesId, season) ~= nil then
		return GameConfig.MarketSeason.GoodsScale[TreeArt.sizeOf(sizeId)]
	end
	return TreeArt.ghostScale(sizeId, artHeight)
end

-- The first Goods/<GoodId> path in SpeciesOrder order that `find` does not return; nil when all exist.
function MarketGoods.firstMissing(root: any, find: (any, string) -> (any, string?)): string?
	for _, speciesId in GameConfig.SpeciesOrder do
		local good = MarketGoods.Goods[speciesId]
		if good ~= nil then
			local artPath = GOODS_PREFIX .. good.id
			if find(root, artPath) == nil then
				return artPath
			end
		end
	end
	return nil
end

return MarketGoods
