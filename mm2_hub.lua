-- MM2 HUB | Murder Mystery 2 Utility Hub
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
local playerHighlights = {}
local gunHighlights = {}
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
if guiParent:FindFirstChild("Mm2HubGui") then
	guiParent.Mm2HubGui:Destroy()
end

local state = {
	menuOpen = true,
	espInnocent = false, -- Green
	espMurderer = false, -- Red
	espSheriff = false,  -- Blue
	espDropGun = false,  -- Yellow
	autoFarmCoins = false,
	flySpeed = 42
}

local COLOR_INNOCENT = Color3.fromRGB(55, 235, 95)  -- Green
local COLOR_MURDERER = Color3.fromRGB(255, 45, 65)  -- Red
local COLOR_SHERIFF   = Color3.fromRGB(55, 155, 255) -- Blue
local COLOR_DROP_GUN  = Color3.fromRGB(255, 225, 55) -- Yellow

local function getCharParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function hasWeaponNamed(container, targetName)
	if not container then return false end
	local lowerTarget = string.lower(targetName)
	for _, item in ipairs(container:GetDescendants()) do
		if (item:IsA("Tool") or item:IsA("BasePart") or item:IsA("Model")) and string.lower(item.Name) == lowerTarget then
			return true
		end
	end
	return false
end

-- Detects role from Backpack, Character, or Player attributes/leaderstats when present
local function getPlayerRole(plr)
	if not plr then return "Innocent" end

	local char = plr.Character
	local backpack = plr:FindFirstChildOfClass("Backpack")

	if hasWeaponNamed(char, "Knife") or hasWeaponNamed(backpack, "Knife") then
		return "Murderer"
	end

	if hasWeaponNamed(char, "Gun") or hasWeaponNamed(backpack, "Gun") or hasWeaponNamed(char, "Revolver") or hasWeaponNamed(backpack, "Revolver") then
		return "Sheriff"
	end

	local attrRole = plr:GetAttribute("Role") or (char and char:GetAttribute("Role"))
	if typeof(attrRole) == "string" then
		local lowerRole = string.lower(attrRole)
		if string.find(lowerRole, "murd") then return "Murderer" end
		if string.find(lowerRole, "sher") then return "Sheriff" end
	end

	return "Innocent"
end

local function getRoleColor(role)
	if role == "Murderer" then
		return COLOR_MURDERER, state.espMurderer
	elseif role == "Sheriff" then
		return COLOR_SHERIFF, state.espSheriff
	end
	return COLOR_INNOCENT, state.espInnocent
end

local function clearPlayerHighlights()
	for plr, h in pairs(playerHighlights) do
		if h and h.Parent then
			h:Destroy()
		end
		playerHighlights[plr] = nil
	end
end

local function syncPlayerEsp(plr)
	if plr == localPlayer then
		if playerHighlights[plr] then
			playerHighlights[plr]:Destroy()
			playerHighlights[plr] = nil
		end
		return
	end

	local char = plr.Character
	if not char then
		if playerHighlights[plr] then
			playerHighlights[plr]:Destroy()
			playerHighlights[plr] = nil
		end
		return
	end

	local role = getPlayerRole(plr)
	local col, enabled = getRoleColor(role)

	if not enabled then
		if playerHighlights[plr] then
			playerHighlights[plr]:Destroy()
			playerHighlights[plr] = nil
		end
		return
	end

	local h = playerHighlights[plr]
	if not h or not h.Parent then
		h = Instance.new("Highlight")
		h.Name = "Mm2PlayerEsp"
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.FillTransparency = 0.45
		h.OutlineTransparency = 0
		h.Adornee = char
		h.Parent = guiParent
		playerHighlights[plr] = h
	end

	h.Adornee = char
	h.FillColor = col
	h.OutlineColor = col
end

local function isDroppedGun(inst)
	if not inst or not inst.Parent then return false end
	if inst:IsDescendantOf(localPlayer.Character) or inst:IsDescendantOf(localPlayer:FindFirstChildOfClass("Backpack")) then
		return false
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character and inst:IsDescendantOf(plr.Character) then
			return false
		end
		local bp = plr:FindFirstChildOfClass("Backpack")
		if bp and inst:IsDescendantOf(bp) then
			return false
		end
	end

	local lowerName = string.lower(inst.Name)
	if lowerName == "gun" or lowerName == "gundrop" or lowerName == "droppedgun" or string.find(lowerName, "gun") then
		if inst:IsA("BasePart") or inst:IsA("Model") or inst:IsA("Tool") then
			return true
		end
	end
	return false
end

local function getGunAdornee(inst)
	if inst:IsA("BasePart") then
		return inst
	elseif inst:IsA("Model") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	elseif inst:IsA("Tool") then
		return inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function clearGunHighlights()
	for target, h in pairs(gunHighlights) do
		if h and h.Parent then
			h:Destroy()
		end
		gunHighlights[target] = nil
	end
end

