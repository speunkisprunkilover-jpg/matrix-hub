-- UNIVERSAL HUB | Movement & Visual Tabs
-- Mobile touch, Delta & Luminal compatible Roblox Luau script

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ChatService = game:GetService("Chat")
local TextChatService = game:GetService("TextChatService")

local localPlayer = Players.LocalPlayer
local HUB_ICON_ASSET = "rbxassetid://9048447998"
local HUB_ICON_THUMB = "rbxthumb://type=Asset&id=9048447998&w=150&h=150"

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
	menuOpen = true,

	-- Movement tab
	cframeEnabled = false,
	cframeSpeed = 45, -- 0-500
	antiSnapBack = true,
	fakeChatText = "Hello!",

	-- Visual tab
	espEnabled = false,
	espColor = "Rainbow" -- Rainbow, Yellow, Blue, Black, Green, Red
}

local snapTracker = {
	lastPos = nil,
	lastExpectedPos = nil,
	cooldownUntil = 0
}

local function getCharParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function sendFakeChat(msg)
	local cleaned = tostring(msg or "")
	if string.gsub(cleaned, "%s+", "") == "" then return end
	state.fakeChatText = cleaned

	local char = getCharParts()
	if not char then return end
	local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")

	-- TextChatService / Legacy bubble chat attempts (safe pcall)
	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
			local channel = TextChatService:FindFirstChild("TextChannels")
				and (TextChatService.TextChannels:FindFirstChild("RBXGeneral") or TextChatService.TextChannels:GetChildren()[1])
			if channel and typeof(channel.DisplaySystemMessage) == "function" then
				channel:DisplaySystemMessage(string.format("[%s]: %s", localPlayer.DisplayName, cleaned))
			end
			if head and TextChatService.BubbleChatConfiguration then
				TextChatService:DisplayBubble(head, cleaned)
			end
		end
	end)

	pcall(function()
		if head then
			ChatService:Chat(head, cleaned, Enum.ChatColor.White)
		end
	end)

	if head then
		local existing = head:FindFirstChild("UniversalFakeBubble")
		if existing then existing:Destroy() end

		local bill = Instance.new("BillboardGui")
		bill.Name = "UniversalFakeBubble"
		bill.Adornee = head
		bill.Size = UDim2.fromOffset(196, 40)
		bill.StudsOffset = Vector3.new(0, 2.9, 0)
		bill.AlwaysOnTop = true
		bill.Parent = head

		local pill = Instance.new("Frame")
		pill.AnchorPoint = Vector2.new(0.5, 0.5)
		pill.Position = UDim2.fromScale(0.5, 0.5)
		pill.Size = UDim2.new(1, -8, 1, -6)
		pill.BackgroundColor3 = Color3.fromRGB(16, 22, 46)
		pill.Parent = bill
		Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(0, 215, 255)
		stroke.Thickness = 2
		stroke.Parent = pill

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = cleaned
		lbl.TextColor3 = Color3.fromRGB(255, 235, 110)
		lbl.TextScaled = true
		lbl.Parent = pill

		task.delay(4.5, function()
			if bill and bill.Parent then
				bill:Destroy()
			end
		end)
	end
end

local function resolveEspColor()
	local c = state.espColor
	if c == "Yellow" then
		return Color3.fromRGB(255, 225, 55)
	elseif c == "Blue" then
		return Color3.fromRGB(55, 155, 255)
	elseif c == "Black" then
		return Color3.fromRGB(20, 20, 26)
	elseif c == "Green" then
		return Color3.fromRGB(55, 235, 95)
	elseif c == "Red" then
		return Color3.fromRGB(255, 55, 75)
	end
	return Color3.fromHSV((tick() * 0.25) % 1, 1, 1) -- Rainbow
end

local function clearEsp()
	for plr, h in pairs(espHighlights) do
		if h and h.Parent then
			h:Destroy()
		end
		espHighlights[plr] = nil
	end
end

local function syncEspForPlayer(plr)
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
		h.Name = "UniversalEspHighlight"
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
	h.OutlineColor = (state.espColor == "Black") and Color3.fromRGB(240, 240, 255) or col
end

-- ScreenGui & Custom UI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "UniversalHubGui"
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
	fb.Text = fallbackText or "U"
	fb.TextColor3 = Color3.fromRGB(255, 225, 65)
	fb.TextSize = textSize or 18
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
mainFrame.Name = "UniversalHubWindow"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(13, 18, 38)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(348, 415)
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(0, 215, 255)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local mainGrad = Instance.new("UIGradient")
mainGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 34, 72)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(13, 18, 38)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(46, 18, 66))
})
mainGrad.Rotation = 135
mainGrad.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(22, 34, 72)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local headerGrad = Instance.new("UIGradient")
headerGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 175, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(145, 55, 240))
})
headerGrad.Parent = header

