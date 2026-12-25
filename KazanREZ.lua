-- KazanREZ v1.0 — Казанский Феномен: Auto (авто-фарм 30 новогодних шариков с возвратом на старт) и Player.
-- Запускать в исполнителе (Delta и др.) внутри игры. Телефон + ПК.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
local pg = player:WaitForChild("PlayerGui")

local genv = (getgenv and getgenv()) or _G
if typeof(genv.KazanREZ_Unload) == "function" then pcall(genv.KazanREZ_Unload) end
genv.KazanREZ_Unload = nil

---------------------------------------------------------------- Настройки
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/HubREZ/main/"
local VERSION = "2.0"
local Settings = {
	-- Auto
	AutoFarm = false, FarmTarget = 30,
	-- Player
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80,
}

-- ESP, дальность и слайдеры запоминаются между запусками (остальные переключатели — нет)
local SETTINGS_FILE = "KazanREZ_settings.json"
local SAVE_KEYS = { "FarmTarget", "SpeedValue", "JumpValue", "FlySpeed", "GravityValue" }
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
local saveQueued = false
local function saveSettings()
	if saveQueued then return end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		pcall(function()
			if not writefile then return end
			local d = {}
			for _, k in ipairs(SAVE_KEYS) do d[k] = Settings[k] end
			writefile(SETTINGS_FILE, HttpService:JSONEncode(d))
		end)
	end)
end

---------------------------------------------------------------- Помощники
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local alive = true

local UI_CFG = {
	name = "Kazan", subtitle = "Казанский Феномен", guiName = "KazanREZ",
	acc = Color3.fromRGB(59, 130, 246), acc2 = Color3.fromRGB(147, 197, 253),
	icon = "gameimages/kazan.png", bubbleText = "99", displayOrder = 999, winW = 580, winH = 400,
}
---------------------------------------------------------------- Интерфейс: общий файл REZUI.lua из репозитория
local U
do
	local cache = "HubREZ_ui.lua"
	local ok, src = pcall(function() return game:HttpGet(GITHUB_RAW .. "REZUI.lua?t=" .. os.time()) end)
	if ok and src:find("REZUI-OK", 1, true) then pcall(writefile, cache, src)
	else ok, src = pcall(readfile, cache) end
	assert(ok and src, "[HubREZ] не найден REZUI.lua: загрузи его в репозиторий рядом со скриптами")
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

---------------------------------------------------------------- Список шариков: один обход карты, дальше только события
local balls
local function ballList()
	if not balls then
		balls = {}
		local function add(o)
			if o:IsA("BasePart") and string.find(string.lower(o.Name), "ball", 1, true) then balls[o] = true end
		end
		for _, o in ipairs(workspace:GetDescendants()) do add(o) end
		track(workspace.DescendantAdded:Connect(add))
		track(workspace.DescendantRemoving:Connect(function(o) balls[o] = nil end))
	end
	return balls
end

