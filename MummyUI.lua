-- MummyUI.lua — общий интерфейс MummyHub: один файл для хаба и всех игр (MummyUI-OK)
return function(env)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TextService = game:GetService("TextService")
local player, camera, track = env.player, env.camera, env.track
local GITHUB_RAW, VERSION = env.url, env.version
local CFG, Settings, saveSettings = env.cfg or {}, env.settings, env.save

local WIN_W, WIN_H, BIG_W, BIG_H = math.max(CFG.winW or 600, 600), math.max(CFG.winH or 400, 400), 780, 500
local HEAD_H, SIDE_W = 58, 156
local accC = CFG.acc or Color3.fromRGB(139, 92, 246)
local acc2C = CFG.acc2 or Color3.fromRGB(192, 132, 252)
local INK, WHITE, BLACK = Color3.fromRGB(17, 15, 26), Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local C = {
	bg = INK:Lerp(accC, 0.08), bg2 = INK:Lerp(accC, 0.4), card = INK:Lerp(accC, 0.14), line = INK:Lerp(acc2C, 0.35),
	txt = Color3.fromRGB(245, 243, 252), mut = Color3.fromRGB(170, 166, 192):Lerp(acc2C, 0.15), acc = accC, acc2 = acc2C,
	off = INK:Lerp(WHITE, 0.18), green = Color3.fromRGB(52, 211, 153), red = Color3.fromRGB(244, 63, 94), gold = Color3.fromRGB(250, 204, 21),
	onAcc = Color3.new(1, 1, 1),
}
if CFG.mummy then -- тема хаба: чёрный фон и льняные бинты
	C.bg, C.bg2, C.card = Color3.fromRGB(11, 11, 14), Color3.fromRGB(25, 24, 27), Color3.fromRGB(28, 27, 30)
	C.line, C.mut, C.off = Color3.fromRGB(92, 86, 76), Color3.fromRGB(164, 156, 142), Color3.fromRGB(52, 50, 52)
	C.onAcc = Color3.fromRGB(16, 15, 18)
end
local function info(t, style) return TweenInfo.new(t, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out) end
local TI, TI_FAST, TI_POP = info(0.25), info(0.14, Enum.EasingStyle.Quad), info(0.34, Enum.EasingStyle.Back)
local function tween(o, i, p) local t = TweenService:Create(o, i, p) t:Play() return t end
local Left, Right, Center = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center

---------------------------------------------------------------- Базовые элементы
local order = 0
local function nextOrder() order = order + 1 return order end
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do o[k] = v end
	o.Parent = parent
	return o
end
local function frame(parent, props) props.BorderSizePixel = 0 return new("Frame", props, parent) end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, color, t, tr)
	return new("UIStroke", { Color = color, Thickness = t or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function gradient(o, c1, c2, rot) return new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 0 }, o) end
local function label(parent, text, size, color, bold)
	return new("TextLabel", { BackgroundTransparency = 1, BorderSizePixel = 0, Text = text, TextSize = size, TextColor3 = color, RichText = true,
		Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextXAlignment = Left }, parent)
end
local function button(parent, props)
	props.AutoButtonColor, props.BorderSizePixel = false, 0
	props.Text = props.Text or ""
	return new("TextButton", props, parent)