local headerIcon = Instance.new("Frame")
headerIcon.AnchorPoint = Vector2.new(0, 0.5)
headerIcon.Position = UDim2.new(0, 10, 0.5, 0)
headerIcon.Size = UDim2.fromOffset(28, 28)
headerIcon.BackgroundColor3 = Color3.fromRGB(13, 18, 38)
headerIcon.Parent = header
Instance.new("UICorner", headerIcon).CornerRadius = UDim.new(1, 0)
attachIcon(headerIcon, "U", 13)

local headerTitle = Instance.new("TextLabel")
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(44, 0)
headerTitle.Size = UDim2.new(1, -124, 1, 0)
headerTitle.Font = Enum.Font.GothamBlack
headerTitle.Text = "UNIVERSAL HUB"
headerTitle.TextColor3 = Color3.fromRGB(255, 225, 65)
headerTitle.TextSize = 16
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(62, 26)
closeBtn.BackgroundColor3 = Color3.fromRGB(13, 18, 38)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "HIDE"
closeBtn.TextColor3 = Color3.fromRGB(0, 225, 255)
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
	page.ScrollBarImageColor3 = Color3.fromRGB(0, 215, 255)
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
		btn.TextColor3 = active and Color3.fromRGB(13, 18, 38) or Color3.fromRGB(220, 234, 255)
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

local function addCategoryHeader(parent, title)
	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.new(1, 0, 0, 20)
	lbl.Font = Enum.Font.GothamBlack
	lbl.Text = string.upper(title)
	lbl.TextColor3 = Color3.fromRGB(255, 225, 65)
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = parent
end

local function addToggle(parent, text, initialVal, onChanged)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromRGB(20, 30, 62)
	row.Size = UDim2.new(1, 0, 0, 42)
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(50, 95, 175)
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
			btn.BackgroundColor3 = Color3.fromRGB(0, 215, 255)
			btn.TextColor3 = Color3.fromRGB(13, 18, 38)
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
	stroke.Color = Color3.fromRGB(50, 95, 175)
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
	fill.BackgroundColor3 = Color3.fromRGB(0, 215, 255)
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

local function addFakeChatBox(parent, labelText, initialText, onSend)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(20, 30, 62)
	card.Size = UDim2.new(1, 0, 0, 84)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(50, 95, 175)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(245, 248, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local box = Instance.new("TextBox")
	box.BackgroundColor3 = Color3.fromRGB(10, 14, 30)
	box.Position = UDim2.fromOffset(10, 28)
	box.Size = UDim2.new(1, -94, 0, 44)
	box.Font = Enum.Font.Gotham
	box.PlaceholderText = "Type fake chat message..."
	box.PlaceholderColor3 = Color3.fromRGB(125, 148, 195)
	box.Text = initialText or ""
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.Parent = card
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	local sendBtn = Instance.new("TextButton")
	sendBtn.BackgroundColor3 = Color3.fromRGB(255, 225, 65)
	sendBtn.Position = UDim2.new(1, -78, 0, 28)
	sendBtn.Size = UDim2.fromOffset(68, 44)
	sendBtn.Font = Enum.Font.GothamBlack
	sendBtn.Text = "SEND"
	sendBtn.TextColor3 = Color3.fromRGB(13, 18, 38)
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

local function addColorGrid(parent, colors, initialColor, onSelect)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(20, 30, 62)
	card.Size = UDim2.new(1, 0, 0, 92)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(50, 95, 175)
	stroke.Thickness = 1
	stroke.Parent = card

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.31, 0, 0, 34)
	grid.CellPadding = UDim2.fromOffset(6, 8)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = card

	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 8)
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.Parent = card

	local selected = initialColor
	local btns = {}

	local function refresh()
		for name, btn in pairs(btns) do
			local active = (name == selected)
			btn.BackgroundColor3 = active and Color3.fromRGB(255, 225, 65) or Color3.fromRGB(34, 48, 92)
			btn.TextColor3 = active and Color3.fromRGB(13, 18, 38) or Color3.fromRGB(230, 238, 255)
		end
	end

	for _, name in ipairs(colors) do
		local btn = Instance.new("TextButton")
		btn.Font = Enum.Font.GothamBlack
		btn.Text = name
		btn.TextSize = 11
		btn.AutoButtonColor = false
		btn.Parent = card
		Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

		btn.MouseButton1Click:Connect(function()
			selected = name
			refresh()
			onSelect(name)
		end)
		btns[name] = btn
	end

	refresh()
end

createTab("Movement", 1)
createTab("Visual", 2)

