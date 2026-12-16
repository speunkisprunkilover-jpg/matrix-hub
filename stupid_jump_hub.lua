-- STUPID JUMP HUB | Jump for Countries
-- Mobile touch, Delta & Luminal compatible Roblox Luau script

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local HUB_ICON_ASSET = "rbxassetid://9048447998"
local HUB_ICON_THUMB = "rbxthumb://type=Asset&id=9048447998&w=150&h=150"

local connections = {}
local countryHighlights = {}
local countryBillboards = {}

local function getGuiParent()
	local ok, res = pcall(function()
		if typeof(gethui) == "function" then
			return gethui()
		end
		return game:GetService("CoreGui")
	end)
	if ok and res then
		return res
	end
	return localPlayer:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()
if guiParent:FindFirstChild("StupidJumpHubGui") then
	guiParent.StupidJumpHubGui:Destroy()
end

local state = {
	menuOpen = true,

	-- Tab 1: Movement
	normalSpeedEnabled = false,
	normalSpeedBoost = 16, -- 0-500
	cframeEnabled = false,
	cframeSpeed = 25, -- 0-600
	jumpBoostEnabled = false,
	jumpBoostPower = 50, -- 10-500
	infJumpEnabled = false,

	-- Tab 2: Visual
	espCountries = false
}

local function getCharParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function applyWalkSpeed()
	local _, hum = getCharParts()
	if not hum then return end
	hum.WalkSpeed = state.normalSpeedEnabled and state.normalSpeedBoost or 16
end

local function applyJumpPower()
	local _, hum = getCharParts()
	if not hum then return end
	hum.UseJumpPower = true
	hum.JumpPower = state.jumpBoostEnabled and state.jumpBoostPower or 50
end

local function getPrimaryPart(inst)
	if not inst or not inst.Parent then return nil end
	if inst:IsA("BasePart") then
		return inst
	elseif inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	elseif inst:IsA("Folder") then
		return inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function isCountryCandidate(inst)
	if not inst or not inst.Parent then return false end
	if localPlayer.Character and inst:IsDescendantOf(localPlayer.Character) then
		return false
	end

	local lowerName = string.lower(inst.Name)
	if string.find(lowerName, "country")
		or string.find(lowerName, "nation")
		or string.find(lowerName, "stage")
		or string.find(lowerName, "zone")
		or string.find(lowerName, "checkpoint")
		or string.find(lowerName, "flag")
		or string.find(lowerName, "island")
		or string.find(lowerName, "platform")
	then
		local part = getPrimaryPart(inst)
		if part and part.Size.Magnitude >= 8 then
			return true, part
		end
	end

	return false, nil
end

local function clearCountryEsp()
	for key, h in pairs(countryHighlights) do
		if h and h.Parent then
			h:Destroy()
		end
		countryHighlights[key] = nil
	end
	for key, b in pairs(countryBillboards) do
		if b and b.Parent then
			b:Destroy()
		end
		countryBillboards[key] = nil
	end
end

local function syncCountryEsp()
	if not state.espCountries then
		clearCountryEsp()
		return
	end

	local seen = {}
	for _, obj in ipairs(Workspace:GetDescendants()) do
		local ok, part = isCountryCandidate(obj)
		if ok and part then
			local key = tostring(part:GetDebugId())
			seen[key] = true

			if not countryHighlights[key] or not countryHighlights[key].Parent then
				local h = Instance.new("Highlight")
				h.Name = "StupidJumpCountryEsp"
				h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				h.FillTransparency = 0.55
				h.OutlineTransparency = 0
				h.FillColor = Color3.fromRGB(0, 220, 255)
				h.OutlineColor = Color3.fromRGB(255, 225, 65)
				h.Adornee = obj:IsA("Model") and obj or part
				h.Parent = guiParent
				countryHighlights[key] = h
			end

			if not countryBillboards[key] or not countryBillboards[key].Parent then
				local bill = Instance.new("BillboardGui")
				bill.Name = "StupidJumpCountryTag"
				bill.Adornee = part
				bill.Size = UDim2.fromOffset(150, 26)
				bill.StudsOffset = Vector3.new(0, (part.Size.Y * 0.5) + 4, 0)
				bill.AlwaysOnTop = true
				bill.Parent = guiParent

				local tag = Instance.new("TextLabel")
				tag.BackgroundColor3 = Color3.fromRGB(16, 22, 46)
				tag.BackgroundTransparency = 0.15
				tag.Size = UDim2.fromScale(1, 1)
				tag.Font = Enum.Font.GothamBlack
				tag.Text = obj.Name
				tag.TextColor3 = Color3.fromRGB(255, 225, 65)
				tag.TextSize = 11
				tag.TextScaled = false
				tag.Parent = bill
				Instance.new("UICorner", tag).CornerRadius = UDim.new(0, 6)

				local stroke = Instance.new("UIStroke")
				stroke.Color = Color3.fromRGB(0, 220, 255)
				stroke.Thickness = 1.2
				stroke.Parent = tag

				countryBillboards[key] = bill
			end
		end
	end

	for key, h in pairs(countryHighlights) do
		if not seen[key] then
			if h and h.Parent then h:Destroy() end
			countryHighlights[key] = nil
		end
	end

	for key, b in pairs(countryBillboards) do
		if not seen[key] then
			if b and b.Parent then b:Destroy() end
			countryBillboards[key] = nil
		end
	end
