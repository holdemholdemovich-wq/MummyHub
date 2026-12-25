-- ============================================================
-- HubREZ — хаб скриптов (Games / Favorites / Execute / About)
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
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/HubREZ/main/"

-- 2) (по желанию) ссылка на файл со списком игр, чтобы добавлять игры без правки хаба.
--    Файл должен возвращать такую же таблицу, как GAMES ниже: return { {...}, {...} }
local GAMES_LIST_URL = GITHUB_RAW .. "games.lua"  -- список игр лежит в репозитории

-- 3) Запасной список игр (копия games.lua). Основной список хаб берёт из games.lua в репозитории.
local GAMES = {
	{
		name = "The Button",
		sub = "TheButtonREZ  ·  ESP",
		file = "TheButtonREZ_menu.lua",
		icon = "gameimages/thebutton.png",
		guiName = "TheButtonREZ",
		status = "ok", -- "ok" = работает, "updating" = временно обновляется
		placeId = 107828406309109,
		about = "TheButtonREZ — меню для игры The Button.\n\nЧто умеет:\n• ESP: боксы, трейсеры, ники, здоровье, дистанция, скелет\n• Стрелки-указатели на игроков за экраном\n• Настройка цветов, толщины линий и дальности\n• Player: скорость, прыжок, Fly, Noclip\n• Работает на телефоне и ПК, сворачивается в кружок\n\nМеню открывается после нажатия Execute.\n\n✔ Пока без банов — следим за обновлениями игры\n✔ Скрипт регулярно проходит проверку на чистоту\n\n<font color=\"#6b6b85\" size=\"11\">За слишком агрессивное использование скрипта вы не защищены от бана.</font>",
	},
	{
		name = "Build A Boat For Treasure",
		sub = "BabftREZ  ·  Auto Farm",
		file = "BabftREZ.lua",
		icon = "gameimages/babft.png",
		guiName = "BabftREZ",
		status = "ok",
		placeId = 537413528,
		about = "BabftREZ — меню для Build A Boat For Treasure.\n\nЧто умеет:\n• Auto Farm: проходит этапы, забирает золото и сундук, сам сбрасывает персонажа и начинает новый круг\n• Счётчик золота и таймер: сколько намайнено за время работы фарма\n• Защита от зависаний и смены карты\n• Quests: выполняет квесты\n• Auto Build: копирование баз других игроков и постройка у себя\n• Player: скорость, прыжок, Fly, Noclip\n• Anti-AFK включён автоматически\n\nЗапускай внутри игры, на старте забега.\n\n✔ Пока без банов — следим за обновлениями игры\n✔ Скрипт регулярно проходит проверку на чистоту\n\n<font color=\"#6b6b85\" size=\"11\">За слишком агрессивное использование скрипта вы не защищены от бана.</font>",
	},
	{
		name = "Word Game [RU]",
		sub = "WordGameREZ  ·  Auto-Win",
		file = "WordGameREZ.lua",
		icon = "gameimages/wordgame.png",
		guiName = "WordGameREZ",
		status = "ok",
		placeId = 71106427459865,
		about = "WordGameREZ — меню для Word Game [RU].\n\nЧто умеет:\n• Auto-Win: сам выбирает букву и отвечает словом — нажимает клавиши на экране, стирает и жмёт «Ввод»\n• Подсказка: на твоём ходу показывает одно слово — тап меняет его, ▶ печатает за тебя\n• Режимы слов: умный (трудные окончания), короткие, случайные\n• Запоминает названные слова и слова, которых нет в игре, — больше их не предлагает\n• Настройка скорости и пауз, «живые» паузы, настройки сохраняются\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "Tower of Hell",
		sub = "TowerOfHellREZ  ·  Utility",
		file = "TowerOfHellREZ.lua",
		icon = "gameimages/towerofhell.png",
		guiName = "TowerOfHellREZ",
		status = "ok",
		placeId = 1962086868,
		about = "TowerOfHellREZ — меню для Tower of Hell.\n\nЧто умеет:\n• Телепорт к финишу и Авто-финиш: каждый раунд сам доходит до победы\n• Защита от кика античита\n• Без опасных блоков: красные блоки не убивают\n• Заморозка конвейеров и движущихся блоков\n• Мульти-прыжок, страховка от падения, сохранение точки\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры. Часть функций зависит от исполнителя.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "99 Nights in the Forest",
		sub = "NightsForestREZ  ·  Survival",
		file = "NightsForestREZ.lua",
		icon = "gameimages/99nights.png",
		guiName = "NightsForestREZ",
		status = "ok",
		placeId = 79546208627805,
		about = "NightsForestREZ — меню для 99 Nights in the Forest.\n\nЧто умеет:\n• ESP предметов, врагов и потерянных детей — с расстоянием и цветом\n• Телепорты: к костру, ближайшему ребёнку, сундуку и алмазу\n• Мгновенные действия: подбор и открытие без удержания\n• Авто-подбор предметов рядом\n• Яркость: без темноты и тумана\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры. Часть функций зависит от исполнителя.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
	{
		name = "Казанский Феномен",
		sub = "KazanREZ  ·  Auto",
		file = "KazanREZ.lua",
		icon = "gameimages/kazan.png",
		guiName = "KazanREZ",
		status = "ok",
		placeId = 104251237484335,
		about = "KazanREZ — меню для Казанского Феномена.\n\nЧто умеет:\n• Auto: сам собирает новогодние шарики (по умолчанию 30) и возвращает на место, откуда запущен фарм\n• Настраиваемое количество шариков, стоп в любой момент — тоже с возвратом\n• Player: скорость, прыжок, гравитация, Fly, Noclip\n• Anti-AFK включён автоматически\n• Работает на телефоне и ПК, сворачивается в кружок\n\nЗапускай внутри игры.\n\n<font color=\"#6b6b85\" size=\"11\">Использование скриптов нарушает правила Roblox — есть риск бана.</font>",
	},
}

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
local VERSION = "2.0"
local hubCfg = { Watermark = true, Transparency = 0 }
local closeHub = function() end -- задаётся ниже
local playerCleanup = function() end -- задаётся во вкладке Player

---------------------------------------------------------------- Оформление (общая библиотека REZ UI)
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local UI_CFG = {
	name = "Hub", subtitle = "script hub  ·  mobile + PC", guiName = "HubREZ",
	acc = Color3.fromRGB(139, 92, 246), acc2 = Color3.fromRGB(192, 132, 252),
	icon = "gameimages/logo.png", bubbleText = "H", displayOrder = 998, winW = 600, winH = 410,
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
	warn("[HubREZ] " .. where .. ": " .. tostring(err))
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
	local url = g.url or (g.file and (GITHUB_RAW .. g.file))
	if not url or string.find(url, "YOUR_NAME", 1, true) then showToast("Не указана ссылка на скрипт", C.gold) return end
	if g.placeId and game.PlaceId ~= g.placeId then showToast("Ты не в этой игре — запускаю всё равно", C.gold) end
	btn:SetAttribute("busy", true)
	btn.Text = "Loading…"
	task.spawn(function()
		local ok, err = pcall(function()
			local fn, e = loadstring(game:HttpGet(nocache(url)))
			assert(fn, e)
			fn()
		end)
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
	local cardF = card(parent, CARD_H, g.name .. " " .. (g.sub or ""))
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
	local dot = g.status == "updating" and "#facc15" or "#34d399"
	local subL = label(head, '<font color="' .. dot .. '">●</font>  ' .. (here and "Вы здесь" or g.sub or ""), 11, C.mut, false)
	subL.Position, subL.Size, subL.TextTruncate = UDim2.fromOffset(80, 43), UDim2.new(1, -194, 0, 15), Enum.TextTruncate.AtEnd
	local star = label(head, "★", 14, C.gold, true)
	star.Position, star.Size, star.ZIndex = UDim2.fromOffset(57, 6), UDim2.fromOffset(16, 16), 3

	local function pill(parentF, text, bg, transparency, props)
		local b = new("TextButton", { BackgroundColor3 = bg, BackgroundTransparency = transparency, AutoButtonColor = false, BorderSizePixel = 0,
			Text = text, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.GothamBold, TextSize = 12 }, parentF)
		for k, v in pairs(props) do b[k] = v end
		corner(b, 10)
		return b
	end
	local execBtn = pill(cardF, "Execute", C.acc, 0, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0, 40), Size = UDim2.fromOffset(72, 32), ZIndex = 3 })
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
			if not ok then warn("[HubREZ] Избранное, карточка «" .. tostring(g.name) .. "»: " .. tostring(err)) end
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
		local ABOUT_TEXT = "HubREZ — коллекция скриптов для Roblox, созданная в 2026 году.\n\n"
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
		local t = label(box, '<font color="#c084fc">Hub</font>REZ  <font color="#80809c" size="12">v' .. VERSION .. '</font>', 22, C.txt, true)
		t.Size, t.LayoutOrder = UDim2.new(1, 0, 0, 28), 1
		bodyText(box, ABOUT_TEXT, 2)
	end)
	if not ok then reportError("About the Hub", err) end
