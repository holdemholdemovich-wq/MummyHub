-- RoChess v1.0 — меню для RoChess: читает доску из интерфейса, берёт ход у Stockfish, ходит кликами или подсказывает.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera or workspace:WaitForChild("Camera")
local genv = (getgenv and getgenv()) or _G
if typeof(genv.RoChessREZ_Unload) == "function" then pcall(genv.RoChessREZ_Unload) end

local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local Settings = { Auto = false, Hint = false, Depth = 10, Delay = 1500, RandomDelay = false }

-- настройки (Auto сознательно не сохраняется, чтобы скрипт не начал ходить сразу после запуска)
local SETTINGS_FILE = "RoChessREZ_settings.json"
local SAVE_KEYS = { "Hint", "Depth", "Delay", "RandomDelay" }
pcall(function()
	if isfile and isfile(SETTINGS_FILE) then
		local d = HttpService:JSONDecode(readfile(SETTINGS_FILE))
		for _, k in ipairs(SAVE_KEYS) do
			if typeof(d[k]) == typeof(Settings[k]) then Settings[k] = d[k] end
		end
	end
end)
local saveQueued, snapshot = false, nil
local function saveSettings()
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
		cfg = { name = "RoChess", subtitle = "MummyHub", guiName = "RoChessREZ",
			acc = Color3.fromRGB(59, 130, 246), acc2 = Color3.fromRGB(125, 180, 255),
			icon = "gameimages/rochess.png", displayOrder = 999, winW = 580, winH = 400 },
		settings = Settings, save = saveSettings })
end

---------------------------------------------------------------- Чтение доски
-- картинки стандартного набора фигур (заглавные — белые)
local PIECES = {
	["130108347060797"] = "P", ["85269847273836"] = "B", ["111025513068016"] = "N", ["133288029788689"] = "R",
	["128494764910602"] = "Q", ["108253639129512"] = "K",
	["71167246324478"] = "p", ["72796651173850"] = "b", ["104573159846789"] = "n", ["92908975354335"] = "r",
	["87797543393819"] = "q", ["99364349373891"] = "k",
}
local learned = {} -- для скинов: запоминаем картинки по начальной расстановке
local START = "RNBQKBNRPPPPPPPP"

local function shown(o)
	while o and o:IsA("GuiObject") do
		if not o.Visible then return false end
		o = o.Parent
	end
	while o and not o:IsA("LayerCollector") do o = o.Parent end
	return o ~= nil and o.Enabled
end

local board
local function getBoard()
	if board and board.Parent and shown(board) then return board end
	board = nil
	for _, d in ipairs(player.PlayerGui:GetDescendants()) do
		if d.Name == "Board" and d:IsA("GuiObject") and d:FindFirstChild("Pieces") and d:FindFirstChild("Squares")
			and d:FindFirstChild("Coords") and shown(d) then
			board = d
			break
		end
	end
	return board
end

-- перевёрнута ли доска сейчас: цифра 1 оказалась в верхней половине
local function isFlipped(b)
	for _, l in ipairs(b.Coords:GetChildren()) do
		if l:IsA("TextLabel") and l.Text == "1" then
			return l.AbsolutePosition.Y + l.AbsoluteSize.Y / 2 < b.AbsolutePosition.Y + b.AbsoluteSize.Y / 2
		end
	end
	return false
end

-- мой цвет: панель с моим ником переворачивается вместе с доской, поэтому по паре «где ник» + «перевёрнута ли доска»
-- цвет вычисляется заново в любой момент, ничего запоминать не нужно
local colorMode = 1 -- 1 авто, 2 белые, 3 чёрные
local myColor, lastFlip, flipAt = nil, nil, 0
local plyCount = 0
local function updateColor()
	local b = getBoard()
	if not b then return end
	local screen = b:FindFirstAncestorWhichIsA("LayerCollector")
	if not screen then return end

	local flipped = isFlipped(b)
	if flipped ~= lastFlip then lastFlip, flipAt = flipped, os.clock() end

	local meBottom, plies = nil, 0
	for _, d in ipairs(screen:GetDescendants()) do
		if d:IsA("TextButton") and d.Name:match("^Ply%d+$") then
			plies += 1
		elseif d.Name == "PlayerBar" and d:IsA("GuiObject") and shown(d) then
			local label = d:FindFirstChild("Name", true)
			if label and label:IsA("TextLabel") and (label.Text == player.Name or label.Text == player.DisplayName) then
				meBottom = d.AbsolutePosition.Y > b.AbsolutePosition.Y + b.AbsoluteSize.Y / 2
			end
		end
	end
	plyCount = plies
	if meBottom ~= nil then
		myColor = (meBottom == not flipped) and "w" or "b"
	elseif not myColor then
		myColor = flipped and "b" or "w"
	end
