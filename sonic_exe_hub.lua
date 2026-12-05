-- SONIC.EXE HUB | Keyless | 7 Tabs
-- Mobile touch & Luminal-compatible Roblox Luau script
-- Icon Asset: rbxassetid://58081101

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ChatService = game:GetService("Chat")
local TextChatService = game:GetService("TextChatService")
local Camera = workspace.CurrentCamera

local localPlayer = Players.LocalPlayer
local connections = {}
local activeHighlights = {}
local savedTransparencies = {}
local noclipConn = nil
local fpsSamples = {}
local customTagGui = nil
local rtxInstances = {}
local savedLighting = nil

local SONIC_EXE_ICON = "rbxassetid://58081101"
local SONIC_EXE_THUMB = "rbxthumb://type=Asset&id=58081101&w=150&h=150"

local function getGuiParent()
	local ok, result = pcall(function()
		if typeof(gethui) == "function" then
			return gethui()
		end
		return game:GetService("CoreGui")
	end)
	if ok and result then
		return result
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()
if guiParent:FindFirstChild("SonicExeHubGui") then
	guiParent.SonicExeHubGui:Destroy()
end

local state = {
	-- Tab 1: Combat
	aimbotEnabled = false,
	smoothness = 25, -- 1 to 100
	fovSize = 120, -- 1 to 350
	silentAimEnabled = false,
	hitChance = 75, -- 1 to 100

	-- Tab 2: Movement
	cframeSpeedEnabled = false,
	cframeSpeed = 20, -- 1 to 100
	normalSpeedEnabled = false,
	speedBoost = 32, -- 1 to 500

	-- Tab 3: Visual
	espEnabled = false,
	espColorMode = "Red", -- "Rainbow", "Red", "Blue", "Yellow", "Green"

	-- Tab 4: Key Pass (Keyless + Free Trial 1 Day)
	keylessEnabled = true,
	trialActive = true,
	trialExpiresAt = os.time() + 86400,

	-- Tab 5: ??? (Movement extras + Client Display/Username Spoof)
	flyEnabled = false,
	flySpeed = 60, -- 1 to 500
	infJumpEnabled = false,
	noclipEnabled = false,
	fakeBubbleChatEnabled = true,
	fakeBubbleText = "I am Sonic.exe!",
	clientInvisible = false,
	spoofDisplayName = localPlayer.DisplayName,
	spoofUsername = localPlayer.Name,

	-- Tab 6: Shaders
	nightTimeEnabled = false,
	shadowsEnabled = true,
	rtxEnabled = false,

	-- Tab 7: FPS Unlocker
	fpsCounterEnabled = true,
	fpsCap = 60, -- 1 to 60
	fpsUnlockerPreset = 60, -- 1, 20, 60, 120

	menuOpen = true
}

local function getCharacterParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function applyFpsLimit(targetFps)
	local num = tonumber(targetFps)
	if not num then return end
	pcall(function()
		if typeof(setfpscap) == "function" then
			setfpscap(num)
		elseif typeof(set_fps_cap) == "function" then
			set_fps_cap(num)
		end
	end)
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SonicExeHubGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

-- FOV Circle
local fovCircle = Instance.new("Frame")
fovCircle.Name = "SonicExeFovCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.BackgroundTransparency = 1
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(state.fovSize * 2, state.fovSize * 2)
fovCircle.Visible = false
fovCircle.Parent = screenGui

Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(255, 45, 70)
fovStroke.Thickness = 2
fovStroke.Transparency = 0.25
fovStroke.Parent = fovCircle

-- FPS Counter Pill (1-60 display)
local fpsHud = Instance.new("Frame")
fpsHud.Name = "FpsHud"
fpsHud.AnchorPoint = Vector2.new(1, 0)
fpsHud.Position = UDim2.new(1, -14, 0, 14)
fpsHud.Size = UDim2.fromOffset(92, 30)
fpsHud.BackgroundColor3 = Color3.fromRGB(16, 12, 24)
fpsHud.Visible = state.fpsCounterEnabled
fpsHud.Parent = screenGui
Instance.new("UICorner", fpsHud).CornerRadius = UDim.new(0, 8)

local fpsHudStroke = Instance.new("UIStroke")
fpsHudStroke.Color = Color3.fromRGB(255, 45, 70)
fpsHudStroke.Thickness = 1.5
fpsHudStroke.Parent = fpsHud

local fpsHudLabel = Instance.new("TextLabel")
fpsHudLabel.BackgroundTransparency = 1
fpsHudLabel.Size = UDim2.fromScale(1, 1)
fpsHudLabel.Font = Enum.Font.GothamBlack
fpsHudLabel.Text = "FPS: 60"
fpsHudLabel.TextColor3 = Color3.fromRGB(255, 235, 240)
fpsHudLabel.TextSize = 12
fpsHudLabel.Parent = fpsHud

