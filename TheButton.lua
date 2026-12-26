-- ESP-движок находится в конце файла, вкладка Player берётся из MummyUI.lua.
-- Работает в Roblox Studio и в исполнителях (Delta и др.): вставь целиком и запусти.
-- Фишки: автоподбор места для GUI (gethui/CoreGui/PlayerGui), адаптация под телефон (авто-масштаб, тач), свернуть в кружок,
-- свернуть в заголовок, закрыть, слайдеры, выбор цвета, RightShift.
-- Все изменения приходят в OnChanged(name, value), туда подключается твоя логика.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

---------------------------------------------------------------- Настройки
local PALETTE = {
	Color3.fromRGB(139, 92, 246),
	Color3.fromRGB(34, 211, 238),
	Color3.fromRGB(244, 114, 182),
	Color3.fromRGB(74, 222, 128),
	Color3.fromRGB(251, 146, 60),
	Color3.fromRGB(248, 250, 252),
}

local Settings = {
	ESP = false,
	Boxes = false,
	Tracers = false,
	Names = false,
	Health = false,
	Distance = false,
	Skeleton = false,
	Arrows = false,
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60, Noclip = false, -- вкладка Player
	MaxDistance = 1000,
	Thickness = 2,
	MenuTransparency = 0,
	Colors = {
		Boxes = PALETTE[1],
		Tracers = PALETTE[2],
		Names = PALETTE[6],
	},
}

---------------------------------------------------------------- Сохранение настроек
local HttpService = game:GetService("HttpService")
local SETTINGS_FILE = "TheButtonREZ_settings.json"
pcall(function()
	if isfile and isfile(SETTINGS_FILE) then
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		for k, v in pairs(d) do
			if typeof(v) == typeof(Settings[k]) and typeof(v) ~= "table" then Settings[k] = v end
		end
		for k, c in pairs(d.Colors or {}) do
			if Settings.Colors[k] then Settings.Colors[k] = Color3.new(c[1], c[2], c[3]) end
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
		d.Colors = {}
		for k, c in pairs(Settings.Colors) do d.Colors[k] = { c.R, c.G, c.B } end
		snapshot = HttpService:JSONEncode(d)
	end)
	if saveQueued then return end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		pcall(function() writefile(SETTINGS_FILE, snapshot) end)
	end)
end

local espCleanup = function() end -- заполняется движком ESP внизу файла

local function OnChanged(name, value)
	-- сюда подключай свою логику:
	-- print(name, value)
end

---------------------------------------------------------------- Тема и помощники
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local VERSION = "1.0"

local UI_CFG = {
	name = "The Button", subtitle = "MummyHub", guiName = "TheButtonREZ",
	acc = Color3.fromRGB(244, 63, 94), acc2 = Color3.fromRGB(251, 113, 133),
	icon = "gameimages/thebutton.png", displayOrder = 999, winW = 580, winH = 400,
	colors = Settings.Colors, palette = PALETTE, onChanged = OnChanged,
}
-- повторный запуск сначала выгружает прошлую копию
local genv = (getgenv and getgenv()) or _G
if type(genv.TheButtonREZ_Unload) == "function" then pcall(genv.TheButtonREZ_Unload) end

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

---------------------------------------------------------------- Страница ESP
local espPage = newPage("ESP")
local miscPage = newPage("Misc")

local espTab = newTab("ESP", "ESP")
newTab("Misc", "Misc")

local espDot = new("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.new(1, -18, 0.5, -4), BackgroundColor3 = C.off, BorderSizePixel = 0 }, espTab)
corner(espDot, 4)

-- блок опций, который гаснет при выключенном ESP
local opts = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = nextOrder() }, espPage)
local list = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, opts)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local cover = new("TextButton", {
	Size = UDim2.fromScale(1, 1), BackgroundColor3 = C.bg, BackgroundTransparency = 0.55,
	Text = "", AutoButtonColor = false, ZIndex = 10,
}, opts)
corner(cover, 12)

local function setEspEnabled(v)
	cover.Visible = not v
	TweenService:Create(espDot, TI, { BackgroundColor3 = v and C.green or C.off }):Play()
end

-- главный тумблер (LayoutOrder меньше, чем у opts)
local master = newToggle(espPage, "Включить ESP", "Главный выключатель модуля", "ESP", setEspEnabled)
master.LayoutOrder = 0
local masterStroke = master:FindFirstChildOfClass("UIStroke")
masterStroke.Color, masterStroke.Transparency = C.acc, 0.35

