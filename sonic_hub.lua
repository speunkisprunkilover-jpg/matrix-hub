-- SONIC HUB | Key: "SONIC"
-- Designed for mobile touch & Luminal-style Roblox Luau execution

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Camera = workspace.CurrentCamera

local localPlayer = Players.LocalPlayer
local connections = {}
local activeHighlights = {}

-- Safe UI parent helper for executors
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
if guiParent:FindFirstChild("SonicHubGui") then
	guiParent.SonicHubGui:Destroy()
end

-- Hub State
local state = {
	aimbotEnabled = false,
	smoothness = 25, -- 1 to 100 (higher = snappier)
	fovSize = 120, -- 1 to 350
	silentAimEnabled = false,
	hitChance = 75, -- 1 to 100
	cframeSpeedEnabled = false,
	cframeSpeed = 20, -- 1 to 100
	normalSpeedEnabled = false,
	speedBoost = 32, -- 1 to 500
	espEnabled = false,
	espColorMode = "Red", -- "Rainbow", "Red", "Blue", "Yellow"
	menuOpen = true
}

local function getCharacterParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SonicHubGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

-- FOV Circle Visual
local fovCircle = Instance.new("Frame")
fovCircle.Name = "FovCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.BackgroundTransparency = 1
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(state.fovSize * 2, state.fovSize * 2)
fovCircle.Visible = false
fovCircle.Parent = screenGui

local fovCorner = Instance.new("UICorner")
fovCorner.CornerRadius = UDim.new(1, 0)
fovCorner.Parent = fovCircle

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(255, 220, 0)
fovStroke.Thickness = 2
fovStroke.Transparency = 0.25
fovStroke.Parent = fovCircle

-- Helper: Make any frame or button draggable on touch & mouse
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

