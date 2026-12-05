-- SONIC AI | Custom Roblox Script Maker (40 Prompts)
-- Mobile touch & executor-compatible Luau script
-- AI Icon: rbxassetid://9048447998

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Camera = workspace.CurrentCamera

local localPlayer = Players.LocalPlayer
local SONIC_AI_ICON = "rbxassetid://9048447998"
local SONIC_AI_THUMB = "rbxthumb://type=Asset&id=9048447998&w=150&h=150"

local activeConnections = {}
local activeHighlights = {}
local activeNoclipConn = nil
local activeFlyConn = nil
local activeFreecamConn = nil
local activeSpinConn = nil
local activeBhopConn = nil
local activePlatformPart = nil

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
if guiParent:FindFirstChild("SonicAiGui") then
	guiParent.SonicAiGui:Destroy()
end

local function getCharParts()
	local char = localPlayer.Character
	if not char then return nil, nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	return char, hum, hrp
end

local function extractNumber(text, fallback)
	local num = tonumber(string.match(tostring(text or ""), "%d+%.?%d*"))
	if not num then
		return fallback
	end
	return num
end

local function stopRuntimeGenerators()
	for _, conn in ipairs(activeConnections) do
		if conn and conn.Connected then
			conn:Disconnect()
		end
	end
	table.clear(activeConnections)

	if activeNoclipConn then activeNoclipConn:Disconnect() activeNoclipConn = nil end
	if activeFlyConn then activeFlyConn:Disconnect() activeFlyConn = nil end
	if activeFreecamConn then activeFreecamConn:Disconnect() activeFreecamConn = nil end
	if activeSpinConn then activeSpinConn:Disconnect() activeSpinConn = nil end
	if activeBhopConn then activeBhopConn:Disconnect() activeBhopConn = nil end
	if activePlatformPart and activePlatformPart.Parent then
		activePlatformPart:Destroy()
		activePlatformPart = nil
	end
	Camera.CameraType = Enum.CameraType.Custom
end

