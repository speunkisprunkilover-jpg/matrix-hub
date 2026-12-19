-- UNIVERSAL HUB | Movement & Visual Tabs
-- Mobile touch, Delta & Luminal compatible Roblox Luau script

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ChatService = game:GetService("Chat")
local TextChatService = game:GetService("TextChatService")

local localPlayer = Players.LocalPlayer

local connections = {}
local espHighlights = {}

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
if guiParent:FindFirstChild("UniversalHubGui") then
	guiParent.UniversalHubGui:Destroy()
end

local state = {
	menuOpen = false,

	-- Movement Tab
	cframeEnabled = false,
	cframeSpeed = 40, -- 0-500
	antiSnapBackEnabled = false,

	-- Visual Tab
	espEnabled = false,
	espColor = "Rainbow", -- Rainbow, Yellow, Blue, Black, Green, Red
	fakeChatText = "Universal Hub!"
}

local lastIntendedPos = nil
local snapCooldown = 0

local function getCharParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function resolveEspColor()
	if state.espColor == "Yellow" then
		return Color3.fromRGB(255, 225, 55)
	elseif state.espColor == "Blue" then
		return Color3.fromRGB(55, 165, 255)
	elseif state.espColor == "Black" then
		return Color3.fromRGB(18, 18, 22)
	elseif state.espColor == "Green" then
		return Color3.fromRGB(55, 235, 95)
	elseif state.espColor == "Red" then
		return Color3.fromRGB(255, 55, 75)
	end
	return Color3.fromHSV((tick() * 0.28) % 1, 1, 1)
end

local function clearEsp()
	for plr, h in pairs(espHighlights) do
		if h and h.Parent then
			h:Destroy()
		end
		espHighlights[plr] = nil
	end
end

local function syncPlayerEsp(plr)
	if plr == localPlayer then return end
	local char = plr.Character
	if not state.espEnabled or not char then
		if espHighlights[plr] then
			espHighlights[plr]:Destroy()
			espHighlights[plr] = nil
		end
		return
	end

	local h = espHighlights[plr]
	if not h or not h.Parent then
		h = Instance.new("Highlight")
		h.Name = "UniversalHubEsp"
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.FillTransparency = 0.45
		h.OutlineTransparency = 0
		h.Adornee = char
		h.Parent = guiParent
		espHighlights[plr] = h
	end

	local col = resolveEspColor()
	h.Adornee = char
	h.FillColor = col
	h.OutlineColor = col
end

local function sendFakeChat(text)
	local msg = tostring(text or "")
	if string.gsub(msg, "%s+", "") == "" then return end
	state.fakeChatText = msg

	local char = localPlayer.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))

	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local channel = TextChatService:FindFirstChild("TextChannels")
				and (TextChatService.TextChannels:FindFirstChild("RBXGeneral") or TextChatService.TextChannels:FindFirstChildOfClass("TextChannel"))
			if channel and typeof(channel.DisplaySystemMessage) == "function" then
				channel:DisplaySystemMessage(localPlayer.DisplayName .. ": " .. msg)
			end
			if TextChatService.BubbleChatConfiguration and head then
				TextChatService:DisplayBubble(head, msg)
			end
		end
	end)

	pcall(function()
		ChatService:Chat(head, msg, Enum.ChatColor.White)
	end)

	if head then
		local old = head:FindFirstChild("UniversalFakeBubble")
		if old then old:Destroy() end

		local bill = Instance.new("BillboardGui")
		bill.Name = "UniversalFakeBubble"
		bill.Adornee = head
		bill.Size = UDim2.fromOffset(195, 42)
		bill.StudsOffset = Vector3.new(0, 2.8, 0)
		bill.AlwaysOnTop = true
		bill.Parent = head

		local pill = Instance.new("Frame")
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.Position = UDim2.fromScale(0.5, 0.5)
		pill.Size = UDim2.new(1, -8, 1, -6)
		pill.BackgroundColor3 = Color3.fromRGB(16, 22, 48)
		pill.Parent = bill
		Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(0, 225, 255)
		stroke.Thickness = 2
		stroke.Parent = pill

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = msg
		lbl.TextColor3 = Color3.fromRGB(255, 240, 175)
		lbl.TextScaled = true
		lbl.Parent = pill

		task.delay(4.5, function()
			if bill and bill.Parent then
				bill:Destroy()
			end
		end)
	end
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "UniversalHubGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local function makeDraggable(target, handle, onTap)
	handle = handle or target
	target.Active = true
	handle.Active = true

	local activeInput = nil
	local dragged = false
	local dragStart = Vector2.zero
	local startPos = target.Position

	local function isPointer(input)
		return input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
	end

	table.insert(connections, handle.InputBegan:Connect(function(input)
		if activeInput == nil and isPointer(input) then
			activeInput = input
			dragged = false
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = target.Position
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if activeInput and input == activeInput then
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
		if activeInput and input == activeInput then
			local wasTap = not dragged
			activeInput = nil
			if wasTap and typeof(onTap) == "function" then
				onTap()
			end
		end
	end))
