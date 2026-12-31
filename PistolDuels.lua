-- PistolDuels.lua
-- Pistol Duels v1.0 — Combat (аимбот, Auto Fire), Visual (ESP, скелеты, подсветка) и Player.
-- Запускать в исполнителе внутри игры. Телефон + ПК.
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
if typeof(genv.PistolDuelsREZ_Unload) == "function" then pcall(genv.PistolDuelsREZ_Unload) end
genv.PistolDuelsREZ_Unload = nil

---------------------------------------------------------------- Настройки
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local VERSION = "1.0"
local Settings = {
	-- Combat
	Aim = false, AimMode = 2, AimPart = 1, Smooth = 4, Prediction = 0, Sticky = false, ShowFOV = false, FOV = 120,
	TeamCheck = false, WallCheck = false, AimDistance = 500, AutoFire = false, BindAim = "", BindFire = "", BindESP = "", BindHold = "MouseButton2",
	-- Render
	ESP = false, ESPBoxes = false, ESPNames = false, ESPHealth = false, ESPDist = false, ESPDistance = 1000,
	ESPSkeleton = false, ESPChams = false,
	BHop = false, SkinsOn = false, Base_Glock = "", Base_Tec9 = "", Base_Deagle = "", Base_Knife = "default_knife",
	Skin_Glock = "", Skin_Tec9 = "", Skin_Deagle = "", Skin_Knife = "",
	Colors = { ESPBoxes = Color3.fromRGB(244, 63, 94) },
	-- Player
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80,
}

