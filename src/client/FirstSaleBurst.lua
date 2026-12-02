--!strict
-- First sale burst (CM2-ONB3B, docs/plans/CM2-ONB3B.md): coins that fly to the cash pill, one Cash
-- sound, confetti, and the cash figure rolling up. UiController triggers it when the server sets
-- FirstSaleAt. Non-interactive overlay without text; every piece is destroyed after its tween. Fixed
-- piece counts. PROVISIONAL design.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiTheme = require(Shared:WaitForChild("UiTheme"))
local UiKit = require(script.Parent:WaitForChild("UiKit") :: ModuleScript)
local Effects = require(script.Parent:WaitForChild("Effects") :: ModuleScript)

local CONFIG = UiTheme.FirstSaleBurst
local OVERLAY_NAME = "FirstSaleBurst"

local FirstSaleBurst = {}

local rng = Random.new()
local overlay: Frame? = nil
local rollConnection: RBXScriptConnection? = nil

local function overlayIn(gui: ScreenGui): Frame
	local current = overlay
	if current ~= nil and current.Parent == gui then
		return current
	end
	local frame = Instance.new("Frame")
	frame.Name = OVERLAY_NAME
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Active = false
	frame.Interactable = false
	frame.ZIndex = CONFIG.zIndex
	frame.Parent = gui
	overlay = frame
	return frame
end

local function piece(parent: Frame, name: string, size: Vector2, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(size.X, size.Y)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.Interactable = false
	frame.ZIndex = CONFIG.zIndex
	frame.Parent = parent
	return frame
end

local function spawnCoin(parent: Frame, cashPill: GuiObject)
	local coin =
		piece(parent, "Coin", Vector2.new(CONFIG.coinSize, CONFIG.coinSize), UiKit.Colors[CONFIG.coinColorName])
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = coin
	coin.Position = UDim2.fromScale(0.5, 0.55)

	local angle = rng:NextNumber(0, 2 * math.pi)
	local distance = rng:NextNumber(CONFIG.spreadMin, CONFIG.spreadMax)
	local spread = TweenService:Create(
		coin,
		TweenInfo.new(CONFIG.spreadSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, math.cos(angle) * distance, 0.55, math.sin(angle) * distance) }
	)
	spread.Completed:Once(function()
		if coin.Parent == nil then
			return
		end
		-- The pill's centre in the overlay's own space, read when the coin flies.
		local centre = cashPill.AbsolutePosition + cashPill.AbsoluteSize / 2 - parent.AbsolutePosition
		local fly = TweenService:Create(
			coin,
			TweenInfo.new(CONFIG.flySeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{ Position = UDim2.fromOffset(centre.X, centre.Y) }
		)
		fly.Completed:Once(function()
			coin:Destroy()
		end)
		fly:Play()
	end)
	spread:Play()
end

local function spawnConfetti(parent: Frame)
	local sizeRange = CONFIG.confettiSize
	local size = Vector2.new(rng:NextInteger(sizeRange[1], sizeRange[2]), rng:NextInteger(sizeRange[1], sizeRange[2]))
	local names = CONFIG.confettiColorNames
	local color = UiKit.Colors[names[rng:NextInteger(1, #names)]]
	local confetti = piece(parent, "Confetti", size, color)
	confetti.Position = UDim2.fromScale(rng:NextNumber(), 0)
	local spin = if rng:NextInteger(0, 1) == 0 then -360 else 360
	local fall = TweenService:Create(
		confetti,
		TweenInfo.new(CONFIG.confettiSeconds, Enum.EasingStyle.Linear),
		{ Position = UDim2.fromScale(confetti.Position.X.Scale, 1), Rotation = spin }
	)
	fall.Completed:Once(function()
		confetti:Destroy()
	end)
	fall:Play()
end

-- Coins, the Cash sound and confetti, once. `cashPill` is the coins' target.
function FirstSaleBurst.burst(gui: ScreenGui, cashPill: GuiObject)
	local parent = overlayIn(gui)
	parent:ClearAllChildren()
	Effects.play("Cash")
	for _ = 1, CONFIG.coins do
		spawnCoin(parent, cashPill)
	end
	for _ = 1, CONFIG.confetti do
		spawnConfetti(parent)
	end
end

local function writeCash(label: TextLabel, value: number)
	label.Text = UiKit.localizedFormat("hudCash", UiTheme.formatMoney(value))
end

-- Rolls the label's figure from `from` to `to`; at the end it shows final() (a number) or `to`.
function FirstSaleBurst.roll(label: TextLabel, from: number, to: number, final: () -> number?)
	if rollConnection ~= nil then
		rollConnection:Disconnect()
		rollConnection = nil
	end
	writeCash(label, from)
	local startedAt = os.clock()
	local connection: RBXScriptConnection
	connection = RunService.RenderStepped:Connect(function()
		local elapsed = os.clock() - startedAt
		if elapsed >= CONFIG.rollSeconds then
			connection:Disconnect()
			if rollConnection == connection then
				rollConnection = nil
			end
			local last = final()
			writeCash(label, if type(last) == "number" then last else to)
			return
		end
		writeCash(label, UiTheme.rolledValue(from, to, elapsed / CONFIG.rollSeconds))
	end)
	rollConnection = connection
end

function FirstSaleBurst.isRolling(): boolean
	return rollConnection ~= nil
end

-- Stops a running roll and clears the overlay's pieces.
function FirstSaleBurst.cancel()
	if rollConnection ~= nil then
		rollConnection:Disconnect()
		rollConnection = nil
	end
	if overlay ~= nil then
		overlay:ClearAllChildren()
	end
end

function FirstSaleBurst.pieceCount(): number
	if overlay == nil then
		return 0
	end
	return #overlay:GetChildren()
end

return FirstSaleBurst
