-- MODS HUB | Key: "MODS" | 4 Tabs
-- Mobile touch, Luminal & Delta compatible Roblox Luau script

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ChatService = game:GetService("Chat")
local TextChatService = game:GetService("TextChatService")
local Camera = workspace.CurrentCamera

local localPlayer = Players.LocalPlayer
local REQUIRED_KEY = "MODS"
local HUB_ICON_ASSET = "rbxassetid://9048447998"
local HUB_ICON_THUMB = "rbxthumb://type=Asset&id=9048447998&w=150&h=150"

local connections = {}
local activeHighlights = {}
local savedTransparencies = {}
local noclipConn = nil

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
if guiParent:FindFirstChild("ModsHubGui") then
	guiParent.ModsHubGui:Destroy()
end

local state = {
	unlocked = false,
	menuOpen = false,

	-- Tab 1: Combat
	aimbotEnabled = false,
	aimbotSmoothness = 25, -- 0-100
	silentAimEnabled = false,
	hitChance = 75, -- 0-100

	-- Tab 2: Visual
	espEnabled = false,
	espColor = "Yellow", -- Yellow, Green, Rainbow

	-- Tab 3: Movement
	infJumpEnabled = false,
	jumpBoostEnabled = false,
	jumpBoostPower = 50, -- 0-100
	cframeEnabled = false,
	cframeSpeedBoost = 25, -- 0-500
	normalSpeedEnabled = false,
	speedBoost = 32, -- 0-500
	noclipEnabled = false,
	spinBotEnabled = false,
	spinBotSpeed = 15, -- 0-500
	flyEnabled = false,
	flySpeed = 60, -- 0-500

	-- Tab 4: Random
	fakeBubbleText = "Mods Hub!",
	invisibleEnabled = false
}

local function getCharacterParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function applyJumpState()
	local _, hum = getCharacterParts()
	if not hum then return end
	hum.UseJumpPower = true
	if state.jumpBoostEnabled then
		-- Maps 0-100 power cleanly onto usable Roblox JumpPower (50 up to 220)
		hum.JumpPower = 50 + (state.jumpBoostPower * 1.7)
	else
		hum.JumpPower = 50
	end
end

local function applyNormalSpeedState()
	local _, hum = getCharacterParts()
	if not hum then return end
	hum.WalkSpeed = state.normalSpeedEnabled and state.speedBoost or 16
end

local function setNoclipState(enabled)
	state.noclipEnabled = enabled
	if enabled then
		if noclipConn then noclipConn:Disconnect() end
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
	elseif noclipConn then
		noclipConn:Disconnect()
		noclipConn = nil
	end
end

local function setInvisibleState(enabled)
	state.invisibleEnabled = enabled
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

local function triggerFakeBubbleChat(text)
	local msg = tostring(text or "")
	if string.gsub(msg, "%s+", "") == "" then return end
	state.fakeBubbleText = msg

	local char = getCharacterParts()
	if not char then return end
	local head = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")
	if not head then return end

	pcall(function()
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService and TextChatService.BubbleChatConfiguration then
			TextChatService:DisplayBubble(head, msg)
			return
		end
	end)

	pcall(function()
		ChatService:Chat(head, msg, Enum.ChatColor.White)
	end)

	local existing = head:FindFirstChild("ModsHubBubbleGui")
	if existing then existing:Destroy() end

	local bill = Instance.new("BillboardGui")
	bill.Name = "ModsHubBubbleGui"
	bill.Adornee = head
	bill.Size = UDim2.fromOffset(186, 40)
	bill.StudsOffset = Vector3.new(0, 2.8, 0)
	bill.AlwaysOnTop = true
	bill.Parent = head

	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0.5)
	pill.Position = UDim2.fromScale(0.5, 0.5)
	pill.Size = UDim2.new(1, -8, 1, -6)
	pill.BackgroundColor3 = Color3.fromRGB(14, 24, 54)
	pill.Parent = bill
	Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)

	local pStroke = Instance.new("UIStroke")
	pStroke.Color = Color3.fromRGB(0, 220, 255)
	pStroke.Thickness = 2
	pStroke.Parent = pill

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = msg
	lbl.TextColor3 = Color3.fromRGB(255, 245, 190)
	lbl.TextScaled = true
	lbl.Parent = pill

	task.delay(4, function()
		if bill and bill.Parent then
			bill:Destroy()
		end
	end)