section(list, "ЭЛЕМЕНТЫ")
newToggle(list, "Боксы", "Рамка вокруг игрока", "Boxes")
newToggle(list, "Трейсеры", "Линии к игрокам", "Tracers")
newToggle(list, "Ники", "Имя над головой", "Names")
newToggle(list, "Здоровье", "Полоска HP", "Health")
newToggle(list, "Дистанция", "Расстояние до игрока", "Distance")
newToggle(list, "Скелет", "Кости, суставы и голова", "Skeleton")
newToggle(list, "Стрелки", "Указатели на игроков за экраном", "Arrows")
section(list, "НАСТРОЙКИ")
newSlider(list, "Макс. дистанция", "MaxDistance", 100, 5000, " st")
newSlider(list, "Толщина линий", "Thickness", 1, 5, " px")

setEspEnabled(Settings.ESP)

---------------------------------------------------------------- Aim / Misc
section(miscPage, "ИНТЕРФЕЙС")
newSlider(miscPage, "Прозрачность меню", "MenuTransparency", 0, 60, "%")
local hint = label(miscPage, "RightShift — скрыть/показать меню.\nНа телефоне: кружок — открыть, – — свернуть.", 12, C.mut, false)
hint.Size = UDim2.new(1, 0, 0, 40)
hint.TextWrapped = true
hint.TextYAlignment = Enum.TextYAlignment.Top
hint.LayoutOrder = nextOrder()

---------------------------------------------------------------- Player (общий модуль из REZUI)
local playerCleanup = U.movement(newPage("Player"), { state = Settings }).stop
newTab("Player", "Player")

selectTab("ESP")

---------------------------------------------------------------- Закрытие
local function unload()
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	espCleanup()
	playerCleanup()
end
genv.TheButtonREZ_Unload = function() unload() pcall(function() gui:Destroy() end) end
closeBtn.MouseButton1Click:Connect(function()
	genv.TheButtonREZ_Unload = nil
	unload()
	ui.playClose(function() gui:Destroy() end)
end)
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))