-- 40 Supported Prompt Generators
local function generateScriptFromPrompt(rawPrompt)
	local prompt = string.lower(string.gsub(tostring(rawPrompt or ""), "^%s*(.-)%s*$", "%1"))
	if prompt == "" then
		prompt = "give me a cframe speed boost 25"
	end

	-- 1. CFrame Speed Boost (amount)
	if string.find(prompt, "cframe") and string.find(prompt, "speed") then
		local amt = math.clamp(extractNumber(prompt, 25), 1, 500)
		local code = string.format([[
-- Sonic AI Generated: CFrame Speed Boost (%g)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local lp = Players.LocalPlayer
local speedAmt = %g

RunService.RenderStepped:Connect(function(dt)
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hrp and hum.MoveDirection.Magnitude > 0 then
		hrp.CFrame = hrp.CFrame + (hum.MoveDirection.Unit * (speedAmt * 0.04) * math.clamp(dt * 60, 0.1, 2))
	end
end)
]], amt, amt)
		return "CFrame Speed Boost (" .. tostring(amt) .. ")", code, function()
			stopRuntimeGenerators()
			table.insert(activeConnections, RunService.RenderStepped:Connect(function(dt)
				local _, hum, hrp = getCharParts()
				if hum and hrp and hum.MoveDirection.Magnitude > 0 then
					hrp.CFrame = hrp.CFrame + (hum.MoveDirection.Unit * (amt * 0.04) * math.clamp(dt * 60, 0.1, 2))
				end
			end))
		end
	end

	-- 2. Normal WalkSpeed Boost (amount)
	if (string.find(prompt, "walkspeed") or string.find(prompt, "normal speed") or string.find(prompt, "speed")) and not string.find(prompt, "fly") then
		local spd = math.clamp(extractNumber(prompt, 60), 1, 1000)
		local code = string.format([[
-- Sonic AI Generated: Speed Boost (%g)
local lp = game:GetService("Players").LocalPlayer
local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.WalkSpeed = %g end
]], spd, spd)
		return "Speed Boost (" .. tostring(spd) .. ")", code, function()
			local _, hum = getCharParts()
			if hum then hum.WalkSpeed = spd end
		end
	end

	-- 3. Jump Power / Jump Boost (amount)
	if string.find(prompt, "jump") and not string.find(prompt, "inf") and not string.find(prompt, "auto") and not string.find(prompt, "bhop") then
		local jp = math.clamp(extractNumber(prompt, 120), 10, 2000)
		local code = string.format([[
-- Sonic AI Generated: Jump Boost (%g)
local lp = game:GetService("Players").LocalPlayer
local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
if hum then
	hum.UseJumpPower = true
	hum.JumpPower = %g
end
]], jp, jp)
		return "Jump Boost (" .. tostring(jp) .. ")", code, function()
			local _, hum = getCharParts()
			if hum then
				hum.UseJumpPower = true
				hum.JumpPower = jp
			end
		end
	end

	-- 4. Infinite Jump
	if string.find(prompt, "inf jump") or string.find(prompt, "infinite jump") then
		local code = [[
-- Sonic AI Generated: Infinite Jump
local UIS = game:GetService("UserInputService")
local lp = game:GetService("Players").LocalPlayer
UIS.JumpRequest:Connect(function()
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
end)
]]
		return "Infinite Jump", code, function()
			stopRuntimeGenerators()
			table.insert(activeConnections, UserInputService.JumpRequest:Connect(function()
				local _, hum = getCharParts()
				if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
			end))
		end
	end

	-- 5. Fly (speed)
	if string.find(prompt, "fly") then
		local fSpd = math.clamp(extractNumber(prompt, 65), 1, 500)
		local code = string.format([[
-- Sonic AI Generated: Fly (%g)
local RunService = game:GetService("RunService")
local lp = game:GetService("Players").LocalPlayer
local flySpeed = %g

RunService.RenderStepped:Connect(function(dt)
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hum and hrp then
		hrp.AssemblyLinearVelocity = hum.MoveDirection * flySpeed
		hrp.CFrame = hrp.CFrame + (hum.MoveDirection * flySpeed * math.clamp(dt, 0.001, 0.05))
	end
end)
]], fSpd, fSpd)
		return "Fly (" .. tostring(fSpd) .. ")", code, function()
			stopRuntimeGenerators()
			activeFlyConn = RunService.RenderStepped:Connect(function(dt)
				local _, hum, hrp = getCharParts()
				if hum and hrp then
					hrp.AssemblyLinearVelocity = hum.MoveDirection * fSpd
					hrp.CFrame = hrp.CFrame + (hum.MoveDirection * fSpd * math.clamp(dt, 0.001, 0.05))
				end
			end)
		end
	end

	-- 6. Noclip
	if string.find(prompt, "noclip") then
		local code = [[
-- Sonic AI Generated: Noclip
local RunService = game:GetService("RunService")
local lp = game:GetService("Players").LocalPlayer
RunService.Stepped:Connect(function()
	local char = lp.Character
	if char then
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end
end)
]]
		return "Noclip", code, function()
			stopRuntimeGenerators()
			activeNoclipConn = RunService.Stepped:Connect(function()
				local char = getCharParts()
				if char then
					for _, p in ipairs(char:GetDescendants()) do
						if p:IsA("BasePart") then p.CanCollide = false end
					end
				end
			end)
		end
	end

	-- 7. Player ESP
	if string.find(prompt, "esp") then
		local code = [[
-- Sonic AI Generated: Player ESP
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= lp and plr.Character then
		local h = Instance.new("Highlight")
		h.Adornee = plr.Character
		h.FillColor = Color3.fromRGB(255, 220, 40)
		h.OutlineColor = Color3.fromRGB(255, 255, 255)
		h.Parent = plr.Character
	end
end
]]
		return "Player ESP", code, function()
			for _, h in pairs(activeHighlights) do
				if h and h.Parent then h:Destroy() end
			end
			table.clear(activeHighlights)
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= localPlayer and plr.Character then
					local h = Instance.new("Highlight")
					h.Adornee = plr.Character
					h.FillColor = Color3.fromRGB(255, 220, 40)
					h.OutlineColor = Color3.fromRGB(255, 255, 255)
					h.Parent = plr.Character
					activeHighlights[plr] = h
				end
			end
		end
	end

	-- 8. Hitbox Expander (size)
	if string.find(prompt, "hitbox") then
		local sizeVal = math.clamp(extractNumber(prompt, 12), 2, 100)
		local code = string.format([[
-- Sonic AI Generated: Hitbox Expander (%g)
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= lp and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
		local hrp = plr.Character.HumanoidRootPart
		hrp.Size = Vector3.new(%g, %g, %g)
		hrp.Transparency = 0.7
		hrp.CanCollide = false
	end
end
]], sizeVal, sizeVal, sizeVal, sizeVal)
		return "Hitbox Expander (" .. tostring(sizeVal) .. ")", code, function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= localPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
					local hrp = plr.Character.HumanoidRootPart
					hrp.Size = Vector3.new(sizeVal, sizeVal, sizeVal)
					hrp.Transparency = 0.7
					hrp.CanCollide = false
				end
			end
		end
	end

	-- 9. Gravity Changer (amount)
	if string.find(prompt, "gravity") then
		local grav = math.clamp(extractNumber(prompt, 45), 0, 500)
		local code = string.format([[
-- Sonic AI Generated: Gravity (%g)
workspace.Gravity = %g
]], grav, grav)
		return "Gravity (" .. tostring(grav) .. ")", code, function()
			workspace.Gravity = grav
		end
	end

	-- 10. Low Gravity / Moon Jump
	if string.find(prompt, "low grav") or string.find(prompt, "moon") then
		local code = [[
-- Sonic AI Generated: Low Gravity
workspace.Gravity = 35
]]
		return "Low Gravity", code, function()
			workspace.Gravity = 35
		end
	end

	-- 11. Reset Gravity & Speed
	if string.find(prompt, "reset") then
		local code = [[
-- Sonic AI Generated: Reset Movement & Gravity
workspace.Gravity = 196.2
local hum = game:GetService("Players").LocalPlayer.Character and game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.WalkSpeed = 16 hum.JumpPower = 50 end
]]
		return "Reset Character", code, function()
			stopRuntimeGenerators()
			workspace.Gravity = 196.2
			local _, hum = getCharParts()
			if hum then
				hum.WalkSpeed = 16
				hum.JumpPower = 50
			end
		end
	end

	-- 12. Night Time
	if string.find(prompt, "night") then
		local code = [[
-- Sonic AI Generated: Night Time
game:GetService("Lighting").ClockTime = 0.5
]]
		return "Night Time", code, function()
			Lighting.ClockTime = 0.5
		end
	end

	-- 13. Day Time
	if string.find(prompt, "day") then
		local code = [[
-- Sonic AI Generated: Day Time
game:GetService("Lighting").ClockTime = 14
]]
		return "Day Time", code, function()
			Lighting.ClockTime = 14
		end
	end

	-- 14. Fullbright
	if string.find(prompt, "fullbright") or string.find(prompt, "bright") then
		local code = [[
-- Sonic AI Generated: Fullbright
local L = game:GetService("Lighting")
L.Brightness = 3
L.ClockTime = 14
L.GlobalShadows = false
]]
		return "Fullbright", code, function()
			Lighting.Brightness = 3
			Lighting.ClockTime = 14
			Lighting.GlobalShadows = false
		end
	end

	-- 15. Camera FOV (amount)
	if string.find(prompt, "fov") then
		local fovVal = math.clamp(extractNumber(prompt, 100), 30, 120)
		local code = string.format([[
-- Sonic AI Generated: Camera FOV (%g)
workspace.CurrentCamera.FieldOfView = %g
]], fovVal, fovVal)
		return "Camera FOV (" .. tostring(fovVal) .. ")", code, function()
			Camera.FieldOfView = fovVal
		end
	end

	-- 16. Freecam
	if string.find(prompt, "freecam") or string.find(prompt, "free cam") then
		local code = [[
-- Sonic AI Generated: Freecam
local RunService = game:GetService("RunService")
local lp = game:GetService("Players").LocalPlayer
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
local pos = cam.CFrame.Position
RunService.RenderStepped:Connect(function(dt)
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	local move = hum and hum.MoveDirection or Vector3.zero
	pos += move * 60 * math.clamp(dt, 0.001, 0.05)
	cam.CFrame = CFrame.new(pos) * (cam.CFrame - cam.CFrame.Position)
end)
]]
		return "Freecam", code, function()
			stopRuntimeGenerators()
			Camera.CameraType = Enum.CameraType.Scriptable
			local camPos = Camera.CFrame.Position
			activeFreecamConn = RunService.RenderStepped:Connect(function(dt)
				local _, hum = getCharParts()
				local move = hum and hum.MoveDirection or Vector3.zero
				camPos += move * 60 * math.clamp(dt, 0.001, 0.05)
				Camera.CFrame = CFrame.new(camPos) * (Camera.CFrame - Camera.CFrame.Position)
			end)
		end
	end

	-- 17. Spinbot / Spin (speed)
	if string.find(prompt, "spin") then
		local spinSpd = math.clamp(extractNumber(prompt, 15), 1, 100)
		local code = string.format([[
-- Sonic AI Generated: Spin (%g)
local RunService = game:GetService("RunService")
local lp = game:GetService("Players").LocalPlayer
RunService.RenderStepped:Connect(function(dt)
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.CFrame *= CFrame.Angles(0, math.rad(%g * 60 * math.clamp(dt, 0.001, 0.05)), 0) end
end)
]], spinSpd, spinSpd)
		return "Spin (" .. tostring(spinSpd) .. ")", code, function()
			stopRuntimeGenerators()
			activeSpinConn = RunService.RenderStepped:Connect(function(dt)
				local _, _, hrp = getCharParts()
				if hrp then
					hrp.CFrame *= CFrame.Angles(0, math.rad(spinSpd * 60 * math.clamp(dt, 0.001, 0.05)), 0)
				end
			end)
		end
	end

	-- 18. Client Invisible
	if string.find(prompt, "invis") then
		local code = [[
-- Sonic AI Generated: Client Invisible
local char = game:GetService("Players").LocalPlayer.Character
if char then
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
	end
end
]]
		return "Client Invisible", code, function()
			local char = getCharParts()
			if char then
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
				end
			end
		end
	end

	-- 19. Client Visible
	if string.find(prompt, "vis") and not string.find(prompt, "invis") then
		local code = [[
-- Sonic AI Generated: Client Visible
local char = game:GetService("Players").LocalPlayer.Character
if char then
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end
	end
end
]]
		return "Client Visible", code, function()
			local char = getCharParts()
			if char then
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") then p.LocalTransparencyModifier = 0 end
				end
			end
		end
	end

	-- 21. Teleport Forward (studs)
	if string.find(prompt, "tp forward") or string.find(prompt, "teleport forward") or string.find(prompt, "dash") then
		local dist = math.clamp(extractNumber(prompt, 25), 1, 500)
		local code = string.format([[
-- Sonic AI Generated: Teleport Forward (%g)
local hrp = game:GetService("Players").LocalPlayer.Character and game:GetService("Players").LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
if hrp then hrp.CFrame = hrp.CFrame + (hrp.CFrame.LookVector * %g) end
]], dist, dist)
		return "Teleport Forward (" .. tostring(dist) .. ")", code, function()
			local _, _, hrp = getCharParts()
			if hrp then hrp.CFrame = hrp.CFrame + (hrp.CFrame.LookVector * dist) end
		end
	end

	-- 22. Teleport to Nearest Player
	if string.find(prompt, "tp") and (string.find(prompt, "player") or string.find(prompt, "nearest") or string.find(prompt, "closest")) then
		local code = [[
-- Sonic AI Generated: Teleport to Nearest Player
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
if myHrp then
	local nearestHrp, bestDist = nil, math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= lp and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			local d = (plr.Character.HumanoidRootPart.Position - myHrp.Position).Magnitude
			if d < bestDist then bestDist = d nearestHrp = plr.Character.HumanoidRootPart end
		end
	end
	if nearestHrp then myHrp.CFrame = nearestHrp.CFrame * CFrame.new(0, 0, 3) end
end
]]
		return "TP Nearest Player", code, function()
			local _, _, myHrp = getCharParts()
			if not myHrp then return end
			local nearestHrp, bestDist = nil, math.huge
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= localPlayer and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
					local d = (plr.Character.HumanoidRootPart.Position - myHrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						nearestHrp = plr.Character.HumanoidRootPart
					end
				end
			end
			if nearestHrp then
				myHrp.CFrame = nearestHrp.CFrame * CFrame.new(0, 0, 3)
			end
		end
	end

	-- 23. Auto Jump / Bunnyhop
	if string.find(prompt, "auto jump") or string.find(prompt, "bhop") or string.find(prompt, "bunny") then
		local code = [[
-- Sonic AI Generated: Auto Jump / Bunnyhop
local RunService = game:GetService("RunService")
local lp = game:GetService("Players").LocalPlayer
RunService.Heartbeat:Connect(function()
	local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
	if hum and hum.FloorMaterial ~= Enum.Material.Air then hum.Jump = true end
end)
]]
		return "Auto Jump", code, function()
			stopRuntimeGenerators()
			activeBhopConn = RunService.Heartbeat:Connect(function()
				local _, hum = getCharParts()
				if hum and hum.FloorMaterial ~= Enum.Material.Air then
					hum.Jump = true
				end
			end)
		end
	end

	-- 24. Walk on Water / Air Platform
	if string.find(prompt, "platform") or string.find(prompt, "water walk") or string.find(prompt, "jesus") then
		local code = [[
-- Sonic AI Generated: Underfoot Platform
local RunService = game:GetService("RunService")
local lp = game:GetService("Players").LocalPlayer
local part = Instance.new("Part")
part.Size = Vector3.new(8, 1, 8)
part.Anchored = true
part.Transparency = 0.4
part.Parent = workspace
RunService.RenderStepped:Connect(function()
	local hrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
	if hrp then part.Position = hrp.Position - Vector3.new(0, 3.6, 0) end
end)
]]
		return "Underfoot Platform", code, function()
			stopRuntimeGenerators()
			local part = Instance.new("Part")
			part.Size = Vector3.new(8, 1, 8)
			part.Anchored = true
			part.Transparency = 0.4
			part.Parent = workspace
			activePlatformPart = part
			table.insert(activeConnections, RunService.RenderStepped:Connect(function()
				local _, _, hrp = getCharParts()
				if hrp and part.Parent then
					part.Position = hrp.Position - Vector3.new(0, 3.6, 0)
				end
			end))
		end
	end

	-- 25. Clear ESP Highlights
	if string.find(prompt, "clear esp") or string.find(prompt, "remove esp") or string.find(prompt, "no esp") then
		local code = [[
-- Sonic AI Generated: Clear ESP
for _, obj in ipairs(workspace:GetDescendants()) do
	if obj:IsA("Highlight") then obj:Destroy() end
end
]]
		return "Clear ESP", code, function()
			for _, h in pairs(activeHighlights) do
				if h and h.Parent then h:Destroy() end
			end
			table.clear(activeHighlights)
		end
	end

	-- 26. Red ESP
	if string.find(prompt, "red esp") then
		local code = [[
-- Sonic AI Generated: Red ESP
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= lp and plr.Character then
		local h = Instance.new("Highlight")
		h.Adornee = plr.Character
		h.FillColor = Color3.fromRGB(255, 40, 40)
		h.Parent = plr.Character
	end
end
]]
		return "Red ESP", code, function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= localPlayer and plr.Character then
					local h = Instance.new("Highlight")
					h.Adornee = plr.Character
					h.FillColor = Color3.fromRGB(255, 40, 40)
					h.Parent = plr.Character
					activeHighlights[plr] = h
				end
			end
		end
	end

	-- 27. Blue ESP
	if string.find(prompt, "blue esp") then
		local code = [[
-- Sonic AI Generated: Blue ESP
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= lp and plr.Character then
		local h = Instance.new("Highlight")
		h.Adornee = plr.Character
		h.FillColor = Color3.fromRGB(40, 150, 255)
		h.Parent = plr.Character
	end
end
]]
		return "Blue ESP", code, function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= localPlayer and plr.Character then
					local h = Instance.new("Highlight")
					h.Adornee = plr.Character
					h.FillColor = Color3.fromRGB(40, 150, 255)
					h.Parent = plr.Character
					activeHighlights[plr] = h
				end
			end
		end
	end

	-- 28. Green ESP
	if string.find(prompt, "green esp") then
		local code = [[
-- Sonic AI Generated: Green ESP
local Players = game:GetService("Players")
local lp = Players.LocalPlayer
for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= lp and plr.Character then
		local h = Instance.new("Highlight")
		h.Adornee = plr.Character
		h.FillColor = Color3.fromRGB(50, 235, 90)
		h.Parent = plr.Character
	end
end
]]
		return "Green ESP", code, function()
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= localPlayer and plr.Character then
					local h = Instance.new("Highlight")
					h.Adornee = plr.Character
					h.FillColor = Color3.fromRGB(50, 235, 90)
					h.Parent = plr.Character
					activeHighlights[plr] = h
				end
			end
		end
	end

	-- 29. Remove Fog
	if string.find(prompt, "no fog") or string.find(prompt, "fog") then
		local code = [[
-- Sonic AI Generated: Clear Fog
game:GetService("Lighting").FogEnd = 100000
for _, inst in ipairs(game:GetService("Lighting"):GetChildren()) do
	if inst:IsA("Atmosphere") then inst.Density = 0 end
end
]]
		return "Clear Fog", code, function()
			Lighting.FogEnd = 100000
			for _, inst in ipairs(Lighting:GetChildren()) do
				if inst:IsA("Atmosphere") then inst.Density = 0 end
			end
		end
	end

	-- 30. Sunset / Golden Hour
	if string.find(prompt, "sunset") or string.find(prompt, "golden") then
		local code = [[
-- Sonic AI Generated: Sunset Lighting
local L = game:GetService("Lighting")
L.ClockTime = 17.8
L.Brightness = 2.2
]]
		return "Sunset Lighting", code, function()
			Lighting.ClockTime = 17.8
			Lighting.Brightness = 2.2
		end
	end

	-- 31. Camera Zoom Distance (studs)
	if string.find(prompt, "zoom") then
		local zMax = math.clamp(extractNumber(prompt, 250), 10, 2000)
		local code = string.format([[
-- Sonic AI Generated: Max Zoom (%g)
game:GetService("Players").LocalPlayer.CameraMaxZoomDistance = %g
]], zMax, zMax)
		return "Max Zoom (" .. tostring(zMax) .. ")", code, function()
			localPlayer.CameraMaxZoomDistance = zMax
		end
	end

	-- 32. First Person Lock
	if string.find(prompt, "first person") or string.find(prompt, "1st person") then
		local code = [[
-- Sonic AI Generated: First Person Lock
local lp = game:GetService("Players").LocalPlayer
lp.CameraMode = Enum.CameraMode.LockFirstPerson
]]
		return "First Person Lock", code, function()
			localPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
		end
	end

	-- 33. Third Person Unlock
	if string.find(prompt, "third person") or string.find(prompt, "3rd person") then
		local code = [[
-- Sonic AI Generated: Third Person
local lp = game:GetService("Players").LocalPlayer
lp.CameraMode = Enum.CameraMode.Classic
]]
		return "Third Person", code, function()
			localPlayer.CameraMode = Enum.CameraMode.Classic
		end
	end

	-- 34. Reset Camera to Character
	if string.find(prompt, "fix cam") or string.find(prompt, "reset cam") then
		local code = [[
-- Sonic AI Generated: Reset Camera
local lp = game:GetService("Players").LocalPlayer
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Custom
if lp.Character and lp.Character:FindFirstChildOfClass("Humanoid") then
	cam.CameraSubject = lp.Character:FindFirstChildOfClass("Humanoid")
end
]]
		return "Reset Camera", code, function()
			stopRuntimeGenerators()
			local _, hum = getCharParts()
			Camera.CameraType = Enum.CameraType.Custom
			if hum then Camera.CameraSubject = hum end
		end
	end

	-- 35. Sit Down
	if string.find(prompt, "sit") then
		local code = [[
-- Sonic AI Generated: Sit
local hum = game:GetService("Players").LocalPlayer.Character and game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.Sit = true end
]]
		return "Sit", code, function()
			local _, hum = getCharParts()
			if hum then hum.Sit = true end
		end
	end

	-- 36. Jump Out of Seat / Stand
	if string.find(prompt, "stand") or string.find(prompt, "unsit") then
		local code = [[
-- Sonic AI Generated: Stand Up
local hum = game:GetService("Players").LocalPlayer.Character and game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.Sit = false hum.Jump = true end
]]
		return "Stand Up", code, function()
			local _, hum = getCharParts()
			if hum then hum.Sit = false hum.Jump = true end
		end
	end

	-- 37. Fake Client Bubble Chat (text)
	if string.find(prompt, "bubble") or string.find(prompt, "chat") then
		local msg = string.match(tostring(rawPrompt or ""), '["\'](.-)["\']') or "Sonic AI!"
		local code = string.format([[
-- Sonic AI Generated: Client Bubble (%q)
local lp = game:GetService("Players").LocalPlayer
local head = lp.Character and lp.Character:FindFirstChild("Head")
if head then
	pcall(function() game:GetService("Chat"):Chat(head, %q, Enum.ChatColor.White) end)
end
]], msg, msg)
		return "Client Bubble", code, function()
			local char = getCharParts()
			local head = char and char:FindFirstChild("Head")
			if head then
				pcall(function() game:GetService("Chat"):Chat(head, msg, Enum.ChatColor.White) end)
			end
		end
	end

	-- 38. FPS Cap (amount)
	if string.find(prompt, "fps") then
		local cap = math.clamp(extractNumber(prompt, 60), 1, 240)
		local code = string.format([[
-- Sonic AI Generated: FPS Cap (%g)
if typeof(setfpscap) == "function" then setfpscap(%g) end
]], cap, cap)
		return "FPS Cap (" .. tostring(cap) .. ")", code, function()
			pcall(function()
				if typeof(setfpscap) == "function" then setfpscap(cap) end
			end)
		end
	end

	-- 39. Respawn Character
	if string.find(prompt, "respawn") or string.find(prompt, "rejoin char") then
		local code = [[
-- Sonic AI Generated: Respawn
local hum = game:GetService("Players").LocalPlayer.Character and game:GetService("Players").LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
if hum then hum.Health = 0 end
]]
		return "Respawn", code, function()
			local _, hum = getCharParts()
			if hum then hum.Health = 0 end
		end
	end

	-- 20 & 40. Stop All Generated Loops
	local code = [[
-- Sonic AI Generated: Stop Loops & Restore Camera
workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
]]
	return "Stop Loops / Default", code, function()
		stopRuntimeGenerators()
	end
end

-- ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SonicAiGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local function makeDraggable(target, handle)
	handle = handle or target
	local dragging = false
	local dragStart = Vector2.zero
	local startPos = target.Position

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = Vector2.new(input.Position.X, input.Position.Y)
			startPos = target.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local function applySonicAiIcon(parent, fallbackText, textSize)
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = SONIC_AI_ICON
	img.ScaleType = Enum.ScaleType.Crop
	img.Parent = parent
	Instance.new("UICorner", img).CornerRadius = UDim.new(1, 0)

	local fallback = Instance.new("TextLabel")
	fallback.BackgroundTransparency = 1
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.Font = Enum.Font.GothamBlack
	fallback.Text = fallbackText or "AI"
	fallback.TextColor3 = Color3.fromRGB(255, 220, 0)
	fallback.TextSize = textSize or 16
	fallback.Visible = false
	fallback.Parent = parent

	task.delay(1.2, function()
		if img and img.Parent and not img.IsLoaded then
			img.Image = SONIC_AI_THUMB
			task.delay(1.2, function()
				if img and img.Parent and not img.IsLoaded then
					img.Visible = false
					fallback.Visible = true
				end
			end)
		end
	end)
end

local toggleBall = Instance.new("TextButton")
toggleBall.Name = "SonicAiToggleBall"
toggleBall.AnchorPoint = Vector2.new(0.5, 0.5)
toggleBall.BackgroundColor3 = Color3.fromRGB(0, 72, 210)
toggleBall.Position = UDim2.new(0.08, 0, 0.5, 0)
toggleBall.Size = UDim2.fromOffset(58, 58)
toggleBall.Text = ""
toggleBall.AutoButtonColor = false
toggleBall.Parent = screenGui
Instance.new("UICorner", toggleBall).CornerRadius = UDim.new(1, 0)

local ballStroke = Instance.new("UIStroke")
ballStroke.Color = Color3.fromRGB(255, 220, 0)
ballStroke.Thickness = 2.5
ballStroke.Parent = toggleBall
applySonicAiIcon(toggleBall, "AI", 18)
makeDraggable(toggleBall)

local mainFrame = Instance.new("Frame")
mainFrame.Name = "SonicAiWindow"
mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
mainFrame.BackgroundColor3 = Color3.fromRGB(8, 22, 58)
mainFrame.BorderSizePixel = 0
mainFrame.Position = UDim2.fromScale(0.5, 0.5)
mainFrame.Size = UDim2.fromOffset(348, 415)
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui
Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(0, 195, 255)
mainStroke.Thickness = 2.5
mainStroke.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.BackgroundColor3 = Color3.fromRGB(0, 56, 168)
header.BorderSizePixel = 0
header.Size = UDim2.new(1, 0, 0, 44)
header.Parent = mainFrame
Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

local iconHolder = Instance.new("Frame")
iconHolder.AnchorPoint = Vector2.new(0, 0.5)
iconHolder.Position = UDim2.new(0, 10, 0.5, 0)
iconHolder.Size = UDim2.fromOffset(28, 28)
iconHolder.BackgroundColor3 = Color3.fromRGB(5, 16, 44)
iconHolder.Parent = header
Instance.new("UICorner", iconHolder).CornerRadius = UDim.new(1, 0)
applySonicAiIcon(iconHolder, "AI", 12)

local titleLbl = Instance.new("TextLabel")
titleLbl.BackgroundTransparency = 1
titleLbl.Position = UDim2.fromOffset(44, 0)
titleLbl.Size = UDim2.new(1, -118, 1, 0)
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.Text = "SONIC AI"
titleLbl.TextColor3 = Color3.fromRGB(255, 220, 0)
titleLbl.TextSize = 17
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = header

local promptCountBadge = Instance.new("TextLabel")
promptCountBadge.BackgroundColor3 = Color3.fromRGB(255, 220, 0)
promptCountBadge.Position = UDim2.new(1, -74, 0.5, -11)
promptCountBadge.Size = UDim2.fromOffset(62, 22)
promptCountBadge.Font = Enum.Font.GothamBold
promptCountBadge.Text = "40 PROMPTS"
promptCountBadge.TextColor3 = Color3.fromRGB(8, 22, 58)
promptCountBadge.TextSize = 9
promptCountBadge.Parent = header
Instance.new("UICorner", promptCountBadge).CornerRadius = UDim.new(0, 6)

makeDraggable(mainFrame, header)

local menuOpen = true
toggleBall.MouseButton1Click:Connect(function()
	menuOpen = not menuOpen
	if menuOpen then
		mainFrame.Visible = true
		mainFrame.Size = UDim2.fromOffset(10, 10)
		TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(348, 415)
		}):Play()
	else
		local t = TweenService:Create(mainFrame, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = UDim2.fromOffset(10, 10)
		})
		t:Play()
		t.Completed:Connect(function()
			if not menuOpen then
				mainFrame.Visible = false
			end
		end)
	end
