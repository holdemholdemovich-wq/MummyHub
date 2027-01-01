-- ============================================================
-- MummyHub — хаб скриптов (Games / Favorites / Execute / About)
-- Запускать в исполнителе (Delta и др.). Телефон + ПК.
-- ============================================================
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")

-- если хаб уже запущен, сначала полностью выгружаем старую копию (иначе её циклы, например Fly, продолжат работать)
local genv = (getgenv and getgenv()) or _G
if typeof(genv.HubREZ_Unload) == "function" then pcall(genv.HubREZ_Unload) end
genv.HubREZ_Unload = nil

---------------------------------------------------------------- НАСТРОЙКИ ХАБА
-- 1) Залей скрипты на GitHub и впиши СВОЙ ник и репозиторий:
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"

-- 2) (по желанию) ссылка на файл со списком игр, чтобы добавлять игры без правки хаба.
--    Файл должен возвращать такую же таблицу, как GAMES ниже: return { {...}, {...} }
local GAMES_LIST_URL = GITHUB_RAW .. "games.lua"  -- список игр лежит в репозитории

-- 3) Запасной список игр (копия games.lua). Основной список хаб берёт из games.lua в репозитории.
local GAMES = {
	{
		name = "One Armed Drivers",
		file = "OneArmedDrivers.lua",
		icon = "gameimages/onearmed.png",
		guiName = "OneArmedREZ",
		placeId = 118491569200856,
		status = "ok",
		about = "Меню для One Armed Drivers.\n\nЧто умеет:\n• Game: Auto Drive, No Crash с трафиком, No Grip Loss, топливо и урон\n• Lobby: Auto Retry, пропуск магазина\n• Visual: ESP машин, заправок, предметов\n• Player: скорость, прыжок, полёт\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Читы нарушают правила — есть риск бана.</font>",
	},
	{
		name = "Pistol Duels",
		file = "PistolDuels.lua",
		icon = "gameimages/pistolduels.png",
		guiName = "PistolDuelsREZ",
		placeId = 82835505740239,
		status = "ok",
		about = "Меню для Pistol Duels.\n\nЧто умеет:\n• Combat: аимбот с кругом FOV, Auto Fire, проверка стен, Team Check\n• Visual: ESP, скелеты, подсветка, боксы, ники, здоровье\n• Movement: BunnyHop\n• Skins: скинченджер (видно только тебе)\n• Player: скорость, прыжок, полёт, noclip\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Читы в матчах против людей нарушают правила — есть риск бана.</font>",
	},
	{
		name = "RoChess",
		file = "RoChess.lua",
		icon = "gameimages/rochess.png",
		guiName = "RoChessREZ",
		placeId = 130878180532794,
		status = "ok",
		about = "Меню для RoChess.\n\nЧто умеет:\n• Авто-игра: ходит за тебя ходами Stockfish\n• Подсказка: подсвечивает лучший ход\n• Настройка силы и паузы перед ходом\n• Работает через интернет-сервис Stockfish\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Читы в партиях против людей нарушают правила — есть риск бана.</font>",
	},
	{
		name = "The Button",
		file = "TheButton.lua",
		icon = "gameimages/thebutton.png",
		guiName = "TheButtonREZ",
		status = "ok", -- "ok" = работает, "updating" = обновляется (жёлтый), "down" = не работает (красный)
		placeId = 107828406309109,
		about = "Меню для игры The Button.\n\nЧто умеет:\n• ESP: боксы, трейсеры, ники, здоровье, дистанция, скелет\n• Стрелки-указатели на игроков за экраном\n• Настройка цветов, толщины линий и дальности\n• Player: скорость, прыжок, Fly, Noclip\n• Работает на телефоне и ПК, сворачивается в кружок\n\nМеню открывается после нажатия Execute.\n\n✔ Пока без банов — следим за обновлениями игры\n✔ Скрипт регулярно проходит проверку на чистоту\n\n<font color=\"#6b6b85\" size=\"11\">За слишком агрессивное использование скрипта вы не защищены от бана.</font>",
	},
	{
		name = "Build A Boat For Treasure",
		file = "Babft.lua",
		icon = "gameimages/babft.png",
		guiName = "BabftREZ",
		status = "ok",
		placeId = 537413528,
		about = "Меню для Build A Boat For Treasure.\n\nЧто умеет:\n• Auto Farm: проходит этапы, забирает золото и сундук, сам сбрасывает персонажа и начинает новый круг\n• Счётчик золота и таймер: сколько намайнено за время работы фарма\n• Защита от зависаний и смены карты\n• Quests: выполняет квесты\n• Auto Build: копирование баз других игроков и постройка у себя\n• Player: скорость, прыжок, Fly, Noclip\n• Anti-AFK включён автоматически\n\nЗапускай внутри игры, на старте забега.\n\n✔ Пока без банов — следим за обновлениями игры\n✔ Скрипт регулярно проходит проверку на чистоту\n\n<font color=\"#6b6b85\" size=\"11\">За слишком агрессивное использование скрипта вы не защищены от бана.</font>",
	},
	{
		name = "Word Game [RU]",
		file = "WordGame.lua",
		icon = "gameimages/wordgame.png",
		guiName = "WordGameREZ",
		status = "ok",
		placeId = 71106427459865,
		about = "Меню для Word Game [RU].\n\nЧто умеет:\n• Auto-Win: сам выбирает букву и отвечает словом — нажимает клавиши на экране, стирает и жмёт «Ввод»\n• Подсказка: на твоём ходу показывает одно слово — тап меняет его, ▶ печатает за тебя\n• Режимы слов: умный (трудные окончания), короткие, случайные\n• Запоминает названные слова и слова, которых нет в игре, — больше их не предлагает\n• Настройка скорости и пауз, «живые» паузы, настройки сохраняются\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "Tower of Hell",
		file = "TowerOfHell.lua",
		icon = "gameimages/towerofhell.png",
		guiName = "TowerOfHellREZ",
		status = "ok",
		placeId = 1962086868,
		about = "Меню для Tower of Hell.\n\nЧто умеет:\n• Телепорт к финишу и Авто-финиш: каждый раунд сам доходит до победы\n• Защита от кика античита\n• Без опасных блоков: красные блоки не убивают\n• Заморозка конвейеров и движущихся блоков\n• Мульти-прыжок, страховка от падения, сохранение точки\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры. Часть функций зависит от исполнителя.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "99 Nights in the Forest",
		file = "NightsForest.lua",
		icon = "gameimages/99nights.png",
		guiName = "NightsForestREZ",
		status = "ok",
		placeId = 79546208627805,
		about = "Меню для 99 Nights in the Forest.\n\nЧто умеет:\n• ESP предметов, врагов и потерянных детей — с расстоянием и цветом\n• Телепорты: к костру, ближайшему ребёнку, сундуку и алмазу\n• Мгновенные действия: подбор и открытие без удержания\n• Авто-подбор предметов рядом\n• Яркость: без темноты и тумана\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры. Часть функций зависит от исполнителя.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "Казанский Феномен",
		file = "Kazan.lua",
		icon = "gameimages/kazan.png",
		guiName = "KazanREZ",
		status = "ok",
		placeId = 104251237484335,
		about = "Меню для Казанского Феномена.\n\nЧто умеет:\n• Auto: сам собирает новогодние шарики (по умолчанию 30) и возвращает на место, откуда запущен фарм\n• Настраиваемое количество шариков, стоп в любой момент — тоже с возвратом\n• Combat: аимбот с кругом FOV, Auto Fire, Team Check\n• Render: ESP (боксы, ники, здоровье, дистанция)\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
}

---------------------------------------------------------------- Экран загрузки «мумия»
-- Показывается, пока хаб или скрипт грузится впервые за сессию. Возвращает функцию done(callback).
local function showLoader(title)
	local function make(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do o[k] = v end
		o.Parent = parent
		return o
	end
	local function round(o, r) make("UICorner", { CornerRadius = r or UDim.new(1, 0) }, o) end
	local CREAM, INK = Color3.fromRGB(232, 224, 208), Color3.fromRGB(12, 12, 15)
	local MID = Vector2.new(0.5, 0.5)

	local parent
	pcall(function() parent = gethui() end)
	if not parent then pcall(function() parent = game:GetService("CoreGui") end) end
	parent = parent or player:WaitForChild("PlayerGui")
	pcall(function() local old = parent:FindFirstChild("MummyLoader") if old then old:Destroy() end end)
	local sg = make("ScreenGui", { Name = "MummyLoader", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1002, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, nil)
	if not pcall(function() sg.Parent = parent end) then sg.Parent = player:WaitForChild("PlayerGui") end

	local shade = make("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Text = "", AutoButtonColor = false, BorderSizePixel = 0 }, sg)
	local box = make("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(300, 250), BackgroundColor3 = INK, BorderSizePixel = 0 }, shade)
	round(box, UDim.new(0, 24))
	make("UIStroke", { Color = CREAM, Thickness = 1.5, Transparency = 0.6 }, box)
	local vp = camera.ViewportSize
	local scale = math.clamp(math.min(vp.X, vp.Y) / 480, 0.8, 1.5)
	local sc = make("UIScale", { Scale = scale * 0.8 }, box)
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = scale }):Play()

	local function circle(size, props)
		props.AnchorPoint, props.Position, props.Size, props.BorderSizePixel = MID, UDim2.fromOffset(150, 82), UDim2.fromOffset(size, size), 0
		local f = make("Frame", props, box)
		round(f)
		return f
	end
	local halo = circle(112, { BackgroundColor3 = CREAM, BackgroundTransparency = 0.92 })
	local ring = circle(116, { BackgroundTransparency = 1 })
	local ringStroke = make("UIStroke", { Color = CREAM, Thickness = 3 }, ring)
	local spin = make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.6, 0.85), NumberSequenceKeypoint.new(1, 1) }) }, ringStroke)
	local face = circle(96, { BackgroundColor3 = Color3.fromRGB(21, 20, 24) })
	-- нарисованная мумия, пока картинка не скачалась
	local drawn = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, face)
	local function strip(y, w, rot)
		local f = make("Frame", { AnchorPoint = MID, Position = UDim2.fromOffset(48, y), Size = UDim2.fromOffset(w, 11), Rotation = rot, BackgroundColor3 = CREAM, BorderSizePixel = 0 }, drawn)
		round(f, UDim.new(0, 4))
	end
	strip(20, 62, -12) strip(32, 80, 9) strip(68, 80, 11) strip(79, 60, -10)
	local eyes = {}
	for i, x in ipairs({ 36, 60 }) do
		eyes[i] = make("Frame", { AnchorPoint = MID, Position = UDim2.fromOffset(x, 50), Size = UDim2.fromOffset(9, 14), BackgroundColor3 = CREAM, BorderSizePixel = 0 }, drawn)
		round(eyes[i])
	end
	local img = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "" }, face)
	round(img)
	task.spawn(function() -- тот же кэш, что и у интерфейса
		local get = getcustomasset or getsynasset
		if not (get and writefile and isfile) then return end
		local path = "HubREZ_gameimages_mummy.png"
		local ok = pcall(function()
			if not isfile(path) then
				local data = game:HttpGet(GITHUB_RAW .. "gameimages/mummy.png")
				assert(data:sub(2, 4) == "PNG")
				writefile(path, data)
			end
			img.Image = get(path)
		end)
		if ok and img.Image ~= "" then drawn.Visible = false end
	end)

	local function text(y, size, color, font, str)
		return make("TextLabel", { Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(268, size + 6), BackgroundTransparency = 1,
			Text = str, TextSize = size, TextColor3 = color, Font = font, TextTruncate = Enum.TextTruncate.AtEnd }, box)
	end
	text(150, 22, CREAM, Enum.Font.GothamBold, title)
	local status = text(178, 12, Color3.fromRGB(160, 153, 140), Enum.Font.GothamMedium, "Заворачиваем бинты…")
	local bar = make("Frame", { Position = UDim2.fromOffset(30, 210), Size = UDim2.fromOffset(240, 10), BackgroundColor3 = Color3.fromRGB(38, 36, 40), BorderSizePixel = 0 }, box)
	round(bar)
	local fill = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, bar)
	round(fill)
	local keys = {} -- полоска в виде бегущих витков бинта
	for i = 0, 10 do keys[#keys + 1] = ColorSequenceKeypoint.new(i / 10, i % 2 == 0 and CREAM or Color3.fromRGB(170, 162, 146)) end
	local wraps = make("UIGradient", { Color = ColorSequence.new(keys), Rotation = 12 }, fill)
	local pct = text(224, 11, CREAM, Enum.Font.GothamBold, "0%")

	local began, progress, finished, callback, asked = os.clock(), 0, false, nil, nil
	local cn
	cn = game:GetService("RunService").RenderStepped:Connect(function(dt)
		local t = os.clock() - began
		if t > 30 then finished = true end
		local ready = finished and ((genv.MummyPending or 0) <= 0 or t > (asked or 0) + 20) -- ждём картинки
		if finished and not ready then status.Text = "Загружаем картинки…" end -- не оставляем экран навсегда, если что-то сломалось
		progress = math.min(100, progress + ((ready and 101 or 92) - progress) * math.min(1, dt * (ready and 6 or 0.9)))
		fill.Size = UDim2.fromScale(progress / 100, 1)
		wraps.Offset = Vector2.new(math.sin(t * 3) * 0.08, 0)
		pct.Text = math.floor(progress) .. "%"
		spin.Rotation = (t * 220) % 360
		local b = 1 + math.sin(t * 3) * 0.06
		halo.Size = UDim2.fromOffset(112 * b, 112 * b)
		local h = (t % 2.4 < 0.12) and 2 or 14 -- моргает
		for _, e in ipairs(eyes) do e.Size = UDim2.fromOffset(9, h) end
		if ready and progress >= 99.5 and t >= 1.6 then
			cn:Disconnect()
			status.Text = "Готово"
			TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0 }):Play()
			TweenService:Create(shade, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
			task.delay(0.24, function() sg:Destroy() if callback then callback() end end)
		end
	end)
	return function(after) callback, finished, asked = after, true, os.clock() - began end
