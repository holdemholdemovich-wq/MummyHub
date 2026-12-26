-- Kazan v1.0 — Казанский Феномен: Auto (авто-фарм 30 новогодних шариков с возвратом на старт), Combat (аимбот), Render (ESP) и Player.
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
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local VERSION = "1.0"
local Settings = {
	-- Auto
	AutoFarm = false, FarmTarget = 30,
	-- Combat
	Aim = false, AimMode = 2, AimPart = 1, Smooth = 4, Prediction = 0, Sticky = false, ShowFOV = false, FOV = 120,
	AimTeam = false, WallCheck = false, AimDistance = 500, AutoFire = false, BindAim = "", BindFire = "", BindESP = "", BindHold = "MouseButton2",
	-- Render
	ESP = false, ESPBoxes = false, ESPNames = false, ESPHealth = false, ESPDist = false, ESPTeam = false, ESPDistance = 1000,
	Colors = { ESPBoxes = Color3.fromRGB(244, 63, 94) },
	-- Player
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80,
}

-- ESP, дальность и слайдеры запоминаются между запусками (остальные переключатели — нет)
local SETTINGS_FILE = "KazanREZ_settings.json"
local SAVE_KEYS = { "Aim", "AutoFire", "Sticky", "ShowFOV", "AimTeam", "WallCheck", "ESP", "ESPBoxes", "ESPNames", "ESPHealth", "ESPDist", "ESPTeam", "Speed", "Jump", "Fly", "Noclip", "InfJump", "Gravity", "FarmTarget", "SpeedValue", "JumpValue", "FlySpeed", "GravityValue", "AimMode", "AimPart", "Smooth", "Prediction", "FOV",
	"AimDistance", "ESPDistance", "BindAim", "BindFire", "BindESP", "BindHold" }
