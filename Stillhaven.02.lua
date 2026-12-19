local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = player:GetMouse()

local HUB_NAME = "Stillhaven"
local VERSION = "1.0.0"
local DISCORD_INVITE = "https://discord.gg/M56uzjvAsa"
local ICON = 4483362458

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()

local Window = Fluent:CreateWindow({
	Title = HUB_NAME,
	SubTitle = "v" .. VERSION,
	TabWidth = 160,
	Size = UDim2.fromOffset(580, 460),
	Acrylic = false,
	Theme = "Dark",
	MinimizeKey = Enum.KeyCode.K,
})

local idCounter = 0
local function nextId(prefix)
	idCounter += 1
	return prefix .. "_" .. idCounter
end

local function wrapTab(tab)
	local api = {}

	function api:Toggle(cfg)
		local t = tab:AddToggle(nextId("Toggle"), {
			Title = cfg.Title,
			Default = cfg.Value or false,
		})
		if cfg.Callback then
			t:OnChanged(function(v)
				cfg.Callback(v)
			end)
		end
		return {
			Set = function(_, v) t:SetValue(v) end,
		}
	end

	function api:Button(cfg)
		return tab:AddButton({
			Title = cfg.Title,
			Description = cfg.Desc or "",
			Callback = cfg.Callback,
		})
	end

	function api:Dropdown(cfg)
		local d = tab:AddDropdown(nextId("Dropdown"), {
			Title = cfg.Title,
			Values = cfg.Values or {},
			Multi = false,
			Default = cfg.Value or 1,
		})
		if cfg.Callback then
			d:OnChanged(function(v)
				cfg.Callback(v)
			end)
		end
		return {
			Refresh = function(_, values) d:SetValues(values) end,
			Select = function(_, val) d:SetValue(val) end,
		}
	end

	function api:Slider(cfg)
		local v = cfg.Value or {}
		local step = cfg.Step or 1
		local rounding = 0
		if step < 1 then
			rounding = step < 0.1 and 2 or 1
		end
		return tab:AddSlider(nextId("Slider"), {
			Title = cfg.Title,
			Default = v.Default or v.Min or 0,
			Min = v.Min or 0,
			Max = v.Max or 100,
			Rounding = rounding,
			Callback = cfg.Callback,
		})
	end

	function api:Keybind(cfg)
		return tab:AddKeybind(nextId("Keybind"), {
			Title = cfg.Title,
			Mode = "Toggle",
			Default = cfg.Value or "P",
			Callback = cfg.Callback,
		})
	end

	function api:Input(cfg)
		return tab:AddInput(nextId("Input"), {
			Title = cfg.Title,
			Default = cfg.Value or "",
			Placeholder = cfg.Placeholder or "",
			Numeric = false,
			Finished = false,
			Callback = cfg.Callback,
		})
	end

	function api:Paragraph(cfg)
		local p = tab:AddParagraph({
			Title = cfg.Title or "",
			Content = cfg.Desc or "",
		})
		return {
			SetTitle = function(_, title) p:SetTitle(title) end,
		}
	end

	return api
end

local TabRefs = {}
for _, name in ipairs({ "Auto Farm", "Items", "Survivor", "Piggy", "Self Play", "Visuals", "Movement", "Audio", "Misc", "Info" }) do
	TabRefs[name] = wrapTab(Window:AddTab({ Title = name, Icon = "" }))
end

local function notify(title, content, duration)
	Fluent:Notify({ Title = title, Content = content, Duration = duration or 3 })
end

local function getCharacter()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return char, hum, root
end

local function hasEnemyValue(inst)
	if not inst then return false end
	local enemy = inst:FindFirstChild("Enemy", true)
	return enemy ~= nil and enemy:IsA("BoolValue")
end

local function isPlayerPiggy(plr)
	if not plr then return false end
	if hasEnemyValue(plr) then return true end
	if plr.Character and hasEnemyValue(plr.Character) then return true end
	return false
end

local MAP_NAMES = {

	House = true,
	Station = true,
	Gallery = true,
	Forest = true,
	School = true,
	Hospital = true,
	Metro = true,
	Carnival = true,
	City = true,
	Mall = true,
	Outpost = true,
	Plant = true,

	Alleys = true,
	Store = true,
	Refinery = true,
	["Safe Place"] = true,
	Sewers = true,
	Factory = true,
	Port = true,
	Ship = true,
	Docks = true,
	Temple = true,
	Camp = true,
	Lab = true,

	Heist = true,
	Distraction = true,
	Breakout = true,
	Mansion = true,
	["Winter Holiday"] = true,
	["Distorted Holiday"] = true,
	["Holiday Spirit"] = true,
}


local currentMap = nil
local mapChangedCallbacks = {}
local watchedMapContainers = setmetatable({}, { __mode = "k" })
local MAP_CONTAINERS = { LoadedMap = true, GameFolder = true }

local function findMapIn(container)
	for _, c in ipairs(container:GetChildren()) do
		if MAP_NAMES[c.Name] and (c:IsA("Model") or c:IsA("Folder")) then
			return c
		end
	end
	return nil
end

local function scanForMap()
	local found = findMapIn(workspace)
	if found then return found end
	for name in pairs(MAP_CONTAINERS) do
		local container = workspace:FindFirstChild(name)
		if container then
			found = findMapIn(container)
			if found then return found end
		end
	end
	return nil
end

local refreshMap

local function watchMapContainer(container)
	if watchedMapContainers[container] then return end
	watchedMapContainers[container] = true
	container.ChildAdded:Connect(function() task.defer(refreshMap) end)
	container.ChildRemoved:Connect(function() task.defer(refreshMap) end)
end

refreshMap = function()
	local found = scanForMap()
	if found == currentMap then return end
	currentMap = found
	for _, cb in ipairs(mapChangedCallbacks) do
		task.spawn(cb, found)
	end
end

watchMapContainer(workspace)
for name in pairs(MAP_CONTAINERS) do
	local container = workspace:FindFirstChild(name)
	if container then watchMapContainer(container) end
end
workspace.ChildAdded:Connect(function(c)
	if MAP_CONTAINERS[c.Name] then
		watchMapContainer(c)
		task.defer(refreshMap)
	end
end)
currentMap = scanForMap()

do

local MiscTab = TabRefs["Misc"]

local deleteKillBricks = false
local killBrickToggle
local KILLBRICK_MAP = "House"

local function killBricksSupported()
	return currentMap ~= nil and currentMap.Name == KILLBRICK_MAP
end

local function killBricksActive()
	return deleteKillBricks and killBricksSupported()
end

local function isKillBrick(part)
	if not part:IsA("BasePart") then return false end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and Players:GetPlayerFromCharacter(model) then return false end
	local piggyFolder = workspace:FindFirstChild("PiggyNPC")
	if piggyFolder and part:IsDescendantOf(piggyFolder) then return false end

	local children = part:GetChildren()
	local count = #children
	if count ~= 2 and count ~= 3 then return false end

	local touchCount = 0
	local scriptCount = 0
	local soundCount = 0

	for _, child in ipairs(children) do
		if child:IsA("TouchTransmitter") then
			touchCount += 1
		elseif child:IsA("BaseScript") then
			scriptCount += 1
		elseif child:IsA("Sound") then
			soundCount += 1
		else
			return false
		end
	end

	if count == 2 and touchCount == 1 and scriptCount == 1 then
		return true
	end

	if count == 3 and touchCount == 1 and soundCount == 2 then
		return true
	end

	return false
end

local function removeAllKillBricks()
	local removed = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if isKillBrick(inst) then
			pcall(function() inst:Destroy() end)
			removed += 1
		end
	end
	return removed
end

local function checkKillBrickInstance(inst)
	local candidate = nil
	if inst:IsA("BasePart") then
		candidate = inst
	elseif inst.Parent and inst.Parent:IsA("BasePart") then
		candidate = inst.Parent
	end
	if candidate and candidate.Parent and isKillBrick(candidate) then
		pcall(candidate.Destroy, candidate)
	end
end

workspace.DescendantAdded:Connect(function(inst)
	if killBricksActive() then
		checkKillBrickInstance(inst)
	end
end)

table.insert(mapChangedCallbacks, function(map)
	if not deleteKillBricks then return end
	if map and map.Name == KILLBRICK_MAP then
		removeAllKillBricks()
		task.delay(2, function()
			if killBricksActive() then removeAllKillBricks() end
		end)
		notify("Misc", "House map loaded. Kill brick deletion resumed.")
	elseif map then
		notify("Misc", "Error: the current map isn't supported. Kill brick deletion is paused until the House map loads.", 5)
	end
end)



killBrickToggle = MiscTab:Toggle({
	Title = "Delete Kill Bricks",
	Value = false,
	Callback = function(v)
		if not v then
			deleteKillBricks = false
			return
		end
		if not killBricksSupported() then
			deleteKillBricks = false
			local mapName = currentMap and currentMap.Name or "none"
			notify("Misc", "Error: the current map isn't supported (current: " .. mapName .. "). Delete Kill Bricks only works on the House map.", 6)
			pcall(function() killBrickToggle:Set(false) end)
			return
		end
		deleteKillBricks = true
		local count = removeAllKillBricks()
		notify("Misc", "Deleted " .. count .. " kill brick(s). New ones are removed as they appear.")
	end,
})

local antiAfkOn = false
local AFK_TIMEOUT = 19 * 60
local lastMoveTime = os.clock()
local lastAfkPos = nil

UserInputService.InputBegan:Connect(function()
	lastMoveTime = os.clock()
end)

task.spawn(function()
	while true do
		local _, hum, root = getCharacter()
		if root then
			if not lastAfkPos or (root.Position - lastAfkPos).Magnitude > 0.5 then
				lastAfkPos = root.Position
				lastMoveTime = os.clock()
			end
		end

		if antiAfkOn and hum and hum.Health > 0 and root and (os.clock() - lastMoveTime >= AFK_TIMEOUT) then
			pcall(function()
				hum:Move(root.CFrame.LookVector, false)
				task.wait(0.1)
				if hum and hum.Parent then
					hum:Move(Vector3.zero, false)
				end
			end)
			if root and root.Parent then
				lastAfkPos = root.Position
			end
			lastMoveTime = os.clock()
		end
		task.wait(1)
	end
end)

MiscTab:Toggle({
	Title = "Anti-AFK",
	Value = false,
	Callback = function(v)
		antiAfkOn = v
		if v then
			lastMoveTime = os.clock()
			local _, _, root = getCharacter()
			lastAfkPos = root and root.Position or nil
		end
	end,
})

MiscTab:Button({
	Title = "Reset Character",
	Callback = function()
		local _, hum = getCharacter()
		if hum then
			hum.Health = 0
		else
			notify("Misc", "Character not found.")
		end
	end,
})

end

do

local FarmTab = TabRefs["Auto Farm"]
local SurvivorTabForEscape = TabRefs["Survivor"]

local autoPlay = false
local autoSkip = false
local autoEscape = false
local ignoreVisibility = false
local clickMethod = "All methods"
local PRESS_INTERVAL = 0.1

local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)

local function findMenu()
	local playerGui = player:FindFirstChild("PlayerGui")
	if not playerGui then return nil end
	return playerGui:FindFirstChild("MainMenu") or playerGui:FindFirstChild("MainMenu", true)
end

local function findPlay(menu)
	local path = menu:FindFirstChild("CenterFrame")
	path = path and path:FindFirstChild("CenterButtons")
	path = path and path:FindFirstChild("Frame")
	path = path and path:FindFirstChild("Play")
	return path or menu:FindFirstChild("Play", true)
end

local function findSkip(menu)
	return menu:FindFirstChild("Skip") or menu:FindFirstChild("Skip", true)
end

local function resolveClickable(obj)
	if not obj then return nil end
	if obj:IsA("GuiButton") then return obj end
	return obj:FindFirstChildWhichIsA("GuiButton", true) or obj
end

local function hiddenBy(obj)
	local cur = obj
	while cur and not cur:IsA("PlayerGui") do
		if cur:IsA("GuiObject") and not cur.Visible then return cur.Name end
		if cur:IsA("ScreenGui") and not cur.Enabled then return cur.Name end
		cur = cur.Parent
	end
	if obj:IsA("GuiObject") and (obj.AbsoluteSize.X <= 0 or obj.AbsoluteSize.Y <= 0) then
		return obj.Name .. " (size 0)"
	end
	return nil
