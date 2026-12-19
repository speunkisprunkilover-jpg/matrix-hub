-- UNIVERSAL HUB | 2 Tabs: Movement & Visual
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
local lastSafeCFrame = nil
local lastSafeTime = 0
local lastAppliedCFrame = nil
local snapCooldownUntil = 0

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
	activeTab = "Movement",

	-- Movement
	cframeEnabled = false,
	cframeSpeed = 30, -- 0-500
	antiSnapBackEnabled = false,

	-- Visual
	espEnabled = false,
	espColor = "Rainbow", -- Rainbow, Yellow, Blue, Black, Green, Red
	fakeChatText = "Hello!"
}

local ESP_COLORS = { "Rainbow", "Yellow", "Blue", "Black", "Green", "Red" }

local function getCharParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function resolveEspColor()
	if state.espColor == "Rainbow" then
		return Color3.fromHSV((tick() * 0.25) % 1, 1, 1)
	elseif state.espColor == "Yellow" then
		return Color3.fromRGB(255, 225, 55)
	elseif state.espColor == "Blue" then
		return Color3.fromRGB(55, 155, 255)
	elseif state.espColor == "Black" then
		return Color3.fromRGB(18, 18, 22)
	elseif state.espColor == "Green" then
		return Color3.fromRGB(55, 235, 95)
	elseif state.espColor == "Red" then
		return Color3.fromRGB(255, 50, 70)
	end
	return Color3.fromHSV((tick() * 0.25) % 1, 1, 1)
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
	h.OutlineColor = (state.espColor == "Black") and Color3.fromRGB(220, 220, 235) or col
end

local function sendFakeChat(message)
	local text = tostring(message or "")
	if string.gsub(text, "%s+", "") == "" then return end
	state.fakeChatText = text

	local char = getCharParts()
	if not char then return end
	local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	if not head then return end

	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService and TextChatService.BubbleChatConfiguration then
			TextChatService:DisplayBubble(head, text)
			return
		end
	end)

	pcall(function()
		ChatService:Chat(head, text, Enum.ChatColor.White)
	end)

	local existing = head:FindFirstChild("UniversalFakeChatBubble")
	if existing then existing:Destroy() end

	local bill = Instance.new("BillboardGui")
	bill.Name = "UniversalFakeChatBubble"
	bill.Adornee = head
	bill.Size = UDim2.fromOffset(196, 40)
	bill.StudsOffset = Vector3.new(0, 2.8, 0)
	bill.AlwaysOnTop = true
	bill.Parent = head

	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.new(1, -8, 1, -6)
	pill.BackgroundColor3 = Color3.fromRGB(16, 20, 38)
	pill.Parent = bill
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0, 220, 255)
	stroke.Thickness = 2
	stroke.Parent = pill

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	lbl.TextScaled = true
	lbl.Parent = pill

	task.delay(4, function()
		if bill and bill.Parent then
			bill:Destroy()
		end
	end)
end

-- ScreenGui & Custom Theme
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
mainFrame.BackgroundColor3 = Color3.fromRGB(13, 18, 36)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(352, 420)
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 15)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(0, 215, 255)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local mainGrad = Instance.new("UIGradient")
mainGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 32, 64)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(13, 18, 36)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(36, 18, 62))
})
mainGrad.Rotation = 135
mainGrad.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(22, 34, 72)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 15)

local headerGrad = Instance.new("UIGradient")
headerGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 165, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(135, 55, 240))
})
headerGrad.Parent = header

local headerIcon = Instance.new("Frame")
headerIcon.AnchorPoint = Vector2.new(0, 0.5)
headerIcon.Position = UDim2.new(0, 10, 0.5, 0)
headerIcon.Size = UDim2.fromOffset(28, 28)
headerIcon.BackgroundColor3 = Color3.fromRGB(13, 18, 36)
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
closeBtn.BackgroundColor3 = Color3.fromRGB(13, 18, 36)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "CLOSE"
closeBtn.TextColor3 = Color3.fromRGB(0, 225, 255)
closeBtn.TextSize = 11
closeBtn.AutoButtonColor = false
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

-- 2 Tabs Bar
local tabBar = Instance.new("Frame")
tabBar.BackgroundColor3 = Color3.fromRGB(10, 14, 28)
tabBar.Position = UDim2.fromOffset(10, 52)
tabBar.Size = UDim2.new(1, -20, 0, 36)
tabBar.Parent = mainFrame
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 8)

local tabList = Instance.new("UIListLayout")
tabList.FillDirection = Enum.FillDirection.Horizontal
tabList.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabList.Padding = UDim.new(0, 6)
tabList.Parent = tabBar

local tabPad = Instance.new("UIPadding")
tabPad.PaddingTop = UDim.new(0, 4)
tabPad.PaddingBottom = UDim.new(0, 4)
tabPad.PaddingLeft = UDim.new(0, 4)
tabPad.PaddingRight = UDim.new(0, 4)
tabPad.Parent = tabBar

