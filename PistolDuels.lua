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
	BHop = false, SkinsOn = false, FixGun = false, Skin_Glock = "", Skin_Tec9 = "", Skin_Deagle = "", Skin_Knife = "",
	Colors = { ESPBoxes = Color3.fromRGB(244, 63, 94) },
	-- Player
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80,
}

-- ESP, дальность и слайдеры запоминаются между запусками (остальные переключатели — нет)
local SETTINGS_FILE = "PistolDuelsREZ_settings.json"
local SAVE_KEYS = { "Aim", "AutoFire", "Sticky", "ShowFOV", "TeamCheck", "BHop", "SkinsOn", "FixGun", "Skin_Glock", "Skin_Tec9", "Skin_Deagle", "Skin_Knife", "WallCheck", "ESP", "ESPBoxes", "ESPNames", "ESPHealth", "ESPDist", "ESPSkeleton", "ESPChams", "Speed", "Jump", "Fly", "Noclip", "InfJump", "Gravity", "SpeedValue", "JumpValue", "FlySpeed", "GravityValue", "AimMode", "AimPart", "Smooth", "Prediction", "FOV",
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
	local function alive_(plr)
		local ch = plr.Character
		if not (ch and ch:IsDescendantOf(workspace)) then
			ch = workspace:FindFirstChild(plr.Name)
			if not (ch and ch:IsA("Model")) then return end
		end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		local hrp = ch:FindFirstChild("HumanoidRootPart") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Head")
		if not hrp or (hum and hum.Health <= 0) then return end
		-- полностью невидимым и не участвующим в бою считаем выбывшего
		if plr:GetAttribute("PDCanFight") == false and not hasBody(ch) then return end
		return ch, hum or { Health = 100, MaxHealth = 100 }, hrp
	end
	-- игра помечает игроков атрибутами: PDMode, PDMatch (номер матча), PDTeam (1 или 2)
	local function inMatch(plr) -- во время дуэли учитываются только участники моего матча
		if player:GetAttribute("PDMode") ~= "Duel" then return true end
		return plr:GetAttribute("PDMatch") == player:GetAttribute("PDMatch")
	end
	local function mate(plr)
		local team = player:GetAttribute("PDTeam")
		return team ~= nil and inMatch(plr) and plr:GetAttribute("PDTeam") == team
	end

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
		local o = { lines = {}, box = box, tag = tag, edges = edges, bg = bg, hp = hp, name = text(0, 13), dist = text(14, 11) }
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
			if cam and P.ESP and P.ESPSkeleton and hrp and inMatch(plr) and not (P.TeamCheck and mate(plr))
				and (hrp.Position - cam.CFrame.Position).Magnitude <= P.ESPDistance then
				drawSkeleton(o, ch, cam)
			else
				for _, l in ipairs(o.lines) do l.Visible = false end
			end
		end
	end)
	local function drop(plr)
		local o = objs[plr]
		if o then clearBody(o) for _, l in ipairs(o.lines) do l:Destroy() end o.box:Destroy() o.tag:Destroy() objs[plr] = nil end
		if target == plr then target = nil end
	end
	on(Players.PlayerRemoving, drop)

	local function updateEsp(plr, o, cam)
		local ch, hum, hrp = alive_(plr)
		local d = hrp and (hrp.Position - cam.CFrame.Position).Magnitude
		local show = P.ESP and inMatch(plr) and d ~= nil and d <= P.ESPDistance and not (P.TeamCheck and mate(plr))
		o.box.Enabled = show and (P.ESPBoxes or P.ESPHealth)
		o.tag.Enabled = show and (P.ESPNames or P.ESPDist)
		if not show then clearBody(o) return end
		updateBody(o, ch)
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
	-- код и модули игры не трогаем: копируем текстуры скина на оружие, которое уже у тебя в руках
	local RS = game:GetService("ReplicatedStorage")
	local WEAPONS = { "Glock", "Tec9", "Deagle", "Knife" }
	local ALIAS = { Mag = "Magazine", Bullets = "Magazine_Bullets", Bolt = "Slide", Chamber = "Slide_Chamber" }
	local applied = {} -- [модель] = { id, undo }

	local function assets()
		return RS:FindFirstChild("SkinAssets") or RS:FindFirstChild("SkinAssets", true)
	end
	local function restore(model)
		local a = applied[model]
		if not a then return end
		for i = #a.undo, 1, -1 do pcall(a.undo[i]) end
		applied[model] = nil
	end
	local function apply(model, id)
		local folder = assets()
		local skin = folder and folder:FindFirstChild(id)
		if not skin then return end
		local source = {}
		for _, d in ipairs(skin:GetDescendants()) do
			if d:IsA("MeshPart") then source[d.Name] = d end
		end
		local undo, count = {}, 0
		for _, part in ipairs(model:GetDescendants()) do
			local src = part:IsA("MeshPart") and (source[part.Name] or source[ALIAS[part.Name] or ""])
			if src then
				count += 1
				local color, texture = part.Color, part.TextureID
				undo[#undo + 1] = function() part.Color, part.TextureID = color, texture end
				pcall(function() part.Color, part.TextureID = src.Color, src.TextureID end)
				local new = src:FindFirstChildOfClass("SurfaceAppearance")
				local old = part:FindFirstChildOfClass("SurfaceAppearance")
				if old then
					old.Parent = nil
					undo[#undo + 1] = function() old.Parent = part end
				end
				if new then
					local copy = new:Clone()
					copy.Parent = part
					undo[#undo + 1] = function() copy:Destroy() end
				end
			end
		end
		applied[model] = { id = id, undo = undo }
		if count == 0 then U.notify("Этот скин не подошёл к модели оружия") end
	end

	local function update()
		local cam = workspace.CurrentCamera
		if not cam then return end
		for _, model in ipairs(cam:GetChildren()) do
			local w = model:IsA("Model") and model.Name:match("^PD_(.+)$")
			if w then
				local id = P.SkinsOn and P["Skin_" .. w] or ""
				if applied[model] and applied[model].id ~= id then restore(model) end
				if id ~= "" and not applied[model] then apply(model, id) end

				-- если игра оставила всё оружие невидимым дольше секунды, показываем его
				if P.FixGun then
					local hidden, parts = true, {}
					for _, d in ipairs(model:GetDescendants()) do
						if d:IsA("BasePart") and d.Transparency < 1 then
							parts[#parts + 1] = d
							if d.LocalTransparencyModifier < 1 then hidden = false break end
						end
					end
					if hidden and #parts > 0 then
						local since = model:GetAttribute("REZHidden")
						if not since then model:SetAttribute("REZHidden", os.clock())
						elseif os.clock() - since > 1 then
							for _, d in ipairs(parts) do d.LocalTransparencyModifier = 0 end
						end
					else
						model:SetAttribute("REZHidden", nil)
					end
				end
			end
		end
		for model in pairs(applied) do
			if not model.Parent then applied[model] = nil end
		end
	end
	task.spawn(function()
		while alive do
			pcall(update)
			task.wait(0.15)
		end
	end)

	section(skinsPage, "СКИНЫ (ВИДНЫ ТОЛЬКО ТЕБЕ)")
	newToggle(skinsPage, "Скинченджер", "Меняет только текстуры в твоих руках", "SkinsOn")
	newToggle(skinsPage, "Вернуть пропавшее оружие", "Показывает оружие, если оно стало невидимым", "FixGun")

	local folder = assets()
	if folder then
		local function title(id) return (id:gsub("_", " ")) end
		for _, w in ipairs(WEAPONS) do
			local skinKey = "Skin_" .. w
			local setValue = Dropdown(skinsPage, w, function()
				local options = { { label = "Обычный", value = "" } }
				local names = {}
				for _, skin in ipairs(folder:GetChildren()) do names[#names + 1] = skin.Name end
				table.sort(names)
				for _, id in ipairs(names) do
					if id:lower():find(w:lower(), 1, true) then options[#options + 1] = { label = title(id), value = id } end
				end
				return options
			end, function(id)
				P[skinKey] = id
				saveSettings()
			end)
			setValue(P[skinKey] ~= "" and title(P[skinKey]) or "Обычный")
		end
	else
		U.Status(skinsPage, "Папка со скинами не найдена")
	end

	extraStop = function()
		alive = false
		bhopConn:Disconnect()
		for model in pairs(applied) do restore(model) end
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
