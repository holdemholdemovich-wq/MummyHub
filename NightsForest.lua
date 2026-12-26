-- NightsForest v1.0 — 99 Nights in the Forest: ESP предметов/врагов/детей, телепорты, авто-подбор, мгновенные действия, яркость, Player.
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
if typeof(genv.NightsForestREZ_Unload) == "function" then pcall(genv.NightsForestREZ_Unload) end
genv.NightsForestREZ_Unload = nil

---------------------------------------------------------------- Настройки
local GITHUB_RAW = "https://raw.githubusercontent.com/holdemholdemovich-wq/MummyHub/main/"
local VERSION = "1.0"
local Settings = {
	-- Лес
	ESPItems = false, ESPMobs = false, ESPKids = false, ESPRange = 400,
	Instant = false, AutoPickup = false, PickupRange = 20, FullBright = false,
	-- Player
	Speed = false, SpeedValue = 50, Jump = false, JumpValue = 100, Fly = false, FlySpeed = 60,
	Noclip = false, InfJump = false, Gravity = false, GravityValue = 80,
}

-- ESP, дальность и слайдеры запоминаются между запусками (остальные переключатели — нет)
local SETTINGS_FILE = "NightsForestREZ_settings.json"
local SAVE_KEYS = { "ESPItems", "ESPMobs", "ESPKids", "Instant", "AutoPickup", "FullBright", "Speed", "Jump", "Fly", "Noclip", "InfJump", "Gravity", "ESPRange", "PickupRange", "SpeedValue", "JumpValue", "FlySpeed", "GravityValue" }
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
local saveQueued, snapshot = false, nil
local function saveSettings()
	-- значения запоминаем сразу: закрытие скрипта выключает функции и не должно попасть в файл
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

---------------------------------------------------------------- Помощники
local conns = {}
local function track(cn) conns[#conns + 1] = cn return cn end
local alive = true

local UI_CFG = {
	name = "99 Nights in the Forest", subtitle = "MummyHub", guiName = "NightsForestREZ",
	acc = Color3.fromRGB(52, 211, 153), acc2 = Color3.fromRGB(110, 231, 183),
	icon = "gameimages/99nights.png", displayOrder = 999, winW = 580, winH = 400,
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

---------------------------------------------------------------- Движок: лес
-- Структура (по описаниям сообществ): workspace.Items — предметы, workspace.Characters — мобы и дети, workspace.Map — карта.
-- Всё ниже работает только на клиенте и не зависит от названий Remote-событий.
local function partOf(o)
	if o:IsA("BasePart") then return o end
	if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true) end
	return nil
end
local function isPlayerChar(o) return Players:GetPlayerFromCharacter(o) ~= nil end
local function lname(o) return o.Name:lower() end
local function isKid(o)
	local n = lname(o)
	return n:find("child", 1, true) ~= nil or n:find("kid", 1, true) ~= nil
end
local function rootPart() local _, _, hrp = getChar() return hrp end

-- ESP: подпись с названием и расстоянием над объектом
local KIND_FLAG = { items = "ESPItems", mobs = "ESPMobs", kids = "ESPKids" }
local esp, espN = {}, 0
local function espColor(kind, name)
	local n = name:lower()
	if kind == "kids" then return C.green end
	if kind == "mobs" then return C.red end
	if n:find("diamond", 1, true) or n:find("gem", 1, true) then return Color3.fromRGB(80, 220, 255) end
	if n:find("chest", 1, true) then return C.gold end
	return Color3.fromRGB(235, 235, 247)
end
-- BillboardGui внутри ScreenGui не отображается, поэтому подписи живут в отдельной папке
local oldFolder = gui.Parent:FindFirstChild("NightsForestREZ_ESP")
if oldFolder then oldFolder:Destroy() end
local espHolder = new("Folder", { Name = "NightsForestREZ_ESP" }, gui.Parent)
local function dropTag(o)
	local e = esp[o]
	if e then
		pcall(function() e.bb:Destroy() end)
		esp[o] = nil
		espN -= 1
	end
end
local function clearEsp(kind)
	for o, e in pairs(esp) do
		if not kind or e.kind == kind then dropTag(o) end
	end
end
local function addTag(o, kind)
	if esp[o] or espN >= 300 then return end
	local part = partOf(o)
	if not part then return end
	local hrp = rootPart()
	if hrp and (part.Position - hrp.Position).Magnitude > P.ESPRange then return end -- далёкие не создаём
	local ok, bb = pcall(function()
		return new("BillboardGui", { Adornee = part, AlwaysOnTop = true, Size = UDim2.fromOffset(150, 18), StudsOffset = Vector3.new(0, 2.5, 0),
			LightInfluence = 0, ResetOnSpawn = false }, espHolder)
	end)
	if not ok or not bb then return end
	local lb = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Font = Enum.Font.GothamBold, TextSize = 12,
		TextColor3 = espColor(kind, o.Name), TextStrokeTransparency = 0.35, Text = o.Name }, bb)
	esp[o] = { bb = bb, lb = lb, kind = kind, part = part, name = o.Name }
	espN += 1