local pages = {}
local tabBtns = {}

local function createCategory(parent, titleText)
	local catLabel = Instance.new("TextLabel")
	catLabel.BackgroundTransparency = 1
	catLabel.Size = UDim2.new(1, 0, 0, 22)
	catLabel.Font = Enum.Font.GothamBlack
	catLabel.Text = string.upper(titleText)
	catLabel.TextColor3 = Color3.fromRGB(255, 225, 65)
	catLabel.TextSize = 12
	catLabel.TextXAlignment = Enum.TextXAlignment.Left
	catLabel.Parent = parent
	return catLabel
end

local function createPage(name)
	local page = Instance.new("ScrollingFrame")
	page.Name = name .. "Page"
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.Position = UDim2.fromOffset(10, 96)
	page.Size = UDim2.new(1, -20, 1, -106)
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = Color3.fromRGB(0, 215, 255)
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = mainFrame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	pages[name] = page
	return page
end

local function selectTab(name)
	state.activeTab = name
	for k, page in pairs(pages) do
		page.Visible = (k == name)
	end
	for k, btn in pairs(tabBtns) do
		local active = (k == name)
		btn.BackgroundColor3 = active and Color3.fromRGB(255, 225, 65) or Color3.fromRGB(24, 34, 68)
		btn.TextColor3 = active and Color3.fromRGB(13, 18, 36) or Color3.fromRGB(220, 232, 255)
	end
end

local function createTab(name, order)
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0.5, -5, 1, 0)
	btn.Font = Enum.Font.GothamBlack
	btn.Text = name
	btn.TextSize = 12
	btn.AutoButtonColor = false
	btn.Parent = tabBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	btn.MouseButton1Click:Connect(function()
		selectTab(name)
	end)

	tabBtns[name] = btn
	return createPage(name)
end

local function addToggle(parent, labelText, initialVal, onChanged)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	row.Size = UDim2.new(1, 0, 0, 44)
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 88, 165)
	stroke.Thickness = 1
	stroke.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.Size = UDim2.new(0.7, -12, 1, 0)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(242, 248, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local btn = Instance.new("TextButton")
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.Position = UDim2.new(1, -10, 0.5, 0)
	btn.Size = UDim2.fromOffset(72, 28)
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
			btn.TextColor3 = Color3.fromRGB(13, 18, 36)
		else
			btn.Text = "OFF"
			btn.BackgroundColor3 = Color3.fromRGB(32, 46, 88)
			btn.TextColor3 = Color3.fromRGB(195, 210, 242)
		end
	end
	paint()

	btn.MouseButton1Click:Connect(function()
		current = not current
		paint()
		onChanged(current)
	end)
end

local function addSlider(parent, labelText, minVal, maxVal, initialVal, onChanged)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	card.Size = UDim2.new(1, 0, 0, 58)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 88, 165)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(0.72, -12, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(242, 248, 255)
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
	track.BackgroundColor3 = Color3.fromRGB(10, 15, 34)
	track.Position = UDim2.fromOffset(12, 32)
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
		fill.Size = UDim2.new(math.clamp((v - minVal) / (maxVal - minVal), 0, 1), 0, 1, 0)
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

local function addColorPicker(parent, labelText, colors, initialColor, onSelect)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	card.Size = UDim2.new(1, 0, 0, 108)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 88, 165)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 6)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(242, 248, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local grid = Instance.new("Frame")
	grid.BackgroundTransparency = 1
	grid.Position = UDim2.fromOffset(10, 28)
	grid.Size = UDim2.new(1, -20, 0, 72)
	grid.Parent = card

	local layout = Instance.new("UIGridLayout")
	layout.CellSize = UDim2.new(0.333, -5, 0, 32)
	layout.CellPadding = UDim2.fromOffset(6, 6)
	layout.Parent = grid

	local selected = initialColor
	local btns = {}

	local function refresh()
		for name, btn in pairs(btns) do
			local active = (name == selected)
			btn.BackgroundColor3 = active and Color3.fromRGB(255, 225, 65) or Color3.fromRGB(32, 46, 88)
			btn.TextColor3 = active and Color3.fromRGB(13, 18, 36) or Color3.fromRGB(228, 238, 255)
		end
	end

	for _, name in ipairs(colors) do
		local btn = Instance.new("TextButton")
		btn.Font = Enum.Font.GothamBlack
		btn.Text = name
		btn.TextSize = 11
		btn.AutoButtonColor = false
		btn.Parent = grid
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

local function addFakeChatBox(parent, labelText, placeholder, initialText, onSend)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 58)
	card.Size = UDim2.new(1, 0, 0, 86)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(48, 88, 165)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 6)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(242, 248, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local box = Instance.new("TextBox")
	box.BackgroundColor3 = Color3.fromRGB(10, 15, 34)
	box.Position = UDim2.fromOffset(10, 30)
	box.Size = UDim2.new(1, -96, 0, 44)
	box.Font = Enum.Font.Gotham
	box.PlaceholderText = placeholder
	box.PlaceholderColor3 = Color3.fromRGB(120, 145, 195)
	box.Text = initialText or ""
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.TextSize = 12
	box.ClearTextOnFocus = false
	box.Parent = card
	Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)

	local sendBtn = Instance.new("TextButton")
	sendBtn.BackgroundColor3 = Color3.fromRGB(255, 225, 65)
	sendBtn.Position = UDim2.new(1, -80, 0, 30)
	sendBtn.Size = UDim2.fromOffset(70, 44)
	sendBtn.Font = Enum.Font.GothamBlack
	sendBtn.Text = "SEND"
	sendBtn.TextColor3 = Color3.fromRGB(13, 18, 36)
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

