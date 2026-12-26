-- TowerOfHell v1.0 — Tower of Hell: телепорт к финишу, авто-финиш, защита от кика, без опасных блоков, заморозка ловушек, Player.
-- Запускать в исполнителе (Delta и др.) внутри игры. Телефон + ПК.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
local pg = player:WaitForChild("PlayerGui")

local genv = (getgenv and getgenv()) or _G
if typeof(genv.TowerOfHellREZ_Unload) == "function" then pcall(genv.TowerOfHellREZ_Unload) end
genv.TowerOfHellREZ_Unload = nil

---------------------------------------------------------------- Настройки
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local VERSION = "1.0"
local Settings = {
	-- Tower
	AutoFinish = false, NoKill = false, Safety = false, SafetyDrop = 60,
	FreezeConv = false, FreezeMove = false, MultiJump = 0,
	-- Player
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80,
}

-- значения слайдеров запоминаются между запусками (переключатели — нет)
local SETTINGS_FILE = "TowerOfHellREZ_settings.json"
local SAVE_KEYS = { "NoKill", "Safety", "FreezeConv", "FreezeMove", "Speed", "Jump", "Fly", "Noclip", "InfJump", "Gravity", "SafetyDrop", "MultiJump", "SpeedValue", "JumpValue", "FlySpeed", "GravityValue" }
pcall(function()
	if isfile and isfile(SETTINGS_FILE) then
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		if typeof(d) == "table" then
			for _, k in ipairs(SAVE_KEYS) do
				if d[k] ~= nil and typeof(d[k]) == typeof(Settings[k]) then Settings[k] = d[k] end
			end
		end
	end
end)
local saveQueued, snapshot = false, nil
local function saveSettings()
	-- значения запоминаем сразу: закрытие скрипта выключает функции и не должно попасть в файл
	pcall(function()
		local d = {}
		for _, k in ipairs(SAVE_KEYS) do d[k] = Settings[k] end
		snapshot = HttpService:JSONEncode(d)
	end)
	if saveQueued then return end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		pcall(function() writefile(SETTINGS_FILE, snapshot) end)
	end)
end

---------------------------------------------------------------- Помощники
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local alive = true