local function applyExeIcon(parent, fallbackText, textSize)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = SONIC_EXE_ICON
	img.ScaleType = Enum.ScaleType.Crop
	img.Parent = parent
	Instance.new("UICorner", img).CornerRadius = UDim.new(1, 0)

	local fallback = Instance.new("TextLabel")
	fallback.BackgroundTransparency = 1
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.Font = Enum.Font.GothamBlack
	fallback.Text = fallbackText or "EXE"
	fallback.TextColor3 = Color3.fromRGB(255, 55, 80)
	fallback.TextSize = textSize or 16
	fallback.Visible = false
	fallback.Parent = parent

	task.delay(1.2, function()
		if img and img.Parent and not img.IsLoaded then
			img.Image = SONIC_EXE_THUMB
			task.delay(1.2, function()
				if img and img.Parent and not img.IsLoaded then
					img.Visible = false
					fallback.Visible = true
				end
			end)
		end
	end)

	return img
end

local function makeDraggable(target, handle)
	handle = handle or target
	local dragging = false
	local dragStart = Vector2.zero
	local startPos = target.Position

	table.insert(connections, handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = target.Position
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))

	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

-- Client-only Fake Bubble Chat
local function showClientBubbleChat(messageText)
	if not state.fakeBubbleChatEnabled then return end
	local trimmed = tostring(messageText or "")
	if trimmed == "" then return end

	local char = getCharacterParts()
	if not char then return end
	local adorneePart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	if not adorneePart then return end

	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService and TextChatService.BubbleChatConfiguration then
			TextChatService:DisplayBubble(adorneePart, trimmed)
			return
		end
	end)

	pcall(function()
		ChatService:Chat(adorneePart, trimmed, Enum.ChatColor.Red)
	end)

	local oldBubble = adorneePart:FindFirstChild("SonicExeClientBubble")
	if oldBubble then oldBubble:Destroy() end

	local bill = Instance.new("BillboardGui")
	bill.Name = "SonicExeClientBubble"
	bill.Adornee = adorneePart
	bill.Size = UDim2.fromOffset(185, 42)
	bill.StudsOffset = Vector3.new(0, 2.9, 0)
	bill.AlwaysOnTop = true
	bill.Parent = adorneePart

	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.new(1, -10, 1, -6)
	pill.BackgroundColor3 = Color3.fromRGB(24, 12, 22)
	pill.Parent = bill
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 45, 70)
	stroke.Thickness = 2
	stroke.Parent = pill

	local txt = Instance.new("TextLabel")
	txt.BackgroundTransparency = 1
	txt.Size = UDim2.fromScale(1, 1)
	txt.Font = Enum.Font.GothamBold
	txt.Text = trimmed
	txt.TextColor3 = Color3.fromRGB(255, 225, 230)
	txt.TextScaled = true
	txt.Parent = pill

	task.delay(4, function()
		if bill and bill.Parent then
			bill:Destroy()
		end
	end)
end

-- Client-only Invisible
local function setClientInvisible(enabled)
	local char = localPlayer.Character
	if not char then return end

	if enabled then
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("BasePart") then
				if savedTransparencies[obj] == nil then
					savedTransparencies[obj] = obj.LocalTransparencyModifier
				end
				obj.LocalTransparencyModifier = 1
			elseif obj:IsA("Decal") or obj:IsA("Texture") then
				if savedTransparencies[obj] == nil then
					savedTransparencies[obj] = obj.Transparency
				end
				obj.Transparency = 1
			end
		end
	else
		for obj, prev in pairs(savedTransparencies) do
			if obj and obj.Parent then
				if obj:IsA("BasePart") then
					obj.LocalTransparencyModifier = 0
				elseif obj:IsA("Decal") or obj:IsA("Texture") then
					obj.Transparency = prev
				end
			end
		end
		table.clear(savedTransparencies)
	end
end

-- Client-side DisplayName & Username spoof
local function applyClientIdentitySpoof()
	pcall(function()
		localPlayer.DisplayName = state.spoofDisplayName
	end)

	local char = localPlayer.Character
	if not char then return end
	local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	if not head then return end

	if customTagGui and customTagGui.Parent then
		customTagGui:Destroy()
	end

	local tag = Instance.new("BillboardGui")
	tag.Name = "SonicExeLocalTag"
	tag.Adornee = head
	tag.Size = UDim2.fromOffset(200, 40)
	tag.StudsOffset = Vector3.new(0, 3.6, 0)
	tag.AlwaysOnTop = false
	tag.Parent = head

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBlack
	lbl.Text = string.format("%s (@%s)", tostring(state.spoofDisplayName), tostring(state.spoofUsername))
	lbl.TextColor3 = Color3.fromRGB(255, 65, 90)
	lbl.TextStrokeTransparency = 0.2
	lbl.TextScaled = true
	lbl.Parent = tag

	customTagGui = tag