end
local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
local function hex(c) return string.format("#%02x%02x%02x", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end

-- string.lower не понимает кириллицу, поэтому регистр меняем по кодам символов
local function lower(s)
	local out = {}
	for _, c in utf8.codes(s) do
		if (c >= 65 and c <= 90) or (c >= 0x410 and c <= 0x42F) then c = c + 32 elseif c == 0x401 then c = 0x451 end
		out[#out + 1] = utf8.char(c)
	end
	return table.concat(out)
end
local function sentence(s) -- "БЕГ И ПРЫЖОК" -> "Бег и прыжок"
	for _, c in utf8.codes(s) do
		if (c >= 97 and c <= 122) or (c >= 0x430 and c <= 0x451) then return s end
	end
	local low, first = lower(s), utf8.offset(s, 2) or (#s + 1)
	return s:sub(1, first - 1) .. low:sub(first)
end

---------------------------------------------------------------- Векторные иконки (сетка 24×24, без ассетов)
-- L линия, C окружность, D точка, R прямоугольник, P капсула
local ICONS = {
	target = "C12 12 8 L12 1 12 7 L12 17 12 23 L1 12 7 12 L17 12 23 12",
	grid = "R3 3 8 8 R13 3 8 8 R3 13 8 8 R13 13 8 8",
	star = "L12 3 14.6 9 L14.6 9 21 9.6 L21 9.6 16.2 14 L16.2 14 17.6 20.5 L17.6 20.5 12 17.2 L12 17.2 6.4 20.5 L6.4 20.5 7.8 14 L7.8 14 3 9.6 L3 9.6 9.4 9 L9.4 9 12 3",
	user = "C12 8 4.5 P4 15 16 7",
	up = "L12 20 12 4 L12 4 5 11 L12 4 19 11",
	sliders = "L3 7 21 7 D9 7 3 L3 17 21 17 D15 17 3",
	info = "C12 12 10 L12 11 12 17 D12 7.5 1.4",
	eye = "P2 6 20 12 D12 12 3",
	flag = "L5 3 5 21 R5 4 14 9",
	tree = "L12 2 5 11 L5 11 19 11 L19 11 12 2 L12 9 4 18 L4 18 20 18 L20 18 12 9 L12 18 12 22",
	zap = "L13 2 4 14 L4 14 11 14 L11 14 10 22 L10 22 20 10 L20 10 13 10 L13 10 13 2",
	check = "R3 3 18 18 L7 12 11 16 L11 16 17 8",
	cube = "R3 8 13 13 L3 8 8 3 L8 3 21 3 L21 3 16 8 L21 3 21 16 L21 16 16 21",
	search = "C10 10 7 L15 15 21 21",
	x = "L6 6 18 18 L18 6 6 18",
	minus = "L5 12 19 12",
	max = "R5 5 14 14",
	restore = "R4 9 11 11 L9 5 19 5 L19 5 19 15",
}
local TAB_ICONS = { Games = "grid", Favorites = "star", Player = "user", Updates = "up", Combat = "target", Render = "eye", Visual = "eye", Movement = "zap", Skins = "star", Settings = "sliders", About = "info",
	ESP = "eye", Misc = "sliders", Tower = "flag", Forest = "tree", Auto = "zap", ["Auto Farm"] = "zap", Quests = "check", ["Auto Build"] = "cube", Main = "grid" }
local function icon(parent, name, size, color, z)
	z = z or 2
	local holder = frame(parent, { Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, ZIndex = z })
	local k, t, fills, lines = size / 24, math.max(1.5, size * 0.095), {}, {}
	local function part(x, y, w, h, radius, filled, rot)
		local f = frame(holder, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
			Rotation = rot or 0, BackgroundColor3 = color, BackgroundTransparency = filled and 0 or 1, ZIndex = z })
		corner(f, radius)
		if filled then fills[#fills + 1] = f else lines[#lines + 1] = stroke(f, color, t) end
	end
	for op, args in string.gmatch(ICONS[name] or ICONS.grid, "(%u)([^%u]+)") do
		local a = {}
		for n in string.gmatch(args, "[%d%.]+") do a[#a + 1] = tonumber(n) * k end
		if op == "L" then
			local dx, dy = a[3] - a[1], a[4] - a[2]
			local len, w, h, rot = math.sqrt(dx * dx + dy * dy) + t, t, t, 0
			if math.abs(dx) < 0.01 then h = len elseif math.abs(dy) < 0.01 then w = len else w, rot = len, math.deg(math.atan2(dy, dx)) end
			part((a[1] + a[3]) / 2, (a[2] + a[4]) / 2, w, h, math.ceil(t / 2), true, rot)
		elseif op == "D" then part(a[1], a[2], a[3] * 2, a[3] * 2, math.ceil(a[3]), true)
		elseif op == "C" then part(a[1], a[2], a[3] * 2 - t, a[3] * 2 - t, math.ceil(a[3]), false)
		else part(a[1] + a[3] / 2, a[2] + a[4] / 2, a[3] - t, a[4] - t, op == "P" and math.ceil(a[4] / 2) or 1, false) end
	end
	return holder, function(c)
		for _, f in ipairs(fills) do f.BackgroundColor3 = c end
		for _, s in ipairs(lines) do s.Color = c end
	end
end

---------------------------------------------------------------- Картинки из репозитория
local function isImage(d) return type(d) == "string" and (d:sub(2, 4) == "PNG" or d:sub(1, 2) == "\255\216") end
local shared = getgenv and getgenv() or _G
local function pending(n) shared.MummyPending = math.max(0, (shared.MummyPending or 0) + n) end -- экран загрузки ждёт ноль
local function preload(img) pcall(function() game:GetService("ContentProvider"):PreloadAsync({ img }) end) end

local function applyAsset(img, rel, onOk)
	local get = getcustomasset or getsynasset
	if not (get and writefile and isfile and readfile) then return end
	pending(1)
	task.spawn(function()
		local path = "HubREZ_" .. rel:gsub("[/\\]", "_")
		local function download()
			for try = 1, 3 do
				local ok, data = pcall(function() return game:HttpGet(GITHUB_RAW .. rel) end)
				if ok and isImage(data) then pcall(writefile, path, data) return true end
				task.wait(try)
			end
		end
		local cached = false
		pcall(function()
			cached = isfile(path) and isImage(readfile(path)) -- в кэш мог попасть текст «404: Not Found»
			if not cached and not download() then return end
			local asset = get(path)
			if asset and img.Parent then
				img.Image = asset
				preload(img)
				if onOk then onOk() end
			end
		end)
		pending(-1)
		if cached then download() end -- обновлённая картинка появится при следующем запуске
	end)
end

---------------------------------------------------------------- Перетаскивание (одно подключение на всё окно)
local active
local function stopDrag()
	local a = active
	active = nil
	if a and a.stop then a.stop() end
end
local function drag(input, move, stop)
	stopDrag()
	active = { input = input, move = move, stop = stop }
end
track(UserInputService.InputChanged:Connect(function(i)
	if not active then return end
	if i == active.input or (i.UserInputType == Enum.UserInputType.MouseMovement and active.input.UserInputType == Enum.UserInputType.MouseButton1) then
		active.move(i.Position)
	end
end))
track(UserInputService.InputEnded:Connect(function(i)
	if active and (i == active.input or (isPress(i) and i.UserInputType ~= Enum.UserInputType.Touch)) then stopDrag() end
end))
local function makeDraggable(handle, target, onTap)
	handle.InputBegan:Connect(function(input)
		if not isPress(input) then return end
		local start, from, moved = input.Position, target.Position, false
		drag(input, function(p)
			local dx, dy, vp = p.X - start.X, p.Y - start.Y, camera.ViewportSize
			if math.abs(dx) + math.abs(dy) > 6 then moved = true end
			if not moved then return end
			local keep = target:IsA("TextButton") and target.AbsoluteSize.X + 6 or 40
			local sx, sy = from.X.Scale, from.Y.Scale -- не даём утащить окно за край экрана
			target.Position = UDim2.new(sx, math.clamp(from.X.Offset + dx, -sx * vp.X + 10, (1 - sx) * vp.X - keep),
				sy, math.clamp(from.Y.Offset + dy, -sy * vp.Y + 10, (1 - sy) * vp.Y - keep))
		end, function() if not moved and onTap then onTap() end end)
	end)
end

---------------------------------------------------------------- Окно
local GUI_NAME = CFG.guiName or "REZ"
local function getContainers()
	local list = {}
	pcall(function() if gethui then list[#list + 1] = gethui() end end)
	pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
	pcall(function() list[#list + 1] = player:FindFirstChildOfClass("PlayerGui") end)
	return list
end
for _, c in ipairs(getContainers()) do
	pcall(function() local old = c:FindFirstChild(GUI_NAME) if old then old:Destroy() end end)
end
local gui = new("ScreenGui", { Name = GUI_NAME, ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = CFG.displayOrder or 999 })
pcall(function() if syn and syn.protect_gui then syn.protect_gui(gui) end end)
if not pcall(function() gui.Parent = gethui() end) then
	if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then gui.Parent = player:WaitForChild("PlayerGui") end
end

local ui = { trans = 0 }
if type(Settings) == "table" and type(Settings.MenuTransparency) == "number" then ui.trans = Settings.MenuTransparency end

local root = frame(gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(WIN_W, WIN_H), BackgroundTransparency = 1 })
local uiScale = new("UIScale", {}, root)
local big = false
local function updateScale()
	local vp = camera.ViewportSize
	local w, h = big and BIG_W or WIN_W, big and BIG_H or WIN_H
	uiScale.Scale = math.clamp(math.min(vp.X * 0.94 / w, vp.Y * 0.9 / h), 0.45, 1.15)
end
updateScale()
track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() camera = workspace.CurrentCamera or camera updateScale() end))

local body = frame(root, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local anim = new("UIScale", {}, body)
for i = 1, 4 do -- мягкая тень
	local s = frame(body, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 5), Size = UDim2.new(1, i * 7, 1, i * 7),
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.82 + i * 0.033, ZIndex = 0 })
	corner(s, 18 + i * 3)
end
local win = frame(body, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = ui.trans / 100, ClipsDescendants = true, Active = true, ZIndex = 1 })
corner(win, 18)
gradient(win, C.bg2, C.bg, 50)
gradient(stroke(win, WHITE, 1.5, 0.3), C.acc2, C.line, 60)

local header = frame(win, { Size = UDim2.new(1, 0, 0, HEAD_H), BackgroundTransparency = 1, Active = true })
makeDraggable(header, root)
if CFG.mummy then -- диагональные полосы, как на аватарке, и два перехлёстнутых бинта под шапкой
	local stripes = frame(win, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = acc2C, ZIndex = 0 })
	corner(stripes, 18)
	local keys = { NumberSequenceKeypoint.new(0, 1) }
	for i = 0, 3 do
		local a = 0.06 + i * 0.25
		for _, k in ipairs({ { a, 1 }, { a + 0.001, 0.965 }, { a + 0.11, 0.965 }, { a + 0.111, 1 } }) do
			keys[#keys + 1] = NumberSequenceKeypoint.new(k[1], k[2])
		end
	end
	keys[#keys + 1] = NumberSequenceKeypoint.new(1, 1)
	new("UIGradient", { Transparency = NumberSequence.new(keys), Rotation = 45 }, stripes)
	for i, rot in ipairs({ 0.6, -0.5 }) do
		frame(win, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, HEAD_H - 5 + i * 2), Size = UDim2.new(1, -28, 0, 2),
			Rotation = rot, BackgroundColor3 = acc2C, BackgroundTransparency = 0.45 + i * 0.15 })
	end
end
local logo = new("ImageLabel", { Position = UDim2.fromOffset(14, 10), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = C.acc, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = "" }, header)
corner(logo, 12)
local logoPh = label(logo, utf8.char(utf8.codepoint(CFG.name or "M", 1)), 18, C.onAcc, true)
logoPh.Size, logoPh.TextXAlignment = UDim2.fromScale(1, 1), Center
applyAsset(logo, CFG.icon or "gameimages/mummy.png", function() logoPh.Visible = false logo.BackgroundTransparency = 1 end)
local titleText = CFG.name or "MummyHub"
local title = label(header, titleText, 17, C.txt, true)
title.Position, title.Size = UDim2.fromOffset(62, 11), UDim2.fromOffset(230, 20)
local sub = label(header, CFG.subtitle or "", 11, C.mut)
sub.Position, sub.Size = UDim2.fromOffset(62, 32), UDim2.new(1, -200, 0, 14)
local titleW = #titleText * 10
pcall(function() titleW = TextService:GetTextSize(titleText, 17, Enum.Font.GothamBold, Vector2.new(400, 30)).X end)
local chip = label(header, "v" .. tostring(VERSION), 10, C.onAcc, true)
chip.Position, chip.Size, chip.TextXAlignment = UDim2.fromOffset(70 + titleW, 12), UDim2.fromOffset(34, 17), Center
chip.BackgroundTransparency, chip.BackgroundColor3 = CFG.mummy and 0 or 0.6, C.acc
corner(chip, 8)

local function winBtn(name, index, hot)
	local b = button(header, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12 - index * 34, 0.5, 0), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, ZIndex = 5 })
	corner(b, 9)
	local ic = icon(b, name, 14, C.txt, 6)
	ic.Position = UDim2.fromOffset(8, 8)
	b.MouseEnter:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = hot, BackgroundTransparency = 0.2 }) end)
	b.MouseLeave:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = WHITE, BackgroundTransparency = 0.93 }) end)
	return b, ic