end)

local promptBox = Instance.new("TextBox")
promptBox.Name = "PromptInput"
promptBox.BackgroundColor3 = Color3.fromRGB(5, 14, 38)
promptBox.Position = UDim2.fromOffset(10, 52)
promptBox.Size = UDim2.new(1, -20, 0, 44)
promptBox.Font = Enum.Font.Gotham
promptBox.PlaceholderText = 'Ask Sonic AI (e.g. "tp forward 35" or "sunset")...'
promptBox.PlaceholderColor3 = Color3.fromRGB(130, 160, 215)
promptBox.Text = "Give me a cframe speed boost 25"
promptBox.TextColor3 = Color3.fromRGB(255, 255, 255)
promptBox.TextSize = 12
promptBox.ClearTextOnFocus = false
promptBox.Parent = mainFrame
Instance.new("UICorner", promptBox).CornerRadius = UDim.new(0, 8)

local makeBtn = Instance.new("TextButton")
makeBtn.BackgroundColor3 = Color3.fromRGB(255, 220, 0)
makeBtn.Position = UDim2.fromOffset(10, 104)
makeBtn.Size = UDim2.new(0.34, -8, 0, 36)
makeBtn.Font = Enum.Font.GothamBlack
makeBtn.Text = "MAKE SCRIPT"
makeBtn.TextColor3 = Color3.fromRGB(8, 22, 58)
makeBtn.TextSize = 11
makeBtn.AutoButtonColor = false
makeBtn.Parent = mainFrame
Instance.new("UICorner", makeBtn).CornerRadius = UDim.new(0, 7)