end

-- ScreenGui & Custom Visuals
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ModsHubGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local fovRing = Instance.new("Frame")
fovRing.Name = "ModsHubFovRing"
fovRing.AnchorPoint = Vector2.new(0.5, 0.5)
fovRing.BackgroundTransparency = 1
fovRing.Position = UDim2.fromScale(0.5, 0.5)
fovRing.Size = UDim2.fromOffset(220, 220)
fovRing.Visible = false
fovRing.Parent = screenGui
Instance.new("UICorner", fovRing).CornerRadius = UDim.new(1, 0)

local fovStroke = Instance.new("UIStroke")
fovStroke.Color = Color3.fromRGB(0, 220, 255)
fovStroke.Thickness = 2
fovStroke.Transparency = 0.25
fovStroke.Parent = fovRing

local function attachIconBadge(parent, fallbackText, textSize)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = HUB_ICON_ASSET
	img.ScaleType = Enum.ScaleType.Crop
	img.Parent = parent
	Instance.new("UICorner", img).CornerRadius = UDim.new(1, 0)

	local fallback = Instance.new("TextLabel")
	fallback.BackgroundTransparency = 1
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.Font = Enum.Font.GothamBlack
	fallback.Text = fallbackText or "M"
	fallback.TextColor3 = Color3.fromRGB(255, 220, 55)
	fallback.TextSize = textSize or 18
	fallback.Visible = false
	fallback.Parent = parent

	task.delay(1.2, function()
		if img and img.Parent and not img.IsLoaded then
			img.Image = HUB_ICON_THUMB
			task.delay(1.2, function()
				if img and img.Parent and not img.IsLoaded then
					img.Visible = false
					fallback.Visible = true
				end
			end)
		end
	end)
end

local function makeDraggable(target, handle, onClickCallback)
	handle = handle or target
	local dragging = false
	local moved = false
	local dragStart = Vector2.zero
	local startPos = target.Position

	table.insert(connections, handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			moved = false
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = target.Position
		end
	end))

	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			if delta.Magnitude > 6 then
				moved = true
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
			if dragging and not moved and typeof(onClickCallback) == "function" then
				onClickCallback()
			end
			dragging = false
		end
	end))
end

-- Main Hub Window
local mainFrame = Instance.new("Frame")
mainFrame.Name = "ModsHubWindow"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(12, 18, 40)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(348, 420)
mainFrame.Visible = false
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 15)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(0, 215, 255)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local mainGrad = Instance.new("UIGradient")
mainGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 30, 68)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(12, 18, 42)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 16, 54))
})
mainGrad.Rotation = 135
mainGrad.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(18, 30, 72)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 15)

local headerGrad = Instance.new("UIGradient")
headerGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 145, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 45, 235))
})
headerGrad.Rotation = 0
headerGrad.Parent = header

local headerIcon = Instance.new("Frame")
headerIcon.AnchorPoint = Vector2.new(0, 0.5)
headerIcon.Position = UDim2.new(0, 10, 0.5, 0)
headerIcon.Size = UDim2.fromOffset(28, 28)
headerIcon.BackgroundColor3 = Color3.fromRGB(10, 16, 36)
headerIcon.Parent = header
Instance.new("UICorner", headerIcon).CornerRadius = UDim.new(1, 0)
attachIconBadge(headerIcon, "M", 13)