end

-- Shaders (Night Time, Shadows, RTX)
local function captureLightingOnce()
	if savedLighting then return end
	savedLighting = {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		GlobalShadows = Lighting.GlobalShadows,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		FogEnd = Lighting.FogEnd,
		FogColor = Lighting.FogColor
	}
end

local function clearRtxEffects()
	for _, inst in ipairs(rtxInstances) do
		if inst and inst.Parent then
			inst:Destroy()
		end
	end
	table.clear(rtxInstances)
end

local function applyShaders()
	captureLightingOnce()
	Lighting.GlobalShadows = state.shadowsEnabled

	if state.nightTimeEnabled then
		Lighting.ClockTime = 0.5
		Lighting.Brightness = 0.35
		Lighting.Ambient = Color3.fromRGB(22, 18, 42)
		Lighting.OutdoorAmbient = Color3.fromRGB(16, 14, 34)
	elseif not state.rtxEnabled then
		Lighting.ClockTime = savedLighting.ClockTime
		Lighting.Brightness = savedLighting.Brightness
		Lighting.Ambient = savedLighting.Ambient
		Lighting.OutdoorAmbient = savedLighting.OutdoorAmbient
	end

	clearRtxEffects()
	if state.rtxEnabled then
		if not state.nightTimeEnabled then
			Lighting.ClockTime = 17.6
			Lighting.Brightness = 2.4
		end
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "SonicExeRtxColor"
		cc.Contrast = 0.18
		cc.Saturation = 0.22
		cc.TintColor = Color3.fromRGB(255, 232, 224)
		cc.Parent = Lighting

		local bloom = Instance.new("BloomEffect")
		bloom.Name = "SonicExeRtxBloom"
		bloom.Intensity = 0.55
		bloom.Size = 24
		bloom.Threshold = 1.15
		bloom.Parent = Lighting

		local atmo = Instance.new("Atmosphere")
		atmo.Name = "SonicExeRtxAtmo"
		atmo.Density = 0.28
		atmo.Offset = 0.15
		atmo.Glare = 0.35
		atmo.Haze = 1.4
		atmo.Parent = Lighting

		table.insert(rtxInstances, cc)
		table.insert(rtxInstances, bloom)
		table.insert(rtxInstances, atmo)
	end
end

-- Floating Mobile Toggle Ball
local toggleBall = Instance.new("TextButton")
toggleBall.Name = "SonicExeToggleBall"
toggleBall.AnchorPoint = Vector2.new(0.5, 0.5)
toggleBall.BackgroundColor3 = Color3.fromRGB(24, 14, 38)
toggleBall.Position = UDim2.new(0.08, 0, 0.5, 0)
toggleBall.Size = UDim2.fromOffset(60, 60)
toggleBall.Text = ""
toggleBall.AutoButtonColor = false
toggleBall.Parent = screenGui

Instance.new("UICorner", toggleBall).CornerRadius = UDim.new(1, 0)
local ballStroke = Instance.new("UIStroke")
ballStroke.Color = Color3.fromRGB(255, 45, 70)
ballStroke.Thickness = 3
ballStroke.Parent = toggleBall
applyExeIcon(toggleBall, "EXE", 18)
makeDraggable(toggleBall)

-- Main Window (Mobile-friendly 348x415)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 12, 24)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(348, 415)
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)
local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(255, 45, 70)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local bgGrad = Instance.new("UIGradient")
bgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 16, 48)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(18, 13, 30)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(45, 10, 22))
})
bgGrad.Rotation = 135
bgGrad.Parent = mainFrame

-- Header
local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(28, 15, 42)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local headerStroke = Instance.new("UIStroke")
headerStroke.Color = Color3.fromRGB(255, 45, 70)
headerStroke.Thickness = 1.5
headerStroke.Parent = header

local headerIconHolder = Instance.new("Frame")
headerIconHolder.AnchorPoint = Vector2.new(0, 0.5)
headerIconHolder.Position = UDim2.new(0, 10, 0.5, 0)
headerIconHolder.Size = UDim2.fromOffset(28, 28)
headerIconHolder.BackgroundColor3 = Color3.fromRGB(16, 12, 24)
headerIconHolder.Parent = header
Instance.new("UICorner", headerIconHolder).CornerRadius = UDim.new(1, 0)
applyExeIcon(headerIconHolder, "EXE", 11)