end
local function scanEsp()
	local items = workspace:FindFirstChild("Items")
	local chars = workspace:FindFirstChild("Characters")
	if items then
		for _, o in ipairs(items:GetChildren()) do
			if not esp[o] and (o:IsA("Model") or o:IsA("BasePart")) then
				if isKid(o) then
					if P.ESPKids then addTag(o, "kids") end
				elseif P.ESPItems then
					addTag(o, "items")
				end
			end
		end
	end
	if chars then
		for _, o in ipairs(chars:GetChildren()) do
			if not esp[o] and (o:IsA("Model") or o:IsA("BasePart")) and not isPlayerChar(o) then
				if isKid(o) then
					if P.ESPKids then addTag(o, "kids") end
				elseif P.ESPMobs then
					addTag(o, "mobs")
				end
			end
		end
	end
end
task.spawn(function()
	local tick = 0
	while alive do
		if P.ESPItems or P.ESPMobs or P.ESPKids then
			tick += 1
			if tick % 6 == 1 then pcall(scanEsp) end
			local hrp = rootPart()
			for o, e in pairs(esp) do
				if not o.Parent or not e.part.Parent then
					dropTag(o)
				else
					local show = P[KIND_FLAG[e.kind]]
					if show and hrp then
						local d = (e.part.Position - hrp.Position).Magnitude
						show = d <= P.ESPRange
						if show then e.lb.Text = e.name .. "  " .. math.floor(d) else dropTag(o) end
					end
					e.bb.Enabled = show and true or false
				end
			end
		end
		task.wait(0.25)
	end
end)

-- телепорты: к ближайшему объекту нужного вида
local function tpToObject(o)
	local ch, _, hrp = getChar()
	local part = o and partOf(o)
	if not ch or not hrp or not part then return false end
	ch:PivotTo(CFrame.new(part.Position + Vector3.new(0, 4, 0)))
	hrp.AssemblyLinearVelocity = Vector3.zero
	return true
end
local function nearestIn(containers, match)
	local hrp = rootPart()
	if not hrp then return nil end
	local best, bd = nil, math.huge
	for _, c in ipairs(containers) do
		for _, o in ipairs(c:GetChildren()) do
			if (o:IsA("Model") or o:IsA("BasePart")) and not isPlayerChar(o) and match(o) then
				local p = partOf(o)
				if p then
					local d = (p.Position - hrp.Position).Magnitude
					if d < bd then best, bd = o, d end
				end
			end
		end
	end
	return best