local runBtn = Instance.new("TextButton")
runBtn.BackgroundColor3 = Color3.fromRGB(0, 140, 255)
runBtn.Position = UDim2.new(0.34, 6, 0, 104)
runBtn.Size = UDim2.new(0.33, -8, 0, 36)
runBtn.Font = Enum.Font.GothamBlack
runBtn.Text = "RUN"
runBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
runBtn.TextSize = 11
runBtn.AutoButtonColor = false
runBtn.Parent = mainFrame
Instance.new("UICorner", runBtn).CornerRadius = UDim.new(0, 7)

local copyBtn = Instance.new("TextButton")
copyBtn.BackgroundColor3 = Color3.fromRGB(18, 42, 98)
copyBtn.Position = UDim2.new(0.67, 4, 0, 104)
copyBtn.Size = UDim2.new(0.33, -8, 0, 36)
copyBtn.Font = Enum.Font.GothamBlack
copyBtn.Text = "COPY CODE"
copyBtn.TextColor3 = Color3.fromRGB(255, 220, 0)
copyBtn.TextSize = 11
copyBtn.AutoButtonColor = false
copyBtn.Parent = mainFrame
Instance.new("UICorner", copyBtn).CornerRadius = UDim.new(0, 7)

local statusBar = Instance.new("TextLabel")
statusBar.BackgroundTransparency = 1
statusBar.Position = UDim2.fromOffset(12, 144)
statusBar.Size = UDim2.new(1, -24, 0, 20)
statusBar.Font = Enum.Font.GothamBold
statusBar.Text = "Matched: CFrame Speed Boost (25)"
statusBar.TextColor3 = Color3.fromRGB(150, 225, 255)
statusBar.TextSize = 11
statusBar.TextXAlignment = Enum.TextXAlignment.Left
statusBar.Parent = mainFrame