---------------------------------------------------------------- ESP (на Frame-ах: Drawing API не нужен, работает в любом исполнителе)
do
	local RunService = game:GetService("RunService")
	local TextService = game:GetService("TextService")
	local espLayer = new("Frame", { Name = "ESPLayer", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, gui)
	local objs = {}
	local BLACK = Color3.new(0, 0, 0)
	local WHITE = Color3.new(1, 1, 1)
	local STEP = "TheButtonREZ_ESP"

	-- скелет: точки (часть, доля высоты части) и рёбра между ними
	local R15 = {
		names = { "neck", "pelvis", "lsh", "lel", "lwr", "lhd", "rsh", "rel", "rwr", "rhd", "lhip", "lkn", "lan", "lft", "rhip", "rkn", "ran", "rft" },
		pts = {
			neck = { "UpperTorso", 0.9 }, pelvis = { "LowerTorso", 0 },
			lsh = { "LeftUpperArm", 0.85 }, lel = { "LeftLowerArm", 0.85 }, lwr = { "LeftHand", 0.7 }, lhd = { "LeftHand", -0.6 },
			rsh = { "RightUpperArm", 0.85 }, rel = { "RightLowerArm", 0.85 }, rwr = { "RightHand", 0.7 }, rhd = { "RightHand", -0.6 },
			lhip = { "LeftUpperLeg", 0.85 }, lkn = { "LeftLowerLeg", 0.85 }, lan = { "LeftFoot", 0.7 }, lft = { "LeftFoot", -0.6 },
			rhip = { "RightUpperLeg", 0.85 }, rkn = { "RightLowerLeg", 0.85 }, ran = { "RightFoot", 0.7 }, rft = { "RightFoot", -0.6 },
		},
		edges = {
			{ "neck", "pelvis" }, { "neck", "lsh" }, { "lsh", "lel" }, { "lel", "lwr" }, { "lwr", "lhd" },
			{ "neck", "rsh" }, { "rsh", "rel" }, { "rel", "rwr" }, { "rwr", "rhd" },
			{ "pelvis", "lhip" }, { "lhip", "lkn" }, { "lkn", "lan" }, { "lan", "lft" },
			{ "pelvis", "rhip" }, { "rhip", "rkn" }, { "rkn", "ran" }, { "ran", "rft" },
		},
	}
	local R6 = {
		names = { "neck", "pelvis", "lsh", "lhd", "rsh", "rhd", "lhip", "lft", "rhip", "rft" },
		pts = {
			neck = { "Torso", 0.9 }, pelvis = { "Torso", -0.9 },
			lsh = { "Left Arm", 0.9 }, lhd = { "Left Arm", -0.9 }, rsh = { "Right Arm", 0.9 }, rhd = { "Right Arm", -0.9 },
			lhip = { "Left Leg", 0.9 }, lft = { "Left Leg", -0.9 }, rhip = { "Right Leg", 0.9 }, rft = { "Right Leg", -0.9 },
		},
		edges = {
			{ "neck", "pelvis" }, { "neck", "lsh" }, { "lsh", "lhd" }, { "neck", "rsh" }, { "rsh", "rhd" },
			{ "pelvis", "lhip" }, { "lhip", "lft" }, { "pelvis", "rhip" }, { "rhip", "rft" },
		},
	}
	local MAXB, MAXJ = 18, 18

	-- примитивы
	local function rect(z)
		return new("Frame", { BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = z or 2, Visible = false }, espLayer)
	end
	local function lineFrame(z)
		local f = rect(z)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		corner(f, 3)
		return f
	end
	local function circle(size, z)
		local f = new("Frame", { BorderSizePixel = 0, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(size, size), ZIndex = z or 3, Visible = false }, espLayer)
		corner(f, 999)
		return f
	end
	local function pill(size)
		local l = new("TextLabel", { BackgroundColor3 = BLACK, BackgroundTransparency = 0.45, Font = Enum.Font.GothamBold,
			TextSize = size, TextStrokeTransparency = 1, ZIndex = 4, Visible = false }, espLayer)
		corner(l, 5)
		return l
	end
	local sizes = setmetatable({}, { __mode = "k" })
	local function setPill(l, text, color, cx, y, tr)
		local c = sizes[l] -- размер текста пересчитываем, только когда он изменился
		if not c or c[1] ~= text or c[2] ~= l.TextSize then
			c = { text, l.TextSize, TextService:GetTextSize(text, l.TextSize, l.Font, Vector2.new(400, 50)) }
			sizes[l] = c
		end
		local sz = c[3]
		l.Text, l.TextColor3 = text, color
		l.Size = UDim2.fromOffset(sz.X + 10, sz.Y + 2)
		l.Position = UDim2.fromOffset(cx - (sz.X + 10) / 2, y)
		l.TextTransparency = tr
		l.BackgroundTransparency = 0.45 + tr * 0.55
		l.Visible = true
	end
	local function setLine(f, ax, ay, bx, by, thick)
		local dx, dy = bx - ax, by - ay
		f.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
		f.Size = UDim2.fromOffset(math.max(1, thick), math.sqrt(dx * dx + dy * dy))
		f.Rotation = math.deg(math.atan2(dy, dx)) + 90
		f.Visible = true
	end

	local function makeObj(plr)
		local t = {}
		t.fill = rect(1)
		t.boxOut = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2, Visible = false }, espLayer)
		new("UIStroke", { Color = BLACK, Thickness = 3, Transparency = 0.25 }, t.boxOut)
		t.box = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3, Visible = false }, espLayer)
		new("UIStroke", { Color = WHITE, Thickness = 1 }, t.box)
		t.tracer = lineFrame(2)
		t.tdot = circle(6, 3)
		t.tdot.BackgroundTransparency = 0
		t.name = pill(13)
		t.dist = pill(11)
		t.hpBg = rect(2)
		corner(t.hpBg, 3)
		t.hpBg.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
		new("UIStroke", { Color = BLACK, Thickness = 1 }, t.hpBg)
		t.hp = rect(3)
		corner(t.hp, 3)
		t.hpText = pill(10)
		t.head = circle(10, 3)
		new("UIStroke", { Color = WHITE, Thickness = 1.5 }, t.head)
		t.bones, t.joints = {}, {}
		for i = 1, MAXB do t.bones[i] = lineFrame(2) end
		for i = 1, MAXJ do
			local j = circle(5, 3)
			j.BackgroundTransparency = 0
			t.joints[i] = j
		end
		t.arrow = { lineFrame(5), lineFrame(5) }
		t.arrowText = pill(11)
		objs[plr] = t
		return t
	end

	local function destroyObj(plr)
		local t = objs[plr]
		if not t then return end
		for _, o in pairs(t) do
			if typeof(o) == "table" then
				for _, x in pairs(o) do x:Destroy() end
			else
				o:Destroy()
			end
		end
		objs[plr] = nil
	end

	local function hide(t)
		for _, o in pairs(t) do
			if typeof(o) == "table" then
				for _, x in pairs(o) do x.Visible = false end
			else
				o.Visible = false
			end
		end
	end

	-- стрелка к игроку, когда он вышел за экран или за спиной
	local function drawArrow(t, cam, vp, hrp, dist, col, name)
		local rel = cam.CFrame:PointToObjectSpace(hrp.Position)
		local dir = Vector2.new(rel.X, -rel.Y)
		if dir.Magnitude < 1e-3 then dir = Vector2.new(0, 1) end
		dir = dir.Unit
		local mx, my = vp.X / 2 - 46, vp.Y / 2 - 46
		local sx = math.abs(dir.X) > 1e-4 and mx / math.abs(dir.X) or math.huge
		local sy = math.abs(dir.Y) > 1e-4 and my / math.abs(dir.Y) or math.huge
		local p = Vector2.new(vp.X / 2, vp.Y / 2) + dir * math.min(sx, sy)
		local perp = Vector2.new(-dir.Y, dir.X)
		local tip, base = p + dir * 12, p - dir * 6
		local l, r = base + perp * 10, base - perp * 10
		for i, e in ipairs({ l, r }) do
			t.arrow[i].BackgroundColor3 = col
			t.arrow[i].BackgroundTransparency = 0
			setLine(t.arrow[i], tip.X, tip.Y, e.X, e.Y, 3)
		end
		local tp = p - dir * 30
		setPill(t.arrowText, name .. "  " .. math.floor(dist), col, tp.X, tp.Y - 8, 0)
	end

	local function skelPoint(ch, cam, def)
		local part = ch:FindFirstChild(def[1])
		if not part or not part:IsA("BasePart") then return nil end
		local w = part.CFrame:PointToWorldSpace(Vector3.new(0, part.Size.Y / 2 * def[2], 0))
		local p = cam:WorldToViewportPoint(w)
		if p.Z <= 0 then return nil end
		return p
	end

	local function update(plr, t, cam)
		if not Settings.ESP then return hide(t) end
		local ch = plr.Character
		local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		if not (hrp and hum and hum.Health > 0) then return hide(t) end

		local myChar = player.Character
		local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local dist = myHrp and (myHrp.Position - hrp.Position).Magnitude or (cam.CFrame.Position - hrp.Position).Magnitude
		if dist > Settings.MaxDistance then return hide(t) end

		local vp = cam.ViewportSize
		local head = ch:FindFirstChild("Head")
		local feetOff = hum.RigType == Enum.HumanoidRigType.R15 and (hum.HipHeight + hrp.Size.Y / 2) or 3
		local topW = (head and head.Position or hrp.Position + Vector3.new(0, 1.5, 0)) + Vector3.new(0, (head and head.Size.Y / 2 or 0) + 0.25, 0)
		local botW = hrp.Position - Vector3.new(0, feetOff, 0)
		local pos = cam:WorldToViewportPoint(hrp.Position)
		local top = cam:WorldToViewportPoint(topW)
		local bot = cam:WorldToViewportPoint(botW)
		local front = pos.Z > 0 and top.Z > 0 and bot.Z > 0

		local h = math.max(math.abs(bot.Y - top.Y), 10)
		local w = h * 0.55
		local x, y = pos.X - w / 2, math.min(top.Y, bot.Y)
		local boxCol = Settings.Colors.Boxes
		local outside = (not front) or x + w < 0 or x > vp.X or y + h < 0 or y > vp.Y

		hide(t)
		if outside then
			if Settings.Arrows then
				drawArrow(t, cam, vp, hrp, dist, boxCol, plr.DisplayName)
			end
			return
		end

		local th = Settings.Thickness
		local fade = math.clamp((dist / Settings.MaxDistance - 0.6) / 0.4, 0, 1) * 0.7

		-- боксы (чистая рамка с чёрной обводкой + лёгкая заливка)
		if Settings.Boxes then
			local bx, by, bw, bh = math.floor(x + 0.5), math.floor(y + 0.5), math.floor(w + 0.5), math.floor(h + 0.5)
			t.fill.Position, t.fill.Size = UDim2.fromOffset(bx, by), UDim2.fromOffset(bw, bh)
			t.fill.BackgroundColor3 = boxCol
			t.fill.BackgroundTransparency = 0.9 + fade * 0.1
			t.fill.Visible = true
			for _, f in ipairs({ t.box, t.boxOut }) do
				f.Position, f.Size = UDim2.fromOffset(bx, by), UDim2.fromOffset(bw, bh)
				f.Visible = true
			end
			local st = t.box:FindFirstChildOfClass("UIStroke")
			st.Color, st.Thickness, st.Transparency = boxCol, th, fade
			t.boxOut:FindFirstChildOfClass("UIStroke").Thickness = th + 2
		end

		-- трейсер
		if Settings.Tracers then
			local tc = Settings.Colors.Tracers
			t.tracer.BackgroundColor3, t.tracer.BackgroundTransparency = tc, fade
			setLine(t.tracer, vp.X / 2, vp.Y, pos.X, y + h, th)
			t.tdot.BackgroundColor3, t.tdot.BackgroundTransparency = tc, fade
			t.tdot.Position = UDim2.fromOffset(pos.X, y + h)
			t.tdot.Visible = true
		end

		-- ник
		if Settings.Names then
			setPill(t.name, plr.DisplayName, Settings.Colors.Names, pos.X, y - 20, fade)
		end

		-- здоровье
		if Settings.Health then
			local ratio = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
			local bw = math.max(4, th + 2)
			local bx = x - bw - 4
			t.hpBg.Position, t.hpBg.Size = UDim2.fromOffset(bx, y), UDim2.fromOffset(bw, h)
			t.hp.Position = UDim2.fromOffset(bx, y + h * (1 - ratio))
			t.hp.Size = UDim2.fromOffset(bw, h * ratio)
			local col = ratio > 0.5 and C.green:Lerp(Color3.fromRGB(250, 204, 21), (1 - ratio) * 2)
				or Color3.fromRGB(250, 204, 21):Lerp(C.red, (0.5 - ratio) * 2)
			t.hp.BackgroundColor3 = col
			t.hpBg.Visible, t.hp.Visible = true, true
			if ratio < 1 then
				setPill(t.hpText, tostring(math.floor(hum.Health)), col, bx - 12, y + h * (1 - ratio) - 7, 0)
			end
		end

		-- дистанция
		if Settings.Distance then
			setPill(t.dist, math.floor(dist) .. " st", Color3.fromRGB(210, 210, 235), pos.X, y + h + 3, fade)
		end

		-- скелет + кольцо на голове
		if Settings.Skeleton then
			local rig = hum.RigType == Enum.HumanoidRigType.R15 and R15 or R6
			local pts = {}
			for _, n in ipairs(rig.names) do pts[n] = skelPoint(ch, cam, rig.pts[n]) end
			local skCol = boxCol:Lerp(WHITE, 0.5)
			local lw = math.max(1, th - 0.5)
			for i, e in ipairs(rig.edges) do
				local pa, pb = pts[e[1]], pts[e[2]]
				if pa and pb then
					local l = t.bones[i]
					l.BackgroundColor3, l.BackgroundTransparency = skCol, fade
					setLine(l, pa.X, pa.Y, pb.X, pb.Y, lw)
				end
			end
			for i, n in ipairs(rig.names) do
				local p = pts[n]
				if p then
					local j = t.joints[i]
					local d = lw + 3
					j.Size, j.Position = UDim2.fromOffset(d, d), UDim2.fromOffset(p.X, p.Y)
					j.BackgroundColor3, j.BackgroundTransparency = WHITE, fade
					j.Visible = true
				end
			end
			if head then
				local hp = cam:WorldToViewportPoint(head.Position)
				local hpTop = cam:WorldToViewportPoint(head.Position + Vector3.new(0, head.Size.Y / 2, 0))
				if hp.Z > 0 and hpTop.Z > 0 then
					local d = math.max(6, math.abs(hpTop.Y - hp.Y) * 2)
					t.head.Size, t.head.Position = UDim2.fromOffset(d, d), UDim2.fromOffset(hp.X, hp.Y)
					local st = t.head:FindFirstChildOfClass("UIStroke")
					st.Color, st.Thickness, st.Transparency = skCol, math.max(1, lw), fade
					t.head.Visible = true
					-- линия шеи от низа головы к шее
					local neck = pts.neck
					if neck then
						local l = t.bones[MAXB]
						l.BackgroundColor3, l.BackgroundTransparency = skCol, fade
						setLine(l, hp.X, hp.Y + d / 2, neck.X, neck.Y, lw)
					end
				end
			end
		end
	end

	-- обновляем ПОСЛЕ камеры, чтобы ESP не отставал и не дрожал
	pcall(function() RunService:UnbindFromRenderStep(STEP) end)
	local drawn = true
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function()
		if not Settings.ESP then -- ESP выключен: прячем один раз и ничего не считаем
			if drawn then drawn = false for _, o in pairs(objs) do hide(o) end end
			return
		end
		drawn = true
		local cam = workspace.CurrentCamera
		if not cam then return end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local t = objs[plr] or makeObj(plr)
				local ok = pcall(update, plr, t, cam)
				if not ok then hide(t) end
			end
		end
	end)

	track(Players.PlayerRemoving:Connect(destroyObj))

	espCleanup = function()
		pcall(function() RunService:UnbindFromRenderStep(STEP) end)
		for plr in pairs(objs) do destroyObj(plr) end
		espLayer:Destroy()
	end
end

-- Плавное появление