end

-- Loading Screen
local loadingFrame = Instance.new("Frame")
loadingFrame.Name = "LoadingScreen"
loadingFrame.AnchorPoint = Vector2.new(0.5, 0.5)
loadingFrame.Position = UDim2.fromScale(0.5, 0.5)
loadingFrame.Size = UDim2.fromOffset(290, 130)
loadingFrame.BackgroundColor3 = Color3.fromRGB(12, 16, 36)
loadingFrame.Active = true
loadingFrame.Parent = screenGui
Instance.new("UICorner", loadingFrame).CornerRadius = UDim.new(0, 14)

local loadStroke = Instance.new("UIStroke")
loadStroke.Color = Color3.fromRGB(0, 225, 255)
loadStroke.Thickness = 2
loadStroke.Parent = loadingFrame

local loadTitle = Instance.new("TextLabel")
loadTitle.BackgroundTransparency = 1
loadTitle.Position = UDim2.fromOffset(16, 18)
loadTitle.Size = UDim2.new(1, -32, 0, 28)
loadTitle.Font = Enum.Font.GothamBlack
loadTitle.Text = "UNIVERSAL HUB"
loadTitle.TextColor3 = Color3.fromRGB(255, 230, 75)
loadTitle.TextSize = 18
loadTitle.Parent = loadingFrame

local loadSub = Instance.new("TextLabel")
loadSub.BackgroundTransparency = 1
loadSub.Position = UDim2.fromOffset(16, 46)
loadSub.Size = UDim2.new(1, -32, 0, 20)
loadSub.Font = Enum.Font.GothamMedium
loadSub.Text = "Loading modules..."
loadSub.TextColor3 = Color3.fromRGB(195, 215, 245)
loadSub.TextSize = 12
loadSub.Parent = loadingFrame

local barBg = Instance.new("Frame")
barBg.Position = UDim2.fromOffset(20, 82)
barBg.Size = UDim2.new(1, -40, 0, 18)
barBg.BackgroundColor3 = Color3.fromRGB(22, 32, 66)
barBg.Parent = loadingFrame
Instance.new("UICorner", barBg).CornerRadius = UDim.new(1, 0)

local barFill = Instance.new("Frame")
barFill.Size = UDim2.new(0, 0, 1, 0)
barFill.BackgroundColor3 = Color3.fromRGB(0, 225, 255)
barFill.Parent = barBg
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1, 0)

-- Main Hub Window
local mainFrame = Instance.new("Frame")
mainFrame.Name = "UniversalHubWindow"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(12, 16, 36)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(348, 425)
mainFrame.ClipsDescendants = true
mainFrame.Visible = false
mainFrame.Active = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(0, 225, 255)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(22, 36, 78)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Active = true
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local headerTitle = Instance.new("TextLabel")
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(14, 0)
headerTitle.Size = UDim2.new(1, -94, 1, 0)
headerTitle.Font = Enum.Font.GothamBlack
headerTitle.Text = "UNIVERSAL HUB"
headerTitle.TextColor3 = Color3.fromRGB(255, 230, 75)
headerTitle.TextSize = 16
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(64, 26)
closeBtn.BackgroundColor3 = Color3.fromRGB(12, 16, 36)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "CLOSE"
closeBtn.TextColor3 = Color3.fromRGB(0, 225, 255)
closeBtn.TextSize = 11
closeBtn.AutoButtonColor = false
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