-- ESP, дальность и слайдеры запоминаются между запусками (остальные переключатели — нет)
local SETTINGS_FILE = "PistolDuelsREZ_settings.json"
local SAVE_KEYS = { "Aim", "AutoFire", "Sticky", "ShowFOV", "TeamCheck", "BHop", "SkinsOn", "Base_Glock", "Base_Tec9", "Base_Deagle", "Base_Knife", "Skin_Glock", "Skin_Tec9", "Skin_Deagle", "Skin_Knife", "WallCheck", "ESP", "ESPBoxes", "ESPNames", "ESPHealth", "ESPDist", "ESPSkeleton", "ESPChams", "Speed", "Jump", "Fly", "Noclip", "InfJump", "Gravity", "SpeedValue", "JumpValue", "FlySpeed", "GravityValue", "AimMode", "AimPart", "Smooth", "Prediction", "FOV",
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
	name = "Pistol Duels", subtitle = "MummyHub", guiName = "PistolDuelsREZ",
	acc = Color3.fromRGB(59, 130, 246), acc2 = Color3.fromRGB(147, 197, 253),
	icon = "gameimages/pistolduels.png", displayOrder = 999, winW = 580, winH = 400,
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

---------------------------------------------------------------- Страницы
local combatPage = newPage("Combat")
local renderPage = newPage("Visual")
local movePage = newPage("Movement")
local skinsPage = newPage("Skins")
local playerPage = newPage("Player")
newTab("Combat", "Combat")
newTab("Visual", "Visual")
newTab("Movement", "Movement")
newTab("Skins", "Skins")
newTab("Player", "Player", "◆")

---------------------------------------------------------------- Combat (аимбот) и Visual (ESP)
local combatStop
do
	local cleanup = {}
	local function on(signal, fn) local c = track(signal:Connect(fn)) cleanup[#cleanup + 1] = function() c:Disconnect() end end

	local old = gui.Parent:FindFirstChild("PistolDuelsREZ_Overlay")
	if old then old:Destroy() end
	local overlay = new("ScreenGui", { Name = "PistolDuelsREZ_Overlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 997 }, gui.Parent)

	local function frame(parent, props) props.BorderSizePixel = 0 return new("Frame", props, parent) end
	local function hasBody(ch)
		for _, n in ipairs({ "Head", "UpperTorso", "Torso" }) do
			local part = ch:FindFirstChild(n)
			if part and part.Transparency < 1 then return true end
		end
		for _, d in ipairs(ch:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 1 then return true end
		end
		return false
	end
	-- FIX: мягкая проверка PTCanFight — не теряем цель, если персонаж жив и модель на месте
	local function alive_(plr)
		local ch = plr.Character
		if not (ch and ch:IsDescendantOf(workspace)) then
			ch = workspace:FindFirstChild(plr.Name)
			if not (ch and ch:IsA("Model")) then return end
		end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Head")
		if not hrp or (hum and hum.Health <= 0) then return end
		-- полностью невидимым и не участвующим в бою считаем только выбывшего (нет тела И нет живого Humanoid)
		if plr:GetAttribute("PDCanFight") == false and not hasBody(ch) then
			if not hum or hum.Health <= 0 then return end
		end
		return ch, hum or { Health = 100, MaxHealth = 100 }, hrp
	end
	-- игра помечает игроков атрибутами: PDMode, PDMatch (номер матча), PDTeam (1 или 2)
	-- FIX: nil-терпимое сравнение — пока атрибуты не синхронизировались, не отбрасываем цель
	local function sameMatch(plr)
		local a, b = plr:GetAttribute("PDMatch"), player:GetAttribute("PDMatch")
		if a == nil or b == nil then return true end
		return a == b
	end
	-- FIX: убран кэш hasPeers — он давал ложные «слёты» на 0.5 с при рассинхроне PDMatch
	local function inMatch(plr)
		if player:GetAttribute("PDMode") ~= "Duel" then return true end
		if sameMatch(plr) then return true end
		return plr:GetAttribute("PDMode") == "Duel"
	end
	local function mate(plr)
		local team = player:GetAttribute("PDTeam")
		return team ~= nil and sameMatch(plr) and plr:GetAttribute("PDTeam") == team
	end

	---------------------------------------- видимость
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	-- FIX: добавляем саму цель в skip и увеличиваем число итераций — иначе декор/триггеры дают ложное «не видно»
	local function visible(from, part, ch)
		local skip = {}
		if player.Character then skip[#skip + 1] = player.Character end
		if ch and ch ~= player.Character then skip[#skip + 1] = ch end
		for _ = 1, 10 do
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
		if plr == player or not plr.Parent or not inMatch(plr) or (P.TeamCheck and mate(plr)) then return end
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
	local stickyMiss = 0
	-- FIX: при Sticky даём цели 4 кадра «льготы», не сбрасываем target при кратковременном сбое check()
	local function findTarget(cam, center)
		if P.Sticky and target then
			local part, d, ch = check(cam, center, target, P.FOV * 1.35)
			if part and (not P.WallCheck or visible(cam.CFrame.Position, part, ch)) then
				stickyMiss = 0
				return part, d
			end
			stickyMiss = stickyMiss + 1
			if stickyMiss < 4 then return end -- ждём, цель не теряем
			stickyMiss = 0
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
				stickyMiss = 0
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

	local AIM_STEP = "PistolDuelsREZ_Aim"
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
	local oldEsp = gui.Parent:FindFirstChild("PistolDuelsREZ_ESP")
	if oldEsp then oldEsp:Destroy() end
	local folder = new("Folder", { Name = "PistolDuelsREZ_ESP" }, gui.Parent)
	local objs = {}
	local missCount = {} -- FIX: счётчик «промахов» для гистерезиса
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
		local o = { lines = {}, box = box, tag = tag, edges = edges, bg = bg, hp = hp, name = text(0, 13), dist = text(14, 11), visible = false }
		objs[plr] = o
		return o
	end
	local function clearBody(o)
		if o.cham then o.cham:Destroy() o.cham = nil end
		for _, l in ipairs(o.lines) do l.Visible = false end
	end
	local function updateBody(o, ch)
		if o.cham and o.cham.Adornee ~= ch then o.cham:Destroy() o.cham = nil end
		if P.ESPChams and not o.cham then
			o.cham = new("Highlight", { Adornee = ch, FillTransparency = 0.7, OutlineColor = Color3.new(1, 1, 1),
				DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, folder)
		end
		if o.cham then o.cham.Enabled, o.cham.FillColor = P.ESPChams, P.Colors.ESPBoxes end
	end

	-- пары суставов {часть, высота точки внутри части: 0.5 верх, -0.5 низ}
	local function joint(ch, name, y)
		local part = ch:FindFirstChild(name)
		return part and (part.CFrame * Vector3.new(0, part.Size.Y * y, 0))
	end
	local function bones(ch)
		local list = {}
		local function chain(...)
			local prev
			for _, p in ipairs({ ... }) do
				if prev then list[#list + 1] = { prev, p } end
				prev = p
			end
		end
		if ch:FindFirstChild("UpperTorso") then
			local neck, pelvis = joint(ch, "UpperTorso", 0.4), joint(ch, "LowerTorso", 0)
			chain(joint(ch, "Head", 0), neck, pelvis)
			for _, side in ipairs({ "Left", "Right" }) do
				chain(neck, joint(ch, side .. "UpperArm", 0.3), joint(ch, side .. "LowerArm", 0.4), joint(ch, side .. "Hand", 0))
				chain(pelvis, joint(ch, side .. "UpperLeg", 0.4), joint(ch, side .. "LowerLeg", 0.4), joint(ch, side .. "Foot", 0))
			end
		else
			local neck, pelvis = joint(ch, "Torso", 0.4), joint(ch, "Torso", -0.4)
			chain(joint(ch, "Head", 0), neck, pelvis)
			for _, side in ipairs({ "Left ", "Right " }) do
				chain(neck, joint(ch, side .. "Arm", 0.35), joint(ch, side .. "Arm", -0.45))
				chain(pelvis, joint(ch, side .. "Leg", 0.35), joint(ch, side .. "Leg", -0.45))
			end
		end
		return list
	end
	local function drawSkeleton(o, ch, cam)
		local n = 0
		for _, b in ipairs(bones(ch)) do
			local a, c = cam:WorldToViewportPoint(b[1]), cam:WorldToViewportPoint(b[2])
			if a.Z > 0 and c.Z > 0 then
				n += 1
				local l = o.lines[n]
				if not l then
					l = frame(overlay, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 0 })
					o.lines[n] = l
				end
				local dx, dy = c.X - a.X, c.Y - a.Y
				l.Position = UDim2.fromOffset((a.X + c.X) / 2, (a.Y + c.Y) / 2)
				l.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 1, 2)
				l.Rotation = math.deg(math.atan2(dy, dx))
				l.BackgroundColor3, l.Visible = P.Colors.ESPBoxes, true
			end
		end
		for i = n + 1, #o.lines do o.lines[i].Visible = false end
	end
	local SKEL_STEP = "PistolDuelsREZ_Skeleton"
	pcall(function() RunService:UnbindFromRenderStep(SKEL_STEP) end)
	RunService:BindToRenderStep(SKEL_STEP, Enum.RenderPriority.Camera.Value + 2, function()
		local cam = workspace.CurrentCamera
		for plr, o in pairs(objs) do
			local ch, _, hrp = alive_(plr)
			-- FIX: опираемся на o.visible (гистерезис), а не на покадровые inMatch/alive
			if cam and P.ESP and P.ESPSkeleton and hrp and o.visible then
				drawSkeleton(o, ch, cam)
			else
				for _, l in ipairs(o.lines) do l.Visible = false end
			end
		end
	end)
	local function drop(plr)
		local o = objs[plr]
		if o then clearBody(o) for _, l in ipairs(o.lines) do l:Destroy() end o.box:Destroy() o.tag:Destroy() objs[plr] = nil end
		missCount[plr] = nil
		if target == plr then target = nil end
	end
	on(Players.PlayerRemoving, drop)

	-- FIX (новое): безопасно перевязываем BillboardGui/Highlight на актуальные части.
	-- Игра пересоздаёт HumanoidRootPart/Character при респавне/смене раунда — старый Adornee
	-- становится «мёртвым» и BillboardGui молча перестаёт рисоваться, хотя show остаётся true.
	local function bindAdornee(o, hrp, ch)
		-- сбрасываем старый Adornee, если он указывает на удалённую часть или на другую часть
		if o.box.Adornee ~= hrp then
			o.box.Adornee, o.tag.Adornee = nil, nil
			o.box.Adornee, o.tag.Adornee = hrp, hrp
		end
		-- Highlight: если Adornee указывает на старый Character — пересоздаём
		if ch and o.cham and o.cham.Adornee ~= ch then
			o.cham:Destroy()
			o.cham = nil
		end
	end

	-- FIX (новое): гистерезис 3 тика + перевязка Adornee/Highlight даже во время «льготы».
	-- Раньше при missCount < 3 код делал return до обновления Adornee — и ESP оставался
	-- привязанным к удалённой части, визуально «слетая» после респавна/смены раунда.
	local function updateEsp(plr, o, cam)
		if not P.ESP then
			missCount[plr] = 0
			o.visible = false
			o.box.Enabled, o.tag.Enabled = false, false
			clearBody(o)
			return
		end
		local ch, hum, hrp = alive_(plr)
		local d = hrp and (hrp.Position - cam.CFrame.Position).Magnitude
		local show = inMatch(plr) and d ~= nil and d <= P.ESPDistance and not (P.TeamCheck and mate(plr))

		-- даже если show ложно, но персонаж жив — перевязываем Adornee на актуальный hrp,
		-- чтобы BillboardGui не остался на удалённой части после респавна
		if ch and hrp then
			bindAdornee(o, hrp, ch)
		end

		if show then
			missCount[plr] = 0
			o.visible = true
		else
			missCount[plr] = (missCount[plr] or 0) + 1
			if missCount[plr] < 3 then return end
			o.visible = false
			o.box.Enabled, o.tag.Enabled = false, false
			clearBody(o)
			return
		end
		-- восстановление после гистерезиса: принудительно включаем то, что было погашено
		o.box.Enabled = P.ESPBoxes or P.ESPHealth
		o.tag.Enabled = P.ESPNames or P.ESPDist
		updateBody(o, ch)
		-- Adornee уже перевязан в bindAdornee выше; дублируем на случай, если ch появился только сейчас
		if o.box.Adornee ~= hrp then
			o.box.Adornee, o.tag.Adornee = nil, nil
			o.box.Adornee, o.tag.Adornee = hrp, hrp
		end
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
					if plr ~= player and ((P.ESP and inMatch(plr)) or objs[plr]) then pcall(updateEsp, plr, objs[plr] or make(plr), cam) end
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
	local setTeamE
	local _, setTeamC = newToggle(combatPage, "Team Check", "Общий для аима и ESP", "TeamCheck", function(v) setTeamE(v) end)
	newToggle(combatPage, "Проверка стен", "Только видимые цели", "WallCheck")
	newSlider(combatPage, "Макс. дистанция", "AimDistance", 50, 2000, " ст.", 50)
	section(combatPage, "AUTO FIRE")
	local _, setFire = newToggle(combatPage, "Auto Fire", "Кликает ЛКМ, пока прицел на цели", "AutoFire")

	section(renderPage, "ESP")
	local _, setEsp = newToggle(renderPage, "ESP", "Главный выключатель", "ESP")
	newToggle(renderPage, "Скелет", "Суставы игрока сквозь стены", "ESPSkeleton")
	newToggle(renderPage, "Подсветка", "Силуэт игрока сквозь стены", "ESPChams")
	newToggle(renderPage, "Боксы", "Квадрат цвета меняет цвет рамки", "ESPBoxes")
	newToggle(renderPage, "Ники", "Имя над игроком", "ESPNames")
	newToggle(renderPage, "Здоровье", "Полоска слева", "ESPHealth")
	newToggle(renderPage, "Дистанция", "Под игроком", "ESPDist")
	_, setTeamE = newToggle(renderPage, "Team Check", "Общий для аима и ESP", "TeamCheck", function(v) setTeamC(v) end)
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
		pcall(function() RunService:UnbindFromRenderStep("PistolDuelsREZ_Skeleton") end)
		release()
		folder:Destroy()
		overlay:Destroy()
	end
end

---------------------------------------------------------------- Movement: BunnyHop (пробел = Shift + C + пробел)
local extraStop
do
	local VIM
	pcall(function() VIM = game:GetService("VirtualInputManager") end)
	local busy, alive = false, true -- пока busy, свои же нажатия не считаем новыми

	local function key(down, code) VIM:SendKeyEvent(down, code, false, game) end
	-- пока пробел зажат: держим Shift, жмём C каждый кадр и прыгаем.
	-- сам пробел не имитируем, иначе нельзя понять, отпустил ли ты его
	local function combo()
		busy = true
		local ownShift = false
		pcall(function()
			local minStop = os.clock() + 0.3 -- одиночное нажатие тоже даёт прыжок
			while alive and P.BHop and (UserInputService:IsKeyDown(Enum.KeyCode.Space) or os.clock() < minStop) do
				if not UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
					ownShift = true
					key(true, Enum.KeyCode.LeftShift)
				end
				key(true, Enum.KeyCode.C)
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if hum then hum.Jump = true end
				task.wait()
				key(false, Enum.KeyCode.C)
				task.wait()
			end
		end)
		pcall(key, false, Enum.KeyCode.C)
		if ownShift then pcall(key, false, Enum.KeyCode.LeftShift) end
		busy = false
	end
	local bhopConn = track(UserInputService.InputBegan:Connect(function(input, processed)
		if P.BHop and VIM and not busy and input.KeyCode == Enum.KeyCode.Space and not UserInputService:GetFocusedTextBox() then
			task.spawn(combo)
		end
	end))

	section(movePage, "ПРЫЖКИ")
	newToggle(movePage, "BunnyHop", "Иди и держи пробел: Shift + C за тебя (ПК)", "BHop")

	---------------------------------------- Skins: видны только тебе
	-- код игры не трогаем. Игра берёт модель скина из SkinAssets по имени и по ней же выбирает руки и анимации,
	-- поэтому на место твоего скина временно ставим копию выбранного: бабочка получается с родной анимацией
	local RS = game:GetService("ReplicatedStorage")
	local WEAPONS = { "Glock", "Tec9", "Deagle", "Knife" }
	local ORIG = "__REZorig"
	local swapped = {} -- [оружие] = { base, want, copy, original }

	local function assets() return RS:FindFirstChild("SkinAssets") or RS:FindFirstChild("SkinAssets", true) end
	local function findSkin(folder, id) return folder and (folder:FindFirstChild(id .. ORIG) or folder:FindFirstChild(id)) end

	local function weaponOf(id) -- всё, что не пистолет, считается ножом
		local low = id:lower()
		for _, w in ipairs({ "Glock", "Tec9", "Deagle" }) do
			if low:find(w:lower(), 1, true) then return w end
		end
		return "Knife"
	end
	local DROP = { release = true, glock = true, tec9 = true, deagle = true, knife = true }
	local function title(id)
		local words = {}
		for word in id:gmatch("[^_]+") do
			if not DROP[word:lower()] then words[#words + 1] = word:sub(1, 1):upper() .. word:sub(2) end
		end
		return #words > 0 and table.concat(words, " ") or id
	end

	local function unswap(w)
		local st = swapped[w]
		if not st then return end
		if st.copy then st.copy:Destroy() end
		if st.original and st.original.Parent then st.original.Name = st.base end
		swapped[w] = nil
	end
	-- base — твой настоящий скин, want — выбранный в меню
	local function sync(w)
		local base, want = P["Base_" .. w], P.SkinsOn and P["Skin_" .. w] or ""
		local st = swapped[w]
		if st and (st.base ~= base or st.want ~= want or st.copy.Parent == nil) then unswap(w) end
		if swapped[w] or want == "" or base == "" or want == base then return end
		local folder = assets()
		local source = findSkin(folder, want)
		if not source then return end
		local was = source.Archivable
		source.Archivable = true
		local copy = source:Clone()
		source.Archivable = was
		if not copy then return end
		local original = folder:FindFirstChild(base)
		if original then original.Name = base .. ORIG end
		copy.Name = base
		copy:SetAttribute("REZ", want)
		copy.Parent = folder
		swapped[w] = { base = base, want = want, copy = copy, original = original }
	end

	---------------------------------------- название на экране («G17 | Gingerbread Man»)
	local PREFIX = { G17 = "Glock", GLOCK = "Glock", TEC9 = "Tec9", ["TEC-9"] = "Tec9", DEAGLE = "Deagle",
		KNIFE = "Knife", BUTTERFLY = "Knife", KARAMBIT = "Knife" }
	local labels, nextSearch = {}, 0
	local function parse(text)
		local prefix = text:gsub("<.->", ""):match("^%s*([%w%-]+)%s*|")
		return prefix and PREFIX[prefix:upper()], prefix
	end
	local function updateNames(equipped)
		if P.SkinsOn and os.clock() >= nextSearch then
			nextSearch = os.clock() + 3 -- полный обход интерфейса редко, чтобы не лагало
			for _, d in ipairs(player.PlayerGui:GetDescendants()) do
				if d:IsA("TextLabel") and not labels[d] and parse(d.Text) then labels[d] = {} end
			end
		end
		for label, state in pairs(labels) do
			if not label.Parent then
				labels[label] = nil
			else
				local current = label.Text
				if current ~= state.ours then state.original, state.ours = current, nil end
				local weapon, prefix = parse(state.original)
				local id = P.SkinsOn and weapon and equipped[weapon] and P["Skin_" .. weapon] or ""
				if id ~= "" then
					state.ours = prefix .. " | " .. title(id)
					label.Text = state.ours
				elseif state.ours then
					label.Text, state.ours = state.original, nil
				end
			end
		end
	end

	---------------------------------------- иконки в слотах
	local icons = {} -- [картинка слота] = { id, view, image, conn }
	local lastGun
	local function restoreIcon(icon)
		local st = icons[icon]
		if not st then return end
		icons[icon] = nil
		st.conn:Disconnect()
		st.view:Destroy()
		pcall(function() icon.Image = st.image end)
	end
	local function makeIcon(icon, id)
		local skin = findSkin(assets(), id)
		if not skin then return end
		local was = skin.Archivable
		skin.Archivable = true
		local model = skin:Clone()
		skin.Archivable = was
		if not model then return end
		local view = Instance.new("ViewportFrame")
		view.Name = "REZ_Icon"
		view.BackgroundTransparency = 1
		view.AnchorPoint, view.Position, view.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
		view.ZIndex = icon.ZIndex
		view.Ambient, view.LightColor = Color3.fromRGB(200, 200, 200), Color3.new(1, 1, 1)
		model.Parent = view
		local cf, size = model:GetBoundingBox()
		local axes = { { cf.RightVector, size.X }, { cf.UpVector, size.Y }, { cf.LookVector, size.Z } }
		table.sort(axes, function(a, b) return a[2] < b[2] end) -- смотрим вдоль самой тонкой оси
		local cam = Instance.new("Camera")
		cam.FieldOfView = 25
		local dist = axes[3][2] * 0.65 / math.tan(math.rad(cam.FieldOfView) / 2)
		cam.CFrame = CFrame.lookAt(cf.Position + axes[1][1] * dist, cf.Position, axes[2][1]) * CFrame.Angles(0, 0, math.rad(-30))
		cam.Parent = view
		view.CurrentCamera = cam
		view.Parent = icon.Parent
		local st = { id = id, view = view, image = icon.Image }
		-- игра сама возвращает свою картинку: сразу убираем её, чтобы две не накладывались
		st.conn = icon:GetPropertyChangedSignal("Image"):Connect(function()
			if icon.Image ~= "" then st.image = icon.Image icon.Image = "" end
		end)
		icons[icon] = st
		icon.Image = ""
	end
	local function updateIcons()
		local pgui = player:FindFirstChild("PlayerGui")
		local weapons = pgui and pgui:FindFirstChild("Weapons", true)
		if not weapons then return end
		for slot, w in pairs({ Slot1 = lastGun or false, Slot2 = "Knife" }) do
			local button = weapons:FindFirstChild(slot)
			local icon = button and button:FindFirstChild("Icon")
			if icon then
				local id = P.SkinsOn and w and P["Skin_" .. w] or ""
				if icons[icon] and icons[icon].id ~= id then restoreIcon(icon) end
				if id ~= "" and not icons[icon] then makeIcon(icon, id) end
			end
		end
	end

	local function update()
		local cam = workspace.CurrentCamera
		local equipped = {}
		for _, model in ipairs(cam and cam:GetChildren() or {}) do
			local w = model:IsA("Model") and model.Name:match("^PD_(.+)$")
			if w and P["Base_" .. w] ~= nil then
				equipped[w] = true
				if w ~= "Knife" then lastGun = w end
				local base = model:GetAttribute("PDSkinId")
				if type(base) == "string" and base ~= P["Base_" .. w] then
					P["Base_" .. w] = base
					saveSettings()
				end
			end
		end
		for _, w in ipairs(WEAPONS) do sync(w) end
		updateNames(equipped)
		pcall(updateIcons)
	end
	task.spawn(function()
		while alive do
			pcall(update)
			task.wait(0.15)
		end
	end)

	section(skinsPage, "СКИНЫ (ВИДНЫ ТОЛЬКО ТЕБЕ)")
	newToggle(skinsPage, "Скинченджер", "Скин появится, когда игра заново достанет оружие", "SkinsOn")
	U.Status(skinsPage, "После выбора возьми оружие в руки и дождись след. раунда")
	if assets() then
		for _, w in ipairs(WEAPONS) do
			local skinKey = "Skin_" .. w
			local setValue = Dropdown(skinsPage, w, function()
				local names = {}
				for _, skin in ipairs(assets():GetChildren()) do
					if not skin:GetAttribute("REZ") then names[#names + 1] = (skin.Name:gsub(ORIG, "")) end
				end
				table.sort(names)
				local options = { { label = "Обычный", value = "" } }
				for _, id in ipairs(names) do
					if weaponOf(id) == w then
						options[#options + 1] = { label = title(id) .. (w == "Knife" and (" · " .. id:match("^[^_]+")) or ""), value = id }
					end
				end
				return options
			end, function(id)
				P[skinKey] = id
				saveSettings()
				sync(w)
			end)
			setValue(P[skinKey] ~= "" and title(P[skinKey]) or "Обычный")
		end
	else
		U.Status(skinsPage, "Папка со скинами не найдена")
	end

	---------------------------------------- звуки скина (слышишь только ты)
	-- свои выстрелы и удары игра проигрывает в SoundService.PDCombatAudio: глушим обычный звук и играем звук скина
	local SoundService = game:GetService("SoundService")
	-- у пистолетов набор определяется по названию скина: { часть названия, эффект выстрела }
	local SHOTS = {
		{ "dark_matter", "DarkMatter" }, { "darkmatter", "DarkMatter" }, { "gold", "Gold" }, { "diamond", "Diamond" },
		{ "gingerbread", "Gingerbread" }, { "present", "Present" }, { "jingle", "Jingle" }, { "peppermint", "Peppermint" },
		{ "aurora", "Aurora" }, { "northern_lights", "Aurora" }, { "krampus", "Krampus" }, { "mistletoe", "Mistletoe" },
		{ "firework", "Fireworks" }, { "absolute_zero", "AbsoluteZero" }, { "prism", "Prism" },
	}
	local COLORS = { "Red", "Orange", "Yellow", "Green", "Cyan", "Blue", "Purple", "Pink", "White", "Black" }

	local function shotSound(id)
		local effects = RS:FindFirstChild("EffectAssets")
		local variants = effects and effects:FindFirstChild("ShotVariants")
		if not variants then return end
		local low, name = id:lower(), nil
		if low:find("neon", 1, true) then
			for _, c in ipairs(COLORS) do
				if low:find("__" .. c:lower(), 1, true) then name = c end
			end
		end
		for _, pair in ipairs(SHOTS) do
			if not name and low:find(pair[1], 1, true) then name = pair[2] end
		end
		local v = name and variants:FindFirstChild(name)
		return v and v:FindFirstChild("ShotSound")
	end

	local function knifeSet(id)
		local skin = findSkin(assets(), id)
		if not skin then return end
		local set = skin:GetAttribute("PDSoundSet")
		if set then return set end
		local rigs = RS:FindFirstChild("WeaponRigs")
		local knife = rigs and rigs:FindFirstChild("Knife")
		local rig = knife and knife:FindFirstChild(skin:GetAttribute("ViewmodelRig") or "")
		return rig and rig:GetAttribute("PDSoundSet")
	end

	-- чем заменить звук с таким именем (без номера в конце)
	local function replacement(base)
		if not P.SkinsOn then return end
		for _, w in ipairs({ "Glock", "Tec9", "Deagle" }) do
			if base == w and P["Skin_" .. w] ~= "" then return shotSound(P["Skin_" .. w]) end
		end
		local action = base:match("^Knife(.+)$")
		if action and P.Skin_Knife ~= "" then
			local set = knifeSet(P.Skin_Knife)
			local audio = RS:FindFirstChild("AudioAssets")
			return set and audio and audio:FindFirstChild(set .. action)
		end
	end

	local hooked, muted, soundConns = {}, {}, {}
	local function onPlayed(sound)
		if not alive then return end
		local source = replacement((sound.Name:gsub("%d$", "")))
		if not source then
			if muted[sound] then sound.Volume = muted[sound] muted[sound] = nil end
			return
		end
		if sound.Volume > 0 then muted[sound] = sound.Volume end
		sound.Volume = 0
		local copy = source:Clone()
		copy.Volume = muted[sound] or 0.5
		copy.Parent = SoundService
		copy.TimePosition = source:GetAttribute("Start") or 0
		task.delay(source:GetAttribute("Delay") or 0, function()
			if copy.Parent then copy:Play() end
		end)
		task.delay((source:GetAttribute("Delay") or 0) + (source:GetAttribute("Duration") or 3), function() copy:Destroy() end)
	end
	local function hook(sound)
		if not sound:IsA("Sound") or hooked[sound] then return end
		hooked[sound] = true
		soundConns[#soundConns + 1] = sound.Played:Connect(function() onPlayed(sound) end)
	end
	local watchedFolder
	task.spawn(function()
		while alive do
			local folder = SoundService:FindFirstChild("PDCombatAudio")
			if folder and folder ~= watchedFolder then
				watchedFolder = folder
				for _, s in ipairs(folder:GetChildren()) do hook(s) end
				soundConns[#soundConns + 1] = folder.ChildAdded:Connect(function(s)
					hook(s)
					if s:IsA("Sound") and s.IsPlaying then onPlayed(s) end
				end)
			end
			task.wait(1)
		end
	end)
	local function stopSounds()
		for _, c in ipairs(soundConns) do c:Disconnect() end
		for s, v in pairs(muted) do pcall(function() s.Volume = v end) end
	end

	extraStop = function()
		alive = false
		stopSounds()
		bhopConn:Disconnect()
		for _, w in ipairs(WEAPONS) do unswap(w) end
		for icon in pairs(icons) do restoreIcon(icon) end
		for label, state in pairs(labels) do
			if state.ours and label.Parent and label.Text == state.ours then label.Text = state.original end
		end
	end
end

local mv = U.movement(playerPage, { state = Settings })

selectTab("Combat")

local function unload()
	alive = false
	if genv.PistolDuelsREZ_Unload == unload then genv.PistolDuelsREZ_Unload = nil end
	pcall(mv.stop)
	pcall(combatStop)
	pcall(extraStop)
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
closeBtn.MouseButton1Click:Connect(function() ui.playClose(unload) end)
genv.PistolDuelsREZ_Unload = unload

track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))