end
local closeBtn = winBtn("x", 0, C.red)
local maxBtn, maxIcon = winBtn("max", 1, C.acc)
local restoreIcon = icon(maxBtn, "restore", 14, C.txt, 6)
restoreIcon.Position, restoreIcon.Visible = UDim2.fromOffset(8, 8), false
local minBtn = winBtn("minus", 2, C.acc)
maxBtn.MouseButton1Click:Connect(function()
	big = not big
	maxIcon.Visible, restoreIcon.Visible = not big, big
	root.Position = UDim2.fromScale(0.5, 0.5)
	tween(root, TI, { Size = UDim2.fromOffset(big and BIG_W or WIN_W, big and BIG_H or WIN_H) })
	updateScale()
end)

---------------------------------------------------------------- Сайдбар
local side = frame(win, { Position = UDim2.fromOffset(10, HEAD_H), Size = UDim2.new(0, SIDE_W - 10, 1, -HEAD_H - 10), BackgroundTransparency = 1 })
local searchBg = frame(side, { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92 })
corner(searchBg, 10)
stroke(searchBg, WHITE, 1, 0.92)
icon(searchBg, "search", 14, C.mut).Position = UDim2.fromOffset(11, 10)
local searchBox = new("TextBox", { Position = UDim2.fromOffset(33, 0), Size = UDim2.new(1, -38, 1, 0), BackgroundTransparency = 1, Text = "", PlaceholderText = "Поиск",
	PlaceholderColor3 = C.mut, TextColor3 = C.txt, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Left, ClearTextOnFocus = false }, searchBg)