local function syncDroppedGunEsp()
	if not state.espDropGun then
		clearGunHighlights()
		return
	end

	local seen = {}
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if isDroppedGun(obj) then
			local adornee = getGunAdornee(obj)
			if adornee then
				seen[adornee] = true
				local h = gunHighlights[adornee]
				if not h or not h.Parent then
					h = Instance.new("Highlight")
					h.Name = "Mm2DropGunEsp"
					h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					h.FillTransparency = 0.35
					h.OutlineTransparency = 0
					h.Adornee = adornee
					h.FillColor = COLOR_DROP_GUN
					h.OutlineColor = COLOR_DROP_GUN
					h.Parent = guiParent
					gunHighlights[adornee] = h
				end
			end
		end
	end

	for adornee, h in pairs(gunHighlights) do
		if not seen[adornee] or not adornee.Parent then
			if h and h.Parent then
				h:Destroy()
			end
			gunHighlights[adornee] = nil
		end
	end
end

local function setAutoFarmNoclip(active)
	if active then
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

local function getCoinPosition(inst)
	if not inst or not inst.Parent then return nil end
	if string.lower(inst.Name) == "coin" or string.lower(inst.Name) == "coin_server" or string.find(string.lower(inst.Name), "coin") then
		if inst:IsA("BasePart") then
			return inst.Position
		elseif inst:IsA("Model") then
			local part = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
			if part then return part.Position end
		end
	end
	return nil
end

local function findNearestCoinPos(fromPos)
	local bestPos = nil
	local bestDist = math.huge
	for _, obj in ipairs(Workspace:GetDescendants()) do
		local pos = getCoinPosition(obj)
		if pos then
			local dist = (pos - fromPos).Magnitude
			if dist < bestDist then
				bestDist = dist
				bestPos = pos
			end
		end
	end
	return bestPos
end

-- ScreenGui & Custom Styling
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "Mm2HubGui"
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
	fb.Text = fallbackText or "MM2"
	fb.TextColor3 = Color3.fromRGB(255, 225, 55)
	fb.TextSize = textSize or 16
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
mainFrame.Name = "Mm2HubWindow"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(16, 12, 28)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(344, 375)
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(255, 65, 95)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local bgGrad = Instance.new("UIGradient")
bgGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 16, 52)),
	ColorSequenceKeypoint.new(0.55, Color3.fromRGB(16, 13, 30)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(48, 14, 28))
})
bgGrad.Rotation = 135
bgGrad.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(28, 15, 46)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local headerGrad = Instance.new("UIGradient")
headerGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(220, 35, 75)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(95, 35, 210))
})
headerGrad.Parent = header

local headerIcon = Instance.new("Frame")
headerIcon.AnchorPoint = Vector2.new(0, 0.5)
headerIcon.Position = UDim2.new(0, 10, 0.5, 0)
headerIcon.Size = UDim2.fromOffset(28, 28)
headerIcon.BackgroundColor3 = Color3.fromRGB(16, 12, 28)
headerIcon.Parent = header
Instance.new("UICorner", headerIcon).CornerRadius = UDim.new(1, 0)
attachIcon(headerIcon, "M", 13)

local headerTitle = Instance.new("TextLabel")
headerTitle.BackgroundTransparency = 1
headerTitle.Position = UDim2.fromOffset(44, 0)
headerTitle.Size = UDim2.new(1, -124, 1, 0)
headerTitle.Font = Enum.Font.GothamBlack
headerTitle.Text = "MM2 HUB"
headerTitle.TextColor3 = Color3.fromRGB(255, 230, 80)
headerTitle.TextSize = 17
headerTitle.TextXAlignment = Enum.TextXAlignment.Left
headerTitle.Parent = header

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -10, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(62, 26)
closeBtn.BackgroundColor3 = Color3.fromRGB(16, 12, 28)
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "CLOSE"
closeBtn.TextColor3 = Color3.fromRGB(255, 230, 80)
closeBtn.TextSize = 11
closeBtn.AutoButtonColor = false
closeBtn.Parent = header
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

local contentScroll = Instance.new("ScrollingFrame")
contentScroll.Name = "ContentScroll"
contentScroll.BackgroundTransparency = 1
contentScroll.BorderSizePixel = 0
contentScroll.Position = UDim2.fromOffset(10, 52)
contentScroll.Size = UDim2.new(1, -20, 1, -60)
contentScroll.ScrollBarThickness = 4
contentScroll.ScrollBarImageColor3 = Color3.fromRGB(255, 65, 95)
contentScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
contentScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
contentScroll.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = contentScroll

