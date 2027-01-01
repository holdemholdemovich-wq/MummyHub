-- One Armed Drivers v1.0 — ESP, машины без столкновений, авто-перезапуск.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
local genv = (getgenv and getgenv()) or _G
if typeof(genv.OneArmedREZ_Unload) == "function" then pcall(genv.OneArmedREZ_Unload) end

local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local Settings = { AutoDrive = false, DriveSpeed = 45, Lane = 10, SteerPower = 5, CarESP = false, StationESP = false, ItemESP = false, Ghost = false, Grip = false, Retry = false, SkipShop = false, FuelWarn = false,
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60, Noclip = false, InfJump = false, Gravity = false, GravityValue = 80 }

local SETTINGS_FILE = "OneArmedREZ_settings.json"
pcall(function()
	if isfile and isfile(SETTINGS_FILE) then
		for k, v in pairs(HttpService:JSONDecode(readfile(SETTINGS_FILE))) do
			if typeof(v) == typeof(Settings[k]) then Settings[k] = v end
		end
	end
end)
local saveQueued, snapshot = false, nil
local function saveSettings()
	pcall(function() snapshot = HttpService:JSONEncode(Settings) end)
	if saveQueued then return end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		pcall(function() writefile(SETTINGS_FILE, snapshot) end)
	end)
end