end

---------------------------------------------------------------- Updates
local CHANGELOG = {
	{ v = "v2.0", date = "Декабрь 2026", items = {
		"Полностью новый интерфейс: свой цвет у каждой игры, иконки, анимации, чёткий текст",
		"Кнопка Execute прямо на карточке игры, разворачивание окна, поиск по всем вкладкам",
		"Один общий файл интерфейса и вкладка Player во всех играх: меньше кода, быстрее правки",
		"Исправлены ошибки в The Button, 99 Nights, Tower of Hell, Babft и в поиске на русском",
	} },
	{ v = "v1.7", date = "Декабрь 2026", items = {
		"Новый дизайн хаба и всех игр",
		"Новая игра: Казанский Феномен",
		"Поиск по вкладке, сворачиваемые разделы, уведомления",
	} },
	{ v = "v1.6", date = "Декабрь 2026", items = {
		"Новые игры: Tower of Hell, 99 Nights in the Forest",
		"Word Game: подсказка одним словом, режимы слов",
		"Исправлены мелкие баги",
	} },
	{ v = "v1.5", date = "Ноябрь 2026", items = {
		"Вкладка Player (скорость, прыжок, Fly, Noclip) теперь есть и в TheButtonREZ, и в BabftREZ",
	} },
	{ v = "v1.4", date = "Ноябрь 2026", items = {
		"Новая вкладка Player: скорость бега и сила прыжка с ползунками",
		"Fly: полёт со своей скоростью, на телефоне есть кнопки «Вверх» и «Вниз»",
		"Noclip: проход сквозь стены",
		"Кнопки вкладок в сайдбаре стали чуть ниже, чтобы поместилась новая",
	} },
	{ v = "v1.3", date = "Ноябрь 2026", items = {
		"BabftREZ: автофарм с фиксированными быстрыми настройками, остался только выбор «забирать сундук»",
		"BabftREZ: счётчик намайненного золота, таймер и оценка золота в час",
		"BabftREZ: исправлен сундук после смены карты (пути ищутся заново на каждом шаге)",
	} },
	{ v = "v1.2", date = "Ноябрь 2026", items = {
		"Игра, в которой ты находишься, показывается первой с меткой «Вы здесь»",
		"Запасной список игр синхронизирован с основным",
		"Стабильность: сбой одной карточки не ломает избранное",
		"BabftREZ: переписан автофарм (авто-сброс, защита от зависаний), убраны Fun, ESP и Troll",
		"The Button: добавлен PlaceId для метки «Вы здесь»",
	} },
	{ v = "v1.1", date = "Ноябрь 2026", items = {
		"Новый логотип и обновлённый интерфейс",
		"Профиль игрока, поиск по списку игр",
		"Вкладки Updates и Settings",
		"Метки состояния скриптов",
	} },
	{ v = "v1.0", date = "Ноябрь 2026", items = {
		"Запуск хаба",
		"Игры: The Button, Build A Boat For Treasure",
		"Избранное, описание игр, сворачивание в кружок",
	} },
}