local function addEspToggle(labelText, accentColor, initialVal, onToggle)
	local row = Instance.new("Frame")
	row.BackgroundColor3 = Color3.fromRGB(26, 18, 42)
	row.Size = UDim2.new(1, 0, 0, 44)
	row.Parent = contentScroll
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local stroke = Instance.new("UIStroke")
	stroke.Color = accentColor
	stroke.Thickness = 1.25
	stroke.Transparency = 0.35
	stroke.Parent = row

	local swatch = Instance.new("Frame")
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 10, 0.5, 0)
	swatch.Size = UDim2.fromOffset(14, 14)
	swatch.BackgroundColor3 = accentColor
	swatch.Parent = row
	Instance.new("UICorner", swatch).CornerRadius = UDim.new(1, 0)

	local lbl = Instance.new("TextLabel")
	lbl.BackgroundTransparency = 1
	lbl.Position = UDim2.fromOffset(30, 0)
	lbl.Size = UDim2.new(0.66, -30, 1, 0)
	lbl.Font = Enum.Font.GothamBold
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(250, 245, 255)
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
			btn.BackgroundColor3 = accentColor
			btn.TextColor3 = Color3.fromRGB(16, 12, 24)
		else
			btn.Text = "OFF"
			btn.BackgroundColor3 = Color3.fromRGB(44, 32, 68)
			btn.TextColor3 = Color3.fromRGB(215, 205, 235)
		end
	end
	paint()

	btn.MouseButton1Click:Connect(function()
		current = not current
		paint()
		onToggle(current)
	end)
end

addEspToggle("Esp Innocent (Green)", COLOR_INNOCENT, state.espInnocent, function(v)
	state.espInnocent = v
	for _, plr in ipairs(Players:GetPlayers()) do syncPlayerEsp(plr) end
end)

addEspToggle("Esp Murderer (Red)", COLOR_MURDERER, state.espMurderer, function(v)
	state.espMurderer = v
	for _, plr in ipairs(Players:GetPlayers()) do syncPlayerEsp(plr) end
end)

addEspToggle("Esp Sheriff (Blue)", COLOR_SHERIFF, state.espSheriff, function(v)
	state.espSheriff = v
	for _, plr in ipairs(Players:GetPlayers()) do syncPlayerEsp(plr) end
end)

addEspToggle("Esp Drop Gun (Yellow)", COLOR_DROP_GUN, state.espDropGun, function(v)
	state.espDropGun = v
	syncDroppedGunEsp()
end)

addEspToggle("Auto Farm (Fly Coins)", Color3.fromRGB(0, 220, 190), state.autoFarmCoins, function(v)
	state.autoFarmCoins = v
	setAutoFarmNoclip(v)
	local _, hum, hrp = getCharParts()
	if hrp then
		hrp.AssemblyLinearVelocity = Vector3.zero
	end
	if hum and not v then
		hum.PlatformStand = false
	end
end)

-- Draggable Floating Icon that Opens & Closes the GUI
local toggleIcon = Instance.new("TextButton")
toggleIcon.Name = "Mm2ToggleIcon"
toggleIcon.AnchorPoint = Vector2.new(0.5, 0.5)
toggleIcon.BackgroundColor3 = Color3.fromRGB(26, 16, 44)
toggleIcon.Position = UDim2.new(0.08, 0, 0.5, 0)
toggleIcon.Size = UDim2.fromOffset(60, 60)
toggleIcon.Text = ""
toggleIcon.AutoButtonColor = false
toggleIcon.Parent = screenGui
Instance.new("UICorner", toggleIcon).CornerRadius = UDim.new(1, 0)

local iconStroke = Instance.new("UIStroke")
iconStroke.Color = Color3.fromRGB(255, 230, 80)
iconStroke.Thickness = 2.5
iconStroke.Parent = toggleIcon
attachIcon(toggleIcon, "MM2", 18)

local function setGuiVisible(open)
	state.menuOpen = open
	if open then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(344, 375)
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

-- Main Loop: Role ESP, Dropped Gun ESP & Coin Fly Auto-Farm
local espScanTimer = 0
table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	local clampedDt = math.clamp(dt, 0.001, 0.05)
	espScanTimer += clampedDt
	if espScanTimer >= 0.35 then
		espScanTimer = 0
		if state.espInnocent or state.espMurderer or state.espSheriff then
			for _, plr in ipairs(Players:GetPlayers()) do
				syncPlayerEsp(plr)
			end
		end
		if state.espDropGun then
			syncDroppedGunEsp()
		end
	end

	if state.autoFarmCoins then
		local _, hum, hrp = getCharParts()
		if hum and hrp then
			hum.PlatformStand = true
			hrp.AssemblyLinearVelocity = Vector3.zero
			local coinPos = findNearestCoinPos(hrp.Position)
			if coinPos then
				local delta = coinPos - hrp.Position
				local dist = delta.Magnitude
				if dist > 0.5 then
					local step = math.min(dist, state.flySpeed * clampedDt)
					local nextPos = hrp.Position + (delta.Unit * step)
					hrp.CFrame = CFrame.lookAt(nextPos, coinPos)
				end
			end
		end
	end
end))

table.insert(connections, localPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	if state.autoFarmCoins then
		setAutoFarmNoclip(true)
	end
end))

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= localPlayer then
		table.insert(connections, plr.CharacterAdded:Connect(function()
			task.wait(0.25)
			syncPlayerEsp(plr)
		end))
	end
end

table.insert(connections, Players.PlayerAdded:Connect(function(plr)
	table.insert(connections, plr.CharacterAdded:Connect(function()
		task.wait(0.25)
		syncPlayerEsp(plr)
	end))
end))