end

-- ScreenGui & Custom Design
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "StupidJumpHubGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local function attachIcon(parent, fallbackText, textSize)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = HUB_ICON_ASSET
	img.ScaleType = Enum.ScaleType.Crop
	img.Parent = parent
	Instance.new("UICorner", img).CornerRadius = UDim.new(1, 0)

	local fb = Instance.new("TextLabel")
	fb.BackgroundTransparency = 1
	fb.Size = UDim2.fromScale(1, 1)
	fb.Font = Enum.Font.GothamBlack
	fb.Text = fallbackText or "SJ"
	fb.TextColor3 = Color3.fromRGB(255, 225, 65)
	fb.TextSize = textSize or 17
	fb.Visible = false
	fb.Parent = parent

	task.delay(1.2, function()
		if img and img.Parent and not img.IsLoaded then
			img.Image = HUB_ICON_THUMB
			task.delay(1.2, function()
				if img and img.Parent and not img.IsLoaded then
					img.Visible = false
					fb.Visible = true
				end
			end)
		end
	end)
end

local function makeDraggable(target, handle, onTap)
	handle = handle or target
	local dragging = false
	local dragged = false
	local dragStart = Vector2.zero
	local startPos = target.Position

	table.insert(connections, handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragged = false
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = target.Position
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			if delta.Magnitude > 6 then
				dragged = true
			end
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
			if dragging and not dragged and typeof(onTap) == "function" then
				onTap()
			end
			dragging = false
		end
	end))
end

local mainFrame = Instance.new("Frame")
mainFrame.Name = "StupidJumpWindow"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(14, 18, 38)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(344, 410)
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(255, 225, 65)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local mainGrad = Instance.new("UIGradient")
mainGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 48, 82)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(14, 18, 38)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(48, 22, 74))
})
mainGrad.Rotation = 135
mainGrad.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(22, 34, 74)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local headerGrad = Instance.new("UIGradient")
headerGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 185, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 195, 35))
})
headerGrad.Parent = header

local headerIcon = Instance.new("Frame")
headerIcon.AnchorPoint = Vector2.new(0, 0.5)
headerIcon.Position = UDim2.new(0, 10, 0.5, 0)
headerIcon.Size = UDim2.fromOffset(28, 28)
headerIcon.BackgroundColor3 = Color3.fromRGB(14, 18, 38)
headerIcon.Parent = header
Instance.new("UICorner", headerIcon).CornerRadius = UDim.new(1, 0)
attachIcon(headerIcon, "SJ", 12)

local headerTitle = Instance.new("TextLabel")
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(44, 0)
headerTitle.Size = UDim2.new(1, -124, 1, 0)
headerTitle.Font = Enum.Font.GothamBlack
headerTitle.Text = "STUPID JUMP"
headerTitle.TextColor3 = Color3.fromRGB(14, 18, 38)
headerTitle.TextSize = 16
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(62, 26)
closeBtn.BackgroundColor3 = Color3.fromRGB(14, 18, 38)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "CLOSE"
closeBtn.TextColor3 = Color3.fromRGB(255, 225, 65)
closeBtn.TextSize = 11
closeBtn.AutoButtonColor = false
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.BackgroundColor3 = Color3.fromRGB(10, 14, 30)
tabBar.Position = UDim2.fromOffset(8, 50)
tabBar.Size = UDim2.new(1, -16, 0, 34)
tabBar.Parent = mainFrame
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 8)

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabBar

local tabPad = Instance.new("UIPadding")
tabPad.PaddingTop = UDim.new(0, 3)
tabPad.PaddingBottom = UDim.new(0, 3)
tabPad.PaddingLeft = UDim.new(0, 4)
tabPad.PaddingRight = UDim.new(0, 4)
tabPad.Parent = tabBar

local pagesHolder = Instance.new("Frame")
pagesHolder.Name = "PagesHolder"
pagesHolder.BackgroundTransparency = 1
pagesHolder.Position = UDim2.fromOffset(8, 90)
pagesHolder.Size = UDim2.new(1, -16, 1, -98)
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
	page.ScrollBarImageColor3 = Color3.fromRGB(0, 220, 255)
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = pagesHolder

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	pages[name] = page
	return page
end

local function selectTab(name)
	for tabName, page in pairs(pages) do
		page.Visible = (tabName == name)
	end
	for tabName, btn in pairs(tabButtons) do
		local active = (tabName == name)
		btn.BackgroundColor3 = active and Color3.fromRGB(255, 225, 65) or Color3.fromRGB(24, 34, 70)
		btn.TextColor3 = active and Color3.fromRGB(14, 18, 38) or Color3.fromRGB(220, 234, 255)
	end
end

local function createTab(name, order)
	local btn = Instance.new("TextButton")
	btn.Name = name .. "Tab"
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0.5, -5, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(24, 34, 70)
	btn.Font = Enum.Font.GothamBlack
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(220, 234, 255)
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

local function addToggle(parent, text, initialVal, onChanged)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromRGB(20, 30, 62)
	row.Size = UDim2.new(1, 0, 0, 42)
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0, 185, 255)
	stroke.Thickness = 1
	stroke.Transparency = 0.35
	stroke.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.Size = UDim2.new(0.7, -12, 1, 0)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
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

	local current = initialVal
	local function paint()
		if current then
			btn.Text = "ON"
			btn.BackgroundColor3 = Color3.fromRGB(255, 225, 65)
			btn.TextColor3 = Color3.fromRGB(14, 18, 38)
		else
			btn.Text = "OFF"
			btn.BackgroundColor3 = Color3.fromRGB(34, 48, 92)
			btn.TextColor3 = Color3.fromRGB(195, 210, 240)
		end
	end
	paint()

	btn.MouseButton1Click:Connect(function()
		current = not current
		paint()
		onChanged(current)
	end)
end