local tabArea = frame(side, { Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 1, -96), BackgroundTransparency = 1 })
local indicator = frame(tabArea, { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = C.acc, BackgroundTransparency = 0.72, Visible = false, ZIndex = 0 })
corner(indicator, 10)
stroke(indicator, C.acc2, 1, 0.65)
local mark = frame(indicator, { Position = UDim2.fromOffset(0, 9), Size = UDim2.fromOffset(3, 16), BackgroundColor3 = C.acc2 })
corner(mark, 2)
local tabList = frame(tabArea, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 })
new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)

local profile = frame(side, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = WHITE, BackgroundTransparency = 0.94 })
corner(profile, 12)
local avatar = new("ImageLabel", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = C.off, BorderSizePixel = 0, Image = "" }, profile)
corner(avatar, 16)
stroke(avatar, C.acc2, 1.5, 0.3)
avatar.Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150"
pending(1)
task.spawn(function() preload(avatar) pending(-1) end)
local who = label(profile, player.DisplayName, 12, C.txt, true)
who.Position, who.Size, who.TextTruncate, who.RichText = UDim2.fromOffset(47, 9), UDim2.new(1, -52, 0, 15), Enum.TextTruncate.AtEnd, false
local tag = label(profile, "@" .. player.Name, 10, C.mut)
tag.Position, tag.Size, tag.TextTruncate, tag.RichText = UDim2.fromOffset(47, 25), UDim2.new(1, -52, 0, 13), Enum.TextTruncate.AtEnd, false

local panel = frame(win, { Position = UDim2.fromOffset(SIDE_W + 8, HEAD_H), Size = UDim2.new(1, -SIDE_W - 18, 1, -HEAD_H - 10), BackgroundColor3 = WHITE, BackgroundTransparency = 0.95, ClipsDescendants = true })
corner(panel, 14)
local empty = label(panel, "Ничего не найдено", 13, C.mut)
empty.Size, empty.TextXAlignment, empty.Visible = UDim2.new(1, 0, 0, 60), Center, false

---------------------------------------------------------------- Страницы, вкладки, поиск
local pages, pageData, tabs, tabOrder, current = {}, {}, {}, {}, nil
local function matches(item, q) return q == "" or string.find(item.key, q, 1, true) ~= nil end
local function refresh(page)
	local pd = pageData[page]
	if not pd then return end
	local q, shown = lower(searchBox.Text), 0
	for _, it in ipairs(pd.items) do
		local hit = matches(it, q)
		it.frame.Visible = hit and (q ~= "" or not it.group or it.group.open)
		if hit then shown = shown + 1 end
	end
	for _, g in ipairs(pd.groups) do g.header.Visible = q == "" end
	if page == current then empty.Visible = q ~= "" and shown == 0 end
	return shown
end
local function newPage(name)
	local p = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.acc2,
		ScrollBarImageTransparency = 0.4, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, p)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }, p)
	pages[name], pageData[p] = p, { items = {}, groups = {} }
	return p
end
local function selectTab(name)
	local page = pages[name]
	if not page then return end
	current = page
	for n, p in pairs(pages) do p.Visible = n == name end
	for n, t in pairs(tabs) do
		local on = n == name
		t.text.TextColor3 = on and C.txt or C.mut
		t.paint(on and C.acc2 or C.mut)
		if on then
			local pos = UDim2.fromOffset(0, (t.index - 1) * 37)
			if indicator.Visible then tween(indicator, TI, { Position = pos }) else indicator.Position, indicator.Visible = pos, true end
		end
	end
	page.Position = UDim2.fromOffset(0, 10)
	tween(page, TI, { Position = UDim2.fromOffset(0, 0) })
	refresh(page)
end
local function newTab(name, text)
	local index = #tabOrder + 1
	local b = button(tabList, { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1, LayoutOrder = index })
	local ic, paint = icon(b, TAB_ICONS[name] or "grid", 16, C.mut)
	ic.Position = UDim2.fromOffset(12, 9)
	local t = label(b, text or name, 12, C.mut, true)
	t.Position, t.Size, t.TextTruncate, t.ZIndex = UDim2.fromOffset(37, 0), UDim2.new(1, -40, 1, 0), Enum.TextTruncate.AtEnd, 2
	tabs[name], tabOrder[index] = { button = b, text = t, paint = paint, index = index }, name
	b.MouseButton1Click:Connect(function() selectTab(name) end)
	return b
end
track(searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q, found = lower(searchBox.Text), {}
	for _, n in ipairs(tabOrder) do
		local hit = q == ""
		for _, it in ipairs(pageData[pages[n]] and pageData[pages[n]].items or {}) do
			if matches(it, q) then hit = true break end
		end
		found[n] = hit
		tabs[n].text.TextTransparency = hit and 0 or 0.6
	end
	-- на открытой вкладке пусто — переходим туда, где есть совпадения
	for n, p in pairs(pages) do
		if p == current and not found[n] then
			for _, other in ipairs(tabOrder) do
				if found[other] then selectTab(other) return end
			end
		end
	end
	if current then refresh(current) end
end))

