local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")
local Lighting = game:GetService("Lighting")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local mouse = player:GetMouse()

local HUB_NAME = "Stillhaven"
local VERSION = "2.0.0"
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

	function api:Section(title)
		return wrapTab(tab:AddSection(title))
	end

	return api
end

local TabRefs = {}
-- key (used by the feature code) -> displayed tab title, in display order
local TAB_DEFS = {
	{ "Info", "Home" },
	{ "Auto Farm", "Automation" },
	{ "Survivor", "Survivor" },
	{ "Piggy", "Piggy" },
	{ "Visuals", "ESP" },
	{ "Movement", "Movement" },
	{ "Misc", "Utilities" },
	{ "Audio", "Music" },
	{ "UI Settings", "Appearance" },
}

local TabRefs = {}
for _, def in ipairs(TAB_DEFS) do
	TabRefs[def[1]] = wrapTab(Window:AddTab({ Title = def[2], Icon = "" }))
end

-- Sections: every control below lives in one of these.
local SEC = {}
local SECTION_DEFS = {
	{ "home_welcome", "Info", "Welcome" },
	{ "home_guide", "Info", "Guide" },
	{ "home_community", "Info", "Community" },
	{ "home_soon", "Info", "Coming Soon" },
	{ "farm_menu", "Auto Farm", "Menu Clicker" },
	{ "farm_escape", "Auto Farm", "Escape" },
	{ "farm_teleport", "Auto Farm", "Teleport" },
	{ "surv_traps", "Survivor", "Traps" },
	{ "surv_items", "Survivor", "Items" },
	{ "surv_infected", "Survivor", "Infected" },
	{ "piggy_role", "Piggy", "Role" },
	{ "piggy_combat", "Piggy", "Combat" },
	{ "piggy_awareness", "Piggy", "Awareness" },
	{ "esp_targets", "Visuals", "Targets" },
	{ "esp_style", "Visuals", "Style" },
	{ "esp_lighting", "Visuals", "Lighting" },
	{ "move_flight", "Movement", "Flight" },
	{ "move_character", "Movement", "Character" },
	{ "move_camera", "Movement", "Camera" },
	{ "util_map", "Misc", "Map" },
	{ "util_session", "Misc", "Session" },
	{ "music_player", "Audio", "Player" },
	{ "music_custom", "Audio", "Custom Songs" },
	{ "look_theme", "UI Settings", "Theme" },
	{ "look_overlay", "UI Settings", "Overlay" },
}
for _, d in ipairs(SECTION_DEFS) do
	SEC[d[1]] = TabRefs[d[2]]:Section(d[3])
end

local uiSettings = {
	NotifyEnabled = true,
	NotifyDuration = 3,
	OverlayTextSize = 14,
	OverlayFont = 2,
	BoxThickness = 1,
	TracerThickness = 1,
}

local function notify(title, content, duration)
	if not uiSettings.NotifyEnabled then return end
	Fluent:Notify({ Title = title, Content = content, Duration = duration or uiSettings.NotifyDuration })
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

local Roles = {}

-- A player is in a round when their model contains an IntValue named "Energy".
function Roles.modelInRound(model)
	if not model then return false end
	local energy = model:FindFirstChild("Energy", true)
	return energy ~= nil and energy:IsA("IntValue")
end

function Roles.playerInRound(plr)
	return Roles.modelInRound(plr.Character)
end

-- Ghost players have the Enemy value (so they are not survivors) plus a
-- Ghost value. They are shown as Ghost and are skipped by survivor and
-- infected highlights and by Auto Kill.
function Roles.hasGhost(inst)
	if not inst then return false end
	local ghost = inst:FindFirstChild("Ghost", true)
	return ghost ~= nil and ghost:IsA("BoolValue")
end

function Roles.isGhost(plr)
	if not plr or not plr.Character then return false end
	return Roles.hasGhost(plr.Character)
end

Roles.infectedNpcs = setmetatable({}, { __mode = "k" })

-- Infected NPC rules. Checked on Models with a Humanoid that are inside the
-- current map. An NPC with an Enemy value is infected, unless it also has a
-- StringValue named ToolRequired (any content), in which case it is safe.
function Roles.hasToolRequired(model)
	local v = model:FindFirstChild("ToolRequired", true)
	return v ~= nil and v:IsA("StringValue")
end

function Roles.isInfectedNpc(model)
	if not model:IsA("Model") then return false end
	if model.Name == "MainMenuScreen" or model:FindFirstAncestor("MainMenuScreen") then return false end
	if Players:GetPlayerFromCharacter(model) then return false end
	-- Enemy marks an NPC as infected. An NPC that also has ToolRequired is safe.
	return hasEnemyValue(model) and not Roles.hasToolRequired(model)
end

-- Only the character model is checked. The Player object also contains the
-- PlayerGui, which can hold preview models with their own Enemy values.
local function isPlayerPiggy(plr)
	if not plr or not plr.Character then return false end
	return hasEnemyValue(plr.Character)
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

	Silverpeak = true, -- Book 1 event map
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

local function killBricksActive()
	return deleteKillBricks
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

-- A green glowing part: green color plus Neon material or a light child.
local function isGreenGlowing(part)
	if not part:IsA("BasePart") then return false end
	local c = part.Color
	local isGreen = c.G > 0.5 and c.G > c.R + 0.2 and c.G > c.B + 0.2
	if not isGreen then return false end
	return part.Material == Enum.Material.Neon or part:FindFirstChildWhichIsA("Light") ~= nil
end

local function hasTriggerOrScript(part)
	return part:FindFirstChildWhichIsA("TouchTransmitter") ~= nil
		or part:FindFirstChildWhichIsA("BaseScript") ~= nil
end

local function shouldDeleteKillPart(part)
	if not part:IsA("BasePart") then return false end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and Players:GetPlayerFromCharacter(model) then return false end
	local piggyFolder = workspace:FindFirstChild("PiggyNPC")
	if piggyFolder and part:IsDescendantOf(piggyFolder) then return false end

	if isKillBrick(part) then return true end
	return isGreenGlowing(part) and hasTriggerOrScript(part)
end

local function removeAllKillBricks()
	local removed = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if shouldDeleteKillPart(inst) then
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
	if candidate and candidate.Parent and shouldDeleteKillPart(candidate) then
		pcall(candidate.Destroy, candidate)
	end
end

-- Parts usually get their touch transmitter or script a moment after they
-- are added, so the check is deferred one frame.
workspace.DescendantAdded:Connect(function(inst)
	if killBricksActive() then
		task.defer(checkKillBrickInstance, inst)
	end
end)

task.spawn(function()
	while true do
		if killBricksActive() then
			pcall(removeAllKillBricks)
		end
		task.wait(1)
	end
end)