end

local function isVisible(obj)
	return hiddenBy(obj) == nil
end

local SIGNALS = { "MouseButton1Down", "MouseButton1Click", "MouseButton1Up", "Activated", "TouchTap" }

local function fireSignals(btn)
	for _, name in ipairs(SIGNALS) do
		local ok, signal = pcall(function() return btn[name] end)
		if ok and signal then
			if typeof(getconnections) == "function" then
				pcall(function()
					for _, conn in ipairs(getconnections(signal)) do
						if conn.Function then
							task.spawn(conn.Function)
						else
							conn:Fire()
						end
					end
				end)
			elseif typeof(firesignal) == "function" then
				pcall(firesignal, signal)
			end
		end
	end
end

local function selectionPress(btn)
	if not VIM then return end
	pcall(function()
		local wasSelectable = btn.Selectable
		btn.Selectable = true
		GuiService.SelectedObject = btn
		task.wait()
		VIM:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
		task.wait(0.04)
		VIM:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
		task.wait()
		GuiService.SelectedObject = nil
		btn.Selectable = wasSelectable
	end)
end

local function realClick(obj)
	if not VIM then return end
	local screenGui = obj:FindFirstAncestorWhichIsA("ScreenGui")
	local inset = Vector2.zero
	if not (screenGui and screenGui.IgnoreGuiInset) then
		inset = GuiService:GetGuiInset()
	end
	local pos = obj.AbsolutePosition + obj.AbsoluteSize / 2 + inset

	pcall(function()
		VIM:SendMouseMoveEvent(pos.X - 3, pos.Y - 3, game)
		task.wait(0.05)
		VIM:SendMouseMoveEvent(pos.X, pos.Y, game)
		task.wait(0.05)
		VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
		task.wait(0.06)
		VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
	end)
end

local function pressButton(obj)
	local btn = resolveClickable(obj)
	if not btn then return end
	local m = clickMethod
	if m == "All methods" or m == "Signals only" then fireSignals(btn) end
	if m == "All methods" or m == "Selection + Enter only" then selectionPress(btn) end
	if m == "All methods" or m == "Real click only" then realClick(btn) end
end

local function tryPress(obj)
	if not obj then return end
	local btn = resolveClickable(obj)
	if ignoreVisibility or isVisible(btn) then
		pressButton(btn)
	end
end

task.spawn(function()
	while true do
		if autoPlay or autoSkip then
			local menu = findMenu()
			if menu then
				if autoPlay then tryPress(findPlay(menu)) end
				if autoSkip then tryPress(findSkip(menu)) end
			end
		end
		task.wait(PRESS_INTERVAL)
	end
end)

local function findOpenExitPart()
	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("Folder") and inst.Name == "ExitMarker" then
			local icon = inst:FindFirstChild("Icon")
			local isOpen = not (icon and icon:IsA("BillboardGui")) or icon.Enabled
			if isOpen then
				local exitPart = inst.Parent
				if exitPart and exitPart:IsA("BasePart") then
					return exitPart
				end
				exitPart = inst:FindFirstAncestorWhichIsA("BasePart")
				if exitPart then
					return exitPart
				end
			end
		end
	end
	return nil
end

task.spawn(function()
	while true do
		if autoEscape then
			local exitPart = findOpenExitPart()
			if exitPart then
				local char, hum, hrp = getCharacter()
				if char and hum and hrp and hum.Health > 0 then
					char:PivotTo(CFrame.new(exitPart.Position))
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
					if typeof(firetouchinterest) == "function" then
						pcall(firetouchinterest, hrp, exitPart, 0)
						task.wait(0.05)
						pcall(firetouchinterest, hrp, exitPart, 1)
					end
					task.wait(1.5)
				end
			end
		end
		task.wait(0.5)
	end
end)



FarmTab:Toggle({
	Title = "Auto Play",
	Value = false,
	Callback = function(v) autoPlay = v end,
})

FarmTab:Toggle({
	Title = "Auto Skip",
	Value = false,
	Callback = function(v) autoSkip = v end,
})

SurvivorTabForEscape:Toggle({
	Title = "Auto Escape",
	Value = false,
	Callback = function(v) autoEscape = v end,
})

FarmTab:Dropdown({
	Title = "Click Method",
	Values = { "All methods", "Signals only", "Selection + Enter only", "Real click only" },
	Value = "All methods",
	Callback = function(opt)
		clickMethod = type(opt) == "table" and opt[1] or opt
	end,
})

FarmTab:Toggle({
	Title = "Press Hidden Buttons",
	Value = false,
	Callback = function(v) ignoreVisibility = v end,
})



local selectMode = false
local selectedPart = nil
local confirmedPart = nil
local highlight = nil
local tpLooping = false
local tpLoopId = 0
local tpInterval = 0.01
local tpToggle

local function clearHighlight()
	if highlight then
		highlight:Destroy()
		highlight = nil
	end
end

local function selectPart(part)
	clearHighlight()
	selectedPart = part
	confirmedPart = nil

	highlight = Instance.new("Highlight")
	highlight.FillColor = Color3.fromRGB(255, 220, 0)
	highlight.Adornee = part
	highlight.Parent = part

	notify("Part Selected", "Press Confirm Selection to set \"" .. part.Name .. "\" as the target.")
end

local function tpToPart(part)
	local char, _, hrp = getCharacter()
	if char and hrp and part and part.Parent then
		char:PivotTo(CFrame.new(part.Position))
		return true
	end
	return false
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not selectMode then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local target = mouse.Target
	if target and target:IsA("BasePart") then
		selectPart(target)
	end
end)

FarmTab:Toggle({
	Title = "Select Mode",
	Value = false,
	Callback = function(v) selectMode = v end,
})

FarmTab:Button({
	Title = "Confirm Selection",
	Callback = function()
		if not selectedPart or not selectedPart.Parent then
			notify("Teleport", "Select a part first.")
			return
		end
		confirmedPart = selectedPart
		notify("Confirmed", "Teleport target set to \"" .. confirmedPart.Name .. "\".")
	end,
})

FarmTab:Button({
	Title = "Teleport Once",
	Callback = function()
		if not confirmedPart then
			notify("Teleport", "Confirm a part first.")
			return
		end
		tpToPart(confirmedPart)
	end,
})

tpToggle = FarmTab:Toggle({
	Title = "Nonstop Teleport",
	Value = false,
	Callback = function(v)
		tpLooping = v
		if not v then return end

		if not confirmedPart then
			notify("Teleport", "Confirm a part first.")
			tpToggle:Set(false)
			return
		end

		tpLoopId += 1
		local myId = tpLoopId

		task.spawn(function()
			while tpLooping and tpLoopId == myId do
				if not confirmedPart or not confirmedPart.Parent then
					tpToggle:Set(false)
					break
				end
				tpToPart(confirmedPart)
				task.wait(tpInterval)
			end
		end)
	end,
})

FarmTab:Slider({
	Title = "Nonstop Interval",
	Value = { Min = 0.01, Max = 1, Default = tpInterval },
	Step = 0.01,
	Callback = function(v) tpInterval = v end,
})

FarmTab:Button({
	Title = "Clear Selection",
	Callback = function()
		tpToggle:Set(false)
		clearHighlight()
		selectedPart = nil
		confirmedPart = nil
	end,
})

end

do

local SurvivorTab = TabRefs["Survivor"]

local autoKill = false
local flingPower = 800
local DELETE_DELAY = 1
local flinged = setmetatable({}, { __mode = "k" })

local function collectParts(root)
	local parts = {}
	if root:IsA("BasePart") then table.insert(parts, root) end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then table.insert(parts, d) end
	end
	return parts
end

local function flingAndDelete(npc)
	if not npc or not npc.Parent or flinged[npc] then return false end
	if Players:GetPlayerFromCharacter(npc) then return false end
	flinged[npc] = true

	local hum = npc:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function()
			hum.PlatformStand = true
			hum:ChangeState(Enum.HumanoidStateType.Physics)
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
					track:Stop(0)
				end
			end
		end)
	end

	local parts = collectParts(npc)
	for _, part in ipairs(parts) do
		pcall(function()
			part.Anchored = false
			part.CanCollide = false
		end)
	end

	local dir = Vector3.new(math.random() - 0.5, 0.7, math.random() - 0.5).Unit
	local spin = Vector3.new(math.random(-50, 50), math.random(-50, 50), math.random(-50, 50))
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		if os.clock() - t0 >= DELETE_DELAY or not npc.Parent then
			conn:Disconnect()
			pcall(function() npc:Destroy() end)
			return
		end
		for _, part in ipairs(parts) do
			if part.Parent then
				part.AssemblyLinearVelocity = dir * flingPower
				part.AssemblyAngularVelocity = spin
			end
		end
	end)

	return true
end

local function flingAllPiggies()
	local folder = workspace:FindFirstChild("PiggyNPC")
	if not folder then return 0 end

	local count = 0
	for _, inst in ipairs(folder:GetDescendants()) do
		if inst:IsA("Humanoid") and flingAndDelete(inst.Parent) then
			count += 1
		end
	end
	for _, child in ipairs(folder:GetChildren()) do
		if (child:IsA("Model") or child:IsA("BasePart")) and flingAndDelete(child) then
			count += 1
		end
	end
	return count
end

local hookedFolder = nil
local function hookFolder(folder)
	if hookedFolder == folder then return end
	hookedFolder = folder
	folder.DescendantAdded:Connect(function(d)
		if not autoKill then return end
		if d:IsA("Humanoid") then
			task.defer(function() flingAndDelete(d.Parent) end)
		elseif d.Parent == folder and (d:IsA("Model") or d:IsA("BasePart")) then
			task.delay(0.1, function() flingAndDelete(d) end)
		end
	end)
end

task.spawn(function()
	while true do
		if autoKill then
			local folder = workspace:FindFirstChild("PiggyNPC")
			if folder then
				hookFolder(folder)
				flingAllPiggies()
			end
		end
		task.wait(0.25)
	end
end)



SurvivorTab:Toggle({
	Title = "Auto Fling & Delete",
	Value = false,
	Callback = function(v) autoKill = v end,
})

SurvivorTab:Button({
	Title = "Fling & Delete Once",
	Callback = function()
		if not workspace:FindFirstChild("PiggyNPC") then
			notify("Survivor", "No PiggyNPC folder found.")
			return
		end
		notify("Survivor", "Flung " .. flingAllPiggies() .. " NPC(s).")
	end,
})



SurvivorTab:Slider({
	Title = "Fling Power",
	Value = { Min = 100, Max = 3000, Default = flingPower },
	Step = 50,
	Callback = function(v) flingPower = v end,
})

end

local PiggyTab = TabRefs["Piggy"]

do

local SelfPlayTab = TabRefs["Self Play"]

SelfPlayTab:Paragraph({
	Title = "Self Play",
	Desc = "Self Play is currently in development and will be available in a future update. Stay tuned!",
})

end

do

local MoveTab = TabRefs["Movement"]

local flying = false
local flySpeed = 60
local boostMultiplier = 2.5
local flyNoclip = true

local character, humanoid, root
local attachment, linearVelocity, alignOrientation
local flyConnection, noclipConnection
local originalCollision = {}
local currentVelocity = Vector3.zero
local flyToggle

local walkSpeed = 16
local jumpPower = 50
local allowJump = true
local firstPerson = false
local fieldOfView = 70