local function register(page, f, key)
	local pd = pageData[page]
	if pd then pd.items[#pd.items + 1] = { frame = f, key = lower(key or ""), group = pd.group } end
end
ui.register = register
ui.refresh = refresh
ui.clearPage = function(page)
	for _, c in ipairs(page:GetChildren()) do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	pageData[page] = { items = {}, groups = {} }
end

---------------------------------------------------------------- Элементы управления
local function section(page, text)
	local pd = pageData[page]
	local h = button(page, { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = nextOrder() })
	local l = label(h, sentence(text), 13, C.acc2, true)
	l.Position, l.Size = UDim2.fromOffset(4, 2), UDim2.new(1, -32, 1, 0)
	if not pd then return h end
	local sign = label(h, "−", 16, C.mut, true)
	sign.AnchorPoint, sign.Position, sign.Size, sign.TextXAlignment = Vector2.new(1, 0), UDim2.new(1, -4, 0, 2), UDim2.fromOffset(20, 22), Center
	local g = { open = true, header = h }
	pd.groups[#pd.groups + 1], pd.group = g, g
	h.MouseButton1Click:Connect(function()
		g.open = not g.open
		sign.Text = g.open and "−" or "+"
		refresh(page)
	end)
	return h
end
local function card(parent, h, key)
	local f = frame(parent, { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = WHITE, BackgroundTransparency = 0.93, LayoutOrder = nextOrder() })
	corner(f, 12)
	stroke(f, WHITE, 1, 0.91)
	register(parent, f, key)
	return f
end
local function hover(hit, row)
	hit.MouseEnter:Connect(function() tween(row, TI_FAST, { BackgroundTransparency = 0.89 }) end)
	hit.MouseLeave:Connect(function() tween(row, TI_FAST, { BackgroundTransparency = 0.93 }) end)
end
local function titles(row, text, subtext, rightPad)
	local two = subtext and subtext ~= ""
	local t = label(row, text, 13, C.txt, true)
	t.Position, t.Size, t.TextTruncate = UDim2.fromOffset(14, two and 10 or 0), UDim2.new(1, -rightPad - 14, 0, two and 17 or 44), Enum.TextTruncate.AtEnd
	if two then
		local s = label(row, subtext, 11, C.mut)
		s.Position, s.Size, s.TextTruncate = UDim2.fromOffset(14, 29), UDim2.new(1, -rightPad - 14, 0, 15), Enum.TextTruncate.AtEnd
	end
end
local function rowCard(parent, text, subtext)
	return card(parent, (subtext and subtext ~= "") and 54 or 44, text .. " " .. (subtext or ""))
end
local function toggleCore(parent, text, subtext, initial, apply, rightPad)
	local row = rowCard(parent, text, subtext)
	titles(row, text, subtext, rightPad or 64)
	local sw = frame(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(40, 22), BackgroundColor3 = C.off })
	corner(sw, 11)
	local knob = frame(sw, { Position = UDim2.fromOffset(3, 3), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = WHITE })
	corner(knob, 8)
	local state = initial and true or false
	local function render(i)
		tween(sw, i, { BackgroundColor3 = state and C.acc or C.off })
		tween(knob, i, { Position = UDim2.fromOffset(state and 21 or 3, 3), BackgroundColor3 = state and C.onAcc or WHITE })
	end
	render(info(0))
	local hit = button(row, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
	hover(hit, row)
	hit.MouseButton1Click:Connect(function() state = not state render(TI) apply(state) end)
	return row, function(v) state = v and true or false render(TI) end
end
local function newToggle(parent, text, subtext, key, onChange)
	local hasColor = CFG.colors ~= nil and CFG.colors[key] ~= nil
	local row, setter = toggleCore(parent, text, subtext, Settings[key], function(s)
		Settings[key] = s
		if saveSettings then saveSettings() end
		if onChange then onChange(s) end
		if CFG.onChanged then CFG.onChanged(key, s) end
	end, hasColor and 100 or 64)
	if hasColor then
		local palette, idx = CFG.palette or {}, 1
		for i, c in ipairs(palette) do if c == CFG.colors[key] then idx = i end end
		local sw = button(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -62, 0.5, 0), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = CFG.colors[key], ZIndex = 4 })
		corner(sw, 7)
		stroke(sw, WHITE, 1.5, 0.6)
		sw.MouseButton1Click:Connect(function()
			if #palette == 0 then return end
			idx = idx % #palette + 1
			CFG.colors[key] = palette[idx]
			sw.BackgroundColor3 = palette[idx]
			if saveSettings then saveSettings() end
			if CFG.onChanged then CFG.onChanged(key .. "Color", palette[idx]) end
		end)
	end
	return row, setter
end
local function sliderCore(parent, text, min, max, initial, suffix, step, apply)
	step = step or 1
	local row = card(parent, 56, text)
	local t = label(row, text, 13, C.txt, true)
	t.Position, t.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -100, 0, 17)
	local val = label(row, "", 12, C.acc2, true)
	val.AnchorPoint, val.Position, val.Size, val.TextXAlignment = Vector2.new(1, 0), UDim2.new(1, -14, 0, 9), UDim2.fromOffset(80, 17), Right
	local line = frame(row, { Position = UDim2.fromOffset(16, 37), Size = UDim2.new(1, -32, 0, 6), BackgroundColor3 = C.off })
	corner(line, 3)
	local fill = frame(line, { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE })
	corner(fill, 3)
	gradient(fill, C.acc, C.acc2)
	local knob = frame(line, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = WHITE, ZIndex = 2 })
	corner(knob, 6)
	stroke(knob, C.acc, 2.5)
	local value = math.clamp(initial or min, min, max)
	local function render()
		local a = max > min and (value - min) / (max - min) or 0
		fill.Size, knob.Position = UDim2.new(a, 0, 1, 0), UDim2.new(a, 0, 0.5, 0)
		val.Text = tostring(value) .. (suffix or "")
	end
	render()
	local function setX(x)
		local a = math.clamp((x - line.AbsolutePosition.X) / math.max(line.AbsoluteSize.X, 1), 0, 1)
		local v = math.clamp(math.floor((min + (max - min) * a) / step + 0.5) * step, min, max)
		if v ~= value then value = v render() apply(v) end
	end
	local hit = button(row, { Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, ZIndex = 4 })
	hover(hit, row)
	hit.InputBegan:Connect(function(i)
		if not isPress(i) then return end
		local sf = parent:IsA("ScrollingFrame") and parent or parent:FindFirstAncestorOfClass("ScrollingFrame")
		if sf then sf.ScrollingEnabled = false end
		drag(i, function(p) setX(p.X) end, function() if sf then sf.ScrollingEnabled = true end end)
		setX(i.Position.X)
	end)
	return row, function(nv) value = math.clamp(nv, min, max) render() end
end
local function newSlider(parent, text, key, min, max, suffix, step)
	step = step or ((max - min) >= 200 and 10 or 1)
	return sliderCore(parent, text, min, max, Settings[key], suffix or "", step, function(v)
		Settings[key] = v
		if saveSettings then saveSettings() end
		if key == "MenuTransparency" then ui.setTransparency(v) end
		if CFG.onChanged then CFG.onChanged(key, v) end
	end)