local headerTitle = Instance.new("TextLabel")
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(44, 0)
headerTitle.Size = UDim2.new(1, -124, 1, 0)
headerTitle.Font = Enum.Font.GothamBlack
headerTitle.Text = "SONIC.EXE HUB"
headerTitle.TextColor3 = Color3.fromRGB(255, 55, 80)
headerTitle.TextSize = 16
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = header

local keylessTag = Instance.new("TextLabel")
keylessTag.BackgroundColor3 = Color3.fromRGB(255, 45, 70)
keylessTag.Position = UDim2.new(1, -76, 0.5, -11)
keylessTag.Size = UDim2.fromOffset(64, 22)
keylessTag.Font = Enum.Font.GothamBlack
keylessTag.Text = "KEYLESS"
keylessTag.TextColor3 = Color3.fromRGB(255, 255, 255)
keylessTag.TextSize = 10
keylessTag.Parent = header
Instance.new("UICorner", keylessTag).CornerRadius = UDim.new(0, 6)

makeDraggable(mainFrame, header)

table.insert(connections, toggleBall.MouseButton1Click:Connect(function()
	state.menuOpen = not state.menuOpen
	if state.menuOpen then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(348, 415)
		}):Play()
	else
		local t = TweenService:Create(mainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(10, 10)
		})
		t:Play()
		t.Completed:Connect(function()
			if not state.menuOpen then
				mainFrame.Visible = false
			end
		end)
	end
end))

-- Tab Bar (All 7 Tabs)
local tabBar = Instance.new("ScrollingFrame")
tabBar.Name = "TabBar"
tabBar.BackgroundColor3 = Color3.fromRGB(12, 9, 18)
tabBar.BorderSizePixel = 0
tabBar.Position = UDim2.fromOffset(8, 50)
tabBar.Size = UDim2.new(1, -16, 0, 36)
tabBar.ScrollBarThickness = 3
tabBar.ScrollBarImageColor3 = Color3.fromRGB(255, 45, 70)
tabBar.ScrollingDirection = Enum.ScrollingDirection.X
tabBar.CanvasSize = UDim2.new(0, 0, 0, 0)
tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
tabBar.Parent = mainFrame
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 8)

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
tabLayout.Padding = UDim.new(0, 5)
tabLayout.Parent = tabBar

local tabPad = Instance.new("UIPadding")
tabPad.PaddingLeft = UDim.new(0, 4)
tabPad.PaddingRight = UDim.new(0, 4)
tabPad.Parent = tabBar

local pagesHolder = Instance.new("Frame")
pagesHolder.Name = "PagesHolder"
pagesHolder.BackgroundTransparency = 1
pagesHolder.Position = UDim2.fromOffset(8, 94)
pagesHolder.Size = UDim2.new(1, -16, 1, -102)
pagesHolder.Parent = mainFrame

local pages = {}
local tabButtons = {}

local function createPage(tabKey)
	local page = Instance.new("ScrollingFrame")
	page.Name = "Page_" .. tabKey
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Size = UDim2.fromScale(1, 1)
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = Color3.fromRGB(255, 45, 70)
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = pagesHolder

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = page

	pages[tabKey] = page
	return page
end

local function selectTab(tabKey)
	for k, page in pairs(pages) do
		page.Visible = (k == tabKey)
	end
	for k, btn in pairs(tabButtons) do
		local active = (k == tabKey)
		btn.BackgroundColor3 = active and Color3.fromRGB(255, 45, 70) or Color3.fromRGB(32, 22, 46)
		btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(225, 210, 240)
	end
end

local function createTabButton(tabKey, displayText, widthPx, order)
	local btn = Instance.new("TextButton")
	btn.Name = "Tab_" .. tabKey
	btn.LayoutOrder = order
	btn.Size = UDim2.fromOffset(widthPx, 28)
	btn.BackgroundColor3 = Color3.fromRGB(32, 22, 46)
	btn.Font = Enum.Font.GothamBold
	btn.Text = displayText
	btn.TextColor3 = Color3.fromRGB(225, 210, 240)
	btn.TextSize = 11
	btn.AutoButtonColor = false
	btn.Parent = tabBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	btn.MouseButton1Click:Connect(function()
		selectTab(tabKey)
	end)

	tabButtons[tabKey] = btn
	createPage(tabKey)
end