local UI_CFG = {
	name = "Tower of Hell", subtitle = "MummyHub", guiName = "TowerOfHellREZ",
	acc = Color3.fromRGB(251, 146, 60), acc2 = Color3.fromRGB(253, 186, 116),
	icon = "gameimages/towerofhell.png", displayOrder = 999, winW = 580, winH = 400,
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

---------------------------------------------------------------- Движок: персонаж
local P = Settings
local weak = { __mode = "k" }
local function getChar()
	local ch = player.Character
	return ch, ch and ch:FindFirstChildOfClass("Humanoid"), ch and ch:FindFirstChild("HumanoidRootPart")
end

---------------------------------------------------------------- Движок: башня (структура по реальной игре)
-- workspace.tower.sections.{start,finish}; финиш — деталь FinishGlow; убивают блоки через клиентский KillScript героя;
-- античит — LocalScript в PlayerScripts с функцией kick.
local function towerFolder() return workspace:FindFirstChild("tower") end
local function finishGlow()
	local tower = towerFolder()
	local sections = tower and tower:FindFirstChild("sections")
	local fin = sections and sections:FindFirstChild("finish")
	return fin and fin:FindFirstChild("FinishGlow")
end
local function startPart()
	local tower = towerFolder()
	local sections = tower and tower:FindFirstChild("sections")
	local st = sections and sections:FindFirstChild("start")
	return st and (st:FindFirstChild("center") or st:FindFirstChildWhichIsA("BasePart", true))
end

-- защита от кика: подменяем kick в античит-скрипте (нужны getsenv/hookfunction — есть не у всех исполнителей)
local function hookAnticheat()
	pcall(function()
		local ls = player:WaitForChild("PlayerScripts"):WaitForChild("LocalScript", 8)
		if not ls then return end
		pcall(function()
			local env = getsenv(ls)
			if typeof(env.kick) == "function" then
				hookfunction(env.kick, function() task.wait(9e9) end)
			end
		end)
		pcall(function()
			for _, c in ipairs(getconnections(ls.Changed)) do
				hookfunction(c.Function, function() task.wait(9e9) end)
			end
		end)
	end)
end
task.spawn(hookAnticheat)

-- состоял ли я уже в списке победителей раунда (nil — не удалось узнать)
local function isWinner()
	local rf = ReplicatedStorage:FindFirstChild("getWinners")
	if not rf then return nil end
	local ok, list = pcall(function() return rf:InvokeServer() end)
	if ok and typeof(list) == "table" then return table.find(list, player) ~= nil end
	return nil
end

local finishing = false
local lastSafe, standTime, safeCd = nil, 0, 0 -- страховка; после телепортов сбрасывается
-- телепорт рядом с финишем и «подталкивание» к нему, пока игра не засчитает победу
local function goFinish()
	local glow = finishGlow()
	if not glow then return false, "Нет башни" end
	for _ = 1, 6 do
		local ch, hum, hrp = getChar()
		if not hrp or not hum or hum.Health <= 0 then return false, "Нет героя" end
		local cf = glow.CFrame
		local side = cf.LookVector:Cross(Vector3.new(0, -1, 0))
		side = side.Magnitude > 0.01 and side.Unit * 3 or Vector3.new(3, 0, 0)
		lastSafe = nil
		ch:PivotTo(cf + side)
		for _ = 1, 30 do
			local d = cf.Position - hrp.Position
			if d.Magnitude > 0.5 then hrp.AssemblyLinearVelocity = d.Unit * 5 end
			RunService.Heartbeat:Wait()
		end
		if isWinner() ~= false then return true end
		task.wait(0.1)
	end
	return false, "Не засчиталось"
end

local function goStart()
	local sp = startPart()
	local ch, _, hrp = getChar()
	if not sp or not hrp then return false end
	lastSafe = nil
	ch:PivotTo(CFrame.new(sp.Position + Vector3.new(0, 4, 0)))
	hrp.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- авто-финиш: каждый раунд доходит до финиша, ждёт новый раунд (когда башня пересоздастся) и повторяет
task.spawn(function()
	while alive do
		if P.AutoFinish and not finishing then
			local glow = finishGlow()
			local _, hum = getChar()
			if glow and hum and hum.Health > 0 then
				finishing = true
				local ok = goFinish()
				finishing = false
				if ok then
					local t0 = os.clock()
					while alive and P.AutoFinish and glow:IsDescendantOf(workspace) and os.clock() - t0 < 900 do task.wait(1) end
					task.wait(2)
				else
					task.wait(3)
				end
			else
				task.wait(1)
			end
		else
			task.wait(0.5)
		end
	end
end)

-- «без опасных блоков»: убивающий код у героя висит на Humanoid.Touched — отключаем его соединения
local function applyNoKill(ch, on)
	ch = ch or player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	if getconnections then
		for _, c in ipairs(getconnections(hum.Touched)) do
			pcall(function() if on then c:Disable() else c:Enable() end end)
		end
	elseif on then
		for _, p in ipairs(ch:GetChildren()) do
			local ti = p:IsA("BasePart") and p:FindFirstChild("TouchInterest")
			if ti then pcall(function() ti:Destroy() end) end
		end
	end
end
track(player.CharacterAdded:Connect(function(ch)
	lastSafe = nil
	if not P.NoKill then return end
	task.spawn(function()
		ch:WaitForChild("KillScript", 5)
		ch:WaitForChild("Humanoid", 5)
		task.wait(0.2)
		if P.NoKill and alive then applyNoKill(ch, true) end
	end)
end))

-- заморозка ловушек (только у тебя на экране): конвейеры и движущиеся блоки
local function freezeConveyors(on)
	pcall(function() player.PlayerScripts.ConveyorTextureScript.Disabled = on end)
	local tower = towerFolder()
	if not tower then return end
	for _, c in ipairs(tower:GetDescendants()) do
		if c:IsA("BasePart") and c:FindFirstChild("CONVEYOR") then
			local fr = c:FindFirstChild("REZ_frozen")
			if on and not fr then
				pcall(function()
					new("Vector3Value", { Name = "REZ_frozen", Value = c.Velocity }, c)
					c.Anchored = true
					c.Velocity = Vector3.zero
				end)
			elseif not on and fr then
				pcall(function() c.Velocity = fr.Value end)
				fr:Destroy()
			end
		end
	end
end
local function freezeMoving(on)
	local tower = towerFolder()
	if not tower then return end
	for _, m in ipairs(tower:GetDescendants()) do
		if m:IsA("BasePart") and not m:FindFirstChild("CONVEYOR") then
			local fr = m:FindFirstChild("REZ_frozen")
			if on and not fr and m.Anchored == false then
				pcall(function()
					new("Folder", { Name = "REZ_frozen" }, m)
					m.Anchored = true
					m.Velocity = Vector3.zero
					m.RotVelocity = Vector3.zero
				end)
			elseif not on and fr and fr:IsA("Folder") then
				pcall(function() m.Anchored = false end)
				fr:Destroy()
			end
		end
	end
end
-- башня пересоздаётся каждый раунд — пока переключатели включены, подхватываем новые блоки
task.spawn(function()
	while alive do
		if P.FreezeConv then pcall(freezeConveyors, true) end
		if P.FreezeMove then pcall(freezeMoving, true) end
		task.wait(2)
	end
end)

-- мульти-прыжок: значение хранится у героя в ExtraJumper.multiJumpCount
local jumpOrig = {} -- прежнее значение, чтобы не потерять купленный мульти-прыжок
task.spawn(function()
	while alive do
		local ch = player.Character
		local ej = ch and ch:FindFirstChild("ExtraJumper")
		local v = ej and ej:FindFirstChild("multiJumpCount")
		if v and P.MultiJump > 0 then
			if jumpOrig[v] == nil then jumpOrig[v] = v.Value end
			if v.Value ~= P.MultiJump then pcall(function() v.Value = P.MultiJump end) end
		elseif v and jumpOrig[v] ~= nil then
			pcall(function() v.Value = jumpOrig[v] end)
			jumpOrig[v] = nil
		end
		task.wait(0.5)
	end
end)

local savedCF = nil

---------------------------------------------------------------- Главный цикл: страховка от падения
track(RunService.Heartbeat:Connect(function(dt)
	local ch, hum, hrp = getChar()
	if not hum or not hrp then return end
	if P.Fly then standTime, lastSafe = 0, nil return end

	-- страховка: запоминаем место, где твёрдо стоял; при сильном падении возвращаем туда
	if P.Safety and not finishing then
		if hum.FloorMaterial ~= Enum.Material.Air and hum.Health > 0 then
			standTime += dt
			if standTime > 0.35 then lastSafe = hrp.Position end
		else
			standTime = 0
		end
		if lastSafe and os.clock() > safeCd and hrp.Position.Y < lastSafe.Y - P.SafetyDrop and hrp.AssemblyLinearVelocity.Y < -30 then
			safeCd = os.clock() + 1.5
			ch:PivotTo(CFrame.new(lastSafe + Vector3.new(0, 3, 0)))
			hrp.AssemblyLinearVelocity = Vector3.zero
		end
	else
		standTime, lastSafe = 0, nil
	end
end))

---------------------------------------------------------------- Страницы
local towerPage = newPage("Tower")
local playerPage = newPage("Player")
newTab("Tower", "Tower")
newTab("Player", "Player")

section(towerPage, "ФИНИШ")
newButton(towerPage, "Телепорт к финишу", "Победа за один тап", "Go", function(b)
	if finishing then return end
	finishing = true
	task.spawn(function()
		local ok, why = goFinish()
		finishing = false
		if not ok then flash(b, why or "Ошибка") end
	end)
end)
newToggle(towerPage, "Авто-финиш", "Каждый раунд сам идёт к финишу", "AutoFinish")
newButton(towerPage, "Телепорт на старт", "Вернуться к началу башни", "Старт", function(b)
	if not goStart() then flash(b, "Нет башни") end
end)

section(towerPage, "ЗАЩИТА")
newToggle(towerPage, "Без опасных блоков", "Красные блоки больше не убивают", "NoKill", function(on)
	task.spawn(function() applyNoKill(nil, on) end)
end)
newToggle(towerPage, "Страховка от падения", "Вернёт, если упадёшь вниз", "Safety")
newSlider(towerPage, "Порог падения", "SafetyDrop", 30, 200, " ст.", 10)

section(towerPage, "БАШНЯ")
newToggle(towerPage, "Заморозить конвейеры", "Ленты стоят на месте", "FreezeConv", function(on)
	task.spawn(function() pcall(freezeConveyors, on) end)
end)
newToggle(towerPage, "Заморозить движущиеся блоки", "Всё подвижное замирает", "FreezeMove", function(on)
	task.spawn(function() pcall(freezeMoving, on) end)
end)
newSlider(towerPage, "Мульти-прыжок", "MultiJump", 0, 5, "", 1)

section(towerPage, "ТОЧКА")
newButton(towerPage, "Сохранить точку", "Запомнить место, где стоишь", "Сохранить", function(b)
	local ch, _, hrp = getChar()
	if not hrp then flash(b, "Нет героя") return end
	savedCF = hrp.CFrame
	flash(b, "Готово")
end)
newButton(towerPage, "Вернуться на точку", "К последнему сохранению", "Вернуться", function(b)
	local ch, _, hrp = getChar()
	if not savedCF then flash(b, "Нет точки") return end
	if not hrp then flash(b, "Нет героя") return end
	lastSafe = nil
	ch:PivotTo(savedCF + Vector3.new(0, 3, 0))
	hrp.AssemblyLinearVelocity = Vector3.zero
end)

if P.NoKill then task.spawn(applyNoKill, nil, true) end

local mv = U.movement(playerPage, { state = Settings })

selectTab("Tower")

local function unload()
	alive = false
	if genv.TowerOfHellREZ_Unload == unload then genv.TowerOfHellREZ_Unload = nil end
	pcall(mv.stop)
	for v, old in pairs(jumpOrig) do pcall(function() v.Value = old end) end
	P.AutoFinish, P.NoKill, P.FreezeConv, P.FreezeMove, P.Safety = false, false, false, false, false
	pcall(applyNoKill, nil, false)
	pcall(freezeConveyors, false)
	pcall(freezeMoving, false)
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
closeBtn.MouseButton1Click:Connect(function() ui.playClose(unload) end)
genv.TowerOfHellREZ_Unload = unload

track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