local function addSlider(parent, text, minVal, maxVal, initialVal, onChanged)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(20, 30, 62)
	card.Size = UDim2.new(1, 0, 0, 56)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0, 185, 255)
	stroke.Thickness = 1
	stroke.Transparency = 0.35
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(0.72, -12, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local numLbl = Instance.new("TextLabel")
	numLbl.BackgroundTransparency = 1
	numLbl.AnchorPoint = Vector2.new(1, 0)
	numLbl.Position = UDim2.new(1, -12, 0, 5)
	numLbl.Size = UDim2.fromOffset(64, 18)
	numLbl.Font = Enum.Font.GothamBlack
	numLbl.Text = tostring(initialVal)
	numLbl.TextColor3 = Color3.fromRGB(255, 225, 65)
	numLbl.TextSize = 12
	numLbl.TextXAlignment = Enum.TextXAlignment.Right
	numLbl.Parent = card

	local track = Instance.new("TextButton")
	track.BackgroundColor3 = Color3.fromRGB(10, 14, 30)
	track.Position = UDim2.fromOffset(12, 31)
	track.Size = UDim2.new(1, -24, 0, 16)
	track.Text = ""
	track.AutoButtonColor = false
	track.Parent = card
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(0, 220, 255)
	fill.Size = UDim2.new(math.clamp((initialVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local sliding = false
	local function updateFromInput(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor(minVal + ((maxVal - minVal) * alpha) + 0.5)
		local snapped = math.clamp((v - minVal) / (maxVal - minVal), 0, 1)
		fill.Size = UDim2.new(snapped, 0, 1, 0)
		numLbl.Text = tostring(v)
		onChanged(v)
	end

	table.insert(connections, track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			updateFromInput(input)
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			updateFromInput(input)
		end
	end))

	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			sliding = false
		end
	end))
end

createTab("Movement", 1)
createTab("Visual", 2)

-- Tab 1: Movement
local movementPage = pages["Movement"]

addToggle(movementPage, "Normal Speed Boost", state.normalSpeedEnabled, function(v)
	state.normalSpeedEnabled = v
	applyWalkSpeed()
end)

addSlider(movementPage, "Normal Speed Boost (0-500)", 0, 500, state.normalSpeedBoost, function(v)
	state.normalSpeedBoost = v
	if state.normalSpeedEnabled then
		applyWalkSpeed()
	end
end)

addToggle(movementPage, "CFrame Speed", state.cframeEnabled, function(v)
	state.cframeEnabled = v
end)

addSlider(movementPage, "Cframe (0-600)", 0, 600, state.cframeSpeed, function(v)
	state.cframeSpeed = v
end)

addToggle(movementPage, "Jump Boost", state.jumpBoostEnabled, function(v)
	state.jumpBoostEnabled = v
	applyJumpPower()
end)

addSlider(movementPage, "Jump Boost (10-500)", 10, 500, state.jumpBoostPower, function(v)
	state.jumpBoostPower = v
	if state.jumpBoostEnabled then
		applyJumpPower()
	end
end)

addToggle(movementPage, "Inf Jump", state.infJumpEnabled, function(v)
	state.infJumpEnabled = v
end)

-- Tab 2: Visual
local visualPage = pages["Visual"]

addToggle(visualPage, "Esp Countries", state.espCountries, function(v)
	state.espCountries = v
	syncCountryEsp()
end)

selectTab("Movement")

-- Draggable Floating Icon that Opens & Closes the GUI
local toggleIcon = Instance.new("TextButton")
toggleIcon.Name = "StupidJumpToggleIcon"
toggleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
toggleIcon.BackgroundColor3 = Color3.fromRGB(20, 30, 62)
toggleIcon.Position = UDim2.new(0.08, 0, 0.5, 0)
toggleIcon.Size = UDim2.fromOffset(60, 60)
toggleIcon.Text = ""
toggleIcon.AutoButtonColor = false
toggleIcon.Parent = screenGui
Instance.new("UICorner", toggleIcon).CornerRadius = UDim.new(1, 0)

local iconStroke = Instance.new("UIStroke")
iconStroke.Color = Color3.fromRGB(255, 225, 65)
iconStroke.Thickness = 2.5
iconStroke.Parent = toggleIcon
attachIcon(toggleIcon, "SJ", 18)

local function setGuiVisible(open)
	state.menuOpen = open
	if open then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(344, 410)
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
end

makeDraggable(toggleIcon, toggleIcon, function()
	setGuiVisible(not state.menuOpen)
end)

makeDraggable(mainFrame, header)

closeBtn.MouseButton1Click:Connect(function()
	setGuiVisible(false)
end)

-- Infinite Jump
table.insert(connections, UserInputService.JumpRequest:Connect(function()
	if state.infJumpEnabled then
		local _, hum = getCharParts()
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end))

-- Main Loop
local countryScanTimer = 0
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.clamp(dt, 0.001, 0.05)
	local _, hum, hrp = getCharParts()

	if state.normalSpeedEnabled and hum and hum.WalkSpeed ~= state.normalSpeedBoost then
		hum.WalkSpeed = state.normalSpeedBoost
	end

	if state.jumpBoostEnabled and hum then
		hum.UseJumpPower = true
		if hum.JumpPower ~= state.jumpBoostPower then
			hum.JumpPower = state.jumpBoostPower
		end
	end

	if state.cframeEnabled and hum and hrp and hum.MoveDirection.Magnitude > 0 then
		hrp.CFrame = hrp.CFrame + (hum.MoveDirection.Unit * (state.cframeSpeed * 0.035) * (clampedDt * 60))
	end

	if state.espCountries then
		countryScanTimer += clampedDt
		if countryScanTimer >= 0.6 then
			countryScanTimer = 0
			syncCountryEsp()
		end
	end
end))

table.insert(connections, localPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	if state.normalSpeedEnabled then applyWalkSpeed() end
	if state.jumpBoostEnabled then applyJumpPower() end
end))