-- Reusable UI Controls
local function addToggle(parent, labelText, defaultValue, onChanged)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromRGB(28, 19, 40)
	row.Size = UDim2.new(1, 0, 0, 42)
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 35, 65)
	stroke.Thickness = 1
	stroke.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.Size = UDim2.new(0.7, -12, 1, 0)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(250, 240, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local btn = Instance.new("TextButton")
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.Position = UDim2.new(1, -10, 0.5, 0)
	btn.Size = UDim2.fromOffset(70, 28)
	btn.Font = Enum.Font.GothamBlack
	btn.TextSize = 12
	btn.AutoButtonColor = false
	btn.Parent = row
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	local current = defaultValue
	local function refresh()
		if current then
			btn.Text = "ON"
			btn.BackgroundColor3 = Color3.fromRGB(255, 45, 70)
			btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			btn.Text = "OFF"
			btn.BackgroundColor3 = Color3.fromRGB(48, 34, 68)
			btn.TextColor3 = Color3.fromRGB(205, 190, 225)
		end
	end
	refresh()

	btn.MouseButton1Click:Connect(function()
		current = not current
		refresh()
		onChanged(current)
	end)
end

local function addSlider(parent, labelText, minVal, maxVal, defaultVal, onChanged)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(28, 19, 40)
	card.Size = UDim2.new(1, 0, 0, 56)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 35, 65)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(0.7, -12, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(250, 240, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local valLbl = Instance.new("TextLabel")
	valLbl.BackgroundTransparency = 1
	valLbl.AnchorPoint = Vector2.new(1, 0)
	valLbl.Position = UDim2.new(1, -12, 0, 5)
	valLbl.Size = UDim2.fromOffset(66, 18)
	valLbl.Font = Enum.Font.GothamBlack
	valLbl.Text = tostring(defaultVal)
	valLbl.TextColor3 = Color3.fromRGB(255, 75, 95)
	valLbl.TextSize = 12
	valLbl.TextXAlignment = Enum.TextXAlignment.Right
	valLbl.Parent = card

	local track = Instance.new("TextButton")
	track.BackgroundColor3 = Color3.fromRGB(13, 9, 20)
	track.Position = UDim2.fromOffset(12, 31)
	track.Size = UDim2.new(1, -24, 0, 16)
	track.Text = ""
	track.AutoButtonColor = false
	track.Parent = card
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(255, 45, 70)
	fill.Size = UDim2.new(math.clamp((defaultVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local sliding = false
	local function setFromInput(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local value = math.floor(minVal + ((maxVal - minVal) * alpha) + 0.5)
		local snapped = math.clamp((value - minVal) / (maxVal - minVal), 0, 1)
		fill.Size = UDim2.new(snapped, 0, 1, 0)
		valLbl.Text = tostring(value)
		onChanged(value)
	end

	table.insert(connections, track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			setFromInput(input)
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromInput(input)
		end
	end))

	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = false
		end
	end))
end

local function addSelectorRow(parent, labelText, options, defaultVal, onSelect)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(28, 19, 40)
	card.Size = UDim2.new(1, 0, 0, 74)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 35, 65)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 6)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(250, 240, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(8, 30)
	grid.Size = UDim2.new(1, -16, 0, 34)
	grid.Parent = card

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 4)
	list.Parent = grid

	local chosen = defaultVal
	local buttons = {}

	local function refresh()
		for opt, b in pairs(buttons) do
			local active = (opt == chosen)
			b.BackgroundColor3 = active and Color3.fromRGB(255, 45, 70) or Color3.fromRGB(48, 34, 68)
			b.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(220, 205, 235)
		end
	end

	for _, opt in ipairs(options) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1 / #options, -4, 1, 0)
		b.Font = Enum.Font.GothamBold
		b.Text = tostring(opt)
		b.TextSize = 10
		b.AutoButtonColor = false
		b.Parent = grid
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

		b.MouseButton1Click:Connect(function()
			chosen = opt
			refresh()
			onSelect(opt)
		end)

		buttons[opt] = b
	end

	refresh()
end

local function addTextInputAction(parent, labelText, placeholder, initialText, buttonText, onApply)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(28, 19, 40)
	card.Size = UDim2.new(1, 0, 0, 82)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 35, 65)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(250, 240, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local box = Instance.new("TextBox")
	box.BackgroundColor3 = Color3.fromRGB(13, 9, 20)
	box.Position = UDim2.fromOffset(10, 27)
	box.Size = UDim2.new(1, -94, 0, 42)
	box.Font = Enum.Font.Gotham
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Color3.fromRGB(145, 128, 170)
	box.Text = initialText or ""
	box.TextColor3 = Color3.fromRGB(255, 250, 255)
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.Parent = card
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	local actBtn = Instance.new("TextButton")
	actBtn.BackgroundColor3 = Color3.fromRGB(255, 45, 70)
	actBtn.Position = UDim2.new(1, -78, 0, 27)
	actBtn.Size = UDim2.fromOffset(68, 42)
	actBtn.Font = Enum.Font.GothamBlack
	actBtn.Text = buttonText
	actBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	actBtn.TextSize = 11
	actBtn.AutoButtonColor = false
	actBtn.Parent = card
	Instance.new("UICorner", actBtn).CornerRadius = UDim.new(0, 6)

	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			onApply(box.Text)
		end
	end)

	actBtn.MouseButton1Click:Connect(function()
		onApply(box.Text)
	end)