local conns, alive = {}, true
local function track(c) conns[#conns + 1] = c return c end

local U
do
	local cache = "HubREZ_ui.lua"
	local ok, src = pcall(function() return game:HttpGet(GITHUB_RAW .. "MummyUI.lua?t=" .. os.time()) end)
	if ok and src:find("MummyUI-OK", 1, true) then pcall(writefile, cache, src)
	else ok, src = pcall(readfile, cache) end
	assert(ok and src, "[MummyHub] не найден MummyUI.lua")
	U = loadstring(src)()({ player = player, camera = camera, track = track, url = GITHUB_RAW, version = "1.0",
		cfg = { name = "One Armed Drivers", subtitle = "MummyHub", guiName = "OneArmedREZ",
			acc = Color3.fromRGB(59, 130, 246), acc2 = Color3.fromRGB(125, 180, 255),
			icon = "gameimages/onearmed.png", displayOrder = 999, winW = 580, winH = 400 },
		settings = Settings, save = saveSettings })
end

---------------------------------------------------------------- Меню
local P = Settings
local gamePage, lobbyPage, visualPage, playerPage = U.newPage("Game"), U.newPage("Lobby"), U.newPage("Visual"), U.newPage("Player")
for _, n in ipairs({ "Game", "Lobby", "Visual", "Player" }) do U.newTab(n, n) end

U.section(gamePage, "МАШИНА")
local setCar = U.Status(gamePage, "Сядь за руль")
U.newToggle(gamePage, "No Crash", "Трафик проезжает сквозь твою машину", "Ghost")
local gripConns = {}
local function setGrip(on)
	for _, c in ipairs(gripConns) do pcall(function() c:Enable() end) end
	gripConns = {}
	if not on then return end
	local remote = game:GetService("ReplicatedStorage"):FindFirstChild("CarGripLoss", true)
	if remote and getconnections then
		for _, c in ipairs(getconnections(remote.OnClientEvent)) do
			if pcall(function() c:Disable() end) then gripConns[#gripConns + 1] = c end
		end
	end
	if #gripConns == 0 then U.notify("No Grip Loss здесь не работает: нечего отключить") end
end
U.newToggle(gamePage, "No Grip Loss", "Отключает сигнал потери сцепления (проверяется)", "Grip", setGrip)
U.newToggle(gamePage, "Предупреждать о топливе", "Уведомление, когда меньше 25%", "FuelWarn")

local function myCar()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local o = hum and hum.SeatPart
	while o and o:GetAttribute("Fuel") == nil do o = o.Parent end
	return o
end

---------------------------------------------------------------- Auto Drive: ведёт по сегментам дороги, управляя атрибутами машины
local RunService = game:GetService("RunService")
P.AutoDrive = false -- после запуска всегда выключен
local road, roadAt = {}, 0
local function refreshRoad()
	if os.clock() < roadAt then return end
	roadAt = os.clock() + 2
	road = {}
	local map = workspace:FindFirstChild("Map")
	for _, d in ipairs(map and map:GetDescendants() or {}) do
		if d.Name == "RoadCollision" and d:IsA("BasePart") then road[#road + 1] = d end
	end
end

local steerSign = 1 -- уточняется на ходу по тому, куда машина реально поворачивает
local lastLook, driving
local function release(car)
	if not car then return end
	for _, k in ipairs({ "PressGas", "Gas", "Throttle", "PressBrake", "Brake", "Steer" }) do pcall(function() car:SetAttribute(k, 0) end) end
end
local input = { gas = 0, brake = 0, steer = 0 }

-- занята ли полоса машинами трафика впереди
local function blocked(pos, dir, right, offset, range)
	local traffic = workspace:FindFirstChild("Traffic")
	for _, t in ipairs(traffic and traffic:GetChildren() or {}) do
		local rel = t:GetPivot().Position - pos
		local ahead = rel:Dot(dir)
		if ahead > 2 and ahead < range and math.abs(rel:Dot(right) - offset) < 9 and math.abs(rel.Y) < 15 then return true end
	end
	return false
end

local planAt = 0
local function plan(car, base)
	local pos, look = base.Position, (base.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	local speed = (base.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local want = 25 + speed * 0.6
	local best, score
	for _, part in ipairs(road) do
		local rel = (part.Position - pos) * Vector3.new(1, 0, 1)
		local dist = rel.Magnitude
		if dist > 8 and dist < want * 2.5 and rel.Unit:Dot(look) > 0.4 and math.abs(part.Position.Y - pos.Y) < 40 then
			local s = math.abs(dist - want)
			if not score or s < score then best, score = part, s end
		end
	end
	if not best then input.gas, input.brake, input.steer = 0, 1, 0 return "Не вижу дорогу впереди" end

	local dir = (best.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
	if dir:Dot(look) < 0 then dir = -dir end
	local right = dir:Cross(Vector3.yAxis)
	-- своя полоса, если занята — соседние
	local lane, free = P.Lane, nil
	local centre = pos + right * (best.Position - pos):Dot(right) -- где проходит середина дороги относительно меня
	for _, offset in ipairs({ lane, -lane, 0, lane * 2 }) do
		if math.abs(offset) <= 24 and not blocked(centre, dir, right, offset, 30 + speed) then free = offset break end
	end

	local target = best.Position + right * (free or lane)
	local rel = target - pos
	local x, z = rel:Dot(look:Cross(Vector3.yAxis)), rel:Dot(look)
	local err = math.atan2(x, z) -- плюс: цель справа
	input.steer = math.clamp(steerSign * err * P.SteerPower, -6, 6)
	local limit = P.DriveSpeed * math.clamp(1 - math.abs(err), 0.4, 1)
	if not free then limit = 12 end
	input.gas = speed < limit and 1 or 0
	input.brake = speed > limit * 1.25 and 1 or 0
	return free and ("Еду · " .. math.floor(speed) .. " ст/с") or "Впереди занято, торможу"
end

local setDrive = U.Status(gamePage, "Auto Drive выключен")
local function step()
	local car = myCar()
	if not (P.AutoDrive and car and car:GetAttribute("SimOwner") == player.UserId) then
		if driving then release(driving) driving = nil setDrive(P.AutoDrive and "Сядь за руль (ты должен быть водителем)" or "Auto Drive выключен") end
		return
	end
	driving = car
	local base = (car.PrimaryPart or car:FindFirstChild("Collider") or car:FindFirstChildWhichIsA("BasePart", true)).AssemblyRootPart
	if os.clock() >= planAt then
		planAt = os.clock() + 0.08
		refreshRoad()
		-- знак руля: сравниваем фактический поворот с тем, что подавали
		local look = base.CFrame.LookVector
		local wheel = car:GetAttribute("WheelAngle") or 0
		if lastLook and math.abs(input.steer) > 1 and wheel * input.steer > 0 and base.AssemblyLinearVelocity.Magnitude > 10 then
			local turnedRight = lastLook:Cross(look).Y < -0.01
			local turnedLeft = lastLook:Cross(look).Y > 0.01
			if turnedRight or turnedLeft then steerSign = (turnedRight == (input.steer > 0)) and 1 or -1 end
		end
		lastLook = look
		setDrive(plan(car, base))
	end
	car:SetAttribute("Handbrake", 0)
	for _, k in ipairs({ "PressGas", "Gas", "Throttle" }) do car:SetAttribute(k, input.gas) end
	for _, k in ipairs({ "PressBrake", "Brake" }) do car:SetAttribute(k, input.brake) end
	car:SetAttribute("Steer", input.steer)
end
-- игра сама пишет эти значения, поэтому перезаписываем их на каждом этапе кадра
for _, signal in ipairs({ RunService.RenderStepped, RunService.Stepped, RunService.Heartbeat }) do
	track(signal:Connect(function() pcall(step) end))
end

local _, setAutoDrive = U.newToggle(gamePage, "Auto Drive", "Включи D, сними ручник. Клавиша K", "AutoDrive")
U.newSlider(gamePage, "Скорость", "DriveSpeed", 15, 120, "", 5)
U.newSlider(gamePage, "Полоса (минус — левее)", "Lane", -22, 22, "", 1)
U.newSlider(gamePage, "Резкость руля", "SteerPower", 1, 12, "", 1)

U.section(lobbyPage, "МЕЖДУ ЗАЕЗДАМИ")
U.newToggle(lobbyPage, "Auto Retry", "Сам жмёт TRY AGAIN после смерти", "Retry")
U.newToggle(lobbyPage, "Пропуск магазина", "Сам закрывает Pre-Run Shop", "SkipShop")

U.section(visualPage, "ESP")
U.newToggle(visualPage, "Машины", "Трафик сквозь стены", "CarESP")
U.newToggle(visualPage, "Заправки и автоматы", "GasStations, PrizeMachines", "StationESP")
U.newToggle(visualPage, "Предметы", "LooseItems", "ItemESP")
U.selectTab("Game")

---------------------------------------------------------------- Логика
local folder = U.new("Folder", { Name = "OneArmedREZ_ESP" }, U.gui.Parent)
local marks = {} -- [объект] = Highlight
local function esp(container, on, color, used)
	local f = workspace:FindFirstChild(container)
	if not (on and f) then return end
	for _, o in ipairs(f:GetChildren()) do
		if used.n >= 30 then return end -- Roblox показывает не больше 31 подсветки
		used.n += 1
		used[o] = true
		if not marks[o] then
			marks[o] = U.new("Highlight", { Adornee = o, FillColor = color, OutlineColor = color, FillTransparency = 0.75,
				DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, folder)
		end
	end
end

local ghosted = {} -- [деталь] = прежние свойства
local function unghost()
	for p, v in pairs(ghosted) do pcall(function() p.CanCollide, p.CanTouch, p.CanQuery = v[1], v[2], v[3] end) end
	ghosted = {}
end
local function ghost()
	local f = workspace:FindFirstChild("Traffic")
	for _, p in ipairs(f and f:GetDescendants() or {}) do
		if p:IsA("BasePart") and (p.CanCollide or p.CanTouch or p.CanQuery) then
			ghosted[p] = ghosted[p] or { p.CanCollide, p.CanTouch, p.CanQuery }
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		end
	end
end

local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)
local function shown(o)
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		o = o.Parent
	end
	while o and not o:IsA("LayerCollector") do o = o.Parent end
	return o ~= nil and o.Enabled
end
local function press(label)
	local b = label
	while b and not b:IsA("GuiButton") do b = b.Parent end
	b = b or label
	if firesignal and b:IsA("GuiButton") then
		firesignal(b.Activated)
		firesignal(b.MouseButton1Click)
	elseif VIM then
		local c = b.AbsolutePosition + b.AbsoluteSize / 2 + GuiService:GetGuiInset()
		VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
		task.wait(0.05)
		VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
	end
end
local function clickButtons()
	if not (P.Retry or P.SkipShop) then return end
	for _, d in ipairs(player.PlayerGui:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			if P.Retry and d.Text == "TRY AGAIN" and shown(d) then press(d) return end
			if P.SkipShop and d.Text == "X" and shown(d) and d.Parent.Parent:FindFirstChild("Title", true) then
				local title = d.Parent.Parent:FindFirstChild("Title", true)
				if title:IsA("TextLabel") and title.Text == "Pre-Run Shop" then press(d) return end
			end
		end
	end
end

task.spawn(function()
	local warned = false
	while alive do
		pcall(function()
			local used = { n = 0 }
			esp("Traffic", P.CarESP, Color3.fromRGB(244, 63, 94), used)
			esp("GasStations", P.StationESP, Color3.fromRGB(74, 222, 128), used)
			esp("PrizeMachines", P.StationESP, Color3.fromRGB(250, 204, 21), used)
			esp("LooseItems", P.ItemESP, Color3.fromRGB(34, 211, 238), used)
			for o, h in pairs(marks) do
				if not used[o] then h:Destroy() marks[o] = nil end
			end
			if P.Ghost then ghost() elseif next(ghosted) then unghost() end
			local car = myCar()
			if car then
				local fuel = car:GetAttribute("Fuel") or 0
				local cap = car:GetAttribute("FuelCapacity") or 100
				local damage = 0
				for _, w in ipairs({ "FL", "FR", "RL", "RR" }) do damage = math.max(damage, car:GetAttribute("Damage_" .. w) or 0) end
				setCar(string.format("Топливо %d%% · урон колёс %.1f · пробег %s", fuel / cap * 100, damage, tostring(car:GetAttribute("Journey") or "?")))
				if P.FuelWarn and fuel / cap < 0.25 and not warned then U.notify("Мало топлива, пора на заправку") end
				warned = fuel / cap < 0.25
			else
				setCar("Сядь за руль")
			end
			clickButtons()
		end)
		task.wait(0.5)
	end
end)

if P.Grip then task.spawn(setGrip, true) end
local mv = U.movement(playerPage, { state = Settings })

local function unload()
	alive = false
	P.AutoDrive = false
	release(driving)
	pcall(mv.stop)
	pcall(setGrip, false)
	unghost()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	folder:Destroy()
	pcall(function() U.gui:Destroy() end)
	if genv.OneArmedREZ_Unload == unload then genv.OneArmedREZ_Unload = nil end
end
U.closeBtn.MouseButton1Click:Connect(function() U.ui.playClose(unload) end)
genv.OneArmedREZ_Unload = unload
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.K then
		P.AutoDrive = not P.AutoDrive
		setAutoDrive(P.AutoDrive)
		U.notify(P.AutoDrive and "Auto Drive включён" or "Auto Drive выключен")
	end
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then U.setHidden(not U.isHidden()) end
end))