-- Small text-only OPEN button (no icon)
local openBtn = Instance.new("TextButton")
openBtn.Name = "UniversalOpenBtn"
openBtn.AnchorPoint = Vector2.new(0, 0.5)
openBtn.Position = UDim2.new(0.04, 0, 0.5, 0)
openBtn.Size = UDim2.fromOffset(82, 34)
openBtn.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
openBtn.Font = Enum.Font.GothamBlack
openBtn.Text = "OPEN"
openBtn.TextColor3 = Color3.fromRGB(255, 230, 75)
openBtn.TextSize = 13
openBtn.AutoButtonColor = false
openBtn.Visible = false
openBtn.Active = true
openBtn.Parent = screenGui
Instance.new("UICorner", openBtn).CornerRadius = UDim.new(0, 8)

local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(0, 225, 255)
openStroke.Thickness = 2
openStroke.Parent = openBtn

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.BackgroundColor3 = Color3.fromRGB(9, 13, 28)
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
	page.ScrollBarImageColor3 = Color3.fromRGB(0, 225, 255)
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
		btn.BackgroundColor3 = active and Color3.fromRGB(255, 230, 75) or Color3.fromRGB(22, 34, 70)
		btn.TextColor3 = active and Color3.fromRGB(12, 16, 36) or Color3.fromRGB(220, 234, 255)
	end
end

local function createTab(name, order)
	local btn = Instance.new("TextButton")
	btn.Name = name .. "Tab"
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0.5, -5, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(22, 34, 70)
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

local function addCategoryHeader(parent, titleText, order)
	local bar = Instance.new("Frame")
	bar.LayoutOrder = order
	bar.BackgroundColor3 = Color3.fromRGB(26, 38, 82)
	bar.Size = UDim2.new(1, 0, 0, 24)
	bar.Parent = parent
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 6)

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(10, 0)
	lbl.Size = UDim2.new(1, -16, 1, 0)
	lbl.Font = Enum.Font.GothamBlack
	lbl.Text = string.upper(titleText)
	lbl.TextColor3 = Color3.fromRGB(0, 225, 255)
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = bar
end

local function addToggle(parent, text, initialVal, order, onChanged)
	local row = Instance.new("Frame")
	row.LayoutOrder = order
	row.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	row.Size = UDim2.new(1, 0, 0, 42)
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 92, 175)
	stroke.Thickness = 1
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
			btn.BackgroundColor3 = Color3.fromRGB(0, 225, 255)
			btn.TextColor3 = Color3.fromRGB(12, 16, 36)
		else
			btn.Text = "OFF"
			btn.BackgroundColor3 = Color3.fromRGB(32, 46, 90)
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