end

local function addInfoCard(parent, titleText, bodyText)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(28, 19, 40)
	card.Size = UDim2.new(1, 0, 0, 74)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(120, 35, 65)
	stroke.Thickness = 1
	stroke.Parent = card

	local tLbl = Instance.new("TextLabel")
	tLbl.BackgroundTransparency = 1
	tLbl.Position = UDim2.fromOffset(12, 6)
	tLbl.Size = UDim2.new(1, -24, 0, 20)
	tLbl.Font = Enum.Font.GothamBlack
	tLbl.Text = titleText
	tLbl.TextColor3 = Color3.fromRGB(255, 75, 95)
	tLbl.TextSize = 12
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.Parent = card

	local bLbl = Instance.new("TextLabel")
	bLbl.BackgroundTransparency = 1
	bLbl.Position = UDim2.fromOffset(12, 28)
	bLbl.Size = UDim2.new(1, -24, 0, 38)
	bLbl.Font = Enum.Font.Gotham
	bLbl.Text = bodyText
	bLbl.TextColor3 = Color3.fromRGB(225, 210, 240)
	bLbl.TextSize = 11
	bLbl.TextWrapped = true
	bLbl.TextXAlignment = Enum.TextXAlignment.Left
	bLbl.TextYAlignment = Enum.TextYAlignment.Top
	bLbl.Parent = card

	return bLbl
end

createTabButton("Combat", "Combat", 74, 1)
createTabButton("Movement", "Movement", 84, 2)
createTabButton("Visual", "Visual", 70, 3)
createTabButton("KeyPass", "Key Pass", 80, 4)
createTabButton("Mystery", "???", 62, 5)
createTabButton("Shaders", "Shaders", 78, 6)
createTabButton("FPS", "FPS Unlocker", 94, 7)

local combatPage = pages["Combat"]
addToggle(combatPage, "Aimbot", state.aimbotEnabled, function(v)
	state.aimbotEnabled = v
	fovCircle.Visible = v
end)
addSlider(combatPage, "Smoothness", 1, 100, state.smoothness, function(v)
	state.smoothness = v
end)
addSlider(combatPage, "FOV Size", 1, 350, state.fovSize, function(v)
	state.fovSize = v
	fovCircle.Size = UDim2.fromOffset(math.max(v * 2, 4), math.max(v * 2, 4))
end)
addToggle(combatPage, "Silent Aim", state.silentAimEnabled, function(v)
	state.silentAimEnabled = v
end)
addSlider(combatPage, "Hit Chance", 1, 100, state.hitChance, function(v)
	state.hitChance = v
end)

local movementPage = pages["Movement"]
addToggle(movementPage, "CFrame Speed", state.cframeSpeedEnabled, function(v)
	state.cframeSpeedEnabled = v
end)
addSlider(movementPage, "CFrame", 1, 100, state.cframeSpeed, function(v)
	state.cframeSpeed = v
end)
addToggle(movementPage, "Normal Speed Boost", state.normalSpeedEnabled, function(v)
	state.normalSpeedEnabled = v
	local _, hum = getCharacterParts()
	if hum then
		hum.WalkSpeed = v and state.speedBoost or 16
	end
end)
addSlider(movementPage, "Speed Boost", 1, 500, state.speedBoost, function(v)
	state.speedBoost = v
	local _, hum = getCharacterParts()
	if hum and state.normalSpeedEnabled then
		hum.WalkSpeed = v
	end
end)

local visualPage = pages["Visual"]

local function getEspColor()
	if state.espColorMode == "Rainbow" then
		return Color3.fromHSV((tick() * 0.25) % 1, 1, 1)
	elseif state.espColorMode == "Blue" then
		return Color3.fromRGB(55, 165, 255)
	elseif state.espColorMode == "Yellow" then
		return Color3.fromRGB(255, 224, 35)
	elseif state.espColorMode == "Green" then
		return Color3.fromRGB(55, 235, 95)
	end
	return Color3.fromRGB(255, 45, 70)
end