end

-- окно конца партии («You Won!» и кнопки под ним)
local function gameResult()
	local title, buttons = nil, false
	for _, d in ipairs(player.PlayerGui:GetDescendants()) do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and shown(d) then
			local t = d.Text
			if t:find("You Won") then title = "Ты победил! 🏆"
			elseif t:find("You Lost") then title = "Ты проиграл"
			elseif t == "Draw" or t:find("^Draw!") or t:find("Stalemate") then title = title or "Ничья"
			elseif t:find("Play Again") or t:find("Rematch") or t:find("New Bot") or t:find("Back to lobby") then buttons = true
			end
		end
	end
	return buttons and title or nil
end

local function startSquare(i) -- что стоит на клетке i в начале партии
	if i < 16 then return START:sub(i + 1, i + 1) end
	if i >= 48 then
		local k = i < 56 and i - 48 + 8 or i - 56
		return START:sub(k + 1, k + 1):lower()
	end
end

-- cells[0..63] (a1 = 0) или nil, если на доске есть непонятная картинка
local function readCells(b)
	local flipped, sq = isFlipped(b), b.AbsoluteSize.X / 8
	if sq < 10 then return end
	local raw, count = {}, 0
	for _, p in ipairs(b.Pieces:GetChildren()) do
		if p.Name == "P" and p:IsA("ImageLabel") and p.Visible and p.ImageTransparency < 0.5 then
			local c = p.AbsolutePosition + p.AbsoluteSize / 2 - b.AbsolutePosition
			local col, row = math.floor(c.X / sq), math.floor(c.Y / sq)
			if col >= 0 and col < 8 and row >= 0 and row < 8 then
				local i = flipped and (row * 8 + 7 - col) or ((7 - row) * 8 + col)
				if raw[i] then return end -- идёт анимация
				raw[i] = p.Image .. "|" .. tostring(p.ImageRectOffset)
				count += 1
			end
		end
	end
	local isStart = count == 32
	for i = 0, 63 do
		if (raw[i] ~= nil) ~= (startSquare(i) ~= nil) then isStart = false end
	end
	if isStart then
		local map, ok = {}, true
		for i, id in pairs(raw) do
			if map[id] and map[id] ~= startSquare(i) then ok = false end
			map[id] = startSquare(i)
		end
		if ok then learned = map end
	end
	local cells = {}
	for i, id in pairs(raw) do
		cells[i] = learned[id] or PIECES[id:match("%d+") or ""]
		if not cells[i] then return end
	end
	return cells, isStart
end