--------------------------------------------------------------------------------
-- MAIN HUB BUILDER (After Key = "SONIC")
--------------------------------------------------------------------------------
local function buildMainHub()
	-- Floating Mobile Toggle Ball
	local toggleBall = Instance.new("TextButton")
	toggleBall.Name = "SonicToggleBall"
	toggleBall.AnchorPoint = Vector2.new(0.5, 0.5)
	toggleBall.BackgroundColor3 = Color3.fromRGB(0, 72, 210)
	toggleBall.Position = UDim2.new(0.08, 0, 0.5, 0)
	toggleBall.Size = UDim2.fromOffset(56, 56)
	toggleBall.Font = Enum.Font.GothamBlack
	toggleBall.Text = "S"
	toggleBall.TextColor3 = Color3.fromRGB(255, 220, 0)
	toggleBall.TextSize = 24
	toggleBall.AutoButtonColor = false
	toggleBall.Parent = screenGui

	Instance.new("UICorner", toggleBall).CornerRadius = UDim.new(1, 0)
	local ballStroke = Instance.new("UIStroke")
	ballStroke.Color = Color3.fromRGB(255, 220, 0)
	ballStroke.Thickness = 2.5
	ballStroke.Parent = toggleBall

	makeDraggable(toggleBall)

	-- Main Window (Mobile-friendly 340x390)
	local mainFrame = Instance.new("Frame")
	mainFrame.Name = "MainFrame"
	mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	mainFrame.BackgroundColor3 = Color3.fromRGB(8, 22, 58)
	mainFrame.BorderSizePixel = 0
	mainFrame.Position = UDim2.fromScale(0.5, 0.5)
	mainFrame.Size = UDim2.fromOffset(340, 390)
	mainFrame.ClipsDescendants = true
	mainFrame.Parent = screenGui

	Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)
	local mainStroke = Instance.new("UIStroke")
	mainStroke.Color = Color3.fromRGB(0, 185, 255)
	mainStroke.Thickness = 2.5
	mainStroke.Parent = mainFrame

	local bgGradient = Instance.new("UIGradient")
	bgGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 36, 98)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(5, 13, 36))
	})
	bgGradient.Rotation = 135
	bgGradient.Parent = mainFrame

	-- Top Header
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.BackgroundColor3 = Color3.fromRGB(0, 56, 168)
	header.BorderSizePixel = 0
	header.Size = UDim2.new(1, 0, 0, 44)
	header.Parent = mainFrame

	Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

	local headerTitle = Instance.new("TextLabel")
	headerTitle.BackgroundTransparency = 1
	headerTitle.Position = UDim2.fromOffset(14, 0)
	headerTitle.Size = UDim2.new(1, -60, 1, 0)
	headerTitle.Font = Enum.Font.GothamBlack
	headerTitle.Text = "SONIC HUB"
	headerTitle.TextColor3 = Color3.fromRGB(255, 220, 0)
	headerTitle.TextSize = 18
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.Parent = header

	local badge = Instance.new("TextLabel")
	badge.BackgroundColor3 = Color3.fromRGB(255, 220, 0)
	badge.Position = UDim2.new(1, -68, 0.5, -11)
	badge.Size = UDim2.fromOffset(56, 22)
	badge.Font = Enum.Font.GothamBold
	badge.Text = "MOBILE"
	badge.TextColor3 = Color3.fromRGB(8, 22, 58)
	badge.TextSize = 11
	badge.Parent = header
	Instance.new("UICorner", badge).CornerRadius = UDim.new(0, 6)

	makeDraggable(mainFrame, header)

	-- Toggle Ball Open/Close
	table.insert(connections, toggleBall.MouseButton1Click:Connect(function()
		state.menuOpen = not state.menuOpen
		if state.menuOpen then
			mainFrame.Visible = true
			mainFrame.Size = UDim2.fromOffset(10, 10)
			TweenService:Create(mainFrame, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(340, 390)
			}):Play()
		else
			local closeTween = TweenService:Create(mainFrame, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = UDim2.fromOffset(10, 10)
			})
			closeTween:Play()
			closeTween.Completed:Connect(function()
				if not state.menuOpen then
					mainFrame.Visible = false
				end
			end)
		end
	end))

	-- Tab Bar (3 Tabs: Combat, Movement, Visual)
	local tabBar = Instance.new("Frame")
	tabBar.Name = "TabBar"
	tabBar.BackgroundColor3 = Color3.fromRGB(7, 19, 52)
	tabBar.BorderSizePixel = 0
	tabBar.Position = UDim2.fromOffset(10, 52)
	tabBar.Size = UDim2.new(1, -20, 0, 36)
	tabBar.Parent = mainFrame
	Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 8)

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabBar

	local tabPad = Instance.new("UIPadding")
	tabPad.PaddingTop = UDim.new(0, 4)
	tabPad.PaddingBottom = UDim.new(0, 4)
	tabPad.PaddingLeft = UDim.new(0, 4)
	tabPad.PaddingRight = UDim.new(0, 4)
	tabPad.Parent = tabBar

	-- Pages Container
	local pagesHolder = Instance.new("Frame")
	pagesHolder.Name = "PagesHolder"
	pagesHolder.BackgroundTransparency = 1
	pagesHolder.Position = UDim2.fromOffset(10, 96)
	pagesHolder.Size = UDim2.new(1, -20, 1, -106)
	pagesHolder.Parent = mainFrame

	local pages = {}
	local tabButtons = {}

	local function createPage(name)
		local page = Instance.new("ScrollingFrame")
		page.Name = name .. "Page"
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.Size = UDim2.fromScale(1, 1)
		page.ScrollBarThickness = 4
		page.ScrollBarImageColor3 = Color3.fromRGB(0, 185, 255)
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

		pages[name] = page
		return page
	end

	local function selectTab(name)
		for tabName, page in pairs(pages) do
			page.Visible = (tabName == name)
		end
		for tabName, btn in pairs(tabButtons) do
			local active = (tabName == name)
			btn.BackgroundColor3 = active and Color3.fromRGB(0, 110, 255) or Color3.fromRGB(14, 34, 86)
			btn.TextColor3 = active and Color3.fromRGB(255, 220, 0) or Color3.fromRGB(205, 225, 255)
		end
	end

	local function createTabButton(name, order)
		local btn = Instance.new("TextButton")
		btn.Name = name .. "Tab"
		btn.LayoutOrder = order
		btn.Size = UDim2.new(0.32, -2, 1, 0)
		btn.BackgroundColor3 = Color3.fromRGB(14, 34, 86)
		btn.Font = Enum.Font.GothamBold
		btn.Text = name
		btn.TextColor3 = Color3.fromRGB(205, 225, 255)
		btn.TextSize = 12
		btn.AutoButtonColor = false
		btn.Parent = tabBar
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

		btn.MouseButton1Click:Connect(function()
			selectTab(name)
		end)

		tabButtons[name] = btn
		createPage(name)
	end

	-- UI Element Helpers (Touch-friendly)
	local function addToggle(parent, labelText, defaultValue, onChanged)
		local row = Instance.new("Frame")
		row.BackgroundColor3 = Color3.fromRGB(13, 35, 88)
		row.Size = UDim2.new(1, 0, 0, 42)
		row.Parent = parent
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(0, 130, 220)
		stroke.Thickness = 1
		stroke.Parent = row

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(12, 0)
		lbl.Size = UDim2.new(0.65, -12, 1, 0)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = labelText
		lbl.TextColor3 = Color3.fromRGB(245, 250, 255)
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = row

		local btn = Instance.new("TextButton")
		btn.AnchorPoint = Vector2.new(1, 0.5)
		btn.Position = UDim2.new(1, -10, 0.5, 0)
		btn.Size = UDim2.fromOffset(74, 28)
		btn.Font = Enum.Font.GothamBlack
		btn.TextSize = 12
		btn.AutoButtonColor = false
		btn.Parent = row
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

		local current = defaultValue
		local function refreshVisual()
			if current then
				btn.Text = "ON"
				btn.BackgroundColor3 = Color3.fromRGB(255, 210, 0)
				btn.TextColor3 = Color3.fromRGB(10, 20, 50)
			else
				btn.Text = "OFF"
				btn.BackgroundColor3 = Color3.fromRGB(24, 48, 108)
				btn.TextColor3 = Color3.fromRGB(185, 205, 240)
			end
		end
		refreshVisual()

		btn.MouseButton1Click:Connect(function()
			current = not current
			refreshVisual()
			onChanged(current)
		end)
	end

	local function addSlider(parent, labelText, minVal, maxVal, defaultVal, onChanged)
		local card = Instance.new("Frame")
		card.BackgroundColor3 = Color3.fromRGB(13, 35, 88)
		card.Size = UDim2.new(1, 0, 0, 58)
		card.Parent = parent
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(0, 130, 220)
		stroke.Thickness = 1
		stroke.Parent = card

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(12, 6)
		lbl.Size = UDim2.new(0.68, -12, 0, 20)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = labelText
		lbl.TextColor3 = Color3.fromRGB(245, 250, 255)
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = card

		local valLbl = Instance.new("TextLabel")
		valLbl.BackgroundTransparency = 1
		valLbl.AnchorPoint = Vector2.new(1, 0)
		valLbl.Position = UDim2.new(1, -12, 0, 6)
		valLbl.Size = UDim2.fromOffset(70, 20)
		valLbl.Font = Enum.Font.GothamBlack
		valLbl.Text = tostring(defaultVal)
		valLbl.TextColor3 = Color3.fromRGB(255, 220, 0)
		valLbl.TextSize = 13
		valLbl.TextXAlignment = Enum.TextXAlignment.Right
		valLbl.Parent = card

		local track = Instance.new("TextButton")
		track.BackgroundColor3 = Color3.fromRGB(6, 16, 44)
		track.Position = UDim2.fromOffset(12, 33)
		track.Size = UDim2.new(1, -24, 0, 16)
		track.Text = ""
		track.AutoButtonColor = false
		track.Parent = card
		Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

		local fill = Instance.new("Frame")
		fill.BackgroundColor3 = Color3.fromRGB(0, 195, 255)
		fill.Size = UDim2.new(math.clamp((defaultVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
		fill.Parent = track
		Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

		local sliding = false
		local function setFromInput(input)
			local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local value = math.floor(minVal + ((maxVal - minVal) * alpha) + 0.5)
			local snappedAlpha = (value - minVal) / (maxVal - minVal)
			fill.Size = UDim2.new(math.clamp(snappedAlpha, 0, 1), 0, 1, 0)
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

	local function addColorSelector(parent, labelText, options, defaultOption, onSelect)
		local card = Instance.new("Frame")
		card.BackgroundColor3 = Color3.fromRGB(13, 35, 88)
		card.Size = UDim2.new(1, 0, 0, 74)
		card.Parent = parent
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(0, 130, 220)
		stroke.Thickness = 1
		stroke.Parent = card

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(12, 6)
		lbl.Size = UDim2.new(1, -24, 0, 20)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = labelText
		lbl.TextColor3 = Color3.fromRGB(245, 250, 255)
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = card

		local btnGrid = Instance.new("Frame")
		btnGrid.BackgroundTransparency = 1
		btnGrid.Position = UDim2.fromOffset(10, 32)
		btnGrid.Size = UDim2.new(1, -20, 0, 32)
		btnGrid.Parent = card

		local gridLayout = Instance.new("UIListLayout")
		gridLayout.FillDirection = Enum.FillDirection.Horizontal
		gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		gridLayout.Padding = UDim.new(0, 5)
		gridLayout.Parent = btnGrid

		local chosen = defaultOption
		local optionButtons = {}

		local function updateButtons()
			for optName, b in pairs(optionButtons) do
				local isSelected = (optName == chosen)
				b.BackgroundColor3 = isSelected and Color3.fromRGB(255, 210, 0) or Color3.fromRGB(22, 46, 104)
				b.TextColor3 = isSelected and Color3.fromRGB(10, 20, 50) or Color3.fromRGB(220, 235, 255)
			end
		end

		for _, optName in ipairs(options) do
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1 / #options, -4, 1, 0)
			b.Font = Enum.Font.GothamBold
			b.Text = optName
			b.TextSize = 11
			b.AutoButtonColor = false
			b.Parent = btnGrid
			Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

			b.MouseButton1Click:Connect(function()
				chosen = optName
				updateButtons()
				onSelect(optName)
			end)

			optionButtons[optName] = b
		end

		updateButtons()
	end

	-- Create 3 Tabs
	createTabButton("Combat", 1)
	createTabButton("Movement", 2)
	createTabButton("Visual", 3)

	----------------------------------------------------------------------------
	-- TAB 1: COMBAT
	----------------------------------------------------------------------------
	local combatPage = pages["Combat"]

	addToggle(combatPage, "Aimbot", state.aimbotEnabled, function(val)
		state.aimbotEnabled = val
		fovCircle.Visible = val
	end)

	addSlider(combatPage, "Smoothness", 1, 100, state.smoothness, function(val)
		state.smoothness = val
	end)

	addSlider(combatPage, "FOV Size", 1, 350, state.fovSize, function(val)
		state.fovSize = val
		fovCircle.Size = UDim2.fromOffset(math.max(val * 2, 4), math.max(val * 2, 4))
	end)

	addToggle(combatPage, "Silent Aim", state.silentAimEnabled, function(val)
		state.silentAimEnabled = val
	end)

	addSlider(combatPage, "Hit Chance", 1, 100, state.hitChance, function(val)
		state.hitChance = val
	end)

	----------------------------------------------------------------------------
	-- TAB 2: MOVEMENT
	----------------------------------------------------------------------------
	local movementPage = pages["Movement"]

	addToggle(movementPage, "CFrame Speed", state.cframeSpeedEnabled, function(val)
		state.cframeSpeedEnabled = val
	end)

	addSlider(movementPage, "CFrame", 1, 100, state.cframeSpeed, function(val)
		state.cframeSpeed = val
	end)

	addToggle(movementPage, "Normal Speed Boost", state.normalSpeedEnabled, function(val)
		state.normalSpeedEnabled = val
		local _, hum = getCharacterParts()
		if hum then
			hum.WalkSpeed = val and state.speedBoost or 16
		end
	end)

	addSlider(movementPage, "Speed Boost", 1, 500, state.speedBoost, function(val)
		state.speedBoost = val
		local _, hum = getCharacterParts()
		if hum and state.normalSpeedEnabled then
			hum.WalkSpeed = val
		end
	end)

	----------------------------------------------------------------------------
	-- TAB 3: VISUAL
	----------------------------------------------------------------------------
	local visualPage = pages["Visual"]

	local function getCurrentEspColor()
		if state.espColorMode == "Rainbow" then
			local hue = (tick() * 0.25) % 1
			return Color3.fromHSV(hue, 1, 1)
		elseif state.espColorMode == "Blue" then
			return Color3.fromRGB(0, 170, 255)
		elseif state.espColorMode == "Yellow" then
			return Color3.fromRGB(255, 220, 0)
		end
		return Color3.fromRGB(255, 35, 35)
	end

	local function clearEsp()
		for plr, h in pairs(activeHighlights) do
			if h and h.Parent then
				h:Destroy()
			end
			activeHighlights[plr] = nil
		end
	end

	local function refreshEspForPlayer(plr)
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
			h.Name = "SonicHubESP"
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			h.FillTransparency = 0.45
			h.OutlineTransparency = 0
			h.Adornee = char
			h.Parent =guiParent
			activeHighlights[plr] = h
		end

		local col = getCurrentEspColor()
		h.FillColor = col
		h.OutlineColor = col
	end

	addToggle(visualPage, "ESP", state.espEnabled, function(val)
		state.espEnabled = val
		if not val then
			clearEsp()
		else
			for _, plr in ipairs(Players:GetPlayers()) do
				refreshEspForPlayer(plr)
			end
		end
	end)

	addColorSelector(visualPage, "ESP Color", { "Rainbow", "Red", "Blue", "Yellow" }, state.espColorMode, function(selected)
		state.espColorMode = selected
		if state.espEnabled then
			for _, plr in ipairs(Players:GetPlayers()) do
				refreshEspForPlayer(plr)
			end
		end
	end)

	selectTab("Combat")

	local function getClosestTargetInFov()
		local viewportCenter = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
		local bestPart = nil
		local bestDist = state.fovSize

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= localPlayer and plr.Character then
				local hum = plr.Character:FindFirstChildOfClass("Humanoid")
				local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and head then
					local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
					if onScreen and screenPos.Z > 0 then
						local dist = (Vector2.new(screenPos.X, screenPos.Y) - viewportCenter).Magnitude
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
		local roll = math.random(1, 100)
		if roll > state.hitChance then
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
		local _, hum, hrp = getCharacterParts()
		if hum and state.normalSpeedEnabled and hum.WalkSpeed ~= state.speedBoost then
			hum.WalkSpeed = state.speedBoost
		end

		if state.cframeSpeedEnabled and hum and hrp and hum.MoveDirection.Magnitude > 0 then
			hrp.CFrame = hrp.CFrame + (hum.MoveDirection.Unit * (state.cframeSpeed * 0.05) * math.clamp(dt * 60, 0.1, 2))
		end

		if state.aimbotEnabled then
			local targetPart = getClosestTargetInFov()
			if targetPart then
				local alpha = math.clamp(state.smoothness / 100, 0.02, 1)
				local desiredCFrame = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
				Camera.CFrame = Camera.CFrame:Lerp(desiredCFrame, alpha)
			end
		end

		if state.espEnabled then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= localPlayer then
					if state.espColorMode == "Rainbow" and activeHighlights[plr] then
						local col = getCurrentEspColor()
						activeHighlights[plr].FillColor = col
						activeHighlights[plr].OutlineColor = col
					elseif not activeHighlights[plr] then
						refreshEspForPlayer(plr)
					end
				end
			end
		end
	end))

	table.insert(connections, Players.PlayerAdded:Connect(function(plr)
		table.insert(connections, plr.CharacterAdded:Connect(function()
			task.wait(0.25)
			if state.espEnabled then
				refreshEspForPlayer(plr)
			end
		end))
	end))

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer then
			table.insert(connections, plr.CharacterAdded:Connect(function()
				task.wait(0.25)
				if state.espEnabled then
					refreshEspForPlayer(plr)
				end
			end))
		end
	end
end

local keyCard = Instance.new("Frame")
keyCard.Name = "KeySystemCard"
keyCard.AnchorPoint = Vector2.new(0.5, 0.5)
keyCard.BackgroundColor3 = Color3.fromRGB(9, 25, 66)
keyCard.Position = UDim2.fromScale(0.5, 0.5)
keyCard.Size = UDim2.fromOffset(300, 195)
keyCard.Parent = screenGui
Instance.new("UICorner", keyCard).CornerRadius = UDim.new(0, 14)

local keyStroke = Instance.new("UIStroke")
keyStroke.Color = Color3.fromRGB(255, 220, 0)
keyStroke.Thickness = 2
keyStroke.Parent = keyCard

local keyTitle = Instance.new("TextLabel")
keyTitle.BackgroundTransparency = 1
keyTitle.Position = UDim2.fromOffset(0, 14)
keyTitle.Size = UDim2.new(1, 0, 0, 26)
keyTitle.Font = Enum.Font.GothamBlack
keyTitle.Text = "SONIC HUB KEY"
keyTitle.TextColor3 = Color3.fromRGB(255, 220, 0)
keyTitle.TextSize = 18
keyTitle.Parent = keyCard

local keySub = Instance.new("TextLabel")
keySub.BackgroundTransparency = 1
keySub.Position = UDim2.fromOffset(0, 40)
keySub.Size = UDim2.new(1, 0, 0, 20)
keySub.Font = Enum.Font.Gotham
keySub.Text = "Enter key to unlock"
keySub.TextColor3 = Color3.fromRGB(185, 215, 255)
keySub.TextSize = 12
keySub.Parent = keyCard

local keyBox = Instance.new("TextBox")
keyBox.BackgroundColor3 = Color3.fromRGB(5, 14, 38)
keyBox.Position = UDim2.fromOffset(20, 70)
keyBox.Size = UDim2.new(1, -40, 0, 40)
keyBox.Font = Enum.Font.GothamBold
keyBox.PlaceholderText = "Type key..."
keyBox.PlaceholderColor3 = Color3.fromRGB(110, 135, 185)
keyBox.Text = ""
keyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
keyBox.TextSize = 14
keyBox.ClearTextOnFocus = false
keyBox.Parent = keyCard
Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 8)

local submitBtn = Instance.new("TextButton")
submitBtn.BackgroundColor3 = Color3.fromRGB(0, 115, 255)
submitBtn.Position = UDim2.fromOffset(20, 122)
submitBtn.Size = UDim2.new(1, -40, 0, 42)
submitBtn.Font = Enum.Font.GothamBlack
submitBtn.Text = "UNLOCK HUB"
submitBtn.TextColor3 = Color3.fromRGB(255, 220, 0)
submitBtn.TextSize = 14
submitBtn.AutoButtonColor = false
submitBtn.Parent = keyCard
Instance.new("UICorner", submitBtn).CornerRadius = UDim.new(0, 8)

makeDraggable(keyCard, keyTitle)

submitBtn.MouseButton1Click:Connect(function()
	if string.upper(keyBox.Text) == "SONIC" then
		keyCard:Destroy()
		buildMainHub()
	else
		keySub.Text = "Wrong key. Try again."
		keySub.TextColor3 = Color3.fromRGB(255, 85, 85)
		task.delay(1.5, function()
			if keySub and keySub.Parent then
				keySub.Text = "Enter key to unlock"
				keySub.TextColor3 = Color3.fromRGB(185, 215, 255)
			end
		end)
	end
end)