local headerTitle = Instance.new("TextLabel")
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(44, 0)
headerTitle.Size = UDim2.new(1, -124, 1, 0)
headerTitle.Font = Enum.Font.GothamBlack
headerTitle.Text = "MODS HUB"
headerTitle.TextColor3 = Color3.fromRGB(255, 225, 65)
headerTitle.TextSize = 17
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(62, 26)
closeBtn.BackgroundColor3 = Color3.fromRGB(12, 18, 40)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "HIDE"
closeBtn.TextColor3 = Color3.fromRGB(0, 225, 255)
closeBtn.TextSize = 11
closeBtn.AutoButtonColor = false
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

-- Key Gate Overlay ("MODS")
local keyFrame = Instance.new("Frame")
keyFrame.Name = "KeyGate"
keyFrame.BackgroundTransparency = 1
keyFrame.Position = UDim2.fromOffset(0, 44)
keyFrame.Size = UDim2.new(1, 0, 1, -44)
keyFrame.Visible = true
keyFrame.Parent = mainFrame

local keyCard = Instance.new("Frame")
keyCard.AnchorPoint = Vector2.new(0.5, 0.5)
keyCard.Position = UDim2.fromScale(0.5, 0.48)
keyCard.Size = UDim2.new(1, -28, 0, 230)
keyCard.BackgroundColor3 = Color3.fromRGB(18, 28, 62)
keyCard.Parent = keyFrame
Instance.new("UICorner", keyCard).CornerRadius = UDim.new(0, 12)

local keyStroke = Instance.new("UIStroke")
keyStroke.Color = Color3.fromRGB(255, 225, 65)
keyStroke.Thickness = 1.5
keyStroke.Parent = keyCard

local keyTitle = Instance.new("TextLabel")
keyTitle.BackgroundTransparency = 1
keyTitle.Position = UDim2.fromOffset(14, 14)
keyTitle.Size = UDim2.new(1, -28, 0, 24)
keyTitle.Font = Enum.Font.GothamBlack
keyTitle.Text = "ENTER KEY TO UNLOCK"
keyTitle.TextColor3 = Color3.fromRGB(255, 225, 65)
keyTitle.TextSize = 15
keyTitle.Parent = keyCard

local keyHint = Instance.new("TextLabel")
keyHint.BackgroundTransparency = 1
keyHint.Position = UDim2.fromOffset(14, 40)
keyHint.Size = UDim2.new(1, -28, 0, 20)
keyHint.Font = Enum.Font.GothamBold
keyHint.Text = 'Key: "MODS"'
keyHint.TextColor3 = Color3.fromRGB(150, 225, 255)
keyHint.TextSize = 12
keyHint.Parent = keyCard

local keyBox = Instance.new("TextBox")
keyBox.BackgroundColor3 = Color3.fromRGB(10, 16, 36)
keyBox.Position = UDim2.fromOffset(16, 70)
keyBox.Size = UDim2.new(1, -32, 0, 44)
keyBox.Font = Enum.Font.GothamBold
keyBox.PlaceholderText = "Type MODS..."
keyBox.PlaceholderColor3 = Color3.fromRGB(120, 145, 195)
keyBox.Text = ""
keyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
keyBox.TextSize = 14
keyBox.ClearTextOnFocus = false
keyBox.Parent = keyCard
Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 8)

local unlockBtn = Instance.new("TextButton")
unlockBtn.BackgroundColor3 = Color3.fromRGB(0, 200, 255)
unlockBtn.Position = UDim2.fromOffset(16, 124)
unlockBtn.Size = UDim2.new(1, -32, 0, 42)
unlockBtn.Font = Enum.Font.GothamBlack
unlockBtn.Text = "UNLOCK MODS HUB"
unlockBtn.TextColor3 = Color3.fromRGB(10, 16, 36)
unlockBtn.TextSize = 13
unlockBtn.AutoButtonColor = false
unlockBtn.Parent = keyCard
Instance.new("UICorner", unlockBtn).CornerRadius = UDim.new(0, 8)