local function startNoclip()
	originalCollision = {}
	noclipConnection = RunService.Stepped:Connect(function()
		if not character then return end
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") then
				if originalCollision[part] == nil then
					originalCollision[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
	end)
end

local function stopNoclip()
	if noclipConnection then
		noclipConnection:Disconnect()
		noclipConnection = nil
	end
	for part, canCollide in pairs(originalCollision) do
		if part and part.Parent then
			part.CanCollide = canCollide
		end
	end
	originalCollision = {}
end

local function stopFlying()
	if not flying then return end
	flying = false

	if flyConnection then
		flyConnection:Disconnect()
		flyConnection = nil
	end

	stopNoclip()

	if linearVelocity then linearVelocity:Destroy() linearVelocity = nil end
	if alignOrientation then alignOrientation:Destroy() alignOrientation = nil end
	if attachment then attachment:Destroy() attachment = nil end

	if humanoid and humanoid.Parent then
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	if root and root.Parent then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function startFlying()
	character, humanoid, root = getCharacter()
	if not humanoid or not root or humanoid.Health <= 0 then return false end

	flying = true
	currentVelocity = Vector3.zero
	humanoid.PlatformStand = true

	attachment = Instance.new("Attachment")
	attachment.Name = "FlyAttachment"
	attachment.Parent = root

	linearVelocity = Instance.new("LinearVelocity")
	linearVelocity.Attachment0 = attachment
	linearVelocity.RelativeTo = Enum.ActuatorRelativeTo.World
	linearVelocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linearVelocity.MaxForce = math.huge
	linearVelocity.VectorVelocity = Vector3.zero
	linearVelocity.Parent = root

	alignOrientation = Instance.new("AlignOrientation")
	alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	alignOrientation.Attachment0 = attachment
	alignOrientation.RigidityEnabled = true
	alignOrientation.CFrame = root.CFrame.Rotation
	alignOrientation.Parent = root

	if flyNoclip then startNoclip() end

	flyConnection = RunService.RenderStepped:Connect(function(dt)
		if not root or not root.Parent or humanoid.Health <= 0 then
			if flyToggle then flyToggle:Set(false) else stopFlying() end
			return
		end

		local camCF = camera.CFrame
		local direction = Vector3.zero

		if UserInputService:IsKeyDown(Enum.KeyCode.W) then direction += camCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) then direction -= camCF.LookVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) then direction += camCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) then direction -= camCF.RightVector end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then direction += Vector3.yAxis end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then direction -= Vector3.yAxis end

		local speed = flySpeed
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
			speed *= boostMultiplier
		end

		local target = Vector3.zero
		if direction.Magnitude > 0 then
			target = direction.Unit * speed
		end

		currentVelocity = currentVelocity:Lerp(target, math.clamp(dt * 12, 0, 1))
		linearVelocity.VectorVelocity = currentVelocity

		local look = camCF.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 0.001 then
			alignOrientation.CFrame = CFrame.lookAt(Vector3.zero, flat.Unit)
		end
	end)

	return true
end

local function applyHumanoid()
	local _, hum = getCharacter()
	if not hum then return end
	if hum.WalkSpeed ~= walkSpeed then
		hum.WalkSpeed = walkSpeed
	end
	if hum.UseJumpPower and hum.JumpPower ~= jumpPower then
		hum.JumpPower = jumpPower
	end
	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, allowJump)
	end)
end

local function applyCameraMode()
	if firstPerson then
		player.CameraMode = Enum.CameraMode.LockFirstPerson
	else
		player.CameraMode = Enum.CameraMode.Classic
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 128
	end
end

task.spawn(function()
	while true do
		pcall(applyHumanoid)
		local cam = workspace.CurrentCamera
		if cam and cam.FieldOfView ~= fieldOfView then
			cam.FieldOfView = fieldOfView
		end
		task.wait(0.25)
	end
end)



flyToggle = MoveTab:Toggle({
	Title = "Fly",
	Value = false,
	Callback = function(v)
		if v then
			if not startFlying() then
				flyToggle:Set(false)
			end
		else
			stopFlying()
		end
	end,
})

MoveTab:Keybind({
	Title = "Fly Keybind",
	Value = "P",
	Callback = function()
		flyToggle:Set(not flying)
	end,
})

MoveTab:Toggle({
	Title = "Noclip While Flying",
	Value = true,
	Callback = function(v)
		flyNoclip = v
		if flying then
			if v then startNoclip() else stopNoclip() end
		end
	end,
})

MoveTab:Slider({
	Title = "Fly Speed",
	Value = { Min = 10, Max = 300, Default = flySpeed },
	Step = 5,
	Callback = function(v) flySpeed = v end,
})

MoveTab:Slider({
	Title = "Boost Multiplier",
	Value = { Min = 1, Max = 6, Default = boostMultiplier },
	Step = 0.5,
	Callback = function(v) boostMultiplier = v end,
})

MoveTab:Paragraph({
	Title = "Controls",
	Desc = "W/A/S/D to move, Space to rise, Ctrl to descend, hold Shift to boost.",
})



MoveTab:Slider({
	Title = "Walk Speed",
	Value = { Min = 0, Max = 100, Default = walkSpeed },
	Step = 1,
	Callback = function(v)
		walkSpeed = v
		pcall(applyHumanoid)
	end,
})

MoveTab:Slider({
	Title = "Jump Power",
	Value = { Min = 0, Max = 200, Default = jumpPower },
	Step = 5,
	Callback = function(v)
		jumpPower = v
		pcall(applyHumanoid)
	end,
})

MoveTab:Toggle({
	Title = "Allow Jumping",
	Value = true,
	Callback = function(v)
		allowJump = v
		pcall(applyHumanoid)
	end,
})



MoveTab:Toggle({
	Title = "First Person View",
	Value = false,
	Callback = function(v)
		firstPerson = v
		applyCameraMode()
	end,
})

MoveTab:Slider({
	Title = "Field of View",
	Value = { Min = 30, Max = 120, Default = fieldOfView },
	Step = 1,
	Callback = function(v) fieldOfView = v end,
})

player.CharacterAdded:Connect(function()
	if flying then
		flyToggle:Set(false)
	end
	task.wait(0.5)
	pcall(applyHumanoid)
	applyCameraMode()
end)

end

local VisualsTab = TabRefs["Visuals"]

local KEY_MESH_IDS = { ["456878024"] = true }
local AMMO_MESH_IDS = { ["725833400"] = true }
local CARD_MESH_IDS = {}
local OTHER_MESH_NAMES = {
	["31584522"] = "Torch",
	["72012879"] = "Gun",
	["4687178936"] = "Coin",
	["16190555"] = "Apple",
}

local IGNORED_FOLDERS = {
	GameFolder = true,
	InteractableEffects = true,
	PiggyNPC = true,
	LoadedMap = true,
	MainMenuForest = true,
}

local CATEGORY_COLORS = {
	Keys = Color3.fromRGB(255, 220, 0),
	Cards = Color3.fromRGB(80, 160, 255),
	Ammo = Color3.fromRGB(90, 255, 120),
	Other = Color3.fromRGB(230, 230, 230),
	Piggy = Color3.fromRGB(255, 90, 90),
	Ability = Color3.fromRGB(80, 160, 255),
	Survivor = Color3.fromRGB(90, 255, 120),
	Bots = Color3.fromRGB(255, 145, 0),
}

local TRAP_NAMES = {
	AlarmTrap = true,
	AlarmTrapAlt = true,
	BigTrap = true,
	BlackHoleTrap = true,
	BlackHoleTrapAlt = true,
	CoffinTrap_TombstoneAlt = true,
	ConcoctionTrap = true,
	CrawlTrap = true,
	CrawlTrapAlt = true,
	DefaultTrap = true,
	EggTrap = true,
	EggTrapAlt = true,
	InflatableTrap = true,
	LovestruckTrap = true,
	MouseTrap = true,
	MouseTrapAlt = true,
	SlipperyTrap = true,
	SlowTrap = true,
	SlowTrapAlt = true,
	SmallTrap = true,
	SnowpiggyTrap = true,
	SnowpiggyTrapAlt = true,
	TeleportTrap = true,
	TeleportTrapAlt = true,
}

local TRAP_COLOR = Color3.fromRGB(255, 120, 0)

local deleteTraps = false
local trapConnection = nil
local trapLoopId = 0

local function isTrapInstance(inst)
	return TRAP_NAMES[inst.Name] == true
		and (inst:IsA("Model") or inst:IsA("BasePart"))
		and not (player.Character and inst:IsDescendantOf(player.Character))
end

local function destroyTrap(inst)
	if not inst.Parent then return false end
	return (pcall(inst.Destroy, inst))
end

local function removeAllTraps()
	local removed = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if isTrapInstance(inst) and destroyTrap(inst) then
			removed += 1
		end
	end
	return removed
end

local function stopTrapMonitor()
	trapLoopId += 1
	if trapConnection then
		trapConnection:Disconnect()
		trapConnection = nil
	end
end

local function startTrapMonitor()
	stopTrapMonitor()
	local myId = trapLoopId

	trapConnection = workspace.DescendantAdded:Connect(function(inst)
		if deleteTraps and isTrapInstance(inst) then
			destroyTrap(inst)
		end
	end)

	task.spawn(function()
		while deleteTraps and trapLoopId == myId do
			task.wait(1)
			if deleteTraps and trapLoopId == myId then
				pcall(removeAllTraps)
			end
		end
	end)
end

TabRefs["Survivor"]:Toggle({
	Title = "Delete Traps",
	Value = false,
	Callback = function(v)
		deleteTraps = v
		if v then
			local count = removeAllTraps()
			startTrapMonitor()
			notify("Survivor", "Deleted " .. count .. " trap(s). New traps will be deleted automatically.")
		else
			stopTrapMonitor()
		end
	end,
})

TabRefs["Survivor"]:Button({
	Title = "Delete Traps Once",
	Callback = function()
		local count = removeAllTraps()
		notify("Survivor", "Deleted " .. count .. " trap(s).")
	end,
})

local visPiggy = false
local visAbility = false
local visSurvivor = false
local visFriendlyNpcs = false
local visBots = false
local visTraps = false
local visTrapNames = false
local visObjects = false
local visNames = false
local visFilter = "All"
local highlightStyle = "Highlight Mode"

local ONE_TIME_USE = "One Time Use"
local MULTI_USE = "Multi Use"

local visuals = {}

local function isNumeric(name)
	return string.match(name, "^%-?%d+$") ~= nil
end

local function meshNumber(meshId)
	return string.match(meshId, "(%d+)%s*$")
end

local function keyColorName(part)
	if not part then return "Unknown" end
	local ok, name = pcall(function() return part.BrickColor.Name end)
	if ok and name and name ~= "" then
		return name
	end
	return "Unknown"
end

local function classifyMesh(meshId)
	local num = meshNumber(meshId)
	if not num then return nil end
	if KEY_MESH_IDS[num] then return "Keys", nil end
	if AMMO_MESH_IDS[num] then return "Ammo", nil end
	if CARD_MESH_IDS[num] then return "Cards", nil end
	if OTHER_MESH_NAMES[num] then return "Other", OTHER_MESH_NAMES[num] end
	return nil
end

local function meshOf(inst)
	if inst:IsA("MeshPart") then
		return inst.MeshId, inst
	end
	if inst:IsA("SpecialMesh") and inst.Parent and inst.Parent:IsA("BasePart") then
		return inst.MeshId, inst.Parent
	end
	return nil
end

local function scanForMesh(root)
	local best
	local list = { root }
	for _, d in ipairs(root:GetDescendants()) do
		table.insert(list, d)
	end
	for _, inst in ipairs(list) do
		local meshId, part = meshOf(inst)
		if meshId and meshId ~= "" then
			local category, knownName = classifyMesh(meshId)
			if category and (not best or (best.category == "Other" and category ~= "Other")) then
				best = { category = category, meshPart = part, knownName = knownName }
			end
		end
	end
	return best
end

local function promptNameOf(root)
	local prompt = root:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not prompt and root:IsA("ProximityPrompt") then
		prompt = root
	end
	if not prompt then return nil end

	if prompt.ObjectText and prompt.ObjectText ~= "" then
		return prompt.ObjectText
	end
	if prompt.ActionText and prompt.ActionText ~= "" then
		return prompt.ActionText
	end
	return nil
end

local function isContainer(inst)
	return (inst:IsA("Folder") or inst:IsA("Model")) and isNumeric(inst.Name)
end

local function insideContainer(inst)
	local cur = inst.Parent
	while cur and cur ~= workspace do
		if isContainer(cur) then return true end
		cur = cur.Parent
	end
	return false
end

local function insideIgnoredFolder(inst)
	local cur = inst
	while cur and cur ~= workspace do
		if IGNORED_FOLDERS[cur.Name] or MAP_NAMES[cur.Name] then
			return true
		end
		cur = cur.Parent
	end
	return false
end

local function findPart(root)
	if root:IsA("BasePart") then return root end
	if root:IsA("Model") and root.PrimaryPart then return root.PrimaryPart end
	return root:FindFirstChildWhichIsA("BasePart", true)