local function addSlider(parent, text, minVal, maxVal, initialVal, order, onChanged)
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	card.Size = UDim2.new(1, 0, 0, 56)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 92, 175)
	stroke.Thickness = 1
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
	numLbl.TextColor3 = Color3.fromRGB(255, 230, 75)
	numLbl.TextSize = 12
	numLbl.TextXAlignment = Enum.TextXAlignment.Right
	numLbl.Parent = card

	local track = Instance.new("TextButton")
	track.BackgroundColor3 = Color3.fromRGB(9, 13, 28)
	track.Position = UDim2.fromOffset(12, 31)
	track.Size = UDim2.new(1, -24, 0, 16)
	track.Text = ""
	track.AutoButtonColor = false
	track.Parent = card
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(0, 225, 255)
	fill.Size = UDim2.new(math.clamp((initialVal - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
	fill.Parent = track
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

	local sliding = false
	local activeSlideInput = nil

	local function updateFromInput(input)
		local alpha = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor(minVal + ((maxVal - minVal) * alpha) + 0.5)
		local snapped = math.clamp((v - minVal) / (maxVal - minVal), 0, 1)
		fill.Size = UDim2.new(snapped, 0, 1, 0)
		numLbl.Text = tostring(v)
		onChanged(v)
	end

	table.insert(connections, track.InputBegan:Connect(function(input)
		if activeSlideInput == nil and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			sliding = true
			activeSlideInput = input
			updateFromInput(input)
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if sliding and activeSlideInput and input == activeSlideInput then
			updateFromInput(input)
		end
	end))

	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if activeSlideInput and input == activeSlideInput then
			sliding = false
			activeSlideInput = nil
		end
	end))
end

local function addColorPicker(parent, colors, initialColor, order, onSelect)
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	card.Size = UDim2.new(1, 0, 0, 96)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 92, 175)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 6)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = "ESP Color"
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(10, 28)
	grid.Size = UDim2.new(1, -20, 0, 60)
	grid.Parent = card

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.333, -5, 0, 26)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.Parent = grid

	local selected = initialColor
	local btns = {}

	local function refresh()
		for cName, b in pairs(btns) do
			local active = (cName == selected)
			b.BackgroundColor3 = active and Color3.fromRGB(255, 230, 75) or Color3.fromRGB(32, 46, 90)
			b.TextColor3 = active and Color3.fromRGB(12, 16, 36) or Color3.fromRGB(225, 235, 255)
		end
	end

	for _, cName in ipairs(colors) do
		local b = Instance.new("TextButton")
		b.Font = Enum.Font.GothamBlack
		b.Text = cName
		b.TextSize = 11
		b.AutoButtonColor = false
		b.Parent = grid
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)

		b.MouseButton1Click:Connect(function()
			selected = cName
			refresh()
			onSelect(cName)
		end)

		btns[cName] = b
	end

	refresh()
end

local function addFakeChatCard(parent, initialText, order, onSend)
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	card.Size = UDim2.new(1, 0, 0, 84)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 92, 175)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = "Roblox Fake Chat (Type In)"
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local box = Instance.new("TextBox")
	box.BackgroundColor3 = UDim2.fromRGB(9, 13, 28)
	box.Position = UDim2.fromOffset(10, 28)
	box.Size = UDim2.new(1, -94, 0, 44)
	box.Font = Enum.Font.Gotham
	box.PlaceholderText = "Type fake chat..."
	box.PlaceholderColor3 = Color3.fromRGB(120, 145, 195)
	box.Text = initialText or ""
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.Parent = card
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	local sendBtn = Instance.new("TextButton")
	sendBtn.BackgroundColor3 = Color3.fromRGB(255, 230, 75)
	sendBtn.Position = UDim2.new(1, -78, 0, 28)
	sendBtn.Size = UDim2.fromOffset(68, 44)
	sendBtn.Font = Enum.Font.GothamBlack
	sendBtn.Text = "SEND"
	sendBtn.TextColor3 = Color3.fromRGB(12, 16, 36)
	sendBtn.TextSize = 11
	sendBtn.AutoButtonColor = false
	sendBtn.Parent = card
	Instance.new("UICorner", sendBtn).CornerRadius = UDim.new(0, 6)

	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			onSend(box.Text)
		end
	end)

	sendBtn.MouseButton1Click:Connect(function()
		onSend(box.Text)
	end)
end

createTab("Movement", 1)
createTab("Visual", 2)

-- Movement Tab
local movementPage = pages["Movement"]
addCategoryHeader(movementPage, "CFrame Movement", 1)
addToggle(movementPage, "CFrame", state.cframeEnabled, 2, function(v)
	state.cframeEnabled = v
	local _, _, hrp = getCharParts()
	if hrp then
		lastIntendedPos = hrp.Position
	end
end)
addSlider(movementPage, "CFrame Speed (0-500)", 0, 500, state.cframeSpeed, 3, function(v)
	state.cframeSpeed = v
end)

addCategoryHeader(movementPage, "Anti Snap Back", 4)
addToggle(movementPage, "Anti Snap Back", state.antiSnapBackEnabled, 5, function(v)
	state.antiSnapBackEnabled = v
	local _, _, hrp = getCharParts()
	if hrp then
		lastIntendedPos = hrp.Position
	end
end)