local keyStatus = Instance.new("TextLabel")
keyStatus.BackgroundTransparency = 1
keyStatus.Position = UDim2.fromOffset(16, 174)
keyStatus.Size = UDim2.new(1, -32, 0, 24)
keyStatus.Font = Enum.Font.GothamBold
keyStatus.Text = ""
keyStatus.TextColor3 = Color3.fromRGB(255, 95, 115)
keyStatus.TextSize = 12
keyStatus.Parent = keyCard

-- Hub Body (Tabs + Pages)
local hubBody = Instance.new("Frame")
hubBody.Name = "HubBody"
hubBody.BackgroundTransparency = 1
hubBody.Position = UDim2.fromOffset(0, 44)
hubBody.Size = UDim2.new(1, 0, 1, -44)
hubBody.Visible = false
hubBody.Parent = mainFrame

local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.BackgroundColor3 = Color3.fromRGB(10, 15, 34)
tabBar.Position = UDim2.fromOffset(8, 6)
tabBar.Size = UDim2.new(1, -16, 0, 34)
tabBar.Parent = hubBody
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 8)

local tabGrid = Instance.new("UIListLayout")
tabGrid.FillDirection = Enum.FillDirection.Horizontal
tabGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabGrid.Padding = UDim.new(0, 4)
tabGrid.Parent = tabBar

local tabPad = Instance.new("UIPadding")
tabPad.PaddingTop = UDim.new(0, 3)
tabPad.PaddingBottom = UDim.new(0, 3)
tabPad.PaddingLeft = UDim.new(0, 3)
tabPad.PaddingRight = UDim.new(0, 3)
tabPad.Parent = tabBar

local pagesHolder = Instance.new("Frame")
pagesHolder.Name = "PagesHolder"
pagesHolder.BackgroundTransparency = 1
pagesHolder.Position = UDim2.fromOffset(8, 46)
pagesHolder.Size = UDim2.new(1, -16, 1, -52)
pagesHolder.Parent = hubBody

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
		btn.BackgroundColor3 = active and Color3.fromRGB(255, 225, 65) or Color3.fromRGB(24, 36, 76)
		btn.TextColor3 = active and Color3.fromRGB(12, 18, 40) or Color3.fromRGB(220, 232, 255)
	end
end