end
local boot
if not genv.MummyHub_Loaded then
	boot = showLoader("MummyHub")
	task.wait()
end

-- уникальный параметр, чтобы GitHub отдавал свежий файл, а не кэш
local function nocache(u) return u .. (u:find("?", 1, true) and "&" or "?") .. "t=" .. os.time() end

if GAMES_LIST_URL then
	local ok, res = pcall(function() return loadstring(game:HttpGet(nocache(GAMES_LIST_URL)))() end)
	if ok and typeof(res) == "table" then GAMES = res end
end

-- игра, в которой ты сейчас находишься (по PlaceId), встаёт в списке первой
do
	local here, rest = {}, {}
	for _, g in ipairs(GAMES) do
		if g.placeId and g.placeId == game.PlaceId then here[#here + 1] = g else rest[#rest + 1] = g end
	end
	for _, g in ipairs(rest) do here[#here + 1] = g end
	GAMES = here
end

---------------------------------------------------------------- Избранное (сохраняется в файл, если исполнитель умеет)
local FAV_FILE = "HubREZ_favorites.json"
local Favs = {}
pcall(function()
	if isfile and isfile(FAV_FILE) then
		local data = HttpService:JSONDecode(readfile(FAV_FILE))
		if typeof(data) == "table" then Favs = data end
	end
end)
local function saveFavs()
	pcall(function()
		if writefile then writefile(FAV_FILE, HttpService:JSONEncode(Favs)) end
	end)
end

---------------------------------------------------------------- Конфиг хаба, ассеты
local VERSION = "1.0"
local hubCfg = { Watermark = true, Transparency = 0 }
local closeHub = function() end -- задаётся ниже
local playerCleanup = function() end -- задаётся во вкладке Player

---------------------------------------------------------------- Оформление (общая библиотека REZ UI)
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local UI_CFG = {
	name = "MummyHub", subtitle = "script hub  ·  mobile + PC", guiName = "HubREZ", mummy = true,
	acc = Color3.fromRGB(214, 203, 182), acc2 = Color3.fromRGB(239, 231, 214),
	icon = "gameimages/mummy.png", displayOrder = 998, winW = 600, winH = 410,
}
---------------------------------------------------------------- Интерфейс: общий файл MummyUI.lua из репозитория
local U
do
	local cache = "HubREZ_ui.lua"
	local ok, src = pcall(function() return game:HttpGet(GITHUB_RAW .. "MummyUI.lua?t=" .. os.time()) end)
	if ok and src:find("MummyUI-OK", 1, true) then pcall(writefile, cache, src)
	else ok, src = pcall(readfile, cache) end
	if not (ok and src) and boot then boot() end
	assert(ok and src, "[MummyHub] не найден MummyUI.lua: загрузи его в репозиторий рядом со скриптами")
	U = loadstring(src)()({ player = player, camera = camera, track = track, url = GITHUB_RAW, version = VERSION,
		cfg = UI_CFG, settings = Settings, save = saveSettings })
end
local C, TI, new, corner, stroke, gradient, label, isPress, nextOrder, makeDraggable, applyAsset, gui, root, win, uiScale, closeBtn, bubble, setHidden, isHidden, notify, flash, section, card, newPage, newTab, selectTab, newToggle, newSlider, newButton, ui, Tab, Section, Toggle, Slider, Button, Status, Progress, Dropdown =
	U.C, U.TI, U.new, U.corner, U.stroke, U.gradient, U.label, U.isPress, U.nextOrder, U.makeDraggable, U.applyAsset, U.gui, U.root, U.win, U.uiScale, U.closeBtn, U.bubble, U.setHidden, U.isHidden, U.notify, U.flash, U.section, U.card, U.newPage, U.newTab, U.selectTab, U.newToggle, U.newSlider, U.newButton, U.ui, U.Tab, U.Section, U.Toggle, U.Slider, U.Button, U.Status, U.Progress, U.Dropdown


if boot then
	gui.Enabled = false -- окно появится после экрана загрузки
	task.delay(55, function() if gui.Parent then gui.Enabled = true end end)
end

local function showToast(text, color, title) notify(text, color, title) end

local gamesPage = newPage("Games")
local favPage = newPage("Favorites")
local playerPage = newPage("Player")
local updatesPage = newPage("Updates")
local settingsPage = newPage("Settings")
local aboutPage = newPage("About")
newTab("Games", "Games", "▶")
newTab("Favorites", "Favorites", "★")
newTab("Player", "Player", "◆")
newTab("Updates", "Updates", "↑")
newTab("Settings", "Settings", "S")
newTab("About", "About the Hub", "i")

local function reportError(where, err)
	warn("[MummyHub] " .. where .. ": " .. tostring(err))
	local l = label(gamesPage, "⚠ " .. where .. ": " .. tostring(err), 12, C.red, false)
	l.Size, l.TextWrapped, l.TextYAlignment, l.LayoutOrder = UDim2.new(1, 0, 0, 44), true, Enum.TextYAlignment.Top, nextOrder()
end

local function infoBox(page, key)
	local box = new("Frame", { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.card, BackgroundTransparency = 0.15,
		BorderSizePixel = 0, LayoutOrder = nextOrder() }, page)
	corner(box, 13)
	stroke(box, C.line, 1, 0.25)
	new("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, box)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, box)
	ui.register(page, box, key or "")
	return box
end
local function bodyText(parent, text, order)
	local l = label(parent, text, 13, Color3.fromRGB(208, 208, 228), false)
	l.Size, l.AutomaticSize = UDim2.new(1, 0, 0, 0), Enum.AutomaticSize.Y
	l.TextWrapped, l.TextYAlignment, l.LayoutOrder = true, Enum.TextYAlignment.Top, order or 2
	return l
end

---------------------------------------------------------------- Запуск скрипта
local suspended = false
local setSuspended = function(v) suspended = v ui.suspend(v) end
local function findGui(name)
	local list = {}
	pcall(function() if gethui then list[#list + 1] = gethui() end end)
	pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
	pcall(function() list[#list + 1] = player:FindFirstChildOfClass("PlayerGui") end)
	for _, c in ipairs(list) do
		local ok, g = pcall(function() return c:FindFirstChild(name) end)
		if ok and g then return g end
	end
end
local function runGame(g, btn)
	if btn:GetAttribute("busy") then return end
	if g.status == "updating" then showToast("Скрипт сейчас обновляется", C.gold) return end
	if g.status == "down" then showToast("Скрипт временно не работает", C.gold) return end
	local url = g.url or (g.file and (GITHUB_RAW .. g.file))
	if not url or string.find(url, "YOUR_NAME", 1, true) then showToast("Не указана ссылка на скрипт", C.gold) return end
	if g.placeId and game.PlaceId ~= g.placeId then showToast("Ты не в этой игре — запускаю всё равно", C.gold) end
	btn:SetAttribute("busy", true)
	btn.Text = "Loading…"
	task.spawn(function()
		local loaded = genv.MummyHub_Scripts or {}
		genv.MummyHub_Scripts = loaded
		local done
		if not loaded[url] then
			done = showLoader(g.name)
			genv.MummyHold = {}
			task.wait()
		end
		local ok, err = pcall(function()
			local fn, e = loadstring(game:HttpGet(nocache(url)))
			assert(fn, e)
			fn()
		end)
		if ok then loaded[url] = true end
		local hold = genv.MummyHold
		genv.MummyHold = nil
		if done then done(function() for _, show in ipairs(hold or {}) do show() end end) end
		if ok then
			btn.Text = "Executed"
			showToast(g.name .. " запущен", C.green, "Готово")
			if g.guiName then
				task.spawn(function()
					local t0, found = tick(), nil
					repeat task.wait(0.2) found = findGui(g.guiName) until found or tick() - t0 > 8 or not gui.Parent
					if not gui.Parent then return end
					if not found then showToast("Окно скрипта не появилось", C.red) return end
					setSuspended(true)
					repeat task.wait(0.4) until not found.Parent or not gui.Parent
					if gui.Parent then setSuspended(false) end
				end)
			end
		else
			btn.Text = "Error"
			showToast("Ошибка запуска: " .. tostring(err):sub(1, 60), C.red, "Не удалось")
		end
		task.wait(2)
		btn.Text = "Execute"
		btn:SetAttribute("busy", false)
	end)
end

---------------------------------------------------------------- Карточка игры
local CARD_H = 80
local starUpdaters = {}
local rebuildFavorites
local function favText(on)
	return on and "★  Saved" or "☆  Favorite"
end
local function buildCard(parent, g)
	local here = g.placeId ~= nil and g.placeId == game.PlaceId
	local cardF = card(parent, CARD_H, g.name)
	cardF.ClipsDescendants = true
	if here then
		local outline = cardF:FindFirstChildOfClass("UIStroke")
		outline.Color, outline.Transparency = C.acc2, 0.3
	end
	local head = new("TextButton", { Size = UDim2.new(1, 0, 0, CARD_H), BackgroundTransparency = 1, Text = "", AutoButtonColor = false }, cardF)
	local icon = new("ImageLabel", { Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(12, 12), BackgroundColor3 = C.bg, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Image = "" }, head)
	corner(icon, 14)
	stroke(icon, C.acc2, 1.2, 0.5)
	local ph = label(icon, string.upper(utf8.char(utf8.codepoint(g.name, 1))), 20, C.acc2, true)
	ph.Size, ph.TextXAlignment = UDim2.fromScale(1, 1), Enum.TextXAlignment.Center
	if g.icon then applyAsset(icon, g.icon, function() ph.Visible = false end) end
	local nameL = label(head, g.name, 14, C.txt, true)
	nameL.Position, nameL.Size, nameL.TextTruncate = UDim2.fromOffset(80, 21), UDim2.new(1, -194, 0, 18), Enum.TextTruncate.AtEnd
	local st = g.status == "down" and { "#f87171", "Down" } or g.status == "updating" and { "#facc15", "Updating" } or { "#34d399", "Live" }
	local subL = label(head, '<font color="' .. st[1] .. '">●  ' .. st[2] .. '</font>', 11, C.mut, true)
	subL.Position, subL.Size = UDim2.fromOffset(80, 43), UDim2.new(1, -194, 0, 15)
	local star = label(head, "★", 14, C.gold, true)
	star.Position, star.Size, star.ZIndex = UDim2.fromOffset(57, 6), UDim2.fromOffset(16, 16), 3

	local function pill(parentF, text, bg, transparency, props)
		local b = new("TextButton", { BackgroundColor3 = bg, BackgroundTransparency = transparency, AutoButtonColor = false, BorderSizePixel = 0,
			Text = text, TextColor3 = bg == C.acc and C.onAcc or Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, parentF)
		for k, v in pairs(props) do b[k] = v end
		corner(b, 10)
		return b
	end
	local execBtn = pill(cardF, g.status == "down" and "Off" or g.status == "updating" and "Скоро" or "Execute", C.acc, 0, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0, 40), Size = UDim2.fromOffset(72, 32), ZIndex = 3 })
	local moreBtn = pill(cardF, "+", Color3.new(1, 1, 1), 0.92, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, 40), Size = UDim2.fromOffset(28, 32), ZIndex = 3, TextSize = 16 })
	local favBtn = pill(cardF, favText(false), Color3.new(1, 1, 1), 0.92, { Position = UDim2.fromOffset(12, CARD_H), Size = UDim2.new(0.5, -16, 0, 32) })
	local aboutBtn = pill(cardF, "About", Color3.new(1, 1, 1), 0.92, { Position = UDim2.new(0.5, 4, 0, CARD_H), Size = UDim2.new(0.5, -16, 0, 32) })
	execBtn.MouseEnter:Connect(function() TweenService:Create(execBtn, TI, { BackgroundColor3 = C.acc:Lerp(C.acc2, 0.6) }):Play() end)
	execBtn.MouseLeave:Connect(function() TweenService:Create(execBtn, TI, { BackgroundColor3 = C.acc }):Play() end)

	local aboutBox = new("Frame", { Position = UDim2.fromOffset(12, CARD_H + 40), Size = UDim2.new(1, -24, 0, 10), BackgroundColor3 = C.bg, BackgroundTransparency = 0.35, BorderSizePixel = 0, Visible = false }, cardF)
	corner(aboutBox, 10)
	local aboutL = label(aboutBox, g.about or "Описание пока не добавлено.", 12, Color3.fromRGB(214, 212, 232), false)
	aboutL.TextWrapped, aboutL.TextYAlignment = true, Enum.TextYAlignment.Top
	aboutL.Position, aboutL.Size = UDim2.fromOffset(12, 10), UDim2.new(1, -24, 1, -20)

	local open, aboutOpen, aboutH = false, false, 60
	local function resize()
		local h = CARD_H
		if open then h = CARD_H + 44 + (aboutOpen and (aboutH + 8) or 0) end
		moreBtn.Text = open and "−" or "+"
		TweenService:Create(cardF, TI, { Size = UDim2.new(1, 0, 0, h) }):Play()
	end
	local function toggle()
		open = not open
		if not open then aboutOpen = false aboutBox.Visible = false end
		resize()
	end
	head.MouseButton1Click:Connect(toggle)
	moreBtn.MouseButton1Click:Connect(toggle)
	aboutBtn.MouseButton1Click:Connect(function()
		aboutOpen = not aboutOpen
		if aboutOpen then
			local width = math.max(200, cardF.AbsoluteSize.X / uiScale.Scale - 48)
			local ok, sz = pcall(function() return TextService:GetTextSize((aboutL.Text:gsub("<[^>]+>", "")), 12, Enum.Font.Gotham, Vector2.new(width, 10000)) end)
			aboutH = (ok and sz.Y or 120) + 24
			aboutBox.Size = UDim2.new(1, -24, 0, aboutH)
		end
		aboutBox.Visible = aboutOpen
		resize()
	end)
	execBtn.MouseButton1Click:Connect(function() runGame(g, execBtn) end)

	local function updateStar()
		local on = Favs[g.name] == true
		star.Visible = on
		favBtn.Text = favText(on)
		favBtn.TextColor3 = on and C.gold or Color3.new(1, 1, 1)
	end
	updateStar()
	starUpdaters[#starUpdaters + 1] = { card = cardF, fn = updateStar }
	favBtn.MouseButton1Click:Connect(function()
		if Favs[g.name] then Favs[g.name] = nil else Favs[g.name] = true end
		saveFavs()
		for i = #starUpdaters, 1, -1 do
			local u = starUpdaters[i]
			if u.card.Parent then u.fn() else table.remove(starUpdaters, i) end
		end
		showToast(Favs[g.name] and "Добавлено в избранное" or "Убрано из избранного", Favs[g.name] and C.gold or C.mut)
		task.delay(0.15, rebuildFavorites)
	end)
	return cardF
end

---------------------------------------------------------------- Games / Favorites
section(gamesPage, "ДОСТУПНЫЕ ИГРЫ  —  " .. #GAMES)
for _, g in ipairs(GAMES) do
	local ok, err = pcall(buildCard, gamesPage, g)
	if not ok then reportError("Карточка «" .. tostring(g.name) .. "»", err) end
end
rebuildFavorites = function()
	ui.clearPage(favPage)
	section(favPage, "ИЗБРАННОЕ")
	local any = false
	for _, g in ipairs(GAMES) do
		if Favs[g.name] then
			any = true
			local ok, err = pcall(buildCard, favPage, g)
			if not ok then warn("[MummyHub] Избранное, карточка «" .. tostring(g.name) .. "»: " .. tostring(err)) end
		end
	end
	if not any then
		local e = label(favPage, "Пока пусто.\nОткрой игру в Games и нажми Favorite.", 13, C.mut, false)
		e.Size, e.TextWrapped, e.TextXAlignment, e.LayoutOrder = UDim2.new(1, 0, 0, 50), true, Enum.TextXAlignment.Center, nextOrder()
	end
end
do
	local ok, err = pcall(rebuildFavorites)
	if not ok then reportError("Избранное", err) end
end

---------------------------------------------------------------- About the Hub
do
	local ok, err = pcall(function()
		local ABOUT_TEXT = "MummyHub — коллекция скриптов для Roblox, созданная в 2026 году.\n\n"
			.. "Возможности:\n"
			.. "• Отдельные скрипты для каждой поддерживаемой игры, у каждого своё меню\n"
			.. "• Избранное для быстрого доступа к нужным играм\n"
			.. "• Вкладка Player: скорость, прыжок, полёт и ноуклип в любой игре\n"
			.. "• Работа на мобильных устройствах и ПК, сворачиваемое окно\n"
			.. "• Регулярные обновления и расширение списка игр\n\n"
			.. "Скрипты регулярно проходят проверку и обновляются при изменениях в играх. "
			.. "Использование осуществляется на ваш страх и риск: защита от блокировки аккаунта не гарантируется."
		section(aboutPage, "О ХАБЕ")
		local box = infoBox(aboutPage, "о хабе about hub")
		local t = label(box, 'MummyHub  <font color="#80809c" size="12">v' .. VERSION .. '</font>', 22, C.txt, true)
		t.Size, t.LayoutOrder = UDim2.new(1, 0, 0, 28), 1
		bodyText(box, ABOUT_TEXT, 2)
	end)
	if not ok then reportError("About the Hub", err) end
end

---------------------------------------------------------------- Updates
local function gameNames() -- список берётся из каталога, вручную вписывать не нужно
	local t = {}
	for _, g in ipairs(GAMES) do t[#t + 1] = g.name end
	return table.concat(t, ", ")
end
local CHANGELOG = {
	{ v = "v1.0", date = "Декабрь 2026", items = {
		"Представляем первый официальный релиз MummyHub — единой платформы для мобильных устройств и ПК.",
		"Игр в каталоге: " .. #GAMES .. " — " .. gameNames() .. ".",
		"Реализованы поиск по каталогу и раздел избранного для быстрого доступа.",
		"Добавлен раздел Player с настройками передвижения персонажа.",
		"Разработан фирменный интерфейс с экраном загрузки и адаптивной кнопкой свёрнутого меню.",
	} },
}

do
	local ok, err = pcall(function()
		section(updatesPage, "ИСТОРИЯ ОБНОВЛЕНИЙ")
		for idx, e in ipairs(CHANGELOG) do
			local box = infoBox(updatesPage, e.v .. " " .. e.date)
			local t = label(box, '<font color="' .. (idx == 1 and "#efe6d4" or "#9a9ab8") .. '">' .. e.v .. '</font>  <font color="#80809c" size="12">' .. e.date .. '</font>'
				.. (idx == 1 and '  <font color="#22c55e" size="11">NEW</font>' or ""), 15, C.txt, true)
			t.Size, t.LayoutOrder = UDim2.new(1, 0, 0, 20), 1
			local lines = {}
			for _, it in ipairs(e.items) do lines[#lines + 1] = "•  " .. it end
			bodyText(box, table.concat(lines, "\n"), 2)
		end
	end)
	if not ok then reportError("Updates", err) end
end

---------------------------------------------------------------- Settings / водяной знак
local watermark = new("TextLabel", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(280, 22), BackgroundColor3 = C.bg,
	BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = "MummyHub v" .. VERSION, TextColor3 = C.txt, Font = Enum.Font.GothamMedium, TextSize = 11, ZIndex = 3, Visible = hubCfg.Watermark }, gui)
corner(watermark, 11)
stroke(watermark, C.acc2, 1, 0.55)
do
	local frames, last = 0, os.clock()
	track(game:GetService("RunService").RenderStepped:Connect(function()
		frames = frames + 1
		local dt = os.clock() - last
		if dt < 0.5 then return end
		watermark.Text = string.format("MummyHub v%s  ·  %d FPS  ·  %s", VERSION, math.floor(frames / dt + 0.5), player.DisplayName)
		frames, last = 0, os.clock()
	end))
end
do
	local ok, err = pcall(function()
		section(settingsPage, "ИНТЕРФЕЙС")
		Toggle(settingsPage, "Водяной знак", "Название хаба в углу экрана", hubCfg.Watermark, function(v) hubCfg.Watermark = v watermark.Visible = v end)
		Slider(settingsPage, "Прозрачность меню", 0, 60, hubCfg.Transparency, "%", function(v) hubCfg.Transparency = v ui.setTransparency(v) end)
		section(settingsPage, "ХАБ")
		Button(settingsPage, "Копировать загрузчик", "Строка запуска хаба в буфер обмена", "Copy", function()
			if setclipboard then
				setclipboard('loadstring(game:HttpGet("' .. GITHUB_RAW .. 'MummyHub.lua"))()')
				showToast("Строка скопирована", C.green)
			else
				showToast("Буфер обмена не поддерживается", C.gold)
			end
		end)
		Button(settingsPage, "Выгрузить хаб", "Полностью закрыть MummyHub", "Unload", function() closeHub() end)
	end)
	if not ok then reportError("Settings", err) end
end

---------------------------------------------------------------- Player (общий модуль из REZUI)
do
	local ok, err = pcall(function() playerCleanup = U.movement(playerPage).stop end)
	if not ok then reportError("Player", err) end
end

local function greet()
task.delay(0.9, function()
	if gui.Parent then
		local cur = GAMES[1] and GAMES[1].placeId == game.PlaceId and GAMES[1] or nil
		if cur then showToast(cur.name .. " поддерживается — открой её в списке и нажми Execute", C.acc2, "Ты в игре")
		else showToast("Игр в списке: " .. #GAMES, C.acc2, "Привет, " .. player.DisplayName .. "!") end
	end
end)
end
selectTab("Games")
if boot then
	boot(function()
		if not gui.Parent then return end
		genv.MummyHub_Loaded = true
		gui.Enabled = true
		ui.suspend(false)
		greet()
	end)
else
	greet()
end

---------------------------------------------------------------- Закрытие
closeHub = function()
	genv.HubREZ_Unload = nil
	pcall(playerCleanup)
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	ui.playClose(function() pcall(function() gui:Destroy() end) end)
end
closeBtn.MouseButton1Click:Connect(function() closeHub() end)
genv.HubREZ_Unload = function()
	pcall(playerCleanup)
	for _, cn in ipairs(conns) do pcall(function() cn:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