---------------------------------------------------------------- Движок: авто-фарм шариков
local farmStatus, farmCounter, farmToggle = function() end, function() end, function() end
local runId, busy = 0, false
local startFarm, stopFarm
do
	local COUNTDOWN, DELAY_BETWEEN, HOLD_TIME, CHECK_WINDOW, ATTEMPTS = 3, 0.35, 0.15, 0.4, 3
	local MOVE_LIMIT, WAIT_NOTICE, BAD_RETRY, LOAD_TIMEOUT = 8, 15, 60, 10
	local PATROL = true
	local EXCLUDE = { "balloon" }
	local OFFSETS = { Vector3.new(0, 3, 0), Vector3.new(0, 0, 0), Vector3.new(0, 1, 0) }
	local done, bad, spots, fails = {}, {}, {}, {}

	local function getRoot()
		local _, hum, hrp = getChar()
		if not hum or hum.Health <= 0 then return nil end
		return hrp
	end
	local function paused()
		local ok, v = pcall(function() return player.GameplayPaused end)
		return ok and v
	end
	local function waitLoaded()
		local t = os.clock()
		task.wait()
		while paused() and os.clock() - t < LOAD_TIMEOUT do
			farmStatus("Жду подгрузку карты...")
			task.wait(0.2)
		end
		return not paused()
	end
	local function tp(cf)
		local ch, hum, root = getChar()
		if not ch or not hum or hum.Health <= 0 or not root then return false end
		local ok = pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			ch:PivotTo(cf)
			root.CFrame = cf
		end)
		if not ok then return false end
		-- Дать физике один кадр применить перемещение; не считать pcall подтверждением телепорта.
		RunService.Heartbeat:Wait()
		return root.Parent ~= nil and (root.Position - cf.Position).Magnitude < 12
	end

	-- Обрабатываем все BasePart с именем Ball: без фильтра по ёлке,
	-- TouchTransmitter или наличию Prompt/ClickDetector.
	local function isBall(obj)
		if not obj:IsA("BasePart") then return false end
		local name = string.lower(obj.Name)
		if not name:find("ball", 1, true) then return false end
		for _, word in ipairs(EXCLUDE) do
			if name:find(word, 1, true) then return false end
		end
		local model = obj:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then return false end
		return true
	end
	local function isActive(ball) return ball:IsDescendantOf(workspace) and ball.Transparency < 1 end
	local function remember(pos)
		for _, p in ipairs(spots) do
			if (p - pos).Magnitude < 6 then return end
		end
		table.insert(spots, pos)
	end
	local function findBall()
		local root = getRoot()
		if not root then return nil end
		local best, bestDist = nil, math.huge
		for obj in pairs(ballList()) do
			pcall(function()
				if not isBall(obj) then return end
				local active = isActive(obj)
				local rec = done[obj]
				if rec then
					if not active then
						rec.hidden = true
					elseif rec.hidden or (obj.Position - rec.pos).Magnitude > MOVE_LIMIT then
						done[obj], rec = nil, nil
					end
				end
				if not active or rec then return end
				remember(obj.Position)
				if bad[obj] and os.clock() < bad[obj] then return end
				local dist = (obj.Position - root.Position).Magnitude
				if dist < bestDist then best, bestDist = obj, dist end
			end)
		end
		return best
	end
	local function wasTaken(ball, before)
		local root = getRoot()
		if not root or paused() or (root.Position - before.pos).Magnitude > 30 then return false end
		local ok, result = pcall(function()
			return not ball:IsDescendantOf(workspace) or ball.Transparency >= 1
				or (before.collide and not ball.CanCollide) or (ball.Position - before.pos).Magnitude > MOVE_LIMIT
		end)
		return ok and result
	end
	local function touch(ball)
		local root = getRoot()
		if not root then return end
		if firetouchinterest then
			pcall(function()
				firetouchinterest(root, ball, 0)
				task.wait()
				firetouchinterest(root, ball, 1)
			end)
		end
		if fireproximityprompt then
			local prompt = ball:FindFirstChildWhichIsA("ProximityPrompt", true)
			if prompt then pcall(fireproximityprompt, prompt) end
		end
	end
	local function collect(ball, running)
		if not isActive(ball) then return false end
		local before = { pos = ball.Position, collide = ball.CanCollide }
		for attempt = 1, ATTEMPTS do
			if not running() then return false end
			if attempt > 1 and wasTaken(ball, before) then return true, before end
			if not tp(CFrame.new(before.pos + OFFSETS[attempt])) then
				task.wait(0.15)
				if not tp(CFrame.new(before.pos + OFFSETS[attempt])) then
					continue
				end
			end
			if waitLoaded() then
				touch(ball)
				task.wait(HOLD_TIME)
				local t = os.clock()
				repeat
					if wasTaken(ball, before) then return true, before end
					task.wait(0.05)
				until os.clock() - t >= CHECK_WINDOW
			end
		end
		return false
	end

	local function run(id)
		local function running() return alive and id == runId end
		local target = P.FarmTarget
		for i = COUNTDOWN, 1, -1 do
			if not running() then return end
			farmStatus("Старт через " .. i .. "...")
			task.wait(1)
		end
		while running() and not getRoot() do
			farmStatus("Жду персонажа...")
			task.wait(0.5)
		end
		if not running() then return end
		local startCF = getRoot().CFrame
		done, bad, spots, fails = {}, {}, {}, {}
		local collected, idleSince, lastPatrol, spot = 0, nil, 0, 0
		farmCounter("Собрано: 0 / " .. target)
		while running() and collected < target do
			local ball = findBall()
			if ball then
				idleSince = nil
				farmStatus("Собирание шариков...")
				local ok, before = collect(ball, running)
				if ok then
					collected += 1
					farmCounter("Собрано: " .. collected .. " / " .. target)
					if not isActive(ball) or (ball.Position - before.pos).Magnitude <= MOVE_LIMIT then
						done[ball] = { pos = ball.Position, hidden = not isActive(ball) }
					end
				elseif running() and getRoot() and isActive(ball) then
					fails[ball] = (fails[ball] or 0) + 1
					bad[ball] = fails[ball] >= 2 and math.huge or os.clock() + BAD_RETRY
				end
				task.wait(DELAY_BETWEEN)
			else
				idleSince = idleSince or os.clock()
				local idle = math.floor(os.clock() - idleSince)
				farmStatus((idle < WAIT_NOTICE and "Жду шарики... " or "Жду новые шарики... ") .. idle .. "с")
				if PATROL and #spots > 0 and idle >= 3 and os.clock() - lastPatrol > 4 then
					spot = spot % #spots + 1
					lastPatrol = os.clock()
					if tp(CFrame.new(spots[spot] + Vector3.new(0, 3, 0))) then waitLoaded() end
				end
				task.wait(0.5)
			end
		end
		-- возврат на место запуска: и после победы, и после остановки
		farmStatus("Возврат на старт...")
		while alive and not getRoot() do task.wait(0.5) end
		tp(startCF)
		waitLoaded()
		if collected >= target then
			farmStatus("Готово! Неси шарики Деду Морозу к ёлке")
			notify("Неси их к Деду Морозу у ёлки", C.green, "Шарики собраны")
		else
			farmStatus("Остановлено: " .. collected .. " / " .. target)
		end
	end

	startFarm = function()
		if busy then
			task.spawn(function()
				repeat task.wait(0.1) until not busy or not alive
				if alive and P.AutoFarm then startFarm() end
			end)
			return
		end
		busy = true
		runId += 1
		local id = runId
		task.spawn(function()
			local ok, err = pcall(run, id)
			if not ok then farmStatus("Ошибка, смотри консоль") warn("[KazanREZ]", err) end
			busy = false
			if id == runId and alive then P.AutoFarm = false farmToggle(false) end
		end)
	end
	stopFarm = function() runId += 1 end
end

---------------------------------------------------------------- Страницы
local autoPage = newPage("Auto")
local playerPage = newPage("Player")
newTab("Auto", "Auto", "A")
newTab("Player", "Player", "◆")

section(autoPage, "НОВОГОДНИЕ ШАРИКИ")
do
	local _, setter = newToggle(autoPage, "Авто-фарм шариков", "Соберёт шарики и вернёт на место запуска", "AutoFarm", function(on)
		if on then startFarm() else stopFarm() end
	end)
	farmToggle = setter
end
newSlider(autoPage, "Сколько собрать", "FarmTarget", 1, 60, "", 1)
farmStatus = Status(autoPage, "Готов")
farmCounter = Status(autoPage, "Собрано: 0 / " .. P.FarmTarget)

local mv = U.movement(playerPage, { state = Settings })

selectTab("Auto")

local function unload()
	alive = false
	if genv.KazanREZ_Unload == unload then genv.KazanREZ_Unload = nil end
	pcall(mv.stop)
	P.AutoFarm = false
	stopFarm()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
closeBtn.MouseButton1Click:Connect(function() ui.playClose(unload) end)
genv.KazanREZ_Unload = unload

track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