local function createTab(name, order)
	local btn = Instance.new("TextButton")
	btn.Name = name .. "Tab"
	btn.LayoutOrder = order
	btn.Size = UDim2.new(0.25, -4, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(24, 36, 76)
	btn.Font = Enum.Font.GothamBlack
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(220, 232, 255)
	btn.TextSize = 11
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
	row.BackgroundColor3 = Color3.fromRGB(18, 28, 60)
	row.Size = UDim2.new(1, 0, 0, 42)
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(45, 85, 165)
	stroke.Thickness = 1
	stroke.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.Size = UDim2.new(0.7, -12, 1, 0)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(240, 246, 255)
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

	local val = initialVal
	local function paint()
		if val then
			btn.Text = "ON"
			btn.BackgroundColor3 = Color3.fromRGB(0, 215, 255)
			btn.TextColor3 = Color3.fromRGB(10, 16, 36)
		else
			btn.Text = "OFF"
			btn.BackgroundColor3 = Color3.fromRGB(32, 46, 92)
			btn.TextColor3 = Color3.fromRGB(190, 206, 240)
		end
	end
	paint()

	btn.MouseButton1Click:Connect(function()
		val = not val
		paint()
		onChanged(val)
	end)
end

local function addSlider(parent, text, minVal, maxVal, initialVal, onChanged)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 60)
	card.Size = UDim2.new(1, 0, 0, 56)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(45, 85, 165)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(0.72, -12, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = text
	lbl.TextColor3 = Color3.fromRGB(240, 246, 255)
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
	track.BackgroundColor3 = Color3.fromRGB(10, 16, 36)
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

local function addColorRow(parent, labelText, colors, initialColor, onSelect)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 60)
	card.Size = UDim2.new(1, 0, 0, 74)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(45, 85, 165)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 6)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(240, 246, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Position = UDim2.fromOffset(10, 30)
	row.Size = UDim2.new(1, -20, 0, 34)
	row.Parent = card

	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.Parent = row

	local selected = initialColor
	local btns = {}

	local function refresh()
		for cName, b in pairs(btns) do
			local active = (cName == selected)
			b.BackgroundColor3 = active and Color3.fromRGB(255, 225, 65) or Color3.fromRGB(32, 46, 92)
			b.TextColor3 = active and Color3.fromRGB(12, 18, 40) or Color3.fromRGB(225, 235, 255)
		end
	end

	for _, cName in ipairs(colors) do
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1 / #colors, -5, 1, 0)
		b.Font = Enum.Font.GothamBlack
		b.Text = cName
		b.TextSize = 11
		b.AutoButtonColor = false
		b.Parent = row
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

local function addBubbleInput(parent, labelText, placeholder, initialText, onSend)
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.fromRGB(18, 28, 60)
	card.Size = UDim2.new(1, 0, 0, 84)
	card.Parent = parent
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(45, 85, 165)
	stroke.Thickness = 1
	stroke.Parent = card

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(12, 5)
	lbl.Size = UDim2.new(1, -24, 0, 18)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(240, 246, 255)
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = card

	local box = Instance.new("TextBox")
	box.BackgroundColor3 = Color3.fromRGB(10, 16, 36)
	box.Position = UDim2.fromOffset(10, 28)
	box.Size = UDim2.new(1, -94, 0, 44)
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
	sendBtn.Position = UDim2.new(1, -78, 0, 28)
	sendBtn.Size = UDim2.fromOffset(68, 44)
	sendBtn.Font = Enum.Font.GothamBlack
	sendBtn.Text = "CHAT"
	sendBtn.TextColor3 = Color3.fromRGB(12, 18, 40)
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

-- Build 4 Tabs
createTab("Combat", 1)
createTab("Visual", 2)
createTab("Movement", 3)
createTab("Random", 4)

-- Tab 1: Combat
local combatPage = pages["Combat"]
addToggle(combatPage, "Aimbot", state.aimbotEnabled, function(v)
	state.aimbotEnabled = v
	fovRing.Visible = v
end)
addSlider(combatPage, "Aimbot Smoothness", 0, 100, state.aimbotSmoothness, function(v)
	state.aimbotSmoothness = v
end)
addToggle(combatPage, "Silent Aim", state.silentAimEnabled, function(v)
	state.silentAimEnabled = v
end)
addSlider(combatPage, "Hit Chance", 0, 100, state.hitChance, function(v)
	state.hitChance = v
end)

-- Tab 2: Visual
local visualPage = pages["Visual"]

local function resolveEspColor()
	if state.espColor == "Green" then
		return Color3.fromRGB(55, 235, 95)
	elseif state.espColor == "Rainbow" then
		return Color3.fromHSV((tick() * 0.25) % 1, 1, 1)
	end
	return Color3.fromRGB(255, 225, 65) -- Yellow default
end

local function clearEsp()
	for plr, h in pairs(activeHighlights) do
		if h and h.Parent then
			h:Destroy()
		end
		activeHighlights[plr] = nil
	end
end

local function syncPlayerEsp(plr)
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
		h.Name = "ModsHubESP"
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.FillTransparency = 0.45
		h.OutlineTransparency = 0
		h.Adornee = char
		h.Parent = guiParent
		activeHighlights[plr] = h
	end

	local col = resolveEspColor()
	h.FillColor = col
	h.OutlineColor = col
end

addToggle(visualPage, "ESP", state.espEnabled, function(v)
	state.espEnabled = v
	if not v then
		clearEsp()
	else
		for _, plr in ipairs(Players:GetPlayers()) do
			syncPlayerEsp(plr)
		end
	end
end)

addColorRow(visualPage, "ESP Color", { "Yellow", "Green", "Rainbow" }, state.espColor, function(colName)
	state.espColor = colName
	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			syncPlayerEsp(plr)
		end
	end
end)

-- Tab 3: Movement
local movementPage = pages["Movement"]

addToggle(movementPage, "Inf Jump", state.infJumpEnabled, function(v)
	state.infJumpEnabled = v
end)

addToggle(movementPage, "Jump Boost", state.jumpBoostEnabled, function(v)
	state.jumpBoostEnabled = v
	applyJumpState()
end)

addSlider(movementPage, "Jump Boost Power", 0, 100, state.jumpBoostPower, function(v)
	state.jumpBoostPower = v
	if state.jumpBoostEnabled then
		applyJumpState()
	end
end)

addToggle(movementPage, "CFrame", state.cframeEnabled, function(v)
	state.cframeEnabled = v
end)

addSlider(movementPage, "CFrame Speed Boost", 0, 500, state.cframeSpeedBoost, function(v)
	state.cframeSpeedBoost = v
end)

addToggle(movementPage, "Normal Speed", state.normalSpeedEnabled, function(v)
	state.normalSpeedEnabled = v
	applyNormalSpeedState()
end)

addSlider(movementPage, "Speed Boost", 0, 500, state.speedBoost, function(v)
	state.speedBoost = v
	if state.normalSpeedEnabled then
		applyNormalSpeedState()
	end
end)

addToggle(movementPage, "Noclip", state.noclipEnabled, function(v)
	setNoclipState(v)
end)

addToggle(movementPage, "Spin Bot", state.spinBotEnabled, function(v)
	state.spinBotEnabled = v
end)

addSlider(movementPage, "Spin Bot Speed", 0, 500, state.spinBotSpeed, function(v)
	state.spinBotSpeed = v
end)

addToggle(movementPage, "Fly", state.flyEnabled, function(v)
	state.flyEnabled = v
end)

addSlider(movementPage, "Fly Speed", 0, 500, state.flySpeed, function(v)
	state.flySpeed = v
end)

-- Tab 4: Random
local randomPage = pages["Random"]

addBubbleInput(randomPage, "Fake Bubble Chat", "Type anything...", state.fakeBubbleText, function(msg)
	triggerFakeBubbleChat(msg)
end)

addToggle(randomPage, "Invisible", state.invisibleEnabled, function(v)
	setInvisibleState(v)
end)

selectTab("Combat")

-- Draggable Floating Icon that Opens & Closes the GUI
local toggleIcon = Instance.new("TextButton")
toggleIcon.Name = "ModsHubToggleIcon"
toggleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
toggleIcon.BackgroundColor3 = Color3.fromRGB(16, 26, 62)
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
attachIconBadge(toggleIcon, "M", 22)

local function setGuiVisible(open)
	state.menuOpen = open
	if open then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(348, 420)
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

local function tryUnlockKey(raw)
	local cleaned = string.upper(string.gsub(tostring(raw or ""), "^%s*(.-)%s*$", "%1"))
	if cleaned == REQUIRED_KEY then
		state.unlocked = true
		keyStatus.Text = "Unlocked!"
		keyStatus.TextColor3 = Color3.fromRGB(95, 255, 145)
		task.wait(0.15)
		keyFrame.Visible = false
		hubBody.Visible = true
	else
		keyStatus.Text = 'Wrong key. Type "MODS".'
		keyStatus.TextColor3 = Color3.fromRGB(255, 95, 115)
	end
end

unlockBtn.MouseButton1Click:Connect(function()
	tryUnlockKey(keyBox.Text)
end)

keyBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		tryUnlockKey(keyBox.Text)
	end
end)