end
local function buttonCore(parent, text, subtext, btnText, onClick)
	local row = rowCard(parent, text, subtext)
	titles(row, text, subtext, 124)
	local b = button(row, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(100, 30),
		BackgroundColor3 = C.acc, Text = btnText, TextColor3 = C.onAcc, Font = Enum.Font.GothamBold, TextSize = 12 })
	corner(b, 9)
	b.MouseEnter:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = C.acc:Lerp(C.acc2, 0.6) }) end)
	b.MouseLeave:Connect(function() tween(b, TI_FAST, { BackgroundColor3 = C.acc }) end)
	b.MouseButton1Click:Connect(function() onClick(b) end)
	return b
end
local function newButton(parent, text, subtext, btnText, onClick) return buttonCore(parent, text, subtext, btnText, onClick) end
local function flash(btn, text)
	local old = btn:GetAttribute("label")
	if not old then old = btn.Text btn:SetAttribute("label", old) end
	btn.Text = text
	task.delay(1.6, function()
		if btn.Parent and btn.Text == text then btn.Text = old btn:SetAttribute("label", nil) end
	end)
end
local function Status(page, text)
	local row = card(page, 36, "")
	local dot = frame(row, { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = C.acc2 })
	corner(dot, 4)
	stroke(dot, C.acc2, 3, 0.75)
	local l = label(row, text, 12, C.txt)
	l.Position, l.Size, l.TextTruncate = UDim2.fromOffset(32, 0), UDim2.new(1, -40, 1, 0), Enum.TextTruncate.AtEnd
	return function(t) if l.Text ~= t then l.Text = t end end
end
local function Progress(page, text)
	local row = card(page, 56, text)
	local t = label(row, text, 13, C.txt, true)
	t.Position, t.Size = UDim2.fromOffset(14, 9), UDim2.new(1, -90, 0, 17)
	local pct = label(row, "0%", 12, C.acc2, true)
	pct.AnchorPoint, pct.Position, pct.Size, pct.TextXAlignment = Vector2.new(1, 0), UDim2.new(1, -14, 0, 9), UDim2.fromOffset(60, 17), Right
	local line = frame(row, { Position = UDim2.fromOffset(14, 36), Size = UDim2.new(1, -28, 0, 7), BackgroundColor3 = C.off })
	corner(line, 4)
	local fill = frame(line, { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = WHITE })
	corner(fill, 4)
	gradient(fill, C.acc, C.acc2)
	local last
	return function(p)
		p = math.clamp(p, 0, 100)
		if p == last then return end
		last = p
		tween(fill, TI_FAST, { Size = UDim2.new(p / 100, 0, 1, 0) })
		pct.Text = math.floor(p) .. "%"
	end
end
local function Dropdown(page, text, getOptions, cb)
	local HEAD = 54
	local box = card(page, HEAD, text)
	box.ClipsDescendants = true
	local head = button(box, { Size = UDim2.new(1, 0, 0, HEAD), BackgroundTransparency = 1 })
	local t = label(head, text, 13, C.txt, true)
	t.Position, t.Size = UDim2.fromOffset(14, 10), UDim2.new(1, -60, 0, 17)
	local valueL = label(head, "Не выбрано", 11, C.acc2)
	valueL.Position, valueL.Size = UDim2.fromOffset(14, 29), UDim2.new(1, -60, 0, 15)
	local sign = label(head, "+", 18, C.mut, true)
	sign.AnchorPoint, sign.Position, sign.Size, sign.TextXAlignment = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0), UDim2.fromOffset(24, 24), Center
	local list = new("ScrollingFrame", { Position = UDim2.fromOffset(8, HEAD), Size = UDim2.new(1, -16, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, ScrollBarImageColor3 = C.acc2, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new() }, box)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local open = false
	local function setOpen(v)
		open = v
		local n = 0
		if v then
			for _, c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
			for i, o in ipairs(getOptions()) do
				local b = button(list, { Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = WHITE, BackgroundTransparency = 0.92, Text = o.label, TextColor3 = C.txt,
					Font = Enum.Font.GothamBold, TextSize = 12, LayoutOrder = i })
				corner(b, 9)
				b.MouseButton1Click:Connect(function() valueL.Text = o.label cb(o.value) setOpen(false) end)
				n = i
			end
		end
		local h = math.min(n * 34, 136)
		list.Size = UDim2.new(1, -16, 0, h)
		sign.Text = v and "−" or "+"
		tween(box, TI, { Size = UDim2.new(1, 0, 0, v and (HEAD + h + 8) or HEAD) })
	end
	head.MouseButton1Click:Connect(function() setOpen(not open) end)
	return function(txt) valueL.Text = txt end
end

---------------------------------------------------------------- Уведомления
local toasts = frame(gui, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -12), Size = UDim2.new(0, 260, 1, -24), BackgroundTransparency = 1, ZIndex = 60 })
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom }, toasts)
local live = {}
local function notify(text, color, heading)
	local col = color or C.acc2
	local th = 16
	pcall(function() th = TextService:GetTextSize((tostring(text):gsub("<[^>]+>", "")), 12, Enum.Font.GothamMedium, Vector2.new(218, 1000)).Y end)
	local top = heading and 29 or 12
	local t = frame(toasts, { Size = UDim2.fromOffset(260, th + top + 14), BackgroundColor3 = C.card, BackgroundTransparency = 0.04, LayoutOrder = nextOrder(), ClipsDescendants = true })
	corner(t, 12)
	stroke(t, col, 1, 0.5)
	local sc = new("UIScale", { Scale = 0.85 }, t)
	local dot = frame(t, { Position = UDim2.fromOffset(13, heading and 13 or 15), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = col })
	corner(dot, 4)
	if heading then
		local h = label(t, heading, 12, col, true)
		h.Position, h.Size = UDim2.fromOffset(29, 9), UDim2.new(1, -40, 0, 16)
	end
	local b = label(t, tostring(text), 12, C.txt)
	b.Position, b.Size, b.TextWrapped, b.TextYAlignment = UDim2.fromOffset(29, top), UDim2.new(1, -40, 0, th), true, Enum.TextYAlignment.Top
	local bar = frame(t, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = col })
	tween(sc, TI_POP, { Scale = 1 })
	tween(bar, info(3.4, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) })
	live[#live + 1] = t
	if #live > 4 then table.remove(live, 1):Destroy() end
	task.delay(3.4, function()
		local i = table.find(live, t)
		if i then table.remove(live, i) t:Destroy() end
	end)
end

---------------------------------------------------------------- Сворачивание в кружок
local bubble = button(gui, { Position = UDim2.new(0, 16, 0.4, 0), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = C.acc, Visible = false, ZIndex = 50,
	Text = "M", TextColor3 = C.onAcc, Font = Enum.Font.GothamBold, TextSize = 17 })
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bubble)
stroke(bubble, C.acc2, 2.5, 0.25)
local bubbleScale = new("UIScale", {}, bubble)
local bubbleImg = new("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "" }, bubble)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, bubbleImg)
applyAsset(bubbleImg, "gameimages/mummy.png", function() bubble.Text, bubble.BackgroundColor3 = "", BLACK end)
-- размер кружка под экран: телефон ~50, планшет ~70, ПК до 96
local function sizeBubble()
	local vp = camera.ViewportSize
	local s = math.clamp(math.floor(math.min(vp.X, vp.Y) * 0.09), 50, 96)
	bubble.Size, bubble.TextSize = UDim2.fromOffset(s, s), math.floor(s * 0.34)
end
sizeBubble()
track(gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeBubble))
local hidden, suspended, token = false, false, 0
local function showWin()
	token = token + 1
	root.Visible = true
	anim.Scale = 0.88
	tween(anim, TI_POP, { Scale = 1 })
