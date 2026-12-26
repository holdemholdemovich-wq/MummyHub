-- ============================================================
-- BabftREZ — Build A Boat For Treasure
-- Auto Farm / Quests / Auto Build (копирование баз) / Player
-- Телефон + ПК. Запускать из MummyHub или напрямую в исполнителе.
-- ============================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

local cfg = { AutoFarm = false, ClaimChest = false }

-- повторный запуск: полностью выгружаем старую копию (иначе её автофарм продолжит работать)
local genv0 = (getgenv and getgenv()) or _G
if typeof(genv0["BabftREZ_Unload"]) == "function" then pcall(genv0["BabftREZ_Unload"]) end
genv0["BabftREZ_Unload"] = nil

---------------------------------------------------------------- Тема и помощники
local conns, cleanups = {}, {}
local function track(cn) conns[#conns + 1] = cn return cn end
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local VERSION = "1.0"

local Settings = { ClaimChest = false, RescaleClick = false, IgnoreAnchored = false,
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80 }
---------------------------------------------------------------- Сохранение настроек
local HttpService = game:GetService("HttpService")
local SETTINGS_FILE = "BabftREZ_settings.json"
pcall(function()
	if isfile and isfile(SETTINGS_FILE) then
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		for k, v in pairs(d) do
			if typeof(v) == typeof(Settings[k]) and typeof(v) ~= "table" then Settings[k] = v end
		end
	end
end)
local saveQueued, snapshot = false, nil
local function saveSettings()
	-- значения запоминаем сразу: закрытие скрипта выключает функции и не должно попасть в файл
	pcall(function()
		local d = {}
		for k, v in pairs(Settings) do
		if typeof(v) ~= "table" then d[k] = v end
		end
		snapshot = HttpService:JSONEncode(d)
	end)
	if saveQueued then return end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		pcall(function() writefile(SETTINGS_FILE, snapshot) end)
	end)
end

cfg.ClaimChest = Settings.ClaimChest

local UI_CFG = {
	name = "Build A Boat For Treasure", subtitle = "MummyHub", guiName = "BabftREZ",
	acc = Color3.fromRGB(56, 189, 248), acc2 = Color3.fromRGB(125, 211, 252),
	icon = "gameimages/babft.png", displayOrder = 999, winW = 580, winH = 400,
}
---------------------------------------------------------------- Интерфейс: общий файл MummyUI.lua из репозитория
local U
do
	local cache = "HubREZ_ui.lua"
	local ok, src = pcall(function() return game:HttpGet(GITHUB_RAW .. "MummyUI.lua?t=" .. os.time()) end)
	if ok and src:find("MummyUI-OK", 1, true) then pcall(writefile, cache, src)
	else ok, src = pcall(readfile, cache) end
	assert(ok and src, "[MummyHub] не найден MummyUI.lua: загрузи его в репозиторий рядом со скриптами")
	U = loadstring(src)()({ player = player, camera = camera, track = track, url = GITHUB_RAW, version = VERSION,
		cfg = UI_CFG, settings = Settings, save = saveSettings })
end
local C, TI, new, corner, stroke, gradient, label, isPress, nextOrder, makeDraggable, applyAsset, gui, root, win, uiScale, closeBtn, bubble, setHidden, isHidden, notify, flash, section, card, newPage, newTab, selectTab, newToggle, newSlider, newButton, ui, Tab, Section, Toggle, Slider, Button, Status, Progress, Dropdown =
	U.C, U.TI, U.new, U.corner, U.stroke, U.gradient, U.label, U.isPress, U.nextOrder, U.makeDraggable, U.applyAsset, U.gui, U.root, U.win, U.uiScale, U.closeBtn, U.bubble, U.setHidden, U.isHidden, U.notify, U.flash, U.section, U.card, U.newPage, U.newTab, U.selectTab, U.newToggle, U.newSlider, U.newButton, U.ui, U.Tab, U.Section, U.Toggle, U.Slider, U.Button, U.Status, U.Progress, U.Dropdown