end

local function isIgnored(inst, piggyFolder)
	if piggyFolder and inst:IsDescendantOf(piggyFolder) then return true end
	if insideIgnoredFolder(inst) then return true end
	if hasEnemyValue(inst) then return true end
	local model = inst:FindFirstAncestorOfClass("Model")
	if model and (Players:GetPlayerFromCharacter(model) or hasEnemyValue(model)) then return true end
	return false
end

local function piggyModels()
	local out = {}
	local folder = workspace:FindFirstChild("PiggyNPC")
	if folder then
		for _, d in ipairs(folder:GetDescendants()) do
			if d:IsA("Humanoid") and d.Parent then
				out[d.Parent] = true
			end
		end
	end
	return out
end

local function buildInfo(root)
	local info = scanForMesh(root) or { category = "Other" }
	info.promptName = promptNameOf(root)
	return info
end

local function gatherItems()
	local found = {}
	local piggyFolder = workspace:FindFirstChild("PiggyNPC")

	for _, container in ipairs(workspace:GetChildren()) do
		if isContainer(container) and not isIgnored(container, piggyFolder) then
			for _, child in ipairs(container:GetChildren()) do
				if not found[child] and not isIgnored(child, piggyFolder) then
					found[child] = buildInfo(child)
				end
			end
		end
	end

	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("BasePart") and not found[inst] then
			local hasMesh = inst:IsA("MeshPart") or inst:FindFirstChildOfClass("SpecialMesh") ~= nil
			local hasPrompt = inst:FindFirstChildOfClass("ProximityPrompt") ~= nil
			if (hasMesh or hasPrompt) and not insideContainer(inst) and not isIgnored(inst, piggyFolder) then
				local info
				if inst:IsA("MeshPart") and inst.MeshId ~= "" then
					local cat, knownName = classifyMesh(inst.MeshId)
					if cat then
						info = { category = cat, meshPart = inst, knownName = knownName }
					end
				elseif hasMesh then
					local sm = inst:FindFirstChildOfClass("SpecialMesh")
					if sm and sm.MeshId ~= "" then
						local cat, knownName = classifyMesh(sm.MeshId)
						if cat then
							info = { category = cat, meshPart = inst, knownName = knownName }
						end
					end
				end
				local pname = hasPrompt and promptNameOf(inst) or nil
				if info or pname then
					info = info or { category = "Other" }
					info.promptName = pname
					found[inst] = info
				end
			end
		end
	end

	return found
end

local function itemLabel(root, info)
	if info.promptName then
		return info.promptName
	end
	if info.category == "Keys" then
		return "Key (" .. keyColorName(info.meshPart) .. ")"
	elseif info.category == "Ammo" then
		return "Gun Ammo"
	elseif info.category == "Cards" then
		return "Card"
	end
	if info.knownName then
		return info.knownName
	end
	if isNumeric(root.Name) then
		return "Unknown"
	end
	return root.Name
end

local ONE_TIME_ATTRS = { "OneTime", "OneTimeUse", "SingleUse", "UseOnce", "Consumable" }
local MULTI_USE_ATTRS = { "MultiUse", "Reusable", "Repeatable" }

local usageByPrompt = setmetatable({}, { __mode = "k" })
local usageBySignature = {}
local usageWatching = setmetatable({}, { __mode = "k" })

local function usagePromptOf(root)
	if root:IsA("ProximityPrompt") then return root end
	return root:FindFirstChildWhichIsA("ProximityPrompt", true)
end

local function usageSignature(prompt)
	local obj = prompt.ObjectText or ""
	if obj == "" then return nil end
	return obj .. "|" .. (prompt.ActionText or "")
end

local function explicitUsage(root, prompt)
	for _, holder in ipairs({ root, prompt }) do
		local one, multi = false, false
		for _, n in ipairs(ONE_TIME_ATTRS) do
			if holder:GetAttribute(n) == true then one = true end
		end
		for _, n in ipairs(MULTI_USE_ATTRS) do
			if holder:GetAttribute(n) == true then multi = true end
		end
		local uses = holder:GetAttribute("MaxUses")
		if type(uses) ~= "number" then uses = holder:GetAttribute("Uses") end
		if type(uses) == "number" then
			if uses == 1 then one = true elseif uses > 1 then multi = true end
		end
		if one and not multi then return ONE_TIME_USE end
		if multi and not one then return MULTI_USE end
	end
	return nil
end

local function itemRequiredOf(prompt)
	local req = prompt:GetAttribute("ItemRequired")
	return type(req) == "string" and req ~= ""
end

local function classifyUsage(root, info)
	local prompt = usagePromptOf(root)
	if not prompt then return nil end

	local explicit = explicitUsage(root, prompt)
	if explicit then return explicit end

	local learned = usageByPrompt[prompt]
	if learned then return learned end

	local sig = usageSignature(prompt)
	if sig and usageBySignature[sig] then
		return usageBySignature[sig]
	end

	if (root.Parent and isContainer(root.Parent)) or info.category ~= "Other" or info.knownName then
		return ONE_TIME_USE
	end

	if itemRequiredOf(prompt) then
		return ONE_TIME_USE
	end

	return nil
end

local function recordUsage(prompt, result)
	usageByPrompt[prompt] = result
	local sig = usageSignature(prompt)
	if sig then
		local existing = usageBySignature[sig]
		if existing == nil then
			usageBySignature[sig] = result
		elseif existing ~= result then
			usageBySignature[sig] = false
		end
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt, plr)
	if plr ~= player or usageByPrompt[prompt] or usageWatching[prompt] then return end
	usageWatching[prompt] = true

	task.spawn(function()
		local sawDisabled = false
		local result = nil
		local t0 = os.clock()

		while os.clock() - t0 < 6 do
			task.wait(0.25)
			if not prompt:IsDescendantOf(workspace) then
				result = ONE_TIME_USE
				break
			end
			if not prompt.Enabled then
				sawDisabled = true
			elseif sawDisabled then
				result = MULTI_USE
				break
			end
		end

		if not result then
			result = sawDisabled and ONE_TIME_USE or MULTI_USE
		end

		usageWatching[prompt] = nil
		recordUsage(prompt, result)
	end)
end)

local function subNameOf(inst, text)
	if not inst:IsA("Model") then return nil end
	local n = inst.Name
	if isNumeric(n) or string.lower(n) == string.lower(text) then return nil end
	return n
end

local boxGui = nil
local activeBoxes = {}
local boxCount = 0
local boxConnection = nil
local BOX_CORNERS = {}
for _, x in ipairs({ -0.5, 0.5 }) do
	for _, y in ipairs({ -0.5, 0.5 }) do
		for _, z in ipairs({ -0.5, 0.5 }) do
			table.insert(BOX_CORNERS, Vector3.new(x, y, z))
		end
	end
end

local function tryParentGui(gui, parent)
	if not parent then return false end
	local ok = pcall(function() gui.Parent = parent end)
	return ok and gui.Parent == parent
end

local function getBoxGui()
	if boxGui and boxGui.Parent then return boxGui end
	local gui = Instance.new("ScreenGui")
	gui.Name = "StillhavenBoxes"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local candidates = {}
	if typeof(gethui) == "function" then
		local ok, h = pcall(gethui)
		if ok and h then table.insert(candidates, h) end
	end
	table.insert(candidates, game:GetService("CoreGui"))
	table.insert(candidates, player:FindFirstChildOfClass("PlayerGui"))

	for _, parent in ipairs(candidates) do
		if tryParentGui(gui, parent) then break end
	end
	boxGui = gui
	return gui
end

local function makeBoxLabel(parent, text, color, size, font, anchor, position, align)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AutomaticSize = Enum.AutomaticSize.XY
	l.Size = UDim2.new()
	l.AnchorPoint = anchor
	l.Position = position
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	l.TextStrokeTransparency = 0.4
	l.Font = font
	l.TextSize = size
	l.TextXAlignment = align
	l.TextWrapped = false
	l.Parent = parent
	return l
end

local function updateBox(box, cam)
	local target, part = box.target, box.part
	if not (target.Parent and part.Parent) then
		box.frame.Visible = false
		return
	end

	local cf, size
	if box.isModel then
		local now = os.clock()
		if now >= box.nextBounds then
			box.nextBounds = now + 0.3
			local ok, bbCF, bbSize = pcall(target.GetBoundingBox, target)
			if ok then
				box.offset = part.CFrame:ToObjectSpace(bbCF)
				box.size = bbSize
			end
		end
		cf = part.CFrame * box.offset
		size = box.size
	else
		cf = part.CFrame
		size = part.Size
	end

	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local any = false
	for _, c in ipairs(BOX_CORNERS) do
		local p = cam:WorldToViewportPoint(cf:PointToWorldSpace(size * c))
		if p.Z > 0 then
			any = true
			if p.X < minX then minX = p.X end
			if p.X > maxX then maxX = p.X end
			if p.Y < minY then minY = p.Y end
			if p.Y > maxY then maxY = p.Y end
		end
	end

	if not any then
		box.frame.Visible = false
		return
	end

	local pad = box.pad
	box.frame.Position = UDim2.fromOffset(minX - pad, minY - pad)
	box.frame.Size = UDim2.fromOffset(math.max(maxX - minX, 4) + pad * 2, math.max(maxY - minY, 4) + pad * 2)
	box.frame.Visible = true
end

local function startBoxLoop()
	if boxConnection then return end
	boxConnection = RunService.RenderStepped:Connect(function()
		local cam = workspace.CurrentCamera
		if not cam then return end
		for box in pairs(activeBoxes) do
			local ok = pcall(updateBox, box, cam)
			if not ok then box.frame.Visible = false end
		end
	end)
end

local function createBox(target, part, color, opts)
	opts = opts or {}

	local frame = Instance.new("Frame")
	frame.Name = "StillhavenBox"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Visible = false

	if opts.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.Color = color
		stroke.Thickness = 1.5
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
		stroke.Parent = frame
	end

	if opts.top and opts.top ~= "" then
		makeBoxLabel(frame, opts.top, color, 12, Enum.Font.GothamBold,
			Vector2.new(0, 1), UDim2.new(0, 0, 0, -2), Enum.TextXAlignment.Left)
	end
	if opts.sub and opts.sub ~= "" then
		makeBoxLabel(frame, opts.sub, Color3.fromRGB(225, 225, 225), 10, Enum.Font.Gotham,
			Vector2.new(0.5, 0), UDim2.new(0.5, 0, 1, 2), Enum.TextXAlignment.Center)
	end

	local sideLabel = nil
	if opts.side and opts.side ~= "" then
		sideLabel = makeBoxLabel(frame, opts.side, Color3.fromRGB(235, 235, 235), 11, Enum.Font.GothamMedium,
			Vector2.new(0, 0.5), UDim2.new(1, 4, 0.5, 0), Enum.TextXAlignment.Left)
	end

	frame.Parent = getBoxGui()

	local box = {
		sideLabel = sideLabel,
		alive = true,
		target = target,
		part = part,
		frame = frame,
		isModel = target:IsA("Model"),
		offset = CFrame.new(),
		size = Vector3.one,
		nextBounds = 0,
		pad = opts.pad or 0,
	}

	function box:SetSide(text)
		if self.sideLabel and self.sideLabel.Text ~= text then
			self.sideLabel.Text = text
		end
	end

	function box:Destroy()
		if not self.alive then return end
		self.alive = false
		activeBoxes[self] = nil
		boxCount -= 1
		if boxCount <= 0 and boxConnection then
			boxConnection:Disconnect()
			boxConnection = nil
			boxCount = 0
		end
		self.frame:Destroy()
	end

	activeBoxes[box] = true
	boxCount += 1
	startBoxLoop()
	return box
end

local function createHighlight(target, color, fillTransparency)
	local h = Instance.new("Highlight")
	h.Name = "StillhavenHighlight"
	h.FillColor = color
	h.OutlineColor = color
	h.FillTransparency = fillTransparency
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Adornee = target
	h.Parent = target
	return h
end

local function createEffect(target, color, fillTransparency)
	if highlightStyle == "Box Mode" then
		local part = findPart(target)
		if not part then return nil end
		return createBox(target, part, color, { stroke = true, pad = 3 })
	end
	return createHighlight(target, color, fillTransparency)
end