-- Start open so user sees the key gate right away
setGuiVisible(true)

-- Infinite Jump Handler
table.insert(connections, UserInputService.JumpRequest:Connect(function()
	if state.infJumpEnabled then
		local _, hum = getCharacterParts()
		if hum then
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end))

-- Aimbot & Silent Aim Target Helpers
local function getClosestTargetInFov()
	local radius = math.max(state.aimbotSmoothness, 1) * 2.2
	fovRing.Size = UDim2.fromOffset(radius * 2, radius * 2)

	local center = Vector2.new(Camera.ViewportSize.X * 0.5, Camera.ViewportSize.Y * 0.5)
	local bestPart = nil
	local bestDist = radius

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character then
			local hum = plr.Character:FindFirstChildOfClass("Humanoid")
			local head = plr.Character:FindFirstChild("Head") or plr.Character:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and head then
				local screenPos, onScreen = Camera:WorldToViewportPoint(head.Position)
				if onScreen and screenPos.Z > 0 then
					local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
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
	if state.hitChance <= 0 or math.random(1, 100) > state.hitChance then
		return nil
	end
	return getClosestTargetInFov()
end

pcall(function()
	if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			local method = getnamecallmethod()
			if state.unlocked and state.silentAimEnabled and not checkcaller() and self == workspace and (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList" or method == "Raycast") then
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

-- Main Runtime Loop
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.clamp(dt, 0.001, 0.05)
	if not state.unlocked then
		fovRing.Visible = false
		return
	end

	local _, hum, hrp = getCharacterParts()

	if state.jumpBoostEnabled and hum then
		applyJumpState()
	end

	if state.normalSpeedEnabled and hum and hum.WalkSpeed ~= state.speedBoost then
		hum.WalkSpeed = state.speedBoost
	end

	if state.cframeEnabled and hum and hrp and hum.MoveDirection.Magnitude > 0 then
		hrp.CFrame = hrp.CFrame + (hum.MoveDirection.Unit * (state.cframeSpeedBoost * 0.04) * (clampedDt * 60))
	end

	if state.spinBotEnabled and hrp then
		hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(state.spinBotSpeed * 0.35 * (clampedDt * 60)), 0)
	end

	if state.flyEnabled and hum and hrp then
		local move = hum.MoveDirection
		local upDown = 0
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then upDown += 1 end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then upDown -= 1 end
		local vel = (move * state.flySpeed) + Vector3.new(0, upDown * state.flySpeed, 0)
		hrp.AssemblyLinearVelocity = vel
		hrp.CFrame = hrp.CFrame + (vel * clampedDt)
	end

	if state.invisibleEnabled then
		setInvisibleState(true)
	end

	fovRing.Visible = state.aimbotEnabled
	if state.aimbotEnabled then
		local targetPart = getClosestTargetInFov()
		if targetPart then
			local alpha = math.clamp(state.aimbotSmoothness / 100, 0.03, 1)
			local targetCf = CFrame.lookAt(Camera.CFrame.Position, targetPart.Position)
			Camera.CFrame = Camera.CFrame:Lerp(targetCf, alpha)
		end
	end

	if state.espEnabled then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= localPlayer then
				if state.espColor == "Rainbow" and activeHighlights[plr] then
					local col = resolveEspColor()
					activeHighlights[plr].FillColor = col
					activeHighlights[plr].OutlineColor = col
				elseif not activeHighlights[plr] then
					syncPlayerEsp(plr)
				end
			end
		end
	end
end))

table.insert(connections, localPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	if state.unlocked then
		if state.jumpBoostEnabled then applyJumpState() end
		if state.normalSpeedEnabled then applyNormalSpeedState() end
		if state.noclipEnabled then setNoclipState(true) end
		if state.invisibleEnabled then setInvisibleState(true) end
	end
end))

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= localPlayer then
		table.insert(connections, plr.CharacterAdded:Connect(function()
			task.wait(0.25)
			if state.unlocked and state.espEnabled then
				syncPlayerEsp(plr)
			end
		end))
	end
end

table.insert(connections, Players.PlayerAdded:Connect(function(plr)
	table.insert(connections, plr.CharacterAdded:Connect(function()
		task.wait(0.25)
		if state.unlocked and state.espEnabled then
			syncPlayerEsp(plr)
		end
	end))
end))
