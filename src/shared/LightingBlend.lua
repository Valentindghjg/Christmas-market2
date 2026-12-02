--!strict
-- Day -> Night look blend (CM2-VIBE1, docs/plans/CM2-VIBE1.md). Pure: colours are { r, g, b } 0-255
-- arrays; the client (DayNight.client.lua) turns them into Color3 and writes the Lighting objects.
local GameConfig = require(script.Parent.GameConfig)

local LightingBlend = {}

export type Values = { [string]: { [string]: number | { number } } }

local Config = GameConfig.Lighting

-- Day and Night must name the same targets and keys, or a blend would leave a property behind.
for target, dayValues in pairs(Config.Day) do
	local nightValues = (Config.Night :: any)[target]
	for key in pairs(dayValues :: any) do
		assert(
			nightValues ~= nil and nightValues[key] ~= nil,
			"GameConfig.Lighting Day/Night keys differ: " .. target .. "." .. key
		)
	end
end
for target, nightValues in pairs(Config.Night) do
	local dayValues = (Config.Day :: any)[target]
	for key in pairs(nightValues :: any) do
		assert(
			dayValues ~= nil and dayValues[key] ~= nil,
			"GameConfig.Lighting Day/Night keys differ: " .. target .. "." .. key
		)
	end
end

-- CM2-STORM: every storm delta names a numeric Day key, so withStorm never adds a target.
local StormConfig = GameConfig.Storm
for target, deltas in pairs(StormConfig.Lighting) do
	local dayValues = (Config.Day :: any)[target]
	for key, delta in pairs(deltas :: any) do
		assert(
			type(delta) == "number" and dayValues ~= nil and type(dayValues[key]) == "number",
			"GameConfig.Storm.Lighting key missing in Lighting.Day: " .. target .. "." .. key
		)
	end
end

local function mix(day: number, night: number, blend: number): number
	return day + (night - day) * blend
end

-- Every target and property of the blended look at `blend` (0 = day, 1 = night).
function LightingBlend.values(blend: number): Values
	blend = math.clamp(blend, 0, 1)
	local result: Values = {}
	for target, dayValues in pairs(Config.Day :: any) do
		local nightValues = (Config.Night :: any)[target]
		local out: { [string]: number | { number } } = {}
		for key, dayValue in pairs(dayValues) do
			local nightValue = nightValues[key]
			if type(dayValue) == "table" then
				local color = {}
				for channel = 1, 3 do
					color[channel] = math.floor(mix(dayValue[channel], nightValue[channel], blend) + 0.5)
				end
				out[key] = color
			else
				out[key] = mix(dayValue, nightValue, blend)
			end
		end
		result[target] = out
	end
	return result
end

-- The look `values` with the snowstorm deltas (GameConfig.Storm.Lighting) added at `stormBlend`
-- (0 = none, 1 = full storm); returns a deep copy. Atmosphere Density stays within
-- [0, AtmosphereMaxDensity], Glare and Haze at or above 0.
function LightingBlend.withStorm(values: Values, stormBlend: number): Values
	local result: Values = {}
	for target, properties in pairs(values) do
		local out: { [string]: number | { number } } = {}
		for key, value in pairs(properties) do
			out[key] = if type(value) == "table" then table.clone(value) else value
		end
		result[target] = out
	end
	local weight = math.clamp(stormBlend, 0, 1)
	for target, deltas in pairs(StormConfig.Lighting :: any) do
		local out = result[target]
		if out ~= nil then
			for key, delta in pairs(deltas) do
				local value = out[key]
				if type(value) == "number" and type(delta) == "number" then
					out[key] = value + delta * weight
				end
			end
		end
	end
	local atmosphere = result.CM2Atmosphere
	if atmosphere ~= nil then
		local density = atmosphere.Density
		if type(density) == "number" then
			atmosphere.Density = math.clamp(density, 0, StormConfig.AtmosphereMaxDensity)
		end
		for _, key in { "Glare", "Haze" } do
			local value = atmosphere[key]
			if type(value) == "number" then
				atmosphere[key] = math.max(0, value)
			end
		end
	end
	return result
end

-- Bloom and SunRays are on at quality 0 (Automatic) and from EffectsMinQualityLevel (as GameConfig.snowRate).
function LightingBlend.effectsOn(qualityLevel: number): boolean
	return qualityLevel < 1 or qualityLevel >= Config.EffectsMinQualityLevel
end

return LightingBlend