pcall(function()
	if isfile and isfile(SETTINGS_FILE) then
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		if typeof(d) == "table" then
			local c = d.BoxColor
			if typeof(c) == "table" then Settings.Colors.ESPBoxes = Color3.new(c[1], c[2], c[3]) end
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
		local c = Settings.Colors.ESPBoxes
		d.BoxColor = { c.R, c.G, c.B }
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
	name = "Казанский Феномен", subtitle = "MummyHub", guiName = "KazanREZ",
	acc = Color3.fromRGB(59, 130, 246), acc2 = Color3.fromRGB(147, 197, 253),
	icon = "gameimages/kazan.png", displayOrder = 999, winW = 580, winH = 400,
	colors = Settings.Colors,
	palette = { Color3.fromRGB(244, 63, 94), Color3.fromRGB(34, 211, 238), Color3.fromRGB(74, 222, 128), Color3.fromRGB(250, 204, 21), Color3.new(1, 1, 1) },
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
local combatPage = newPage("Combat")
local renderPage = newPage("Render")
local playerPage = newPage("Player")
newTab("Auto", "Auto", "A")
newTab("Combat", "Combat")
newTab("Render", "Render")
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

---------------------------------------------------------------- Combat (аимбот) и Render (ESP)
local combatStop
do
	local cleanup = {}
	local function on(signal, fn) local c = track(signal:Connect(fn)) cleanup[#cleanup + 1] = function() c:Disconnect() end end

	local old = gui.Parent:FindFirstChild("KazanREZ_Overlay")
	if old then old:Destroy() end
	local overlay = new("ScreenGui", { Name = "KazanREZ_Overlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 997 }, gui.Parent)

	local function frame(parent, props) props.BorderSizePixel = 0 return new("Frame", props, parent) end
	local function alive_(plr)
		local ch = plr.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		if hum and hrp and hum.Health > 0 then return ch, hum, hrp end
	end
	local function mate(plr) return player.Team ~= nil and plr.Team == player.Team end

	---------------------------------------- видимость
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local function visible(from, part, ch)
		local skip = { player.Character }
		for _ = 1, 5 do
			rp.FilterDescendantsInstances = skip
			local hit = workspace:Raycast(from, part.Position - from, rp)
			if not hit or hit.Instance:IsDescendantOf(ch) then return true end
			-- сквозь прозрачное и декор без коллизии смотрим дальше
			if hit.Instance.Transparency < 0.8 and hit.Instance.CanCollide then return false end
			skip[#skip + 1] = hit.Instance
		end
		return false
	end

	---------------------------------------- выбор цели
	local PARTS = { "Голова", "Торс", "Ближайшая" }
	local MODES = { "Всегда", "Удержание" }
	local function partsOf(ch)
		local head = ch:FindFirstChild("Head")
		local torso = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or ch:FindFirstChild("HumanoidRootPart")
		if P.AimPart == 1 then return { head or torso } end
		if P.AimPart == 2 then return { torso or head } end
		local t = {}
		if head then t[#t + 1] = head end
		if torso then t[#t + 1] = torso end
		return t
	end

	-- возвращает часть тела и расстояние от центра экрана, если игрок подходит под фильтры
	local function check(cam, center, plr, radius)
		if plr == player or not plr.Parent or (P.AimTeam and mate(plr)) then return end
		local ch = alive_(plr)
		if not ch or ch:FindFirstChildOfClass("ForceField") then return end
		local best, bd
		for _, part in ipairs(partsOf(ch)) do
			local p = cam:WorldToViewportPoint(part.Position)
			if p.Z > 0 and (part.Position - cam.CFrame.Position).Magnitude <= P.AimDistance then
				local d = (Vector2.new(p.X, p.Y) - center).Magnitude
				if d <= radius and (not bd or d < bd) then best, bd = part, d end
			end
		end
		if best then return best, bd, ch end
	end

	local target -- текущий игрок
	local function findTarget(cam, center)
		if P.Sticky and target then
			local part, d, ch = check(cam, center, target, P.FOV * 1.35)
			if part and (not P.WallCheck or visible(cam.CFrame.Position, part, ch)) then return part, d end
		end
		target = nil
		local list = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			local part, d, ch = check(cam, center, plr, P.FOV)
			if part then list[#list + 1] = { plr = plr, part = part, d = d, ch = ch } end
		end
		table.sort(list, function(a, b) return a.d < b.d end)
		for _, c in ipairs(list) do -- лучи пускаем только пока не найдём видимого
			if not P.WallCheck or visible(cam.CFrame.Position, c.part, c.ch) then
				target = c.plr
				return c.part, c.d
			end
		end
	end

	---------------------------------------- круг FOV, кнопка для телефона
	local circle = frame(overlay, { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false })
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, circle)
	local ring = stroke(circle, Color3.new(1, 1, 1), 1.5, 0.35)

	local mouseHeld, touchHeld = false, false
	local holdBtn
	if UserInputService.TouchEnabled then
		holdBtn = new("TextButton", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -110, 0.45, 0), Size = UDim2.fromOffset(62, 62),
			BackgroundColor3 = C.card, BackgroundTransparency = 0.25, Text = "AIM", TextColor3 = C.txt, Font = Enum.Font.GothamBold, TextSize = 14, Visible = false }, overlay)
		corner(holdBtn, 31)
		stroke(holdBtn, C.acc2, 2, 0.2)
		on(holdBtn.InputBegan, function(i) if isPress(i) then touchHeld = true end end)
		on(holdBtn.InputEnded, function(i) if isPress(i) then touchHeld = false end end)
	end
	---------------------------------------- Auto Fire: настоящий клик ЛКМ, темп задаёт само оружие
	local VIM
	pcall(function() VIM = game:GetService("VirtualInputManager") end)
	local firing -- функция отпускания, пока кнопка «зажата»
	local function release()
		if firing then pcall(firing) firing = nil end
	end
	local function overMenu(pos)
		if not root.Visible or not gui.Enabled then return false end
		local a, z = win.AbsolutePosition, win.AbsoluteSize
		return pos.X >= a.X and pos.X <= a.X + z.X and pos.Y >= a.Y and pos.Y <= a.Y + z.Y
	end
	-- один кадр нажимаем, следующий отпускаем
	local function shoot(center)
		if firing then return release() end
		local touch = UserInputService.TouchEnabled
		if mouse1press and mouse1release and not touch then
			if overMenu(UserInputService:GetMouseLocation()) then return end
			mouse1press()
			firing = mouse1release
		elseif VIM then
			if overMenu(center) then return end
			VIM:SendMouseButtonEvent(center.X, center.Y, 0, true, game, 0)
			firing = function() VIM:SendMouseButtonEvent(center.X, center.Y, 0, false, game, 0) end
		elseif mouse1click then
			mouse1click()
		end
	end

	local AIM_STEP = "KazanREZ_Aim"
	pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)

	RunService:BindToRenderStep(AIM_STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local cam = workspace.CurrentCamera
		if not cam then return end
		local center = cam.ViewportSize / 2
		circle.Visible = P.Aim and P.ShowFOV
		circle.Position = UDim2.fromOffset(center.X, center.Y)
		circle.Size = UDim2.fromOffset(P.FOV * 2, P.FOV * 2)
		if holdBtn then holdBtn.Visible = P.Aim and P.AimMode == 2 end
		local active = P.Aim and alive_(player) and (P.AimMode == 1 or mouseHeld or touchHeld)
		local part
		if active then part = findTarget(cam, center) else target = nil end
		ring.Color = part and C.green or Color3.new(1, 1, 1)
		if not part then release() return end

		local pos = part.Position + part.AssemblyLinearVelocity * (P.Prediction / 1000)
		local goal = CFrame.lookAt(cam.CFrame.Position, pos)
		-- плавность не зависит от FPS
		local alpha = P.Smooth <= 0 and 1 or 1 - math.exp(-dt * 60 / P.Smooth)
		cam.CFrame = cam.CFrame:Lerp(goal, alpha)

		local fire = false
		if P.AutoFire then
			local p = cam:WorldToViewportPoint(pos)
			local size = part.Size.Y * cam.ViewportSize.Y / (2 * math.max(p.Z, 1) * math.tan(math.rad(cam.FieldOfView) / 2))
			local onIt = p.Z > 0 and (Vector2.new(p.X, p.Y) - center).Magnitude <= math.max(size * 0.8, 6)
			-- сквозь стены не стреляем, даже если проверка стен выключена
			fire = onIt and visible(cam.CFrame.Position, part, part.Parent)
		end
		if fire then shoot(center) else release() end
	end)

	---------------------------------------- ESP: позицию на экране считает сам движок, скрипт обновляет данные 10 раз в секунду
	local oldEsp = gui.Parent:FindFirstChild("KazanREZ_ESP")
	if oldEsp then oldEsp:Destroy() end
	local folder = new("Folder", { Name = "KazanREZ_ESP" }, gui.Parent)
	local objs = {}
	local function make(plr)
		local box = new("BillboardGui", { AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false, Size = UDim2.fromScale(4, 5.5), Enabled = false }, folder)
		local edges = {}
		for i, e in ipairs({ { 0, 0, 1, 0, 0, 2 }, { 0, 1, 1, 0, 0, 2 }, { 0, 0, 0, 1, 2, 0 }, { 1, 0, 0, 1, 2, 0 } }) do
			edges[i] = frame(box, { AnchorPoint = Vector2.new(e[1], e[2]), Position = UDim2.fromScale(e[1], e[2]), Size = UDim2.new(e[3], e[5], e[4], e[6]) })
		end
		local bg = frame(box, { Position = UDim2.fromScale(0.06, 0.02), Size = UDim2.new(0, 3, 0.96, 0), BackgroundColor3 = Color3.new(0, 0, 0) })
		local hp = frame(bg, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1) })
		local tag = new("BillboardGui", { AlwaysOnTop = true, LightInfluence = 0, ResetOnSpawn = false, Size = UDim2.fromOffset(180, 28),
			StudsOffsetWorldSpace = Vector3.new(0, 3.6, 0), Enabled = false }, folder)
		local function text(y, size)
			return new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 14),
				Font = Enum.Font.GothamBold, TextSize = size, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.4, Text = "" }, tag)
		end
		local o = { box = box, tag = tag, edges = edges, bg = bg, hp = hp, name = text(0, 13), dist = text(14, 11) }
		objs[plr] = o
		return o
	end
	local function drop(plr)
		local o = objs[plr]
		if o then o.box:Destroy() o.tag:Destroy() objs[plr] = nil end
		if target == plr then target = nil end
	end
	on(Players.PlayerRemoving, drop)

	local function updateEsp(plr, o, cam)
		local _, hum, hrp = alive_(plr)
		local d = hrp and (hrp.Position - cam.CFrame.Position).Magnitude
		local show = P.ESP and d ~= nil and d <= P.ESPDistance and not (P.ESPTeam and mate(plr))
		o.box.Enabled = show and (P.ESPBoxes or P.ESPHealth)
		o.tag.Enabled = show and (P.ESPNames or P.ESPDist)
		if not show then return end
		o.box.Adornee, o.tag.Adornee = hrp, hrp
		for _, e in ipairs(o.edges) do e.Visible, e.BackgroundColor3 = P.ESPBoxes, P.Colors.ESPBoxes end
		o.bg.Visible = P.ESPHealth
		local r = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		o.hp.Size, o.hp.BackgroundColor3 = UDim2.fromScale(1, r), C.red:Lerp(C.green, r)
		o.name.Text = P.ESPNames and plr.DisplayName or ""
		o.dist.Text = P.ESPDist and (math.floor(d) .. " ст.") or ""
	end
	local running = true
	task.spawn(function()
		while running do
			local cam = workspace.CurrentCamera
			if cam then
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr ~= player and (P.ESP or objs[plr]) then pcall(updateEsp, plr, objs[plr] or make(plr), cam) end
				end
			end
			task.wait(0.1)
		end
	end)

	---------------------------------------- меню
	local function choice(page, title, sub, key, list)
		newButton(page, title, sub, list[P[key]] or list[1], function(b)
			P[key] = P[key] % #list + 1
			b.Text = list[P[key]]
			saveSettings()
		end)
	end

	section(combatPage, "АИМБОТ")
	local _, setAim = newToggle(combatPage, "Аимбот", "Наводит камеру на цель", "Aim")
	choice(combatPage, "Активация", "Удержание: бинд или кнопка AIM", "AimMode", MODES)
	choice(combatPage, "Куда целиться", "Часть тела", "AimPart", PARTS)
	newSlider(combatPage, "Плавность (0 = мгновенно)", "Smooth", 0, 20, "", 1)
	newSlider(combatPage, "Упреждение", "Prediction", 0, 300, " мс", 10)
	newToggle(combatPage, "Держать цель", "Не прыгать между игроками", "Sticky")
	section(combatPage, "FOV")
	newToggle(combatPage, "Показывать круг FOV", "Зелёный, когда есть цель", "ShowFOV")
	newSlider(combatPage, "Радиус FOV", "FOV", 30, 500, " px", 5)
	section(combatPage, "ФИЛЬТРЫ")
	newToggle(combatPage, "Team Check", "Не целиться в свою команду", "AimTeam")
	newToggle(combatPage, "Проверка стен", "Только видимые цели", "WallCheck")
	newSlider(combatPage, "Макс. дистанция", "AimDistance", 50, 2000, " ст.", 50)
	section(combatPage, "AUTO FIRE")
	local _, setFire = newToggle(combatPage, "Auto Fire", "Кликает ЛКМ, пока прицел на цели", "AutoFire")

	section(renderPage, "ESP")
	local _, setEsp = newToggle(renderPage, "ESP", "Главный выключатель", "ESP")
	newToggle(renderPage, "Боксы", "Квадрат цвета меняет цвет рамки", "ESPBoxes")
	newToggle(renderPage, "Ники", "Имя над игроком", "ESPNames")
	newToggle(renderPage, "Здоровье", "Полоска слева", "ESPHealth")
	newToggle(renderPage, "Дистанция", "Под игроком", "ESPDist")
	newToggle(renderPage, "Team Check", "Не показывать свою команду", "ESPTeam")
	newSlider(renderPage, "Дальность ESP", "ESPDistance", 100, 3000, " ст.", 50)

	---------------------------------------- бинды
	local waiting -- { key, button }
	local function keyName(k) return P[k] == "" and "Нет" or (P[k]:gsub("MouseButton2", "ПКМ"):gsub("MouseButton3", "СКМ")) end
	local function bindButton(page, title, key)
		newButton(page, title, "Нажми и выбери клавишу · Backspace убирает", keyName(key), function(b)
			if waiting then waiting.button.Text = keyName(waiting.key) end
			waiting = { key = key, button = b }
			b.Text = "Жду…"
		end)
	end
	section(combatPage, "БИНДЫ")
	bindButton(combatPage, "Аимбот вкл/выкл", "BindAim")
	bindButton(combatPage, "Auto Fire вкл/выкл", "BindFire")
	bindButton(combatPage, "Удержание прицела", "BindHold")
	section(renderPage, "БИНДЫ")
	bindButton(renderPage, "ESP вкл/выкл", "BindESP")

	local function inputName(i)
		if i.UserInputType == Enum.UserInputType.Keyboard then return i.KeyCode.Name end
		if i.UserInputType == Enum.UserInputType.MouseButton2 or i.UserInputType == Enum.UserInputType.MouseButton3 then return i.UserInputType.Name end
	end
	on(UserInputService.InputBegan, function(i, gp)
		local n = inputName(i)
		if not n or UserInputService:GetFocusedTextBox() then return end
		if waiting then
			if n == "RightShift" then return end -- занята меню
			P[waiting.key] = (n == "Backspace" or n == "Escape") and "" or n
			waiting.button.Text = keyName(waiting.key)
			waiting = nil
			saveSettings()
			return
		end
		if n == P.BindHold then mouseHeld = true end
		if gp and i.UserInputType == Enum.UserInputType.Keyboard then return end
		for _, t in ipairs({ { "BindAim", "Aim", setAim }, { "BindFire", "AutoFire", setFire }, { "BindESP", "ESP", setEsp } }) do
			if n == P[t[1]] then P[t[2]] = not P[t[2]] t[3](P[t[2]]) end
		end
	end)
	on(UserInputService.InputEnded, function(i) if inputName(i) == P.BindHold then mouseHeld = false end end)

	combatStop = function()
		P.Aim, P.AutoFire, P.ESP = false, false, false
		pcall(function() RunService:UnbindFromRenderStep(AIM_STEP) end)
			for _, f in ipairs(cleanup) do pcall(f) end
		running = false
		release()
		folder:Destroy()
		overlay:Destroy()
	end
end

local mv = U.movement(playerPage, { state = Settings })

selectTab("Auto")

local function unload()
	alive = false
	if genv.KazanREZ_Unload == unload then genv.KazanREZ_Unload = nil end
	pcall(mv.stop)
	pcall(combatStop)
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