local codeBox = Instance.new("TextBox")
codeBox.Name = "GeneratedCodeBox"
codeBox.BackgroundColor3 = Color3.fromRGB(5, 13, 34)
codeBox.Position = UDim2.fromOffset(10, 168)
codeBox.Size = UDim2.new(1, -20, 1, -178)
codeBox.Font = Enum.Font.Code
codeBox.MultiLine = true
codeBox.TextWrapped = false
codeBox.ClearTextOnFocus = false
codeBox.TextXAlignment = Enum.TextXAlignment.Left
codeBox.TextYAlignment = Enum.TextYAlignment.Top
codeBox.TextColor3 = Color3.fromRGB(220, 245, 255)
codeBox.TextSize = 11
codeBox.Text = ""
codeBox.Parent = mainFrame
Instance.new("UICorner", codeBox).CornerRadius = UDim.new(0, 8)

local currentRunner = nil

local function buildFromInput()
	local label, generatedCode, runner = generateScriptFromPrompt(promptBox.Text)
	currentRunner = runner
	codeBox.Text = generatedCode
	statusBar.Text = "Matched: " .. label
	statusBar.TextColor3 = Color3.fromRGB(255, 220, 0)
end

makeBtn.MouseButton1Click:Connect(buildFromInput)
promptBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		buildFromInput()
	end
end)

runBtn.MouseButton1Click:Connect(function()
	if not currentRunner then
		buildFromInput()
	end
	if currentRunner then
		local ok, err = pcall(currentRunner)
		if ok then
			statusBar.Text = "Executed generated script."
			statusBar.TextColor3 = Color3.fromRGB(110, 255, 150)
		else
			statusBar.Text = "Run error: " .. tostring(err)
			statusBar.TextColor3 = Color3.fromRGB(255, 90, 90)
		end
	end
end)

copyBtn.MouseButton1Click:Connect(function()
	local copied = false
	pcall(function()
		if typeof(setclipboard) == "function" then
			setclipboard(codeBox.Text)
			copied = true
		elseif typeof(toclipboard) == "function" then
			toclipboard(codeBox.Text)
			copied = true
		end
	end)
	if copied then
		statusBar.Text = "Copied Luau code to clipboard."
		statusBar.TextColor3 = Color3.fromRGB(110, 255, 150)
	else
		statusBar.Text = "Select & copy code from the box below."
		statusBar.TextColor3 = Color3.fromRGB(255, 220, 0)
	end
end)

buildFromInput()