local function clearEsp()
	for plr, h in pairs(activeHighlights) do
		if h and h.Parent then
			h:Destroy()
		end
		activeHighlights[plr] = nil
	end
end

local function refreshEsp(plr)
	if plr == localPlayer then return end
	local char = plr.Character
	if not state.espEnabled or not char then
		if activeHighlights[plr] then
			activeHighlights[plr]:Destroy()
			activeHighlights[plr] = nil
		end
		return
	end

	local h = activeHighlights[plr]
	if not h or not h.Parent then
		h = Instance.new("Highlight")
		h.Name = "SonicExeESP"
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.FillTransparency = 0.45
		h.OutlineTransparency = 0
		h.Adornee = char
		h.Parent = guiParent
		activeHighlights[plr] = h
	end

	local col = getEspColor()
	h.FillColor = col
	h.OutlineColor = col
end

addToggle(visualPage, "ESP", state.espEnabled, function(v)
	state.espEnabled = v
	if not v then
		clearEsp()
	else
		for _, plr in ipairs(Players:GetPlayers()) do
			refreshEsp(plr)
		end
	end
end)

addSelectorRow(visualPage, "ESP Color", { "Rainbow", "Red", "Blue", "Yellow", "Green" }, state.espColorMode, function(sel)
	state.espColorMode = sel
	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			refreshEsp(plr)
		end
	end
end)

local keyPassPage = pages["Key Pass"]
local trialStatusLabel = addInfoCard(
	keyPassPage,
	"FREE TRIAL (1 DAY)",
	"Keyless access enabled. Free 1-day trial active (24h window)."
)

addToggle(keyPassPage, "Keyless Access", state.keylessEnabled, function(v)
	state.keylessEnabled = v
end)

addToggle(keyPassPage, "1-Day Free Trial", state.trialActive, function(v)
	state.trialActive = v
	if v then
		state.trialExpiresAt = os.time() + 86400
		trialStatusLabel.Text = "1-Day Free Trial active for 24 hours."
	else
		trialStatusLabel.Text = "Trial paused (Keyless remains active)."
	end
end)

local mysteryPage = pages["Mystery"]

addToggle(mysteryPage, "Fly", state.flyEnabled, function(v)
	state.flyEnabled = v
end)

addSlider(mysteryPage, "Fly Speed", 1, 500, state.flySpeed, function(v)
	state.flySpeed = v
end)

addToggle(mysteryPage, "Inf Jump", state.infJumpEnabled, function(v)
	state.infJumpEnabled = v
end)

addToggle(mysteryPage, "Noclip", state.noclipEnabled, function(v)
	state.noclipEnabled = v
	if v and not noclipConn then
		noclipConn = RunService.Stepped:Connect(function()
			local char = localPlayer.Character
			if char then
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then
						part.CanCollide = false
					end
				end
			end
		end)
	elseif not v and noclipConn then
		noclipConn:Disconnect()
		noclipConn = nil
	end
end)

addToggle(mysteryPage, "Fake Bubble Roblox Chat", state.fakeBubbleChatEnabled, function(v)
	state.fakeBubbleChatEnabled = v
end)

addTextInputAction(mysteryPage, "Fake Bubble Chat (Client Only)", "Type anything...", state.fakeBubbleText, "SEND", function(msg)
	state.fakeBubbleText = msg
	showClientBubbleChat(msg)
end)

addToggle(mysteryPage, "Invisible (Client Only)", state.clientInvisible, function(v)
	state.clientInvisible = v
	setClientInvisible(v)
end)

addTextInputAction(mysteryPage, "Change Display Name (Client)", "Type display name...", state.spoofDisplayName, "SET", function(val)
	if val and val ~= "" then
		state.spoofDisplayName = val
		applyClientIdentitySpoof()
	end
end)

addTextInputAction(mysteryPage, "Change Username (Client Spoof)", "Type any username...", state.spoofUsername, "SET", function(val)
	if val and val ~= "" then
		state.spoofUsername = val
		applyClientIdentitySpoof()
	end
end)

local shadersPage = pages["Shaders"]

addToggle(shadersPage, "Night Time", state.nightTimeEnabled, function(v)
	state.nightTimeEnabled = v
	applyShaders()
end)

addToggle(shadersPage, "Shadows", state.shadowsEnabled, function(v)
	state.shadowsEnabled = v
	applyShaders()
end)

addToggle(shadersPage, "RTX", state.rtxEnabled, function(v)
	state.rtxEnabled = v
	applyShaders()
end)

local fpsPage = pages["FPS"]

addToggle(fpsPage, "FPS Count (1-60)", state.fpsCounterEnabled, function(v)
	state.fpsCounterEnabled = v
	fpsHud.Visible = v
end)