table.insert(mapChangedCallbacks, function(map)
	if not deleteKillBricks then return end
	removeAllKillBricks()
	task.delay(2, function()
		if killBricksActive() then removeAllKillBricks() end
	end)
	if map then
		notify("Utilities", "Map changed to " .. map.Name .. ". Kill bricks and green triggers cleared.")
	end
end)



killBrickToggle = SEC.util_map:Toggle({
	Title = "Delete Kill Bricks",
	Value = false,
	Callback = function(v)
		if not v then
			deleteKillBricks = false
			return
		end
		deleteKillBricks = true
		local count = removeAllKillBricks()
		notify("Utilities", "Deleted " .. count .. " kill brick / green trigger part(s). New ones are removed as they appear.")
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

SEC.util_session:Toggle({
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

SEC.util_session:Button({
	Title = "Reset Character",
	Callback = function()
		local _, hum = getCharacter()
		if hum then
			hum.Health = 0
		else
			notify("Utilities", "Character not found.")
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



local autoEscapeLimitless = false

task.spawn(function()
	while true do
		if autoEscapeLimitless then
			local exitPart = findOpenExitPart()
			if exitPart then
				local char, hum, hrp = getCharacter()
				if char and hum and hrp and hum.Health > 0 then
					char:PivotTo(CFrame.new(exitPart.Position))
					hrp.AssemblyLinearVelocity = Vector3.zero
					hrp.AssemblyAngularVelocity = Vector3.zero
				end
			end
		end
		task.wait(0.1)
	end
end)

SEC.farm_escape:Toggle({
	Title = "Auto Escape (Limitless)",
	Value = false,
	Callback = function(v)
		autoEscapeLimitless = v
		if v then
			notify("Auto Escape", "Limitless on: teleporting to the exit every 0.1s until turned off.", 4)
		end
	end,
})

SEC.farm_menu:Toggle({
	Title = "Auto Play",
	Value = false,
	Callback = function(v) autoPlay = v end,
})

SEC.farm_menu:Toggle({
	Title = "Auto Skip",
	Value = false,
	Callback = function(v) autoSkip = v end,
})

SEC.farm_escape:Toggle({
	Title = "Auto Escape",
	Value = false,
	Callback = function(v) autoEscape = v end,
})

SEC.farm_menu:Dropdown({
	Title = "Click Method",
	Values = { "All methods", "Signals only", "Selection + Enter only", "Real click only" },
	Value = "All methods",
	Callback = function(opt)
		clickMethod = type(opt) == "table" and opt[1] or opt
	end,
})

SEC.farm_menu:Toggle({
	Title = "Include Hidden Buttons",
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

SEC.farm_teleport:Toggle({
	Title = "Target Picker",
	Value = false,
	Callback = function(v) selectMode = v end,
})

SEC.farm_teleport:Button({
	Title = "Set Teleport Target",
	Callback = function()
		if not selectedPart or not selectedPart.Parent then
			notify("Teleport", "Select a part first.")
			return
		end
		confirmedPart = selectedPart
		notify("Confirmed", "Teleport target set to \"" .. confirmedPart.Name .. "\".")
	end,
})

SEC.farm_teleport:Button({
	Title = "Teleport Once",
	Callback = function()
		if not confirmedPart then
			notify("Teleport", "Confirm a part first.")
			return
		end
		tpToPart(confirmedPart)
	end,
})

tpToggle = SEC.farm_teleport:Toggle({
	Title = "Continuous Teleport",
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

SEC.farm_teleport:Slider({
	Title = "Teleport Interval",
	Value = { Min = 0.01, Max = 1, Default = tpInterval },
	Step = 0.01,
	Callback = function(v) tpInterval = v end,
})

SEC.farm_teleport:Button({
	Title = "Clear Target",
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



SEC.surv_infected:Toggle({
	Title = "Auto Fling Infected",
	Value = false,
	Callback = function(v) autoKill = v end,
})

SEC.surv_infected:Button({
	Title = "Fling Infected Now",
	Callback = function()
		if not workspace:FindFirstChild("PiggyNPC") then
			notify("Survivor", "No PiggyNPC folder found.")
			return
		end
		notify("Survivor", "Flung " .. flingAllPiggies() .. " NPC(s).")
	end,
})



SEC.surv_infected:Slider({
	Title = "Fling Power",
	Value = { Min = 100, Max = 3000, Default = flingPower },
	Step = 50,
	Callback = function(v) flingPower = v end,
})

end

local PiggyTab = TabRefs["Piggy"]

do

local SelfPlayTab = SEC.home_soon

SEC.home_soon:Paragraph({
	Title = "Coming Soon",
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



flyToggle = SEC.move_flight:Toggle({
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

SEC.move_flight:Keybind({
	Title = "Fly Hotkey",
	Value = "P",
	Callback = function()
		flyToggle:Set(not flying)
	end,
})

SEC.move_flight:Toggle({
	Title = "Noclip While Flying",
	Value = true,
	Callback = function(v)
		flyNoclip = v
		if flying then
			if v then startNoclip() else stopNoclip() end
		end
	end,
})

SEC.move_flight:Slider({
	Title = "Fly Speed",
	Value = { Min = 10, Max = 300, Default = flySpeed },
	Step = 5,
	Callback = function(v) flySpeed = v end,
})

SEC.move_flight:Slider({
	Title = "Boost Multiplier",
	Value = { Min = 1, Max = 6, Default = boostMultiplier },
	Step = 0.5,
	Callback = function(v) boostMultiplier = v end,
})

SEC.move_flight:Paragraph({
	Title = "Controls",
	Desc = "W/A/S/D to move, Space to rise, Ctrl to descend, hold Shift to boost.",
})



SEC.move_character:Slider({
	Title = "Walk Speed",
	Value = { Min = 0, Max = 100, Default = walkSpeed },
	Step = 1,
	Callback = function(v)
		walkSpeed = v
		pcall(applyHumanoid)
	end,
})

SEC.move_character:Slider({
	Title = "Jump Power",
	Value = { Min = 0, Max = 200, Default = jumpPower },
	Step = 5,
	Callback = function(v)
		jumpPower = v
		pcall(applyHumanoid)
	end,
})

SEC.move_character:Toggle({
	Title = "Allow Jumping",
	Value = true,
	Callback = function(v)
		allowJump = v
		pcall(applyHumanoid)
	end,
})



SEC.move_camera:Toggle({
	Title = "First Person View",
	Value = false,
	Callback = function(v)
		firstPerson = v
		applyCameraMode()
	end,
})

SEC.move_camera:Slider({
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

local Trap = {}

-- A trap is identified in two ways:
--   1. Its name contains "trap" (or is in the known trap list).
--   2. Its structure (the names and classes of every part inside it) closely
--      matches a trap template in ReplicatedStorage.Assets.Abilities_Viewport.
--      Traps are custom models built from parts and meshes, so mesh IDs alone
--      are not enough. Only templates whose own name is a trap are used, so
--      survivor abilities stored in the same folder are never matched.
-- Anything inside MainMenuScreen is ignored; it holds display dummies.
Trap.MAX_DESCENDANTS = 300
Trap.MIN_PARTS = 3
Trap.MIN_SCORE = 0.75
Trap.sigs = {}                 -- array of { name, set, n }
Trap.cache = setmetatable({}, { __mode = "k" })
Trap.lastBuild = -math.huge

function Trap.isName(name)
	if TRAP_NAMES[name] then return true end
	return string.find(string.lower(name), "trap", 1, true) ~= nil
end

function Trap.inMainMenu(inst)
	return inst.Name == "MainMenuScreen" or inst:FindFirstAncestor("MainMenuScreen") ~= nil
end

function Trap.findFolder()
	local ok, found = pcall(function()
		local assets = ReplicatedStorage:FindFirstChild("Assets")
		return (assets and assets:FindFirstChild("Abilities_Viewport"))
			or ReplicatedStorage:FindFirstChild("Abilities_Viewport", true)
	end)
	return ok and found or nil
end

-- Set of "ClassName/Name" keys for an object and everything inside it.
-- Returns nil when the object is too large to be a trap.
function Trap.signature(inst)
	local set, keys, total = {}, 0, 0
	local function add(d)
		total += 1
		if total > Trap.MAX_DESCENDANTS then return false end
		local key = d.ClassName .. "/" .. d.Name
		if not set[key] then
			set[key] = true
			keys += 1
		end
		return true
	end

	if not add(inst) then return nil end
	for _, d in ipairs(inst:GetDescendants()) do
		if not add(d) then return nil end
	end
	return { set = set, n = keys }
end

-- How alike two signatures are, from 0 (nothing shared) to 1 (identical).
local function similarity(a, b)
	local small, large = a, b
	if a.n > b.n then small, large = b, a end
	local shared = 0
	for k in pairs(small.set) do
		if large.set[k] then shared += 1 end
	end
	return shared / (a.n + b.n - shared)
end

function Trap.rebuild()
	local list = {}
	local folder = Trap.findFolder()
	if folder then
		for _, t in ipairs(folder:GetChildren()) do
			if Trap.isName(t.Name) then
				local sig = Trap.signature(t)
				if sig and sig.n >= Trap.MIN_PARTS then
					table.insert(list, { name = t.Name, set = sig.set, n = sig.n })
				end
			end
		end
	end
	Trap.sigs = list
	return #list
end

-- Returns the trap's display name if the object is a trap, otherwise nil.
function Trap.match(inst)
	if not (inst:IsA("Model") or inst:IsA("BasePart")) then return nil end
	if Trap.inMainMenu(inst) then return nil end
	if Trap.isName(inst.Name) then return inst.Name end
	if #Trap.sigs == 0 then return nil end

	-- Parts inside a model are covered by the model itself.
	if inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") then return nil end

	local now = os.clock()
	local cached = Trap.cache[inst]
	if cached and (cached.name or now - cached.t < 3) then
		return cached.name
	end

	local name = nil
	local sig = Trap.signature(inst)
	if sig and sig.n >= Trap.MIN_PARTS then
		local best = 0
		for _, t in ipairs(Trap.sigs) do
			local score = similarity(sig, t)
			if score >= Trap.MIN_SCORE and score > best then
				best = score
				name = t.name
			end
		end
	end

	Trap.cache[inst] = { name = name, t = now }
	return name
end

-- Label to show above a trap. Uses the template name when the trap was matched
-- by structure, so encrypted map names still show a readable name.
function Trap.label(inst)
	local cached = Trap.cache[inst]
	if cached and cached.name then return cached.name end
	return inst.Name
end

function Trap.isInstance(inst)
	if not (inst:IsA("Model") or inst:IsA("BasePart")) then return false end
	if player.Character and inst:IsDescendantOf(player.Character) then return false end
	return Trap.match(inst) ~= nil
end

local function destroyTrap(inst)
	if not inst.Parent then return false end
	return (pcall(inst.Destroy, inst))
end

local function removeAllTraps()
	local removed = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if Trap.isInstance(inst) and destroyTrap(inst) then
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
		if deleteTraps and Trap.isInstance(inst) then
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

SEC.surv_traps:Toggle({
	Title = "Auto Delete Traps",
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

SEC.surv_traps:Button({
	Title = "Delete Traps Now",
	Callback = function()
		local count = removeAllTraps()
		notify("Survivor", "Deleted " .. count .. " trap(s).")
	end,
})

SEC.surv_traps:Button({
	Title = "Show Trap Templates",
	Desc = "Lists the trap templates found in Assets > Abilities_Viewport.",
	Callback = function()
		local n = Trap.rebuild()
		local names = {}
		for _, t in ipairs(Trap.sigs) do
			table.insert(names, t.name)
		end
		table.sort(names)
		print("[Stillhaven] Trap templates (" .. n .. "): " .. table.concat(names, ", "))
		notify("Traps", n .. " trap template(s) found. Names are printed to the console.", 6)
	end,
})

local visPiggy = false
local visAbility = false
local visSurvivor = false
local visFriendlyNpcs = false
local visBots = false
local visTraps = false
local visTrapNames = false
local visTracers = false
local visObjects = false
local visNames = false
local visFilter = "All"
local useHighlight = true
local useBox = true
local boxStyle = "Corner"
local tracerOrigin = "Bottom"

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

-- Names (lowercase, substring match) that count as ammo.
local AMMO_KEYWORDS = { "ammo", "snowball", "snowboll" }

local function isAmmoText(text)
	for _, k in ipairs(AMMO_KEYWORDS) do
		if string.find(text, k, 1, true) then
			return true
		end
	end
	return false
end

local function buildInfo(root)
	local info = scanForMesh(root) or { category = "Other" }
	info.promptName = promptNameOf(root)
	if info.category == "Other" and isAmmoText(string.lower(root.Name .. " " .. (info.promptName or ""))) then
		info.category = "Ammo"
	end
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

-- ============================================================
-- Overlay engine
-- Boxes (Corner / Full / 3D) and tracers are drawn with the Drawing
-- API exactly the way the WA Universal ESP draws them. Every on-screen
-- label uses the same font and layout as the WA name text (Plex, 14px,
-- centered, outlined) and labels are stacked so they never overlap.
-- ============================================================

local TEXT_FONT = 2
local TEXT_SIZE = 14
local LINE_H = TEXT_SIZE + 2
local BOX_THICKNESS = 1
local TRACER_THICKNESS = 1

local overlayBoxes = {}
local overlayTracers = {}
local overlayLabels = {}

local CORNER_OFFSETS = {
	Vector3.new(-1, 1, -1),
	Vector3.new(1, 1, -1),
	Vector3.new(1, -1, -1),
	Vector3.new(-1, -1, -1),
	Vector3.new(-1, 1, 1),
	Vector3.new(1, 1, 1),
	Vector3.new(1, -1, 1),
	Vector3.new(-1, -1, 1),
}

local THREED_EDGES = {
	{ 1, 2 }, { 2, 3 }, { 3, 4 }, { 4, 1 },
	{ 5, 6 }, { 6, 7 }, { 7, 8 }, { 8, 5 },
	{ 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
}

local function getBounds(target)
	if target:IsA("Model") then
		local ok, cf, size = pcall(target.GetBoundingBox, target)
		if ok and cf then
			return cf, size
		end
		return nil
	elseif target:IsA("BasePart") then
		return target.CFrame, target.Size
	end
	return nil
end

local function isCharacterLike(target)
	return target:IsA("Model") and target:FindFirstChildOfClass("Humanoid") ~= nil
end

local function cornerWorld(cf, size, o)
	return cf:PointToWorldSpace(Vector3.new(o.X * size.X / 2, o.Y * size.Y / 2, o.Z * size.Z / 2))
end

-- Screen rectangle for a target. Characters use the WA proportions
-- (width = 65% of height, centered on the body). Other objects use the
-- min/max of their projected corners so flat plates and small items fit.
local function getScreenRect(target, cf, size)
	local cam = workspace.CurrentCamera

	if isCharacterLike(target) then
		local topP = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(0, size.Y / 2, 0)))
		local botP = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(0, -size.Y / 2, 0)))
		if topP.Z <= 0 or botP.Z <= 0 then return nil end

		local top = math.min(topP.Y, botP.Y)
		local bottom = math.max(topP.Y, botP.Y)
		local h = bottom - top
		if h < 4 then return nil end

		local w = h * 0.65
		return { cx = topP.X, x = topP.X - w / 2, w = w, top = top, bottom = bottom }
	end

	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local any = false
	for _, o in ipairs(CORNER_OFFSETS) do
		local p = cam:WorldToViewportPoint(cornerWorld(cf, size, o))
		if p.Z > 0 then
			any = true
			if p.X < minX then minX = p.X end
			if p.X > maxX then maxX = p.X end
			if p.Y < minY then minY = p.Y end
			if p.Y > maxY then maxY = p.Y end
		end
	end
	if not any then return nil end

	local w = math.max(maxX - minX, 4)
	local h = math.max(maxY - minY, 4)
	return { cx = (minX + maxX) / 2, x = minX, w = w, top = minY, bottom = minY + h }
end

local function setLine(line, a, b)
	line.From = a
	line.To = b
	line.Visible = true
end

local function hideLines(lines, from)
	for i = from or 1, #lines do
		lines[i].Visible = false
	end
end

local function drawBox(box)
	local target = box.target
	local lines = box.lines

	if not target.Parent then
		hideLines(lines)
		return
	end

	local cf, size = getBounds(target)
	if not cf then
		hideLines(lines)
		return
	end

	local cam = workspace.CurrentCamera

	if boxStyle == "3D" then
		local pts = {}
		for i, o in ipairs(CORNER_OFFSETS) do
			local p = cam:WorldToViewportPoint(cornerWorld(cf, size, o))
			if p.Z <= 0 then
				hideLines(lines)
				return
			end
			pts[i] = Vector2.new(p.X, p.Y)
		end
		for i, e in ipairs(THREED_EDGES) do
			setLine(lines[i], pts[e[1]], pts[e[2]])
		end
		return
	end

	local r = getScreenRect(target, cf, size)
	if not r then
		hideLines(lines)
		return
	end

	local x0, x1 = r.x, r.x + r.w
	local y0, y1 = r.top, r.bottom

	if boxStyle == "Full" then
		setLine(lines[1], Vector2.new(x0, y0), Vector2.new(x1, y0))
		setLine(lines[2], Vector2.new(x1, y0), Vector2.new(x1, y1))
		setLine(lines[3], Vector2.new(x1, y1), Vector2.new(x0, y1))
		setLine(lines[4], Vector2.new(x0, y1), Vector2.new(x0, y0))
		hideLines(lines, 5)
		return
	end

	-- Corner (default)
	local cs = r.w * 0.2
	setLine(lines[1], Vector2.new(x0, y0), Vector2.new(x0 + cs, y0))
	setLine(lines[2], Vector2.new(x0, y0), Vector2.new(x0, y0 + cs))
	setLine(lines[3], Vector2.new(x1, y0), Vector2.new(x1 - cs, y0))
	setLine(lines[4], Vector2.new(x1, y0), Vector2.new(x1, y0 + cs))
	setLine(lines[5], Vector2.new(x0, y1), Vector2.new(x0 + cs, y1))
	setLine(lines[6], Vector2.new(x0, y1), Vector2.new(x0, y1 - cs))
	setLine(lines[7], Vector2.new(x1, y1), Vector2.new(x1 - cs, y1))
	setLine(lines[8], Vector2.new(x1, y1), Vector2.new(x1, y1 - cs))
	hideLines(lines, 9)
end

local function tracerOriginPoint()
	local vs = workspace.CurrentCamera.ViewportSize
	if tracerOrigin == "Top" then
		return Vector2.new(vs.X / 2, 0)
	elseif tracerOrigin == "Mouse" then
		return UserInputService:GetMouseLocation()
	elseif tracerOrigin == "Center" then
		return Vector2.new(vs.X / 2, vs.Y / 2)
	end
	return Vector2.new(vs.X / 2, vs.Y)
end

local function drawTracer(tr)
	local line = tr.line
	local target = tr.target

	if not target.Parent then
		line.Visible = false
		return
	end

	local cf = getBounds(target)
	if not cf then
		line.Visible = false
		return
	end

	local p = workspace.CurrentCamera:WorldToViewportPoint(cf.Position)
	if p.Z <= 0 then
		line.Visible = false
		return
	end

	line.From = tracerOriginPoint()
	line.To = Vector2.new(p.X, p.Y)
	line.Visible = true
end

local function newBox(target, color)
	local lines = {}
	for i = 1, 12 do
		local l = Drawing.new("Line")
		l.Thickness = BOX_THICKNESS
		l.Color = color
		l.Visible = false
		lines[i] = l
	end

	local box = { alive = true, target = target, lines = lines }

	function box:Destroy()
		if not self.alive then return end
		self.alive = false
		overlayBoxes[self] = nil
		for _, l in ipairs(self.lines) do
			l:Remove()
		end
	end

	overlayBoxes[box] = true
	return box
end

local function newTracer(target, color)
	local line = Drawing.new("Line")
	line.Thickness = TRACER_THICKNESS
	line.Color = color
	line.Visible = false

	local tr = { alive = true, target = target, line = line }

	function tr:Destroy()
		if not self.alive then return end
		self.alive = false
		overlayTracers[self] = nil
		self.line:Remove()
	end

	overlayTracers[tr] = true
	return tr
end

local function newLabel(target, opts)
	local obj = Drawing.new("Text")
	obj.Font = TEXT_FONT
	obj.Size = TEXT_SIZE
	obj.Center = true
	obj.Outline = true
	obj.Color = opts.color or Color3.fromRGB(255, 255, 255)
	obj.Text = opts.text or ""
	obj.Visible = false

	local label = {
		alive = true,
		target = target,
		anchor = opts.anchor or "top",
		text = opts.text or "",
		obj = obj,
	}

	function label:SetText(t)
		if self.text ~= t then
			self.text = t
			self.obj.Text = t
		end
	end

	function label:Destroy()
		if not self.alive then return end
		self.alive = false
		overlayLabels[self] = nil
		self.obj:Remove()
	end

	overlayLabels[label] = true
	return label
end

local function labelWidth(label)
	local ok, w = pcall(function() return label.obj.TextBounds.X end)
	if ok and type(w) == "number" and w > 0 then
		return w
	end
	return #label.text * TEXT_SIZE * 0.55
end

-- Pushes labels apart vertically when they would overlap.
-- dir = -1 stacks upward (labels above a target), +1 stacks downward.
local function stackLabels(list, dir)
	table.sort(list, function(a, b)
		if a.y ~= b.y then return a.y < b.y end
		return a.x < b.x
	end)

	local placed = {}
	for _, item in ipairs(list) do
		local y = item.y
		local moved = true
		while moved do
			moved = false
			for _, p in ipairs(placed) do
				if math.abs(p.x - item.x) < (p.w + item.w) / 2 and math.abs(p.y - y) < LINE_H then
					y = p.y + dir * LINE_H
					moved = true
					break
				end
			end
		end
		item.y = y
		table.insert(placed, { x = item.x, y = y, w = item.w })
	end
end

local function renderOverlay()
	local cam = workspace.CurrentCamera
	if not cam then return end

	for box in pairs(overlayBoxes) do
		pcall(drawBox, box)
	end

	for tr in pairs(overlayTracers) do
		pcall(drawTracer, tr)
	end

	local groups = { top = {}, bottom = {} }

	for label in pairs(overlayLabels) do
		local shown = false
		local target = label.target

		if target.Parent then
			local cf, size = getBounds(target)
			if cf then
				local r = getScreenRect(target, cf, size)
				if r then
					local y
					if label.anchor == "top" then
						y = r.top - LINE_H
					else
						y = r.bottom + 2
					end
					table.insert(groups[label.anchor], {
						label = label,
						x = r.cx,
						y = y,
						w = labelWidth(label),
					})
					shown = true
				end
			end
		end

		if not shown then
			label.obj.Visible = false
		end
	end

	stackLabels(groups.top, -1)
	stackLabels(groups.bottom, 1)

	for _, list in pairs(groups) do
		for _, item in ipairs(list) do
			item.label.obj.Position = Vector2.new(item.x, item.y)
			item.label.obj.Visible = true
		end
	end
end

-- Pushes uiSettings into the overlay, including objects that already exist.
local function applyOverlaySettings()
	TEXT_SIZE = uiSettings.OverlayTextSize
	LINE_H = TEXT_SIZE + 2
	TEXT_FONT = uiSettings.OverlayFont
	BOX_THICKNESS = uiSettings.BoxThickness
	TRACER_THICKNESS = uiSettings.TracerThickness

	for label in pairs(overlayLabels) do
		label.obj.Size = TEXT_SIZE
		label.obj.Font = TEXT_FONT
	end
	for box in pairs(overlayBoxes) do
		for _, l in ipairs(box.lines) do
			l.Thickness = BOX_THICKNESS
		end
	end
	for tr in pairs(overlayTracers) do
		tr.line.Thickness = TRACER_THICKNESS
	end
end

RunService.RenderStepped:Connect(function()
	pcall(renderOverlay)
end)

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

-- Builds whichever effects are enabled (highlight, box, or both) for a target.
local function createEffect(target, color, fillTransparency)
	local parts = {}
	if useHighlight then
		parts.hl = createHighlight(target, color, fillTransparency)
	end
	if useBox then
		parts.box = newBox(target, color)
	end

	local composite = { alive = true, target = target, parts = parts }

	function composite:Destroy()
		if not self.alive then return end
		self.alive = false
		for _, p in pairs(self.parts) do
			p:Destroy()
		end
	end

	return composite
end

local function effectValid(h, model)
	if type(h) ~= "table" or not h.alive or h.target ~= model then return false end
	if useHighlight and not (h.parts.hl and h.parts.hl.Parent == model) then return false end
	if useBox and not (h.parts.box and h.parts.box.alive) then return false end
	return true
end

local function destroyVisual(key)
	local v = visuals[key]
	if not v then return end
	if v.effect then v.effect:Destroy() end
	if v.box then v.box:Destroy() end
	if v.nameLabel then v.nameLabel:Destroy() end
	if v.subLabel then v.subLabel:Destroy() end
	if v.tracerObj then v.tracerObj:Destroy() end
	visuals[key] = nil
end

local function makeVisual(w)
	local v = {
		text = w.text,
		sub = w.sub,
		wantHl = w.hl,
		wantLabel = w.label,
		wantTracer = w.tracer,
		target = w.target,
		part = w.part,
		useHL = useHighlight,
		useBoxMode = useBox,
	}

	if w.hl then
		if useBox then
			v.box = newBox(w.target, w.color)
		end
		if useHighlight then
			v.effect = createHighlight(w.target, w.color, 0.6)
		end
	end

	if w.label then
		v.nameLabel = newLabel(w.target, { anchor = "top", color = w.color, text = w.text })
		if w.sub then
			v.subLabel = newLabel(w.target, { anchor = "bottom", color = w.color, text = w.sub })
		end
	end

	if w.tracer then
		v.tracerObj = newTracer(w.target, w.color)
	end

	return v
end

local function visualHealthy(v, w)
	if not v or v.useHL ~= useHighlight or v.useBoxMode ~= useBox then return false end

	if w.hl then
		if useBox and not (v.box and v.box.alive) then return false end
		if useHighlight and not (v.effect and v.effect.Parent) then return false end
	end

	if w.label then
		if not (v.nameLabel and v.nameLabel.alive) then return false end
		if w.sub and not (v.subLabel and v.subLabel.alive) then return false end
	end

	if w.tracer and not (v.tracerObj and v.tracerObj.alive) then
		return false
	end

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
	elseif Trap.isName(inst.Name) and (inst:IsA("Model") or inst:IsA("BasePart")) then
		trackedTraps[inst] = true
	end
end

for _, inst in ipairs(workspace:GetDescendants()) do
	trackInstance(inst)
end

workspace.DescendantAdded:Connect(function(inst)
	trackInstance(inst)
end)

task.spawn(function()
	while true do
		pcall(function()
			local tagged = {}
			local map = currentMap
			if map and map.Parent then
				for _, inst in ipairs(map:GetDescendants()) do
					if inst:IsA("Model") and inst:FindFirstChildOfClass("Humanoid") and Roles.isInfectedNpc(inst) then
						tagged[inst] = true
					end
				end
			end
			for model in pairs(Roles.infectedNpcs) do
				if not tagged[model] then
					Roles.infectedNpcs[model] = nil
				end
			end
			for model in pairs(tagged) do
				Roles.infectedNpcs[model] = true
			end
		end)
		task.wait(1)
	end
end)

-- Periodically reloads trap templates and tags any workspace object that
-- matches a trap by name or template, so ESP and deletion can see it.
Trap.lastBuild = -math.huge
task.spawn(function()
	while true do
		if os.clock() - Trap.lastBuild > 30 then
			Trap.lastBuild = os.clock()
			pcall(Trap.rebuild)
		end
		pcall(function()
			for _, inst in ipairs(workspace:GetDescendants()) do
				if (inst:IsA("Model") or inst:IsA("BasePart")) and Trap.match(inst) then
					trackedTraps[inst] = true
				end
			end
		end)
		task.wait(2)
	end
end)

local function refreshVisuals()
	if not (visPiggy or visAbility or visSurvivor or visFriendlyNpcs or visBots or visTraps or visTrapNames or visTracers or visObjects or visNames) then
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
						if not isPiggyPlayer and visSurvivor and Roles.playerInRound(plr) and not Trap.inMainMenu(model) then
							wanted[model] = {
								part = part,
								target = model,
								text = "Survivor",
								color = CATEGORY_COLORS.Survivor,
								hl = true,
								label = true,
							}
						elseif isPiggyPlayer and visPiggy and not Roles.isGhost(plr) then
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
		for model in pairs(Roles.infectedNpcs) do
			if not model.Parent then
				Roles.infectedNpcs[model] = nil
			elseif model ~= player.Character and not wanted[model] and not Trap.inMainMenu(model) then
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

	if visPiggy then
		for model, enemyVal in pairs(trackedEnemies) do
			if not model.Parent or not enemyVal.Parent or not enemyVal:IsDescendantOf(model) or Roles.hasGhost(model) then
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
			if not model.Parent or not isFriendlyNpcModel(model) or Roles.infectedNpcs[model] then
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
			elseif not (player.Character and inst:IsDescendantOf(player.Character)) and not Trap.inMainMenu(inst) then
				local part = findPart(inst)
				if part then
					wanted[inst] = {
						part = part,
						target = inst,
						text = Trap.label(inst),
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
		w.tracer = visTracers
		local v = visuals[key]
		local same = visualHealthy(v, w) and v.text == w.text and v.sub == w.sub
			and v.wantHl == w.hl and v.wantLabel == w.label and v.wantTracer == w.tracer
			and v.target == w.target and v.part == w.part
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



SEC.esp_targets:Toggle({
	Title = "Highlight Infected",
	Value = false,
	Callback = function(v) visPiggy = v end,
})

SEC.esp_targets:Toggle({
	Title = "Highlight Bots",
	Value = false,
	Callback = function(v) visBots = v end,
})

SEC.esp_targets:Toggle({
	Title = "Highlight Abilities",
	Value = false,
	Callback = function(v) visAbility = v end,
})

SEC.esp_targets:Toggle({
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

SEC.esp_targets:Toggle({
	Title = "Highlight Friendly NPCs",
	Value = false,
	Callback = function(v) visFriendlyNpcs = v end,
})

SEC.esp_targets:Toggle({
	Title = "Highlight Traps",
	Value = false,
	Callback = function(v) visTraps = v end,
})

SEC.esp_targets:Toggle({
	Title = "Show Trap Names",
	Value = false,
	Callback = function(v) visTrapNames = v end,
})

SEC.esp_style:Toggle({
	Title = "Tracers",
	Value = false,
	Callback = function(v) visTracers = v end,
})



SEC.esp_targets:Toggle({
	Title = "Highlight Items",
	Value = false,
	Callback = function(v) visObjects = v end,
})

SEC.esp_targets:Toggle({
	Title = "Item Names",
	Value = false,
	Callback = function(v) visNames = v end,
})

SEC.esp_targets:Dropdown({
	Title = "Item Filter",
	Values = { "All", "Keys", "Cards", "Ammo", "Other", ONE_TIME_USE, MULTI_USE },
	Value = "All",
	Callback = function(opt)
		visFilter = type(opt) == "table" and opt[1] or opt
		pcall(refreshVisuals)
	end,
})

SEC.esp_style:Dropdown({
	Title = "Display",
	Values = { "Both", "Highlight", "Box" },
	Value = "Both",
	Callback = function(opt)
		local choice = type(opt) == "table" and opt[1] or opt
		useHighlight = choice == "Both" or choice == "Highlight"
		useBox = choice == "Both" or choice == "Box"
		pcall(refreshVisuals)
	end,
})

SEC.esp_style:Dropdown({
	Title = "Box Style",
	Values = { "Corner", "Full", "3D" },
	Value = "Corner",
	Callback = function(opt)
		boxStyle = type(opt) == "table" and opt[1] or opt
	end,
})

SEC.esp_style:Dropdown({
	Title = "Tracer Origin",
	Values = { "Bottom", "Top", "Mouse", "Center" },
	Value = "Bottom",
	Callback = function(opt)
		tracerOrigin = type(opt) == "table" and opt[1] or opt
	end,
})



SEC.esp_lighting:Toggle({
	Title = "Remove Fog",
	Value = false,
	Callback = function(v)
		fogOn = v
		pcall(applyLighting)
	end,
})

SEC.esp_lighting:Toggle({
	Title = "Fullbright",
	Value = false,
	Callback = function(v)
		fullbrightOn = v
		pcall(applyLighting)
	end,
})

SEC.esp_lighting:Toggle({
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

	if Roles.isGhost(player) then return "Ghost" end
	if not Roles.playerInRound(player) then return "Spectator" end
	return isPlayerPiggy(player) and "Piggy" or "Survivor"
end

local function isPiggy()
	return getRoleStatus() == "Piggy"
end

local function survivorModels()
	local out = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and not isPlayerPiggy(plr) and Roles.playerInRound(plr) then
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

local roleLabel = SEC.piggy_role:Paragraph({ Title = "Role Status" })

task.spawn(function()
	while true do
		local suffix = roleOverride ~= "Auto Detect" and " (forced)" or ""
		pcall(function()
			roleLabel:SetTitle("Role: " .. getRoleStatus() .. suffix)
		end)
		task.wait(1)
	end
end)



SEC.piggy_role:Dropdown({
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

-- Nearest living, in-round survivor that wasn't just attempted.
local function nearestSurvivor(myRoot)
	local best, bestDist = nil, math.huge
	for model, hum in pairs(survivorModels()) do
		local root = model:FindFirstChild("HumanoidRootPart")
		local cooled = not killCooldown[model] or os.clock() - killCooldown[model] > 3
		if root and hum.Health > 0 and cooled then
			local d = (root.Position - myRoot.Position).Magnitude
			if d < bestDist then
				best, bestDist = model, d
			end
		end
	end
	return best
end

-- Welds the Piggy to the target so the survivor can't run away, keeps
-- touching until the survivor dies (or the timeout runs out), then removes
-- the weld so the next survivor can be picked.
local function killWithWeld(char, myRoot, targetModel)
	local targetRoot = targetModel:FindFirstChild("HumanoidRootPart")
	local targetHum = targetModel:FindFirstChildOfClass("Humanoid")
	if not (targetRoot and targetHum) then return end

	killCooldown[targetModel] = os.clock()
	char:PivotTo(targetRoot.CFrame * CFrame.new(0, 0, -2))

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = myRoot
	weld.Part1 = targetRoot
	weld.Parent = myRoot

	local startTime = os.clock()
	while os.clock() - startTime < 3
		and autoKillOn
		and targetHum.Health > 0
		and targetRoot.Parent
		and myRoot.Parent do
		touchKill(myRoot, targetRoot)
		task.wait(0.2)
	end

	weld:Destroy()
end

local autoKillToggle
task.spawn(function()
	while true do
		if autoKillOn then
			if not isPiggy() then
				autoKillOn = false
				pcall(function() autoKillToggle:Set(false) end)
				notify("Auto Kill", "Stopped: you are not detected as Piggy.", 5)
			elseif typeof(firetouchinterest) ~= "function" then
				autoKillOn = false
				pcall(function() autoKillToggle:Set(false) end)
				notify("Auto Kill", "Your executor does not support firetouchinterest.", 6)
			else
				local char, hum, myRoot = getCharacter()
				if char and hum and hum.Health > 0 and myRoot then
					local target = nearestSurvivor(myRoot)
					if target then
						killWithWeld(char, myRoot, target)
					end
				end
			end
		end
		task.wait(0.2)
	end
end)

autoKillToggle = SEC.piggy_combat:Toggle({
	Title = "Auto Kill Survivors",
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

-- Distance meter uses the same overlay label system as every other label,
-- so it shares the Plex font, layout and stacking.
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
					local tag = distanceTags[model]
					if not tag or not tag.alive then
						tag = newLabel(model, { anchor = "bottom", color = Color3.fromRGB(255, 255, 255), text = "--" })
						distanceTags[model] = tag
					end

					local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
					if myRoot and head then
						tag:SetText(string.format("%d studs", math.floor((head.Position - myRoot.Position).Magnitude + 0.5)))
					else
						tag:SetText("--")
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
		task.wait(0.3)
	end
end)



SEC.piggy_awareness:Toggle({
	Title = "Distance Meter",
	Value = false,
	Callback = function(v) distanceMeterOn = v end,
})

task.spawn(function()
	while true do
		local active = {}
		if gunHighlightOn then
			pcall(function()
				for model in pairs(survivorModels()) do
					if holdsGun(model) then
						active[model] = true
						local h = gunHighlights[model]
						if not h or not effectValid(h, model) then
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

SEC.piggy_awareness:Toggle({
	Title = "Highlight Armed Survivors",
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



SEC.piggy_combat:Toggle({
	Title = "Anti-Stun",
	Value = false,
	Callback = function(v)
		if v and not isPiggy() then
			notify("Piggy", "You are not detected as Piggy. Set Role Override to Force Piggy if this is wrong.", 6)
		end
		antiStunOn = v
	end,
})

SEC.piggy_combat:Slider({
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

local nowPlaying = SEC.music_player:Paragraph({ Title = "Now Playing" })

local function playSelected()
	if not selectedTrack then
		notify("Music", "Select a track first.")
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



local trackDropdown = SEC.music_player:Dropdown({
	Title = "Song",
	Values = trackNames(),
	Value = trackNames()[1],
	Callback = function(opt)
		local name = type(opt) == "table" and opt[1] or opt
		selectedTrack = findTrackByName(name) or selectedTrack
	end,
})

SEC.music_player:Button({
	Title = "Play",
	Callback = playSelected,
})

SEC.music_player:Button({
	Title = "Stop",
	Callback = stopAudio,
})

SEC.music_player:Toggle({
	Title = "Loop",
	Value = false,
	Callback = function(v)
		audioLoop = v
		hubSound.Looped = v
	end,
})



SEC.music_player:Slider({
	Title = "Volume",
	Value = { Min = 0, Max = 100, Default = audioVolume * 100 },
	Step = 1,
	Callback = function(v)
		audioVolume = v / 100
		hubSound.Volume = audioVolume
	end,
})



SEC.music_custom:Input({
	Title = "Custom Song Name",
	Value = "",
	Placeholder = "e.g. My Song",
	Callback = function(text)
		customName = text
	end,
})

SEC.music_custom:Input({
	Title = "Custom Song ID",
	Value = "",
	Placeholder = "Numbers only",
	Callback = function(text)
		customId = text
	end,
})

SEC.music_custom:Button({
	Title = "Add Song",
	Callback = function()
		local id = string.match(customId, "^%s*(%d+)%s*$")
		if not id then
			notify("Music", "Enter a track ID made of numbers only.")
			return
		end
		if trackExistsId(id) then
			notify("Music", "That track ID is already in the list.")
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
		notify("Music", "Added \"" .. name .. "\".")
	end,
})

end

do
	local ItemsTab = TabRefs["Survivor"]

	SEC.surv_items:Paragraph({
		Title = "Item Tools",
		Desc = "Pick up, use and auto-use items on the map.",
	})

	local AUTO_SKIP_KEYWORDS = {
		"ammo", "snowball", "snowboll",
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
				local isAmmo = hasGun and (e.category == "Ammo" or isAmmoText(text))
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
					local isAmmo = hasGun and (info.category == "Ammo" or isAmmoText(text))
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

	

	itemDropdown = SEC.surv_items:Dropdown({
		Title = "Selected Item",
		Values = initialOptions,
		Value = initialOptions[1],
		Callback = function(opt)
			local key = type(opt) == "table" and opt[1] or opt
			if optionMap[key] then
				selectedKey = key
			end
		end,
	})

	SEC.surv_items:Button({
		Title = "Refresh Items",
		Callback = function()
			local count = I.refreshList(true)
			notify("Items", "Found " .. count .. " item(s).")
		end,
	})

	

	SEC.surv_items:Button({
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

	SEC.surv_items:Button({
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

	SEC.surv_items:Button({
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

	

	autoUseToggle = SEC.surv_items:Toggle({
		Title = "Auto Use Items",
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



SEC.home_welcome:Paragraph({
	Title = "Stillhaven v" .. VERSION,
	Desc = "A utility hub for Piggy with automation, survivor and killer tools, ESP, movement, and interface options.\n\nMenu: K to show or hide\nFly: P to toggle (change it in Movement > Flight)\n\nThis is a work in progress. Some features may need updates after game changes.",
})

SEC.home_welcome:Paragraph({
	Title = "What's New in " .. VERSION,
	Desc = "Reorganized tabs with clearer names. Highlight and Box display are now one option with three choices. Auto Kill welds to a survivor until they're eliminated. Trap detection and infected NPC detection were improved. Ghost and Spectator roles were added.",
})

SEC.home_guide:Paragraph({
	Title = "Automation",
	Desc = "Menu Clicker: auto play and auto skip menus, choose the click method, and include hidden buttons.\nEscape: Auto Escape and Auto Escape (Limitless) take you to the open exit.\nTeleport: pick a target, set a destination, and teleport once or continuously.",
})

SEC.home_guide:Paragraph({
	Title = "Survivor",
	Desc = "Traps: auto-delete traps or delete them now, and list the trap templates the hub recognizes.\nItems: pick up, use, and collect items and ammo. Auto Use Items handles them automatically.\nInfected: auto-fling or fling infected NPCs now, and set the fling power.",
})

SEC.home_guide:Paragraph({
	Title = "Piggy",
	Desc = "Role: override the detected role and see your current status (Piggy, Survivor, Ghost, or Spectator).\nCombat: Auto Kill Survivors, Anti-Stun, and shove distance.\nAwareness: distance meter and armed-survivor highlights.",
})

SEC.home_guide:Paragraph({
	Title = "ESP",
	Desc = "Targets: choose what to highlight (infected, survivors, bots, abilities, friendly NPCs, traps, and items) and whether to show names.\nStyle: Display (highlight, box, or both), Box Style, Tracers, and Tracer Origin.\nLighting: remove fog, fullbright, and remove shadows.",
})

SEC.home_guide:Paragraph({
	Title = "Movement",
	Desc = "Flight: fly, fly speed, boost, noclip, and the fly hotkey.\nCharacter: walk speed, jump power, and jumping.\nCamera: first-person view and field of view.",
})

SEC.home_guide:Paragraph({
	Title = "Utilities",
	Desc = "Map: Delete Kill Bricks removes kill bricks and green trigger parts.\nSession: Anti-AFK and Reset Character.",
})

SEC.home_guide:Paragraph({
	Title = "Music",
	Desc = "Player: choose a song, play, stop, loop, and set the volume.\nCustom Songs: add your own song by its ID.",
})

SEC.home_guide:Paragraph({
	Title = "Appearance",
	Desc = "Theme: window theme, and whether notifications show and how long they stay.\nOverlay: label font, label size, and box and tracer thickness.",
})

SEC.home_community:Button({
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

do

local UITab = TabRefs["UI Settings"]

local THEME_CHOICES = { "Dark", "Darker", "Light", "Aqua", "Amethyst", "Rose" }
local FONT_CHOICES = { UI = 0, System = 1, Plex = 2, Monospace = 3 }

SEC.look_theme:Paragraph({
	Title = "Appearance",
	Desc = "Changes apply right away. Overlay settings control boxes, tracers and every on-screen label.",
})

SEC.look_theme:Dropdown({
	Title = "Window Theme",
	Values = THEME_CHOICES,
	Value = "Dark",
	Callback = function(opt)
		local theme = type(opt) == "table" and opt[1] or opt
		local ok = pcall(function()
			Fluent:SetTheme(theme)
		end)
		if not ok then
			notify("Appearance", "That theme could not be applied on this executor.")
		end
	end,
})

SEC.look_theme:Toggle({
	Title = "Show Notifications",
	Value = true,
	Callback = function(v)
		uiSettings.NotifyEnabled = v
	end,
})

SEC.look_theme:Slider({
	Title = "Notification Duration",
	Value = { Min = 1, Max = 10, Default = uiSettings.NotifyDuration },
	Step = 1,
	Callback = function(v)
		uiSettings.NotifyDuration = v
	end,
})

SEC.look_overlay:Paragraph({
	Title = "Overlay",
	Desc = "Boxes, tracers and on-screen labels.",
})

SEC.look_overlay:Dropdown({
	Title = "Label Font",
	Values = { "UI", "System", "Plex", "Monospace" },
	Value = "Plex",
	Callback = function(opt)
		local name = type(opt) == "table" and opt[1] or opt
		uiSettings.OverlayFont = FONT_CHOICES[name] or 2
		applyOverlaySettings()
	end,
})

SEC.look_overlay:Slider({
	Title = "Label Text Size",
	Value = { Min = 10, Max = 24, Default = uiSettings.OverlayTextSize },
	Step = 1,
	Callback = function(v)
		uiSettings.OverlayTextSize = v
		applyOverlaySettings()
	end,
})

SEC.look_overlay:Slider({
	Title = "Box Thickness",
	Value = { Min = 1, Max = 5, Default = uiSettings.BoxThickness },
	Step = 1,
	Callback = function(v)
		uiSettings.BoxThickness = v
		applyOverlaySettings()
	end,
})

SEC.look_overlay:Slider({
	Title = "Tracer Thickness",
	Value = { Min = 1, Max = 5, Default = uiSettings.TracerThickness },
	Step = 1,
	Callback = function(v)
		uiSettings.TracerThickness = v
		applyOverlaySettings()
	end,
})

end

notify(HUB_NAME, "v" .. VERSION .. " loaded successfully.")

Window:SelectTab(1)

end