-- Movement Tab
local movementPage = pages["Movement"]
addCategoryHeader(movementPage, "CFrame")
addToggle(movementPage, "CFrame Movement", state.cframeEnabled, function(v)
	state.cframeEnabled = v
	snapTracker.lastPos = nil
	snapTracker.lastExpectedPos = nil
end)
addSlider(movementPage, "CFrame (0-500)", 0, 500, state.cframeSpeed, function(v)
	state.cframeSpeed = v
end)

addCategoryHeader(movementPage, "Anti Snap Back")
addToggle(movementPage, "Anti Snap Back", state.antiSnapBack, function(v)
	state.antiSnapBack = v
	snapTracker.lastPos = nil
	snapTracker.lastExpectedPos = nil
end)

addCategoryHeader(movementPage, "Roblox Fake Chat")
addFakeChatBox(movementPage, "Fake Chat (Type In)", state.fakeChatText, function(msg)
	sendFakeChat(msg)
end)

-- Visual Tab
local visualPage = pages["Visual"]
addCategoryHeader(visualPage, "ESP")
addToggle(visualPage, "ESP", state.espEnabled, function(v)
	state.espEnabled = v
	if not v then
		clearEsp()
	else
		for _, plr in ipairs(Players:GetPlayers()) do
			syncEspForPlayer(plr)
		end
	end
end)

addCategoryHeader(visualPage, "ESP Colors")
addColorGrid(visualPage, { "Rainbow", "Yellow", "Blue", "Black", "Green", "Red" }, state.espColor, function(colorName)
	state.espColor = colorName
	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			syncEspForPlayer(plr)
		end
	end
end)

selectTab("Movement")

-- Draggable Floating Toggle Icon
local toggleIcon = Instance.new("TextButton")
toggleIcon.Name = "UniversalToggleIcon"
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
attachIcon(toggleIcon, "U", 22)

local function setGuiVisible(open)
	state.menuOpen = open
	if open then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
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
end

makeDraggable(toggleIcon, toggleIcon, function()
	setGuiVisible(not state.menuOpen)
end)

makeDraggable(mainFrame, header)

closeBtn.MouseButton1Click:Connect(function()
	setGuiVisible(false)
end)

-- Main Loop: CFrame + Anti Snap Back + ESP
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.clamp(dt, 0.001, 0.05)
	local _, hum, hrp = getCharParts()

	if hum and hrp then
		local now = os.clock()
		local currentPos = hrp.Position

		-- Anti Snap Back: detects sudden rubberband/setback while CFrame is active
		if state.antiSnapBack and state.cframeEnabled and snapTracker.lastExpectedPos and now >= snapTracker.cooldownUntil then
			local expectedDist = (snapTracker.lastExpectedPos - snapTracker.lastPos).Magnitude
			local actualDist = (currentPos - snapTracker.lastPos).Magnitude
			local setbackDist = (currentPos - snapTracker.lastExpectedPos).Magnitude

			if expectedDist > 0.35 and actualDist < (expectedDist * 0.25) and setbackDist > 2.5 then
				-- Restore toward expected path and damp velocity spikes
				hrp.AssemblyLinearVelocity = hrp.AssemblyLinearVelocity * 0.25
				local recoverPos = snapTracker.lastPos:Lerp(snapTracker.lastExpectedPos, 0.7)
				hrp.CFrame = CFrame.new(recoverPos) * hrp.CFrame.Rotation
				currentPos = recoverPos
				snapTracker.cooldownUntil = now + 0.12
			end
		end

		if state.cframeEnabled and hum.MoveDirection.Magnitude > 0 then
			local step = hum.MoveDirection.Unit * (state.cframeSpeed * 0.035) * (clampedDt * 60)
			local nextPos = currentPos + step
			snapTracker.lastPos = currentPos
			snapTracker.lastExpectedPos = nextPos
			hrp.CFrame = CFrame.new(nextPos) * hrp.CFrame.Rotation
		else
			snapTracker.lastPos = currentPos
			snapTracker.lastExpectedPos = currentPos
		end
	end

	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= localPlayer then
				local h = espHighlights[plr]
				if state.espColor == "Rainbow" and h then
					local col = resolveEspColor()
					h.FillColor = col
					h.OutlineColor = col
				elseif not h then
					syncEspForPlayer(plr)
				end
			end
		end
	end
end))

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= localPlayer then
		table.insert(connections, plr.CharacterAdded:Connect(function()
			task.wait(0.25)
			if state.espEnabled then syncEspForPlayer(plr) end
		end))
	end
end

table.insert(connections, Players.PlayerAdded:Connect(function(plr)
	table.insert(connections, plr.CharacterAdded:Connect(function()
		task.wait(0.25)
		if state.espEnabled then syncEspForPlayer(plr) end
	end))
end))