addSlider(fpsPage, "FPS Cap", 1, 60, state.fpsCap, function(v)
	state.fpsCap = v
	applyFpsLimit(v)
end)

addSelectorRow(fpsPage, "FPS Unlocker", { 1, 20, 60, 120 }, state.fpsUnlockerPreset, function(preset)
	state.fpsUnlockerPreset = preset
	applyFpsLimit(preset)
end)

selectTab("Combat")
applyFpsLimit(state.fpsCap)

table.insert(connections, UserInputService.JumpRequest:Connect(function()
	if state.infJumpEnabled then
		local _, hum = getCharacterParts()
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end))

local function getClosestTargetInFov()
	local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
	local bestPart = nil
	local bestDist = state.fovSize

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and head then
				local pos, onScreen = Camera:WorldToViewportPoint(head.Position)
				if onScreen and pos.Z > 0 then
					local dist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
					if dist <= bestDist then
						bestDist = dist
						bestPart = head
					end
				end
			end
		end
	end

	return bestPart
end

local function getSilentAimTarget()
	if not state.silentAimEnabled then return nil end
	if math.random(1, 100) > state.hitChance then
		return nil
	end
	return getClosestTargetInFov()
end

pcall(function()
	if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			local method = getnamecallmethod()
			if state.silentAimEnabled and not checkcaller() and self == workspace and (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "Raycast") then
				local targetPart = getSilentAimTarget()
				if targetPart then
					local args = { ... }
					if method == "Raycast" and typeof(args[1]) == "Vector3" then
						args[2] = (targetPart.Position - args[1]).Unit * 500
						return oldNamecall(self, unpack(args))
					end
				end
			end
			return oldNamecall(self, ...)
		end)
	end
end)

table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.clamp(dt, 0.001, 0.25)
	local _, hum, hrp = getCharacterParts()

	if state.fpsCounterEnabled then
		table.insert(fpsSamples, 1 / clampedDt)
		if #fpsSamples > 15 then
			table.remove(fpsSamples, 1)
		end
		local sum = 0
		for _, v in ipairs(fpsSamples) do
			sum += v
		end
		local avgFps = math.clamp(math.floor((sum / #fpsSamples) + 0.5), 1, 60)
		fpsHudLabel.Text = "FPS: " .. tostring(avgFps)
	end

	if hum and state.normalSpeedEnabled and hum.WalkSpeed ~= state.speedBoost then
		hum.WalkSpeed = state.speedBoost
	end

	if state.cframeSpeedEnabled and hum and hrp and hum.MoveDirection.Magnitude > 0 then
		hrp.CFrame = hrp.CFrame + (hum.MoveDirection.Unit * (state.cframeSpeed * 0.05) * (math.clamp(clampedDt, 0.001, 0.05) * 60))
	end

	if state.flyEnabled and hum and hrp then
		local move = hum.MoveDirection
		local upDown = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then upDown += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then upDown -= 1 end
		local vel = (move * state.flySpeed) + Vector3.new(0, upDown * state.flySpeed, 0)
		hrp.AssemblyLinearVelocity = vel
		hrp.CFrame = hrp.CFrame + (vel * math.clamp(clampedDt, 0.001, 0.05))
	end

	if state.clientInvisible then
		setClientInvisible(true)
	end

	if state.aimbotEnabled then
		local targetPart = getClosestTargetInFov()
		if targetPart then
			local alpha = math.clamp(state.smoothness / 100, 0.02, 1)
			local targetCf = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
			Camera.CFrame = Camera.CFrame:Lerp(targetCf, alpha)
		end
	end

	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= localPlayer then
				if state.espColorMode == "Rainbow" and activeHighlights[plr] then
					local col = getEspColor()
					activeHighlights[plr].FillColor = col
					activeHighlights[plr].OutlineColor = col
				elseif not activeHighlights[plr] then
					refreshEsp(plr)
				end
			end
		end
	end
end))

table.insert(connections, localPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	if state.clientInvisible then
		setClientInvisible(true)
	end
	if state.spoofDisplayName ~= localPlayer.DisplayName or state.spoofUsername ~= localPlayer.Name then
		applyClientIdentitySpoof()
	end
end))

table.insert(connections, Players.PlayerAdded:Connect(function(plr)
	table.insert(connections, plr.CharacterAdded:Connect(function()
		task.wait(0.25)
		if state.espEnabled then
			refreshEsp(plr)
		end
	end))
end))

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= localPlayer then
		table.insert(connections, plr.CharacterAdded:Connect(function()
			task.wait(0.25)
			if state.espEnabled then
				refreshEsp(plr)
			end
		end))
	end
end