do
	local ok, err = pcall(function()
		section(updatesPage, "ИСТОРИЯ ОБНОВЛЕНИЙ")
		for idx, e in ipairs(CHANGELOG) do
			local box = infoBox(updatesPage, e.v .. " " .. e.date)
			local t = label(box, '<font color="' .. (idx == 1 and "#c084fc" or "#9a9ab8") .. '">' .. e.v .. '</font>  <font color="#80809c" size="12">' .. e.date .. '</font>'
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
	BackgroundTransparency = 0.25, BorderSizePixel = 0, Text = "HubREZ v" .. VERSION, TextColor3 = C.txt, Font = Enum.Font.GothamMedium, TextSize = 11, ZIndex = 3, Visible = hubCfg.Watermark }, gui)
corner(watermark, 11)
stroke(watermark, C.acc2, 1, 0.55)
do
	local frames, last = 0, os.clock()
	track(game:GetService("RunService").RenderStepped:Connect(function()
		frames = frames + 1
		local dt = os.clock() - last
		if dt < 0.5 then return end
		watermark.Text = string.format("HubREZ v%s  ·  %d FPS  ·  %s", VERSION, math.floor(frames / dt + 0.5), player.DisplayName)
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
				setclipboard('loadstring(game:HttpGet("' .. GITHUB_RAW .. 'HubREZ.lua"))()')
				showToast("Строка скопирована", C.green)
			else
				showToast("Буфер обмена не поддерживается", C.gold)
			end
		end)
		Button(settingsPage, "Выгрузить хаб", "Полностью закрыть HubREZ", "Unload", function() closeHub() end)
	end)
	if not ok then reportError("Settings", err) end
end

---------------------------------------------------------------- Player (общий модуль из REZUI)
do
	local ok, err = pcall(function() playerCleanup = U.movement(playerPage).stop end)
	if not ok then reportError("Player", err) end
end

task.delay(0.9, function()
	if gui.Parent then
		local cur = GAMES[1] and GAMES[1].placeId == game.PlaceId and GAMES[1] or nil
		if cur then showToast(cur.name .. " поддерживается — открой её в списке и нажми Execute", C.acc2, "Ты в игре")
		else showToast("Игр в списке: " .. #GAMES, C.acc2, "Привет, " .. player.DisplayName .. "!") end
	end
end)
selectTab("Games")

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