---------------------------------------------------------------- Пути игры и персонаж
local blockData, blocksFolder, OtherData, Stages, ChestTrigger, ClaimRemote, StartQuest
local function refreshPaths()
	blockData = player:FindFirstChild("Data")
	blocksFolder = workspace:FindFirstChild("Blocks")
	OtherData = player:FindFirstChild("OtherData")
	local bs = workspace:FindFirstChild("BoatStages")
	Stages = bs and bs:FindFirstChild("NormalStages")
	local te = Stages and Stages:FindFirstChild("TheEnd")
	local gc = te and te:FindFirstChild("GoldenChest")
	ChestTrigger = gc and gc:FindFirstChild("Trigger")
	ClaimRemote = workspace:FindFirstChild("ClaimRiverResultsGold")
	StartQuest = workspace:FindFirstChild("QuestMakerEvent")
	return (blockData and blocksFolder and OtherData and Stages and ChestTrigger and ClaimRemote and StartQuest) and true or false
end
local function needGame()
	if refreshPaths() then return true end
	notify("Ты не в BABFT или игра изменилась", C.red)
	return false
end

local character, humanoid, HRP
local function bindChar(c)
	character = c
	humanoid = c and c:FindFirstChildOfClass("Humanoid")
	HRP = c and c:FindFirstChild("HumanoidRootPart")
end
bindChar(player.Character)

---------------------------------------------------------------- AUTO FARM (улучшенная версия)
-- Параметры зафиксированы (самые быстрые из проверенных): игрок только включает/выключает фарм
-- и решает, забирать ли сундук. Один главный цикл: не бывает двух фармов сразу и «зависшего» состояния.
-- Каждый этап с таймаутом: при зависании — повтор, затем сброс персонажа и новый круг.
-- Все пути (этапы, сундук, награда) ищутся заново на каждом шаге, поэтому смена карты их не ломает.
local FARM = { StartStage = 2, ChestStage = 5, ChestDelay = 1, StageTimeout = 3 }
local setStatus = function() end
local setStats = function() end
local farmId = 0
local Heartbeat = RunService.Heartbeat

local function isAlive(hum) return hum ~= nil and hum.Parent ~= nil and hum.Health > 0 end
local function active(id) return cfg.AutoFarm and farmId == id end

---------------------------------------------------------------- Счётчик золота и таймер
local session = { gained = 0, last = nil, startT = 0, endT = 0, running = false }
local goldObj, goldTry = nil, 0

local function findGoldObj()
	local best
	local function check(o)
		if o:IsA("IntValue") or o:IsA("NumberValue") then
			local n = string.lower(o.Name)
			if n == "gold" then return o end
			if not best and string.find(n, "gold", 1, true) then best = o end
		end
	end
	for _, o in ipairs(player:GetChildren()) do
		local r = check(o)
		if r then return r end
	end
	for _, name in ipairs({ "Data", "leaderstats", "OtherData" }) do
		local root = player:FindFirstChild(name)
		if root then
			for _, o in ipairs(root:GetDescendants()) do
				local r = check(o)
				if r then return r end
			end
		end
	end
	return best
end

local function readGold()
	if not (goldObj and goldObj.Parent) then
		if os.clock() - goldTry < 3 then return nil end
		goldTry = os.clock()
		goldObj = findGoldObj()
	end
	return goldObj and goldObj.Value or nil
end

local function fmtTime(sec)
	sec = math.floor(sec)
	local h, m, s = math.floor(sec / 3600), math.floor(sec / 60) % 60, sec % 60
	if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
	return string.format("%02d:%02d", m, s)
end

local function statsText()
	local t = (session.running and os.clock() or session.endT) - session.startT
	if t < 0 then t = 0 end
	local gold = goldObj and ("+" .. session.gained) or "счётчик не найден"
	local rate = (goldObj and t >= 30) and ("  ·  ~" .. math.floor(session.gained / t * 3600) .. "/час") or ""
	return "Золото: " .. gold .. "  ·  Время: " .. fmtTime(t) .. rate
end

---------------------------------------------------------------- Пути (всегда свежие)
local function farmRefs()
	refreshPaths()
	return Stages ~= nil and OtherData ~= nil
end

local chestCache
local function findChestTrigger()
	refreshPaths()
	if ChestTrigger and ChestTrigger.Parent then return ChestTrigger end
	if chestCache and chestCache.Parent then return chestCache end
	local bs = workspace:FindFirstChild("BoatStages")
	if bs then
		for _, o in ipairs(bs:GetDescendants()) do
			if o.Name == "GoldenChest" then
				local tr = o:FindFirstChild("Trigger")
				if tr and tr:IsA("BasePart") then chestCache = tr return tr end
			end
		end
	end
