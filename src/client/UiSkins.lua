--!strict
-- CM2-VIBE4c: preloads the UI v2 skin images and tells which ones are usable. A piece is ready only after
-- ContentProvider:PreloadAsync reported Success for it; until then (or for ever, if it failed or its id is 0
-- or UiAssets.Enabled is false) every control keeps its flat code look.
local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiAssets = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiAssets"))

local UiSkins = {}

local started = false
local done = false
local ready: { [string]: boolean } = {}
local listed: { string } = {}
local listeners: { () -> () } = {}

local function finish()
	done = true
	local pending = listeners
	listeners = {}
	for _, listener in ipairs(pending) do
		task.spawn(listener)
	end
end

-- Starts the preload once; later calls do nothing.
function UiSkins.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local byContent: { [string]: string } = {}
		local list: { string } = {}
		for name in pairs(UiAssets.Pieces) do
			local content = UiAssets.content(name)
			if content then
				byContent[content] = name
				table.insert(list, content)
				table.insert(listed, name)
			end
		end
		table.sort(listed)
		if #list > 0 then
			pcall(function()
				ContentProvider:PreloadAsync(list, function(contentId: string, status: Enum.AssetFetchStatus)
					local name = byContent[contentId]
					if name then
						ready[name] = status == Enum.AssetFetchStatus.Success
					end
				end)
			end)
		end
		finish()
	end)
end

function UiSkins.ready(name: string): boolean
	return ready[name] == true
end

-- The image content of a ready piece, else nil.
function UiSkins.content(name: string): string?
	if ready[name] ~= true then
		return nil
	end
	return UiAssets.content(name)
end

-- Calls fn when the preload is over (at once if it already is).
function UiSkins.onReady(fn: () -> ())
	if done then
		task.spawn(fn)
		return
	end
	table.insert(listeners, fn)
end

function UiSkins.report(): { done: boolean, ready: number, failed: { string } }
	local count = 0
	local failed: { string } = {}
	for _, name in ipairs(listed) do
		if ready[name] == true then
			count += 1
		else
			table.insert(failed, name)
		end
	end
	return { done = done, ready = count, failed = failed }
end

return UiSkins