-- Build 2 Tabs & Categories
local movementPage = createTab("Movement", 1)
local visualPage = createTab("Visual", 2)

-- Movement Tab Categories
createCategory(movementPage, "CFrame")
addToggle(movementPage, "CFrame", state.cframeEnabled, function(v)
	state.cframeEnabled = v
	local _, _, hrp = getCharParts()
	if v and hrp then
		lastSafeCFrame = hrp.CFrame
		lastSafeTime = tick()
	end
end)
addSlider(movementPage, "CFrame Speed (0-500)", 0, 500, state.cframeSpeed, function(v)
	state.cframeSpeed = v
end)

createCategory(movementPage, "Anti Snap Back")
addToggle(movementPage, "Anti Snap Back", state.antiSnapBackEnabled, function(v)
	state.antiSnapBackEnabled = v
	local _, _, hrp = getCharParts()
	if v and hrp then
		lastSafeCFrame = hrp.CFrame
		lastSafeTime = tick()
	end
end)

-- Visual Tab Categories
createCategory(visualPage, "ESP")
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
addColorPicker(visualPage, "ESP Color", ESP_COLORS, state.espColor, function(colName)
	state.espColor = colName
	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			syncEspForPlayer(plr)
		end
	end
end)

createCategory(visualPage, "Roblox Fake Chat")
addFakeChatBox(visualPage, "Type Fake Chat", "Type anything...", state.fakeChatText, function(msg)
	sendFakeChat(msg)
end)

selectTab("Movement")

-- Draggable Floating Icon (Open & Close GUI)
local toggleIcon = Instance.new("TextButton")
toggleIcon.Name = "UniversalToggleIcon"
toggleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
toggleIcon.BackgroundColor3 = Color3.fromRGB(18, 28, 62)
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
attachIcon(toggleIcon, "UNI", 17)

local function setGuiVisible(open)
	state.menuOpen = open
	if open then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(352, 420)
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

-- Runtime Loop: CFrame, Anti Snap Back & Rainbow ESP
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.clamp(dt, 0.001, 0.05)
	local _, hum, hrp = getCharParts()

	if hum and hrp then
		local now = tick()

		-- Anti Snap Back: detects sudden rubberband/pullback after CFrame movement and restores forward trajectory
		if state.antiSnapBackEnabled and lastSafeCFrame and now >= snapCooldownUntil then
			local expectedDist = (hrp.Position - lastSafeCFrame.Position).Magnitude
			if lastAppliedCFrame then
				local pulledBackDist = (hrp.Position - lastAppliedCFrame.Position).Magnitude
				if pulledBackDist > 18 and expectedDist < 6 then
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.CFrame = lastAppliedCFrame
					snapCooldownUntil = now + 0.12
				end
			end
		end

		if state.cframeEnabled and hum.MoveDirection.Magnitude > 0 then
			local step = state.cframeSpeed * 0.04 * (clampedDt * 60)
			local nextCf = hrp.CFrame + (hum.MoveDirection.Unit * step)
			hrp.CFrame = nextCf
			lastAppliedCFrame = nextCf
			lastSafeCFrame = nextCf
			lastSafeTime = now
		elseif state.antiSnapBackEnabled then
			if not lastSafeCFrame or (now - lastSafeTime) >= 0.15 then
				lastSafeCFrame = hrp.CFrame
				lastSafeTime = now
			end
		end
	end

	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= localPlayer then
				if state.espColor == "Rainbow" and espHighlights[plr] then
					local col = resolveEspColor()
					espHighlights[plr].FillColor = col
					espHighlights[plr].OutlineColor = col
				elseif not espHighlights[plr] then
					syncEspForPlayer(plr)
				end
			end
		end
	end
end))

table.insert(connections, localPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	local _, _, hrp = getCharParts()
	if hrp then
		lastSafeCFrame = hrp.CFrame
		lastAppliedCFrame = hrp.CFrame
		lastSafeTime = tick()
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