end

local function fireClaim()
	pcall(function()
		local r = workspace:FindFirstChild("ClaimRiverResultsGold")
		if r then r:FireServer() end
	end)
end

local function zeroVelocity(char)
	for _, p in ipairs(char:GetChildren()) do
		if p:IsA("BasePart") then
			p.AssemblyLinearVelocity = Vector3.zero
			p.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

-- ждёт живого персонажа (после респавна)
local function waitCharacter(id)
	while active(id) do
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		if c and c.Parent and h and r and h.Health > 0 then return c, h end
		Heartbeat:Wait()
	end
end

-- надёжный сброс: Health = 0 + BreakJoints, с проверкой и повтором
local function resetCharacter(char, hum)
	for _ = 1, 4 do
		if not isAlive(hum) then return true end
		hum.Health = 0
		pcall(function() char:BreakJoints() end)
		local t0 = os.clock()
		while os.clock() - t0 < 1.5 do
			if not isAlive(hum) then return true end
			Heartbeat:Wait()
		end
	end
	return not isAlive(hum)
end

-- проход одного этапа. Возвращает: "ok" | "missing" | "timeout" | "dead" | "stopped"
local function collectStage(n, id, char, hum)
	farmRefs()
	local stage = Stages and Stages:FindFirstChild("CaveStage" .. n)
	local collect = stage and stage:FindFirstChild("DarknessPart")
	if not collect then return "missing" end
	local data = OtherData and OtherData:FindFirstChild("Stage" .. (n - 1))
	local t0 = os.clock()
	while true do
		Heartbeat:Wait()
		if not active(id) then return "stopped" end
		if not isAlive(hum) or not char.Parent then return "dead" end
		char:PivotTo(collect.CFrame * CFrame.new(0, 0, -20))
		zeroVelocity(char)
		data = data or (OtherData and OtherData:FindFirstChild("Stage" .. (n - 1)))
		local t = os.clock() - t0
		if data then
			if data.Value ~= "" then return "ok" end
		elseif t > 0.5 then
			return "ok" -- значения этапа нет в игре: не зависаем, идём дальше
		end
		if t > FARM.StageTimeout then return "timeout" end
	end
end

-- забор сундука: триггер каждый кадр ищется заново (после смены карты старый объект пропадает)
local chestBusy = false
local function touchChest(id, char, hum)
	local t0, frames = os.clock(), 0
	pcall(function()
		repeat
			local trig = findChestTrigger()
			if trig and char.Parent then
				local old = trig.CFrame
				trig.CFrame = char:GetPivot()
				local root = char:FindFirstChild("HumanoidRootPart")
				if root and firetouchinterest then
					pcall(firetouchinterest, root, trig, 0)
					Heartbeat:Wait()
					pcall(firetouchinterest, root, trig, 1)
				else
					Heartbeat:Wait()
				end
				pcall(function() trig.CFrame = old end)
			else
				Heartbeat:Wait()
			end
			frames += 1
			local od = player:FindFirstChild("OtherData")
			local e = od and od:FindFirstChild("End")
			if frames >= 6 and e and e.Value ~= "" then break end
		until not isAlive(hum) or not active(id) or os.clock() - t0 > 5
	end)
end

-- один круг. Возвращает true, если персонажа нужно сбросить (круг пройден или завис)
local function runCycle(id, char, hum)
	if not farmRefs() then
		setStatus("Жду загрузки игры…")
		task.wait(1)
		return false
	end
	chestBusy = false
	local stuck, n = 0, FARM.StartStage
	while n <= 10 do
		if not active(id) or not isAlive(hum) then return false end
		setStatus("Этап " .. n .. " / 10")
		local res = collectStage(n, id, char, hum)
		if res == "stopped" or res == "dead" then return false end
		if res == "timeout" then
			stuck += 1
			if stuck >= 3 then
				setStatus("Этап завис — перезапуск круга")
				return true
			end
			setStatus("Этап " .. n .. " завис, повтор " .. stuck)
		else
			stuck = 0
			if n ~= FARM.ChestStage then
				fireClaim()
			elseif cfg.ClaimChest then
				chestBusy = true
				task.spawn(function()
					task.wait(FARM.ChestDelay)
					if active(id) and isAlive(hum) then touchChest(id, char, hum) end
					chestBusy = false
				end)
			end
			n += 1
		end
	end
	-- круг пройден: дожидаемся сундука, удерживая персонажа на месте (чтобы не упал в воду)
	local hold, t0 = char:GetPivot(), os.clock()
	while chestBusy and active(id) and isAlive(hum) and os.clock() - t0 < 6 do
		Heartbeat:Wait()
		char:PivotTo(hold)
		zeroVelocity(char)
	end
	return true