-- Visual Tab
local visualPage = pages["Visual"]
addCategoryHeader(visualPage, "ESP", 1)
addToggle(visualPage, "ESP", state.espEnabled, 2, function(v)
	state.espEnabled = v
	if not v then
		clearEsp()
	else
		for _, plr in ipairs(Players:GetPlayers()) do
			syncPlayerEsp(plr)
		end
	end
end)
addColorPicker(visualPage, { "Rainbow", "Yellow", "Blue", "Black", "Green", "Red" }, state.espColor, 3, function(col)
	state.espColor = col
	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			syncPlayerEsp(plr)
		end
	end
end)

addCategoryHeader(visualPage, "Roblox Fake Chat", 4)
addFakeChatCard(visualPage, state.fakeChatText, 5, function(msg)
	sendFakeChat(msg)
end)

selectTab("Movement")

local function setGuiVisible(open)
	state.menuOpen = open
	if open then
		openBtn.Visible = false
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(348, 425)
		}):Play()
	else
		local t = TweenService:Create(mainFrame, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(10, 10)
		})
		t:Play()
		t.Completed:Connect(function()
			if not state.menuOpen then
				mainFrame.Visible = false
				openBtn.Visible = true
			end
		end)
	end
end

makeDraggable(mainFrame, header)
makeDraggable(openBtn, openBtn, function()
	setGuiVisible(true)
end)

closeBtn.MouseButton1Click:Connect(function()
	setGuiVisible(false)
end)

-- Run Loading Screen then Open Hub
task.spawn(function()
	local tween = TweenService:Create(barFill, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(1, 1)
	})
	tween:Play()
	tween.Completed:Wait()
	loadSub.Text = "Ready!"
	task.wait(0.2)
	loadingFrame:Destroy()
	setGuiVisible(true)
end)

-- Runtime Loop: CFrame, Anti Snap Back & ESP
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.clamp(dt, 0.001, 0.05)
	local _, hum, hrp = getCharParts()

	if snapCooldown > 0 then
		snapCooldown = math.max(0, snapCooldown - clampedDt)
	end

	if hum and hrp then
		if state.antiSnapBackEnabled and lastIntendedPos and snapCooldown <= 0 then
			local distFromIntended = (hrp.Position - lastIntendedPos).Magnitude
			local maxExpectedStep = math.max((state.cframeSpeed * 0.04) * (clampedDt * 60) + 18, 28)
			if distFromIntended > maxExpectedStep then
				local recoveryPos = lastIntendedPos:Lerp(hrp.Position, 0.35)
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.CFrame = CFrame.new(recoveryPos) * hrp.CFrame.Rotation
				snapCooldown = 0.12
			end
		end

		if state.cframeEnabled and hum.MoveDirection.Magnitude > 0 then
			local delta = hum.MoveDirection.Unit * (state.cframeSpeed * 0.04) * (clampedDt * 60)
			local nextPos = hrp.Position + delta
			hrp.CFrame = CFrame.new(nextPos) * hrp.CFrame.Rotation
			lastIntendedPos = nextPos
		else
			lastIntendedPos = hrp.Position
		end
	end

	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= localPlayer then
				local h = espHighlights[plr]
				if not h or not h.Parent then
					syncPlayerEsp(plr)
				elseif state.espColor == "Rainbow" then
					local col = resolveEspColor()
					h.FillColor = col
					h.OutlineColor = col
				end
			end
		end
	end
end))

table.insert(connections, localPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	local _, _, hrp = getCharParts()
	if hrp then
		lastIntendedPos = hrp.Position
	end
end))

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= localPlayer then
		table.insert(connections, plr.CharacterAdded:Connect(function()
			task.wait(0.25)
			if state.espEnabled then
				syncPlayerEsp(plr)
			end
		end))
	end
end

table.insert(connections, Players.PlayerAdded:Connect(function(plr)
	table.insert(connections, plr.CharacterAdded:Connect(function()
		task.wait(0.25)
		if state.espEnabled then
			syncPlayerEsp(plr)
		end
	end))
end))