end
local function hideWin(after)
	token = token + 1
	local mine = token
	tween(anim, TI_FAST, { Scale = 0.88 })
	task.delay(0.13, function()
		if token ~= mine then return end -- окно успели открыть снова
		root.Visible = false
		if after then after() end
	end)
end
local function setHidden(v)
	if suspended then return end
	hidden = v
	if v then
		hideWin(function()
			bubble.Visible, bubbleScale.Scale = true, 0.4
			tween(bubbleScale, TI_POP, { Scale = 1 })
		end)
	else
		bubble.Visible = false
		showWin()
	end
end
local function isHidden() return hidden end
ui.suspend = function(v)
	suspended, bubble.Visible = v, false
	if v then hideWin() else hidden = false showWin() end
end
ui.setTransparency = function(v) ui.trans = v win.BackgroundTransparency = v / 100 end
ui.playClose = function(after) bubble.Visible = false hideWin(after) end
makeDraggable(bubble, bubble, function() setHidden(false) end)
minBtn.MouseButton1Click:Connect(function() setHidden(true) end)
if shared.MummyHold then -- идёт экран загрузки: окно появится, когда он пропадёт
	gui.Enabled = false
	table.insert(shared.MummyHold, function() if gui.Parent then gui.Enabled = true showWin() end end)
else
	showWin()
end

