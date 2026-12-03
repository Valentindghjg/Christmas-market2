--!nonstrict
-- CM2-UI1: scans the sources for UI values that must come from UiTheme and for references to the
-- third-party UI pack (Swarve Essential UI Pack, removed from the repo). Prints file:line per hit; exit 1 on any.
-- Run: lune run tests/tools/ui_scan.luau
local fs = require("@lune/fs")
local process = require("@lune/process")

local function listLua(dir: string, out: { string })
	for _, name in ipairs(fs.readDir(dir)) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			listLua(path, out)
		elseif string.match(name, "%.lua$") then
			table.insert(out, path)
		end
	end
end

local function lines(path: string): { string }
	local result = {}
	for line in string.gmatch(fs.readFile(path) .. "\n", "([^\n]*)\n") do
		table.insert(result, line)
	end
	return result
end

local hits = 0
local function hit(path: string, number: number, why: string, line: string)
	hits += 1
	print(string.format("%s:%d: %s: %s", path, number, why, (string.gsub(line, "^%s+", ""))))
end

local clientFiles, srcFiles = {}, {}
listLua("src/client", clientFiles)
listLua("src", srcFiles)

-- Literal colours, fonts and text sizes in the client belong in UiTheme.
local CLIENT_PATTERNS = {
	"Color3%.fromRGB%(%s*%d",
	"Color3%.new%(%s*[%d%.]",
	"Enum%.Font%.",
	"Font%.new%(",
	"TextSize%s*=%s*%d",
}
for _, path in ipairs(clientFiles) do
	for number, line in ipairs(lines(path)) do
		for _, pattern in ipairs(CLIENT_PATTERNS) do
			if string.find(line, pattern) then
				hit(path, number, "literal " .. pattern, line)
			end
		end
		if string.find(line, "rbxassetid", 1, true) then
			hit(path, number, "rbxassetid in client", line)
		end
		if path ~= "src/client/UiKit.lua" and string.find(line, "AutoButtonColor", 1, true) then
			hit(path, number, "AutoButtonColor outside UiKit", line)
		end
	end
end

-- CM2-SHOPVIS amendment 1: a status line made by UiKit.listStatus must not share a parent with a UIGridLayout
-- (the grid would size it as a cell). Per file: the parents of every UIGridLayout, then the listStatus calls.
for _, path in ipairs(clientFiles) do
	local fileLines = lines(path)
	local gridNames: { [string]: boolean } = {}
	local gridParents: { [string]: boolean } = {}
	for _, line in ipairs(fileLines) do
		local name = string.match(line, 'local%s+([%w_]+)%s*=%s*Instance%.new%("UIGridLayout"%)')
		if name then
			gridNames[name] = true
		end
		local owner, parent = string.match(line, "^%s*([%w_]+)%.Parent%s*=%s*([%w_]+)%s*$")
		if owner and parent and gridNames[owner] then
			gridParents[parent] = true
		end
	end
	for number, line in ipairs(fileLines) do
		local parent = string.match(line, "UiKit%.listStatus%(%s*([%w_]+)%s*,")
		if parent and gridParents[parent] then
			hit(path, number, "listStatus under a UIGridLayout", line)
		end
	end
end

-- Asset IDs of the third-party pack must not appear in src.
-- The pack files were removed from the repo (CM2-CLEAN1); its asset IDs stay listed here.
local packIds = {}
for _, id in ipairs({
	"100506345795869",
	"100627035489276",
	"101335357428300",
	"102978147512911",
	"103598277905609",
	"105351427848376",
	"108336300645944",
	"110828187234554",
	"115624555582768",
	"116523829948125",
	"11702779517",
	"119496692548587",
	"120342677944790",
	"120692375639753",
	"126698472806052",
	"127981244153803",
	"130412104971687",
	"131343092776040",
	"131708002708097",
	"131798641019550",
	"138297996642417",
	"138787751104353",
	"139223624814827",
	"139418228897608",
	"139800881181209",
	"140489335105298",
	"15961470200",
	"72230557461051",
	"77319404533832",
	"82312491077959",
	"85077398338133",
	"86216771097425",
	"87326447332057",
	"87652362787600",
	"88353043959572",
	"88442833509532",
	"92958786684902",
	"94539448210782",
	"97493315422791",
}) do
	packIds[id] = true
end
for _, path in ipairs(srcFiles) do
	for number, line in ipairs(lines(path)) do
		if string.find(string.lower(line), "swarve", 1, true) then
			hit(path, number, "swarve", line)
		end
		for digits in string.gmatch(line, "%d%d%d%d%d%d%d+") do
			if packIds[digits] then
				hit(path, number, "pack asset id " .. digits, line)
			end
		end
	end
end
for number, line in ipairs(lines("src/shared/UiTheme.lua")) do
	if string.find(line, "rbxassetid", 1, true) then
		hit("src/shared/UiTheme.lua", number, "rbxassetid in UiTheme", line)
	end
end

print(string.format("[UI-SCAN] %d hit(s) in %d client files, %d src files", hits, #clientFiles, #srcFiles))
if hits > 0 then
	process.exit(1)
end