end

local function farmLoop(id)
	while active(id) do
		local ok, err = pcall(function()
			local char, hum = waitCharacter(id)
			if not char then return end
			local needReset = runCycle(id, char, hum)
			if needReset and active(id) and isAlive(hum) then
				setStatus("Сброс персонажа…")
				resetCharacter(char, hum)
			end
			if active(id) then setStatus("Ждём респавн…") end
		end)
		if not ok then
			warn("[BabftREZ] AutoFarm: " .. tostring(err))
			setStatus("Ошибка, перезапуск…")
			task.wait(1)
		end
	end
end

local function setAutoFarm(v)
	cfg.AutoFarm = v
	farmId += 1
	if v then
		session.gained, session.last = 0, readGold()
		session.startT, session.running = os.clock(), true
		setStatus("Запуск…")
		if not refreshPaths() then notify("Ты не в BABFT или игра изменилась", C.red) end
		task.spawn(farmLoop, farmId)
	else
		if session.running then session.running, session.endT = false, os.clock() end
		setStatus("Выключен")
	end
	setStats(statsText())
end
cleanups[#cleanups + 1] = function()
	cfg.AutoFarm = false
	farmId += 1
	session.running = false
end

---------------------------------------------------------------- QUESTS
local function GetZone() return workspace[player.TeamColor.Name .. "Zone"] end
local function GetQuest() return GetZone():WaitForChild("Quest") end

local function Place(Name, Pos)
	local BTool = player.Backpack:FindFirstChild("BuildingTool") or player.Character:FindFirstChild("BuildingTool")
	if not BTool then return end
	if BTool.Parent ~= player.Character then BTool.Parent = player.Character end
	task.spawn(function()
		BTool.RF:InvokeServer(Name, player.Data[Name].Value, nil, nil, false, Pos, false)
	end)
end

local Quests = {
	function()
		local Quest = GetQuest()
		Quest:WaitForChild("Cloud"):WaitForChild("Part1").CFrame = player.Character:GetPivot()
	end,
	function()
		local Quest = GetQuest()
		local Target = Quest:WaitForChild("Target")
		local Done, stop = false, os.clock() + 15
		repeat
			for _, Part in Target:GetChildren() do
				if Part.Name == "Part" and Part:FindFirstChildOfClass("Script") then
					Done = true
					Part.CFrame = player.Character:GetPivot()
					break
				end
			end
			task.wait()
		until Done or os.clock() > stop
	end,
	function()
		local Quest = GetQuest()
		local Ramp = Quest:WaitForChild("Ramp")
		local Done, stop = false, os.clock() + 15
		repeat
			for _, Part in Ramp:GetChildren() do
				if Part.Name == "Part" and Part:FindFirstChildOfClass("TouchTransmitter") then
					Done = true
					Part.CFrame = player.Character:GetPivot()
					break
				end
			end
			task.wait()
		until Done or os.clock() > stop
	end,
	function()
		local Quest = GetQuest()
		local Zone = GetZone()
		local stop = os.clock() + 30
		repeat
			task.wait()
			if not Quest then break end
			local Butter = Quest:FindFirstChild("Butter")
			if not Butter then continue end
			local Part = Butter:FindFirstChild("PPart")
			if not Part then continue end
			local Click = Part:FindFirstChildOfClass("ClickDetector")
			if not Click then continue end
			fireclickdetector(Click)
		until not Zone:FindFirstChild("Quest") or os.clock() > stop
	end,
	function() end,
	function()
		local Zone = GetZone()
		local Quest = GetQuest()
		local MBox = Quest:WaitForChild("MBox")
		if not MBox then return end
		local PPart = MBox:WaitForChild("PPart")
		if not PPart then return end
		Place("Seat", PPart.CFrame * CFrame.new(2, 0, 0))
		local Finished, stop = false, os.clock() + 25
		blocksFolder[player.Name].ChildAdded:Once(function(SeatModel)
			local Char = player.Character
			local Hum = Char.Humanoid
			SeatModel:WaitForChild("Seat"):Sit(Hum)
			repeat task.wait() until Hum.Sit or os.clock() > stop
			Zone.VoteLaunchRE:FireServer()
			task.wait(.5)
			Char:PivotTo(ChestTrigger.CFrame * CFrame.new(0, 0, 0))
			task.wait(5)
			Finished = true
		end)
		repeat task.wait() until Finished or os.clock() > stop
	end,
	function() end,
	function() end,
	function()
		local Collect = Stages.CaveStage1.DarknessPart
		local StageData = OtherData.Stage0
		local Char = player.Character
		if not Char then return end
		local Hum = Char:FindFirstChildOfClass("Humanoid")
		if not Hum then return end
		local stop = os.clock() + 15
		repeat
			task.wait()
			if not Char then continue end
			Char:PivotTo(Collect.CFrame * CFrame.new(0, -60, -10))
			zeroVelocity(Char)
		until StageData.Value ~= "" or not Char or not Hum or Hum.Health <= 0 or os.clock() > stop
		player.Character:PivotTo(ChestTrigger.CFrame)
	end,
}

local Questing = false
local function completeQuests()
	local Zone = GetZone()
	if Zone:FindFirstChild("Quest") then
		StartQuest:FireServer(0)
		local stop = os.clock() + 30
		repeat task.wait() until not Zone:FindFirstChild("Quest") or os.clock() > stop
		task.wait(1)
	end
	for Num, Callback in ipairs(Quests) do
		if Num == 7 then Num = 8 end
		if OtherData:FindFirstChild("Q" .. Num) or Num == 5 or Num == 8 then continue end
		StartQuest:FireServer(Num)
		Callback()
		local Z = GetZone()
		local stop = os.clock() + 30
		repeat task.wait() until not Z:FindFirstChild("Quest") or os.clock() > stop
		task.wait(1)
	end
end

---------------------------------------------------------------- BUILDING: копирование баз
local usedList = {}
local ignoreAnchored = Settings.IgnoreAnchored
local clipboard, selectedBase = nil, nil
local pastePercent = 0
local pasting = false

local function getBlockID(name)
	return blockData:FindFirstChild(name) and blockData:FindFirstChild(name).Value or 9
end

local function setTransparency(transparencyWanted, block)
	if not block then return end
	if block.PPart.Transparency == transparencyWanted then return end
	local calls = transparencyWanted / 0.25
	local tool = character:FindFirstChild("PropertiesTool") or player.Backpack:FindFirstChild("PropertiesTool")
	if not tool then return end
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	local args = { "Transparency", { block } }
	task.spawn(function()
		for i = 1, calls do tool.SetPropertieRF:InvokeServer(unpack(args)) end
	end)
end

local function rescaleBlock(block, newPos, newSize)
	if not block then return end
	local tool = character:FindFirstChild("ScalingTool") or player.Backpack:FindFirstChild("ScalingTool")
	if not tool then return end
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	task.spawn(function() tool.RF:InvokeServer(block, newSize, newPos) end)
end

local function getPlayerZone(p)
	local teamColor = p.TeamColor
	for _, v in pairs(workspace:GetChildren()) do
		if v:FindFirstChild("TeamColor") and v.TeamColor.Value == teamColor then return v end
	end
end

local function placeBlock(name, pos, relativeTo, Anchored)
	local tool = character:FindFirstChild("BuildingTool") or player.Backpack:FindFirstChild("BuildingTool")
	if not tool then return end
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	if not relativeTo then relativeTo = getPlayerZone(player) end
	local args = { name, getBlockID(name), relativeTo,
		relativeTo and relativeTo.CFrame:ToObjectSpace(pos) or CFrame.new(),
		ignoreAnchored and true or Anchored, pos, false }
	task.spawn(function() tool.RF:InvokeServer(unpack(args)) end)
end

local function paintBlock(block, color)
	if not block or not block:FindFirstChild("PPart") then return end
	if block.PPart.Color == color then return end
	local tool = character:FindFirstChild("PaintingTool") or player.Backpack:FindFirstChild("PaintingTool")
	if not tool then return end
	if tool.Parent ~= character then humanoid:EquipTool(tool) task.wait() end
	task.spawn(function() tool.RF:InvokeServer({ { block, color } }) end)
end

local function getJoint(model)
	for _, v in pairs(model.PPart:GetChildren()) do
		if v:IsA("Snap") or v:IsA("Weld") then
			if v.Part1 and not (v.Part1.Parent == model) then return v.Part1 end
		end
	end
	return getPlayerZone(player)
end

local function getNewBlockPos(hisBase, block, myBase)
	if not block or not block:FindFirstChild("PPart") then return CFrame.new() end
	if not hisBase or not myBase then return block.PPart.CFrame end
	return myBase.CFrame * hisBase.CFrame:ToObjectSpace(block.PPart.CFrame)
end

local function copyBuild(blocks)
	usedList = {} -- сброс счётчика блоков перед каждым копированием
	local t = {}
	local myBase = getPlayerZone(player)
	local hisBase = getPlayerZone(Players:FindFirstChild(blocks.Name))
	for _, block in ipairs(blocks:GetChildren()) do
		if block:FindFirstChild("PPart") then
			if (usedList[block.Name] or 0) < getBlockID(block.Name) then -- не больше, чем блоков в инвентаре
				local relative = getJoint(block)
				relative = relative == hisBase and myBase or relative
				usedList[block.Name] = (usedList[block.Name] or 0) + 1
				table.insert(t, {
					Name = block.Name,
					Pos = getNewBlockPos(hisBase, block, myBase),
					Relative = getPlayerZone(player),
					Transparency = block.PPart.Transparency,
					Anchored = block.PPart.Anchored,
					Size = block.PPart.Size,
					Color = block.PPart.Color,
				})
			end
		end
	end
	return t
end

local function getBlock(expected, createdList)
	local best, bestDist = nil, math.huge
	for _, b in ipairs(createdList) do
		if b and b:FindFirstChild("PPart") and b.Name == expected.Name then
			local dist = (b.PPart.Position - expected.Pos.Position).Magnitude
			if dist < bestDist then bestDist = dist; best = b end
		end
	end
	return best
end

local function getPlayerBase()
	for _, child in pairs(blocksFolder:GetChildren()) do
		if child.Name == player.Name then return child end
	end
end

local function pasteBuild(t, folder)
	pastePercent = 0
	local c
	local tCount = math.max(#t, 1)
	local lastPlaced = tick()
	local created = {} -- красим только новые блоки, старые постройки не трогаем
	c = folder.ChildAdded:Connect(function(m) lastPlaced = tick() created[#created + 1] = m end)
	for i, v in ipairs(t) do
		placeBlock(v.Name, v.Pos, v.Relative, v.Anchored)
		pastePercent += 50 / tCount
		if i % 20 == 0 then task.wait(0.05) end
	end
	repeat task.wait(0.1) until tick() - lastPlaced > 5
	local playerBaseList = created
	for i, v in ipairs(t) do
		local b = getBlock(v, playerBaseList)
		if b then table.remove(playerBaseList, table.find(playerBaseList, b)) end
		rescaleBlock(b, v.Pos, v.Size)
		paintBlock(b, v.Color)
		setTransparency(v.Transparency, b)
		if i % 20 == 0 then task.wait(0.05) end
		pastePercent += 50 / tCount
	end
	c:Disconnect()
	pastePercent = 0
end

local function playerOptions()
	local out = {}
	for _, p in ipairs(Players:GetPlayers()) do
		out[#out + 1] = { label = p.DisplayName .. "  (@" .. p.Name .. ")", value = p.Name }
	end
	return out
end

---------------------------------------------------------------- Персонаж и Anti-AFK
track(player.CharacterAdded:Connect(function(c)
	c:WaitForChild("Humanoid")
	c:WaitForChild("HumanoidRootPart")
	bindChar(c)
end))

-- Anti-AFK всегда включён: фарм не кикает за бездействие
track(player.Idled:Connect(function()
	VirtualUser:CaptureController()
	VirtualUser:ClickButton2(Vector2.new())
end))

---------------------------------------------------------------- Вкладки
-- Auto Farm
local farmPage = Tab("Auto Farm")
Section(farmPage, "АВТОФАРМ ЗОЛОТА")
setStatus = Status(farmPage, "Выключен")
setStats = Status(farmPage, statsText())
Toggle(farmPage, "Auto Farm", "Проходит этапы и забирает золото", false, setAutoFarm)
Toggle(farmPage, "Claim Chest", "Забирать сундук в конце", Settings.ClaimChest, function(v) cfg.ClaimChest, Settings.ClaimChest = v, v saveSettings() end)
task.spawn(function()
	while gui.Parent do
		if session.running then
			local g = readGold()
			if g then
				if session.last and g > session.last then session.gained += g - session.last end
				session.last = g
			end
		end
		pcall(setStats, statsText())
		task.wait(0.25)
	end
end)

-- Quests
local questPage = Tab("Quests")
Section(questPage, "КВЕСТЫ")
Button(questPage, "Complete Quests", "Выполняет все доступные квесты", "Start", function(b)
	if Questing then return end
	if not needGame() then return end
	Questing = true
	b.Text = "Running…"
	task.spawn(function()
		local ok = pcall(completeQuests)
		Questing = false
		b.Text = "Start"
		notify(ok and "Квесты выполнены" or "Ошибка при выполнении квестов", ok and C.green or C.red)
	end)
end)

-- Building
local buildPage = Tab("Auto Build")
Section(buildPage, "AUTO BUILD — КОПИРОВАНИЕ БАЗ")
Dropdown(buildPage, "Выбрать игрока", playerOptions, function(name)
	selectedBase = nil
	refreshPaths()
	if blocksFolder then
		for _, folder in ipairs(blocksFolder:GetChildren()) do
			if folder.Name == name then selectedBase = folder end
		end
	end
	if not selectedBase then notify("У игрока нет базы", C.gold) end
end)
Button(buildPage, "Copy Base", "Скопировать базу выбранного игрока", "Copy", function()
	if not needGame() then return end
	if not selectedBase then notify("Сначала выбери игрока", C.gold) return end
	if not Players:FindFirstChild(selectedBase.Name) then notify("Этот игрок уже вышел", C.gold) return end
	local ok, res = pcall(copyBuild, selectedBase)
	if ok then
		clipboard = res
		notify("Скопировано блоков: " .. #res, C.green)
	else
		notify("Ошибка копирования", C.red)
	end
end)
Button(buildPage, "Paste Base", "Построить скопированную базу у себя", "Paste", function()
	if not needGame() then return end
	if not clipboard then notify("Сначала скопируй базу", C.gold) return end
	if pasting then notify("Уже строится…", C.gold) return end
	pasting = true
	task.spawn(function()
		local ok = pcall(function() pasteBuild(clipboard, getPlayerBase()) end)
		pasting = false
		pastePercent = 0
		notify(ok and "База построена" or "Ошибка постройки", ok and C.green or C.red)
	end)
end)
local setProgress = Progress(buildPage, "Auto Build Progress")
task.spawn(function()
	while gui.Parent do
		setProgress(pastePercent)
		task.wait(0.2)
	end
end)
Section(buildPage, "AUTO BUILD SETTINGS")
Button(buildPage, "Place Wood Block", "Поставить деревянный блок под собой", "Place", function()
	if not needGame() then return end
	if HRP then pcall(placeBlock, "WoodBlock", HRP.CFrame, nil, true) end
end)
local rescaleClick = Settings.RescaleClick
Toggle(buildPage, "Rescale Block (click)", "Клик по блоку — размер 4×4×4", rescaleClick, function(v) rescaleClick, Settings.RescaleClick = v, v saveSettings() end)
do
	local mouse = player:GetMouse()
	track(mouse.Button1Down:Connect(function()
		if rescaleClick and mouse.Target then
			pcall(rescaleBlock, mouse.Target.Parent, mouse.Target.CFrame, Vector3.new(4, 4, 4))
		end
	end))
end
Toggle(buildPage, "Ignore Anchored State", "Не учитывать закрепление блоков", ignoreAnchored, function(v) ignoreAnchored, Settings.IgnoreAnchored = v, v saveSettings() end)

---------------------------------------------------------------- Player (общий модуль из REZUI)
cleanups[#cleanups + 1] = U.movement(Tab("Player"), { state = Settings }).stop

selectTab("Auto Farm")

---------------------------------------------------------------- Закрытие
local function unloadAll()
	for _, f in ipairs(cleanups) do pcall(f) end
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
genv0["BabftREZ_Unload"] = unloadAll
closeBtn.MouseButton1Click:Connect(function()
	genv0["BabftREZ_Unload"] = nil
	for _, f in ipairs(cleanups) do pcall(f) end
	ui.playClose(function()
		for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
		pcall(function() gui:Destroy() end)
	end)
end)
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