local function effectValid(h, model, wantBox)
	if wantBox then
		return type(h) == "table" and h.alive and h.target == model
	end
	return typeof(h) == "Instance" and h.Parent == model
end

local function destroyVisual(key)
	local v = visuals[key]
	if not v then return end
	if v.effect then v.effect:Destroy() end
	if v.box then v.box:Destroy() end
	if v.billboard then v.billboard:Destroy() end
	visuals[key] = nil
end

local function makeVisual(w)
	local v = { text = w.text, sub = w.sub, hl = w.hl, label = w.label, target = w.target, part = w.part, style = highlightStyle }

	if highlightStyle == "Box Mode" then
		if w.hl or w.label then
			v.box = createBox(w.target, w.part, w.color, {
				stroke = w.hl,
				top = w.label and w.text or nil,
				sub = w.label and w.sub or nil,
			})
		end
		return v
	end

	if w.hl then
		v.effect = createHighlight(w.target, w.color, 0.6)
	end

	if w.label then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(200, 34)
		bb.StudsOffset = Vector3.new(0, 3, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = w.part
		bb.Parent = w.part

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
		layout.Parent = bb

		local top = makeBoxLabel(bb, w.text, w.color, 12, Enum.Font.GothamBold,
			Vector2.zero, UDim2.new(), Enum.TextXAlignment.Center)
		top.LayoutOrder = 1

		if w.sub then
			local sub = makeBoxLabel(bb, w.sub, Color3.fromRGB(225, 225, 225), 10, Enum.Font.Gotham,
				Vector2.zero, UDim2.new(), Enum.TextXAlignment.Center)
			sub.LayoutOrder = 2
		end

		v.billboard = bb
	end

	return v
end

local function visualHealthy(v, w)
	if not v or v.style ~= highlightStyle then return false end
	if highlightStyle == "Box Mode" then
		if w.hl or w.label then
			return v.box ~= nil and v.box.alive
		end
		return true
	end
	if w.hl and not (v.effect and v.effect.Parent) then return false end
	if w.label and not (v.billboard and v.billboard.Parent) then return false end
	return true
end

local trackedTrickOrTreat = setmetatable({}, { __mode = "k" })
local trackedEnemies = setmetatable({}, { __mode = "k" })
local trackedTraps = setmetatable({}, { __mode = "k" })
local trackedOutpostBots = setmetatable({}, { __mode = "k" })
local trackedFriendlyNpcs = setmetatable({}, { __mode = "k" })

-- An NPC is any model that carries an NPCScript. This is checked on its own
-- and never depends on (or is overridden by) an Enemy value being present.
local function isFriendlyNpcModel(model)
	if not (model and model:IsA("Model")) then return false end
	return model:FindFirstChild("NPCScript", true) ~= nil
end

local function trackInstance(inst)
	if inst:IsA("Model") and inst.Name == "TrickOrTreat" then
		trackedTrickOrTreat[inst] = true
	elseif inst:IsA("BoolValue") and inst.Name == "Enemy" then
		local model = inst:FindFirstAncestorOfClass("Model")
		if model then
			if isFriendlyNpcModel(model) then
				trackedEnemies[model] = nil
				trackedFriendlyNpcs[model] = true
			else
				trackedEnemies[model] = inst
			end
		end
	elseif inst.Name == "NPCScript" then
		local model = inst:FindFirstAncestorOfClass("Model")
		if model and isFriendlyNpcModel(model) then
			trackedEnemies[model] = nil
			trackedFriendlyNpcs[model] = true
		end
	elseif (inst:IsA("Humanoid") or inst:IsA("AnimationController")) and inst.Parent and inst.Parent:IsA("Model") then
		local model = inst.Parent
		if model.Parent and model.Parent:IsA("Folder") and model:FindFirstAncestor("Outpost") then
			trackedOutpostBots[model] = true
		end
	elseif TRAP_NAMES[inst.Name] and (inst:IsA("Model") or inst:IsA("BasePart")) then
		trackedTraps[inst] = true
	end
end

for _, inst in ipairs(workspace:GetDescendants()) do
	trackInstance(inst)
end

workspace.DescendantAdded:Connect(function(inst)
	trackInstance(inst)
end)

local function refreshVisuals()
	if not (visPiggy or visAbility or visSurvivor or visFriendlyNpcs or visBots or visTraps or visTrapNames or visObjects or visNames) then
		for key in pairs(visuals) do
			destroyVisual(key)
		end
		return
	end

	local wanted = {}

	if visAbility or visPiggy then
		for model in pairs(piggyModels()) do
			local part = findPart(model)
			if part and model.Name ~= "MainMenuScreen" and not model:FindFirstAncestor("MainMenuScreen") then
				local isDecoy = model.Name == "Decoy"
				local show
				if isDecoy then
					show = visAbility
				elseif isFriendlyNpcModel(model) then
					show = false
				else
					show = visPiggy and hasEnemyValue(model)
				end

				if show then
					wanted[model] = {
						part = part,
						target = model,
						text = isDecoy and "Decoy" or "Infected",
						color = isDecoy and CATEGORY_COLORS.Ability or CATEGORY_COLORS.Piggy,
						hl = true,
						label = true,
					}
				end
			end
		end
	end

	if visSurvivor or visPiggy then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				local model = plr.Character
				if model.Name ~= "MainMenuScreen" and not model:FindFirstAncestor("MainMenuScreen") and not wanted[model] then
					local part = findPart(model)
					if part then
						local isPiggyPlayer = isPlayerPiggy(plr)
						if not isPiggyPlayer and visSurvivor then
							wanted[model] = {
								part = part,
								target = model,
								text = "Survivor",
								color = CATEGORY_COLORS.Survivor,
								hl = true,
								label = true,
							}
						elseif isPiggyPlayer and visPiggy then
							wanted[model] = {
								part = part,
								target = model,
								text = "Infected",
								color = CATEGORY_COLORS.Piggy,
								hl = true,
								label = true,
							}
						end
					end
				end
			end
		end
	end

	if visAbility then
		for inst in pairs(trackedTrickOrTreat) do
			if not inst.Parent then
				trackedTrickOrTreat[inst] = nil
			elseif not wanted[inst] then
				local part = findPart(inst)
				if part then
					wanted[inst] = {
						part = part,
						target = inst,
						text = "TrickOrTreat",
						color = CATEGORY_COLORS.Ability,
						hl = true,
						label = true,
					}
				end
			end
		end
	end

	if visPiggy then
		for model, enemyVal in pairs(trackedEnemies) do
			if not model.Parent or not enemyVal.Parent or not enemyVal:IsDescendantOf(model) then
				trackedEnemies[model] = nil
			elseif isFriendlyNpcModel(model) then
				trackedEnemies[model] = nil
				trackedFriendlyNpcs[model] = true
			elseif model ~= player.Character and not wanted[model]
				and model.Name ~= "MainMenuScreen" and not model:FindFirstAncestor("MainMenuScreen")
				and model.Name ~= "Decoy" then
				local part = findPart(model)
				if part then
					wanted[model] = {
						part = part,
						target = model,
						text = "Infected",
						color = CATEGORY_COLORS.Piggy,
						hl = true,
						label = true,
					}
				end
			end
		end
	end

	if visFriendlyNpcs then
		for model in pairs(trackedFriendlyNpcs) do
			if not model.Parent or not isFriendlyNpcModel(model) then
				trackedFriendlyNpcs[model] = nil
			elseif model ~= player.Character and not wanted[model]
				and model.Name ~= "MainMenuScreen" and not model:FindFirstAncestor("MainMenuScreen") then
				local part = findPart(model)
				if part then
					wanted[model] = {
						part = part,
						target = model,
						text = "Friendly NPC",
						color = CATEGORY_COLORS.Survivor,
						hl = true,
						label = true,
					}
				end
			end
		end
	end

	if visBots then
		for model in pairs(trackedOutpostBots) do
			if not model.Parent or not model:FindFirstAncestor("Outpost") then
				trackedOutpostBots[model] = nil
			elseif model ~= player.Character and not wanted[model]
				and model.Name ~= "MainMenuScreen" and not model:FindFirstAncestor("MainMenuScreen") then
				local part = findPart(model)
				if part then
					wanted[model] = {
						part = part,
						target = model,
						text = "Bot",
						color = CATEGORY_COLORS.Bots,
						hl = true,
						label = true,
					}
				end
			end
		end
	end

	if visTraps or visTrapNames then
		for inst in pairs(trackedTraps) do
			if not inst.Parent then
				trackedTraps[inst] = nil
			elseif not (player.Character and inst:IsDescendantOf(player.Character)) then
				local part = findPart(inst)
				if part then
					wanted[inst] = {
						part = part,
						target = inst,
						text = inst.Name,
						color = TRAP_COLOR,
						hl = visTraps,
						label = visTrapNames,
					}
				end
			end
		end
	end

	if visObjects or visNames then
		local usageFilter = visFilter == ONE_TIME_USE or visFilter == MULTI_USE
		for root, info in pairs(gatherItems()) do
			local include
			if visFilter == "All" then
				include = true
			elseif usageFilter then
				include = classifyUsage(root, info) == visFilter
			else
				include = visFilter == info.category
			end

			if include then
				local part = findPart(root) or info.meshPart
				if part then
					wanted[root] = {
						part = part,
						target = root:IsA("Model") and root or part,
						text = itemLabel(root, info),
						color = CATEGORY_COLORS[info.category] or CATEGORY_COLORS.Other,
						hl = visObjects,
						label = visNames,
					}
				end
			end
		end
	end

	for key in pairs(visuals) do
		if not wanted[key] then
			destroyVisual(key)
		end
	end

	for key, w in pairs(wanted) do
		w.sub = subNameOf(w.target, w.text)
		local v = visuals[key]
		local same = visualHealthy(v, w) and v.text == w.text and v.sub == w.sub and v.hl == w.hl
			and v.label == w.label and v.target == w.target and v.part == w.part
		if not same then
			destroyVisual(key)
			visuals[key] = makeVisual(w)
		end
	end
end

task.spawn(function()
	while true do
		pcall(refreshVisuals)
		task.wait(1)
	end
end)

local originalLighting = nil
local fogOn = false
local fullbrightOn = false
local shadowsOff = false

local function saveOriginalLighting()
	if originalLighting then return end
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	originalLighting = {
		FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd,
		Brightness = Lighting.Brightness,
		ClockTime = Lighting.ClockTime,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		GlobalShadows = Lighting.GlobalShadows,
		AtmosphereDensity = atm and atm.Density or nil,
	}
end

local function applyLighting()
	saveOriginalLighting()
	local o = originalLighting

	if fogOn then
		Lighting.FogStart = 1e6
		Lighting.FogEnd = 1e6
	else
		Lighting.FogStart = o.FogStart
		Lighting.FogEnd = o.FogEnd
	end

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm and o.AtmosphereDensity then
		atm.Density = fogOn and 0 or o.AtmosphereDensity
	end

	if fullbrightOn then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
	else
		Lighting.Brightness = o.Brightness
		Lighting.ClockTime = o.ClockTime
		Lighting.Ambient = o.Ambient
		Lighting.OutdoorAmbient = o.OutdoorAmbient
	end

	Lighting.GlobalShadows = shadowsOff and false or o.GlobalShadows
end

task.spawn(function()
	while true do
		if fogOn or fullbrightOn or shadowsOff then
			pcall(applyLighting)
		end
		task.wait(1)
	end
end)



VisualsTab:Toggle({
	Title = "Highlight Infected",
	Value = false,
	Callback = function(v) visPiggy = v end,
})

VisualsTab:Toggle({
	Title = "Highlight Bots",
	Value = false,
	Callback = function(v) visBots = v end,
})

VisualsTab:Toggle({
	Title = "Highlight Abilities",
	Value = false,
	Callback = function(v) visAbility = v end,
})

VisualsTab:Toggle({
	Title = "Highlight Survivors",
	Value = false,
	Callback = function(v)
		visSurvivor = v
		if not v then
			for key, vis in pairs(visuals) do
				if vis.text == "Survivor" then
					destroyVisual(key)
				end
			end
		end
	end,
})

VisualsTab:Toggle({
	Title = "Highlight Friendly NPCs",
	Value = false,
	Callback = function(v) visFriendlyNpcs = v end,
})

VisualsTab:Toggle({
	Title = "Highlight Traps",
	Value = false,
	Callback = function(v) visTraps = v end,
})

VisualsTab:Toggle({
	Title = "Show Trap Names",
	Value = false,
	Callback = function(v) visTrapNames = v end,
})



VisualsTab:Toggle({
	Title = "Highlight Objects",
	Value = false,
	Callback = function(v) visObjects = v end,
})

VisualsTab:Toggle({
	Title = "Show Item Names",
	Value = false,
	Callback = function(v) visNames = v end,
})

VisualsTab:Dropdown({
	Title = "Object Filter",
	Values = { "All", "Keys", "Cards", "Ammo", "Other", ONE_TIME_USE, MULTI_USE },
	Value = "All",
	Callback = function(opt)
		visFilter = type(opt) == "table" and opt[1] or opt
		pcall(refreshVisuals)
	end,
})

VisualsTab:Dropdown({
	Title = "Highlight Style",
	Values = { "Highlight Mode", "Box Mode" },
	Value = "Highlight Mode",
	Callback = function(opt)
		local style = type(opt) == "table" and opt[1] or opt
		if style ~= "Highlight Mode" and style ~= "Box Mode" then return end
		if style == highlightStyle then return end
		highlightStyle = style
		pcall(refreshVisuals)
	end,
})



VisualsTab:Toggle({
	Title = "Remove Fog",
	Value = false,
	Callback = function(v)
		fogOn = v
		pcall(applyLighting)
	end,
})

VisualsTab:Toggle({
	Title = "Fullbright",
	Value = false,
	Callback = function(v)
		fullbrightOn = v
		pcall(applyLighting)
	end,
})

VisualsTab:Toggle({
	Title = "Remove Shadows",
	Value = false,
	Callback = function(v)
		shadowsOff = v
		pcall(applyLighting)
	end,
})

do

local roleOverride = "Auto Detect"
local autoKillOn = false
local distanceMeterOn = false
local gunHighlightOn = false
local antiStunOn = false
local shoveDistance = 10

local GUN_HIGHLIGHT_COLOR = Color3.fromRGB(255, 140, 0)
local gunHighlights = {}
local distanceTags = {}
local killCooldown = {}
local shoveTimers = {}

local function lowerHas(name, word)
	return string.find(string.lower(name), word, 1, true) ~= nil
end

local function getRoleStatus()
	if roleOverride == "Force Piggy" then return "Piggy" end
	if roleOverride == "Force Survivor" then return "Survivor" end

	return isPlayerPiggy(player) and "Piggy" or "Survivor"
end

local function isPiggy()
	return getRoleStatus() == "Piggy"
end

local function survivorModels()
	local out = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and not isPlayerPiggy(plr) then
			local model = plr.Character
			local hum = model and model:FindFirstChildOfClass("Humanoid")
			local root = model and model:FindFirstChild("HumanoidRootPart")
			if hum and hum.Health > 0 and root then
				out[model] = hum
			end
		end
	end
	return out
end

local function equippedGun(model)
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("Tool") and lowerHas(child.Name, "gun") then
			return child
		end
	end
	return nil
end

local function holdsGun(model)
	if equippedGun(model) then return true end
	local plr = Players:GetPlayerFromCharacter(model)
	local backpack = plr and plr:FindFirstChildOfClass("Backpack")
	if backpack then
		for _, child in ipairs(backpack:GetChildren()) do
			if child:IsA("Tool") and lowerHas(child.Name, "gun") then
				return true
			end
		end
	end
	return false
end

local roleLabel = PiggyTab:Paragraph({ Title = "Role: checking..." })

task.spawn(function()
	while true do
		local suffix = roleOverride ~= "Auto Detect" and " (forced)" or ""
		pcall(function()
			roleLabel:SetTitle("Role: " .. getRoleStatus() .. suffix)
		end)
		task.wait(1)
	end
end)



PiggyTab:Dropdown({
	Title = "Role Override",
	Values = { "Auto Detect", "Force Piggy", "Force Survivor" },
	Value = "Auto Detect",
	Callback = function(opt)
		roleOverride = type(opt) == "table" and opt[1] or opt
	end,
})

local function touchKill(piggyRoot, targetPart)
	if typeof(firetouchinterest) ~= "function" then return false end
	pcall(firetouchinterest, piggyRoot, targetPart, 0)
	task.wait(0.05)
	pcall(firetouchinterest, piggyRoot, targetPart, 1)
	return true
end

local autoKillToggle
task.spawn(function()
	while true do
		if autoKillOn then
			if not isPiggy() then
				autoKillOn = false
				pcall(function() autoKillToggle:Set(false) end)
				notify("Auto Kill", "Stopped: you are not detected as Piggy.", 5)
			else
				local char, hum, myRoot = getCharacter()
				if char and hum and hum.Health > 0 and myRoot then
					if typeof(firetouchinterest) ~= "function" then
						autoKillOn = false
						pcall(function() autoKillToggle:Set(false) end)
						notify("Auto Kill", "Your executor does not support firetouchinterest.", 6)
					else
						for model in pairs(survivorModels()) do
							if not autoKillOn then break end
							local targetRoot = model:FindFirstChild("HumanoidRootPart")
							local targetHum = model:FindFirstChildOfClass("Humanoid")
							if targetRoot and targetHum and targetHum.Health > 0
								and (not killCooldown[model] or os.clock() - killCooldown[model] > 2) then
								killCooldown[model] = os.clock()
								char:PivotTo(CFrame.new(targetRoot.Position + Vector3.new(0, 3, 0)))
								task.wait(0.15)
								touchKill(myRoot, targetRoot)
								task.wait(0.35)
							end
						end
					end
				end
			end
		end
		task.wait(0.5)
	end
end)



autoKillToggle = PiggyTab:Toggle({
	Title = "Auto Kill (teleport to survivors)",
	Value = false,
	Callback = function(v)
		if v and not isPiggy() then
			notify("Piggy", "You are not detected as Piggy. Set Role Override to Force Piggy if this is wrong.", 6)
			autoKillOn = false
			pcall(function() autoKillToggle:Set(false) end)
			return
		end
		autoKillOn = v
	end,
})

local DISTANCE_COLOR = Color3.fromRGB(235, 235, 235)

local function clearDistanceTags()
	for model, tag in pairs(distanceTags) do
		tag:Destroy()
		distanceTags[model] = nil
	end
end

task.spawn(function()
	while true do
		if distanceMeterOn then
			pcall(function()
				local _, _, myRoot = getCharacter()
				local targets = survivorModels()

				for model in pairs(targets) do
					local root = model:FindFirstChild("HumanoidRootPart")
					if root then
						local tag = distanceTags[model]
						if not tag or not tag.alive or tag.part ~= root then
							if tag then tag:Destroy() end
							tag = createBox(model, root, DISTANCE_COLOR, { side = "--" })
							distanceTags[model] = tag
						end
						if myRoot then
							local dist = (root.Position - myRoot.Position).Magnitude
							tag:SetSide(string.format("%d studs", math.floor(dist + 0.5)))
						else
							tag:SetSide("--")
						end
					end
				end

				for model, tag in pairs(distanceTags) do
					if not targets[model] then
						tag:Destroy()
						distanceTags[model] = nil
					end
				end
			end)
		else
			clearDistanceTags()
		end
		task.wait(0.15)
	end
end)



PiggyTab:Toggle({
	Title = "Distance Meter",
	Value = false,
	Callback = function(v) distanceMeterOn = v end,
})

task.spawn(function()
	while true do
		local active = {}
		if gunHighlightOn then
			pcall(function()
				local wantBox = highlightStyle == "Box Mode"
				for model in pairs(survivorModels()) do
					if holdsGun(model) then
						active[model] = true
						local h = gunHighlights[model]
						if not h or not effectValid(h, model, wantBox) then
							if h then
								h:Destroy()
								gunHighlights[model] = nil
							end
							h = createEffect(model, GUN_HIGHLIGHT_COLOR, 0.5)
							gunHighlights[model] = h
						end
					end
				end
			end)
		end
		for model, h in pairs(gunHighlights) do
			if not active[model] then
				h:Destroy()
				gunHighlights[model] = nil
			end
		end
		task.wait(0.5)
	end
end)

PiggyTab:Toggle({
	Title = "Highlight Gun Holders",
	Value = false,
	Callback = function(v)
		gunHighlightOn = v
		if not v then
			for model, h in pairs(gunHighlights) do
				h:Destroy()
				gunHighlights[model] = nil
			end
		end
	end,
})

local function shoveAwayFrom(gunnerRoot, myRoot)
	local look = gunnerRoot.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then return end
	flat = flat.Unit

	local side = Vector3.yAxis:Cross(flat)
	local offset = myRoot.Position - gunnerRoot.Position
	local sign = (offset:Dot(side) >= 0) and 1 or -1
	local dir = side * sign

	local char = myRoot.Parent
	local target = myRoot.Position + dir * shoveDistance

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(target + Vector3.new(0, 10, 0), Vector3.new(0, -30, 0), params)
	local landing = hit and (hit.Position + Vector3.new(0, 3, 0)) or (target + Vector3.new(0, 1, 0))

	char:PivotTo(CFrame.new(landing))
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.AssemblyAngularVelocity = Vector3.zero
end

task.spawn(function()
	while true do
		if antiStunOn and isPiggy() then
			pcall(function()
				local char, _, myRoot = getCharacter()
				if myRoot then
					for model in pairs(survivorModels()) do
						local gunnerRoot = model:FindFirstChild("HumanoidRootPart")
						if gunnerRoot and equippedGun(model) then
							local toMe = myRoot.Position - gunnerRoot.Position
							local dist = toMe.Magnitude
							if dist > 0.1 and dist < 60 then
								local facing = gunnerRoot.CFrame.LookVector:Dot(toMe.Unit)
								local last = shoveTimers[model] or 0
								if facing > 0.7 and os.clock() - last > 1.5 then
									shoveTimers[model] = os.clock()
									shoveAwayFrom(gunnerRoot, myRoot)
								end
							end
						end
					end
				end
			end)
		end
		task.wait(0.1)
	end
end)



PiggyTab:Toggle({
	Title = "Anti-Stun (shove from aiming guns)",
	Value = false,
	Callback = function(v)
		if v and not isPiggy() then
			notify("Piggy", "You are not detected as Piggy. Set Role Override to Force Piggy if this is wrong.", 6)
		end
		antiStunOn = v
	end,
})

PiggyTab:Slider({
	Title = "Shove Distance",
	Value = { Min = 4, Max = 20, Default = shoveDistance },
	Step = 1,
	Callback = function(v) shoveDistance = v end,
})

end

do

local AudioTab = TabRefs["Audio"]

local DEFAULT_TRACKS = {
	{ "On Top", "91512611126192" },
	{ "Color Your Night", "94906452804047" },
	{ "Through Patches of Violet", "76760458012018" },
	{ "Law 1: You Cannot Win", "83496790534252" },
	{ "Last Goodbye", "124438586314654" },
	{ "field of hopes and dreams", "130333593184082" },
	{ "Hero", "121052332073884" },
	{ "Two Birds on a Wire", "2895936818" },
	{ "The Mind Electric", "129754256508309" },
}

local tracks = {}
for _, t in ipairs(DEFAULT_TRACKS) do
	table.insert(tracks, { name = t[1], id = t[2] })
end

local selectedTrack = tracks[1]
local customName = ""
local customId = ""
local audioVolume = 0.5
local audioLoop = false

local hubSound = Instance.new("Sound")
hubSound.Name = "StillhavenAudio"
hubSound.Volume = audioVolume
hubSound.Looped = audioLoop
hubSound.Parent = SoundService

local function trackNames()
	local names = {}
	for _, t in ipairs(tracks) do
		table.insert(names, t.name)
	end
	return names
end

local function findTrackByName(name)
	for _, t in ipairs(tracks) do
		if t.name == name then return t end
	end
	return nil
end

local function trackExistsId(id)
	for _, t in ipairs(tracks) do
		if t.id == id then return true end
	end
	return false
end

local nowPlaying = AudioTab:Paragraph({ Title = "Now playing: nothing" })

local function playSelected()
	if not selectedTrack then
		notify("Audio", "Select a track first.")
		return
	end
	hubSound:Stop()
	hubSound.SoundId = "rbxassetid://" .. selectedTrack.id
	hubSound.Volume = audioVolume
	hubSound.Looped = audioLoop
	hubSound:Play()
	nowPlaying:SetTitle("Now playing: " .. selectedTrack.name)
end

local function stopAudio()
	hubSound:Stop()
	nowPlaying:SetTitle("Now playing: nothing")
end



local trackDropdown = AudioTab:Dropdown({
	Title = "Track",
	Values = trackNames(),
	Value = trackNames()[1],
	Callback = function(opt)
		local name = type(opt) == "table" and opt[1] or opt
		selectedTrack = findTrackByName(name) or selectedTrack
	end,
})

AudioTab:Button({
	Title = "Play",
	Callback = playSelected,
})

AudioTab:Button({
	Title = "Stop",
	Callback = stopAudio,
})

AudioTab:Toggle({
	Title = "Loop",
	Value = false,
	Callback = function(v)
		audioLoop = v
		hubSound.Looped = v
	end,
})



AudioTab:Slider({
	Title = "Volume",
	Value = { Min = 0, Max = 100, Default = audioVolume * 100 },
	Step = 1,
	Callback = function(v)
		audioVolume = v / 100
		hubSound.Volume = audioVolume
	end,
})



AudioTab:Input({
	Title = "Custom Track Name",
	Value = "",
	Placeholder = "e.g. My Song",
	Callback = function(text)
		customName = text
	end,
})

AudioTab:Input({
	Title = "Custom Track ID",
	Value = "",
	Placeholder = "Numbers only",
	Callback = function(text)
		customId = text
	end,
})

AudioTab:Button({
	Title = "Add Custom Track",
	Callback = function()
		local id = string.match(customId, "^%s*(%d+)%s*$")
		if not id then
			notify("Audio", "Enter a track ID made of numbers only.")
			return
		end
		if trackExistsId(id) then
			notify("Audio", "That track ID is already in the list.")
			return
		end

		local name = string.gsub(customName, "^%s+", "")
		name = string.gsub(name, "%s+$", "")
		if name == "" then
			name = "Custom " .. id
		end

		table.insert(tracks, { name = name, id = id })
		selectedTrack = tracks[#tracks]

		pcall(function()
			trackDropdown:Refresh(trackNames())
		end)

		customName = ""
		customId = ""
		notify("Audio", "Added \"" .. name .. "\".")
	end,
})

end

do
	local ItemsTab = TabRefs["Items"]

	local AUTO_SKIP_KEYWORDS = {
		"ammo",
		"apple", "carrot", "carro", "grass",
		"gun", "crossbow",
	}

	local optionMap = {}
	local selectedKey = nil
	local itemDropdown
	local busy = false
	local autoUseOn = false
	local autoUseRunning = false
	local autoUseToggle
	local lastSignature = ""
	local pickedRoots = setmetatable({}, { __mode = "k" })

	local isPlant
	local isSkippedForAuto

	local function normalizeName(s)
		if type(s) ~= "string" then return "" end
		return string.lower((string.gsub(s, "%s+", "")))
	end

	local function buildNameSet(list)
		local set = {}
		for _, v in ipairs(list) do
			if type(v) == "string" and v ~= "" then
				set[v] = true
				set[normalizeName(v)] = true
			end
		end
		return set
	end

	local function nameMatches(names, candidate)
		return names[candidate] == true or names[normalizeName(candidate)] == true
	end

	local function getRootPart(inst)
		if inst:IsA("BasePart") then return inst end
		if inst:IsA("Model") then
			return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		end
		return inst:FindFirstChildWhichIsA("BasePart", true)
	end

	local function promptOf(inst)
		if inst:IsA("ProximityPrompt") then return inst end
		return inst:FindFirstChildWhichIsA("ProximityPrompt", true)
	end

	local function promptPart(prompt)
		if prompt.Parent and prompt.Parent:IsA("BasePart") then
			return prompt.Parent
		end
		return prompt:FindFirstAncestorWhichIsA("BasePart")
	end

	local function currentRoot()
		local _, _, hrp = getCharacter()
		return hrp
	end

	local function standAt(pos)
		local char, _, hrp = getCharacter()
		if not (char and hrp) then return false end
		char:PivotTo(CFrame.new(pos))
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		return true
	end

	local function teleportTo(part)
		if not (part and part.Parent) then return false end
		return standAt(part.Position + Vector3.new(0, 3, 0))
	end

	local function savePosition()
		local hrp = currentRoot()
		return hrp and hrp.Position
	end

	local function returnTo(pos)
		if pos then
			standAt(pos)
		end
	end

	local function withNoclip(fn)
		local saved = {}
		local conn = RunService.Stepped:Connect(function()
			local c = player.Character
			if not c then return end
			for _, p in ipairs(c:GetDescendants()) do
				if p:IsA("BasePart") then
					if saved[p] == nil then
						saved[p] = p.CanCollide
					end
					p.CanCollide = false
				end
			end
		end)

		local ok, err = pcall(fn)

		conn:Disconnect()
		for p, original in pairs(saved) do
			if p.Parent then
				p.CanCollide = original
			end
		end

		if not ok then
			warn("[Items] " .. tostring(err))
		end
	end

	local I = {}
	do
	local function pressE(prompt, times)
			if typeof(fireproximityprompt) ~= "function" then return false end
			local allOk = true
			for _ = 1, times do
				local ok = pcall(fireproximityprompt, prompt)
				allOk = allOk and ok
				task.wait(0.35)
			end
			return allOk
		end

		local function ownedByPlayer(inst)
			local model = inst:FindFirstAncestorOfClass("Model")
			return model ~= nil and Players:GetPlayerFromCharacter(model) ~= nil
		end

		local function collectItemEntries()
			local out = {}
			for _, container in ipairs(workspace:GetChildren()) do
				if isContainer(container) then
					for _, child in ipairs(container:GetChildren()) do
						local part = getRootPart(child)
						if part and not ownedByPlayer(child) then
							local info = buildInfo(child)
							table.insert(out, {
								root = child,
								part = part,
								rawName = child.Name,
								name = itemLabel(child, info),
								category = info.category,
							})
						end
					end
				end
			end

			table.sort(out, function(a, b)
				return a.name < b.name
			end)
			return out
		end

		local function listInventoryNames()
			local seen, out = {}, {}
			local char = player.Character
			local backpack = player:FindFirstChildOfClass("Backpack")
			for _, c in ipairs({ char, backpack }) do
				if c then
					for _, child in ipairs(c:GetChildren()) do
						if child:IsA("Tool") and not seen[child.Name] then
							seen[child.Name] = true
							table.insert(out, child.Name)
						end
					end
				end
			end
			table.sort(out)
			return out
		end

		local function buildOptions()
			local entries = collectItemEntries()
			local held = listInventoryNames()
			optionMap = {}
			local options = {}
			for _, name in ipairs(held) do
				local key = "Held: " .. name
				optionMap[key] = { inventory = true, rawName = name, name = name, category = "Other" }
				table.insert(options, key)
			end
			for i, e in ipairs(entries) do
				local key = string.format("%s [%d]", e.name, i)
				optionMap[key] = e
				table.insert(options, key)
			end
			if #options == 0 then
				table.insert(options, "No items found")
			end
			return options, #entries + #held
		end

		local function refreshList(force)
			local options, count = buildOptions()
			local signature = table.concat(options, "|")
			if not force and signature == lastSignature then
				return count
			end
			lastSignature = signature

			if not optionMap[selectedKey] then
				selectedKey = options[1]
			end
			pcall(function()
				itemDropdown:Refresh(options)
				itemDropdown:Select(selectedKey)
			end)
			return count
		end

		local function currentEntry()
			if selectedKey and optionMap[selectedKey] then
				return optionMap[selectedKey]
			end
			refreshList(true)
			return selectedKey and optionMap[selectedKey] or nil
		end

		local function findOwnedItem(names)
			local char = player.Character
			local backpack = player:FindFirstChildOfClass("Backpack")
			for _, c in ipairs({ char, backpack }) do
				if c then
					for _, child in ipairs(c:GetChildren()) do
						if not child:IsA("Humanoid") and nameMatches(names, child.Name) then
							return child
						end
					end
				end
			end
			return nil
		end

		local function parseRequired(value)
			local list = {}
			if type(value) ~= "string" then return list end
			for part in string.gmatch(value, "[^,]+") do
				local trimmed = string.gsub(part, "^%s+", "")
				trimmed = string.gsub(trimmed, "%s+$", "")
				if trimmed ~= "" then
					table.insert(list, trimmed)
				end
			end
			return list
		end

		local function ownedNameSet()
			local set = {}
			local char = player.Character
			local backpack = player:FindFirstChildOfClass("Backpack")
			for _, c in ipairs({ char, backpack }) do
				if c then
					for _, child in ipairs(c:GetChildren()) do
						if not child:IsA("Humanoid") then
							set[child.Name] = true
							set[normalizeName(child.Name)] = true
						end
					end
				end
			end
			return set
		end

		local function findDoorPrompts(owned, mustInclude)
			local out = {}
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") then
					local req = d.Enabled and parseRequired(d:GetAttribute("ItemRequired")) or {}
					if #req > 0 then
						local covered = true
						local usesThis = false
						for _, r in ipairs(req) do
							if not nameMatches(owned, r) then covered = false end
							if nameMatches(mustInclude, r) then usesThis = true end
						end
						if usesThis then
							table.insert(out, { prompt = d, covered = covered })
						end
					end
				end
			end
			local hrp = currentRoot()
			table.sort(out, function(a, b)
				if a.covered ~= b.covered then
					return a.covered
				end
				if hrp then
					local pa, pb = promptPart(a.prompt), promptPart(b.prompt)
					local da = pa and (pa.Position - hrp.Position).Magnitude or math.huge
					local db = pb and (pb.Position - hrp.Position).Magnitude or math.huge
					return da < db
				end
				return false
			end)
			local prompts = {}
			for _, entry in ipairs(out) do
				table.insert(prompts, entry.prompt)
			end
			return prompts
		end

		local function pickUpCore(entry)
			local prompt = promptOf(entry.root)
			if not prompt then
				return false, entry.name .. " has no prompt."
			end
			if typeof(fireproximityprompt) ~= "function" then
				return false, "Your executor does not support fireproximityprompt."
			end

			local saved = savePosition()
			if not teleportTo(entry.part) then
				return false, "Could not teleport. Make sure your character is loaded."
			end
			task.wait(0.3)
			pressE(prompt, 3)
			returnTo(saved)
			pickedRoots[entry.root] = true
			return true, "Picked up " .. entry.name .. "."
		end

		local function ensureEquipped(names)
			local char, humanoid = getCharacter()
			if not (char and humanoid) then
				return nil, "Character not loaded."
			end

			local function heldMatch()
				for _, child in ipairs(char:GetChildren()) do
					if not child:IsA("Humanoid") and nameMatches(names, child.Name) then
						return child
					end
				end
				return nil
			end

			local held = heldMatch()
			if held then return held end

			local backpack = player:FindFirstChildOfClass("Backpack")
			local item = nil
			if backpack then
				for _, child in ipairs(backpack:GetChildren()) do
					if nameMatches(names, child.Name) then
						item = child
						break
					end
				end
			end
			if not item then
				return nil, "You don't have it in your hand or backpack."
			end

			if not item:IsA("Tool") then
				return item
			end

			for _ = 1, 3 do
				humanoid:EquipTool(item)
				task.wait(0.3)
				held = heldMatch()
				if held then return held end
			end
			return nil, "Could not equip " .. item.Name .. "."
		end

		local function useOnce(entry, triedDoors)
			if typeof(fireproximityprompt) ~= "function" then
				return false, "Your executor does not support fireproximityprompt.", false
			end

			local names = buildNameSet({ entry.rawName, entry.name })

			local item, equipMsg = ensureEquipped(names)
			if not item then
				return false, equipMsg, false
			end

			names[item.Name] = true
			names[normalizeName(item.Name)] = true

			local owned = ownedNameSet()
			owned[item.Name] = true
			owned[normalizeName(item.Name)] = true

			local door
			for _, d in ipairs(findDoorPrompts(owned, names)) do
				if not triedDoors[d] then
					door = d
					break
				end
			end
			if not door then
				return false, "No unused door is ready for " .. item.Name .. ".", findOwnedItem(names) ~= nil
			end

			triedDoors[door] = true

			local doorPart = promptPart(door)
			if not doorPart then
				return false, "Could not find the door's position.", findOwnedItem(names) ~= nil
			end

			local saved = savePosition()
			if not teleportTo(doorPart) then
				return false, "Could not teleport to the door.", findOwnedItem(names) ~= nil
			end
			task.wait(0.3)
			pressE(door, 3)

			task.wait(0.4)
			local stillHas = findOwnedItem(names) ~= nil

			if stillHas and door.Parent then
				local steps = 8
				local stepDrop = 4 / steps
				for i = 1, steps do
					if not door.Parent or not door.Enabled then
						break
					end
					standAt(doorPart.Position + Vector3.new(0, 3 - (stepDrop * i), 0))
					task.wait(0.15)
					if door.Parent and door.Enabled then
						pressE(door, 1)
					end
					stillHas = findOwnedItem(names) ~= nil
					if not stillHas then
						break
					end
				end
			end

			returnTo(saved)
			return true, "Used " .. item.Name .. " on the door.", stillHas
		end

		local function useItemFully(entry, sharedTried, quiet)
			local triedDoors = sharedTried or {}
			local uses = 0
			local consumed = false

			for _ = 1, 10 do
				local ok, msg, stillHas = useOnce(entry, triedDoors)
				if not ok then
					if uses == 0 and not quiet then notify("Items", msg) end
					break
				end
				uses += 1
				if not stillHas then
					consumed = true
					break
				end
			end

			return uses > 0, consumed, uses
		end

		isPlant = function(entry)
			local text = string.lower(entry.name .. " " .. entry.rawName)
			return string.find(text, "plant", 1, true) ~= nil
		end

		isSkippedForAuto = function(entry)
			if entry.category == "Ammo" then return true end
			local text = string.lower(entry.name .. " " .. entry.rawName)
			for _, word in ipairs(AUTO_SKIP_KEYWORDS) do
				if string.find(text, word, 1, true) then
					return true
				end
			end
			return false
		end

		local function requiredNames()
			local set = {}
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") then
					for _, r in ipairs(parseRequired(d:GetAttribute("ItemRequired"))) do
						set[r] = true
						set[normalizeName(r)] = true
					end
				end
			end
			return set
		end

		local function ownedItemNames()
			local seen, out = {}, {}
			local char = player.Character
			local backpack = player:FindFirstChildOfClass("Backpack")
			for _, c in ipairs({ char, backpack }) do
				if c then
					for _, child in ipairs(c:GetChildren()) do
						if not child:IsA("Humanoid") and not seen[child.Name] then
							seen[child.Name] = true
							table.insert(out, child.Name)
						end
					end
				end
			end
			return out
		end

		local function runAutoUsePass()
			local normal, plants = {}, {}
			local skipped = 0
			for _, e in ipairs(collectItemEntries()) do
				if not isSkippedForAuto(e) and not pickedRoots[e.root] then
					local prompt = promptOf(e.root)
					if prompt and prompt.Enabled then
						if isPlant(e) then
							table.insert(plants, e)
						else
							table.insert(normal, e)
						end
					else
						skipped += 1
					end
				end
			end

			local queue = {}
			for _, e in ipairs(normal) do table.insert(queue, e) end
			for _, e in ipairs(plants) do table.insert(queue, e) end

			local usedItems, consumedItems, reusableItems = 0, 0, 0
			local progress = 0

			for _, entry in ipairs(queue) do
				if not autoUseOn then break end
				local prompt = entry.root.Parent and promptOf(entry.root)
				if prompt and prompt.Enabled then
					if pickUpCore(entry) then
						progress += 1
						local used, consumed, uses = useItemFully(entry, nil, true)
						if used then
							usedItems += 1
							if consumed then
								consumedItems += 1
								progress += 1
							elseif uses > 1 then
								reusableItems += 1
							end
						end
					end
				end
			end

			if autoUseOn then
				local required = requiredNames()
				for _, name in ipairs(ownedItemNames()) do
					if not autoUseOn then break end

					local entry = { rawName = name, name = name, category = "Other" }
					if (required[name] or required[normalizeName(name)]) and not isSkippedForAuto(entry) then
						local used, consumed, uses = useItemFully(entry, nil, true)
						if used then
							usedItems += 1
							if consumed then
								consumedItems += 1
								progress += 1
							elseif uses > 1 then
								reusableItems += 1
							end
						end
					end
				end
			end

			if usedItems > 0 then
				notify(
					"Auto Use",
					string.format("Used %d item(s). Used up: %d. Reused: %d. Skipped inactive: %d.",
						usedItems, consumedItems, reusableItems, skipped),
					6
				)
			end

			return progress
		end
		local function hasWeaponType()
			local hasGun = false
			local hasCrossbow = false
			local char = player.Character
			local backpack = player:FindFirstChildOfClass("Backpack")
			for _, c in ipairs({ char, backpack }) do
				if c then
					for _, child in ipairs(c:GetChildren()) do
						if not child:IsA("Humanoid") then
							local lower = string.lower(child.Name)
							if string.find(lower, "crossbow", 1, true) then
								hasCrossbow = true
							elseif string.find(lower, "gun", 1, true) then
								hasGun = true
							end
						end
					end
				end
			end
			return hasGun, hasCrossbow
		end

		local function collectAmmo()
			local hasGun, hasCrossbow = hasWeaponType()
			if not hasGun and not hasCrossbow then
				notify("Items", "You need a Gun or Crossbow in your inventory.")
				return
			end

			local targets = {}
			local seen = {}
			for _, e in ipairs(collectItemEntries()) do
				local text = string.lower(e.name .. " " .. e.rawName)
				local isAmmo = hasGun and (e.category == "Ammo" or string.find(text, "ammo", 1, true) ~= nil)
				local isCarrot = hasCrossbow and (string.find(text, "carrot", 1, true) ~= nil or string.find(text, "carro", 1, true) ~= nil)
				if (isAmmo or isCarrot) and promptOf(e.root) then
					seen[e.root] = true
					table.insert(targets, e)
				end
			end

			for root, info in pairs(gatherItems()) do
				if not seen[root] then
					local name = itemLabel(root, info)
					local text = string.lower(name .. " " .. root.Name)
					local isAmmo = hasGun and (info.category == "Ammo" or string.find(text, "ammo", 1, true) ~= nil)
					local isCarrot = hasCrossbow and (string.find(text, "carrot", 1, true) ~= nil or string.find(text, "carro", 1, true) ~= nil)
					local part = getRootPart(root) or info.meshPart
					if (isAmmo or isCarrot) and part and promptOf(root) then
						table.insert(targets, {
							root = root,
							part = part,
							rawName = root.Name,
							name = name,
							category = info.category,
						})
					end
				end
			end

			if #targets == 0 then
				notify("Items", hasCrossbow and not hasGun and "No carrots found on the map." or "No ammo found on the map.")
				return
			end

			local collected = 0
			for _, entry in ipairs(targets) do
				if entry.root.Parent and promptOf(entry.root) then
					if pickUpCore(entry) then
						collected += 1
					end
				end
			end
			notify("Items", "Collected " .. collected .. " " .. (hasCrossbow and not hasGun and "carrot(s)." or "ammo/carrot(s)."))
		end

		I.buildOptions = buildOptions
		I.inventoryNames = listInventoryNames
		I.refreshList = refreshList
		I.currentEntry = currentEntry
		I.pickUpCore = pickUpCore
		I.useItemFully = useItemFully
		I.withNoclip = withNoclip
		I.runAutoUsePass = runAutoUsePass
		I.collectAmmo = collectAmmo
	end

	local initialOptions = I.buildOptions()
	selectedKey = initialOptions[1]

	

	itemDropdown = ItemsTab:Dropdown({
		Title = "Item",
		Values = initialOptions,
		Value = initialOptions[1],
		Callback = function(opt)
			local key = type(opt) == "table" and opt[1] or opt
			if optionMap[key] then
				selectedKey = key
			end
		end,
	})

	ItemsTab:Button({
		Title = "Refresh Item List",
		Callback = function()
			local count = I.refreshList(true)
			notify("Items", "Found " .. count .. " item(s).")
		end,
	})

	

	ItemsTab:Button({
		Title = "Pick Up Item",
		Callback = function()
			if busy then notify("Items", "Still working, please wait."); return end
			local entry = I.currentEntry()
			if not entry then
				notify("Items", "No items found. Press Refresh Item List.")
				return
			end
			if entry.inventory then
				notify("Items", entry.name .. " is already in your inventory. Use Use Item instead.")
				return
			end
			busy = true
			task.spawn(function()
				I.withNoclip(function()
					local _, msg = I.pickUpCore(entry)
					notify("Items", msg)
				end)
				busy = false
			end)
		end,
	})

	ItemsTab:Button({
		Title = "Collect Ammo",
		Callback = function()
			if busy then notify("Items", "Still working, please wait."); return end
			busy = true
			task.spawn(function()
				I.withNoclip(I.collectAmmo)
				busy = false
			end)
		end,
	})

	ItemsTab:Button({
		Title = "Use Item",
		Callback = function()
			if busy then notify("Items", "Still working, please wait."); return end
			local entry = I.currentEntry()
			if not entry then
				notify("Items", "No items found. Press Refresh Item List.")
				return
			end
			busy = true
			task.spawn(function()
				I.withNoclip(function()
					local used, consumed = I.useItemFully(entry)
					if used then
						notify("Items", consumed and "Item used up." or "Item used. It can still be reused.")
					end
				end)
				busy = false
			end)
		end,
	})

	

	autoUseToggle = ItemsTab:Toggle({
		Title = "Auto Use All Items",
		Value = false,
		Callback = function(v)
			if not v then
				autoUseOn = false
				notify("Auto Use", "Stopped.")
				return
			end
			if autoUseRunning then return end

			autoUseOn = true
			notify("Auto Use", "Started. It stays on until you turn it off. Plant items go last.")

			task.spawn(function()
				autoUseRunning = true
				local idleNotified = false
				while autoUseOn do
					if busy then
						task.wait(1)
					else
						busy = true
						local progress = 0
						I.withNoclip(function()
							progress = I.runAutoUsePass() or 0
						end)
						pcall(I.refreshList, true)
						busy = false

						if autoUseOn then
							if progress > 0 then
								idleNotified = false
								task.wait(1)
							else
								if not idleNotified then
									idleNotified = true
									notify("Auto Use", "Nothing more to use right now. Watching for new items.")
								end
								task.wait(5)
							end
						end
					end
				end
				autoUseRunning = false
			end)
		end,
	})

	task.spawn(function()
		local lastInventory = ""
		local ticks = 0
		while true do
			task.wait(1)
			ticks += 1
			if not busy then
				local inv = table.concat(I.inventoryNames(), "|")
				if inv ~= lastInventory or ticks >= 10 then
					lastInventory = inv
					ticks = 0
					pcall(I.refreshList, false)
				end
			end
		end
	end)
end

do

local InfoTab = TabRefs["Info"]



InfoTab:Paragraph({
	Title = "Thanks for using " .. HUB_NAME .. "!",
	Desc = "Version: v" .. VERSION .. "\nStatus: Official Release (Fluent UI)\nControls: Press K to toggle the menu | Press P to toggle Fly\n\nShare feedback or bug reports in our Discord.",
})



InfoTab:Paragraph({
	Title = "Release v" .. VERSION,
	Desc = "Full Piggy hub featuring Auto Farm, Item automation & Collect Ammo, Survivor tools, Piggy role & combat utilities, ESP & Lighting visuals (Infected, Survivors, Friendly NPCs, Outpost Bots, Abilities, Traps, Items) with Highlight or Box display, Movement, Audio player, and Misc QoL.",
})



InfoTab:Button({
	Title = "Copy Discord Invite",
	Callback = function()
		if typeof(setclipboard) == "function" then
			setclipboard(DISCORD_INVITE)
			notify("Info", "Discord invite copied.")
		else
			notify("Info", "Clipboard is not supported on this executor. Invite: " .. DISCORD_INVITE, 8)
		end
	end,
})

notify(HUB_NAME, "v" .. VERSION .. " loaded successfully.")

Window:SelectTab(1)

end