---------------------------------------------------------------- Вкладка Player (общая для всех скриптов)
local function movement(page, opts)
	opts = opts or {}
	local P = opts.state or {}
	for k, v in pairs({ Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60, Noclip = false, InfJump = false, Gravity = false, GravityValue = 80 }) do
		if P[k] == nil then P[k] = v end
	end
	local walk, jump, grav, flyBV, flyBG, controls, partsOf
	local partsAt, parts, solid, conns, flyBtns = 0, {}, {}, {}, {}
	local upHeld, downHeld = false, false
	local function on(signal, fn)
		local c = signal:Connect(fn)
		conns[#conns + 1] = c
		track(c)
	end
	local function getChar()
		local ch = player.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		return ch, hum, ch and ch:FindFirstChild("HumanoidRootPart")
	end
	pcall(function()
		local ch = player.Character
		for _, d in ipairs(ch and ch:GetDescendants() or {}) do
			if d.Name:find("_Fly", 1, true) then d:Destroy() end
		end
	end)
	task.spawn(function()
		local pm = player:FindFirstChild("PlayerScripts") and player.PlayerScripts:FindFirstChild("PlayerModule")
		if pm then pcall(function() controls = require(pm):GetControls() end) end
	end)
	-- возвращаем значения, которые были в игре перед включением функции
	local function restoreSpeed() if walk and walk[1].Parent then walk[1].WalkSpeed = walk[2] end walk = nil end
	local function restoreJump() if jump and jump[1].Parent then jump[1].UseJumpPower, jump[1].JumpPower = jump[2], jump[3] end jump = nil end
	local function restoreGravity() if grav then workspace.Gravity = grav grav = nil end end
	local function restoreCollide()
		for p in pairs(solid) do if p.Parent then p.CanCollide = true end end
		solid, partsOf = {}, nil
	end
	local function flyStop()
		if not flyBV then return end
		flyBV:Destroy()
		if flyBG then flyBG:Destroy() end
		flyBV, flyBG = nil, nil
		local _, hum, hrp = getChar()
		if hum then hum.PlatformStand = false hum:ChangeState(Enum.HumanoidStateType.GettingUp) end
		if hrp then hrp.AssemblyLinearVelocity = Vector3.zero end
	end
	local function moveVector(hum, cf)
		if controls then
			local ok, v = pcall(function() return controls:GetMoveVector() end)
			if ok and typeof(v) == "Vector3" then return v end
		end
		local r = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit
		local f = Vector3.new(0, 1, 0):Cross(r)
		return Vector3.new(hum.MoveDirection:Dot(r), 0, -hum.MoveDirection:Dot(f))
	end
	if UserInputService.TouchEnabled then
		for i, text in ipairs({ "▲ Вверх", "▼ Вниз" }) do
			local b = button(gui, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.34 + i * 0.1, 0), Size = UDim2.fromOffset(78, 36),
				BackgroundColor3 = C.card, BackgroundTransparency = 0.2, Text = text, TextColor3 = C.txt, Font = Enum.Font.GothamBold, TextSize = 12, Visible = false, ZIndex = 40 })
			corner(b, 12)
			stroke(b, C.acc2, 1.4, 0.3)
			local function hold(v) if i == 1 then upHeld = v else downHeld = v end end
			b.InputBegan:Connect(function(x) if isPress(x) then hold(true) end end)
			b.InputEnded:Connect(function(x) if isPress(x) then hold(false) end end)
			flyBtns[i] = b
		end
	end
	local function showFly(v)
		for _, b in ipairs(flyBtns) do b.Visible = v end
		if not v then upHeld, downHeld = false, false end
	end

	on(RunService.Heartbeat, function()
		local ch, hum, hrp = getChar()
		if not hum then return end
		if P.Speed then
			if not walk or walk[1] ~= hum then walk = { hum, hum.WalkSpeed } end
			hum.WalkSpeed = P.SpeedValue
		end
		if P.Jump then
			if not jump or jump[1] ~= hum then jump = { hum, hum.UseJumpPower, hum.JumpPower } end
			hum.UseJumpPower, hum.JumpPower = true, P.JumpValue
		end
		if P.Gravity then
			grav = grav or workspace.Gravity
			workspace.Gravity = P.GravityValue
		end
		if P.Fly and hrp and hum.Health > 0 then
			if not flyBV or flyBV.Parent ~= hrp then
				flyStop()
				flyBV = new("BodyVelocity", { Name = "REZ_FlyBV", MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero }, hrp)
				flyBG = new("BodyGyro", { Name = "REZ_FlyBG", MaxTorque = Vector3.new(1e9, 1e9, 1e9), P = 2e4, D = 500, CFrame = hrp.CFrame }, hrp)
			end
			hum.PlatformStand = true
			local cf = workspace.CurrentCamera.CFrame
			local m = moveVector(hum, cf)
			local dir = cf.LookVector * -m.Z + cf.RightVector * m.X
			if upHeld or UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir = dir + Vector3.new(0, 1, 0) end
			if downHeld or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir = dir - Vector3.new(0, 1, 0) end
			flyBV.Velocity = dir.Magnitude > 0.05 and dir.Unit * P.FlySpeed or Vector3.zero
			flyBG.CFrame = cf
		end
	end)
	on(RunService.Stepped, function()
		local ch = player.Character
		if not (P.Noclip and ch) then return end
		if ch ~= partsOf or os.clock() - partsAt > 1 then -- список частей обновляем раз в секунду, а не каждый кадр
			partsOf, partsAt, parts = ch, os.clock(), {}
			for _, p in ipairs(ch:GetDescendants()) do
				if p:IsA("BasePart") then parts[#parts + 1] = p end
			end
		end
		for _, p in ipairs(parts) do
			if p.CanCollide then solid[p] = true p.CanCollide = false end
		end
	end)
	on(UserInputService.JumpRequest, function()
		local _, hum = getChar()
		if P.InfJump and hum and hum.Health > 0 then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end)
	pcall(function()
		local vu = game:GetService("VirtualUser")
		on(player.Idled, function() vu:CaptureController() vu:ClickButton2(Vector2.new()) end)
	end)

	local function save(k, v)
		P[k] = v
		if saveSettings and opts.state then saveSettings() end
	end
	local function tog(text, subtext, key, off)
		toggleCore(page, text, subtext, P[key], function(v) save(key, v) if not v and off then off() end end)
	end
	local function sld(text, key, min, max, step)
		sliderCore(page, text, min, max, P[key], "", step, function(v) save(key, v) end)
	end
	section(page, "Бег и прыжок")
	tog("Своя скорость", "Быстрее бегать", "Speed", restoreSpeed)
	sld("Скорость бега", "SpeedValue", 16, 250, 1)
	tog("Свой прыжок", "Прыгать выше", "Jump", restoreJump)
	sld("Сила прыжка", "JumpValue", 50, 350, 5)
	tog("Бесконечный прыжок", "Прыжок прямо в воздухе", "InfJump")
	section(page, "Полёт и стены")
	tog("Fly", "ПК: Space и Ctrl · телефон: кнопки справа", "Fly", function() flyStop() showFly(false) end)
	on(RunService.Heartbeat, function() if flyBtns[1] and flyBtns[1].Visible ~= P.Fly then showFly(P.Fly) end end)
	sld("Скорость полёта", "FlySpeed", 10, 250, 1)
	tog("Noclip", "Проходить сквозь стены", "Noclip", restoreCollide)
	tog("Своя гравитация", "Меньше — дольше в воздухе", "Gravity", restoreGravity)
	sld("Гравитация", "GravityValue", 0, 196, 1)

	return { state = P, stop = function()
		P.Speed, P.Jump, P.Fly, P.Noclip, P.InfJump, P.Gravity = false, false, false, false, false, false
		pcall(restoreSpeed) pcall(restoreJump) pcall(restoreGravity) pcall(restoreCollide) pcall(flyStop)
		for _, b in ipairs(flyBtns) do b:Destroy() end
		for _, c in ipairs(conns) do c:Disconnect() end
		flyBtns, conns = {}, {}
	end }
end

return {
	C = C, TI = TI, new = new, corner = corner, stroke = stroke, gradient = gradient, label = label, isPress = isPress, nextOrder = nextOrder,
	makeDraggable = makeDraggable, applyAsset = applyAsset, gui = gui, root = root, win = win, uiScale = uiScale, closeBtn = closeBtn, bubble = bubble,
	setHidden = setHidden, isHidden = isHidden, notify = notify, flash = flash, section = section, card = card, newPage = newPage, newTab = newTab,
	selectTab = selectTab, newToggle = newToggle, newSlider = newSlider, newButton = newButton, ui = ui, movement = movement,
	Tab = function(name) local p = newPage(name) newTab(name, name) return p end,
	Section = section,
	Toggle = function(page, text, subtext, default, cb) return toggleCore(page, text, subtext, default, cb) end,
	Slider = function(page, text, min, max, default, suffix, cb) return sliderCore(page, text, min, max, default, suffix, 1, cb) end,
	Button = function(page, text, subtext, btnText, onClick) return buttonCore(page, text, subtext, btnText, onClick) end,
	Status = Status, Progress = Progress, Dropdown = Dropdown,
}
end