end
local function containers()
	local out = {}
	for _, n in ipairs({ "Items", "Characters" }) do
		local c = workspace:FindFirstChild(n)
		if c then out[#out + 1] = c end
	end
	return out
end
local campCache = nil
local function findCampfire()
	if campCache and campCache.Parent then return campCache end
	local map = workspace:FindFirstChild("Map")
	if not map then return nil end
	for _, d in ipairs(map:GetDescendants()) do
		if d:IsA("Model") or d:IsA("BasePart") then
			local n = lname(d)
			if n == "mainfire" or n:find("campfire", 1, true) then campCache = d return d end
		end
	end
	return nil
end

-- мгновенные действия: у всех ProximityPrompt убираем задержку удержания
local promptOrig = setmetatable({}, weak)
local function instantize(p)
	if p:IsA("ProximityPrompt") then
		if promptOrig[p] == nil then promptOrig[p] = p.HoldDuration end
		p.HoldDuration = 0
	end
end
local function setInstant(on)
	if on then
		for _, d in ipairs(workspace:GetDescendants()) do pcall(instantize, d) end
	else
		for p, v in pairs(promptOrig) do
			if p.Parent then pcall(function() p.HoldDuration = v end) end
			promptOrig[p] = nil
		end
	end
end
track(workspace.DescendantAdded:Connect(function(d)
	if P.Instant and d:IsA("ProximityPrompt") then pcall(instantize, d) end
end))

-- авто-подбор: нажимает кнопки подбора у предметов рядом (нужна поддержка fireproximityprompt)
local firedAt = setmetatable({}, weak)
task.spawn(function()
	while alive do
		if P.AutoPickup and fireproximityprompt then
			local hrp = rootPart()
			local items = workspace:FindFirstChild("Items")
			if hrp and items then
				local n = 0
				for _, o in ipairs(items:GetChildren()) do
					if n >= 6 then break end
					local pr = o:FindFirstChildWhichIsA("ProximityPrompt", true)
					local part = pr and pr.Enabled and partOf(o)
					if part and (part.Position - hrp.Position).Magnitude <= P.PickupRange then
						if not firedAt[pr] or os.clock() - firedAt[pr] > 1.5 then
							firedAt[pr] = os.clock()
							n += 1
							pcall(fireproximityprompt, pr)
						end
					end
				end
			end
		end
		task.wait(0.35)
	end
end)

-- яркость: убираем темноту и туман (клиентская, видна только тебе)
local lightOrig, atmOrig = nil, {}
local function saveLight()
	lightOrig = { Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart,
		Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient, GlobalShadows = Lighting.GlobalShadows }
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("Atmosphere") then atmOrig[e] = e.Density end
	end
end
local function applyBright()
	Lighting.Brightness = 2
	Lighting.ClockTime = 14
	Lighting.FogStart = 1e6
	Lighting.FogEnd = 1e6
	Lighting.GlobalShadows = false
	Lighting.Ambient = Color3.fromRGB(170, 170, 170)
	Lighting.OutdoorAmbient = Color3.fromRGB(170, 170, 170)
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("Atmosphere") then e.Density = 0 end
	end
end
local function restoreLight()
	if not lightOrig then return end
	for k, v in pairs(lightOrig) do pcall(function() Lighting[k] = v end) end
	for e, d in pairs(atmOrig) do
		if e.Parent then pcall(function() e.Density = d end) end
		atmOrig[e] = nil
	end
	lightOrig = nil
end
task.spawn(function()
	while alive do
		if P.FullBright then
			if not lightOrig then saveLight() end
			pcall(applyBright)
		end
		task.wait(0.3)
	end
end)

---------------------------------------------------------------- Страницы
local forestPage = newPage("Forest")
local playerPage = newPage("Player")
newTab("Forest", "Forest")
newTab("Player", "Player")

section(forestPage, "ВИДЕТЬ")
newToggle(forestPage, "ESP предметов", "Названия и расстояние, алмазы и сундуки цветные", "ESPItems", function(on) if not on then clearEsp("items") end end)
newToggle(forestPage, "ESP врагов", "Звери и враги видны сквозь стены", "ESPMobs", function(on) if not on then clearEsp("mobs") end end)
newToggle(forestPage, "ESP детей", "Потерянные дети на карте", "ESPKids", function(on) if not on then clearEsp("kids") end end)
newSlider(forestPage, "Дальность ESP", "ESPRange", 100, 1000, " ст.", 50)
newToggle(forestPage, "Яркость", "Без темноты и тумана", "FullBright", function(on) if not on then restoreLight() end end)

section(forestPage, "ТЕЛЕПОРТЫ")
newButton(forestPage, "К костру", "Лагерь с главным огнём", "Go", function(b)
	local c = findCampfire()
	if not c or not tpToObject(c) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшему ребёнку", "Ближайший потерянный ребёнок", "Go", function(b)
	if not tpToObject(nearestIn(containers(), isKid)) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшему сундуку", "Сундуки среди предметов", "Go", function(b)
	local o = nearestIn(containers(), function(x) return lname(x):find("chest", 1, true) ~= nil end)
	if not tpToObject(o) then flash(b, "Не найдено") end
end)
newButton(forestPage, "К ближайшему алмазу", "Алмазы среди предметов", "Go", function(b)
	local o = nearestIn(containers(), function(x) return lname(x):find("diamond", 1, true) ~= nil end)
	if not tpToObject(o) then flash(b, "Не найдено") end
end)

section(forestPage, "СБОР")
newToggle(forestPage, "Мгновенные действия", "Подбор и открытие без удержания", "Instant", function(on)
	task.spawn(function() setInstant(on) end)
end)
newToggle(forestPage, "Авто-подбор рядом", "Сам подбирает предметы возле тебя", "AutoPickup")
newSlider(forestPage, "Радиус подбора", "PickupRange", 10, 40, " ст.", 5)

if P.Instant then task.spawn(setInstant, true) end

local mv = U.movement(playerPage, { state = Settings })

selectTab("Forest")

local function unload()
	alive = false
	if genv.NightsForestREZ_Unload == unload then genv.NightsForestREZ_Unload = nil end
	pcall(mv.stop)
	P.Instant, P.AutoPickup, P.FullBright, P.ESPItems, P.ESPMobs, P.ESPKids = false, false, false, false, false, false
	pcall(setInstant, false)
	pcall(restoreLight)
	pcall(clearEsp)
	espHolder:Destroy()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() gui:Destroy() end)
end
closeBtn.MouseButton1Click:Connect(function() ui.playClose(unload) end)
genv.NightsForestREZ_Unload = unload

track(UserInputService.InputBegan:Connect(function(i, gp)
	if not gp and i.KeyCode == Enum.KeyCode.RightShift then setHidden(not isHidden()) end
end))