local function sqName(i) return string.char(97 + i % 8) .. (i // 8 + 1) end

-- позиция в формате FEN, чей ход и мой цвет
local function readState()
	local b = getBoard()
	if not b then return nil, "Доска не найдена" end
	if os.clock() - flipAt < 0.8 then return nil, "Доска переворачивается…" end
	local cells, isStart = readCells(b)
	if not cells then return nil, "Не могу прочитать фигуры (поставь стандартные или начни новую партию)" end

	local turn, ep = nil, "-"
	local hl = b.Squares:FindFirstChild("Highlights")
	local from, to = hl and hl:FindFirstChild("LastFrom"), hl and hl:FindFirstChild("LastTo")
	if isStart then
		turn = "w"
	elseif to and to.Visible and to:GetAttribute("Key") then
		local t = to:GetAttribute("Key") - 1
		local p = cells[t]
		if not p then return nil, "Жду конца хода" end
		turn = p == p:upper() and "b" or "w"
		local f = from and from:GetAttribute("Key")
		if f and p:lower() == "p" and math.abs(t - (f - 1)) == 16 then ep = sqName((t + f - 1) // 2) end
	else
		return nil, "Не понятно, чей ход: жду следующий ход"
	end

	-- ходил ли король (по записи партии)
	local moved = {}
	local screen = b:FindFirstAncestorWhichIsA("LayerCollector")
	local list = screen and screen:FindFirstChild("MoveList", true)
	if list then
		for _, d in ipairs(list:GetDescendants()) do
			local n = d:IsA("TextButton") and tonumber(d.Name:match("^Ply(%d+)$"))
			if n and (d.Text:sub(1, 1) == "K" or d.Text:sub(1, 2) == "O-") then moved[n % 2 == 1 and "w" or "b"] = true end
		end
	end
	local castle = ""
	if not moved.w and cells[4] == "K" then castle ..= (cells[7] == "R" and "K" or "") .. (cells[0] == "R" and "Q" or "") end
	if not moved.b and cells[60] == "k" then castle ..= (cells[63] == "r" and "k" or "") .. (cells[56] == "r" and "q" or "") end

	local rows = {}
	for rank = 7, 0, -1 do
		local s, empty = "", 0
		for file = 0, 7 do
			local p = cells[rank * 8 + file]
			if p then
				if empty > 0 then s ..= empty empty = 0 end
				s ..= p
			else
				empty += 1
			end
		end
		if empty > 0 then s ..= empty end
		rows[#rows + 1] = s
	end
	return { fen = table.concat(rows, "/") .. " " .. turn .. " " .. (castle == "" and "-" or castle) .. " " .. ep .. " 0 1",
		turn = turn, me = colorMode == 2 and "w" or colorMode == 3 and "b" or myColor, board = b }
end

---------------------------------------------------------------- Stockfish
local UCI = "^[a-h][1-8][a-h][1-8][qrbn]?$"
local function askEngine(fen)
	local ok, move = pcall(function()
		local res = game:HttpGet("https://stockfish.online/api/s/v2.php?fen=" .. HttpService:UrlEncode(fen) .. "&depth=" .. Settings.Depth)
		local d = HttpService:JSONDecode(res)
		return d.success and d.bestmove:match("bestmove%s+(%S+)")
	end)
	if ok and move and move:match(UCI) then return move end
	-- запасной сервис
	local req = request or http_request or (syn and syn.request)
	if not req then return end
	ok, move = pcall(function()
		local res = req({ Url = "https://chess-api.com/v1", Method = "POST", Headers = { ["Content-Type"] = "application/json" },
			Body = HttpService:JSONEncode({ fen = fen, depth = Settings.Depth }) })
		return HttpService:JSONDecode(res.Body).move
	end)
	if ok and move and move:match(UCI) then return move end
end

---------------------------------------------------------------- Меню
local mainPage = U.newPage("Main")
U.newTab("Main", "Main")
U.section(mainPage, "ИГРА")
local setStatus = U.Status(mainPage, "Сначала включи авто-игру или подсказку")

local hintRow -- строка про меню: видна, только когда включена авто-игра или подсказка
local hintCard, orderTop, orderBottom
local function updateHintRow()
	if not hintRow or not hintCard then return end
	-- только подсказка: строка под ней; авто-игра (одна или вместе с подсказкой): строка под авто-игрой
	local below = Settings.Hint and not Settings.Auto
	hintRow.LayoutOrder = below and orderBottom or orderTop
	hintCard.LayoutOrder = below and orderTop or orderBottom
	if Settings.Auto or Settings.Hint then U.ui.refresh(mainPage) else hintRow.Visible = false end
end
U.newToggle(mainPage, "Авто-игра", "Сам делает ходы за твой цвет", "Auto", function(on)
	updateHintRow()
	if on then U.notify("Лучше сверни меню хаба или отодвинь от доски. Иначе оно будет мигать во время ходов", nil, "Авто-игра") end
end)
do
	local before = {}
	for _, c in ipairs(mainPage:GetChildren()) do before[c] = true end
	U.Status(mainPage, "Лучше сверни меню хаба или отодвинь от доски")
	for _, c in ipairs(mainPage:GetChildren()) do
		if not before[c] and c:IsA("GuiObject") then hintRow = c end
	end
	-- поиск и сворачивание раздела возвращают видимость, поэтому прячем снова
	if hintRow then
		track(hintRow:GetPropertyChangedSignal("Visible"):Connect(function()
			if not (Settings.Auto or Settings.Hint) and hintRow.Visible then hintRow.Visible = false end
		end))
	end
end
hintCard = U.newToggle(mainPage, "Подсказка", "Подсвечивает лучший ход на доске", "Hint", function(on)
	updateHintRow()
	if on then U.notify("Лучше сверни меню хаба или отодвинь от доски, чтобы видеть подсветку хода", nil, "Подсказка") end
end)
if hintRow then orderTop, orderBottom = hintRow.LayoutOrder, hintCard.LayoutOrder end
local COLORS = { "Авто", "Белые", "Чёрные" }
U.newButton(mainPage, "Мой цвет", "Нажми, если бот перепутал цвет", COLORS[1], function(btn)
	colorMode = colorMode % #COLORS + 1
	btn.Text = COLORS[colorMode]
end)
U.newSlider(mainPage, "Сила (глубина расчёта)", "Depth", 1, 15, "", 1)
U.newSlider(mainPage, "Пауза перед ходом", "Delay", 0, 8000, " мс", 100)
U.newToggle(mainPage, "Случайная пауза", "Время на ход каждый раз разное", "RandomDelay")
U.selectTab("Main")
updateHintRow()

---------------------------------------------------------------- Подсветка и клики
local overlay = U.new("ScreenGui", { Name = "RoChessREZ_Overlay", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 998 }, U.gui.Parent)
local marks = {}
for i = 1, 2 do
	marks[i] = U.new("Frame", { BackgroundColor3 = i == 1 and Color3.fromRGB(250, 204, 21) or Color3.fromRGB(74, 222, 128),
		BackgroundTransparency = 0.45, BorderSizePixel = 0, Visible = false }, overlay)
end
local function hideMarks() marks[1].Visible, marks[2].Visible = false, false end

local function parseSquare(s) return s:byte(1) - 97, tonumber(s:sub(2, 2)) - 1 end
local function squarePos(b, name) -- левый верхний угол клетки в координатах экрана
	local file, rank = parseSquare(name)
	local col, row = file, 7 - rank
	if isFlipped(b) then col, row = 7 - file, rank end
	local sq = b.AbsoluteSize.X / 8
	return b.AbsolutePosition + GuiService:GetGuiInset() + Vector2.new(col * sq, row * sq), sq
end

local function showMarks(b, move)
	for i = 1, 2 do
		local p, sq = squarePos(b, move:sub(i * 2 - 1, i * 2))
		marks[i].Position, marks[i].Size, marks[i].Visible = UDim2.fromOffset(p.X, p.Y), UDim2.fromOffset(sq, sq), true
	end
end

local VIM
pcall(function() VIM = game:GetService("VirtualInputManager") end)
local function click(b, name)
	local p, sq = squarePos(b, name)
	local c = p + Vector2.new(sq / 2, sq / 2)
	-- если меню закрывает клетку, прячем его на время клика
	local hidden = false
	if U.root.Visible and U.gui.Enabled then
		local a = U.win.AbsolutePosition + GuiService:GetGuiInset()
		local z = U.win.AbsoluteSize
		if c.X >= a.X and c.X <= a.X + z.X and c.Y >= a.Y and c.Y <= a.Y + z.Y then
			hidden = true
			U.gui.Enabled = false
			task.wait(0.05)
		end
	end
	if VIM then
		VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
		task.wait(0.05)
		VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
	elseif mousemoveabs and mouse1click then
		mousemoveabs(c.X, c.Y)
		task.wait(0.05)
		mouse1click()
	else
		if hidden then U.gui.Enabled = true end
		return false, "Исполнитель не умеет кликать: пользуйся подсказкой"
	end
	if hidden then
		task.wait(0.05)
		U.gui.Enabled = true
	end
	return true
end

---------------------------------------------------------------- Основной цикл
task.spawn(function()
	local fenCache, move, fails, delayedFor = nil, nil, 0, nil
	local flipSeen = 0
	local result, resultAt = nil, 0
	local over, endPlies, overText, retryAt = false, 0, "", 0
	local function reset() fenCache, move, fails, delayedFor, retryAt = nil, nil, 0, nil, 0 hideMarks() end
	while alive do
		task.wait(0.3)
		pcall(updateColor) -- следим за цветом, даже когда всё выключено
		if os.clock() - resultAt > 1 then
			resultAt = os.clock()
			local ok, r = pcall(gameResult)
			if ok then
				if r and r ~= result then -- окно итога только что появилось
					over, endPlies, overText = true, plyCount, r
					U.notify(r .. " Жду следующей партии…", nil, "Партия окончена")
					reset()
				end
				result = r
			end
		end
		if over then -- новая партия: запись ходов началась заново или доска вернулась в начало
			local b = getBoard()
			local _, isStart = nil, false
			if b then _, isStart = readCells(b) end
			if plyCount < endPlies or (not result and isStart and plyCount == 0) then
				over = false
				reset()
			end
		end
		local ran, err = pcall(function()
			if not (Settings.Auto or Settings.Hint) then hideMarks() setStatus("Сначала включи авто-игру или подсказку") return end
			if over then hideMarks() setStatus(overText .. " Жду следующей партии…") return end
			local s, why = readState()
			if not s then hideMarks() setStatus(why) return end
			if s.turn ~= s.me then hideMarks() setStatus("Ход соперника · ты за " .. (s.me == "w" and "белых" or "чёрных")) return end
			task.wait(0.25) -- позиция должна устояться
			local s2 = readState()
			if not s2 or s2.fen ~= s.fen then return end

			if flipSeen ~= flipAt then flipSeen, fails = flipAt, 0 end -- после переворота пробуем ходить заново
			if fenCache ~= s.fen then fenCache, move, fails, delayedFor = s.fen, nil, 0, nil hideMarks() end
			if not move then
				setStatus("Думаю…")
				move = askEngine(s.fen)
				if not move then setStatus("Жду следующей партии… (нет хода от Stockfish)") task.wait(3) return end
				s2 = readState()
				if not s2 or s2.fen ~= s.fen then return end
			end
			if Settings.Hint then showMarks(s.board, move) else hideMarks() end
			local text = move:sub(1, 2) .. " → " .. move:sub(3, 4)
			if not Settings.Auto then setStatus("Лучший ход: " .. text) return end
			-- после двух промахов не сдаёмся, а пробуем реже: партия могла ещё не начаться
			if fails >= 2 and os.clock() < retryAt then setStatus("Жду начала партии…") return end

			if delayedFor ~= s.fen then
				delayedFor = s.fen
				local d = Settings.Delay / 1000
				if Settings.RandomDelay then d *= 0.5 + math.random() * 1.5 end
				setStatus("Хожу " .. text)
				task.wait(d)
			end
			s2 = readState()
			if not alive or not Settings.Auto or not s2 or s2.fen ~= s.fen then return end
			local ok, msg = click(s2.board, move:sub(1, 2))
			if ok then
				task.wait(0.2)
				ok, msg = click(s2.board, move:sub(3, 4))
			end
			if not ok then
				if fails == 0 then U.notify(msg) end
				setStatus(msg)
				fails, retryAt = math.max(fails, 1) + 1, os.clock() + 4
				return
			end
			if #move == 5 then
				local names = { q = "ферзя", r = "ладью", b = "слона", n = "коня" }
				U.notify("Превращение пешки: выбери " .. names[move:sub(5)])
			end
			for _ = 1, 10 do
				task.wait(0.3)
				local after = readState()
				if after and after.fen ~= s.fen then return end
			end
			fails += 1
			retryAt = os.clock() + 4
		end)
		if not ran then setStatus("Ошибка: " .. tostring(err)) task.wait(2) end
	end
end)

local function unload()
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() overlay:Destroy() end)
	pcall(function() U.gui:Destroy() end)
	if genv.RoChessREZ_Unload == unload then genv.RoChessREZ_Unload = nil end
end
U.closeBtn.MouseButton1Click:Connect(function() U.ui.playClose(unload) end)
genv.RoChessREZ_Unload = unload
track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then U.setHidden(not U.isHidden()) end
end))
