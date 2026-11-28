-- ==========================================
-- ClearSight v3.0 (FIXED & OPTIMIZED)
-- LocalScript: StarterPlayer -> StarterPlayerScripts -> OpusClient
-- ==========================================


-- 1. Выгрузка предыдущей копии скрипта при повторном запуске
if type(_G.OpusClientUnload) == "function" then
	pcall(_G.OpusClientUnload)
end
-- Одиночный LogBat (старая версия скрипта) перед встраиванием: убираем его модель
-- и коннекты, иначе скрытый персонаж останется после правки скрипта.
if type(_G.LogBatCleanup) == "function" then
	pcall(_G.LogBatCleanup)
	_G.LogBatCleanup = nil
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local playerGui = player:WaitForChild("PlayerGui")

local DEFAULT_FOV = camera and camera.FieldOfView or 70
local DEFAULT_CLOCK = Lighting.ClockTime
local DEFAULT_FOG_END = Lighting.FogEnd
local DEFAULT_FOG_COLOR = Lighting.FogColor

-- Реестр соединений и потоков для чистой выгрузки.
-- Обычные массивы: ключи числовые, __mode здесь ничего не собирает.
local connections = {}
local threads = {}
local isAlive = true

local function bind(signal, fn)
	local conn = signal:Connect(fn)
	table.insert(connections, conn)
	return conn
end

local function spawnThread(fn)
	local co = task.spawn(fn)
	table.insert(threads, co)
	return co
end

-- ==========================================
-- ЕДИНЫЙ РЕЕСТР РАНТАЙМА OPUS (v4.0)
-- Один RenderStepped на весь скрипт: части регистрируют тикеры через OPUS.tick().
-- serviceKeys — служебные флаги конфига, которые не должны попадать в ArrayList.
-- ==========================================
local OPUS = {
	tickers = {},
	unloadNames = {
		"OpusPart2Unload", "OpusPart3Unload", "OpusPart4Unload",
		"OpusPart5Unload", "OpusPart6Unload",
		"OpusAntiCheatUnload", "OpusFlyStop", "OpusAntiflingRestore",
	},
	serviceKeys = {
		Theme = true, FurryTheme = true, FurryPrevTheme = true, PngArt = true,
		ArrayList = true, ShowMusicPlayer = true, NowPlayingWidget = true, SongLyrics = true,
		ClientSync = true, ChatNotifications = true, ChatRainbowNick = true, ChatStarNick = true,
		StealSkinBtn = true, SyncDemoBtn = true,
		EspNames = true, MusicLoop = true,
		SkyboxId = true, CarSpeed = true, StretchRatio = true, GraffitiId = true,
		PngArtId = true,
		ChatNickR = true, ChatNickG = true, ChatNickB = true,
		-- Поднастройки модулей: true по умолчанию, но модуль выключен —
		-- в ArrayList им не место.
		BatFling = true, BatHit = true, EspHpBar = true,
		BeautyEspHealth = true, BeautyEspNames = true, BeautyEspDist = true,
		BeautyEspSkeleton = true, BeautyEspGlow = true,
		WorldClouds = true, ParticleGlow = true,
		ACAutoScan = true, ACBlockReports = true, ACKickGuard = true,
		MigratedLegacy = true, AimIgnore = true, ModelType = true,
		MenuScale = true, Panic = true,
		OptShadows = true, OptFx = true, OptTex = true, OptWater = true,
	},
}
_G.OpusRuntime = OPUS

-- Ввод пользователя → рабочий ресурс: цифры → rbxassetid://, URL/asset → как есть,
-- путь к файлу на диске → getcustomasset (Xeno). nil, если прочитать не удалось.
function OPUS.resolveAsset(raw)
	if type(raw) ~= "string" then return nil end
	local s = raw:gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" then return nil end
	if s:match("^%d+$") then return "rbxassetid://" .. s end
	local low = s:lower()
	if low:match("^https?://") or low:match("^rbxasset") then return s end
	if s:match("^%a:[/\\]") or s:match("[/\\]") or low:match("%.[a-z0-9]+$") then
		local fn = getcustomasset or getsynasset
		if type(fn) == "function" then
			local ok, asset = pcall(fn, s)
			if ok and type(asset) == "string" and asset ~= "" then return asset end
		end
		return nil
	end
	return s
end

-- Регистрация тикера возвращает функцию отписки: каждый тикер можно выключить отдельно.
function OPUS.tick(fn)
	if type(fn) ~= "function" then
		return function() end
	end
	local entry = {fn = fn, off = false}
	table.insert(OPUS.tickers, entry)
	return function()
		entry.off = true
	end
end

-- ==========================================
-- НАСТРОЙКИ МОДУЛЕЙ (С СОХРАНЕНИЕМ МЕЖДУ ЗАПУСКАМИ)
-- ==========================================
local DEFAULT_CFG = {
	-- Вкладка: Мир
	CyberGridWorld = false,
	BlackHoleSky = false,
	LightningStorm = false,
	WorldScanner = false,
	MagicCircle = false,
	FloatingCubes = false,
	NeonRain = false,
	SpaceNight = false,
	HyperFOV = false,

	-- Вкладка: Персонаж
	RainbowMode = false,
	SelfChams = false,
	Wings = false,
	WingType = "Ангел",
	Headgear = false,
	HeadType = "Нимб",
	Pets = false,
	PetType = "Смайлик",
	ModelType = "Картофель",
	CustomModel = false,
	BatFling = true,
	BatHit = true,
	HpCounter = true,
	AuraOrbs = false,
	Trail = false,
	TrailType = "Неон",
	JumpCircle = false,
	JumpCircleType = "Двойные",
	GroundCards = false,
	WorldParticles = false,

	-- Вкладка: Бой и Движение
	Aim = false,
	Bhop = false,
	Dash = false,
	ESP = false,
	Tracers = false,
	CustomCrosshair = false,
	ShowMusicPlayer = true,
	Theme = "Steel Blue",

	-- Параметры функций (шестерёнка на карточке)
	Fly = false,
	FlySpeed = 80,
	AimSmooth = 35,
	AimMode = "Ближайший",
	AimWalls = "Нельзя через стены",
	AimIgnore = "",
	FovValue = 108,
	BhopMax = 48,
	BhopBoost = 3.5,
	DashDist = 26,
	DashTime = 0.3,
	SuperDashDist = 55,
	EspFill = 65,
	EspNames = true,
	EspHpBar = true,
	EspColor = "#A0BEFF",
	TracerThick = 2,
	TracerColor = "#A0BEFF",
	TracerOrigin = "Низ экрана",
	HitboxTrans = 65,
	JumpCircleSize = 100,
	TrailLife = 0.9,
	FxColor = "#6E91FF",
	Aura = false,
	AuraType = "Спираль",
	AuraSpeed = 100,
	AuraScale = 100,
	MusicVolume = 70,
	MusicLoop = false,
	SkyboxId = "rbxassetid://159454299",
	GraffitiId = "rbxassetid://6882765159",
	PngArtId = "rbxassetid://6882765159",
	CarSpeed = 95,
	StretchRatio = 0.72,

	-- Новые модули (Anti-AFK, Spectate, масштаб меню, избранное, паника)
	AntiAfk = false,
	Spectate = false,
	Panic = false,
	MenuScale = false,
	UIScale = 0.85,
	Favs = "",
	-- Раздельная оптимизация FPS
	OptShadows = true,
	OptFx = true,
	OptTex = true,
	OptWater = true,
	-- Сохранённые позиции HUD; -99999 = «пользователь не двигал»
	WmX = -99999, WmY = -99999,
	AlX = -99999, AlY = -99999,
	HpX = -99999, HpY = -99999,
	NpX = -99999, NpY = -99999,
	WdwX = -99999, WdwY = -99999,
}

local CFG = _G.OpusSavedCFG or {}
for k, v in pairs(DEFAULT_CFG) do
	if CFG[k] == nil then
		CFG[k] = v
	end
end
_G.OpusSavedCFG = CFG

-- ==========================================
-- КОНФИГ НА ДИСКЕ (переживает перезапуск исполнителя)
-- ==========================================
local CONFIG_DIR = "OpusClient"
local CONFIG_PATH = CONFIG_DIR .. "/config.json"

local function fileIOReady()
	return type(readfile) == "function"
		and type(writefile) == "function"
		and type(isfile) == "function"
end

local function encodeCfgValue(v)
	if type(v) == "boolean" then return tostring(v) end
	if type(v) == "number" then return tostring(v) end
	if type(v) == "string" then
		return '"' .. v:gsub("[\\\"]", "\\%0"):gsub("\n", "\\n"):gsub("\r", "\\r"):gsub("\t", "\\t") .. '"'
	end
	return "nil"
end

local function saveConfig()
	if not fileIOReady() then return end

	local keys = {}
	for k, v in pairs(CFG) do
		local t = type(v)
		if t == "boolean" or t == "number" or t == "string" then
			table.insert(keys, k)
		end
	end
	table.sort(keys)

	local parts = {}
	for _, k in ipairs(keys) do
		table.insert(parts, string.format("%q: %s", k, encodeCfgValue(CFG[k])))
	end

	local ok = pcall(function()
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(CONFIG_DIR) then
			makefolder(CONFIG_DIR)
		end
		writefile(CONFIG_PATH, "{\n\t" .. table.concat(parts, ",\n\t") .. "\n}\n")
	end)
	if not ok then
		print("[Opus] конфиг не сохранён: " .. CONFIG_PATH)
	end
end

-- Разбор config.json по символам: строка с запятыми, кавычками и \n не ломает загрузку.
-- Общий для loadConfig и загрузки слотов: возвращает таблицу key → value.
local function parseCfgValues(data)
	local function decodeCfgString(s, i)
		local out = {}
		i += 1
		while i <= #s do
			local c = s:sub(i, i)
			if c == '"' then
				return table.concat(out), i + 1
			elseif c == "\\" then
				local esc = s:sub(i + 1, i + 1)
				if esc == "n" then
					table.insert(out, "\n")
				elseif esc == "r" then
					table.insert(out, "\r")
				elseif esc == "t" then
					table.insert(out, "\t")
				else
					table.insert(out, esc)
				end
				i += 2
			else
				table.insert(out, c)
				i += 1
			end
		end
		return table.concat(out), i
	end

	local function decodeScalar(s, i)
		local _, wsEnd = s:find("^%s*", i)
		i = wsEnd + 1
		if s:sub(i, i) == '"' then
			return decodeCfgString(s, i)
		end
		local _, valEnd = s:find("^[^,}\r\n]*", i)
		local raw = s:sub(i, valEnd):gsub("^%s+", ""):gsub("%s+$", "")
		if raw == "true" then return true, valEnd + 1 end
		if raw == "false" then return false, valEnd + 1 end
		local num = tonumber(raw)
		if num ~= nil then return num, valEnd + 1 end
		return nil, valEnd + 1
	end

	local out = {}
	local i = 1
	while i <= #data do
		local c = data:sub(i, i)
		if c == '"' then
			local key, j = decodeCfgString(data, i)
			local _, colonEnd = data:find("^%s*", j)
			i = colonEnd + 1
			if data:sub(i, i) == ":" then
				local value
				value, i = decodeScalar(data, i + 1)
				if key ~= "" and value ~= nil then out[key] = value end
			end
		else
			i += 1
		end
	end
	return out
end

local function loadConfig()
	if not fileIOReady() or not isfile(CONFIG_PATH) then return end
	local ok, data = pcall(readfile, CONFIG_PATH)
	if not ok or type(data) ~= "string" or data == "" then return end

	for key, value in pairs(parseCfgValues(data)) do
		local t = type(value)
		if t ~= "boolean" and t ~= "number" and t ~= "string" then continue end
		local expected = DEFAULT_CFG[key]
		if (expected ~= nil and type(expected) == t) or (CFG[key] ~= nil and type(CFG[key]) == t) then
			CFG[key] = value
		end
	end
end

loadConfig()

-- Старые значения ModelType из прошлых версий конфига.
if CFG.ModelType == "Картошка" then
	CFG.ModelType = "Картофель"
elseif CFG.ModelType == "Тун тун сахур" then
	CFG.ModelType = "Бревно"
end

-- Точка наведения и радиус захвата больше не настраиваются:
-- аим всегда берёт ближайшего врага и ведёт в голову.
CFG.AimPart = nil
CFG.AimRadius = nil

local MAIN_COLOR = Color3.fromRGB(110, 145, 255)
local SECOND_COLOR = Color3.fromRGB(160, 190, 255)

local function hexToColor3(hex, fallback)
	if type(hex) == "string" and #hex == 7 and hex:sub(1, 1) == "#" then
		local r = tonumber(hex:sub(2, 3), 16)
		local g = tonumber(hex:sub(4, 5), 16)
		local b = tonumber(hex:sub(6, 7), 16)
		if r and g and b then
			return Color3.fromRGB(r, g, b)
		end
	end
	return fallback or MAIN_COLOR
end

local function getVisualColor(offset)
	if CFG.RainbowMode then
		return Color3.fromHSV(((os.clock() * 0.22) + (offset or 0)) % 1, 0.75, 1)
	end
	if CFG.FxColor then
		return hexToColor3(CFG.FxColor, MAIN_COLOR)
	end
	return MAIN_COLOR
end

local function colorToHex(col)
	return string.format("#%02X%02X%02X",
		math.floor(col.R * 255 + 0.5),
		math.floor(col.G * 255 + 0.5),
		math.floor(col.B * 255 + 0.5))
end

-- Контрастный текст для акцентных кнопок: светлый акцент не должен давать белый на белом.
local function contrastText(col)
	local lum = 0.2126 * col.R + 0.7152 * col.G + 0.0722 * col.B
	if lum > 0.58 then return Color3.fromRGB(16, 16, 18) end
	return Color3.fromRGB(242, 242, 246)
end

-- Папка для 3D-визуалов
local oldFolder = workspace:FindFirstChild("VisualsFolder_Local")
if oldFolder then oldFolder:Destroy() end
local vFolder = Instance.new("Folder", workspace)
vFolder.Name = "VisualsFolder_Local"

-- Get-or-create звук клика: «Мяу» вместо щелчка.
local clickSound = SoundService:FindFirstChild("OpusClickSound") or Instance.new("Sound", SoundService)
clickSound.Name = "OpusClickSound"
clickSound.SoundId = "rbxassetid://5104257032"
clickSound.Volume = 0.28
clickSound.PlaybackSpeed = 2.6

local function playSound(on)
	clickSound.PlaybackSpeed = on and 2.6 or 2.1
	clickSound:Play()
end

-- ==========================================
-- ПАЛИТРА И ХЕЛПЕРЫ ИНТЕРФЕЙСА (MATERIAL DESIGN 3, DARK)
-- ==========================================
local THEME = {
	bgTop = Color3.fromRGB(16, 17, 21),
	bgBottom = Color3.fromRGB(11, 12, 16),
	sidebar = Color3.fromRGB(19, 20, 25),
	card = Color3.fromRGB(29, 30, 36),
	cardHover = Color3.fromRGB(38, 40, 48),
	accent = Color3.fromRGB(169, 194, 255),
	accent2 = Color3.fromRGB(214, 226, 255),
	accentSoft = Color3.fromRGB(35, 45, 66),
	off = Color3.fromRGB(48, 51, 60),
	text = Color3.fromRGB(228, 226, 233),
	sub = Color3.fromRGB(169, 174, 186),
	stroke = Color3.fromRGB(67, 71, 80),
}

local function sameColor(a, b)
	return math.abs(a.R - b.R) < 0.01 and math.abs(a.G - b.G) < 0.01 and math.abs(a.B - b.B) < 0.01
end

-- Реестр тем: элемент помечает свою роль один раз при создании.
-- Смена темы ходит по реестру и не сравнивает цвета — чужие элементы не перекрашиваются.
local themed = {
	bg = setmetatable({}, {__mode = "k"}),
	text = setmetatable({}, {__mode = "k"}),
	scroll = setmetatable({}, {__mode = "k"}),
	stroke = setmetatable({}, {__mode = "k"}),
}

local function themeBg(obj, role)
	obj.BackgroundColor3 = THEME[role]
	themed.bg[obj] = role
	return obj
end

local function themeText(obj, role)
	obj.TextColor3 = THEME[role]
	themed.text[obj] = role
	return obj
end

local function themeScroll(obj, role)
	obj.ScrollBarImageColor3 = THEME[role]
	themed.scroll[obj] = role
	return obj
end

-- Шкала форм M3: все радиусы сводятся к 8 / 12 / 16 / 28.
local function corner(parent, r)
	local c = Instance.new("UICorner", parent)
	local radius = r or 12
	if radius <= 4 then
		radius = 8
	elseif radius <= 10 then
		radius = 12
	elseif radius <= 16 then
		radius = 16
	else
		radius = 28
	end
	c.CornerRadius = UDim.new(0, radius)
	return c
end

local function stroke(parent, color, trans, thick)
	local s = Instance.new("UIStroke", parent)
	s.Color = color or THEME.stroke
	s.Transparency = trans or 0.2
	s.Thickness = thick or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	-- Тегуем только обводки, окрашенные ролевой краской: динамические цвета не трогаем.
	for _, role in ipairs({ "stroke", "accent", "accent2", "accentSoft", "card", "off" }) do
		if sameColor(s.Color, THEME[role]) then
			themed.stroke[s] = role
			break
		end
	end
	return s
end

-- ==========================================
-- 1. МЕНЮ OPUS CLIENT [RightShift / Insert / M]
-- ==========================================

-- Общая таблица хэндлов интерфейса: держит регистры главного чанка ниже лимита Roblox (200)
local UI = {}
-- Старую копию ищем и в playerGui, и в gethui(): иначе после перезапуска
-- под CoreGui остаётся второй экземпляр меню.
local oldGui = playerGui:FindFirstChild("OpusBeautifulGui")
if not oldGui and type(gethui) == "function" then
	pcall(function()
		local h = gethui()
		if h then oldGui = h:FindFirstChild("OpusBeautifulGui") end
	end)
end
if oldGui then oldGui:Destroy() end

local menuBlur = Lighting:FindFirstChild("OpusMenuBlur") or Instance.new("BlurEffect", Lighting)
menuBlur.Name = "OpusMenuBlur"
menuBlur.Size = 8

local guiParent = playerGui
if type(gethui) == "function" then
	pcall(function() guiParent = gethui() or playerGui end)
end
local gui = Instance.new("ScreenGui", guiParent)
gui.Name = "OpusBeautifulGui"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 3

-- Строгая плоская вотермарка слева сверху
UI.watermark = Instance.new("Frame", gui)
UI.watermark.Position = UDim2.fromOffset(12, 134)
UI.watermark.Size = UDim2.fromOffset(220, 26)
themeBg(UI.watermark, "bgBottom")
UI.watermark.BackgroundTransparency = 0.05
corner(UI.watermark, 4)
UI.wmStroke = stroke(UI.watermark, THEME.stroke, 0.1, 1)

UI.wmDot = Instance.new("Frame", UI.watermark)
UI.wmDot.Position = UDim2.fromOffset(0, 0)
UI.wmDot.Size = UDim2.new(0, 2, 1, 0)
themeBg(UI.wmDot, "accent")
UI.wmDot.BorderSizePixel = 0

UI.wmText = Instance.new("TextLabel", UI.watermark)
UI.wmText.Position = UDim2.fromOffset(10, 0)
UI.wmText.Size = UDim2.new(1, -16, 1, 0)
UI.wmText.BackgroundTransparency = 1
UI.wmText.Font = Enum.Font.GothamMedium
UI.wmText.TextSize = 11
UI.wmText.TextXAlignment = Enum.TextXAlignment.Left
UI.wmText.RichText = true
themeText(UI.wmText, "text")
UI.wmText.Text = "ClearSight  |  60 fps  |  00:00"

-- Уведомления справа снизу
UI.toastHolder = Instance.new("Frame", gui)
UI.toastHolder.AnchorPoint = Vector2.new(1, 1)
UI.toastHolder.Position = UDim2.new(1, -14, 1, -104)
UI.toastHolder.Size = UDim2.fromOffset(210, 190)
UI.toastHolder.BackgroundTransparency = 1
UI.toastLayout = Instance.new("UIListLayout", UI.toastHolder)
UI.toastLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
UI.toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
UI.toastLayout.Padding = UDim.new(0, 4)
UI.toastLayout.SortOrder = Enum.SortOrder.LayoutOrder

local toastCounter = 0
local function showToast(moduleName, state)
	toastCounter += 1
	local activeToasts = {}
	for _, ch in ipairs(UI.toastHolder:GetChildren()) do
		if ch:IsA("Frame") then table.insert(activeToasts, ch) end
	end
	table.sort(activeToasts, function(a, b) return a.LayoutOrder < b.LayoutOrder end)
	while #activeToasts >= 4 do
		table.remove(activeToasts, 1):Destroy()
	end

	local box = Instance.new("Frame", UI.toastHolder)
	box.LayoutOrder = toastCounter
	box.Size = UDim2.fromOffset(200, 36)
	themeBg(box, "bgBottom")
	box.BackgroundTransparency = 0.04
	corner(box, 4)
	stroke(box, THEME.stroke, 0.1, 1)

	local bar = Instance.new("Frame", box)
	bar.Size = UDim2.new(0, 2, 1, 0)
	bar.BackgroundColor3 = state and THEME.accent or THEME.sub
	bar.BorderSizePixel = 0

	local t1 = Instance.new("TextLabel", box)
	t1.Position = UDim2.fromOffset(10, 4)
	t1.Size = UDim2.new(1, -16, 0, 14)
	t1.BackgroundTransparency = 1
	t1.Font = Enum.Font.GothamMedium
	t1.TextSize = 12
	t1.TextXAlignment = Enum.TextXAlignment.Left
	t1.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(t1, "text")
	t1.Text = moduleName

	local t2 = Instance.new("TextLabel", box)
	t2.Position = UDim2.fromOffset(10, 18)
	t2.Size = UDim2.new(1, -16, 0, 14)
	t2.BackgroundTransparency = 1
	t2.Font = Enum.Font.Gotham
	t2.TextSize = 10
	t2.TextXAlignment = Enum.TextXAlignment.Left
	t2.TextColor3 = state and THEME.accent or THEME.sub
	t2.Text = state and "включено" or "выключено"

	task.delay(1.5, function()
		if box and box.Parent then
			TweenService:Create(box, TweenInfo.new(0.15), {BackgroundTransparency = 1}):Play()
			TweenService:Create(t1, TweenInfo.new(0.15), {TextTransparency = 1}):Play()
			TweenService:Create(t2, TweenInfo.new(0.15), {TextTransparency = 1}):Play()
			task.wait(0.15)
			if box and box.Parent then box:Destroy() end
		end
	end)
end

-- Главное окно
UI.window = Instance.new("Frame", gui)
UI.window.AnchorPoint = Vector2.new(0.5, 0.5)
UI.window.Position = UDim2.new(0.5, 0, 0.5, 24)
UI.window.Size = UDim2.fromOffset(1080, 650)
UI.window.BackgroundColor3 = Color3.new(1, 1, 1)
UI.window.BackgroundTransparency = 0
UI.window.ClipsDescendants = true
corner(UI.window, 28)

UI.winStroke = stroke(UI.window, THEME.stroke, 0.15, 1)
UI.winGrad = Instance.new("UIGradient", UI.window)
UI.winGrad.Color = ColorSequence.new(THEME.bgTop, THEME.bgBottom)
UI.winGrad.Rotation = 90

-- Масштаб меню (UI Scale): один UIScale на всё окно.
UI.uiScale = Instance.new("UIScale", UI.window)
UI.menuScaleTarget = 1
function UI.applyMenuScale()
	UI.menuScaleTarget = (CFG.MenuScale and (tonumber(CFG.UIScale) or 0.85)) or 1
	if UI.uiScale and UI.uiScale.Parent then
		UI.uiScale.Scale = UI.menuScaleTarget
	end
end

UI.topBar = Instance.new("Frame", UI.window)
UI.topBar.Size = UDim2.new(1, 0, 0, 56)
UI.topBar.BackgroundTransparency = 1

UI.sepTop = Instance.new("Frame", UI.topBar)
UI.sepTop.Position = UDim2.new(0, 18, 1, -1)
UI.sepTop.Size = UDim2.new(1, -36, 0, 1)
themeBg(UI.sepTop, "stroke")
UI.sepTop.BackgroundTransparency = 0.35
UI.sepTop.BorderSizePixel = 0

UI.logoBox = Instance.new("Frame", UI.topBar)
UI.logoBox.Position = UDim2.fromOffset(46, 19)
UI.logoBox.Size = UDim2.fromOffset(4, 18)
themeBg(UI.logoBox, "accent")
UI.logoBox.BorderSizePixel = 0
corner(UI.logoBox, 2)

UI.titleLbl = Instance.new("TextLabel", UI.topBar)
UI.titleLbl.Position = UDim2.fromOffset(56, 0)
UI.titleLbl.Size = UDim2.fromOffset(96, 56)
UI.titleLbl.BackgroundTransparency = 1
UI.titleLbl.Font = Enum.Font.GothamBold
UI.titleLbl.TextSize = 14
UI.titleLbl.TextXAlignment = Enum.TextXAlignment.Left
themeText(UI.titleLbl, "text")
UI.titleLbl.Text = "ClearSight"

UI.buildLbl = Instance.new("TextLabel", UI.topBar)
UI.buildLbl.Position = UDim2.fromOffset(154, 0)
UI.buildLbl.Size = UDim2.fromOffset(34, 56)
UI.buildLbl.BackgroundTransparency = 1
UI.buildLbl.Font = Enum.Font.Gotham
UI.buildLbl.TextSize = 10
UI.buildLbl.TextXAlignment = Enum.TextXAlignment.Left
themeText(UI.buildLbl, "sub")
UI.buildLbl.Text = "3.4"

UI.hintLbl = Instance.new("TextLabel", UI.topBar)
UI.hintLbl.Position = UDim2.fromOffset(208, 0)
UI.hintLbl.Size = UDim2.fromOffset(340, 56)
UI.hintLbl.BackgroundTransparency = 1
UI.hintLbl.Font = Enum.Font.Gotham
UI.hintLbl.TextSize = 11
UI.hintLbl.TextXAlignment = Enum.TextXAlignment.Left
themeText(UI.hintLbl, "sub")
UI.hintLbl.Text = "RShift меню   ·   G аим   ·   LCtrl рывок"

UI.userAvatar = Instance.new("ImageLabel", UI.topBar)
UI.userAvatar.AnchorPoint = Vector2.new(1, 0)
UI.userAvatar.Position = UDim2.new(1, -92, 0, 15)
UI.userAvatar.Size = UDim2.fromOffset(26, 26)
themeBg(UI.userAvatar, "card")
corner(UI.userAvatar, 8)
stroke(UI.userAvatar, THEME.stroke, 0.25, 1)

spawnThread(function()
	-- Аватарка ClearSight: кристалл из SVG, собран из Frame — Roblox не грузит SVG.
	UI.csBox = Instance.new("Frame", UI.topBar)
	UI.csBox.Position = UDim2.fromOffset(14, 15)
	UI.csBox.Size = UDim2.fromOffset(26, 26)
	UI.csBox.BackgroundTransparency = 1
	UI.csBox.BorderSizePixel = 0

	UI.csOuter = Instance.new("Frame", UI.csBox)
	UI.csOuter.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.csOuter.Position = UDim2.fromScale(0.5, 0.5)
	UI.csOuter.Size = UDim2.fromOffset(17, 17)
	UI.csOuter.Rotation = 45
	UI.csOuter.BackgroundTransparency = 1
	UI.csOuter.BorderSizePixel = 0
	local csOutStroke = Instance.new("UIStroke", UI.csOuter)
	csOutStroke.Color = Color3.fromRGB(255, 255, 255)
	csOutStroke.Thickness = 1.5
	csOutStroke.Transparency = 0.1

	UI.csInner = Instance.new("Frame", UI.csBox)
	UI.csInner.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.csInner.Position = UDim2.fromScale(0.5, 0.5)
	UI.csInner.Size = UDim2.fromOffset(9, 9)
	UI.csInner.Rotation = 45
	UI.csInner.BackgroundTransparency = 1
	UI.csInner.BorderSizePixel = 0
	local csInStroke = Instance.new("UIStroke", UI.csInner)
	csInStroke.Color = Color3.fromRGB(0, 229, 255)
	csInStroke.Thickness = 1.25

	UI.csCore = Instance.new("Frame", UI.csBox)
	UI.csCore.AnchorPoint = Vector2.new(0.5, 0.5)
	UI.csCore.Position = UDim2.fromScale(0.5, 0.5)
	UI.csCore.Size = UDim2.fromOffset(5, 5)
	UI.csCore.Rotation = 45
	UI.csCore.BackgroundColor3 = Color3.fromRGB(0, 229, 255)
	UI.csCore.BackgroundTransparency = 0.15
	UI.csCore.BorderSizePixel = 0

	-- Анимации: пульс свечения ядра и медленное вращение внешнего ромба.
	TweenService:Create(UI.csCore, TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {BackgroundTransparency = 0.75}):Play()
	TweenService:Create(UI.csOuter, TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), {Rotation = 405}):Play()
	TweenService:Create(UI.csInner, TweenInfo.new(2.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Size = UDim2.fromOffset(12, 12)}):Play()

	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	end)
	if ok and UI.userAvatar.Parent then UI.userAvatar.Image = img end
end)

UI.userNameLbl = Instance.new("TextLabel", UI.topBar)
UI.userNameLbl.AnchorPoint = Vector2.new(1, 0)
UI.userNameLbl.Position = UDim2.new(1, -100, 0, 0)
UI.userNameLbl.Size = UDim2.fromOffset(150, 56)
UI.userNameLbl.BackgroundTransparency = 1
UI.userNameLbl.Font = Enum.Font.GothamMedium
UI.userNameLbl.TextSize = 12
UI.userNameLbl.TextXAlignment = Enum.TextXAlignment.Right
themeText(UI.userNameLbl, "sub")
UI.userNameLbl.TextTruncate = Enum.TextTruncate.AtEnd
UI.userNameLbl.Text = player.Name

local menuOpen = true
-- Флаги в UI, чтобы не держать регистры главного чанка (лимит 200).
UI.hoveringCloseBtn = false
-- Tween блюра анимации запуска: закрыли меню во время анимации — отменяем,
-- иначе твин допишет Size = 8 поверх закрытого окна. Лежит в UI, чтобы не
-- добавлять регистр в главный чанк (лимит 200).
UI.launchBlurTween = nil

-- ==========================================
-- 1.1 Анимация «разбитого стекла» при открытии/закрытии меню
-- (перенос cracked by Home0crack): закрытие — по окну расходятся трещины,
-- осколки с копией содержимого разлетаются, крутятся и гаснут; открытие —
-- то же задом наперёд: осколки прилетают и собираются в окно.
-- Константы и состояние — поля UI.*: главный чанк у лимита (199/200).
-- ==========================================
UI.shCrackTime = 0.12 -- сколько длится «трескание» перед разлётом, сек
UI.shCrackGap = 5     -- ширина трещин, px
UI.shFlyTime = 0.6    -- сколько осколки летят, сек
UI.shMaxDelay = 0.07  -- осколки срываются не одновременно, сек
UI.shGravity = 900    -- гравитация осколков, px/с²
UI.shOpenTime = 0.6   -- сборка окна при открытии, сек
UI.shCols = 3         -- окно раскалывается на колонки осколков
UI.shRows = 2         -- и на ряды (разрезы каждой строки свои — кладка)
UI.shatterConn = nil
UI.shatterId = 0      -- защита от повторных нажатий во время анимации

UI.shatterClear = function()
	if UI.shatterConn then
		UI.shatterConn:Disconnect()
		UI.shatterConn = nil
	end
	if UI.shatterPieces then
		for _, piece in ipairs(UI.shatterPieces) do
			piece.shard:Destroy()
		end
		table.clear(UI.shatterPieces)
	end
	if UI.shatterLayer then
		UI.shatterLayer.Visible = false
	end
end

-- Положение, поворот и прозрачность осколка через tau секунд после начала.
UI.shatterApply = function(piece, tau)
	local t = math.max(0, tau - piece.delay)
	local crack = math.clamp(t / UI.shCrackTime, 0, 1)
	local fly = math.max(0, t - UI.shCrackTime)
	local flyProgress = math.clamp(fly / UI.shFlyTime, 0, 1)

	local offset = piece.direction * UI.shCrackGap * crack
		+ piece.velocity * fly
		+ Vector2.new(0, 0.5 * UI.shGravity * fly * fly)
	local position = piece.home + offset

	piece.shard.Position = UDim2.fromOffset(position.X, position.Y)
	piece.shard.Rotation = piece.crackRotation * crack + piece.spin * fly
	piece.depth.Scale = 1 - (1 - piece.farScale) * flyProgress
	piece.edge.Transparency = 1 - 0.75 * crack
	piece.shard.GroupTransparency = math.clamp((flyProgress - 0.35) / 0.65, 0, 1)
end

-- Снимок окна, разрезанный на осколки CanvasGroup с копией содержимого.
UI.shatterBuild = function()
	UI.shatterClear()

	local layer = UI.shatterLayer
	if not layer or not layer.Parent then
		layer = Instance.new("Frame", gui)
		layer.Name = "ShardLayer"
		layer.AnchorPoint = Vector2.new(0.5, 0.5)
		layer.BackgroundTransparency = 1
		layer.BorderSizePixel = 0
		layer.ZIndex = 50 -- выше окна и вотермарки, пока окно скрыто
		UI.shatterLayer = layer
		UI.shatterScale = Instance.new("UIScale", layer)
	end
	layer.Position = UI.window.Position
	layer.Size = UI.window.Size
	UI.shatterScale.Scale = UI.uiScale.Scale
	layer.Visible = true

	-- Снимок: полная копия окна без UIScale (масштаб уже на слое осколков).
	local snap = UI.window:Clone()
	snap.Name = "Snapshot"
	snap.Visible = true
	snap.AnchorPoint = Vector2.new(0, 0)
	snap.Position = UDim2.fromOffset(0, 0)
	for _, child in ipairs(snap:GetChildren()) do
		if child:IsA("UIScale") then
			child:Destroy()
		end
	end
	-- Скрытые вкладки и страницы из снимка выкидываем: так проще и легче.
	for _, d in ipairs(snap:GetDescendants()) do
		if d.Parent and d:IsA("GuiObject") and not d.Visible then
			d:Destroy()
		end
	end

	-- Разрезы с джиттером: трещины идут неровно, не сеткой.
	local function randomCuts(count, jitter)
		local cuts = { 0 }
		for i = 1, count - 1 do
			cuts[i + 1] = (i + (math.random() - 0.5) * jitter) / count
		end
		cuts[count + 1] = 1
		return cuts
	end

	local winSize = Vector2.new(UI.window.Size.X.Offset, UI.window.Size.Y.Offset)
	local center = winSize / 2
	local yCuts = randomCuts(UI.shRows, 0.35)
	local total = UI.shCols * UI.shRows
	local pieces = {}

	for row = 1, UI.shRows do
		local xCuts = randomCuts(UI.shCols, 0.25)
		for column = 1, UI.shCols do
			local x0 = math.floor(xCuts[column] * winSize.X)
			local x1 = math.floor(xCuts[column + 1] * winSize.X)
			local y0 = math.floor(yCuts[row] * winSize.Y)
			local y1 = math.floor(yCuts[row + 1] * winSize.Y)
			local pieceSize = Vector2.new(x1 - x0, y1 - y0)
			local home = Vector2.new(x0, y0) + pieceSize / 2

			local shard = Instance.new("CanvasGroup", layer)
			shard.AnchorPoint = Vector2.new(0.5, 0.5)
			shard.Position = UDim2.fromOffset(home.X, home.Y)
			shard.Size = UDim2.fromOffset(pieceSize.X, pieceSize.Y)
			shard.BackgroundTransparency = 1
			shard.BorderSizePixel = 0

			local copy = (#pieces == total - 1) and snap or snap:Clone()
			copy.Position = UDim2.fromOffset(-x0, -y0)
			copy.Parent = shard

			-- Светящийся край осколка — цвет трещин при «трескании».
			local edge = Instance.new("UIStroke", shard)
			edge.Color = THEME.accent
			edge.Thickness = 1.5
			edge.Transparency = 1

			local depth = Instance.new("UIScale", shard)
			local direction = home - center
			direction = direction.Magnitude > 1 and direction.Unit or Vector2.new(0, -1)

			pieces[#pieces + 1] = {
				shard = shard,
				edge = edge,
				depth = depth,
				home = home,
				direction = direction,
				crackRotation = (math.random() - 0.5) * 5,
				velocity = direction * (320 + math.random() * 100)
					+ Vector2.new(0, -60 - math.random() * 80),
				-- каждая половина заваливается наружу
				spin = (direction.X < 0 and -1 or 1) * (25 + math.random() * 20),
				farScale = 0.3 + math.random() * 0.25, -- насколько «вглубь» улетает
				delay = math.random() * UI.shMaxDelay,
			}
		end
	end
	UI.shatterPieces = pieces
end

-- opening = true — сборка из осколков, false — разлёт.
UI.shatterPlay = function(opening)
	UI.shatterId += 1
	local myId = UI.shatterId

	UI.window.Visible = false -- окно скрыто: его роль играют осколки
	UI.shatterBuild()

	local total = UI.shMaxDelay + UI.shCrackTime + UI.shFlyTime
	local pieces = UI.shatterPieces
	local started = os.clock()

	if opening then
		-- Осколки стартуют разлетевшимися.
		for _, piece in ipairs(pieces) do
			UI.shatterApply(piece, total)
		end
	end

	UI.shatterConn = RunService.RenderStepped:Connect(function()
		-- pcall: ошибка кадра не должна оставить меню навсегда скрытым.
		local ok, err = pcall(function()
			local elapsed = os.clock() - started
			if opening then
				-- прилетают быстро и мягко «встают» на место
				local u = math.clamp(elapsed / UI.shOpenTime, 0, 1)
				local tau = total * (1 - u) ^ 2
				for _, piece in ipairs(pieces) do
					UI.shatterApply(piece, tau)
				end
				if u >= 1 then
					UI.shatterClear()
					if UI.shatterId == myId then
						UI.window.Visible = true
					end
				end
			else
				for _, piece in ipairs(pieces) do
					UI.shatterApply(piece, elapsed)
				end
				if elapsed >= total then
					UI.shatterClear()
				end
			end
		end)
		if not ok then
			UI.shatterClear()
			UI.window.Visible = menuOpen
			warn("[ClearSight] shatter tick: " .. tostring(err))
		end
	end)
end

local function toggleMenu()
	menuOpen = not menuOpen
	if UI.launchBlurTween then
		pcall(function() UI.launchBlurTween:Cancel() end)
		UI.launchBlurTween = nil
	end
	menuBlur.Size = menuOpen and 8 or 0
	-- pcall: сбой анимации не должен ломать открытие/закрытие меню.
	local ok, err = pcall(UI.shatterPlay, menuOpen)
	if not ok then
		UI.shatterClear()
		UI.window.Visible = menuOpen
		warn("[ClearSight] shatter: " .. tostring(err))
		showToast("Shatter error — F9", false)
	end
end

local function styleHeaderBtn(btn)
	themeBg(btn, "card")
	btn.BackgroundTransparency = 0.35
	btn.AutoButtonColor = false
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 12
	themeText(btn, "sub")
	corner(btn, 8)
	stroke(btn, THEME.stroke, 0.4, 1)
	btn.MouseEnter:Connect(function() btn.BackgroundTransparency = 0; themeText(btn, "text") end)
	btn.MouseLeave:Connect(function() btn.BackgroundTransparency = 0.35; themeText(btn, "sub") end)
end

UI.minBtn = Instance.new("TextButton", UI.topBar)
UI.minBtn.AnchorPoint = Vector2.new(1, 0)
UI.minBtn.Position = UDim2.new(1, -52, 0, 15)
UI.minBtn.Size = UDim2.fromOffset(26, 26)
UI.minBtn.Text = "–"
styleHeaderBtn(UI.minBtn)
UI.minBtn.MouseButton1Click:Connect(toggleMenu)

UI.closeBtn = Instance.new("TextButton", UI.topBar)
UI.closeBtn.AnchorPoint = Vector2.new(1, 0)
UI.closeBtn.Position = UDim2.new(1, -18, 0, 15)
UI.closeBtn.Size = UDim2.fromOffset(26, 26)
UI.closeBtn.Text = "X"
styleHeaderBtn(UI.closeBtn)
UI.closeBtn.MouseButton1Click:Connect(toggleMenu)

-- Не начинать перетаскивание окна с зажатия на кнопках шапки.
UI.closeBtn.MouseEnter:Connect(function() UI.hoveringCloseBtn = true end)
UI.closeBtn.MouseLeave:Connect(function() UI.hoveringCloseBtn = false end)
UI.minBtn.MouseEnter:Connect(function() UI.hoveringCloseBtn = true end)
UI.minBtn.MouseLeave:Connect(function() UI.hoveringCloseBtn = false end)

UI.wmBtn = Instance.new("TextButton", UI.watermark)
UI.wmBtn.Size = UDim2.fromScale(1, 1)
UI.wmBtn.BackgroundTransparency = 1
UI.wmBtn.Text = ""
UI.wmBtn.MouseButton1Click:Connect(function()
	if UI.watermark:GetAttribute("HudDragged") then return end
	toggleMenu()
end)

local dragging, dragStart, startPos = false, nil, nil
UI.topBar.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 and not UI.hoveringCloseBtn then
		dragging = true
		dragStart = inp.Position
		startPos = UI.window.Position
	end
end)
bind(UIS.InputEnded, function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
		dragging = false
		CFG.WdwX = UI.window.Position.X.Offset
		CFG.WdwY = UI.window.Position.Y.Offset
		saveConfig()
	end
end)
bind(UIS.InputChanged, function(inp)
	if dragging and inp.UserInputType == Enum.UserInputType.MouseMovement then
		local delta = inp.Position - dragStart
		UI.window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end)

-- Сохранённая позиция окна: смещение от центра, масштаб остаётся 0.5/0.5.
if CFG.WdwX > -99999 and CFG.WdwY > -99999 then
	UI.window.Position = UDim2.new(0.5, CFG.WdwX, 0.5, CFG.WdwY)
end

-- Перетаскивание HUD-элементов с сохранением позиции в конфиг.
-- Кадр получает Active=true, иначе InputBegan от него не приходит.
function UI.makeHudDraggable(frame, xKey, yKey)
	frame.Active = true
	local defPos = frame.Position
	local sx, sy = CFG[xKey], CFG[yKey]
	if type(sx) == "number" and type(sy) == "number" and sx > -99999 and sy > -99999 then
		frame.Position = UDim2.new(defPos.X.Scale, sx, defPos.Y.Scale, sy)
	end
	local draggingH, dragStartH, startPosH, movedH = false, nil, nil, false
	frame.InputBegan:Connect(function(inp)
		if inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		draggingH, movedH = true, false
		dragStartH = inp.Position
		startPosH = frame.Position
	end)
	bind(UIS.InputEnded, function(inp)
		if inp.UserInputType ~= Enum.UserInputType.MouseButton1 or not draggingH then return end
		draggingH = false
		if not movedH then return end
		CFG[xKey] = frame.Position.X.Offset
		CFG[yKey] = frame.Position.Y.Offset
		frame:SetAttribute("HudDragged", true)
		task.delay(0.2, function()
			if frame.Parent then frame:SetAttribute("HudDragged", false) end
		end)
		saveConfig()
	end)
	bind(UIS.InputChanged, function(inp)
		if not draggingH or inp.UserInputType ~= Enum.UserInputType.MouseMovement then return end
		local delta = inp.Position - dragStartH
		if delta.Magnitude > 3 then movedH = true end
		frame.Position = UDim2.new(startPosH.X.Scale, startPosH.X.Offset + delta.X, startPosH.Y.Scale, startPosH.Y.Offset + delta.Y)
	end)
end
UI.makeHudDraggable(UI.watermark, "WmX", "WmY")

-- Боковая панель
UI.sidebar = Instance.new("Frame", UI.window)
UI.sidebar.Position = UDim2.fromOffset(0, 56)
UI.sidebar.Size = UDim2.new(0, 216, 1, -56)
themeBg(UI.sidebar, "sidebar")
UI.sidebar.BackgroundTransparency = 0.02
UI.sidebar.BorderSizePixel = 0

UI.sepSide = Instance.new("Frame", UI.sidebar)
UI.sepSide.Position = UDim2.new(1, -1, 0, 0)
UI.sepSide.Size = UDim2.new(0, 1, 1, 0)
themeBg(UI.sepSide, "stroke")
UI.sepSide.BackgroundTransparency = 0.5
UI.sepSide.BorderSizePixel = 0

-- Поиск по функциям: русский и английский ввод
UI.searchBox = Instance.new("TextBox", UI.sidebar)
UI.searchBox.Position = UDim2.fromOffset(14, 16)
UI.searchBox.Size = UDim2.new(1, -28, 0, 36)
themeBg(UI.searchBox, "card")
UI.searchBox.BackgroundTransparency = 0.15
UI.searchBox.BorderSizePixel = 0
UI.searchBox.Font = Enum.Font.Gotham
UI.searchBox.TextSize = 12
themeText(UI.searchBox, "text")
UI.searchBox.PlaceholderText = "Поиск / search"
UI.searchBox.PlaceholderColor3 = THEME.sub
UI.searchBox.TextXAlignment = Enum.TextXAlignment.Left
UI.searchBox.Text = ""
UI.searchBox.ClearTextOnFocus = false
corner(UI.searchBox, 24)
local searchStroke = stroke(UI.searchBox, THEME.stroke, 0.35, 1)
local searchPad = Instance.new("UIPadding", UI.searchBox)
searchPad.PaddingLeft = UDim.new(0, 10)
UI.searchBox.Focused:Connect(function() searchStroke.Transparency = 0 end)
UI.searchBox.FocusLost:Connect(function() searchStroke.Transparency = 0.35 end)

-- Кнопка мастера конфига
UI.wizardBtn = Instance.new("TextButton", UI.sidebar)
UI.wizardBtn.Position = UDim2.fromOffset(14, 60)
UI.wizardBtn.Size = UDim2.new(1, -28, 0, 38)
themeBg(UI.wizardBtn, "accent")
UI.wizardBtn.BackgroundTransparency = 0
UI.wizardBtn.BorderSizePixel = 0
UI.wizardBtn.AutoButtonColor = false
UI.wizardBtn.Font = Enum.Font.GothamBold
UI.wizardBtn.TextSize = 12
UI.wizardBtn.Text = "Сделать конфиг"
UI.wizardBtn.TextColor3 = contrastText(THEME.accent)
corner(UI.wizardBtn, 24)
UI.wizardBtn.MouseEnter:Connect(function() UI.wizardBtn.BackgroundTransparency = 0.12 end)
UI.wizardBtn.MouseLeave:Connect(function() UI.wizardBtn.BackgroundTransparency = 0 end)

UI.sideSplit = Instance.new("Frame", UI.sidebar)
UI.sideSplit.Position = UDim2.fromOffset(14, 114)
UI.sideSplit.Size = UDim2.new(1, -28, 0, 1)
themeBg(UI.sideSplit, "stroke")
UI.sideSplit.BackgroundTransparency = 0.45
UI.sideSplit.BorderSizePixel = 0

UI.tabsLbl = Instance.new("TextLabel", UI.sidebar)
UI.tabsLbl.Position = UDim2.fromOffset(18, 126)
UI.tabsLbl.Size = UDim2.new(1, -36, 0, 14)
UI.tabsLbl.BackgroundTransparency = 1
UI.tabsLbl.Font = Enum.Font.GothamBold
UI.tabsLbl.TextSize = 9
UI.tabsLbl.TextXAlignment = Enum.TextXAlignment.Left
themeText(UI.tabsLbl, "sub")
UI.tabsLbl.Text = "ФУНКЦИИ"

UI.tabHolder = Instance.new("ScrollingFrame", UI.sidebar)
UI.tabHolder.Position = UDim2.fromOffset(10, 146)
UI.tabHolder.Size = UDim2.new(1, -20, 1, -206)
UI.tabHolder.BackgroundTransparency = 1
UI.tabHolder.BorderSizePixel = 0
UI.tabHolder.ScrollBarThickness = 0
UI.tabHolder.CanvasSize = UDim2.new()
UI.tabHolder.AutomaticCanvasSize = Enum.AutomaticSize.Y
UI.tabHolder.ScrollingDirection = Enum.ScrollingDirection.Y
UI.tabHolder.ClipsDescendants = true
UI.tabLayout = Instance.new("UIListLayout", UI.tabHolder)
UI.tabLayout.Padding = UDim.new(0, 3)
UI.tabLayout.SortOrder = Enum.SortOrder.LayoutOrder

UI.footerLbl = Instance.new("TextLabel", UI.sidebar)
UI.footerLbl.Position = UDim2.new(0, 18, 1, -34)
UI.footerLbl.Size = UDim2.new(1, -36, 0, 18)
UI.footerLbl.BackgroundTransparency = 1
UI.footerLbl.Font = Enum.Font.Gotham
UI.footerLbl.TextSize = 10
UI.footerLbl.TextXAlignment = Enum.TextXAlignment.Left
themeText(UI.footerLbl, "sub")
UI.footerLbl.Text = "build 3.4   ·   config: OpusClient"

UI.contentArea = Instance.new("Frame", UI.window)
UI.contentArea.Position = UDim2.fromOffset(232, 74)
UI.contentArea.Size = UDim2.new(1, -512, 1, -90)
UI.contentArea.BackgroundTransparency = 1

local tabs = {}
local currentTab = nil
local cardRefreshers = {}
local onBhopChanged = nil

-- Поиск: русский и английский ввод. Внутренности держим в функции, чтобы не
-- раздувать регистры главного чанка.
local function OpusSearchBuild()
	UI.searchResults = Instance.new("ScrollingFrame", UI.contentArea)
	UI.searchResults.Size = UDim2.fromScale(1, 1)
	UI.searchResults.BackgroundTransparency = 1
	UI.searchResults.BorderSizePixel = 0
	UI.searchResults.ScrollBarThickness = 2
	themeScroll(UI.searchResults, "accent")
	UI.searchResults.AutomaticCanvasSize = Enum.AutomaticSize.Y
	UI.searchResults.CanvasSize = UDim2.new()
	UI.searchResults.Visible = false
	UI.searchResults.ZIndex = 5
	local searchRows = Instance.new("UIListLayout", UI.searchResults)
	searchRows.Padding = UDim.new(0, 6)
	searchRows.SortOrder = Enum.SortOrder.LayoutOrder
	local searchPadR = Instance.new("UIPadding", UI.searchResults)
	searchPadR.PaddingTop = UDim.new(0, 1)
	searchPadR.PaddingRight = UDim.new(0, 6)

	-- Английские синонимы ключей: запрос «hat» находит «Головные аксессуары».
	local SEARCH_ALIAS = {
	Aim = "aim aimbot target lock",
	ESP = "esp wallhack outline see players",
	Tracers = "tracers lines",
	TargetEspShards = "esp shards target",
	Hitboxes = "hitbox hitboxes",
	Bhop = "bhop bunnyhop jump",
	Fly = "fly flight полет полёт летать",
	Dash = "dash sprint speed",
	SuperDash = "dash boost",
	WallHop = "wall jump climb",
	Antifling = "fling antifling",
	Headgear = "hat halo crown horns headgear",
	Wings = "wings angel demon",
	Trail = "trail trace",
	Pets = "pet companion",
	Aura = "aura glow",
	Halo = "halo ring crown head glow",
	Crystals = "crystals orbit gems diamonds",
	EnergySphere = "sphere energy ring orb",
	LightCloak = "cloak light ribbons cape",
	GroundPulse = "pulse ground ring wave",
	AuraOrbs = "aura orbs",
	JumpCircle = "jump circle ring",
	BottomCircle = "circle ring",
	MagicCircle = "magic circle",
	GraffitiMode = "graffiti sticker decal",
	SpawnCar = "car vehicle",
	PngArt = "png art image",
	ClientSync = "sync synchronization",
	SyncDemoBtn = "sync demo test",
	SyncStatusBtn = "sync status channel",
	BeautyESP = "esp beauty beautiful box skeleton health",
	WorldColor = "world color fog clouds atmosphere sky weather",
	Particles = "particles sparks fire smoke dust snow stars emitter",
	HideCoreGui = "hide roblox topbar coregui chat backpack icons",
	CustomSkybox = "skybox sky",
	SpaceNight = "space night stars",
	NeonRain = "rain neon",
	LightningStorm = "lightning storm thunder",
	BlackHoleSky = "black hole sky",
	FloatingCubes = "cubes floating",
	GroundCards = "cards ground",
	WorldParticles = "particles world",
	FurryTheme = "theme furry",
	RainbowMode = "rainbow theme",
	ShadersPro = "shaders lighting graphics",
	CustomLighting = "lighting brightness",
	ScreenStretch = "stretch aspect screen",
	HyperFOV = "fov zoom",
	WorldScanner = "scanner scan list",
	Stand = "stand jojo",
	SelfChams = "chams color character",
	CustomModel = "custom model кастомная модель картофель бревно",
	HpCounter = "hp counter health счётчик хп здоровье",
	ParticleText = "text particles dollars binary code one zero",
	LimbFlow = "limbs flow",
	HeadlessKorblox = "headless korblox",
	NowPlayingWidget = "music now playing",
	SongLyrics = "lyrics words",
	ShowMusicPlayer = "music player",
	CustomCrosshair = "crosshair aim",
	HitEffectMyHits = "hit effect sound",
	Arraylist = "arraylist list active",
	ArrayList = "arraylist list active",
	StealSkinBtn = "skin steal",
	Optimize = "optimization optimize fps boost performance lag shadows",
	ACBypass = "anticheat anti cheat bypass protection kick reports",
	ACAutoScan = "anticheat autoscan detect scripts",
	ACBlockReports = "anticheat block reports remotes",
	ACKickGuard = "anticheat kick guard",
	ACSafeMove = "anticheat speed limit walk",
	ACScanBtn = "anticheat scan",
	ACStatusBtn = "anticheat status",
	ConfigsSave = "configs save preset",
	ConfigsLoad = "configs load preset",
	AimMode = "aim mode target nearest crosshair ближайший прицел",
	AimWalls = "aim walls wall check через стены видимость",
}

-- Английские синонимы вкладок.
local TAB_ALIAS = {
	["Мир и Небо"] = "world sky",
	["Персонаж"] = "character",
	["Бой и Мувмент"] = "combat movement",
	["Темы"] = "themes colors",
	["Музыка"] = "music",
	["Разное"] = "misc other",
	["Чат"] = "chat",
	["Конфиги"] = "configs config presets save load files",
	["Античит"] = "anticheat anti cheat bypass protection",
}

local SEARCH_LAT = {
	["а"] = "a", ["б"] = "b", ["в"] = "v", ["г"] = "g", ["д"] = "d",
	["е"] = "e", ["ё"] = "e", ["ж"] = "zh", ["з"] = "z", ["и"] = "i",
	["й"] = "y", ["к"] = "k", ["л"] = "l", ["м"] = "m", ["н"] = "n",
	["о"] = "o", ["п"] = "p", ["р"] = "r", ["с"] = "s", ["т"] = "t",
	["у"] = "u", ["ф"] = "f", ["х"] = "h", ["ц"] = "c", ["ч"] = "ch",
	["ш"] = "sh", ["щ"] = "sch", ["ъ"] = "", ["ы"] = "y", ["ь"] = "",
	["э"] = "e", ["ю"] = "yu", ["я"] = "ya",
}

local function searchNorm(s)
	return (s:lower():gsub("ё", "е"):gsub("Ё", "е"))
end

local function searchLatin(s)
	return (searchNorm(s):gsub("[%z\1-\127\194-\244][\128-\191]*", function(ch)
		return SEARCH_LAT[ch] or ch
	end))
end

local function searchCardText(entry)
	local tabName = entry.tab.name or ""
	local hay = entry.title .. " " .. entry.desc .. " " .. entry.key .. " " .. tabName
	local alias = SEARCH_ALIAS[entry.key]
	if alias then hay = hay .. " " .. alias end
	local tabAlias = TAB_ALIAS[tabName]
	if tabAlias then hay = hay .. " " .. tabAlias end
	return searchNorm(hay)
end

local function searchMatch(entry, normQuery, latQuery)
	local hay = searchCardText(entry)
	if hay:find(normQuery, 1, true) then return true end
	return searchLatin(hay):find(latQuery, 1, true) ~= nil
end

local function searchRun(raw)
	local normQuery = searchNorm(raw):gsub("^%s+", ""):gsub("%s+$", "")
	UI.searchActive = normQuery ~= ""
	local active = UI.searchActive
	UI.searchResults.Visible = active
	for _, ch in ipairs(UI.searchResults:GetChildren()) do
		if ch:IsA("TextButton") or ch:IsA("TextLabel") then ch:Destroy() end
	end
	if not active then
		for name, t in pairs(tabs) do
			t.page.Visible = (name == currentTab)
		end
		return
	end
	local latQuery = searchLatin(normQuery)
	for _, t in pairs(tabs) do t.page.Visible = false end
	local shown = 0
	local seenKeys = {}
	for _, entry in ipairs(UI.cardIndex) do
		if entry.card.Parent and searchMatch(entry, normQuery, latQuery)
			and (entry.key == nil or not seenKeys[entry.key]) then
			if entry.key then seenKeys[entry.key] = true end
			shown += 1
			local row = Instance.new("TextButton", UI.searchResults)
			row.LayoutOrder = shown
			row.Size = UDim2.new(1, -6, 0, 58)
			themeBg(row, "card")
			row.BackgroundTransparency = 0.15
			row.AutoButtonColor = false
			row.BorderSizePixel = 0
			row.Text = ""
			corner(row, 9)
			local rowStroke = stroke(row, THEME.stroke, 0.45, 1)

			local nameLbl = Instance.new("TextLabel", row)
			nameLbl.Position = UDim2.fromOffset(16, 9)
			nameLbl.Size = UDim2.new(1, -130, 0, 18)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.GothamMedium
			nameLbl.TextSize = 13
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			themeText(nameLbl, "text")
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.Text = entry.title

			local descLbl = Instance.new("TextLabel", row)
			descLbl.Position = UDim2.fromOffset(16, 30)
			descLbl.Size = UDim2.new(1, -130, 0, 18)
			descLbl.BackgroundTransparency = 1
			descLbl.Font = Enum.Font.Gotham
			descLbl.TextSize = 10
			descLbl.TextXAlignment = Enum.TextXAlignment.Left
			themeText(descLbl, "sub")
			descLbl.TextTruncate = Enum.TextTruncate.AtEnd
			descLbl.Text = entry.desc

			local tagLbl = Instance.new("TextLabel", row)
			tagLbl.AnchorPoint = Vector2.new(1, 0)
			tagLbl.Position = UDim2.new(1, -14, 0, 10)
			tagLbl.Size = UDim2.fromOffset(110, 16)
			tagLbl.BackgroundTransparency = 1
			tagLbl.Font = Enum.Font.Gotham
			tagLbl.TextSize = 10
			tagLbl.TextXAlignment = Enum.TextXAlignment.Right
			themeText(tagLbl, "sub")
			tagLbl.TextTruncate = Enum.TextTruncate.AtEnd
			tagLbl.Text = entry.tab.name or ""

			row.MouseEnter:Connect(function()
				themeBg(row, "cardHover")
				rowStroke.Color = THEME.accent
			end)
			row.MouseLeave:Connect(function()
				themeBg(row, "card")
				rowStroke.Color = THEME.stroke
			end)
			row.MouseButton1Click:Connect(function()
				if entry.tab.select then entry.tab.select() end
				if entry.card.Parent and entry.tab.page then
					task.defer(function()
						if not entry.card.Parent then return end
						local page = entry.tab.page
						local offset = entry.card.AbsolutePosition.Y - page.AbsolutePosition.Y
						page.CanvasPosition = Vector2.new(0, math.max(0, page.CanvasPosition.Y + offset - 8))
					end)
				end
			end)
		end
	end
	if shown == 0 then
		local empty = Instance.new("TextLabel", UI.searchResults)
		empty.Size = UDim2.new(1, -4, 0, 40)
		empty.BackgroundTransparency = 1
		empty.Font = Enum.Font.Gotham
		empty.TextSize = 11
		themeText(empty, "sub")
		empty.TextXAlignment = Enum.TextXAlignment.Left
		empty.Text = "Ничего не найдено / nothing found"
	end
end

	UI.cardIndex = {}
	UI.searchActive = false
	UI.searchRun = searchRun
	UI.searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		searchRun(UI.searchBox.Text)
	end)
end
OpusSearchBuild()

local function refreshAllCards()
	-- Записи — {fn, card, key}; уничтоженные копии (перестройка избранного) выкидываем.
	local j = 0
	for i = 1, #cardRefreshers do
		local e = cardRefreshers[i]
		if e.card and e.card.Parent then
			j += 1
			cardRefreshers[j] = e
			e.fn(false)
		end
	end
	for i = #cardRefreshers, j + 1, -1 do
		cardRefreshers[i] = nil
	end
end

-- Вкладки без эмодзи (второй аргумент игнорируется)
local function createTab(tabName, _)
	local btn = Instance.new("TextButton", UI.tabHolder)
	btn.Size = UDim2.new(1, 0, 0, 40)
	themeBg(btn, "card")
	btn.BackgroundTransparency = 1
	btn.AutoButtonColor = false
	btn.Text = ""
	corner(btn, 24)

	local indicator = Instance.new("Frame", btn)
	indicator.Position = UDim2.fromOffset(0, 10)
	indicator.Size = UDim2.fromOffset(3, 20)
	themeBg(indicator, "accent")
	indicator.BorderSizePixel = 0
	indicator.Visible = false
	corner(indicator, 2)

	local lbl = Instance.new("TextLabel", btn)
	lbl.Position = UDim2.fromOffset(16, 0)
	lbl.Size = UDim2.new(1, -22, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(lbl, "sub")
	lbl.Text = tabName

	local page = Instance.new("ScrollingFrame", UI.contentArea)
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 2
	themeScroll(page, "accent")
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.CanvasSize = UDim2.new()
	page.Visible = false

	local pad = Instance.new("UIPadding", page)
	pad.PaddingTop = UDim.new(0, 1)
	pad.PaddingLeft = UDim.new(0, 1)
	pad.PaddingRight = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)

	local grid = Instance.new("UIGridLayout", page)
	grid.CellSize = UDim2.new(0.5, -6, 0, 104)
	grid.CellPadding = UDim2.fromOffset(12, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder

	local tabObj = {btn = btn, ind = indicator, lbl = lbl, page = page, count = 0, name = tabName}
	tabs[tabName] = tabObj

	local function selectThis()
		currentTab = tabName
		if UI.searchActive then
			UI.searchActive = false
			UI.searchResults.Visible = false
			UI.searchBox.Text = ""
		end
		if UI.settingsPanel then UI.settingsPanel.Visible = false end
		for name, t in pairs(tabs) do
			local active = (name == tabName)
			t.page.Visible = active
			t.ind.Visible = false
			t.btn.BackgroundTransparency = active and 0 or 1
			t.btn.BackgroundColor3 = active and THEME.accentSoft or THEME.card
			t.lbl.TextColor3 = active and THEME.text or THEME.sub
		end
	end

	btn.MouseEnter:Connect(function()
		if currentTab ~= tabName then btn.BackgroundTransparency = 0.55; themeBg(btn, "card") end
	end)
	btn.MouseLeave:Connect(function()
		if currentTab ~= tabName then btn.BackgroundTransparency = 1 end
	end)

	tabObj.select = selectThis
	btn.MouseButton1Click:Connect(selectThis)
	if not currentTab then selectThis() end
	return tabObj
end

local function addCard(tabObj, titleText, descText, key, onChange)
	tabObj.count += 1
	local card = Instance.new("TextButton", tabObj.page)
	card.LayoutOrder = tabObj.count
	themeBg(card, "card")
	card.BackgroundTransparency = 0
	card.AutoButtonColor = false
	card.Text = ""
	corner(card, 10)

	local cStroke = stroke(card, THEME.stroke, 0.35, 1)

	local strip = Instance.new("Frame", card)
	strip.Position = UDim2.new(0, 0, 0, 14)
	strip.Size = UDim2.new(0, 3, 0, 30)
	themeBg(strip, "accent")
	strip.BorderSizePixel = 0
	strip.Visible = false
	corner(strip, 2)

	local tLbl = Instance.new("TextLabel", card)
	tLbl.Position = UDim2.fromOffset(16, 15)
	tLbl.Size = UDim2.new(1, -84, 0, 18)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Enum.Font.GothamMedium
	tLbl.TextSize = 13
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(tLbl, "text")
	tLbl.Text = titleText

	local dLbl = Instance.new("TextLabel", card)
	dLbl.Position = UDim2.fromOffset(16, 38)
	dLbl.Size = UDim2.new(1, -32, 0, 48)
	dLbl.BackgroundTransparency = 1
	dLbl.Font = Enum.Font.Gotham
	dLbl.TextSize = 11
	dLbl.TextWrapped = true
	dLbl.TextXAlignment = Enum.TextXAlignment.Left
	dLbl.TextYAlignment = Enum.TextYAlignment.Top
	themeText(dLbl, "sub")
	dLbl.Text = descText

	local pill = Instance.new("Frame", card)
	pill.AnchorPoint = Vector2.new(1, 0)
	pill.Position = UDim2.new(1, -16, 0, 16)
	pill.Size = UDim2.fromOffset(36, 18)
	themeBg(pill, "off")
	corner(pill, 9)

	local knob = Instance.new("Frame", pill)
	knob.AnchorPoint = Vector2.new(0, 0.5)
	knob.Position = UDim2.new(0, 2, 0.5, 0)
	knob.Size = UDim2.fromOffset(14, 14)
	themeBg(knob, "text")
	corner(knob, 7)

	local function updateCard(animate)
		local on = CFG[key]
		local targetPill = on and THEME.accent or THEME.off
		local targetPos = on and UDim2.new(1, -16, 0.5, 0) or UDim2.new(0, 2, 0.5, 0)
		cStroke.Color = on and THEME.accent or THEME.stroke
		cStroke.Transparency = on and 0.35 or 0.55
		knob.BackgroundColor3 = contrastText(targetPill)
		strip.Visible = on

		if animate then
			TweenService:Create(pill, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {BackgroundColor3 = targetPill}):Play()
			TweenService:Create(knob, TweenInfo.new(0.12, Enum.EasingStyle.Quad), {Position = targetPos}):Play()
		else
			pill.BackgroundColor3 = targetPill
			knob.Position = targetPos
		end
	end

	table.insert(cardRefreshers, {fn = updateCard, card = card, key = key})

	-- Регистрируем переключатель: им пользуются бинды из «ОБНОВЛЕНИЕ ЧАСТЬ 1»
	local function toggleCard()
		CFG[key] = not CFG[key]
		-- Все копии карточки (в т.ч. в «Избранном») показывают одно состояние.
		for _, e in ipairs(cardRefreshers) do
			if e.key == key and e.card and e.card.Parent then e.fn(true) end
		end
		playSound(CFG[key])
		showToast(titleText, CFG[key])
		if onChange then onChange(CFG[key]) end
		saveConfig()
	end
	_G.OpusCardToggles = _G.OpusCardToggles or {}
	_G.OpusCardToggles[key] = toggleCard
	_G.OpusCardChange = _G.OpusCardChange or {}
	_G.OpusCardChange[key] = onChange
	_G.OpusCardDesc = _G.OpusCardDesc or {}
	_G.OpusCardDesc[key] = descText
	card:SetAttribute("OpusCfgKey", key)
	card.MouseButton1Click:Connect(toggleCard)
	UI.cardIndex[#UI.cardIndex + 1] = {card = card, tab = tabObj, title = titleText, desc = descText, key = key}

	local gear = Instance.new("TextButton", card)
	gear.AnchorPoint = Vector2.new(1, 1)
	gear.Position = UDim2.new(1, -16, 1, -14)
	gear.Size = UDim2.fromOffset(30, 20)
	themeBg(gear, "off")
	gear.BackgroundTransparency = 0.45
	gear.AutoButtonColor = false
	gear.Font = Enum.Font.GothamBold
	gear.Text = "···"
	gear.TextSize = 12
	themeText(gear, "sub")
	gear.ZIndex = 2
	corner(gear, 6)
	gear.MouseButton1Click:Connect(function()
		if _G.OpusOpenSettings then _G.OpusOpenSettings(card) end
	end)
	gear.MouseEnter:Connect(function() themeText(gear, "accent"); gear.BackgroundTransparency = 0.2 end)
	gear.MouseLeave:Connect(function() themeText(gear, "sub"); gear.BackgroundTransparency = 0.45 end)

	-- Звёздочка «В избранное»: та же карточка появляется на вкладке «Избранное».
	local star = Instance.new("TextButton", card)
	star.Name = "FavStar"
	star.Position = UDim2.new(1, -68, 0, 16)
	star.Size = UDim2.fromOffset(16, 16)
	star.BackgroundTransparency = 1
	star.AutoButtonColor = false
	star.Font = Enum.Font.GothamBold
	star.TextSize = 14
	star.Text = "☆"
	star.ZIndex = 3
	local function refreshStar()
		if OPUS.fav and key and OPUS.fav.has(key) then
			star.Text = "★"
			themeText(star, "accent")
		else
			star.Text = "☆"
			themeText(star, "sub")
		end
	end
	star.MouseButton1Click:Connect(function()
		if OPUS.fav and key then OPUS.fav.toggle(key) end
	end)
	star.MouseEnter:Connect(function()
		if not (OPUS.fav and key and OPUS.fav.has(key)) then themeText(star, "text") end
	end)
	star.MouseLeave:Connect(refreshStar)
	refreshStar()

	card.MouseEnter:Connect(function()
		themeBg(card, "cardHover")
		cStroke.Transparency = 0.15
	end)
	card.MouseLeave:Connect(function()
		themeBg(card, "card")
		cStroke.Transparency = CFG[key] and 0.35 or 0.55
	end)

	updateCard(false)
end

-- ==========================================
-- 2. СТИЛЬНЫЙ TARGET HUD
-- ==========================================
UI.hud = Instance.new("Frame", gui)
UI.hud.AnchorPoint = Vector2.new(0.5, 1)
UI.hud.Position = UDim2.new(0.5, 0, 1, -55)
UI.hud.Size = UDim2.fromOffset(250, 62)
themeBg(UI.hud, "bgBottom")
UI.hud.BackgroundTransparency = 0.12
UI.hud.Visible = false
corner(UI.hud, 10)
UI.hudStroke = stroke(UI.hud, THEME.accent, 0.3, 1.2)

UI.hudAvatar = Instance.new("ImageLabel", UI.hud)
UI.hudAvatar.Position = UDim2.fromOffset(8, 7)
UI.hudAvatar.Size = UDim2.fromOffset(48, 48)
themeBg(UI.hudAvatar, "card")
corner(UI.hudAvatar, 8)

UI.hudNpcBadge = Instance.new("TextLabel", UI.hudAvatar)
UI.hudNpcBadge.Size = UDim2.fromScale(1, 1)
UI.hudNpcBadge.BackgroundTransparency = 1
UI.hudNpcBadge.Font = Enum.Font.GothamBlack
UI.hudNpcBadge.TextSize = 14
themeText(UI.hudNpcBadge, "text")
UI.hudNpcBadge.Text = "NPC"
UI.hudNpcBadge.Visible = false

UI.hudDisplay = Instance.new("TextLabel", UI.hud)
UI.hudDisplay.Position = UDim2.fromOffset(64, 7)
UI.hudDisplay.Size = UDim2.new(1, -72, 0, 18)
UI.hudDisplay.BackgroundTransparency = 1
UI.hudDisplay.Font = Enum.Font.GothamBold
UI.hudDisplay.TextSize = 14
UI.hudDisplay.TextXAlignment = Enum.TextXAlignment.Left
UI.hudDisplay.TextTruncate = Enum.TextTruncate.AtEnd
themeText(UI.hudDisplay, "text")

UI.hudUser = Instance.new("TextLabel", UI.hud)
UI.hudUser.Position = UDim2.fromOffset(64, 23)
UI.hudUser.Size = UDim2.new(1, -135, 0, 14)
UI.hudUser.BackgroundTransparency = 1
UI.hudUser.Font = Enum.Font.Gotham
UI.hudUser.TextSize = 11
UI.hudUser.TextXAlignment = Enum.TextXAlignment.Left
UI.hudUser.TextTruncate = Enum.TextTruncate.AtEnd
themeText(UI.hudUser, "sub")

UI.hudHpText = Instance.new("TextLabel", UI.hud)
UI.hudHpText.AnchorPoint = Vector2.new(1, 0)
UI.hudHpText.Position = UDim2.new(1, -10, 0, 31)
UI.hudHpText.Size = UDim2.fromOffset(90, 14)
UI.hudHpText.BackgroundTransparency = 1
UI.hudHpText.Font = Enum.Font.GothamBold
UI.hudHpText.TextSize = 11
UI.hudHpText.TextXAlignment = Enum.TextXAlignment.Right
themeText(UI.hudHpText, "text")

UI.hudBarBg = Instance.new("Frame", UI.hud)
UI.hudBarBg.Position = UDim2.fromOffset(64, 47)
UI.hudBarBg.Size = UDim2.new(1, -74, 0, 6)
themeBg(UI.hudBarBg, "off")
corner(UI.hudBarBg, 3)

UI.hudBarFill = Instance.new("Frame", UI.hudBarBg)
UI.hudBarFill.Size = UDim2.fromScale(1, 1)
themeBg(UI.hudBarFill, "accent")
corner(UI.hudBarFill, 3)

-- Счётчик собственного здоровья рядом со шкалой HP.
UI.selfHp = Instance.new("Frame", gui)
UI.selfHp.Position = UDim2.fromOffset(12, 96)
UI.selfHp.Size = UDim2.fromOffset(116, 30)
themeBg(UI.selfHp, "bgBottom")
UI.selfHp.BackgroundTransparency = 0.12
UI.selfHp.BorderSizePixel = 0
UI.selfHp.Visible = false
corner(UI.selfHp, 28)
UI.selfHpStroke = stroke(UI.selfHp, THEME.accent, 0.35, 1)
UI.makeHudDraggable(UI.selfHp, "HpX", "HpY")

UI.selfHpDot = Instance.new("Frame", UI.selfHp)
UI.selfHpDot.Position = UDim2.fromOffset(12, 11)
UI.selfHpDot.Size = UDim2.fromOffset(8, 8)
themeBg(UI.selfHpDot, "accent")
UI.selfHpDot.BorderSizePixel = 0
corner(UI.selfHpDot, 8)

UI.selfHpText = Instance.new("TextLabel", UI.selfHp)
UI.selfHpText.Position = UDim2.fromOffset(26, 3)
UI.selfHpText.Size = UDim2.new(1, -34, 0, 16)
UI.selfHpText.BackgroundTransparency = 1
UI.selfHpText.Font = Enum.Font.GothamBold
UI.selfHpText.TextSize = 12
UI.selfHpText.TextXAlignment = Enum.TextXAlignment.Left
themeText(UI.selfHpText, "text")
UI.selfHpText.Text = "100"

UI.selfHpBarBg = Instance.new("Frame", UI.selfHp)
UI.selfHpBarBg.Position = UDim2.fromOffset(12, 21)
UI.selfHpBarBg.Size = UDim2.new(1, -24, 0, 4)
themeBg(UI.selfHpBarBg, "off")
UI.selfHpBarBg.BorderSizePixel = 0
corner(UI.selfHpBarBg, 8)

UI.selfHpBarFill = Instance.new("Frame", UI.selfHpBarBg)
UI.selfHpBarFill.Size = UDim2.fromScale(1, 1)
themeBg(UI.selfHpBarFill, "accent")
UI.selfHpBarFill.BorderSizePixel = 0
corner(UI.selfHpBarFill, 8)

local function OpusHpCounterLoop()
	while isAlive do
		task.wait(0.2)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local show = (CFG.HpCounter ~= false) and hum ~= nil
		UI.selfHp.Visible = show
		if show then
			local hp = math.max(0, math.ceil(hum.Health))
			local ratio = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
			local col = ratio > 0.6 and Color3.fromRGB(76, 217, 123)
				or (ratio > 0.3 and Color3.fromRGB(255, 193, 61) or Color3.fromRGB(255, 82, 82))
			UI.selfHpText.Text = tostring(hp)
			UI.selfHpBarFill.Size = UDim2.fromScale(ratio, 1)
			UI.selfHpBarFill.BackgroundColor3 = col
			UI.selfHpStroke.Color = col
			UI.selfHpDot.BackgroundColor3 = col
		end
	end
end
spawnThread(OpusHpCounterLoop)

-- ==========================================
-- 3. МИРОВЫЕ ВИЗУАЛЫ
-- ==========================================
local bhCore = Instance.new("Part", vFolder)
bhCore.Shape = Enum.PartType.Ball
bhCore.Size = Vector3.new(75, 75, 75)
bhCore.Color = Color3.fromRGB(5, 5, 8)
bhCore.Material = Enum.Material.SmoothPlastic
bhCore.Anchored, bhCore.CanCollide, bhCore.CanQuery = true, false, false
bhCore.Transparency = 1

local bhRings = {}
for r = 1, 3 do
	local ringParts = {}
	for i = 1, 24 do
		local seg = Instance.new("Part", vFolder)
		seg.Anchored, seg.CanCollide, seg.CanQuery = true, false, false
		seg.Material = Enum.Material.Neon
		seg.Transparency = 1
		ringParts[i] = seg
	end
	bhRings[r] = ringParts
end

local sealOuter, sealInner = {}, {}
for i = 1, 6 do
	local p1 = Instance.new("Part", vFolder)
	p1.Anchored, p1.CanCollide, p1.CanQuery = true, false, false
	p1.Material = Enum.Material.Neon
	p1.Transparency = 1
	sealOuter[i] = p1

	local p2 = p1:Clone()
	p2.Parent = vFolder
	sealInner[i] = p2
end

local monoCubes = {}
for i = 1, 12 do
	local cube = Instance.new("Part", vFolder)
	cube.Size = Vector3.new(2.2, 2.2, 2.2)
	cube.Anchored, cube.CanCollide, cube.CanQuery = true, false, false
	cube.Material = Enum.Material.Neon
	cube.Transparency = 1
	monoCubes[i] = {
		part = cube,
		angle = (i / 12) * math.pi * 2,
		dist = 22 + (i % 3) * 14,
		height = 8 + (i % 4) * 5,
	}
end

local rainDrops = {}
for i = 1, 80 do
	local drop = Instance.new("Part", vFolder)
	drop.Size = Vector3.new(0.08, 2.8, 0.08)
	drop.Anchored, drop.CanCollide, drop.CanQuery = true, false, false
	drop.Material = Enum.Material.Neon
	drop.Transparency = 1
	rainDrops[i] = {
		part = drop,
		offset = Vector3.new((math.random() - 0.5) * 90, math.random(0, 45), (math.random() - 0.5) * 90),
		speed = 55 + math.random() * 25
	}
end

local function spawnLightningBolt(originPos)
	if not isAlive or not vFolder.Parent then return end
	local strikeX = originPos.X + (math.random() - 0.5) * 85
	local strikeZ = originPos.Z + (math.random() - 0.5) * 85

	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = {player.Character, vFolder}
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(Vector3.new(strikeX, originPos.Y + 80, strikeZ), Vector3.new(0, -160, 0), rp)
	local groundPos = hit and hit.Position or Vector3.new(strikeX, originPos.Y - 3, strikeZ)
	local skyPos = groundPos + Vector3.new((math.random() - 0.5) * 15, 95, (math.random() - 0.5) * 15)

	local col = getVisualColor(math.random() * 0.3)
	local segments = 10
	local prev = skyPos

	for i = 1, segments do
		local t = i / segments
		local nextPos = skyPos:Lerp(groundPos, t)
		if i < segments then
			nextPos += Vector3.new((math.random() - 0.5) * 6, 0, (math.random() - 0.5) * 6)
		end

		local seg = Instance.new("Part", vFolder)
		seg.Anchored, seg.CanCollide, seg.CanQuery = true, false, false
		seg.Material = Enum.Material.Neon
		seg.Color = col
		local len = (nextPos - prev).Magnitude
		seg.Size = Vector3.new(0.45, 0.45, len)
		seg.CFrame = CFrame.lookAt((prev + nextPos) / 2, nextPos)

		TweenService:Create(seg, TweenInfo.new(0.45), {Transparency = 1, Size = Vector3.new(0.05, 0.05, len)}):Play()
		Debris:AddItem(seg, 0.45)
		prev = nextPos
	end

	local wave = Instance.new("Part", vFolder)
	wave.Shape = Enum.PartType.Cylinder
	wave.Anchored, wave.CanCollide, wave.CanQuery = true, false, false
	wave.Material = Enum.Material.Neon
	wave.Color = col
	wave.Size = Vector3.new(0.1, 1, 1)
	wave.CFrame = CFrame.new(groundPos + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))

	local light = Instance.new("PointLight", wave)
	light.Color = col
	light.Range = 28
	light.Brightness = 4

	TweenService:Create(wave, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.1, 18, 18),
		Transparency = 1
	}):Play()
	Debris:AddItem(wave, 0.6)
end

local function spawnScannerPulse(centerPos)
	if not isAlive or not vFolder.Parent then return end
	local pulse = Instance.new("Part", vFolder)
	pulse.Shape = Enum.PartType.Ball
	pulse.Anchored, pulse.CanCollide, pulse.CanQuery = true, false, false
	pulse.Material = Enum.Material.ForceField
	pulse.Color = getVisualColor()
	pulse.Transparency = 0.2
	pulse.Size = Vector3.new(2, 2, 2)
	pulse.CFrame = CFrame.new(centerPos)

	TweenService:Create(pulse, TweenInfo.new(1.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(170, 170, 170),
		Transparency = 1
	}):Play()
	Debris:AddItem(pulse, 1.85)
end

-- Cyber Grid (GetPartBoundsInRadius + Prune по дистанции)
local gridBoxes = {}
local function clearCyberGrid()
	for obj, box in pairs(gridBoxes) do
		if box then box:Destroy() end
		gridBoxes[obj] = nil
	end
end

local function refreshCyberGrid()
	if not isAlive or not vFolder.Parent then return end
	if not CFG.CyberGridWorld then
		clearCyberGrid()
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local origin = hrp.Position

	-- 1. Prune далеких (>140 студов: запас на крупные парты) или удаленных объектов
	local activeCount = 0
	for obj, box in pairs(gridBoxes) do
		if not obj or not obj.Parent or not box or not box.Parent or (obj.Position - origin).Magnitude > 140 then
			if box then box:Destroy() end
			gridBoxes[obj] = nil
		else
			activeCount += 1
		end
	end

	if activeCount >= 45 then return end

	-- 2. Быстрый пространственный запрос GetPartBoundsInRadius
	local op = OverlapParams.new()
	op.FilterDescendantsInstances = {char, vFolder}
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.MaxParts = 200

	local nearbyParts = workspace:GetPartBoundsInRadius(origin, 120, op)
	for _, obj in ipairs(nearbyParts) do
		if activeCount >= 45 then break end
		if obj:IsA("BasePart") and not gridBoxes[obj] and obj.Size.Magnitude < 250 then
			local isCharPart = obj.Parent and obj.Parent:FindFirstChildOfClass("Humanoid")
			if not isCharPart then
				local sb = Instance.new("SelectionBox", vFolder)
				sb.Adornee = obj
				sb.LineThickness = 0.04
				sb.SurfaceTransparency = 0.92
				gridBoxes[obj] = sb
				activeCount += 1
			end
		end
	end
end

-- Рекурсивный кэш всех моделей с Humanoid на карте (обновляется раз в 0.5 сек)
local trackedModels = {}
local function refreshTrackedModels()
	table.clear(trackedModels)
	local myChar = player.Character
	for _, obj in ipairs(workspace:GetDescendants()) do
		if obj:IsA("Humanoid") and obj.Health > 0 then
			local model = obj.Parent
			if model and model:IsA("Model") and model ~= myChar and not model:IsDescendantOf(vFolder) then
				local head = model:FindFirstChild("Head")
				if head and head:IsA("BasePart") then
					table.insert(trackedModels, {model = model, hum = obj, head = head})
				end
			end
		end
	end
end

spawnThread(function()
	while isAlive do
		-- Скан нужен только модулям, которые ищут цели; иначе не тратим кадр на GetDescendants
		if CFG.Aim or CFG.ESP or CFG.Tracers or CFG.BeautyESP
			or CFG.Hitboxes or CFG.TargetEspShards or CFG.HitEffectMyHits then
			refreshTrackedModels()
		elseif next(trackedModels) ~= nil then
			table.clear(trackedModels)
		end
		task.wait(1)
	end
end)

spawnThread(function()
	while isAlive do
		task.wait(1.5)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and CFG.CyberGridWorld then
			refreshCyberGrid()
		end
	end
end)

spawnThread(function()
	while isAlive do
		task.wait(0.75)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and CFG.LightningStorm then
			spawnLightningBolt(hrp.Position)
		end
	end
end)

spawnThread(function()
	while isAlive do
		task.wait(2.4)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and CFG.WorldScanner then
			spawnScannerPulse(hrp.Position)
		end
	end
end)

-- Космос + Ночь (Get-or-create без дубликатов)
local bloom = Lighting:FindFirstChild("OpusBloom") or Instance.new("BloomEffect", Lighting)
bloom.Name = "OpusBloom"
bloom.Intensity = 1.1
bloom.Size = 32
bloom.Threshold = 0.8
bloom.Enabled = false

local colorCorr = Lighting:FindFirstChild("OpusColorCorrection") or Instance.new("ColorCorrectionEffect", Lighting)
colorCorr.Name = "OpusColorCorrection"
colorCorr.Contrast = 0.18
colorCorr.Saturation = 0.25
colorCorr.Enabled = false

local customSky = Lighting:FindFirstChild("OpusCustomSky")

local function updateSpaceWorld()
	-- При включённом цвете мира туман/свет принадлежат ему:
	-- не перетираем его настройки своим фолбэком.
	local worldOwnsLight = CFG.WorldColor == true
	if CFG.SpaceNight then
		Lighting.ClockTime = 0
		if not worldOwnsLight then
			Lighting.FogEnd = 380
			Lighting.FogColor = Color3.fromRGB(25, 12, 45)
		end
		bloom.Enabled = true
		colorCorr.Enabled = true
		-- Свой Skybox пользователя имеет приоритет: два Sky в Lighting
		-- дают непредсказуемое небо.
		if CFG.CustomSkybox then
			if customSky and customSky.Parent then
				customSky:Destroy()
				customSky = nil
			end
		elseif not customSky or not customSky.Parent then
			customSky = Lighting:FindFirstChild("OpusCustomSky") or Instance.new("Sky", Lighting)
			customSky.Name = "OpusCustomSky"
			customSky.StarCount = 5000
			customSky.MoonAngularSize = 38
			customSky.SunAngularSize = 25
		end
	else
		Lighting.ClockTime = DEFAULT_CLOCK
		if not worldOwnsLight then
			Lighting.FogEnd = DEFAULT_FOG_END
			Lighting.FogColor = DEFAULT_FOG_COLOR
		end
		bloom.Enabled = false
		colorCorr.Enabled = false
		if customSky and customSky.Parent then
			customSky:Destroy()
			customSky = nil
		end
	end
end
_G.OpusReapplySpace = updateSpaceWorld

-- ==========================================
-- 4. БОЙ, ПРИЦЕЛ, КРУГИ, КАРТОЧКИ И РЫВОК
-- ==========================================
UI.crosshair = Instance.new("Frame", gui)
UI.crosshair.Size = UDim2.fromOffset(18, 18)
UI.crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
UI.crosshair.BackgroundTransparency = 1
UI.crosshair.Visible = false

UI.chH = Instance.new("Frame", UI.crosshair)
UI.chH.Size = UDim2.fromOffset(18, 2)
UI.chH.Position = UDim2.fromScale(0.5, 0.5)
UI.chH.AnchorPoint = Vector2.new(0.5, 0.5)
UI.chH.BorderSizePixel = 0

UI.chV = Instance.new("Frame", UI.crosshair)
UI.chV.Size = UDim2.fromOffset(2, 18)
UI.chV.Position = UDim2.fromScale(0.5, 0.5)
UI.chV.AnchorPoint = Vector2.new(0.5, 0.5)
UI.chV.BorderSizePixel = 0

local lockedModel = nil
local lastHudModel = nil

-- Кого не трогать: ники через запятую, точку с запятой или перенос строки.
local IGNORE = { list = {} }
function IGNORE.reload()
	table.clear(IGNORE.list)
	for name in tostring(CFG.AimIgnore or ""):gmatch("[^,;\n]+") do
		local clean = name:lower():gsub("^%s+", ""):gsub("%s+$", "")
		if clean ~= "" then IGNORE.list[clean] = true end
	end
end
IGNORE.reload()
_G.OpusIgnoreReload = IGNORE.reload

function IGNORE.check(model)
	if next(IGNORE.list) == nil then return false end
	local plr = Players:GetPlayerFromCharacter(model)
	if plr then
		return IGNORE.list[plr.Name:lower()] == true or IGNORE.list[plr.DisplayName:lower()] == true
	end
	return IGNORE.list[model.Name:lower()] == true
end

local function aimPointFor(model)
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then return head.Position end
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")
	return torso and torso.Position or nil
end

-- Проверка стен: луч из камеры до точки наведения.
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude

local function hasLineOfSight(targetModel, aimPos)
	-- nil-элементы (нет персонажа при респавне) обрывают таблицу — фильтруем.
	local filter = {}
	for _, inst in ipairs({ player.Character, targetModel, vFolder }) do
		if inst ~= nil then
			table.insert(filter, inst)
		end
	end
	wallParams.FilterDescendantsInstances = filter
	local eye = camera.CFrame.Position
	return workspace:Raycast(eye, aimPos - eye, wallParams) == nil
end

-- Два режима: ближайший враг или тот, кто ближе к центру экрана.
local function findTarget()
	local needSight = CFG.AimWalls ~= "Можно через стены"
	if CFG.AimMode == "На кого смотрю" then
		local center = camera.ViewportSize * 0.5
		local bestModel, bestDist = nil, math.min(camera.ViewportSize.X, camera.ViewportSize.Y) * 0.42
		for _, entry in ipairs(trackedModels) do
			local model = entry.model
			if model.Parent and entry.hum and entry.hum.Health > 0 and not IGNORE.check(model) then
				local aimPos = aimPointFor(model)
				if aimPos and (not needSight or hasLineOfSight(model, aimPos)) then
					local pos, onScreen = camera:WorldToViewportPoint(aimPos)
					if onScreen then
						local dist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
						if dist < bestDist then
							bestDist = dist
							bestModel = model
						end
					end
				end
			end
		end
		return bestModel
	end

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local origin = root and root.Position or camera.CFrame.Position
	local bestModel, bestDist = nil, math.huge
	for _, entry in ipairs(trackedModels) do
		local model = entry.model
		if model.Parent and entry.hum and entry.hum.Health > 0 and not IGNORE.check(model) then
			local aimPos = aimPointFor(model)
			if aimPos and (not needSight or hasLineOfSight(model, aimPos)) then
				local dist = (aimPos - origin).Magnitude
				if dist < bestDist then
					bestDist = dist
					bestModel = model
				end
			end
		end
	end
	return bestModel
end

local canCircle = true
local function spawnJumpVisuals(char)
	if not isAlive or not vFolder.Parent then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then return end

	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = {char, vFolder}
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -15, 0), rp)
	local pos = (hit and hit.Position or (root.Position - Vector3.new(0, 3, 0))) + Vector3.new(0, 0.05, 0)

	if CFG.JumpCircle and CFG.JumpCircleType == "Двойные" and canCircle then
		canCircle = false
		task.delay(0.3, function() canCircle = true end)

		for i = 1, 2 do
			local part = Instance.new("Part", vFolder)
			part.Shape = Enum.PartType.Cylinder
			part.Anchored, part.CanCollide, part.CanQuery = true, false, false
			part.Material = Enum.Material.Neon
			part.Color = i == 1 and getVisualColor() or SECOND_COLOR
			part.Size = Vector3.new(0.05, 0.5, 0.5)
			part.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))

			local targetSize = (i == 1 and 14 or 8.5) * ((CFG.JumpCircleSize or 100) / 100)
			TweenService:Create(part, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.05, targetSize, targetSize),
				Transparency = 1
			}):Play()
			Debris:AddItem(part, 0.85)
		end
	end

	if CFG.GroundCards then
		for _ = 1, 3 do
			local offset = Vector3.new((math.random() - 0.5) * 9, 2, (math.random() - 0.5) * 9)
			local cHit = workspace:Raycast(root.Position + offset, Vector3.new(0, -16, 0), rp)
			if cHit then
				local card = Instance.new("Part", vFolder)
				card.Anchored, card.CanCollide, card.CanQuery = true, false, false
				card.Color = Color3.fromRGB(245, 245, 245)
				card.Size = Vector3.new(2.4, 0.04, 2.4)
				card.CFrame = CFrame.new(cHit.Position + Vector3.new(0, 0.03, 0))
					* CFrame.Angles(0, math.rad(math.random(0, 360)), 0)

				local guiCard = Instance.new("SurfaceGui", card)
				guiCard.Face = Enum.NormalId.Top
				local lbl = Instance.new("TextLabel", guiCard)
				lbl.Size = UDim2.fromScale(1, 1)
				lbl.BackgroundTransparency = 1
				lbl.Text = "★"
				lbl.TextScaled = true
				lbl.TextColor3 = Color3.fromRGB(230, 40, 70)

				task.delay(3, function()
					if card.Parent then
						TweenService:Create(card, TweenInfo.new(0.5), {Transparency = 1}):Play()
					end
				end)
				Debris:AddItem(card, 3.6)
			end
		end
	end
end

local dashBusy = false
bind(UIS.InputBegan, function(input, gpe)
	if UIS:GetFocusedTextBox() then return end

	if input.KeyCode == Enum.KeyCode.RightShift
		or input.KeyCode == Enum.KeyCode.Insert
		or input.KeyCode == Enum.KeyCode.M then
		toggleMenu()
		return
	end

	-- G включает и выключает аим
	if not gpe and input.KeyCode == Enum.KeyCode.G then
		CFG.Aim = not CFG.Aim
		if CFG.Aim then
			refreshTrackedModels()
			lockedModel = findTarget()
		else
			lockedModel = nil
		end
		refreshAllCards()
		saveConfig()
		showToast("Aim", CFG.Aim)
		return
	end

	if not gpe and CFG.Dash and not dashBusy and input.KeyCode == Enum.KeyCode.LeftControl then
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local dir = Vector3.zero
		if UIS:IsKeyDown(Enum.KeyCode.W) then dir += hrp.CFrame.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= hrp.CFrame.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= hrp.CFrame.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.D) then dir += hrp.CFrame.RightVector end
		if dir.Magnitude == 0 then dir = hrp.CFrame.LookVector end

		-- Персонаж наклонён вертикально (падение/полёт): горизонтальная
		-- проекция нулевая, .Unit дал бы NaN. Берём взгляд камеры/направление HRP.
		local flat = Vector3.new(dir.X, 0, dir.Z)
		if flat.Magnitude < 0.05 then
			flat = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
			if flat.Magnitude < 0.05 then flat = Vector3.new(0, 0, -1) end
		end
		dir = flat.Unit * (CFG.DashDist or 26)

		local rp = RaycastParams.new()
		rp.FilterDescendantsInstances = {char, vFolder}
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(hrp.Position, dir, rp)
		local goal = hit and (hit.Position - dir.Unit * 2) or (hrp.Position + dir)

		dashBusy = true
		TweenService:Create(hrp, TweenInfo.new(CFG.DashTime or 0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(goal, goal + hrp.CFrame.LookVector)
		}):Play()

		local att = Instance.new("Attachment", hrp)
		local pe = Instance.new("ParticleEmitter", att)
		pe.Texture = "rbxassetid://9119048717"
		pe.Color = ColorSequence.new(getVisualColor())
		pe.LightEmission = 1
		pe.Rate = 300
		pe.Lifetime = NumberRange.new(0.25)
		pe.Speed = NumberRange.new(0)
		pe.Size = NumberSequence.new(1.2)
		Debris:AddItem(att, 0.3)

		task.delay(0.5, function() dashBusy = false end)
	end
end)

-- ==========================================
-- 5. АКСЕССУАРЫ ПЕРСОНАЖА + СМАЙЛИК + ОРБИТЫ (БЕЗ УТЕЧКИ ATTACHMENT)
-- ==========================================
local savedTrans, wingParts = {}, {}
local charExtras, charTrail = nil, nil
local trailAttachments = {}

local function clearTrailAttachments()
	for _, att in ipairs(trailAttachments) do
		if att and att.Parent then att:Destroy() end
	end
	table.clear(trailAttachments)
	if charTrail and charTrail.Parent then charTrail:Destroy() end
	charTrail = nil
end

local function rebuildCharacterVisuals()
	if not isAlive then return end
	local char = player.Character
	if not char then return end

	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not head or not torso or not hrp then return end

	local hl = char:FindFirstChild("SelfChams")
	if CFG.SelfChams then
		if not hl then
			hl = Instance.new("Highlight", char)
			hl.Name = "SelfChams"
			hl.FillTransparency = 0.78
			hl.OutlineTransparency = 0
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		end
		for _, p in ipairs(char:GetDescendants()) do
			if (p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not p:FindFirstAncestor("CharVisualExtras")) or p:IsA("Decal") then
				-- Уже скрытый Headless/кастомной моделью не поднимаем обратно.
				if p.Transparency >= 1 then continue end
				if savedTrans[p] == nil then savedTrans[p] = p.Transparency end
				p.Transparency = 0.65
			end
		end
	else
		if hl then hl:Destroy() end
		for p, t in pairs(savedTrans) do
			if p and p.Parent then p.Transparency = t end
		end
		table.clear(savedTrans)
		-- Headless/Корблоз/кастомная модель прячут конечности отдельной таблицей:
		-- после нашего восстановления вернуть их скрытыми.
		if CFG.HeadlessKorblox or CFG.CustomModel then
			if type(_G.OpusRebuildP2) == "function" then _G.OpusRebuildP2() end
		end
	end

	if charExtras then charExtras:Destroy() end
	table.clear(wingParts)
	clearTrailAttachments()

	charExtras = Instance.new("Folder", char)
	charExtras.Name = "CharVisualExtras"

	if CFG.Headgear and CFG.HeadType == "Нимб" then
		local halo = Instance.new("Part", charExtras)
		halo.Name = "ColorPart"
		halo.Shape = Enum.PartType.Cylinder
		halo.Size = Vector3.new(0.1, 2.2, 2.2)
		halo.Material = Enum.Material.Neon
		halo.CanCollide, halo.Massless = false, true
		local w = Instance.new("Weld", halo)
		w.Part0, w.Part1 = head, halo
		w.C0 = CFrame.new(0, 1.45, 0) * CFrame.Angles(0, 0, math.rad(90))
	end

	if CFG.Headgear and CFG.HeadType == "Шляпа" then
		for i = 1, 6 do
			local disk = Instance.new("Part", charExtras)
			disk.Name = "ColorPart"
			disk.Shape = Enum.PartType.Cylinder
			local r = 3.0 - (i * 0.42)
			disk.Size = Vector3.new(0.08, r, r)
			disk.Material = Enum.Material.Neon
			disk.Transparency = 0.35
			disk.CanCollide, disk.Massless = false, true
			local w = Instance.new("Weld", disk)
			w.Part0, w.Part1 = head, disk
			w.C0 = CFrame.new(0, 0.75 + i * 0.1, 0) * CFrame.Angles(0, 0, math.rad(90))
		end
	end

	if CFG.Wings and CFG.WingType == "Ангел" then
		for _, side in ipairs({-1, 1}) do
			for i = 1, 6 do
				local feather = Instance.new("Part", charExtras)
				feather.Name = "ColorPart"
				feather.Size = Vector3.new(0.08, 0.32, 2.5 - i * 0.28)
				feather.Material = Enum.Material.Neon
				feather.Transparency = 0.2
				feather.CanCollide, feather.Massless = false, true

				local w = Instance.new("Weld", feather)
				w.Part0, w.Part1 = torso, feather
				local baseC0 = CFrame.new(side * (0.35 + i * 0.32), 0.7 - i * 0.2, 0.6)
					* CFrame.Angles(0, side * math.rad(65), side * math.rad(18 - i * 7))
				w.C0 = baseC0
				table.insert(wingParts, {weld = w, base = baseC0, side = side, idx = i})
			end
		end
	end

	if CFG.Trail and CFG.TrailType == "Неон" then
		local a0 = Instance.new("Attachment", hrp)
		a0.Name = "OpusTrailA0"
		a0.Position = Vector3.new(0, 1.5, 0)
		local a1 = Instance.new("Attachment", hrp)
		a1.Name = "OpusTrailA1"
		a1.Position = Vector3.new(0, -1.5, 0)
		table.insert(trailAttachments, a0)
		table.insert(trailAttachments, a1)

		local tr = Instance.new("Trail", charExtras)
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = CFG.TrailLife or 0.9
		tr.LightEmission = 1
		tr.FaceCamera = true
		tr.Transparency = NumberSequence.new(0.2, 1)
		charTrail = tr
	end
end

local petPart = Instance.new("Part", vFolder)
petPart.Shape = Enum.PartType.Ball
petPart.Size = Vector3.new(1.8, 1.8, 1.8)
petPart.Color = Color3.fromRGB(255, 235, 40)
petPart.Material = Enum.Material.Neon
petPart.Anchored, petPart.CanCollide, petPart.CanQuery = true, false, false
petPart.Transparency = 1

local petFaceGui = Instance.new("SurfaceGui", petPart)
petFaceGui.Face = Enum.NormalId.Front
petFaceGui.Enabled = false
local petFaceTxt = Instance.new("TextLabel", petFaceGui)
petFaceTxt.Size = UDim2.fromScale(1, 1)
petFaceTxt.BackgroundTransparency = 1
petFaceTxt.Font = Enum.Font.GothamBlack
petFaceTxt.Text = ":)"
petFaceTxt.Rotation = 90
petFaceTxt.TextScaled = true
petFaceTxt.TextColor3 = Color3.new(0, 0, 0)

local petWingL = Instance.new("Part", vFolder)
petWingL.Size = Vector3.new(0.1, 0.5, 1.2)
petWingL.Material = Enum.Material.Neon
petWingL.Color = Color3.new(1, 1, 1)
petWingL.Anchored, petWingL.CanCollide = true, false
petWingL.Transparency = 1

local petWingR = petWingL:Clone()
petWingR.Parent = vFolder

-- ESP и Tracers с автоматическим удалением старых линий
local espCache = {}
local espWasActive = false

local function destroyEspEntry(model)
	local data = espCache[model]
	if data then
		if data.hl then data.hl:Destroy() end
		if data.bb then data.bb:Destroy() end
		if data.line then data.line:Destroy() end
		espCache[model] = nil
	end
end

local function clearEsp()
	for model in pairs(espCache) do
		destroyEspEntry(model)
	end
	espWasActive = false
end

-- ==========================================
-- 5.1 МИГРАЦИЯ СТАРЫХ КАРТОЧЕК В ОБЪЕДИНЁННЫЕ
-- Отдельные кнопки (нимб/шляпа/корона/рога, крылья, питомцы, шлейфы,
-- круги прыжка) теперь живут в одной карточке с выбором типа в настройках.
-- ==========================================
do
	-- Миграция одноразовая: без флага она при каждом старте превращает
	-- новый ключ Halo (карточка «Ореол») обратно в Headgear и гасит его.
	if not CFG.MigratedLegacy then
		local migrated = false
		if CFG.Halo then CFG.Headgear, CFG.HeadType, migrated = true, "Нимб", true end
		if CFG.ChinaHat then CFG.Headgear, CFG.HeadType, migrated = true, "Шляпа", true end
		if CFG.CrownHat then CFG.Headgear, CFG.HeadType, migrated = true, "Корона", true end
		if CFG.HornsHat then CFG.Headgear, CFG.HeadType, migrated = true, "Рога", true end

		if CFG.DarkWings then CFG.Wings, CFG.WingType, migrated = true, "Тьма", true end
		if CFG.LightWings then CFG.Wings, CFG.WingType, migrated = true, "Свет", true end
		if CFG.DemonWings then CFG.Wings, CFG.WingType, migrated = true, "Демон", true end

		if CFG.SmileyPet then CFG.Pets, CFG.PetType, migrated = true, "Смайлик", true end
		if CFG.BunnyPet then CFG.Pets, CFG.PetType, migrated = true, "Заяц", true end

		if CFG.TrailSilhouette then CFG.Trail, CFG.TrailType, migrated = true, "Силуэт", true end
		if CFG.TrailSmoke then CFG.Trail, CFG.TrailType, migrated = true, "Дым", true end
		if CFG.TrailCrystals then CFG.Trail, CFG.TrailType, migrated = true, "Кристаллы", true end

		if CFG.JumpCircleHex then CFG.JumpCircle, CFG.JumpCircleType, migrated = true, "Гексагон", true end

		CFG.Halo, CFG.ChinaHat, CFG.CrownHat, CFG.HornsHat = false, false, false, false
		CFG.DarkWings, CFG.LightWings, CFG.DemonWings = false, false, false
		CFG.SmileyPet, CFG.BunnyPet = false, false
		CFG.TrailSilhouette, CFG.TrailSmoke, CFG.TrailCrystals = false, false, false
		CFG.JumpCircleHex = false

		CFG.MigratedLegacy = true
		saveConfig()
	end
end

-- ==========================================
-- 6. НАПОЛНЕНИЕ ВКЛАДОК КАРТОЧКАМИ
-- ==========================================
local tabWorld, tabChar, tabCombat

-- Вкладки, «Избранное» и стартовые карточки: одна сборочная функция,
-- чтобы главный чанк не тратил регистры на построение меню.
local function OpusTabsCardsBuild()
	tabWorld = createTab("Мир и Небо", "🌍")
	tabChar = createTab("Персонаж", "✨")
	tabCombat = createTab("Бой и Мувмент", "⚔️")

	-- «Избранное»: копии карточек, отмеченных звёздочкой ★ на самой карточке.
	createTab("Избранное", "★")
	OPUS.favTab = tabs["Избранное"]
	OPUS.favTab.btn.LayoutOrder = -1
	OPUS.favTab.hint = Instance.new("TextLabel", OPUS.favTab.page)
	OPUS.favTab.hint.LayoutOrder = 0
	OPUS.favTab.hint.BackgroundTransparency = 1
	OPUS.favTab.hint.Font = Enum.Font.Gotham
	OPUS.favTab.hint.TextSize = 12
	OPUS.favTab.hint.TextWrapped = true
	OPUS.favTab.hint.TextXAlignment = Enum.TextXAlignment.Left
	themeText(OPUS.favTab.hint, "sub")
	OPUS.favTab.hint.Text = "Пока пусто: нажмите ★ на карточке, чтобы собрать здесь свои главные модули."

	OPUS.fav = {list = {}}
	function OPUS.fav.parse()
		table.clear(OPUS.fav.list)
		for k in tostring(CFG.Favs or ""):gmatch("[^,]+") do
			OPUS.fav.list[k] = true
		end
	end
	OPUS.fav.parse()
	function OPUS.fav.has(key)
		return key ~= nil and OPUS.fav.list[key] == true
	end
	function OPUS.fav.rebuild()
		-- Старые копии убираем из страницы и из поиска.
		local keep = {}
		for _, e in ipairs(UI.cardIndex) do
			if e.favCopy then
				if e.card and e.card.Parent then e.card:Destroy() end
			else
				keep[#keep + 1] = e
			end
		end
		table.clear(UI.cardIndex)
		for _, e in ipairs(keep) do UI.cardIndex[#UI.cardIndex + 1] = e end

		OPUS.fav.parse()
		-- Сначала собираем список, потом добавляем: addCard дописывает UI.cardIndex.
		local toCopy = {}
		for _, e in ipairs(UI.cardIndex) do
			-- Только настоящие карточки addCard: ручные записи (слоты конфигов) не дублируем.
			if e.key and OPUS.fav.list[e.key] and _G.OpusCardToggles and _G.OpusCardToggles[e.key] then
				toCopy[#toCopy + 1] = e
			end
		end
		for _, e in ipairs(toCopy) do
			addCard(OPUS.favTab, e.title, e.desc, e.key, _G.OpusCardChange and _G.OpusCardChange[e.key])
			local ce = UI.cardIndex[#UI.cardIndex]
			if ce then ce.favCopy = true end
		end
		local count = #toCopy
		if OPUS.favTab.hint then OPUS.favTab.hint.Visible = (count == 0) end
	end
	function OPUS.fav.toggle(key)
		if not key then return end
		OPUS.fav.parse()
		if OPUS.fav.list[key] then
			OPUS.fav.list[key] = nil
		else
			OPUS.fav.list[key] = true
		end
		local keys = {}
		for k in pairs(OPUS.fav.list) do keys[#keys + 1] = k end
		table.sort(keys)
		CFG.Favs = table.concat(keys, ",")
		saveConfig()
		OPUS.fav.rebuild()
	end

	addCard(tabWorld, "Cyber Grid", "Неоновая голографическая сетка на постройках вокруг.", "CyberGridWorld", function(on) if not on then clearCyberGrid() else refreshCyberGrid() end end)
	addCard(tabWorld, "Black Hole Sky", "Гигантская черная дыра с неоновыми кольцами в небе.", "BlackHoleSky")
	addCard(tabWorld, "3D Lightning", "Удары неоновых молний с неба и взрывные волны.", "LightningStorm")
	addCard(tabWorld, "World Scanner", "Огромная импульсная сфера-радар по всей карте.", "WorldScanner")
	addCard(tabWorld, "Magic Seal", "Двойная вращающаяся магическая печать под ногами.", "MagicCircle")
	addCard(tabWorld, "Floating Cubes", "Левитирующие энергетические кубы в воздухе.", "FloatingCubes")
	addCard(tabWorld, "Neon Rain", "Яркий неоновый ливень вокруг камеры.", "NeonRain")
	addCard(tabWorld, "Space & Bloom", "Космическое небо, огромная луна и глубокое свечение.", "SpaceNight", updateSpaceWorld)
	addCard(tabWorld, "Hyper FOV", "Широкий киберспортивный обзор с ускорением.", "HyperFOV", function(on) if not on and camera then camera.FieldOfView = DEFAULT_FOV end end)

	addCard(tabChar, "Rainbow RGB", "Плавное радужное переливание абсолютно всех эффектов.", "RainbowMode")
	addCard(tabChar, "Self Chams", "Прозрачный силуэт персонажа с яркой неоновой обводкой.", "SelfChams", rebuildCharacterVisuals)
	addCard(tabChar, "Крылья", "Ангел, тьма, свет или демон — тип выбирается в настройках.", "Wings", function(on)
		rebuildCharacterVisuals()
		if _G.OpusRebuildP2 then _G.OpusRebuildP2() end
	end)
	addCard(tabChar, "Головное", "Нимб, шляпа, корона или рога — тип выбирается в настройках.", "Headgear", function(on)
		rebuildCharacterVisuals()
		if _G.OpusRebuildP2 then _G.OpusRebuildP2() end
	end)
	addCard(tabChar, "Питомец", "Смайлик или заяц — тип выбирается в настройках.", "Pets", function(on)
		if _G.OpusRebuildP2 then _G.OpusRebuildP2() end
	end)
	addCard(tabChar, "Aura Orbs", "Четыре светящихся сгустка энергии со шлейфом.", "AuraOrbs")
	addCard(tabChar, "Шлейф", "Неон, силуэт, дым или кристаллы — тип выбирается в настройках.", "Trail", function(on)
		rebuildCharacterVisuals()
		if _G.OpusRebuildP3FX then _G.OpusRebuildP3FX() end
	end)
	addCard(tabChar, "Круги прыжка", "Двойные кольца или гексагон — тип выбирается в настройках.", "JumpCircle")
	addCard(tabChar, "Ground Cards", "Разлетающиеся карточки со звездами на полу.", "GroundCards")
	addCard(tabChar, "World Sparkles", "Парящие светящиеся искры в воздухе вокруг вас.", "WorldParticles")

	addCard(tabCombat, "Target Aim [G]", "Включение клавишей G. В шестерёнке: режим цели (ближайший враг или под прицелом), проверка стен, плавность и список «кого не трогать».", "Aim", function(on) if not on then lockedModel = nil else refreshTrackedModels() end end)
	addCard(tabCombat, "BunnyHop", "Разгон на прыжках: каждый прыжок на ходу добавляет скорость до предела. Скорость держится, пока бежишь.", "Bhop", function(on) if onBhopChanged then onBhopChanged(on) end end)
	addCard(tabCombat, "Fly", "Свободный полёт: WASD по камере, Space вверх, LeftShift вниз. Скорость — в шестерёнке.", "Fly", function(on) if not on and _G.OpusFlyStop then _G.OpusFlyStop() end end)
	addCard(tabCombat, "Smooth Dash", "Плавный рывок на LeftCtrl + WASD с потоком ветра.", "Dash")
	addCard(tabCombat, "Player ESP", "Подсветка всех игроков и NPC сквозь стены + HP.", "ESP", function(on) if on then refreshTrackedModels() end end)
	addCard(tabCombat, "Tracers", "Линии от низа экрана к каждому противнику.", "Tracers", function(on) if on then refreshTrackedModels() end end)
	addCard(tabCombat, "Spin Crosshair", "Кастомный вращающийся неоновый прицел.", "CustomCrosshair")
end
OpusTabsCardsBuild()

-- ==========================================
-- 7. 3D ПРЕВЬЮ ПЕРСОНАЖА СПРАВА В МЕНЮ
-- ==========================================
local cloneModel, origMaterials, origColors, origTrans, chamsShells
local pHalo, pPet, pPetWingL, pPetWingR, pPetGui
local pHatDisks, pWings, pOrbs, pSealOuter, pSealInner
local autoSpin, yawAngle, vpCam
local clonePlayerCharacter

-- 3D-превью персонажа: панель, камера, клон и эффекты вокруг него.
local function OpusPreviewBuild()
	local previewPanel = Instance.new("Frame", UI.window)
	previewPanel.Position = UDim2.new(1, -264, 0, 74)
	previewPanel.Size = UDim2.new(0, 248, 1, -90)
	themeBg(previewPanel, "sidebar")
	previewPanel.BackgroundTransparency = 0.45
	corner(previewPanel, 12)
	UI.prevStroke = stroke(previewPanel, THEME.stroke, 0.55, 1)

	UI.prevTitle = Instance.new("TextLabel", previewPanel)
	UI.prevTitle.Position = UDim2.fromOffset(16, 14)
	UI.prevTitle.Size = UDim2.new(1, -32, 0, 18)
	UI.prevTitle.BackgroundTransparency = 1
	UI.prevTitle.Font = Enum.Font.GothamBold
	UI.prevTitle.TextSize = 12
	UI.prevTitle.TextXAlignment = Enum.TextXAlignment.Left
	themeText(UI.prevTitle, "text")
	UI.prevTitle.Text = "Превью персонажа"

	UI.prevSub = Instance.new("TextLabel", previewPanel)
	UI.prevSub.Position = UDim2.fromOffset(16, 33)
	UI.prevSub.Size = UDim2.new(1, -32, 0, 14)
	UI.prevSub.BackgroundTransparency = 1
	UI.prevSub.Font = Enum.Font.Gotham
	UI.prevSub.TextSize = 10
	UI.prevSub.TextXAlignment = Enum.TextXAlignment.Left
	themeText(UI.prevSub, "sub")
	UI.prevSub.Text = "Зажми ЛКМ, чтобы крутить"

	UI.vp = Instance.new("ViewportFrame", previewPanel)
	UI.vp.Position = UDim2.fromOffset(16, 56)
	UI.vp.Size = UDim2.new(1, -32, 1, -104)
	themeBg(UI.vp, "bgBottom")
	UI.vp.BackgroundTransparency = 0.35
	UI.vp.Ambient = Color3.fromRGB(210, 210, 225)
	UI.vp.LightColor = Color3.fromRGB(255, 255, 255)
	UI.vp.LightDirection = Vector3.new(-1, -1, -1)
	corner(UI.vp, 10)
	stroke(UI.vp, THEME.stroke, 0.7, 1)

	UI.prevStatus = Instance.new("TextLabel", previewPanel)
	UI.prevStatus.Position = UDim2.new(0, 16, 1, -38)
	UI.prevStatus.Size = UDim2.new(1, -32, 0, 24)
	UI.prevStatus.BackgroundTransparency = 1
	UI.prevStatus.Font = Enum.Font.GothamBold
	UI.prevStatus.TextSize = 11
	UI.prevStatus.TextXAlignment = Enum.TextXAlignment.Left
	themeText(UI.prevStatus, "accent")
	UI.prevStatus.Text = "Активно на скине: 0 / 7"

	local worldModel = Instance.new("WorldModel", UI.vp)
	vpCam = Instance.new("Camera", UI.vp)
	UI.vp.CurrentCamera = vpCam

	yawAngle = math.rad(165)
	autoSpin = true
	local isDraggingPreview = false
	local lastMouseX = 0

	UI.vp.InputBegan:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			isDraggingPreview = true
			autoSpin = false
			lastMouseX = inp.Position.X
		end
	end)
	bind(UIS.InputEnded, function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 and isDraggingPreview then
			isDraggingPreview = false
			task.delay(2, function()
				if not isDraggingPreview then autoSpin = true end
			end)
		end
	end)
	bind(UIS.InputChanged, function(inp)
		if isDraggingPreview and inp.UserInputType == Enum.UserInputType.MouseMovement then
			local dx = inp.Position.X - lastMouseX
			lastMouseX = inp.Position.X
			yawAngle += math.rad(dx * 0.8)
		end
	end)

	cloneModel = nil
	origMaterials, origColors, origTrans, chamsShells = {}, {}, {}, {}
	pHalo, pPet, pPetWingL, pPetWingR, pPetGui = nil, nil, nil, nil, nil
	pHatDisks, pWings, pOrbs, pSealOuter, pSealInner = {}, {}, {}, {}, {}

	local fxFolder = Instance.new("Folder", worldModel)
	fxFolder.Name = "PreviewFX"

	local function buildPreviewFX()
		fxFolder:ClearAllChildren()
		table.clear(pHatDisks); table.clear(pWings); table.clear(pOrbs)
		table.clear(pSealOuter); table.clear(pSealInner)

		pHalo = Instance.new("Part", fxFolder)
		pHalo.Shape = Enum.PartType.Cylinder
		pHalo.Size = Vector3.new(0.1, 2.2, 2.2)
		pHalo.Material = Enum.Material.Neon
		pHalo.Anchored = true

		for i = 1, 6 do
			local disk = Instance.new("Part", fxFolder)
			disk.Shape = Enum.PartType.Cylinder
			local r = 3.0 - (i * 0.42)
			disk.Size = Vector3.new(0.08, r, r)
			disk.Material = Enum.Material.Neon
			disk.Anchored = true
			pHatDisks[i] = disk
		end

		for _, side in ipairs({-1, 1}) do
			for i = 1, 6 do
				local feather = Instance.new("Part", fxFolder)
				feather.Size = Vector3.new(0.08, 0.32, 2.5 - i * 0.28)
				feather.Material = Enum.Material.Neon
				feather.Anchored = true
				table.insert(pWings, {part = feather, side = side, idx = i})
			end
		end

		for i = 1, 4 do
			local orb = Instance.new("Part", fxFolder)
			orb.Shape = Enum.PartType.Ball
			orb.Size = Vector3.new(0.42, 0.42, 0.42)
			orb.Material = Enum.Material.Neon
			orb.Anchored = true
			pOrbs[i] = orb
		end

		for i = 1, 6 do
			local s1 = Instance.new("Part", fxFolder)
			s1.Material = Enum.Material.Neon
			s1.Anchored = true
			pSealOuter[i] = s1
			local s2 = s1:Clone()
			s2.Parent = fxFolder
			pSealInner[i] = s2
		end

		pPet = Instance.new("Part", fxFolder)
		pPet.Shape = Enum.PartType.Ball
		pPet.Size = Vector3.new(1.3, 1.3, 1.3)
		pPet.Color = Color3.fromRGB(255, 235, 40)
		pPet.Material = Enum.Material.Neon
		pPet.Anchored = true

		pPetGui = Instance.new("SurfaceGui", pPet)
		pPetGui.Face = Enum.NormalId.Front
		local txt = Instance.new("TextLabel", pPetGui)
		txt.Size = UDim2.fromScale(1, 1)
		txt.BackgroundTransparency = 1
		txt.Font = Enum.Font.GothamBlack
		txt.Text = ":)"
		txt.Rotation = 90
		txt.TextScaled = true
		txt.TextColor3 = Color3.new(0, 0, 0)

		pPetWingL = Instance.new("Part", fxFolder)
		pPetWingL.Size = Vector3.new(0.08, 0.38, 0.9)
		pPetWingL.Material = Enum.Material.Neon
		pPetWingL.Color = Color3.new(1, 1, 1)
		pPetWingL.Anchored = true

		pPetWingR = pPetWingL:Clone()
		pPetWingR.Parent = fxFolder
	end

	clonePlayerCharacter = function()
		if not isAlive then return end
		local char = player.Character
		if not char or not char:FindFirstChild("HumanoidRootPart") then return end

		if cloneModel then cloneModel:Destroy() end
		table.clear(origMaterials); table.clear(origColors); table.clear(origTrans); table.clear(chamsShells)

		-- Прозрачность «как у оригинала»: savedTrans хранит ключи-оригиналы,
		-- а клон содержит другие объекты — ищем по относительному пути.
		local charPrefix = char:GetFullName() .. "."
		local transByName = {}
		for _, o in ipairs(char:GetDescendants()) do
			if o:IsA("BasePart") then
				transByName[o:GetFullName():sub(#charPrefix + 1)] = o.Transparency
			end
		end

		local wasArchivable = char.Archivable
		char.Archivable = true
		local cloned = char:Clone()
		char.Archivable = wasArchivable

		for _, obj in ipairs(cloned:GetDescendants()) do
			if obj:IsA("LocalScript") or obj:IsA("Script") or obj:IsA("Highlight")
				or obj:IsA("Trail") or obj:IsA("ParticleEmitter")
				or obj.Name == "CharVisualExtras" or obj.Name == "OpusPart2CharFX" then
				obj:Destroy()
			end
		end

		cloned:PivotTo(CFrame.new(0, 0, 0))

		for _, p in ipairs(cloned:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = false
				if p.Name ~= "HumanoidRootPart" then
					origMaterials[p] = p.Material
					origColors[p] = p.Color
					local rel = p:GetFullName():sub(#charPrefix + 1)
					origTrans[p] = transByName[rel]
						or (p.Transparency >= 0.6 and 0 or p.Transparency)
					p.Transparency = origTrans[p]

					local shell = Instance.new("Part", cloned)
					shell.Name = "ChamsShell"
					shell.Anchored = true
					shell.CanCollide = false
					shell.Material = Enum.Material.Neon
					shell.Size = p.Size * 1.06
					shell.CFrame = p.CFrame
					shell.Transparency = 1
					table.insert(chamsShells, {shell = shell, base = p})
				end
			end
		end

		cloned.Parent = worldModel
		cloneModel = cloned
		buildPreviewFX()
	end
end
OpusPreviewBuild()

-- ==========================================
-- 8. ВКЛАДКА ЦВЕТОВ И ТЕМ (МАТОВЫЙ ТЕМНЫЙ ФОН + СМЕНА АКЦЕНТА)
-- ==========================================
local COLOR_THEMES = {
	{
		name = "Steel Blue", desc = "Строгий стальной синий акцент на графитовом фоне.",
		main = Color3.fromRGB(110, 145, 255), second = Color3.fromRGB(160, 190, 255),
		bgTop = Color3.fromRGB(18, 18, 22), bgBottom = Color3.fromRGB(13, 13, 16),
		sidebar = Color3.fromRGB(15, 15, 19), card = Color3.fromRGB(22, 22, 27),
		cardHover = Color3.fromRGB(28, 28, 35), off = Color3.fromRGB(36, 36, 44),
		stroke = Color3.fromRGB(38, 38, 46),
	},
	{
		name = "Cyan", desc = "Холодный бирюзовый акцент.",
		main = Color3.fromRGB(56, 189, 248), second = Color3.fromRGB(125, 211, 252),
		bgTop = Color3.fromRGB(16, 19, 22), bgBottom = Color3.fromRGB(12, 14, 17),
		sidebar = Color3.fromRGB(14, 16, 20), card = Color3.fromRGB(20, 24, 28),
		cardHover = Color3.fromRGB(26, 31, 36), off = Color3.fromRGB(35, 40, 46),
		stroke = Color3.fromRGB(36, 42, 48),
	},
	{
		name = "Crimson", desc = "Контрастный тёмно-красный акцент.",
		main = Color3.fromRGB(239, 68, 68), second = Color3.fromRGB(248, 113, 113),
		bgTop = Color3.fromRGB(22, 17, 18), bgBottom = Color3.fromRGB(16, 12, 13),
		sidebar = Color3.fromRGB(19, 14, 15), card = Color3.fromRGB(27, 21, 22),
		cardHover = Color3.fromRGB(35, 27, 28), off = Color3.fromRGB(44, 36, 38),
		stroke = Color3.fromRGB(46, 38, 40),
	},
	{
		name = "Emerald", desc = "Спокойный зелёный акцент.",
		main = Color3.fromRGB(52, 211, 153), second = Color3.fromRGB(110, 231, 183),
		bgTop = Color3.fromRGB(16, 21, 19), bgBottom = Color3.fromRGB(12, 16, 14),
		sidebar = Color3.fromRGB(14, 18, 16), card = Color3.fromRGB(20, 26, 24),
		cardHover = Color3.fromRGB(26, 34, 31), off = Color3.fromRGB(35, 43, 40),
		stroke = Color3.fromRGB(36, 45, 42),
	},
	{
		name = "Violet", desc = "Приглушённый индиго-фиолетовый акцент.",
		main = Color3.fromRGB(167, 139, 250), second = Color3.fromRGB(196, 181, 253),
		bgTop = Color3.fromRGB(19, 17, 23), bgBottom = Color3.fromRGB(14, 12, 17),
		sidebar = Color3.fromRGB(16, 14, 20), card = Color3.fromRGB(24, 21, 29),
		cardHover = Color3.fromRGB(31, 27, 37), off = Color3.fromRGB(40, 36, 46),
		stroke = Color3.fromRGB(42, 38, 48),
	},
	{
		name = "Amber", desc = "Тёплый янтарный акцент.",
		main = Color3.fromRGB(245, 158, 11), second = Color3.fromRGB(251, 191, 36),
		bgTop = Color3.fromRGB(21, 19, 16), bgBottom = Color3.fromRGB(16, 14, 12),
		sidebar = Color3.fromRGB(18, 16, 14), card = Color3.fromRGB(26, 24, 20),
		cardHover = Color3.fromRGB(34, 31, 26), off = Color3.fromRGB(44, 40, 35),
		stroke = Color3.fromRGB(46, 42, 36),
	},
	{
		name = "Monochrome", desc = "Чистый минималистичный бело-серый стиль.",
		main = Color3.fromRGB(228, 228, 235), second = Color3.fromRGB(180, 180, 190),
		bgTop = Color3.fromRGB(18, 18, 20), bgBottom = Color3.fromRGB(13, 13, 15),
		sidebar = Color3.fromRGB(15, 15, 17), card = Color3.fromRGB(22, 22, 25),
		cardHover = Color3.fromRGB(29, 29, 33), off = Color3.fromRGB(38, 38, 42),
		stroke = Color3.fromRGB(42, 42, 46),
	},
	{
		name = "Furry", desc = "Чёрно-белая контрастная тема. Миксуется с другими без артефактов.",
		main = Color3.fromRGB(245, 245, 250), second = Color3.fromRGB(175, 175, 185),
		bgTop = Color3.fromRGB(12, 12, 13), bgBottom = Color3.fromRGB(7, 7, 8),
		sidebar = Color3.fromRGB(10, 10, 11), card = Color3.fromRGB(18, 18, 20),
		cardHover = Color3.fromRGB(26, 26, 28), off = Color3.fromRGB(34, 34, 37),
		stroke = Color3.fromRGB(44, 44, 48),
	},
}

local tabThemes = createTab("Темы", "")
local themeStrokes = {}

local function applyColorTheme(preset, silent)
	-- Тихая применённая при загрузке тема не должна сбрасывать сохранённый
	-- RainbowMode и перезаписывать config.json, который мы только читали.
	if not silent then
		CFG.RainbowMode = false
	end
	local prevTheme = CFG.Theme
	CFG.Theme = preset.name

	-- FxColor следует за темой, пока пользователь не задал свой цвет вручную:
	-- совпадение с акцентом предыдущей темы (или дефолт) значит «цвет эффектов = цвет темы».
	local fxFollowsTheme = CFG.FxColor == nil or CFG.FxColor == DEFAULT_CFG.FxColor
	if not fxFollowsTheme then
		for _, p in ipairs(COLOR_THEMES) do
			if p.name == prevTheme and CFG.FxColor == colorToHex(p.main) then
				fxFollowsTheme = true
				break
			end
		end
	end

	MAIN_COLOR = preset.main
	SECOND_COLOR = preset.second

	if fxFollowsTheme then
		CFG.FxColor = colorToHex(preset.main)
	end

	THEME.bgTop = preset.bgTop
	THEME.bgBottom = preset.bgBottom
	THEME.sidebar = preset.sidebar
	THEME.card = preset.card
	THEME.cardHover = preset.cardHover
	THEME.accent = preset.main
	THEME.accent2 = preset.second
	THEME.off = preset.off
	THEME.stroke = preset.stroke
	THEME.accentSoft = preset.main:Lerp(preset.bgBottom, 0.74)

	UI.winGrad.Color = ColorSequence.new(preset.bgTop, preset.bgBottom)
	UI.logoBox.BackgroundColor3 = preset.main
	UI.titleLbl.Text = "ClearSight"

	-- Перекраска идёт по реестрам (элемент сам пометил роль при создании),
	-- а не по обходу всех потомков: быстро и только свои элементы.
	for obj, role in pairs(themed.bg) do
		if obj.Parent and not obj:GetAttribute("IsColorPreview") and THEME[role] then
			obj.BackgroundColor3 = THEME[role]
		end
	end
	for obj, role in pairs(themed.text) do
		if obj.Parent and THEME[role] then
			obj.TextColor3 = THEME[role]
		end
	end
	for obj, role in pairs(themed.scroll) do
		if obj.Parent and THEME[role] then
			obj.ScrollBarImageColor3 = THEME[role]
		end
	end
	for s, role in pairs(themed.stroke) do
		if s.Parent and THEME[role] then
			s.Color = THEME[role]
		end
	end

	for _, item in ipairs(themeStrokes) do
		local isSelected = (item.preset == preset)
		item.stroke.Color = isSelected and preset.main or preset.stroke
		item.stroke.Transparency = isSelected and 0 or 0.25
	end

	-- Активная вкладка — заливка primaryContainer, как в навигации M3.
	for name, t in pairs(tabs) do
		local active = (name == currentTab)
		t.btn.BackgroundColor3 = active and THEME.accentSoft or THEME.card
		t.lbl.TextColor3 = active and THEME.text or THEME.sub
	end

	if UI.wizardBtn then UI.wizardBtn.TextColor3 = contrastText(THEME.accent) end
	if UI.wizardDone then UI.wizardDone.TextColor3 = contrastText(THEME.accent) end
	if UI.chatSendBtn then UI.chatSendBtn.TextColor3 = contrastText(THEME.accent) end

	refreshAllCards()
	rebuildCharacterVisuals()
	if not silent then
		playSound(true)
		showToast("Тема: " .. preset.name, true)
		saveConfig()
	end
end

for idx, preset in ipairs(COLOR_THEMES) do
	local card = Instance.new("TextButton", tabThemes.page)
	card.LayoutOrder = idx
	themeBg(card, "card")
	card.AutoButtonColor = false
	card.Text = ""
	corner(card, 6)

	local cStroke = stroke(card, THEME.stroke, 0.25, 1)
	table.insert(themeStrokes, {stroke = cStroke, preset = preset})

	local colorDot = Instance.new("Frame", card)
	colorDot:SetAttribute("IsColorPreview", true)
	colorDot.Position = UDim2.new(1, -24, 0, 10)
	colorDot.Size = UDim2.fromOffset(14, 14)
	colorDot.BackgroundColor3 = preset.main
	corner(colorDot, 3)

	local tLbl = Instance.new("TextLabel", card)
	tLbl.Position = UDim2.fromOffset(10, 7)
	tLbl.Size = UDim2.new(1, -40, 0, 16)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Enum.Font.GothamMedium
	tLbl.TextSize = 12
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(tLbl, "text")
	tLbl.Text = preset.name

	local dLbl = Instance.new("TextLabel", card)
	dLbl.Position = UDim2.fromOffset(10, 24)
	dLbl.Size = UDim2.new(1, -20, 0, 26)
	dLbl.BackgroundTransparency = 1
	dLbl.Font = Enum.Font.Gotham
	dLbl.TextSize = 10
	dLbl.TextWrapped = true
	dLbl.TextXAlignment = Enum.TextXAlignment.Left
	dLbl.TextYAlignment = Enum.TextYAlignment.Top
	themeText(dLbl, "sub")
	dLbl.Text = preset.desc

	card.MouseButton1Click:Connect(function() applyColorTheme(preset) end)
	card.MouseEnter:Connect(function() themeBg(card, "cardHover") end)
	card.MouseLeave:Connect(function() themeBg(card, "card") end)
end

-- Восстановление сохранённой темы без звука и тоста
if CFG.Theme and CFG.Theme ~= "Steel Blue" then
	for _, preset in ipairs(COLOR_THEMES) do
		if preset.name == CFG.Theme then
			applyColorTheme(preset, true)
			break
		end
	end
end

-- ==========================================
-- 9. МОДУЛЬ МУЗЫКИ И СТРОГИЙ МИНИ-ПЛЕЕР СПРАВА СНИЗУ
-- ==========================================
local musicSound = SoundService:FindFirstChild("OpusMusicPlayerSound") or Instance.new("Sound", SoundService)
musicSound.Name = "OpusMusicPlayerSound"
musicSound.Volume = (CFG.MusicVolume or 70) / 100
musicSound.Looped = CFG.MusicLoop or false

local playlist = {
	{ name = "Track 01 - Phonk", path = "rbxassetid://1848354536" },
	{ name = "Track 02 - Synthwave", path = "rbxassetid://1837879082" },
}
local currentIndex = 1
local isPlaying = false
local isLooping = CFG.MusicLoop or false

local function resolveSoundId(rawPath)
	local clean = rawPath:gsub("^%s+", ""):gsub("%s+$", "")
	if clean == "" then return nil end
	if clean:match("^%d+$") then return "rbxassetid://" .. clean end
	if clean:find("^rbxassetid://") or clean:find("^rbxasset://") then return clean end

	local parts = {}
	for part in clean:gmatch("[^%.%/]+") do table.insert(parts, part) end

	local currentObj = game
	if parts[1] then
		local firstLower = parts[1]:lower()
		if firstLower == "game" then table.remove(parts, 1)
		elseif firstLower == "workspace" then currentObj = workspace; table.remove(parts, 1) end
	end

	for _, partName in ipairs(parts) do
		if currentObj then currentObj = currentObj:FindFirstChild(partName) end
	end
	if currentObj and currentObj:IsA("Sound") and currentObj.SoundId ~= "" then
		return currentObj.SoundId, currentObj.Name
	end

	local found = workspace:FindFirstChild(clean, true)
		or SoundService:FindFirstChild(clean, true)
		or game:GetService("ReplicatedStorage"):FindFirstChild(clean, true)
	if found and found:IsA("Sound") and found.SoundId ~= "" then
		return found.SoundId, found.Name
	end
	return nil
end

local rebuildPlaylistUI, playTrack
local tabMusic, nameInput, pathInput

-- Мини-плеер и вкладка «Музыка»: кнопки, плейлист и карточки треков.
local function OpusMusicBuild()
	UI.playerFrame = Instance.new("Frame", gui)
	UI.playerFrame.Name = "OpusMiniPlayer"
	UI.playerFrame.AnchorPoint = Vector2.new(1, 1)
	UI.playerFrame.Position = UDim2.new(1, -14, 1, -14)
	UI.playerFrame.Size = UDim2.fromOffset(260, 78)
	themeBg(UI.playerFrame, "bgBottom")
	UI.playerFrame.BackgroundTransparency = 0.04
	UI.playerFrame.Visible = CFG.ShowMusicPlayer
	UI.playerFrame.Active = true
	UI.playerFrame.Draggable = true
	corner(UI.playerFrame, 5)
	UI.plStroke = stroke(UI.playerFrame, THEME.stroke, 0.15, 1)

	UI.trackTitleLbl = Instance.new("TextLabel", UI.playerFrame)
	UI.trackTitleLbl.Position = UDim2.fromOffset(10, 7)
	UI.trackTitleLbl.Size = UDim2.new(1, -20, 0, 16)
	UI.trackTitleLbl.BackgroundTransparency = 1
	UI.trackTitleLbl.Font = Enum.Font.GothamMedium
	UI.trackTitleLbl.TextSize = 12
	UI.trackTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	UI.trackTitleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(UI.trackTitleLbl, "text")
	UI.trackTitleLbl.Text = "Ожидание трека"

	UI.trackTimeLbl = Instance.new("TextLabel", UI.playerFrame)
	UI.trackTimeLbl.Position = UDim2.fromOffset(10, 23)
	UI.trackTimeLbl.Size = UDim2.new(1, -20, 0, 12)
	UI.trackTimeLbl.BackgroundTransparency = 1
	UI.trackTimeLbl.Font = Enum.Font.Gotham
	UI.trackTimeLbl.TextSize = 10
	UI.trackTimeLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(UI.trackTimeLbl, "sub")
	UI.trackTimeLbl.Text = "00:00 / 00:00  ·  70%"

	UI.progBg = Instance.new("TextButton", UI.playerFrame)
	UI.progBg.Position = UDim2.fromOffset(10, 40)
	UI.progBg.Size = UDim2.new(1, -20, 0, 4)
	themeBg(UI.progBg, "off")
	UI.progBg.AutoButtonColor = false
	UI.progBg.Text = ""
	corner(UI.progBg, 2)

	UI.progFill = Instance.new("Frame", UI.progBg)
	UI.progFill.Size = UDim2.fromScale(0, 1)
	themeBg(UI.progFill, "accent")
	corner(UI.progFill, 2)

	UI.progBg.InputBegan:Connect(function(inp)
		if inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if musicSound.TimeLength > 0 then
			local rel = math.clamp((inp.Position.X - UI.progBg.AbsolutePosition.X) / math.max(UI.progBg.AbsoluteSize.X, 1), 0, 1)
			musicSound.TimePosition = rel * musicSound.TimeLength
		end
	end)

	UI.ctrlHolder = Instance.new("Frame", UI.playerFrame)
	UI.ctrlHolder.Position = UDim2.fromOffset(10, 50)
	UI.ctrlHolder.Size = UDim2.new(1, -20, 0, 20)
	UI.ctrlHolder.BackgroundTransparency = 1

	UI.ctrlLayout = Instance.new("UIListLayout", UI.ctrlHolder)
	UI.ctrlLayout.FillDirection = Enum.FillDirection.Horizontal
	UI.ctrlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	UI.ctrlLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	UI.ctrlLayout.Padding = UDim.new(0, 4)

	local function makeCtrlBtn(txt, w)
		local b = Instance.new("TextButton", UI.ctrlHolder)
		b.Size = UDim2.fromOffset(w or 36, 20)
		themeBg(b, "card")
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 10
		themeText(b, "text")
		b.Text = txt
		corner(b, 3)
		stroke(b, THEME.stroke, 0.3, 1)
		return b
	end

	UI.btnPrev = makeCtrlBtn("|<", 30)
	UI.btnPlay = makeCtrlBtn("PLAY", 48)
	UI.btnNext = makeCtrlBtn(">|", 30)
	UI.btnLoop = makeCtrlBtn("LOOP", 42)
	if isLooping then UI.btnLoop.TextColor3 = THEME.accent end
	UI.btnVolDown = makeCtrlBtn("VOL -", 40)
	UI.btnVolUp = makeCtrlBtn("VOL +", 40)

	playTrack = function(index)
		if #playlist == 0 then
			musicSound:Stop()
			isPlaying = false
			UI.btnPlay.Text = "PLAY"
			UI.trackTitleLbl.Text = "Плейлист пуст"
			return
		end
		if index < 1 then index = #playlist end
		if index > #playlist then index = 1 end
		currentIndex = index

		local item = playlist[currentIndex]
		local resolvedId = resolveSoundId(item.path)
		if not resolvedId then
			musicSound:Stop()
			isPlaying = false
			UI.btnPlay.Text = "PLAY"
			UI.trackTitleLbl.Text = "Звук не найден: " .. item.name
			showToast("Не найден звук: " .. item.name, false)
			if rebuildPlaylistUI then rebuildPlaylistUI() end
			return
		end
		musicSound.SoundId = resolvedId
		musicSound.TimePosition = 0
		musicSound:Play()
		isPlaying = true
		UI.btnPlay.Text = "PAUSE"
		UI.trackTitleLbl.Text = string.format("%02d. %s", currentIndex, item.name)
		if rebuildPlaylistUI then rebuildPlaylistUI() end
	end

	UI.btnPlay.MouseButton1Click:Connect(function()
		if #playlist == 0 then return end
		if isPlaying then
			musicSound:Pause()
			isPlaying = false
			UI.btnPlay.Text = "PLAY"
		else
			if musicSound.SoundId == "" then playTrack(currentIndex)
			else musicSound:Resume(); isPlaying = true; UI.btnPlay.Text = "PAUSE" end
		end
	end)
	UI.btnPrev.MouseButton1Click:Connect(function() playTrack(currentIndex - 1) end)
	UI.btnNext.MouseButton1Click:Connect(function() playTrack(currentIndex + 1) end)
	UI.btnLoop.MouseButton1Click:Connect(function()
		isLooping = not isLooping
		musicSound.Looped = isLooping
		CFG.MusicLoop = isLooping
		saveConfig()
		UI.btnLoop.TextColor3 = isLooping and THEME.accent or THEME.text
		showToast("Loop", isLooping)
	end)
	UI.btnVolDown.MouseButton1Click:Connect(function()
		musicSound.Volume = math.clamp(musicSound.Volume - 0.1, 0, 2)
		CFG.MusicVolume = math.floor(musicSound.Volume * 100 + 0.5)
	end)
	UI.btnVolUp.MouseButton1Click:Connect(function()
		musicSound.Volume = math.clamp(musicSound.Volume + 0.1, 0, 2)
		CFG.MusicVolume = math.floor(musicSound.Volume * 100 + 0.5)
	end)
	bind(musicSound.Ended, function()
		if not isLooping and isPlaying then playTrack(currentIndex + 1) end
	end)

	tabMusic = createTab("Музыка", "")

	local inputCard = Instance.new("Frame", tabMusic.page)
	inputCard.LayoutOrder = 1
	themeBg(inputCard, "card")
	corner(inputCard, 4)
	stroke(inputCard, THEME.stroke, 0.25, 1)

	nameInput = Instance.new("TextBox", inputCard)
	nameInput.Position = UDim2.fromOffset(8, 6)
	nameInput.Size = UDim2.new(1, -16, 0, 20)
	themeBg(nameInput, "bgBottom")
	nameInput.Font = Enum.Font.Gotham
	nameInput.TextSize = 11
	themeText(nameInput, "text")
	nameInput.PlaceholderText = "Название трека..."
	nameInput.PlaceholderColor3 = THEME.sub
	nameInput.ClearTextOnFocus = false
	nameInput.Text = ""
	corner(nameInput, 3)

	pathInput = Instance.new("TextBox", inputCard)
	pathInput.Position = UDim2.fromOffset(8, 30)
	pathInput.Size = UDim2.new(1, -16, 0, 20)
	themeBg(pathInput, "bgBottom")
	pathInput.Font = Enum.Font.Gotham
	pathInput.TextSize = 11
	themeText(pathInput, "accent")
	pathInput.PlaceholderText = "Путь (workspace.Sound) или ID..."
	pathInput.PlaceholderColor3 = THEME.sub
	pathInput.ClearTextOnFocus = false
	pathInput.Text = ""
	corner(pathInput, 3)

	local addTrackCard = Instance.new("TextButton", tabMusic.page)
	addTrackCard.LayoutOrder = 2
	themeBg(addTrackCard, "card")
	addTrackCard.AutoButtonColor = false
	addTrackCard.Text = ""
	corner(addTrackCard, 4)
	stroke(addTrackCard, THEME.stroke, 0.25, 1)

	local addTitle = Instance.new("TextLabel", addTrackCard)
	addTitle.Position = UDim2.fromOffset(10, 7)
	addTitle.Size = UDim2.new(1, -20, 0, 16)
	addTitle.BackgroundTransparency = 1
	addTitle.Font = Enum.Font.GothamMedium
	addTitle.TextSize = 12
	addTitle.TextXAlignment = Enum.TextXAlignment.Left
	themeText(addTitle, "text")
	addTitle.Text = "+ Добавить в плейлист"

	local addDesc = Instance.new("TextLabel", addTrackCard)
	addDesc.Position = UDim2.fromOffset(10, 24)
	addDesc.Size = UDim2.new(1, -20, 0, 26)
	addDesc.BackgroundTransparency = 1
	addDesc.Font = Enum.Font.Gotham
	addDesc.TextSize = 10
	addDesc.TextWrapped = true
	addDesc.TextXAlignment = Enum.TextXAlignment.Left
	themeText(addDesc, "sub")
	addDesc.Text = "Добавить указанный путь или ID в список треков."

	local scanCard = Instance.new("TextButton", tabMusic.page)
	scanCard.LayoutOrder = 3
	themeBg(scanCard, "card")
	scanCard.AutoButtonColor = false
	scanCard.Text = ""
	corner(scanCard, 4)
	stroke(scanCard, THEME.stroke, 0.25, 1)

	local scanTitle = Instance.new("TextLabel", scanCard)
	scanTitle.Position = UDim2.fromOffset(10, 7)
	scanTitle.Size = UDim2.new(1, -20, 0, 16)
	scanTitle.BackgroundTransparency = 1
	scanTitle.Font = Enum.Font.GothamMedium
	scanTitle.TextSize = 12
	scanTitle.TextXAlignment = Enum.TextXAlignment.Left
	themeText(scanTitle, "text")
	scanTitle.Text = "Сканировать звуки игры"

	local scanDesc = Instance.new("TextLabel", scanCard)
	scanDesc.Position = UDim2.fromOffset(10, 24)
	scanDesc.Size = UDim2.new(1, -20, 0, 26)
	scanDesc.BackgroundTransparency = 1
	scanDesc.Font = Enum.Font.Gotham
	scanDesc.TextSize = 10
	scanDesc.TextWrapped = true
	scanDesc.TextXAlignment = Enum.TextXAlignment.Left
	themeText(scanDesc, "sub")
	scanDesc.Text = "Найти все объекты Sound в Workspace и SoundService."

	tabMusic.count = 3
	addCard(tabMusic, "Окно плеера", "Отображать компактный плеер в правом нижнем углу.", "ShowMusicPlayer", function(on)
		UI.playerFrame.Visible = on
	end)

	local trackCards = {}
	rebuildPlaylistUI = function()
		for _, c in ipairs(trackCards) do
			if c and c.Parent then c:Destroy() end
		end
		table.clear(trackCards)

		for idx, item in ipairs(playlist) do
			local isCurrent = (idx == currentIndex and isPlaying)
			local tCard = Instance.new("TextButton", tabMusic.page)
			tCard.LayoutOrder = 10 + idx
			themeBg(tCard, "card")
			tCard.AutoButtonColor = false
			tCard.Text = ""
			corner(tCard, 4)
			stroke(tCard, isCurrent and THEME.accent or THEME.stroke, isCurrent and 0.1 or 0.25, 1)

			local tName = Instance.new("TextLabel", tCard)
			tName.Position = UDim2.fromOffset(10, 7)
			tName.Size = UDim2.new(1, -42, 0, 16)
			tName.BackgroundTransparency = 1
			tName.Font = Enum.Font.GothamMedium
			tName.TextSize = 12
			tName.TextXAlignment = Enum.TextXAlignment.Left
			tName.TextTruncate = Enum.TextTruncate.AtEnd
			tName.TextColor3 = isCurrent and THEME.accent or THEME.text
			tName.Text = string.format("%02d. %s", idx, item.name)

			local tPath = Instance.new("TextLabel", tCard)
			tPath.Position = UDim2.fromOffset(10, 24)
			tPath.Size = UDim2.new(1, -42, 0, 24)
			tPath.BackgroundTransparency = 1
			tPath.Font = Enum.Font.Gotham
			tPath.TextSize = 10
			tPath.TextWrapped = true
			tPath.TextXAlignment = Enum.TextXAlignment.Left
			themeText(tPath, "sub")
			tPath.Text = item.path

			local delBtn = Instance.new("TextButton", tCard)
			delBtn.Position = UDim2.new(1, -28, 0, 7)
			delBtn.Size = UDim2.fromOffset(20, 20)
			themeBg(delBtn, "bgBottom")
			delBtn.Font = Enum.Font.GothamMedium
			delBtn.TextSize = 10
			themeText(delBtn, "sub")
			delBtn.Text = "X"
			corner(delBtn, 3)

			delBtn.MouseButton1Click:Connect(function()
				local wasCurrent = (idx == currentIndex)
				local wasPlaying = isPlaying
				table.remove(playlist, idx)
				if idx < currentIndex then currentIndex -= 1 end
				if currentIndex > #playlist then currentIndex = math.max(1, #playlist) end

				if #playlist == 0 then
					musicSound:Stop()
					musicSound.SoundId = ""
					isPlaying = false
					UI.btnPlay.Text = "PLAY"
					UI.trackTitleLbl.Text = "Плейлист пуст"
					rebuildPlaylistUI()
				elseif wasCurrent then
					musicSound:Stop()
					musicSound.SoundId = ""
					isPlaying = false
					UI.btnPlay.Text = "PLAY"
					if wasPlaying then
						playTrack(currentIndex)
					else
						rebuildPlaylistUI()
					end
				else
					rebuildPlaylistUI()
				end
				showToast("Трек удален", false)
			end)

			tCard.MouseButton1Click:Connect(function()
				playTrack(idx)
				playSound(true)
			end)

			table.insert(trackCards, tCard)
		end
	end

	addTrackCard.MouseButton1Click:Connect(function()
		local rawPath = pathInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if rawPath == "" then return end
		local resolvedId, autoName = resolveSoundId(rawPath)
		if not resolvedId then
			showToast("Звук не найден: " .. rawPath, false)
			return
		end
		local customName = nameInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if customName == "" then customName = autoName or ("Track " .. tostring(#playlist + 1)) end

		table.insert(playlist, { name = customName, path = rawPath })
		pathInput.Text = ""
		nameInput.Text = ""
		rebuildPlaylistUI()
		playTrack(#playlist)
		playSound(true)
	end)

	scanCard.MouseButton1Click:Connect(function()
		local added = 0
		for _, container in ipairs({workspace, SoundService, game:GetService("ReplicatedStorage")}) do
			for _, obj in ipairs(container:GetDescendants()) do
				-- Лимит на весь обход, не только на один контейнер.
				if added >= 12 then break end
				if obj:IsA("Sound") and obj.SoundId ~= "" and obj ~= musicSound and obj ~= clickSound then
					local full = obj:GetFullName()
					local dup = false
					for _, item in ipairs(playlist) do
						if item.path == full then dup = true break end
					end
					if not dup then
						table.insert(playlist, { name = obj.Name, path = full })
						added += 1
					end
				end
			end
			if added >= 12 then break end
		end
		rebuildPlaylistUI()
		showToast("Найдено: " .. added, added > 0)
	end)

	rebuildPlaylistUI()
end
OpusMusicBuild()

local function fmtTime(sec)
	sec = math.max(0, math.floor(sec or 0))
	return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

-- ==========================================
-- 10. ЕДИНЫЙ ГЛАВНЫЙ ЦИКЛ RENDERSTEPPED (БЕЗ ЛИШНИХ ЗАПИСЕЙ В ОТКЛЮЧЕННЫЕ ОБЪЕКТЫ)
-- ==========================================
local BASE_SPEED = 16
local speed = BASE_SPEED
local fpsCount, fpsTimer, curFps = 0, 0, 60
local cursorHidByScript = false
local bhopTimer = nil
local bhopIdle = 0
local lastAimScan = 0

-- Сброс разгона при выключении BunnyHop (иначе WalkSpeed остается до 48)
onBhopChanged = function(on)
	if on then return end
	if bhopTimer then
		task.cancel(bhopTimer)
		bhopTimer = nil
	end
	speed = BASE_SPEED
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = BASE_SPEED end
end

-- Полет: BodyVelocity держит скорость, PlatformStand снимает гравитацию.
local flyBV, flyHum = nil, nil
local function flyStop()
	if flyBV then
		flyBV:Destroy()
		flyBV = nil
	end
	if flyHum and flyHum.Parent then
		flyHum.PlatformStand = false
		flyHum.WalkSpeed = BASE_SPEED
	end
	flyHum = nil
end
_G.OpusFlyStop = flyStop

-- Полет: WASD в плоскости камеры, Space вверх, LeftShift вниз.
local function updateFly(char, hrp)
	if not CFG.Fly then
		if flyBV then flyStop() end
		return
	end
	-- Ввод текста (чат, поиск): не уносим персонаж, пока пишешь.
	if UIS:GetFocusedTextBox() then
		if flyBV then flyBV.Velocity = Vector3.new() end
		return
	end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (hum and hum.Health > 0 and hrp) then
		flyStop()
		return
	end
	if not flyBV or flyBV.Parent ~= hrp then
		if flyBV then flyBV:Destroy() end
		flyBV = Instance.new("BodyVelocity")
		flyBV.Name = "OpusFlyVelocity"
		flyBV.MaxForce = Vector3.new(1e6, 1e6, 1e6)
		flyBV.Velocity = Vector3.new()
		flyBV.Parent = hrp
		flyHum = hum
	end
	if flyHum ~= hum then
		if flyHum and flyHum.Parent then flyHum.PlatformStand = false end
		flyHum = hum
	end
	if not hum.PlatformStand then hum.PlatformStand = true end

	local cf = camera.CFrame
	local dir = Vector3.new()
	if UIS:IsKeyDown(Enum.KeyCode.W) then dir += cf.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= cf.LookVector end
	if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= cf.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.D) then dir += cf.RightVector end
	if UIS:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
	if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then dir -= Vector3.new(0, 1, 0) end
	if dir.Magnitude > 0 then dir = dir.Unit end

	flyBV.Velocity = dir * (CFG.FlySpeed or 80)
end

-- Таблица состояний для однократного скрытия выключенных 3D-визуалов
local visActive = {
	BlackHoleSky = false,
	MagicCircle = false,
	FloatingCubes = false,
	NeonRain = false,
	SmileyPet = false,
	AuraOrbs = false,
}

-- connections/threads — массивы с числовыми индексами: мёртвые записи не
-- убирает GC. Периодический свип вычищает отключённые соединения и
-- завершённые корутины (RenderStepped на каждый прыжок, подписки на мобов).
-- Счётчик — поле OPUS, чтобы не добавлять регистр главному чанку.
OPUS.connSweep = 0

bind(RunService.RenderStepped, function(dt)
	if not isAlive then return end

	-- Игра может пересоздать камеру: перечитываем, иначе умирают
	-- Aim, ESP, Tracers, Fly, HyperFOV, ScreenStretch и Particles.
	local liveCam = workspace.CurrentCamera
	if liveCam and liveCam ~= camera then
		camera = liveCam
	end

	-- Единый диспетчер: все части обновляются из одного рендер-цикла.
	-- Снимок длины: тикер, зарегистрированный во время обхода, стартует со следующего кадра.
	local tickCount = #OPUS.tickers
	for i = 1, tickCount do
		local entry = OPUS.tickers[i]
		if entry and not entry.off then
			local ok, err = pcall(entry.fn, dt)
			if not ok then warn("[Opus] ticker error: " .. tostring(err)) end
		end
	end

	OPUS.connSweep += dt
	if OPUS.connSweep >= 5 then
		OPUS.connSweep = 0
		for i = #connections, 1, -1 do
			local c = connections[i]
			if c == nil or c.Connected == false then table.remove(connections, i) end
		end
		for i = #threads, 1, -1 do
			local co = threads[i]
			if co == nil or coroutine.status(co) == "dead" then table.remove(threads, i) end
		end
	end

	local now = os.clock()
	local col = getVisualColor()
	local col2 = getVisualColor(0.35)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local camPos = camera.CFrame.Position

	-- Вотермарка
	fpsCount += 1
	fpsTimer += dt
	if fpsTimer >= 0.5 then
		curFps = math.floor(fpsCount / fpsTimer + 0.5)
		fpsCount, fpsTimer = 0, 0
		UI.wmText.Text = string.format('ClearSight  |  <font color="#6E91FF">%d fps</font>  |  %s', curFps, os.date("%H:%M"))
	end
	UI.wmDot.BackgroundColor3 = col
	UI.wmStroke.Color = col
	UI.winStroke.Color = col

	-- Банихоп: только ускорение. Скорость держим, пока персонаж бежит.
	if CFG.Bhop then
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			-- Тихий мувмент режет до порога: не разгоняемся выше его,
			-- иначе два модуля дёргают WalkSpeed туда-сюда.
			local cap = speed
			if CFG.ACBypass and CFG.ACSafeMove then
				cap = math.min(speed, CFG.ACSafeSpeed or 32)
			end
			if hum.MoveDirection.Magnitude > 0.05 then
				bhopIdle = 0
				if hum.WalkSpeed < cap then hum.WalkSpeed = cap end
				-- Автопрыжок: пока двигаешься (WASD) — прыгаем сразу,
				-- как встали на землю. Остановился — прыжки прекращаются.
				if hum.FloorMaterial ~= Enum.Material.Air then
					hum.Jump = true
				end
			else
				bhopIdle += dt
				if bhopIdle > 0.6 and speed > BASE_SPEED then
					speed = BASE_SPEED
					hum.WalkSpeed = BASE_SPEED
				end
			end
		end
	end

	-- Полет: WASD в плоскости камеры, Space вверх, LeftShift вниз.
	updateFly(char, hrp)

	-- 1. Гипер-FOV (уступает ScreenStretch из Части 5: оба пишут FieldOfView)
	if CFG.HyperFOV and not CFG.ScreenStretch then
		local bonus = dashBusy and 15 or math.max(0, (speed - BASE_SPEED) * 0.45)
		camera.FieldOfView = camera.FieldOfView + (((CFG.FovValue or 108) + bonus) - camera.FieldOfView) * 0.2
	end

	-- 2. Черная Дыра в небе
	if CFG.BlackHoleSky then
		visActive.BlackHoleSky = true
		local bhCenter = camPos + Vector3.new(80, 185, -190)
		bhCore.CFrame = CFrame.new(bhCenter)
		bhCore.Transparency = 0
		for r, ring in ipairs(bhRings) do
			local radius = 52 + r * 20
			local count = #ring
			local segLen = 2 * math.pi * radius / count * 1.08
			local tilt = CFrame.Angles(math.rad(25 * r), now * (0.6 + r * 0.25) * (r % 2 == 0 and 1 or -1), math.rad(15))
			local rColor = getVisualColor(r * 0.2)
			for i, seg in ipairs(ring) do
				local ang = (i - 1) / count * math.pi * 2
				seg.Size = Vector3.new(2.2, 1.2, segLen)
				seg.CFrame = CFrame.new(bhCenter) * tilt * CFrame.Angles(0, ang, 0) * CFrame.new(radius, 0, 0)
				seg.Color = rColor
				seg.Transparency = 0.05
			end
		end
	elseif visActive.BlackHoleSky then
		visActive.BlackHoleSky = false
		bhCore.Transparency = 1
		for _, ring in ipairs(bhRings) do
			for _, seg in ipairs(ring) do seg.Transparency = 1 end
		end
	end

	-- 3. Магическая Печать под ногами
	if CFG.MagicCircle and hrp then
		visActive.MagicCircle = true
		local center = Vector3.new(hrp.Position.X, hrp.Position.Y - 2.95, hrp.Position.Z)
		for g, group in ipairs({sealOuter, sealInner}) do
			local rad = g == 1 and 5.2 or 3.2
			local rot = now * (g == 1 and 1.5 or -2.2)
			local edge = 2 * rad * math.sin(math.pi / 6) + 0.2
			local apothem = rad * math.cos(math.pi / 6)
			for i, part in ipairs(group) do
				local ang = (i - 0.5) / 6 * math.pi * 2 + rot
				part.Size = Vector3.new(0.18, 0.06, edge)
				part.CFrame = CFrame.new(center) * CFrame.Angles(0, ang, 0) * CFrame.new(apothem, 0, 0)
				part.Color = g == 1 and col or col2
				part.Transparency = 0.1
			end
		end
	elseif visActive.MagicCircle then
		visActive.MagicCircle = false
		for i = 1, 6 do
			sealOuter[i].Transparency = 1
			sealInner[i].Transparency = 1
		end
	end

	-- 4. Парящие кубы
	if CFG.FloatingCubes and hrp then
		visActive.FloatingCubes = true
		for i, m in ipairs(monoCubes) do
			local a = m.angle + now * 0.25
			local yBob = math.sin(now * 2 + i) * 2.5
			local pos = hrp.Position + Vector3.new(math.cos(a) * m.dist, m.height + yBob, math.sin(a) * m.dist)
			m.part.CFrame = CFrame.new(pos) * CFrame.Angles(now + i, now * 0.7, 0)
			m.part.Color = getVisualColor(i * 0.08)
			m.part.Transparency = 0.2
		end
	elseif visActive.FloatingCubes then
		visActive.FloatingCubes = false
		for _, m in ipairs(monoCubes) do m.part.Transparency = 1 end
	end

	-- 5. Неоновый дождь
	if CFG.NeonRain then
		visActive.NeonRain = true
		for i, drop in ipairs(rainDrops) do
			drop.offset = Vector3.new(drop.offset.X, drop.offset.Y - drop.speed * dt, drop.offset.Z)
			if drop.offset.Y < -20 then
				drop.offset = Vector3.new((math.random() - 0.5) * 90, 35, (math.random() - 0.5) * 90)
			end
			drop.part.CFrame = CFrame.new(camPos + drop.offset)
			drop.part.Color = i % 2 == 0 and col or SECOND_COLOR
			drop.part.Transparency = 0.25
		end
	elseif visActive.NeonRain then
		visActive.NeonRain = false
		for _, drop in ipairs(rainDrops) do drop.part.Transparency = 1 end
	end

	-- 6. Кибер-сетка
	if CFG.CyberGridWorld then
		for obj, box in pairs(gridBoxes) do
			if obj and obj.Parent and box and box.Parent then
				box.Color3 = col
				box.SurfaceColor3 = col2
			else
				if box then box:Destroy() end
				gridBoxes[obj] = nil
			end
		end
	end

	-- 7. Кастомный прицел (скрыт, пока открыто меню; системный курсор возвращается в меню)
	UI.crosshair.Visible = CFG.CustomCrosshair and not menuOpen
	if CFG.CustomCrosshair then
		local mPos = UIS:GetMouseLocation()
		UI.crosshair.Position = UDim2.fromOffset(mPos.X, mPos.Y)
		UI.crosshair.Rotation = (now * 110) % 360
		UI.chH.BackgroundColor3 = col
		UI.chV.BackgroundColor3 = col

		local shouldHideMouse = not menuOpen
		if shouldHideMouse and not cursorHidByScript then
			UIS.MouseIconEnabled = false
			cursorHidByScript = true
		elseif not shouldHideMouse and cursorHidByScript then
			UIS.MouseIconEnabled = true
			cursorHidByScript = false
		end
	elseif cursorHidByScript then
		UIS.MouseIconEnabled = true
		cursorHidByScript = false
	end

	-- 8. Аим и темизированный Target HUD
	if CFG.Aim then
		local tgtHum = lockedModel and lockedModel:FindFirstChildOfClass("Humanoid")
		local now = os.clock()
		local gone = not lockedModel or not lockedModel.Parent or not tgtHum or tgtHum.Health <= 0
		if gone or (lockedModel and IGNORE.check(lockedModel)) then
			if now - lastAimScan > 0.25 then
				lastAimScan = now
				lockedModel = findTarget()
				lastHudModel = nil
			end
		elseif now - lastAimScan > 0.5 then
			-- Ведём одну цель: ближайшего или того, кто под прицелом.
			lastAimScan = now
			local nearest = findTarget()
			if nearest ~= lockedModel then
				lockedModel = nearest
				lastHudModel = nil
			end
		end
	end

	-- Проверка стен: пока цель за стеной — сбрасываем замок в этом же кадре,
	-- не держим её до следующего перескана (до 0.5 с наводки сквозь стену).
	if CFG.Aim and lockedModel and CFG.AimWalls ~= "Можно через стены" then
		local lockHead = lockedModel:FindFirstChild("Head")
		local lockPos = lockHead and (aimPointFor(lockedModel) or lockHead.Position)
		if lockPos and not hasLineOfSight(lockedModel, lockPos) then
			lockedModel = nil
			lastHudModel = nil
		end
	end

	if CFG.Aim and lockedModel and lockedModel.Parent then
		local head = lockedModel:FindFirstChild("Head")
		local hum = lockedModel:FindFirstChildOfClass("Humanoid")
		if head and hum and hum.Health > 0 then
			local aimPos = aimPointFor(lockedModel) or head.Position
			-- alpha задана «за кадр при 60 FPS»; пересчитываем под dt,
			-- иначе на 240 FPS наводка в 4 раза резче.
			local a0 = math.clamp((CFG.AimSmooth or 35) / 100, 0.05, 1)
			local alpha = 1 - (1 - a0) ^ math.max(dt * 60, 0.05)
			-- Во время наблюдения (Spectate) камеру держит цель, а не аим.
			if not _G.OpusSpectating then
				camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, aimPos), alpha)
			end
			UI.hud.Visible = true
			UI.hudStroke.Color = col
			UI.hudBarFill.BackgroundColor3 = col

			local hp = math.ceil(hum.Health)
			local maxHp = math.max(1, math.ceil(hum.MaxHealth))
			UI.hudHpText.Text = string.format("%d / %d HP", hp, maxHp)
			UI.hudBarFill.Size = UDim2.fromScale(math.clamp(hp / maxHp, 0, 1), 1)

			if lastHudModel ~= lockedModel then
				lastHudModel = lockedModel
				local targetPlr = Players:GetPlayerFromCharacter(lockedModel)
				if targetPlr then
					UI.hudDisplay.Text = targetPlr.DisplayName
					UI.hudUser.Text = "@" .. targetPlr.Name
					UI.hudNpcBadge.Visible = false
					spawnThread(function()
						local ok, img = pcall(function()
							return Players:GetUserThumbnailAsync(targetPlr.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
						end)
						if ok and UI.hudAvatar.Parent and lastHudModel == lockedModel then
							UI.hudAvatar.Image = img
						end
					end)
				else
					UI.hudDisplay.Text = lockedModel.Name
					UI.hudUser.Text = "@npc_entity"
					UI.hudAvatar.Image = ""
					UI.hudNpcBadge.Visible = true
				end
			end
		else
			lockedModel = nil
			lastHudModel = nil
			UI.hud.Visible = false
		end
	else
		UI.hud.Visible = false
	end

	-- 9. Персонаж, Смайлик и Орбиты
	if char then
		local hl = char:FindFirstChild("SelfChams")
		if hl then hl.FillColor, hl.OutlineColor = col, col end
		if charExtras then
			for _, p in ipairs(charExtras:GetChildren()) do
				if p:IsA("BasePart") and p.Name == "ColorPart" then p.Color = col end
			end
		end
		if charTrail then charTrail.Color = ColorSequence.new(col, SECOND_COLOR) end
		for _, w in ipairs(wingParts) do
			local flap = math.sin(now * 3.5 + w.idx * 0.3) * math.rad(16)
			w.weld.C0 = w.base * CFrame.Angles(0, w.side * flap, 0)
		end
	end

	if CFG.Pets and CFG.PetType == "Смайлик" and hrp then
		visActive.SmileyPet = true
		local bob = math.sin(now * 3) * 0.4
		local petPos = hrp.CFrame:PointToWorldSpace(Vector3.new(3.2, 2.2 + bob, 1.2))
		local petCF = CFrame.lookAt(petPos, petPos + camera.CFrame.LookVector)
		petPart.CFrame = petCF
		petPart.Transparency = 0
		petFaceGui.Enabled = true

		local wingFlap = math.sin(now * 8) * math.rad(25)
		petWingL.CFrame = petCF * CFrame.new(-1.1, 0.2, 0) * CFrame.Angles(0, 0, wingFlap)
		petWingR.CFrame = petCF * CFrame.new(1.1, 0.2, 0) * CFrame.Angles(0, 0, -wingFlap)
		petWingL.Transparency, petWingR.Transparency = 0.1, 0.1
	elseif visActive.SmileyPet then
		visActive.SmileyPet = false
		petPart.Transparency, petWingL.Transparency, petWingR.Transparency = 1, 1, 1
		petFaceGui.Enabled = false
	end

	-- Партиклы и орбиты живут в OpusPart9Particles (отдельная функция).

	-- 10. ESP и Трейсеры (с автоматическим Prune пропавших/умерших моделей)
	if CFG.ESP or CFG.Tracers then
		espWasActive = true
		local seen = {}
		local espCol = hexToColor3(CFG.EspColor, SECOND_COLOR)
		local trCol = hexToColor3(CFG.TracerColor, espCol)

		for _, entry in ipairs(trackedModels) do
			local model = entry.model
			local hum = entry.hum
			local head = entry.head
			if model.Parent and hum.Parent and head.Parent and hum.Health > 0 then
				seen[model] = true
				local data = espCache[model]
				if not data or data.hl.Adornee ~= model then
					destroyEspEntry(model)
					local hl = Instance.new("Highlight", vFolder)
					hl.Adornee = model
					hl.FillTransparency = 1 - math.clamp(CFG.EspFill or 65, 0, 95) / 100

					local bb = Instance.new("BillboardGui", vFolder)
					bb.Adornee = head
					bb.Size = UDim2.fromOffset(96, 13)
					bb.StudsOffset = Vector3.new(0, 2.9, 0)
					bb.AlwaysOnTop = true

					local barBg = Instance.new("Frame", bb)
					barBg.Size = UDim2.fromScale(1, 1)
					barBg.BackgroundColor3 = Color3.fromRGB(8, 9, 12)
					barBg.BackgroundTransparency = 0.25
					barBg.BorderSizePixel = 0
					corner(barBg, 8)
					stroke(barBg, Color3.fromRGB(0, 0, 0), 0.5, 1)

					local barFill = Instance.new("Frame", barBg)
					barFill.Size = UDim2.fromScale(1, 1)
					barFill.BorderSizePixel = 0
					corner(barFill, 8)

					local line = Instance.new("Frame", gui)
					line.AnchorPoint = Vector2.new(0.5, 0.5)
					line.BorderSizePixel = 0
					-- Ниже окна меню: линии не должны рисоваться поверх открытого меню.
					line.ZIndex = 0

					data = {hl = hl, bb = bb, bar = barFill, line = line}
					espCache[model] = data
				end

				data.hl.Enabled = CFG.ESP
				data.bb.Enabled = CFG.ESP and CFG.EspHpBar ~= false
				data.hl.FillTransparency = 1 - math.clamp(CFG.EspFill or 65, 0, 95) / 100
				data.hl.FillColor = espCol

				local hpRatio = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
				data.bar.Size = UDim2.fromScale(hpRatio, 1)
				data.bar.BackgroundColor3 = hpRatio > 0.6 and Color3.fromRGB(76, 217, 123)
					or (hpRatio > 0.3 and Color3.fromRGB(255, 193, 61) or Color3.fromRGB(255, 82, 82))

				local sPos, onScreen = camera:WorldToViewportPoint(head.Position)
				if CFG.Tracers and onScreen then
					local from
					if CFG.TracerOrigin == "Центр" then
						from = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
					elseif CFG.TracerOrigin == "Прицел" then
						from = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2 + 40)
					elseif CFG.TracerOrigin == "Верх экрана" then
						from = Vector2.new(camera.ViewportSize.X / 2, 0)
					else
						from = Vector2.new(camera.ViewportSize.X / 2, camera.ViewportSize.Y)
					end
					local to = Vector2.new(sPos.X, sPos.Y)
					local diff = to - from
					data.line.Visible = true
					data.line.Position = UDim2.fromOffset((from.X + to.X) / 2, (from.Y + to.Y) / 2)
					data.line.Size = UDim2.fromOffset(diff.Magnitude, CFG.TracerThick or 2)
					data.line.Rotation = math.deg(math.atan2(diff.Y, diff.X))
					data.line.BackgroundColor3 = trCol
				else
					data.line.Visible = false
				end
			end
		end

		for model in pairs(espCache) do
			if not seen[model] then
				destroyEspEntry(model)
			end
		end
	elseif espWasActive then
		clearEsp()
	end

	-- 11. Мини-плеер
	if UI.playerFrame.Visible then
		UI.plStroke.Color = col
		UI.progFill.BackgroundColor3 = col
		UI.btnPlay.BackgroundColor3 = isPlaying and col or THEME.card

		local cur = musicSound.TimePosition
		local len = musicSound.TimeLength
		local ratio = (len > 0) and math.clamp(cur / len, 0, 1) or 0
		UI.progFill.Size = UDim2.fromScale(ratio, 1)
		UI.trackTimeLbl.Text = string.format("%s / %s  •  Громк: %d%%", fmtTime(cur), fmtTime(len), math.floor(musicSound.Volume * 100 + 0.5))
	end

	-- 12. 3D-Превью персонажа в меню
	if UI.window.Visible then
		if not cloneModel or not cloneModel.Parent then
			clonePlayerCharacter()
		else
			UI.prevStroke.Color = col
			if autoSpin then yawAngle += dt * 0.9 end

			local camDist = 8.2
			local vpCamPos = Vector3.new(math.sin(yawAngle) * camDist, 1.2, math.cos(yawAngle) * camDist)
			vpCam.CFrame = CFrame.lookAt(vpCamPos, Vector3.new(0, 0.2, 0))

			local cHead = cloneModel:FindFirstChild("Head")
			local cTorso = cloneModel:FindFirstChild("UpperTorso") or cloneModel:FindFirstChild("Torso")
			if cHead and cTorso then
				for p, mat in pairs(origMaterials) do
					if p and p.Parent then
						if CFG.SelfChams then
							p.Material = Enum.Material.ForceField
							p.Color = col
							p.Transparency = 0.35
						else
							p.Material = mat
							p.Color = origColors[p]
							p.Transparency = origTrans[p]
						end
					end
				end
				for _, item in ipairs(chamsShells) do
					if item.shell and item.shell.Parent then
						item.shell.Color = col
						item.shell.Transparency = CFG.SelfChams and 0.65 or 1
					end
				end

				if pHalo then
					pHalo.CFrame = cHead.CFrame * CFrame.new(0, 1.45, 0) * CFrame.Angles(0, 0, math.rad(90))
					pHalo.Color = col
					pHalo.Transparency = (CFG.Headgear and CFG.HeadType == "Нимб") and 0 or 1
				end

				for i, disk in ipairs(pHatDisks) do
					disk.CFrame = cHead.CFrame * CFrame.new(0, 0.75 + i * 0.1, 0) * CFrame.Angles(0, 0, math.rad(90))
					disk.Color = col
					disk.Transparency = (CFG.Headgear and CFG.HeadType == "Шляпа") and 0.3 or 1
				end

				for _, w in ipairs(pWings) do
					local flap = math.sin(now * 3.5 + w.idx * 0.3) * math.rad(16)
					w.part.CFrame = cTorso.CFrame * CFrame.new(w.side * (0.35 + w.idx * 0.32), 0.7 - w.idx * 0.2, 0.6)
						* CFrame.Angles(0, w.side * (math.rad(65) + flap), w.side * math.rad(18 - w.idx * 7))
					w.part.Color = col
					w.part.Transparency = (CFG.Wings and CFG.WingType == "Ангел") and 0.15 or 1
				end

				for i, orb in ipairs(pOrbs) do
					local ang = now * 2.5 + (i * math.pi / 2)
					local yOff = math.sin(now * 3 + i) * 1.5
					orb.CFrame = CFrame.new(math.cos(ang) * 2.6, yOff, math.sin(ang) * 2.6)
					orb.Color = getVisualColor(i * 0.15)
					orb.Transparency = CFG.AuraOrbs and 0 or 1
				end

				local sealCenter = Vector3.new(0, -2.9, 0)
				for g, group in ipairs({pSealOuter, pSealInner}) do
					local rad = g == 1 and 3.6 or 2.2
					local rot = now * (g == 1 and 1.5 or -2.2)
					local edge = 2 * rad * math.sin(math.pi / 6) + 0.15
					local apothem = rad * math.cos(math.pi / 6)
					for i, part in ipairs(group) do
						local ang = (i - 0.5) / 6 * math.pi * 2 + rot
						part.Size = Vector3.new(0.14, 0.05, edge)
						part.CFrame = CFrame.new(sealCenter) * CFrame.Angles(0, ang, 0) * CFrame.new(apothem, 0, 0)
						part.Color = g == 1 and col or col2
						part.Transparency = CFG.MagicCircle and 0.1 or 1
					end
				end

				if pPet then
					local bob = math.sin(now * 3) * 0.3
					local petCF = CFrame.new(2.2, 1.6 + bob, 0.5)
					pPet.CFrame = petCF
					pPet.Transparency = (CFG.Pets and CFG.PetType == "Смайлик") and 0 or 1
					pPetGui.Enabled = CFG.Pets and CFG.PetType == "Смайлик"

					local wFlap = math.sin(now * 8) * math.rad(25)
					pPetWingL.CFrame = petCF * CFrame.new(-0.8, 0.15, 0) * CFrame.Angles(0, 0, wFlap)
					pPetWingR.CFrame = petCF * CFrame.new(0.8, 0.15, 0) * CFrame.Angles(0, 0, -wFlap)
					pPetWingL.Transparency = (CFG.Pets and CFG.PetType == "Смайлик") and 0.1 or 1
					pPetWingR.Transparency = (CFG.Pets and CFG.PetType == "Смайлик") and 0.1 or 1
				end

				local activeCount = 0
				for _, k in ipairs({"SelfChams", "Wings", "Headgear", "Pets", "AuraOrbs", "MagicCircle"}) do
					if CFG[k] then activeCount += 1 end
				end
				UI.prevStatus.Text = string.format("Активно на скине: %d / 6", activeCount)
				UI.prevStatus.TextColor3 = col
			end
		end
	end
end)

-- ==========================================
-- 11. ПОДКЛЮЧЕНИЕ ПЕРСОНАЖА И ФУНКЦИЯ ВЫГРУЗКИ (UNLOAD)
-- ==========================================
local function onChar(char)
	if not isAlive then return end
	local hum = char:WaitForChild("Humanoid", 5)
	if not hum then return end
	speed = BASE_SPEED
	hum.WalkSpeed = BASE_SPEED
	table.clear(savedTrans)

	task.delay(0.4, function()
		if not isAlive then return end
		rebuildCharacterVisuals()
		updateSpaceWorld()
		refreshCyberGrid()
		clonePlayerCharacter()
	end)

	bind(hum.Jumping, function(active)
		if not active or not isAlive then return end
		spawnJumpVisuals(char)

		if CFG.Bhop and hum.MoveDirection.Magnitude > 0 then
			speed = math.min(math.max(speed, BASE_SPEED) + (CFG.BhopBoost or 3.5), CFG.BhopMax or 48)
			local jumpSpeed = speed
			if CFG.ACBypass and CFG.ACSafeMove then
				jumpSpeed = math.min(jumpSpeed, CFG.ACSafeSpeed or 32)
			end
			hum.WalkSpeed = jumpSpeed
		end
	end)

end

if player.Character then spawnThread(function() onChar(player.Character) end) end
bind(player.CharacterAdded, onChar)

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 1: БИНДЫ (ПКМ), ARRAYLIST, ТЕМА «ФУРРИ» И PNG-АРТ
-- ==========================================
local function OpusPart1Build()
	local TextService = game:GetService("TextService")
	CFG.ArrayList = (CFG.ArrayList == nil) and true or CFG.ArrayList
	CFG.PngArt = CFG.PngArt or false

	local KEYBINDS = _G.OpusKeybinds or {}
	_G.OpusKeybinds = KEYBINDS
	local MENU_KEY = _G.OpusMenuKey or "RightShift" -- заготовка под смену клавиши меню (Часть 2)
	local bindingCardKey = nil

	-- 1. БИНДЫ НА ПКМ ПО ЛЮБОЙ КАРТОЧКЕ В МЕНЮ
	local function attachBindToCard(cardBtn)
		if not cardBtn:IsA("TextButton") or cardBtn:GetAttribute("BindHooked") then return end
		local titleObj = cardBtn:FindFirstChildOfClass("TextLabel")
		if not titleObj then return end
		cardBtn:SetAttribute("BindHooked", true)

		local modName = titleObj.Text
		local badge = Instance.new("TextLabel", cardBtn)
		badge.AnchorPoint = Vector2.new(1, 0)
		badge.Position = UDim2.new(1, -42, 0, 8)
		badge.Size = UDim2.fromOffset(0, 15)
		badge.AutomaticSize = Enum.AutomaticSize.X
		themeBg(badge, "bgBottom")
		badge.Font = Enum.Font.GothamBold
		badge.TextSize = 9
		themeText(badge, "accent")
		badge.Text = KEYBINDS[modName] and ("[" .. KEYBINDS[modName] .. "]") or ""
		badge.Visible = (KEYBINDS[modName] ~= nil)
		badge:SetAttribute("BindBadge", true)
		corner(badge, 3)

		cardBtn.MouseButton2Click:Connect(function()
			bindingCardKey = {
				name = modName,
				badge = badge,
				button = cardBtn,
			}
			badge.Visible = true
			badge.Text = "[...]"
			showToast(modName .. ": нажми клавишу", true)
		end)
	end
	-- Экспорт для вкладок, созданных позже (например «Разное» из Части 5)
	_G.OpusAttachBindToCard = attachBindToCard
	_G.OpusBeginBind = function(cardBtn)
		local titleObj = cardBtn and cardBtn:FindFirstChildOfClass("TextLabel")
		if not titleObj then return end
		attachBindToCard(cardBtn)
		local badge = nil
		for _, ch in ipairs(cardBtn:GetChildren()) do
			if ch:GetAttribute("BindBadge") then badge = ch end
		end
		bindingCardKey = {name = titleObj.Text, badge = badge, button = cardBtn}
		if badge then
			badge.Visible = true
			badge.Text = "[...]"
		end
		showToast(titleObj.Text .. ": нажми клавишу", true)
	end

	for _, page in pairs(tabs) do
		if page.page then
			for _, ch in ipairs(page.page:GetChildren()) do
				attachBindToCard(ch)
			end
			bind(page.page.ChildAdded, function(ch)
				task.defer(attachBindToCard, ch)
			end)
		end
	end

	bind(UIS.InputBegan, function(inp, gpe)
		if UIS:GetFocusedTextBox() or inp.UserInputType ~= Enum.UserInputType.Keyboard then return end

		if bindingCardKey then
			local target = bindingCardKey
			bindingCardKey = nil
			if inp.KeyCode == Enum.KeyCode.Escape or inp.KeyCode == Enum.KeyCode.Backspace then
				KEYBINDS[target.name] = nil
				target.badge.Visible = false
				showToast(target.name .. ": бинд убран", false)
			else
				KEYBINDS[target.name] = inp.KeyCode.Name
				target.badge.Text = "[" .. inp.KeyCode.Name .. "]"
				target.badge.Visible = true
				showToast(target.name .. " -> [" .. inp.KeyCode.Name .. "]", true)
			end
			return
		end

		if not gpe then
			-- Один cfgKey — один переключатель: копии в «Избранном» не дублируют удар.
			local fired = {}
			for _, page in pairs(tabs) do
				if page.page then
					for _, ch in ipairs(page.page:GetChildren()) do
						local tl = ch:FindFirstChildOfClass("TextLabel")
						if tl and KEYBINDS[tl.Text] == inp.KeyCode.Name then
							-- Сначала штатный переключатель карточки (работает и без эксплойт-API),
							-- затем фолбэк на getconnections, если он доступен в исполнителе.
							local cfgKey = ch:GetAttribute("OpusCfgKey")
							if not (cfgKey and fired[cfgKey]) then
								if cfgKey then fired[cfgKey] = true end
								local toggle = cfgKey and _G.OpusCardToggles and _G.OpusCardToggles[cfgKey]
								if toggle then
									toggle()
								else
									for _, conn in ipairs(getconnections and getconnections(ch.MouseButton1Click) or {}) do
										conn:Fire()
									end
								end
							end
						end
					end
				end
			end
		end
	end)

	-- 2. ARRAYLIST (СПИСОК ВКЛЮЧЕННЫХ ФУНКЦИЙ СПРАВА СВЕРХУ)
	local arrayHolder = Instance.new("Frame", gui)
	arrayHolder.AnchorPoint = Vector2.new(1, 0)
	arrayHolder.Position = UDim2.new(1, -12, 0, 12)
	arrayHolder.Size = UDim2.fromOffset(200, 420)
	arrayHolder.BackgroundTransparency = 1
	arrayHolder.Visible = CFG.ArrayList
	UI.makeHudDraggable(arrayHolder, "AlX", "AlY")

	local arrayLayout = Instance.new("UIListLayout", arrayHolder)
	arrayLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	arrayLayout.SortOrder = Enum.SortOrder.LayoutOrder
	arrayLayout.Padding = UDim.new(0, 2)

	addCard(tabCombat, "ArrayList", "Отображает список всех включённых функций сбоку экрана.", "ArrayList", function(on)
		arrayHolder.Visible = on
	end)

	local arrayRows = {}
	local arrayTimer = 0
	OPUS.tick(function(dt)
		if not isAlive or not arrayHolder.Visible then return end
		arrayTimer += dt
		if arrayTimer < 0.15 then return end
		arrayTimer = 0

		local col = getVisualColor()
		local active = {}
		for k, v in pairs(CFG) do
			if v == true and not OPUS.serviceKeys[k] then
				local w = TextService:GetTextSize(k, 11, Enum.Font.GothamMedium, Vector2.new(300, 20)).X + 14
				table.insert(active, {name = k, width = w})
			end
		end
		table.sort(active, function(a, b) return a.width > b.width end)

		local seen = {}
		for idx, item in ipairs(active) do
			seen[item.name] = true
			local r = arrayRows[item.name]
			if not r then
				local f = Instance.new("Frame", arrayHolder)
				themeBg(f, "bgBottom")
				f.BackgroundTransparency = 0.1
				corner(f, 3)

				local bar = Instance.new("Frame", f)
				bar.AnchorPoint = Vector2.new(1, 0)
				bar.Position = UDim2.fromScale(1, 0)
				bar.Size = UDim2.new(0, 2, 1, 0)
				bar.BorderSizePixel = 0

				local lbl = Instance.new("TextLabel", f)
				lbl.Position = UDim2.fromOffset(5, 0)
				lbl.Size = UDim2.new(1, -10, 1, 0)
				lbl.BackgroundTransparency = 1
				lbl.Font = Enum.Font.GothamMedium
				lbl.TextSize = 11
				lbl.TextXAlignment = Enum.TextXAlignment.Right
				themeText(lbl, "text")
				lbl.Text = item.name

				r = {frame = f, bar = bar, lbl = lbl}
				arrayRows[item.name] = r
			end
			r.frame.LayoutOrder = idx
			r.frame.Size = UDim2.fromOffset(item.width, 18)
			r.bar.BackgroundColor3 = CFG.RainbowMode and getVisualColor(idx * 0.06) or col
		end

		for k, r in pairs(arrayRows) do
			if not seen[k] then
				r.frame:Destroy()
				arrayRows[k] = nil
			end
		end
	end)

	-- Синхронизация тумблера «Фурри» при ручном выборе другой темы (микс без рассинхрона)
	OPUS.tick(function()
		if CFG.FurryTheme and CFG.Theme ~= "Furry" then
			CFG.FurryTheme = false
			refreshAllCards()
			saveConfig()
		end
	end)

	-- 3. ТЕМА «ФУРРИ» (Ч/Б) И PNG-АРТ В МЕНЮ
	local pngArt = Instance.new("ImageLabel", gui)
	pngArt.AnchorPoint = Vector2.new(0, 1)
	pngArt.Position = UDim2.new(0, 14, 1, -14)
	pngArt.Size = UDim2.fromOffset(145, 145)
	pngArt.BackgroundTransparency = 1
	pngArt.ScaleType = Enum.ScaleType.Fit
	pngArt.Image = OPUS.resolveAsset(CFG.PngArtId) or "rbxassetid://6882765159"
	pngArt.Visible = CFG.PngArt

	addCard(tabThemes, "PNG Арт", "Отображает кастомный PNG-арт на экране и в меню.", "PngArt", function(on)
		pngArt.Visible = on
	end)

	-- Путь/ID PNG-арта: ввод сохраняется в конфиг и применяется сразу
	tabThemes.count += 1
	local pngIdCard = Instance.new("Frame", tabThemes.page)
	pngIdCard.LayoutOrder = tabThemes.count
	themeBg(pngIdCard, "card")
	pngIdCard.BackgroundTransparency = 0
	corner(pngIdCard, 10)
	stroke(pngIdCard, THEME.stroke, 0.35, 1)

	local pngIdTitle = Instance.new("TextLabel", pngIdCard)
	pngIdTitle.Position = UDim2.fromOffset(16, 14)
	pngIdTitle.Size = UDim2.new(1, -32, 0, 16)
	pngIdTitle.BackgroundTransparency = 1
	pngIdTitle.Font = Enum.Font.GothamMedium
	pngIdTitle.TextSize = 13
	pngIdTitle.TextXAlignment = Enum.TextXAlignment.Left
	themeText(pngIdTitle, "text")
	pngIdTitle.Text = "Путь PNG-арта"

	local pngIdInput = Instance.new("TextBox", pngIdCard)
	pngIdInput.Position = UDim2.fromOffset(16, 38)
	pngIdInput.Size = UDim2.new(1, -32, 0, 24)
	themeBg(pngIdInput, "bgBottom")
	pngIdInput.Font = Enum.Font.Gotham
	pngIdInput.TextSize = 11
	themeText(pngIdInput, "accent")
	pngIdInput.PlaceholderText = "Цифры ID, rbxassetid:// или путь к файлу"
	pngIdInput.PlaceholderColor3 = THEME.sub
	pngIdInput.ClearTextOnFocus = false
	pngIdInput.Text = CFG.PngArtId or ""
	corner(pngIdInput, 3)
	stroke(pngIdInput, THEME.stroke, 0.3, 1)

	bind(pngIdInput.FocusLost, function()
		local raw = pngIdInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if raw == "" then return end
		local asset = OPUS.resolveAsset(raw)
		if not asset then
			showToast("PNG-арт: файл не читается", false)
			return
		end
		pngIdInput.Text = raw
		CFG.PngArtId = raw
		pngArt.Image = asset
		-- Путь вводят при выключенном модуле — включаем его сразу.
		if not CFG.PngArt then
			local toggle = _G.OpusCardToggles and _G.OpusCardToggles["PngArt"]
			if toggle then toggle() end
		end
		saveConfig()
		showToast("PNG-арт обновлён", true)
	end)

	-- Пресет добавлен в COLOR_THEMES: applyColorTheme перекрашивает ВСЕ существующие
	-- элементы по старым цветам, поэтому переключение Фурри <-> любая тема не оставляет артефактов.
	local furryPreset = nil
	for _, preset in ipairs(COLOR_THEMES) do
		if preset.name == "Furry" then
			furryPreset = preset
			break
		end
	end

	CFG.FurryTheme = CFG.FurryTheme or false
	addCard(tabThemes, "Тема «Фурри»", "Чёрно-белая контрастная тема (можно миксовать с другими).", "FurryTheme", function(on)
		if not furryPreset then return end
		if on then
			CFG.FurryPrevTheme = CFG.Theme or "Steel Blue"
			MAIN_COLOR = furryPreset.main
			SECOND_COLOR = furryPreset.second
			applyColorTheme(furryPreset)
		else
			local back = CFG.FurryPrevTheme or "Steel Blue"
			for _, preset in ipairs(COLOR_THEMES) do
				if preset.name == back and preset.name ~= "Furry" then
					applyColorTheme(preset, true)
					break
				end
			end
			refreshAllCards()
		end
	end)
end
OpusPart1Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 2: BACK (ТЬМА/СВЕТ/ДЕМОН), HAT (КОРОНА/РОГА), STAND, ЗАЯЦ, СКИН-ЧЕЙНДЖЕР И БУЛЬБА
-- ==========================================
local function OpusPart2Build()
	CFG.Wings = CFG.Wings or false
	CFG.WingType = CFG.WingType or "Ангел"
	CFG.Headgear = CFG.Headgear or false
	CFG.HeadType = CFG.HeadType or "Нимб"
	CFG.Pets = CFG.Pets or false
	CFG.PetType = CFG.PetType or "Смайлик"
	CFG.Stand = CFG.Stand or false
	CFG.HeadlessKorblox = CFG.HeadlessKorblox or false
	CFG.CustomModel = CFG.CustomModel or false

	local p2CharFolder = nil
	local p2WingMotors = {}
	local savedLimbState = {}

	local function makePart(parent, size, mat, col, trans, shape)
		local p = Instance.new("Part")
		if shape then p.Shape = shape end
		p.Size = size
		p.Material = mat or Enum.Material.Neon
		p.Color = col or MAIN_COLOR
		p.Transparency = trans or 0
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		p.Parent = parent
		return p
	end

	-- c1 нужен, чтобы запечь поворот цилиндрических конечностей в сварку:
	-- анимация меняет только C0.
	local function weldTo(part0, part1, c0, c1)
		local w = Instance.new("Weld")
		w.Part0 = part0
		w.Part1 = part1
		w.C0 = c0 or CFrame.new()
		w.C1 = c1 or CFrame.new()
		w.Parent = part1
		return w
	end

	-- Деревянная модель: бревно с лицом, тонкие конечности и бита.
	-- Удар (ЛКМ / E / F) отбрасывает цель, пока CFG.BatHit включён.
	local batParts = {}
	local batRig = {}

	local function buildBat(hrp, folder)
		table.clear(batParts)
		table.clear(batRig)
		batRig.walkPhase = 0
		batRig.swingAt = -10
		batRig.lastSwingAt = -10
		batRig.impact = false
		batRig.stabilizeUntil = 0

		local rotZ90 = CFrame.Angles(0, 0, math.rad(90))
		local logCol = Color3.fromRGB(158, 92, 48)
		local topCol = Color3.fromRGB(224, 174, 108)
		local limbCol = Color3.fromRGB(142, 80, 40)
		local skinCol = Color3.fromRGB(212, 162, 108)
		local shoeCol = Color3.fromRGB(182, 106, 54)
		local batCol = Color3.fromRGB(232, 186, 120)
		local gripCol = Color3.fromRGB(36, 30, 28)
		local darkCol = Color3.fromRGB(20, 20, 24)

		-- Прозрачный корень держит всё тело; на время удара сварка снимается.
		local visualRoot = makePart(folder, Vector3.new(0.5, 0.5, 0.5), Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), 1)
		visualRoot.Name = "BatRoot"
		visualRoot.CFrame = hrp.CFrame
		batRig.visualRoot = visualRoot
		batRig.visualWeld = weldTo(hrp, visualRoot, CFrame.new())

		local camAnchor = makePart(folder, Vector3.new(0.2, 0.2, 0.2), Enum.Material.SmoothPlastic, Color3.new(1, 1, 1), 1)
		camAnchor.Name = "BatCam"
		weldTo(visualRoot, camAnchor, CFrame.new(0, 1.5, 0))
		batRig.camAnchor = camAnchor

		-- Корпус-бревно: Cylinder вытянут вдоль X, поворот ставит его вертикально.
		local body = makePart(folder, Vector3.new(3.0, 1.65, 1.65), Enum.Material.WoodPlanks, logCol, 0, Enum.PartType.Cylinder)
		body.Name = "BatBody"
		weldTo(visualRoot, body, CFrame.new(0, 0.2, 0) * rotZ90)

		-- Светлый срез сверху.
		local topCap = makePart(folder, Vector3.new(0.08, 1.66, 1.66), Enum.Material.Wood, topCol, 0, Enum.PartType.Cylinder)
		topCap.Name = "BatCap"
		weldTo(body, topCap, CFrame.new(1.5, 0, 0))

		-- Лицо: глаза, зрачки, блики, брови, нос и рот.
		for _, side in ipairs({-1, 1}) do
			local eye = makePart(folder, Vector3.new(0.46, 0.50, 0.24), Enum.Material.SmoothPlastic, Color3.fromRGB(252, 252, 252), 0, Enum.PartType.Ball)
			eye.Name = "BatEye"
			weldTo(visualRoot, eye, CFrame.new(side * 0.28, 1.02, -0.78))

			local pupil = makePart(folder, Vector3.new(0.24, 0.26, 0.16), Enum.Material.SmoothPlastic, darkCol, 0, Enum.PartType.Ball)
			weldTo(visualRoot, pupil, CFrame.new(side * 0.26, 1.00, -0.88))

			local glint = makePart(folder, Vector3.new(0.08, 0.08, 0.06), Enum.Material.Neon, Color3.new(1, 1, 1), 0, Enum.PartType.Ball)
			weldTo(visualRoot, glint, CFrame.new(side * 0.26 + 0.05, 1.06, -0.94))

			local brow = makePart(folder, Vector3.new(0.44, 0.08, 0.12), Enum.Material.SmoothPlastic, darkCol, 0)
			weldTo(visualRoot, brow, CFrame.new(side * 0.29, 1.32, -0.82) * CFrame.Angles(0, 0, side * math.rad(-10)))
		end

		local nose = makePart(folder, Vector3.new(0.24, 0.34, 0.30), Enum.Material.SmoothPlastic, skinCol, 0, Enum.PartType.Ball)
		weldTo(visualRoot, nose, CFrame.new(0, 0.76, -0.88))

		local mouthMid = makePart(folder, Vector3.new(0.42, 0.07, 0.10), Enum.Material.SmoothPlastic, darkCol, 0)
		weldTo(visualRoot, mouthMid, CFrame.new(0, 0.44, -0.83))
		for _, side in ipairs({-1, 1}) do
			local corner = makePart(folder, Vector3.new(0.22, 0.07, 0.10), Enum.Material.SmoothPlastic, darkCol, 0)
			weldTo(visualRoot, corner, CFrame.new(side * 0.27, 0.49, -0.80) * CFrame.Angles(0, side * math.rad(-18), side * math.rad(26)))
		end

		-- Круглые ноги с ботинками: C1 запекает поворот цилиндра, чтобы
		-- анимация меняла только C0.
		local legC1 = (CFrame.new(0, -0.675, 0) * rotZ90):Inverse()
		local legL = makePart(folder, Vector3.new(1.35, 0.24, 0.24), Enum.Material.Wood, limbCol, 0, Enum.PartType.Cylinder)
		local legR = makePart(folder, Vector3.new(1.35, 0.24, 0.24), Enum.Material.Wood, limbCol, 0, Enum.PartType.Cylinder)
		legL.Name, legR.Name = "BatLegL", "BatLegR"
		batRig.legL = weldTo(visualRoot, legL, CFrame.new(-0.38, -1.30, 0), legC1)
		batRig.legR = weldTo(visualRoot, legR, CFrame.new(0.38, -1.30, 0), legC1)

		for _, leg in ipairs({legL, legR}) do
			local shoe = makePart(folder, Vector3.new(0.32, 0.38, 0.62), Enum.Material.SmoothPlastic, shoeCol, 0, Enum.PartType.Ball)
			weldTo(leg, shoe, CFrame.new(-0.70, 0, -0.14))
		end

		-- Круглые руки и кулаки.
		local armC1 = (CFrame.new(0, -0.60, 0) * rotZ90):Inverse()
		local armL = makePart(folder, Vector3.new(1.20, 0.20, 0.20), Enum.Material.Wood, limbCol, 0, Enum.PartType.Cylinder)
		local armR = makePart(folder, Vector3.new(1.20, 0.20, 0.20), Enum.Material.Wood, limbCol, 0, Enum.PartType.Cylinder)
		armL.Name, armR.Name = "BatArmL", "BatArmR"
		batRig.armL = weldTo(visualRoot, armL, CFrame.new(-0.92, 0.35, 0) * CFrame.Angles(math.rad(8), 0, math.rad(-14)), armC1)
		batRig.armR = weldTo(visualRoot, armR, CFrame.new(0.92, 0.35, 0) * CFrame.Angles(math.rad(26), 0, math.rad(14)), armC1)

		local handL = makePart(folder, Vector3.new(0.30, 0.30, 0.30), Enum.Material.SmoothPlastic, skinCol, 0, Enum.PartType.Ball)
		local handR = makePart(folder, Vector3.new(0.30, 0.30, 0.30), Enum.Material.SmoothPlastic, skinCol, 0, Enum.PartType.Ball)
		weldTo(armL, handL, CFrame.new(-0.62, 0, 0) * CFrame.Angles(0, 0, math.rad(-90)))
		weldTo(armR, handR, CFrame.new(-0.62, 0, 0) * CFrame.Angles(0, 0, math.rad(-90)))

		-- Деревянная бита в правой руке: рукоять, обхват, комель, ствол, наконечник.
		local batHandle = makePart(folder, Vector3.new(0.85, 0.16, 0.16), Enum.Material.Wood, batCol, 0, Enum.PartType.Cylinder)
		batHandle.Name = "BatWeapon"
		local batGrip = makePart(folder, Vector3.new(0.34, 0.18, 0.18), Enum.Material.SmoothPlastic, gripCol, 0, Enum.PartType.Cylinder)
		local batMid = makePart(folder, Vector3.new(0.45, 0.24, 0.24), Enum.Material.Wood, batCol, 0, Enum.PartType.Cylinder)
		local batBarrel = makePart(folder, Vector3.new(0.95, 0.33, 0.33), Enum.Material.Wood, batCol, 0, Enum.PartType.Cylinder)
		local batTip = makePart(folder, Vector3.new(0.33, 0.33, 0.33), Enum.Material.Wood, batCol, 0, Enum.PartType.Ball)
		local batKnob = makePart(folder, Vector3.new(0.12, 0.23, 0.23), Enum.Material.Wood, topCol, 0, Enum.PartType.Cylinder)

		local batBaseC0 = CFrame.Angles(math.rad(40), 0, 0) * CFrame.Angles(0, math.rad(90), 0)
		batRig.bat = weldTo(handR, batHandle, batBaseC0, CFrame.new(-0.22, 0, 0))
		weldTo(batHandle, batGrip, CFrame.new(-0.18, 0, 0))
		weldTo(batHandle, batMid, CFrame.new(0.60, 0, 0))
		weldTo(batHandle, batBarrel, CFrame.new(1.22, 0, 0))
		weldTo(batHandle, batTip, CFrame.new(1.69, 0, 0))
		weldTo(batHandle, batKnob, CFrame.new(-0.46, 0, 0))

		-- Группа для флинга: тело, крышка, руки и бита.
		batParts[1] = {body, topCap, armL, armR, batHandle, batBarrel}
	end

	-- Кривая замаха: замах 0.14, удар до 0.46, возврат до конца длительности.
	local function calcSwingAngles(elapsed)
		if elapsed < 0 or elapsed >= 0.28 then
			return 0, 0
		end
		local t = elapsed / 0.28
		if t < 0.14 then
			local a = t / 0.14
			local ease = 1 - (1 - a) * (1 - a)
			return math.rad(88) * ease, math.rad(20) * ease
		elseif t < 0.46 then
			local a = (t - 0.14) / 0.32
			local ease = a * a * (3 - 2 * a)
			return math.rad(88) + (math.rad(6) - math.rad(88)) * ease,
				math.rad(20) + (math.rad(-38) - math.rad(20)) * ease
		else
			local a = (t - 0.46) / 0.54
			local ease = 1 - (1 - a) * (1 - a)
			return math.rad(6) * (1 - ease), math.rad(-38) * (1 - ease)
		end
	end

	-- Анимация: шаг ногами и руками при ходе, замах битой, поджатие руки у стены.
	local function tickBat(dt, hum)
		local r = batRig
		if not r.visualRoot or not r.visualRoot.Parent or not r.legL or not r.armR or not r.bat then
			return
		end
		local moving = hum and hum.MoveDirection.Magnitude > 0.1
		r.walkPhase += dt * (moving and 11 or 2)

		local walk = moving and math.sin(r.walkPhase) or math.sin(r.walkPhase) * 0.05
		local stepAmp = moving and math.rad(42) or math.rad(2)
		local liftL = moving and math.max(0, math.sin(r.walkPhase)) * 0.16 or 0
		local liftR = moving and math.max(0, -math.sin(r.walkPhase)) * 0.16 or 0

		r.legL.C0 = CFrame.new(-0.38, -1.30 + liftL, 0) * CFrame.Angles(walk * stepAmp, 0, 0)
		r.legR.C0 = CFrame.new(0.38, -1.30 + liftR, 0) * CFrame.Angles(-walk * stepAmp, 0, 0)
		r.armL.C0 = CFrame.new(-0.92, 0.35, 0) * CFrame.Angles(math.rad(8) - walk * stepAmp * 0.7, 0, math.rad(-14))

		local swingArm, swingWrist = calcSwingAngles(os.clock() - r.swingAt)
		local pullBack, wallLift = 0, 0

		local char = player.Character
		if char then
			local rp = RaycastParams.new()
			rp.FilterDescendantsInstances = {char}
			rp.FilterType = Enum.RaycastFilterType.Exclude
			local shoulder = r.visualRoot.CFrame:PointToWorldSpace(Vector3.new(0.92, 0.35, 0))
			local wallHit = workspace:Raycast(shoulder, r.visualRoot.CFrame.LookVector * 3.1, rp)
			if wallHit and wallHit.Instance.CanCollide then
				local squeeze = math.clamp(3.1 - wallHit.Distance, 0, 2.2)
				pullBack = squeeze * 0.30
				wallLift = math.rad(squeeze * 20)
			end
		end

		local armPitch = math.rad(26) + walk * stepAmp * 0.45 + swingArm + wallLift
		r.armR.C0 = CFrame.new(0.92, 0.35, pullBack) * CFrame.Angles(armPitch, 0, math.rad(14))
		r.bat.C0 = CFrame.Angles(math.rad(40) + swingWrist + wallLift * 0.5, 0, 0) * CFrame.Angles(0, math.rad(90), 0)
	end

	-- Лучшая цель перед персонажом в радиусе удара, если между нами нет стены.
	local function findBestTarget(char, hrp)
		local hitCenter = hrp.Position + hrp.CFrame.LookVector * 3.5
		local bestModel, bestRoot, bestDist = nil, nil, 11
		local checked = {}

		local function consider(model)
			if not model or model == char or checked[model] then return end
			checked[model] = true
			if IGNORE and IGNORE.check and IGNORE.check(model) then return end
			local tHum = model:FindFirstChildOfClass("Humanoid")
			if not tHum or tHum.Health <= 0 then return end
			local tRoot = model:FindFirstChild("HumanoidRootPart")
				or model.PrimaryPart
				or model:FindFirstChildWhichIsA("BasePart")
			if not tRoot or tRoot.Anchored then return end
			local dist = (tRoot.Position - hitCenter).Magnitude
			if dist <= bestDist then
				local rp = RaycastParams.new()
				rp.FilterDescendantsInstances = {char, model}
				rp.FilterType = Enum.RaycastFilterType.Exclude
				local wall = workspace:Raycast(hrp.Position, tRoot.Position - hrp.Position, rp)
				if not wall or not wall.Instance.CanCollide then
					bestDist = dist
					bestModel = model
					bestRoot = tRoot
				end
			end
		end

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				consider(plr.Character)
			end
		end

		local op = OverlapParams.new()
		op.FilterDescendantsInstances = {char}
		op.FilterType = Enum.RaycastFilterType.Exclude
		for _, part in ipairs(workspace:GetPartBoundsInRadius(hitCenter, 11, op)) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model then consider(model) end
		end

		return bestModel, bestRoot
	end

	-- Отброс цели: прямой импульс, затем рывок нашего тела вслед за целью.
	local function executeKnockback(char, hrp, hum, tRoot)
		local r = batRig
		if r.impact or not r.visualRoot or not r.visualWeld then return end
		local voidLimit = workspace.FallenPartsDestroyHeight + 25
		if tRoot.Position.Y < voidLimit then return end

		r.impact = true
		_G.OpusImpactLock = true

		local function zeroVel()
			for _, obj in ipairs(char:GetDescendants()) do
				if obj:IsA("BasePart") then
					obj.AssemblyLinearVelocity = Vector3.zero
					obj.AssemblyAngularVelocity = Vector3.zero
				end
			end
		end

		local flat = Vector3.new(tRoot.Position.X - hrp.Position.X, 0, tRoot.Position.Z - hrp.Position.Z)
		local fallback = Vector3.new(hrp.CFrame.LookVector.X, 0, hrp.CFrame.LookVector.Z)
		local pushDir = flat.Magnitude > 0.1 and flat.Unit or (fallback.Magnitude > 0.1 and fallback.Unit or Vector3.new(0, 0, -1))

		-- Прямой импульс (для NPC и локальных объектов)
		local directVel = pushDir * 78 + Vector3.new(0, 42, 0)
		tRoot.AssemblyLinearVelocity = directVel
		tRoot.AssemblyAngularVelocity = Vector3.new(10, 16, 10)
		pcall(function()
			tRoot:ApplyImpulse(directVel * tRoot.AssemblyMass)
		end)

		local cam = workspace.CurrentCamera
		local savedCF = hrp.CFrame
		local savedCollide = hrp.CanCollide
		local savedAutoRotate = hum.AutoRotate

		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		end)
		hum.AutoRotate = false

		-- Держим модель и камеру на месте на время удара.
		r.visualRoot.CFrame = savedCF
		r.visualRoot.Anchored = true
		r.visualWeld.Enabled = false
		if cam then
			cam.CameraSubject = r.camAnchor or r.visualRoot
		end

		hrp.CanCollide = true

		local startTime = os.clock()
		while isAlive and (os.clock() - startTime) < 0.09 do
			if not hrp.Parent or not tRoot.Parent or tRoot.Position.Y < voidLimit then
				break
			end
			local predicted = tRoot.Position + tRoot.AssemblyLinearVelocity * 0.04
			local hitPos = predicted - pushDir * 0.45
			hrp.CFrame = CFrame.lookAt(hitPos, hitPos + pushDir)
			hrp.AssemblyLinearVelocity = pushDir * 420 + Vector3.new(0, 165, 0)
			hrp.AssemblyAngularVelocity = Vector3.new(70, 140, 70)
			RunService.Heartbeat:Wait()
		end

		-- Гашение собственной инерции, чтобы не отбрасывало самого игрока.
		if hrp.Parent then
			hrp.Anchored = true
			hrp.CanCollide = savedCollide
			zeroVel()
			hrp.CFrame = savedCF
			RunService.Heartbeat:Wait()
			zeroVel()
			hrp.CFrame = savedCF
			hrp.Anchored = false
		end

		if r.visualRoot and r.visualRoot.Parent and r.visualWeld then
			r.visualWeld.Enabled = true
			r.visualRoot.Anchored = false
		end
		if hum and hum.Parent then
			hum.PlatformStand = false
			hum.AutoRotate = savedAutoRotate
			hum:ChangeState(Enum.HumanoidStateType.Running)
			if cam then
				cam.CameraSubject = hum
			end
		end

		r.stabilizeUntil = os.clock() + 0.18
		r.impact = false
		_G.OpusImpactLock = false
	end

	-- Удар: ЛКМ / E / F. Гейты: кастомная модель активна и удар разрешён.
	local function triggerSwing()
		if not (CFG.BatHit and CFG.CustomModel and CFG.ModelType == "Бревно") then return end
		local r = batRig
		if r.impact or not r.visualRoot or not r.visualRoot.Parent then return end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum or hum.Health <= 0 then return end

		local now = os.clock()
		if now - (r.lastSwingAt or -10) < 0.40 then return end
		r.lastSwingAt = now
		r.swingAt = now

		-- Мгновенный удар без задержки.
		local targetModel, tRoot = findBestTarget(char, hrp)
		if targetModel and tRoot then
			spawnThread(function()
				executeKnockback(char, hrp, hum, tRoot)
			end)
		end
	end

	bind(UIS.InputBegan, function(input, gpe)
		if gpe or UIS:GetFocusedTextBox() then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.KeyCode == Enum.KeyCode.E
			or input.KeyCode == Enum.KeyCode.F then
			triggerSwing()
		end
	end)

	-- На время удара гасим коллизию тела; сразу после — короткая стабилизация.
	bind(RunService.Stepped, function()
		local r = batRig
		if not r.impact and os.clock() >= (r.stabilizeUntil or 0) then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not char or not hrp then return end
		if r.impact then
			for _, obj in ipairs(char:GetChildren()) do
				if obj:IsA("BasePart") and obj ~= hrp then
					obj.CanCollide = false
				end
			end
		else
			hrp.AssemblyAngularVelocity = Vector3.zero
			local vel = hrp.AssemblyLinearVelocity
			if vel.Magnitude > 65 then
				hrp.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end)

	-- Флинг: тело и бита отбрасывают других игроков.
	local flingBusy = false
	local function attachBatFling(char, hrp)
		if not CFG.BatFling then return end
		local function flingTarget(root)
			if flingBusy then return end
			flingBusy = true
			spawnThread(function()
				local target = root.Parent
				local hum = target and target:FindFirstChildOfClass("Humanoid")
				if not hum or hum.Health <= 0 then
					flingBusy = false
					return
				end

				local push = root.Position - hrp.Position
				if push.Magnitude <= 0.1 then push = Vector3.new(0, 0, -1) else push = push.Unit end
				batRig.swingAt = os.clock()
				batRig.lastSwingAt = batRig.swingAt
				for _ = 1, 10 do
					if not root.Parent or not hum.Parent or hum.Health <= 0 then break end
					root.AssemblyAngularVelocity = Vector3.new(28, 28, 28)
					root.AssemblyLinearVelocity = Vector3.new(push.X * 175, 140, push.Z * 175)
					task.wait(0.05)
				end
				task.wait(0.2)
				flingBusy = false
			end)
		end

		local function hook(part)
			if not part then return end
			part.CanTouch = true
			part.Touched:Connect(function(hit)
				if flingBusy or not CFG.BatFling then return end
				local other = hit and hit:FindFirstAncestorOfClass("Model")
				if not other or other == char then return end
				local otherHum = other:FindFirstChildOfClass("Humanoid")
				local otherRoot = other:FindFirstChild("HumanoidRootPart")
				if otherHum and otherHum.Health > 0 and otherRoot then
					flingTarget(otherRoot)
				end
			end)
		end

		for _, group in ipairs(batParts) do
			for _, p in ipairs(group) do hook(p) end
		end
	end

	-- 1. СБОРКА BACK (ТЬМА, СВЕТ, ДЕМОН), HAT (КОРОНА, РОГА), HEADLESS/KORBLOX И «Я БУЛЬБА»
	local function rebuildPart2Char()
		if not isAlive then return end
		local char = player.Character
		if not char then return end
		local head = char:FindFirstChild("Head")
		local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not head or not torso or not hrp then return end

		if p2CharFolder and p2CharFolder.Parent then p2CharFolder:Destroy() end
		table.clear(p2WingMotors)

		-- Восстанавливаем конечности после Headless/Korblox/кастомной модели
		for obj, st in pairs(savedLimbState) do
			if obj and obj.Parent then
				obj.Transparency = st
			end
		end
		table.clear(savedLimbState)

		p2CharFolder = Instance.new("Folder", char)
		p2CharFolder.Name = "OpusPart2CharFX"

		local col = getVisualColor()

		-- А) Крылья Тьмы (Черно-неоновые лезвия)
		if CFG.Wings and CFG.WingType == "Тьма" then
			for _, side in ipairs({-1, 1}) do
				for i = 1, 7 do
					local blade = makePart(p2CharFolder, Vector3.new(0.1, 0.38, 3.0 - i * 0.32), Enum.Material.Neon, Color3.fromRGB(18, 12, 25), 0.1)
					local edge = makePart(p2CharFolder, Vector3.new(0.12, 0.08, 3.0 - i * 0.32), Enum.Material.Neon, col, 0)
					edge.Name = "ThemeColored"
					weldTo(blade, edge, CFrame.new(0, 0.18, 0))

					local baseC0 = CFrame.new(side * (0.4 + i * 0.34), 0.85 - i * 0.22, 0.65)
						* CFrame.Angles(0, side * math.rad(68), side * math.rad(22 - i * 8))
					local w = weldTo(torso, blade, baseC0)
					table.insert(p2WingMotors, {weld = w, base = baseC0, side = side, idx = i})
				end
			end
		end

		-- Б) Переработанные Крылья Света (Сияющие золотисто-белые лучи)
		if CFG.Wings and CFG.WingType == "Свет" then
			for _, side in ipairs({-1, 1}) do
				local core = makePart(p2CharFolder, Vector3.new(0.35, 0.35, 0.35), Enum.Material.Neon, Color3.fromRGB(255, 250, 220), 0.1, Enum.PartType.Ball)
				weldTo(torso, core, CFrame.new(side * 0.75, 0.4, 0.6))
				for i = 1, 8 do
					local ray = makePart(p2CharFolder, Vector3.new(0.06, 0.22, 3.3 - i * 0.3), Enum.Material.Neon, Color3.fromRGB(255, 245, 200), 0.05)
					local baseC0 = CFrame.new(side * (0.5 + i * 0.3), 1.0 - i * 0.2, 0.6)
						* CFrame.Angles(0, side * math.rad(72), side * math.rad(28 - i * 7))
					local w = weldTo(torso, ray, baseC0)
					table.insert(p2WingMotors, {weld = w, base = baseC0, side = side, idx = i})
				end
			end
		end

		-- В) Крылья Демона (Перепончатые с костями)
		if CFG.Wings and CFG.WingType == "Демон" then
			for _, side in ipairs({-1, 1}) do
				for i = 1, 5 do
					local bone = makePart(p2CharFolder, Vector3.new(0.12, 0.12, 2.6 - i * 0.3), Enum.Material.Neon, col, 0)
					bone.Name = "ThemeColored"
					local web = makePart(p2CharFolder, Vector3.new(0.04, 0.55, 2.4 - i * 0.3), Enum.Material.SmoothPlastic, Color3.fromRGB(30, 10, 15), 0.35)
					weldTo(bone, web, CFrame.new(0, -0.28, 0))

					local baseC0 = CFrame.new(side * (0.45 + i * 0.35), 0.75 - i * 0.24, 0.65)
						* CFrame.Angles(0, side * math.rad(62), side * math.rad(-10 - i * 9))
					local w = weldTo(torso, bone, baseC0)
					table.insert(p2WingMotors, {weld = w, base = baseC0, side = side, idx = i})
				end
			end
		end

		-- Г) Hat: Корона
		if CFG.Headgear and CFG.HeadType == "Корона" then
			local ring = makePart(p2CharFolder, Vector3.new(0.18, 1.5, 1.5), Enum.Material.Neon, col, 0.05, Enum.PartType.Cylinder)
			ring.Name = "ThemeColored"
			weldTo(head, ring, CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)))
			for i = 1, 6 do
				local ang = (i / 6) * math.pi * 2
				local spike = makePart(p2CharFolder, Vector3.new(0.14, 0.45, 0.14), Enum.Material.Neon, col, 0)
				spike.Name = "ThemeColored"
				weldTo(head, spike, CFrame.new(math.cos(ang) * 0.68, 1.12, math.sin(ang) * 0.68) * CFrame.Angles(0, -ang, 0))
			end
		end

		-- Д) Hat: Рога
		if CFG.Headgear and CFG.HeadType == "Рога" then
			for _, side in ipairs({-1, 1}) do
				for seg = 1, 5 do
					local t = seg / 5
					local s = 0.26 * (1 - t * 0.65)
					local hornPart = makePart(p2CharFolder, Vector3.new(s, 0.32, s), Enum.Material.Neon, col, 0)
					hornPart.Name = "ThemeColored"
					local cf = CFrame.new(side * (0.45 + t * 0.55), 0.55 + t * 0.95, -0.05 - t * 0.25)
						* CFrame.Angles(math.rad(-15 * t), 0, side * math.rad(-28 * t))
					weldTo(head, hornPart, cf)
				end
			end
		end

		-- Е) Скин-чейнджер: Headless + Korblox
		if CFG.HeadlessKorblox then
			savedLimbState[head] = head.Transparency
			head.Transparency = 1
			local face = head:FindFirstChildOfClass("Decal")
			if face then
				savedLimbState[face] = face.Transparency
				face.Transparency = 1
			end

			for _, limbName in ipairs({"RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg"}) do
				local limb = char:FindFirstChild(limbName)
				if limb and limb:IsA("BasePart") then
					savedLimbState[limb] = limb.Transparency
					limb.Transparency = 1
				end
			end

			local rLeg = char:FindFirstChild("RightUpperLeg") or char:FindFirstChild("Right Leg")
			if rLeg then
				local peg = makePart(p2CharFolder, Vector3.new(0.35, 1.4, 0.35), Enum.Material.Neon, Color3.fromRGB(25, 30, 45), 0)
				weldTo(rLeg, peg, CFrame.new(0, 0.1, 0))
			end
		end

		-- Ж) Custom Model (Картофель или Бревно)
		if CFG.CustomModel then
			for _, d in ipairs(char:GetDescendants()) do
				if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and not d:IsDescendantOf(p2CharFolder)) or d:IsA("Decal") then
					if savedLimbState[d] == nil then savedLimbState[d] = d.Transparency end
					d.Transparency = 1
				end
			end

			if CFG.ModelType == "Бревно" then
				buildBat(hrp, p2CharFolder)
				attachBatFling(char, hrp)
			else
				local modelBody = makePart(p2CharFolder, Vector3.new(3.2, 4.2, 2.8), Enum.Material.SmoothPlastic, Color3.fromRGB(198, 152, 92), 0, Enum.PartType.Ball)
				weldTo(hrp, modelBody, CFrame.new(0, 0, 0))

				local eyeL = makePart(p2CharFolder, Vector3.new(0.35, 0.35, 0.15), Enum.Material.Neon, Color3.new(0, 0, 0), 0, Enum.PartType.Ball)
				local eyeR = makePart(p2CharFolder, Vector3.new(0.35, 0.35, 0.15), Enum.Material.Neon, Color3.new(0, 0, 0), 0, Enum.PartType.Ball)
				weldTo(hrp, eyeL, CFrame.new(-0.55, 0.6, -1.35))
				weldTo(hrp, eyeR, CFrame.new(0.55, 0.6, -1.35))
			end
		end
	end

	-- 2. ВИРТУАЛЬНЫЙ STAND ЗА СПИНОЙ И МИНИМИЗИРОВАННЫЙ ЗАЯЦ
	local standFolder = Instance.new("Folder", vFolder)
	standFolder.Name = "OpusStand"

	local standParts = {}
	local function buildStand()
		standFolder:ClearAllChildren()
		table.clear(standParts)
		if not CFG.Stand then return end

		local offsets = {
			Head = {size = Vector3.new(1.15, 1.15, 1.15), cf = CFrame.new(0, 1.5, 0), shape = Enum.PartType.Ball},
			Torso = {size = Vector3.new(1.9, 1.9, 0.95), cf = CFrame.new(0, 0, 0)},
			LArm = {size = Vector3.new(0.85, 1.85, 0.85), cf = CFrame.new(-1.45, 0.1, -0.2) * CFrame.Angles(math.rad(25), 0, math.rad(-10))},
			RArm = {size = Vector3.new(0.85, 1.85, 0.85), cf = CFrame.new(1.45, 0.1, -0.2) * CFrame.Angles(math.rad(25), 0, math.rad(10))},
			LLeg = {size = Vector3.new(0.85, 1.85, 0.85), cf = CFrame.new(-0.5, -1.8, 0.15) * CFrame.Angles(math.rad(-12), 0, 0)},
			RLeg = {size = Vector3.new(0.85, 1.85, 0.85), cf = CFrame.new(0.5, -1.8, 0.15) * CFrame.Angles(math.rad(-12), 0, 0)},
		}

		for _, spec in pairs(offsets) do
			local p = Instance.new("Part", standFolder)
			if spec.shape then p.Shape = spec.shape end
			p.Size = spec.size
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.Material = Enum.Material.ForceField
			p.Transparency = 0.25
			table.insert(standParts, {part = p, offset = spec.cf})
		end
	end

	-- Минимизированный Заяц (Custom Pet)
	local bunnyFolder = Instance.new("Folder", vFolder)
	bunnyFolder.Name = "OpusBunnyPet"
	local bunnyParts = {
		body = Instance.new("Part", bunnyFolder),
		head = Instance.new("Part", bunnyFolder),
		earL = Instance.new("Part", bunnyFolder),
		earR = Instance.new("Part", bunnyFolder),
		tail = Instance.new("Part", bunnyFolder),
	}
	local bunnyOffsets = {
		body = {size = Vector3.new(0.95, 0.8, 1.15), cf = CFrame.new(0, 0, 0), shape = Enum.PartType.Ball},
		head = {size = Vector3.new(0.7, 0.7, 0.7), cf = CFrame.new(0, 0.45, -0.45), shape = Enum.PartType.Ball},
		earL = {size = Vector3.new(0.16, 0.75, 0.22), cf = CFrame.new(-0.2, 0.95, -0.4) * CFrame.Angles(math.rad(-10), 0, math.rad(8))},
		earR = {size = Vector3.new(0.16, 0.75, 0.22), cf = CFrame.new(0.2, 0.95, -0.4) * CFrame.Angles(math.rad(-10), 0, math.rad(-8))},
		tail = {size = Vector3.new(0.32, 0.32, 0.32), cf = CFrame.new(0, 0.1, 0.62), shape = Enum.PartType.Ball},
	}
	for k, p in pairs(bunnyParts) do
		local sp = bunnyOffsets[k]
		if sp.shape then p.Shape = sp.shape end
		p.Size = sp.size
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1
	end

	-- 3. СКИН-ЧЕЙНДЖЕР: КРАЖА СКИНА У ИГРОКОВ НА СЕРВЕРЕ
	local function stealPlayerSkin()
		local char = player.Character
		if not char then return end
		local others = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				table.insert(others, plr)
			end
		end
		if #others == 0 then
			showToast("Нет других игроков на сервере", false)
			return
		end

		local targetPlr = others[math.random(1, #others)]
		local tChar = targetPlr.Character

		for _, ch in ipairs(char:GetChildren()) do
			if ch:IsA("Shirt") or ch:IsA("Pants") or ch:IsA("ShirtGraphic") or ch:IsA("BodyColors") or ch:IsA("CharacterMesh") then
				ch:Destroy()
			end
		end

		for _, ch in ipairs(tChar:GetChildren()) do
			if ch:IsA("Shirt") or ch:IsA("Pants") or ch:IsA("ShirtGraphic") or ch:IsA("BodyColors") or ch:IsA("CharacterMesh") then
				ch:Clone().Parent = char
			end
		end
		showToast("Скопирован скин: " .. targetPlr.DisplayName, true)
	end

	-- Добавление карточек во вкладку «Персонаж»
	addCard(tabChar, "Stand", "Виртуальный персонаж-защитник позади вас.", "Stand", buildStand)
	addCard(tabChar, "Headless + Korblox", "Скрывает голову и заменяет правую ногу на Korblox.", "HeadlessKorblox", rebuildPart2Char)
	addCard(tabChar, "Кастомная модель", "Заменяет модель персонажа на картофель или деревянную фигуру с битой. Модель бьётся — флингует других игроков.", "CustomModel", rebuildPart2Char)

	CFG.StealSkinBtn = false
	addCard(tabChar, "Украсть скин игрока", "Копирует одежду и цвета случайного игрока на сервере.", "StealSkinBtn", function(on)
		if on then
			stealPlayerSkin()
			CFG.StealSkinBtn = false
			refreshAllCards()
		end
	end)

	-- Цикл анимации Стенда, Зайца и Крыльев
	local standCF = CFrame.new()
	local bunnyPos = Vector3.zero
	local bunnyWasVisible = false

	OPUS.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local col = getVisualColor()
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")

		if p2CharFolder and p2CharFolder.Parent then
			for _, obj in ipairs(p2CharFolder:GetChildren()) do
				if obj:IsA("BasePart") and obj.Name == "ThemeColored" then
					obj.Color = col
				end
			end
			for _, m in ipairs(p2WingMotors) do
				if m.weld and m.weld.Parent then
					local flap = math.sin(now * 3.6 + m.idx * 0.35) * math.rad(15)
					m.weld.C0 = m.base * CFrame.Angles(0, m.side * flap, 0)
				end
			end

			-- Анимация деревянной модели: ноги, руки и бита.
			if CFG.CustomModel and CFG.ModelType == "Бревно" then
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				tickBat(dt, hum)
			end
		end

		-- Анимация Stand за спиной
		if CFG.Stand and hrp then
			if #standParts == 0 then buildStand() end
			local bob = math.sin(now * 2.8) * 0.45
			local targetCF = hrp.CFrame * CFrame.new(2.2, 1.4 + bob, 2.8)
			standCF = standCF:Lerp(targetCF, math.clamp(dt * 10, 0, 1))
			for _, sp in ipairs(standParts) do
				sp.part.CFrame = standCF * sp.offset
				sp.part.Color = col
			end
		end

		-- Анимация Зайца
		if CFG.Pets and CFG.PetType == "Заяц" and hrp then
			bunnyWasVisible = true
			local targetPos = hrp.CFrame:PointToWorldSpace(Vector3.new(-3.0, -1.8, 1.5))
			if (targetPos - bunnyPos).Magnitude > 50 then
				bunnyPos = targetPos
			else
				bunnyPos = bunnyPos:Lerp(targetPos, math.clamp(dt * 7, 0, 1))
			end
			local hop = math.abs(math.sin(now * 5.5)) * 0.85
			local bCF = CFrame.lookAt(bunnyPos + Vector3.new(0, hop, 0), bunnyPos + Vector3.new(hrp.CFrame.LookVector.X, hop, hrp.CFrame.LookVector.Z))
			for k, p in pairs(bunnyParts) do
				p.CFrame = bCF * bunnyOffsets[k].cf
				p.Color = col
				p.Transparency = 0.05
			end
		elseif bunnyWasVisible then
			bunnyWasVisible = false
			for _, p in pairs(bunnyParts) do p.Transparency = 1 end
		end
	end)

	bind(player.CharacterAdded, function()
		task.wait(0.5)
		rebuildPart2Char()
	end)

	-- Применяем сохранённые флаги при старте: иначе включённые в конфиге крылья,
	-- корона или кастомная модель появились бы только после переспавна / повторного клика.
	if player.Character then
		spawnThread(function()
			task.wait(0.6)
			if isAlive then rebuildPart2Char() end
		end)
	end
	if CFG.Stand then buildStand() end
	_G.OpusRebuildP2 = rebuildPart2Char

	-- Чистая выгрузка Части 2: без этого повторный запуск скрипта оставит
	-- скрытую голову/ноги и детали «OpusPart2CharFX» на персонаже.
	_G.OpusPart2Unload = function()
		-- LogBat: вернуть физику персонажа, если выгрузили на середине удара.
		local function restoreBatPhysics()
			_G.OpusImpactLock = false
			local c = player.Character
			local rHrp = c and c:FindFirstChild("HumanoidRootPart")
			local rHum = c and c:FindFirstChildOfClass("Humanoid")
			if rHrp then rHrp.Anchored = false end
			if rHum then
				rHum.PlatformStand = false
				rHum.AutoRotate = true
				if workspace.CurrentCamera then
					workspace.CurrentCamera.CameraSubject = rHum
				end
			end
		end
		batRig.impact = false
		batRig.stabilizeUntil = 0
		if batRig.visualWeld then pcall(function() batRig.visualWeld.Enabled = true end) end
		if batRig.visualRoot then batRig.visualRoot.Anchored = false end
		restoreBatPhysics()
		-- Поток удара отменяется позже по списку threads: повторяем восстановление.
		task.delay(0.3, restoreBatPhysics)
		table.clear(batRig)
		table.clear(batParts)

		for obj, st in pairs(savedLimbState) do
			if obj and obj.Parent then obj.Transparency = st end
		end
		table.clear(savedLimbState)
		if p2CharFolder and p2CharFolder.Parent then p2CharFolder:Destroy() end
		standFolder:ClearAllChildren()
		table.clear(standParts)
		for _, p in pairs(bunnyParts) do p.Transparency = 1 end
	end
end
OpusPart2Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 3: AURAS (СПИРАЛЬ/ЭНЕРГИЯ/ОРЕОН), TRAILS (СИЛУЭТ/ДЫМ/КРИСТАЛЛЫ), ПОТОК, BOTTOM, JUMP HEX
-- ==========================================
local function OpusPart3Build()
	if CFG.AuraSpiral or CFG.AuraEnergy or CFG.AuraOreon then
		CFG.Aura = true
		CFG.AuraType = CFG.AuraEnergy and "Энергия" or (CFG.AuraOreon and "Ореон" or "Спираль")
		CFG.AuraSpiral, CFG.AuraEnergy, CFG.AuraOreon = false, false, false
	end
	CFG.Aura = CFG.Aura or false
	CFG.AuraType = CFG.AuraType or "Спираль"
	CFG.TrailType = CFG.TrailType or "Неон"
	CFG.JumpCircleType = CFG.JumpCircleType or "Двойные"
	CFG.LimbFlow = CFG.LimbFlow or false
	CFG.BottomCircle = CFG.BottomCircle or false

	local p3Folder = Instance.new("Folder", vFolder)
	p3Folder.Name = "OpusPart3FX"

	local function newFxPart(size, shape)
		local p = Instance.new("Part", p3Folder)
		if shape then p.Shape = shape end
		p.Size = size
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1
		return p
	end

	-- 1. AURA «СПИРАЛЬ» (Переделанная двойная ДНК-спираль с перемычками)
	local HELIX_COUNT = 20
	local helixA, helixB, helixRungs = {}, {}, {}
	for i = 1, HELIX_COUNT do
		helixA[i] = newFxPart(Vector3.new(0.12, 0.12, 0.5))
		helixB[i] = newFxPart(Vector3.new(0.12, 0.12, 0.5))
	end
	for i = 1, 7 do
		helixRungs[i] = newFxPart(Vector3.new(0.06, 0.06, 3.2))
	end

	-- 2. AURA «ОРЕОН» (Созвездие из 8 звезд и соединяющих линий вокруг игрока)
	local OREON_COUNT = 8
	local oreonStars, oreonLinks = {}, {}
	for i = 1, OREON_COUNT do
		oreonStars[i] = newFxPart(Vector3.new(0.32, 0.32, 0.32), Enum.PartType.Ball)
		oreonLinks[i] = newFxPart(Vector3.new(0.05, 0.05, 1))
	end

	-- 3. BOTTOM (Круг под ногами, плавно следующий за игроком)
	local BOTTOM_SEGS = 24
	local bottomRing = {}
	for i = 1, BOTTOM_SEGS do
		bottomRing[i] = newFxPart(Vector3.new(0.16, 0.05, 0.9))
	end
	local bottomDisk = newFxPart(Vector3.new(0.04, 6.2, 6.2), Enum.PartType.Cylinder)
	local bottomPos = Vector3.zero

	-- 4. AURA «ЭНЕРГИЯ», TRAIL «ДЫМ» И «ПОТОК» (Линии от рук и ног)
	local charFxObjects = {}
	local function clearCharP3FX()
		for _, obj in ipairs(charFxObjects) do
			if obj and obj.Parent then obj:Destroy() end
		end
		table.clear(charFxObjects)
	end

	local function rebuildCharP3FX()
		clearCharP3FX()
		if not isAlive then return end
		local char = player.Character
		if not char then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end
		local col = getVisualColor()

		-- Аура «Энергия» (пламя и искры вокруг частей тела)
		if CFG.Aura and CFG.AuraType == "Энергия" then
			for _, part in ipairs(char:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					local flame = Instance.new("ParticleEmitter", part)
					flame.Name = "OpusEnergyEmitter"
					flame.Texture = "rbxasset://textures/particles/fire_main.dds"
					flame.Rate = 18 * ((CFG.AuraSpeed or 100) / 100)
					flame.Lifetime = NumberRange.new(0.35, 0.55)
					flame.Speed = NumberRange.new(1.5, 3)
					flame.Acceleration = Vector3.new(0, 5, 0)
					flame.SpreadAngle = Vector2.new(25, 25)
					flame.LightEmission = 1
					flame.Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.2),
						NumberSequenceKeypoint.new(0.3, 0.75),
						NumberSequenceKeypoint.new(1, 0),
					})
					flame.Transparency = NumberSequence.new(0.35, 1)
					flame.Color = ColorSequence.new(col)
					table.insert(charFxObjects, flame)
				end
			end
		end

		-- Trail «Дым»
		if CFG.Trail and CFG.TrailType == "Дым" then
			local smoke = Instance.new("ParticleEmitter", hrp)
			smoke.Name = "OpusSmokeTrail"
			smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
			smoke.Rate = 35
			smoke.Lifetime = NumberRange.new(0.8, 1.4)
			smoke.Speed = NumberRange.new(0.5, 1.5)
			smoke.SpreadAngle = Vector2.new(45, 45)
			smoke.LightEmission = 0.6
			smoke.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1.2),
				NumberSequenceKeypoint.new(1, 2.8),
			})
			smoke.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.45),
				NumberSequenceKeypoint.new(1, 1),
			})
			smoke.Color = ColorSequence.new(col)
			table.insert(charFxObjects, smoke)
		end

		-- «Поток» (Линии от рук и ног)
		if CFG.LimbFlow then
			local limbNames = {
				"LeftHand", "RightHand", "LeftFoot", "RightFoot",
				"Left Arm", "Right Arm", "Left Leg", "Right Leg",
			}
			for _, lName in ipairs(limbNames) do
				local limb = char:FindFirstChild(lName)
				if limb and limb:IsA("BasePart") then
					local a0 = Instance.new("Attachment", limb)
					a0.Position = Vector3.new(0, 0.22, 0)
					local a1 = Instance.new("Attachment", limb)
					a1.Position = Vector3.new(0, -0.22, 0)

					local tr = Instance.new("Trail", limb)
					tr.Name = "OpusLimbFlowTrail"
					tr.Attachment0 = a0
					tr.Attachment1 = a1
					tr.Lifetime = 0.45
					tr.LightEmission = 1
					tr.FaceCamera = true
					tr.WidthScale = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(1, 0),
					})
					tr.Transparency = NumberSequence.new(0.15, 1)
					tr.Color = ColorSequence.new(col)

					table.insert(charFxObjects, a0)
					table.insert(charFxObjects, a1)
					table.insert(charFxObjects, tr)
				end
			end
		end
	end

	-- 5. TRAIL «СИЛУЭТ» (Фантомные копии позади) И «КРИСТАЛЛЫ»
	local lastSilhouetteTime = 0
	local lastCrystalTime = 0

	local function spawnSilhouette(char, col)
		local folder = Instance.new("Folder", p3Folder)
		for _, part in ipairs(char:GetChildren()) do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
				local ghost = Instance.new("Part", folder)
				ghost.Size = part.Size
				ghost.CFrame = part.CFrame
				ghost.Anchored = true
				ghost.CanCollide = false
				ghost.CanQuery = false
				ghost.CanTouch = false
				ghost.CastShadow = false
				ghost.Material = Enum.Material.Neon
				ghost.Color = col
				ghost.Transparency = 0.55
				TweenService:Create(ghost, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1,
				}):Play()
			end
		end
		Debris:AddItem(folder, 0.6)
	end

	local function spawnCrystalShard(hrp, col)
		for i = 1, 2 do
			local shard = Instance.new("Part", p3Folder)
			local thickness = 0.22 + (i == 1 and 0.12 or 0)
			shard.Size = Vector3.new(thickness, 0.65 + i * 0.15, thickness)
			shard.Anchored = true
			shard.CanCollide = false
			shard.CanQuery = false
			shard.CanTouch = false
			shard.CastShadow = false
			shard.Material = Enum.Material.Neon
			shard.Color = (i == 1) and col or getVisualColor(0.35)
			shard.Transparency = i == 1 and 0.05 or 0.25

			local spread = (math.random() - 0.5) * (2.2 + i * 0.6)
			local offset = Vector3.new(spread, (math.random() - 0.5) * 1.6, 1.4)
			local startPos = hrp.CFrame:PointToWorldSpace(offset)
			shard.CFrame = CFrame.new(startPos) * CFrame.Angles(math.rad(35), math.rad(math.random(0, 360)), math.rad(35))

			local spin = math.rad(math.random(140, 260)) * (i == 1 and 1 or -1)
			TweenService:Create(shard, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.04, 0.12, 0.04),
				CFrame = shard.CFrame * CFrame.new(offset.X * 0.25, 1.4, 0) * CFrame.Angles(0, spin, 0),
				Transparency = 1,
			}):Play()
			Debris:AddItem(shard, 0.75)
		end
	end

	-- 6. JUMP CIRCLE: ВАРИАЦИИ (ШЕСТИУГОЛЬНИК + ЛУЧИ)
	local function spawnHexJumpCircle(char)
		if not (CFG.JumpCircle and CFG.JumpCircleType == "Гексагон") then return end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local rp = RaycastParams.new()
		rp.FilterDescendantsInstances = {char, vFolder}
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -14, 0), rp)
		local center = (hit and hit.Position or (hrp.Position - Vector3.new(0, 3, 0))) + Vector3.new(0, 0.06, 0)
		local col = getVisualColor()

		local holder = Instance.new("Folder", p3Folder)
		local hexParts = {}
		for i = 1, 6 do
			local p = Instance.new("Part", holder)
			p.Anchored, p.CanCollide, p.CanQuery = true, false, false
			p.Material = Enum.Material.Neon
			p.Color = col
			hexParts[i] = p
		end

		local rayParts = {}
		for i = 1, 12 do
			local r = Instance.new("Part", holder)
			r.Anchored, r.CanCollide, r.CanQuery = true, false, false
			r.Material = Enum.Material.Neon
			r.Color = SECOND_COLOR
			rayParts[i] = r
		end

		local startTime = os.clock()
		local duration = 0.75
		local conn
		-- Регистрируем соединение через bind(), чтобы выгрузка скрипта его отключила.
		conn = bind(RunService.RenderStepped, function()
			local t = (os.clock() - startTime) / duration
			if t >= 1 or not holder.Parent then
				conn:Disconnect()
				holder:Destroy()
				return
			end
			local eased = 1 - (1 - t) ^ 3
			local radius = (0.5 + 6.5 * eased) * ((CFG.JumpCircleSize or 100) / 100)
			local rot = t * math.pi * 0.8
			local edge = 2 * radius * math.sin(math.pi / 6) + 0.15
			local apothem = radius * math.cos(math.pi / 6)

			for i, p in ipairs(hexParts) do
				local ang = (i - 0.5) / 6 * math.pi * 2 + rot
				p.Size = Vector3.new(0.18, 0.05, edge)
				p.CFrame = CFrame.new(center) * CFrame.Angles(0, ang, 0) * CFrame.new(apothem, 0, 0)
				p.Transparency = t
			end

			local innerR = radius * 0.55
			local midR = (radius + innerR) / 2
			local lenR = math.max(0.1, radius - innerR)
			for i, r in ipairs(rayParts) do
				local ang = (i - 1) / 12 * math.pi * 2 - rot * 0.5
				r.Size = Vector3.new(0.12, 0.05, lenR)
				r.CFrame = CFrame.new(center) * CFrame.Angles(0, ang, 0) * CFrame.new(midR, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
				r.Transparency = t
			end
		end)
	end

	local function hookJumpHex(char)
		local hum = char:WaitForChild("Humanoid", 5)
		if not hum then return end
		bind(hum.Jumping, function(active)
			if active and isAlive then
				spawnHexJumpCircle(char)
			end
		end)
	end
	if player.Character then spawnThread(function() hookJumpHex(player.Character) end) end
	bind(player.CharacterAdded, function(c)
		hookJumpHex(c)
		task.wait(0.4)
		rebuildCharP3FX()
	end)

	-- Добавление карточек в меню
	addCard(tabChar, "Аура", "Спираль, энергия или созвездие Ореон — тип выбирается в настройках.", "Aura", rebuildCharP3FX)
	addCard(tabChar, "Поток", "Энергетические линии, идущие от рук и ног.", "LimbFlow", rebuildCharP3FX)
	addCard(tabChar, "Bottom", "Плавное неоновое кольцо на земле, следующее за вами.", "BottomCircle")

	-- Цикл рендера Части 3 (с защитой от лишних записей при выключенных модулях)
	local p3Active = {spiral = false, oreon = false, bottom = false}

	OPUS.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local col = getVisualColor()
		local col2 = getVisualColor(0.35)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		-- Обновление цвета эмиттеров и Потока
		if #charFxObjects > 0 then
			for _, obj in ipairs(charFxObjects) do
				if obj and obj.Parent and (obj:IsA("ParticleEmitter") or obj:IsA("Trail")) then
					obj.Color = ColorSequence.new(col, col2)
				end
			end
		end

		-- 1. Аура «Спираль»
		if CFG.Aura and CFG.AuraType == "Спираль" and hrp then
			p3Active.spiral = true
			local center = hrp.Position
			local feetY = center.Y - 2.8
			local height = 5.2 * ((CFG.AuraScale or 100) / 100)
			local radius = 2.1 * ((CFG.AuraScale or 100) / 100)
			local phase = now * 2.4 * ((CFG.AuraSpeed or 100) / 100)

			local function getHelixPt(h, strandOffset)
				local ang = h * math.pi * 4 - phase + strandOffset
				return Vector3.new(center.X + math.cos(ang) * radius, feetY + h * height, center.Z + math.sin(ang) * radius)
			end

			for i = 1, HELIX_COUNT do
				local h0 = (i - 1) / HELIX_COUNT
				local h1 = i / HELIX_COUNT
				local a1, a2 = getHelixPt(h0, 0), getHelixPt(h1, 0)
				local b1, b2 = getHelixPt(h0, math.pi), getHelixPt(h1, math.pi)

				helixA[i].Size = Vector3.new(0.11, 0.11, (a2 - a1).Magnitude + 0.05)
				helixA[i].CFrame = CFrame.lookAt((a1 + a2) / 2, a2)
				helixA[i].Color = col
				helixA[i].Transparency = 0.1

				helixB[i].Size = Vector3.new(0.11, 0.11, (b2 - b1).Magnitude + 0.05)
				helixB[i].CFrame = CFrame.lookAt((b1 + b2) / 2, b2)
				helixB[i].Color = col2
				helixB[i].Transparency = 0.1
			end

			for i, rung in ipairs(helixRungs) do
				local h = (i - 0.5) / #helixRungs
				local pA, pB = getHelixPt(h, 0), getHelixPt(h, math.pi)
				rung.Size = Vector3.new(0.05, 0.05, (pB - pA).Magnitude)
				rung.CFrame = CFrame.lookAt((pA + pB) / 2, pB)
				rung.Color = col
				rung.Transparency = 0.45
			end
		elseif p3Active.spiral then
			p3Active.spiral = false
			for i = 1, HELIX_COUNT do
				helixA[i].Transparency = 1
				helixB[i].Transparency = 1
			end
			for _, rung in ipairs(helixRungs) do rung.Transparency = 1 end
		end

		-- 2. Аура «Ореон»
		if CFG.Aura and CFG.AuraType == "Ореон" and hrp then
			p3Active.oreon = true
			local center = hrp.Position
			local pts = {}
			local aScale = (CFG.AuraScale or 100) / 100
			local aSpeed = (CFG.AuraSpeed or 100) / 100
			for i = 1, OREON_COUNT do
				local ang = (i - 1) / OREON_COUNT * math.pi * 2 + now * 1.1 * aSpeed
				local r = (3.4 + math.sin(now * 2.5 + i * 1.7) * 0.55) * aScale
				local y = math.cos(now * 2.0 + i * 1.3) * 1.6 * aScale
				pts[i] = center + Vector3.new(math.cos(ang) * r, y, math.sin(ang) * r)
				oreonStars[i].CFrame = CFrame.new(pts[i])
				oreonStars[i].Color = col
				oreonStars[i].Transparency = 0.05
			end
			for i = 1, OREON_COUNT do
				local nxt = pts[(i % OREON_COUNT) + 1]
				local cur = pts[i]
				oreonLinks[i].Size = Vector3.new(0.05, 0.05, (nxt - cur).Magnitude)
				oreonLinks[i].CFrame = CFrame.lookAt((cur + nxt) / 2, nxt)
				oreonLinks[i].Color = col2
				oreonLinks[i].Transparency = 0.35
			end
		elseif p3Active.oreon then
			p3Active.oreon = false
			for i = 1, OREON_COUNT do
				oreonStars[i].Transparency = 1
				oreonLinks[i].Transparency = 1
			end
		end

		-- 3. Bottom (Круг под ногами)
		if CFG.BottomCircle and hrp then
			p3Active.bottom = true
			local targetGround = Vector3.new(hrp.Position.X, hrp.Position.Y - 2.92, hrp.Position.Z)
			if (targetGround - bottomPos).Magnitude > 40 then
				bottomPos = targetGround
			else
				bottomPos = bottomPos:Lerp(targetGround, math.clamp(dt * 14, 0, 1))
			end

			local rad = 3.1 + math.sin(now * 3) * 0.15
			local segLen = 2 * math.pi * rad / BOTTOM_SEGS * 1.08
			for i, seg in ipairs(bottomRing) do
				local ang = (i - 1) / BOTTOM_SEGS * math.pi * 2 + now * 0.8
				seg.Size = Vector3.new(0.16, 0.05, segLen)
				seg.CFrame = CFrame.new(bottomPos) * CFrame.Angles(0, ang, 0) * CFrame.new(rad, 0, 0)
				seg.Color = col
				seg.Transparency = 0.1
			end
			bottomDisk.Size = Vector3.new(0.03, rad * 1.95, rad * 1.95)
			bottomDisk.CFrame = CFrame.new(bottomPos - Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
			bottomDisk.Color = col2
			bottomDisk.Transparency = 0.78
		elseif p3Active.bottom then
			p3Active.bottom = false
			for _, seg in ipairs(bottomRing) do seg.Transparency = 1 end
			bottomDisk.Transparency = 1
		end

		-- 4. Спавн Trail «Силуэт» и «Кристаллы» при движении
		local isMoving = hum and hum.MoveDirection.Magnitude > 0.1
		if isMoving and hrp and char then
			if CFG.Trail and CFG.TrailType == "Силуэт" and (now - lastSilhouetteTime >= 0.14) then
				lastSilhouetteTime = now
				spawnSilhouette(char, col)
			end
			if CFG.Trail and CFG.TrailType == "Кристаллы" and (now - lastCrystalTime >= 0.1) then
				lastCrystalTime = now
				spawnCrystalShard(hrp, col)
			end
		end
	end)

	-- Стартовое применение сохранённых флагов и чистая выгрузка Части 3:
	-- эмиттеры/трейлы висят НА персонаже (а не в vFolder), поэтому сами не удалятся.
	if player.Character then
		spawnThread(function()
			task.wait(0.7)
			if isAlive then rebuildCharP3FX() end
		end)
	end
	_G.OpusPart3Unload = function()
		clearCharP3FX()
	end
	_G.OpusRebuildP3FX = rebuildCharP3FX
end
OpusPart3Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 4: CONSTELLATIONS, PARTICLES (ДОЛЛАР/БИНАРНЫЙ КОД V1-V2), SKYBOX, TARGET ESP (ОСКОЛКИ), HITBOX, HITEFFECT
-- ==========================================
local function OpusPart4Build()
	CFG.CustomSkybox = CFG.CustomSkybox or false
	CFG.CustomLighting = CFG.CustomLighting or false
	CFG.ShadersPro = CFG.ShadersPro or false
	CFG.TargetEspShards = CFG.TargetEspShards or false
	CFG.Hitboxes = CFG.Hitboxes or false
	CFG.HitEffectMyHits = CFG.HitEffectMyHits or false

	local p4Folder = Instance.new("Folder", vFolder)
	p4Folder.Name = "OpusPart4FX"

	local function makeP4Part(size, shape)
		local p = Instance.new("Part", p4Folder)
		if shape then p.Shape = shape end
		p.Size = size
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1
		return p
	end

	-- ==========================================
	-- 1. CONSTELLATIONS и PARTICLE: ДОЛЛАР / БИНАРНЫЙ КОД
	-- Перенесены в OpusPart9Particles.
	-- ==========================================

	-- ==========================================
	-- 3. SKYBOX (СВОЁ НЕБО ПО ID), ОТДЕЛЬНОЕ ОСВЕЩЕНИЕ И SHADERS
	-- ==========================================
	local customSkyboxId = CFG.SkyboxId or "rbxassetid://159454299"
	local skyboxInstance = nil
	local dofEffect = Lighting:FindFirstChild("OpusDOF") or Instance.new("DepthOfFieldEffect", Lighting)
	dofEffect.Name = "OpusDOF"
	dofEffect.FarIntensity = 0.22
	dofEffect.FocusDistance = 28
	dofEffect.InFocusRadius = 35
	dofEffect.Enabled = false

	local sunRaysEffect = Lighting:FindFirstChild("OpusSunRays") or Instance.new("SunRaysEffect", Lighting)
	sunRaysEffect.Name = "OpusSunRays"
	sunRaysEffect.Intensity = 0.12
	sunRaysEffect.Spread = 0.85
	sunRaysEffect.Enabled = false

	local DEFAULT_AMBIENT = Lighting.Ambient
	local DEFAULT_OUTDOOR = Lighting.OutdoorAmbient
	local DEFAULT_BRIGHTNESS = Lighting.Brightness

	local function resolveSkyAsset(raw)
		return OPUS.resolveAsset(raw) or "rbxassetid://159454299"
	end

	local function updateSkyboxAndLighting()
		if CFG.CustomSkybox then
			if not skyboxInstance or not skyboxInstance.Parent then
				skyboxInstance = Lighting:FindFirstChild("OpusUserSkybox") or Instance.new("Sky", Lighting)
				skyboxInstance.Name = "OpusUserSkybox"
			end
			local tex = resolveSkyAsset(customSkyboxId)
			skyboxInstance.SkyboxBk = tex
			skyboxInstance.SkyboxDn = tex
			skyboxInstance.SkyboxFt = tex
			skyboxInstance.SkyboxLf = tex
			skyboxInstance.SkyboxRt = tex
			skyboxInstance.SkyboxUp = tex
			skyboxInstance.StarCount = 3500
			-- Пользовательский Skybox имеет приоритет: пусть SpaceNight
			-- уберёт свой OpusCustomSky, иначе в Lighting два Sky.
			if type(_G.OpusReapplySpace) == "function" then _G.OpusReapplySpace() end
		else
			if skyboxInstance and skyboxInstance.Parent then
				skyboxInstance:Destroy()
				skyboxInstance = nil
			end
			-- Skybox выключен: небо SpaceNight (если активен) нужно вернуть.
			if CFG.SpaceNight and type(_G.OpusReapplySpace) == "function" then
				_G.OpusReapplySpace()
			end
		end

		-- Цвет мира владеет Ambient/Outdoor/Brightness, пока включён.
		if CFG.CustomLighting and not CFG.WorldColor then
			local col = getVisualColor()
			Lighting.Ambient = col:Lerp(Color3.new(0, 0, 0), 0.55)
			Lighting.OutdoorAmbient = col:Lerp(Color3.new(0, 0, 0), 0.35)
			Lighting.Brightness = 2.6
		elseif not CFG.WorldColor then
			Lighting.Ambient = DEFAULT_AMBIENT
			Lighting.OutdoorAmbient = DEFAULT_OUTDOOR
			Lighting.Brightness = DEFAULT_BRIGHTNESS
		end

		dofEffect.Enabled = CFG.ShadersPro
		sunRaysEffect.Enabled = CFG.ShadersPro
	end
	_G.OpusReapplySkybox = updateSkyboxAndLighting

	-- Карточка ввода своего Skybox ID во вкладке «Темы»
local function OpusSkyIdCardBuild()
		tabThemes.count += 1
		local skyCard = Instance.new("Frame", tabThemes.page)
		skyCard.LayoutOrder = tabThemes.count
		themeBg(skyCard, "card")
		corner(skyCard, 4)
		stroke(skyCard, THEME.stroke, 0.2, 1)

		local skyTitle = Instance.new("TextLabel", skyCard)
		skyTitle.Position = UDim2.fromOffset(10, 6)
		skyTitle.Size = UDim2.new(1, -20, 0, 15)
		skyTitle.BackgroundTransparency = 1
		skyTitle.Font = Enum.Font.GothamMedium
		skyTitle.TextSize = 11
		skyTitle.TextXAlignment = Enum.TextXAlignment.Left
		themeText(skyTitle, "text")
		skyTitle.Text = "Путь / ID неба (Skybox)"

		local skyInput = Instance.new("TextBox", skyCard)
		skyInput.Position = UDim2.fromOffset(10, 25)
		skyInput.Size = UDim2.new(1, -20, 0, 22)
		themeBg(skyInput, "bgBottom")
		skyInput.Font = Enum.Font.Gotham
		skyInput.TextSize = 11
		themeText(skyInput, "accent")
		skyInput.PlaceholderText = "Цифры ID, rbxassetid:// или путь к файлу"
		skyInput.PlaceholderColor3 = THEME.sub
		skyInput.ClearTextOnFocus = false
		skyInput.Text = customSkyboxId
		corner(skyInput, 3)
		stroke(skyInput, THEME.stroke, 0.3, 1)

		bind(skyInput.FocusLost, function()
			local raw = skyInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
			if raw == "" then return end
			customSkyboxId = raw
			skyInput.Text = raw
			CFG.SkyboxId = raw
			if not CFG.CustomSkybox then
				-- Модуль выключен: включаем карточку «SkyBox» в «Мире» — она же применит небо.
				local toggle = _G.OpusCardToggles and _G.OpusCardToggles["CustomSkybox"]
				if toggle then
					toggle()
					saveConfig()
					return
				end
			end
			updateSkyboxAndLighting()
			showToast("Skybox обновлён", true)
			saveConfig()
		end)

		_G.OpusSetSkyboxId = function(raw)
			customSkyboxId = raw
			skyInput.Text = raw
			CFG.SkyboxId = raw
			if CFG.CustomSkybox then updateSkyboxAndLighting() end
			saveConfig()
		end
end
OpusSkyIdCardBuild()

	-- ==========================================
	-- 4. TARGET ESP: ВАРИАЦИЯ «ОСКОЛКИ» + 3D ДИСПЛЕЙ ИНФОРМАЦИИ
	-- ==========================================
	local SHARD_COUNT = 6
	local targetShards = {}
	for i = 1, SHARD_COUNT do
		local w = Instance.new("WedgePart", p4Folder)
		w.Size = Vector3.new(0.22, 0.75, 0.42)
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, false, false, false
		w.CastShadow = false
		w.Material = Enum.Material.Neon
		w.Transparency = 1
		targetShards[i] = w
	end

	local targetDisplayAnchor = makeP4Part(Vector3.new(0.1, 0.1, 0.1))
	local targetDisplayGui = Instance.new("BillboardGui", targetDisplayAnchor)
	targetDisplayGui.Size = UDim2.fromOffset(175, 58)
	targetDisplayGui.StudsOffset = Vector3.new(3.2, 1.2, 0)
	targetDisplayGui.AlwaysOnTop = true
	targetDisplayGui.Enabled = false

	local tdFrame = Instance.new("Frame", targetDisplayGui)
	tdFrame.Size = UDim2.fromScale(1, 1)
	themeBg(tdFrame, "bgBottom")
	tdFrame.BackgroundTransparency = 0.12
	corner(tdFrame, 5)
	local tdStroke = stroke(tdFrame, THEME.accent, 0.15, 1)

	local tdName = Instance.new("TextLabel", tdFrame)
	tdName.Position = UDim2.fromOffset(8, 4)
	tdName.Size = UDim2.new(1, -16, 0, 16)
	tdName.BackgroundTransparency = 1
	tdName.Font = Enum.Font.GothamBold
	tdName.TextSize = 11
	tdName.TextXAlignment = Enum.TextXAlignment.Left
	tdName.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(tdName, "text")

	local tdInfo = Instance.new("TextLabel", tdFrame)
	tdInfo.Position = UDim2.fromOffset(8, 20)
	tdInfo.Size = UDim2.new(1, -16, 0, 14)
	tdInfo.BackgroundTransparency = 1
	tdInfo.Font = Enum.Font.Gotham
	tdInfo.TextSize = 10
	tdInfo.TextXAlignment = Enum.TextXAlignment.Left
	themeText(tdInfo, "sub")

	local tdTool = Instance.new("TextLabel", tdFrame)
	tdTool.Position = UDim2.fromOffset(8, 35)
	tdTool.Size = UDim2.new(1, -16, 0, 14)
	tdTool.BackgroundTransparency = 1
	tdTool.Font = Enum.Font.GothamMedium
	tdTool.TextSize = 10
	tdTool.TextXAlignment = Enum.TextXAlignment.Left
	tdTool.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(tdTool, "accent")

	-- ==========================================
	-- 5. HITBOX (Отрисовка хитбоксов на игроках)
	-- ==========================================
	local hitboxCache = {}
	local hitboxWasActive = false

	local function destroyHitbox(model)
		local ad = hitboxCache[model]
		if ad then
			ad:Destroy()
			hitboxCache[model] = nil
		end
	end

	local function clearAllHitboxes()
		for m in pairs(hitboxCache) do
			destroyHitbox(m)
		end
		hitboxWasActive = false
	end

	-- ==========================================
	-- 6. HITEFFECT (ИСПРАВЛЕННЫЙ РЕЖИМ «МОИ УДАРЫ»)
	-- ==========================================
	local lastMyAttackClock = 0
	local watchedHumanoids = {}

	bind(UIS.InputBegan, function(inp, gpe)
		if not gpe and inp.UserInputType == Enum.UserInputType.MouseButton1 then
			lastMyAttackClock = os.clock()
		end
	end)

	local function hookCharacterTools(char)
		if not char then return end
		for _, ch in ipairs(char:GetChildren()) do
			if ch:IsA("Tool") then
				bind(ch.Activated, function() lastMyAttackClock = os.clock() end)
			end
		end
		bind(char.ChildAdded, function(ch)
			if ch:IsA("Tool") then
				bind(ch.Activated, function() lastMyAttackClock = os.clock() end)
			end
		end)
	end
	if player.Character then spawnThread(function() hookCharacterTools(player.Character) end) end
	bind(player.CharacterAdded, hookCharacterTools)

	local function spawnHitEffectOnTarget(model, damage)
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
		if not root then return end
		local col = getVisualColor()

		-- 1. Вспышка силуэта цели
		local hl = Instance.new("Highlight", p4Folder)
		hl.Adornee = model
		hl.FillColor = col
		hl.OutlineColor = Color3.new(1, 1, 1)
		hl.FillTransparency = 0.25
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		TweenService:Create(hl, TweenInfo.new(0.32), {FillTransparency = 1, OutlineTransparency = 1}):Play()
		Debris:AddItem(hl, 0.35)

		-- 2. Разлёт неоновых осколков и число урона
		local anchor = Instance.new("Part", p4Folder)
		anchor.Size = Vector3.new(0.2, 0.2, 0.2)
		anchor.Anchored, anchor.CanCollide, anchor.CanQuery = true, false, false
		anchor.Transparency = 1
		anchor.CFrame = CFrame.new(root.Position + Vector3.new((math.random() - 0.5) * 1.5, 1.5, (math.random() - 0.5) * 1.5))

		local bb = Instance.new("BillboardGui", anchor)
		bb.Size = UDim2.fromOffset(90, 28)
		bb.AlwaysOnTop = true
		local dmgLbl = Instance.new("TextLabel", bb)
		dmgLbl.Size = UDim2.fromScale(1, 1)
		dmgLbl.BackgroundTransparency = 1
		dmgLbl.Font = Enum.Font.GothamBlack
		dmgLbl.TextSize = 18
		dmgLbl.TextStrokeTransparency = 0.2
		dmgLbl.TextColor3 = col
		dmgLbl.Text = "-" .. tostring(math.max(1, math.floor(damage + 0.5)))

		TweenService:Create(anchor, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = anchor.CFrame + Vector3.new(0, 2.8, 0)
		}):Play()
		TweenService:Create(dmgLbl, TweenInfo.new(0.65), {TextTransparency = 1, TextStrokeTransparency = 1}):Play()
		Debris:AddItem(anchor, 0.7)

		playSound(true)
	end

	-- Подключение карточек в меню
	addCard(tabWorld, "SkyBox", "Применяет ID/путь из вкладки «Темы» на все 6 граней неба.", "CustomSkybox", updateSkyboxAndLighting)
	addCard(tabWorld, "Custom Sky: Освещение", "Настраивает цвет освещения мира отдельно от неба.", "CustomLighting", updateSkyboxAndLighting)
	addCard(tabWorld, "Shaders", "Улучшает картинку мира: размытие фона и солнечные лучи.", "ShadersPro", updateSkyboxAndLighting)

	addCard(tabCombat, "Target ESP: Осколки + Инфо", "Вращающиеся осколки вокруг цели и 3D-дисплей информации.", "TargetEspShards", function(on) if on then refreshTrackedModels() end end)
	addCard(tabCombat, "Hitbox", "Отрисовка полупрозрачных хитбоксов на всех игроках и NPC.", "Hitboxes", function(on)
		if not on then clearAllHitboxes() end
		if on then refreshTrackedModels() end
	end)
	addCard(tabCombat, "HitEffect", "Исправленный эффект попадания и урона только от ваших атак.", "HitEffectMyHits", function(on) if on then refreshTrackedModels() end end)

	-- ==========================================
	-- ГЛАВНЫЙ ЦИКЛ ЧАСТИ 4
	-- ==========================================
	local p4State = {constellations = false, particles = false, targetShards = false}

	OPUS.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local col = getVisualColor()
		local col2 = getVisualColor(0.35)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")

		if CFG.CustomLighting then
			Lighting.Ambient = col:Lerp(Color3.new(0, 0, 0), 0.55)
			Lighting.OutdoorAmbient = col:Lerp(Color3.new(0, 0, 0), 0.35)
		end

		-- 1. Партиклы, текстовые частицы и созвездия — в OpusPart9Particles.

		-- 3. Target ESP «Осколки» + 3D Дисплей информации
		local bestTarget = lockedModel
		local bestDist = 85
		if not bestTarget and hrp then
			for _, entry in ipairs(trackedModels) do
				if entry.model.Parent and entry.hum.Health > 0 and entry.head.Parent then
					local d = (entry.head.Position - hrp.Position).Magnitude
					if d < bestDist then
						bestDist = d
						bestTarget = entry.model
					end
				end
			end
		end

		if CFG.TargetEspShards and bestTarget and bestTarget.Parent then
			local tRoot = bestTarget:FindFirstChild("HumanoidRootPart") or bestTarget:FindFirstChild("Head")
			local tHum = bestTarget:FindFirstChildOfClass("Humanoid")
			if tRoot and tHum and tHum.Health > 0 then
				p4State.targetShards = true
				local center = tRoot.Position
				local pulse = 0.9 + math.sin(now * 6) * 0.12
				for i, shard in ipairs(targetShards) do
					local outer = i <= SHARD_COUNT / 2
					local ringIdx = outer and i or (i - SHARD_COUNT / 2)
					local ringCount = SHARD_COUNT / 2
					local radius = outer and 2.9 or 1.7
					local spin = outer and 3.2 or -4.6
					local ang = now * spin + (ringIdx / ringCount) * math.pi * 2
					local yBob = math.sin(now * 4 + i * 1.3) * (outer and 1.5 or 0.7)
					local pos = center + Vector3.new(math.cos(ang) * radius, yBob, math.sin(ang) * radius)
					shard.CFrame = CFrame.lookAt(pos, center) * CFrame.Angles(math.rad(90), now * (outer and 2 or -3), 0)
					shard.Color = (i % 2 == 0) and col or col2
					shard.Transparency = outer and 0.08 or 0.2
					shard.Size = Vector3.new(0.22, (outer and 0.75 or 0.5) * pulse, 0.42)
				end

				targetDisplayAnchor.CFrame = CFrame.new(center)
				targetDisplayGui.Enabled = true
				tdStroke.Color = col
				tdName.Text = bestTarget.Name

				local distStuds = hrp and math.floor((center - hrp.Position).Magnitude) or 0
				tdInfo.Text = string.format("HP: %d/%d  ·  %d studs", math.ceil(tHum.Health), math.ceil(tHum.MaxHealth), distStuds)

				local equippedTool = bestTarget:FindFirstChildOfClass("Tool")
				tdTool.Text = "Оружие: " .. (equippedTool and equippedTool.Name or "Нет")
				tdTool.TextColor3 = col
			else
				-- Цель умерла: прячем и дисплей, и осколки.
				p4State.targetShards = false
				for _, shard in ipairs(targetShards) do shard.Transparency = 1 end
				targetDisplayGui.Enabled = false
			end
		elseif p4State.targetShards then
			p4State.targetShards = false
			for _, shard in ipairs(targetShards) do shard.Transparency = 1 end
			targetDisplayGui.Enabled = false
		end

		-- 4. Hitbox (Отрисовка хитбоксов) и подписка на «Мои удары»
		-- Отписываемся от умерших/удалённых Humanoid, иначе коннекты копятся.
		for hum, hconn in pairs(watchedHumanoids) do
			if not hum.Parent then
				pcall(function() hconn:Disconnect() end)
				watchedHumanoids[hum] = nil
			end
		end
		local seenHitbox = {}
		for _, entry in ipairs(trackedModels) do
			local m = entry.model
			local hum = entry.hum
			local root = m:FindFirstChild("HumanoidRootPart") or entry.head

			if m.Parent and hum.Parent and hum.Health > 0 and root then
				-- Подписка на урон для HitEffect (Мои удары)
				if not watchedHumanoids[hum] then
					local prevHp = hum.Health
					watchedHumanoids[hum] = bind(hum.HealthChanged, function(newHp)
						local dmg = prevHp - newHp
						prevHp = newHp
						if dmg > 0 and CFG.HitEffectMyHits then
							local creator = hum:FindFirstChild("creator")
							local taggedByMe = creator and creator:IsA("ObjectValue") and creator.Value == player
							local myRecentClick = (os.clock() - lastMyAttackClock) < 0.85
							-- hrp берём заново: замыкание живёт дольше одного кадра,
							-- а после респавна старый корень уже не тот.
							local myChar = player.Character
							local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
							local closeEnough = myRoot and ((root.Position - myRoot.Position).Magnitude < 45)
							if taggedByMe or (myRecentClick and (closeEnough or m == lockedModel)) then
								spawnHitEffectOnTarget(m, dmg)
							end
						end
					end)
				end

				if CFG.Hitboxes then
					hitboxWasActive = true
					seenHitbox[m] = true
					local box = hitboxCache[m]
					if not box or box.Adornee ~= root then
						destroyHitbox(m)
						box = Instance.new("BoxHandleAdornment", p4Folder)
						box.Adornee = root
						box.Size = Vector3.new(4.2, 5.6, 4.2)
						box.AlwaysOnTop = true
						box.ZIndex = 4
						box.Transparency = (CFG.HitboxTrans or 65) / 100
						hitboxCache[m] = box
					end
					box.Transparency = (CFG.HitboxTrans or 65) / 100
					box.Color3 = col
				end
			end
		end

		if CFG.Hitboxes then
			for m in pairs(hitboxCache) do
				if not seenHitbox[m] then destroyHitbox(m) end
			end
		elseif hitboxWasActive then
			clearAllHitboxes()
		end
	end)

	-- Стартовое применение сохранённых флагов неба/освещения и чистая выгрузка Части 4.
	updateSkyboxAndLighting()
	_G.OpusPart4Unload = function()
		Lighting.Ambient = DEFAULT_AMBIENT
		Lighting.OutdoorAmbient = DEFAULT_OUTDOOR
		Lighting.Brightness = DEFAULT_BRIGHTNESS
		dofEffect.Enabled = false
		sunRaysEffect.Enabled = false
		if skyboxInstance and skyboxInstance.Parent then
			skyboxInstance:Destroy()
			skyboxInstance = nil
		end
		clearAllHitboxes()
		table.clear(watchedHumanoids)
	end
end
OpusPart4Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 5: MISC (WALL HOP, РАСТЯЖЕНИЕ ЭКРАНА, ANTIFLING, МАШИНА, ГРАФФИТИ, ЭМОЦИИ)
-- ==========================================
local function OpusPart5Build()
	local tabMisc = tabs["Разное"] or createTab("Разное", "")

	CFG.WallHop = CFG.WallHop or false
	CFG.SuperDash = CFG.SuperDash or false
	CFG.Antifling = CFG.Antifling or false
	CFG.ScreenStretch = CFG.ScreenStretch or false
	CFG.SpawnCar = CFG.SpawnCar or false
	CFG.GraffitiMode = CFG.GraffitiMode or false

	local p5Folder = Instance.new("Folder", vFolder)
	p5Folder.Name = "OpusPart5Misc"

	local STRETCH_RATIO = CFG.StretchRatio or 0.72
	local CAR_SPEED = CFG.CarSpeed or 95
	local GRAFFITI_ID = CFG.GraffitiId or "rbxassetid://6882765159"

	-- ==========================================
	-- 1. WALL HOP (Прыжки по ровным вертикальным стенам)
	-- ==========================================
	local lastWallHop = 0
	local wallRayParams = RaycastParams.new()
	wallRayParams.FilterType = Enum.RaycastFilterType.Exclude

	local function tryWallHop()
		-- Полёт ломает баланс отскока: во время Fly не прыгаем.
		if not CFG.WallHop or CFG.Fly then return end
		local now = os.clock()
		if now - lastWallHop < 0.18 then return end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then return end
		if hum.FloorMaterial ~= Enum.Material.Air then return end

		wallRayParams.FilterDescendantsInstances = {char, vFolder}
		local dirs = {
			hrp.CFrame.LookVector * 3.2,
			-hrp.CFrame.LookVector * 3.2,
			hrp.CFrame.RightVector * 3.2,
			-hrp.CFrame.RightVector * 3.2,
		}

		for _, d in ipairs(dirs) do
			local hit = workspace:Raycast(hrp.Position, d, wallRayParams)
			if hit and hit.Instance and hit.Instance.CanCollide then
				lastWallHop = now
				-- Импульс вверх и слегка от стены + микро-поворот как в классическом роблоксовском WallHop
				local curVel = hrp.AssemblyLinearVelocity
				hrp.AssemblyLinearVelocity = Vector3.new(curVel.X, 54, curVel.Z) + (hit.Normal * 14)
				hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(32), 0)
				task.delay(0.05, function()
					if hrp and hrp.Parent then
						hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(-32), 0)
					end
				end)
				break
			end
		end
	end

	-- ==========================================
	-- ANTI-AFK (ЗАЩИТА ОТ КИКА) И НАБЛЮДЕНИЕ (SPECTATE)
	-- ==========================================
	-- Anti-AFK: VirtualUser отвечает на Player.Idled, пока карточка включена.
	local function setAfk(on)
		if on then
			if OPUS.afkConn then return end
			local vu = game:GetService("VirtualUser")
			OPUS.afkConn = player.Idled:Connect(function()
				pcall(function()
					local cf = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CFrame.new()
					vu:Button2Down(Vector2.new(0, 0), cf)
					task.wait(0.1)
					vu:Button2Up(Vector2.new(0, 0), cf)
				end)
			end)
		elseif OPUS.afkConn then
			pcall(function() OPUS.afkConn:Disconnect() end)
			OPUS.afkConn = nil
		end
	end

	-- Spectate: список живих игроков, N — следующий, после последнего — к себе.
	local specList, specIndex, specSubject, specCheckAt = {}, 0, nil, 0

	local function specStop()
		specSubject = nil
		specIndex = 0
		_G.OpusSpectating = false
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and camera then camera.CameraSubject = hum end
	end

	local function specNext(step)
		table.clear(specList)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				local h = plr.Character:FindFirstChildOfClass("Humanoid")
				if h and h.Health > 0 then specList[#specList + 1] = plr end
			end
		end
		if #specList == 0 then specStop() return end
		local idx = specIndex + step
		if idx < 1 then idx = #specList end
		if idx > #specList then specStop() return end
		local plr = specList[idx]
		local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if not h then specStop() return end
		specIndex = idx
		specSubject = plr
		_G.OpusSpectating = true
		if camera then camera.CameraSubject = h end
	end

	-- Кнопки «Далее» / «К себе» в гире карточки Spectate.
	_G.OpusSpectateNext = function()
		if not CFG.Spectate then
			CFG.Spectate = true
			refreshAllCards()
		end
		specNext(1)
	end
	_G.OpusSpectateStop = function()
		if CFG.Spectate then
			CFG.Spectate = false
			refreshAllCards()
			saveConfig()
		end
		specStop()
	end

	-- ==========================================
	-- 2. БЫСТРЫЙ ДАЛЬНИЙ РЫВОК ВПЕРЁД [Клавиша Q]
	-- ==========================================
	local superDashBusy = false
	local function triggerSuperDash()
		if not CFG.SuperDash or superDashBusy then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		local look = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
		if look.Magnitude < 0.05 then look = hrp.CFrame.LookVector end
		local dir = look.Unit * (CFG.SuperDashDist or 55) -- Дальше и быстрее обычного рывка

		wallRayParams.FilterDescendantsInstances = {char, vFolder}
		local hit = workspace:Raycast(hrp.Position, dir, wallRayParams)
		local goal = hit and (hit.Position - dir.Unit * 2.5) or (hrp.Position + dir)

		superDashBusy = true
		local col = getVisualColor()

		-- Звуковое кольцо на старте рывка
		local ring = Instance.new("Part", p5Folder)
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.1, 1, 1)
		ring.Anchored, ring.CanCollide, ring.CanQuery = true, false, false
		ring.Material = Enum.Material.Neon
		ring.Color = col
		ring.CFrame = CFrame.lookAt(hrp.Position, goal) * CFrame.Angles(0, math.rad(90), 0)
		TweenService:Create(ring, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.1, 11, 11),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.36)

		TweenService:Create(hrp, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(goal, goal + look.Unit),
		}):Play()

		task.delay(0.35, function() superDashBusy = false end)
	end

	-- ==========================================
	-- 3. ANTIFLING (Защита от выкидывания за карту читерами)
	-- ==========================================
	local lastSafeCFrame = nil
	local savedCollide = {}

	-- Вернуть столкновение тем, кому мы его отключили.
	local function restoreCollide()
		for part in pairs(savedCollide) do
			if part.Parent then pcall(function() part.CanCollide = true end) end
		end
		table.clear(savedCollide)
	end
	_G.OpusAntiflingRestore = restoreCollide

	-- Респавн: старая безопасная точка мертва, а чужие части заново создались.
	bind(player.CharacterAdded, function()
		lastSafeCFrame = nil
		table.clear(savedCollide)
	end)

	bind(RunService.Stepped, function()
		if not isAlive or not CFG.Antifling then return end
		local myChar = player.Character
		local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
		if not myHrp then return end

		-- Отключаем физическое столкновение с другими игроками, чтобы спин-боты не могли задеть нас
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character then
				for _, part in ipairs(plr.Character:GetChildren()) do
					if part:IsA("BasePart") and part.CanCollide then
						savedCollide[part] = true
						part.CanCollide = false
					end
				end
			end
		end

		-- Гасим аномальную угловую и линейную скорость от флинга.
		-- Во время удара битой (_G.OpusImpactLock) скорость наша: не гасим.
		local linVel = myHrp.AssemblyLinearVelocity
		local angVel = myHrp.AssemblyAngularVelocity
		if not _G.OpusImpactLock and (angVel.Magnitude > 85 or linVel.Magnitude > 280) then
			myHrp.AssemblyAngularVelocity = Vector3.zero
			myHrp.AssemblyLinearVelocity = Vector3.zero
			if lastSafeCFrame then
				myHrp.CFrame = lastSafeCFrame
			end
		else
			lastSafeCFrame = myHrp.CFrame
		end
	end)

	-- ==========================================
	-- 4. CAR (Управляемая машина с настраиваемой скоростью)
	-- ==========================================
	local carModel = nil
	local carNeonParts = {}

	local function destroyCar()
		if carModel and carModel.Parent then
			carModel:Destroy()
		end
		carModel = nil
		table.clear(carNeonParts)
		if player.Character then
			player.Character:SetAttribute("OpusCarActive", false)
			local hum = player.Character:FindFirstChildOfClass("Humanoid")
			if hum then hum.WalkSpeed = BASE_SPEED end
		end
	end

	local function buildCar()
		destroyCar()
		if not CFG.SpawnCar then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		char:SetAttribute("OpusCarActive", true)
		carModel = Instance.new("Folder", p5Folder)
		carModel.Name = "OpusCyberCar"

		local function addCarPart(size, offset, mat, col, trans, isNeon, shape)
			local p = Instance.new("Part", carModel)
			if shape then p.Shape = shape end
			p.Size = size
			p.Material = mat
			p.Color = col
			p.Transparency = trans or 0
			p.Anchored = false
			p.CanCollide = false
			p.CanQuery = false
			p.Massless = true
			p.CastShadow = false

			local w = Instance.new("Weld", p)
			w.Part0 = hrp
			w.Part1 = p
			w.C0 = offset
			if isNeon then table.insert(carNeonParts, p) end
			return p
		end

		local bodyCol = Color3.fromRGB(18, 19, 24)
		local glassCol = Color3.fromRGB(35, 40, 52)
		local col = getVisualColor()

		-- Корпус спорткара вокруг игрока
		addCarPart(Vector3.new(5.4, 1.3, 10.6), CFrame.new(0, -1.6, 0), Enum.Material.SmoothPlastic, bodyCol, 0, false)
		-- Кабина
		addCarPart(Vector3.new(4.6, 1.2, 5.2), CFrame.new(0, -0.45, 0.4), Enum.Material.Glass, glassCol, 0.35, false)
		-- Спойлер
		addCarPart(Vector3.new(5.2, 0.2, 1.1), CFrame.new(0, -0.3, 4.8), Enum.Material.SmoothPlastic, bodyCol, 0, false)
		-- Неоновые полосы по бокам, фары спереди и стоп-сигнал сзади
		addCarPart(Vector3.new(5.55, 0.15, 10.2), CFrame.new(0, -2.1, 0), Enum.Material.Neon, col, 0, true)
		addCarPart(Vector3.new(4.8, 0.25, 0.15), CFrame.new(0, -1.3, -5.3), Enum.Material.Neon, Color3.fromRGB(220, 245, 255), 0, false)
		addCarPart(Vector3.new(4.8, 0.25, 0.15), CFrame.new(0, -1.3, 5.3), Enum.Material.Neon, Color3.fromRGB(255, 45, 65), 0, false)

		-- 4 Колеса с неоновыми дисками
		for _, x in ipairs({-2.75, 2.75}) do
			for _, z in ipairs({-3.3, 3.3}) do
				addCarPart(Vector3.new(0.8, 2.2, 2.2), CFrame.new(x, -2.0, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.SmoothPlastic, Color3.fromRGB(10, 10, 12), 0, false, Enum.PartType.Cylinder)
				addCarPart(Vector3.new(0.86, 1.3, 1.3), CFrame.new(x, -2.0, z) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon, col, 0, true, Enum.PartType.Cylinder)
			end
		end
	end

	-- ==========================================
	-- 5. ГРАФФИТИ (Стикеры в мире на клавишу [G])
	-- ==========================================
	_G.OpusPlacedGraffiti = _G.OpusPlacedGraffiti or {}

	local function placeGraffitiSticker()
		if not CFG.GraffitiMode then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if not hrp then return end

		wallRayParams.FilterDescendantsInstances = {char, vFolder}
		local mouseLoc = UIS:GetMouseLocation()
		local unitRay = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
		local hit = workspace:Raycast(unitRay.Origin, unitRay.Direction * 85, wallRayParams)
		if not hit then
			hit = workspace:Raycast(hrp.Position, hrp.CFrame.LookVector * 20, wallRayParams)
		end
		if not hit then
			showToast("Наведи прицел на стену или пол!", false)
			return
		end

		local sticker = Instance.new("Part", p5Folder)
		sticker.Name = "OpusGraffiti"
		sticker.Size = Vector3.new(4.2, 4.2, 0.05)
		sticker.Anchored, sticker.CanCollide, sticker.CanQuery = true, false, false
		sticker.Transparency = 1
		sticker.CFrame = CFrame.lookAt(hit.Position + hit.Normal * 0.04, hit.Position + hit.Normal * 2)

		local sGui = Instance.new("SurfaceGui", sticker)
		sGui.Face = Enum.NormalId.Front
		sGui.CanvasSize = Vector2.new(256, 256)

		local img = Instance.new("ImageLabel", sGui)
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.ScaleType = Enum.ScaleType.Fit
		local cleanId = GRAFFITI_ID:gsub("^%s+", ""):gsub("%s+$", "")
		if cleanId:match("^%d+$") then cleanId = "rbxassetid://" .. cleanId end
		img.Image = cleanId

		local border = stroke(img, getVisualColor(), 0.1, 4)
		corner(img, 12)

		local caption = Instance.new("TextLabel", sGui)
		caption.AnchorPoint = Vector2.new(0.5, 1)
		caption.Position = UDim2.new(0.5, 0, 1, -6)
		caption.Size = UDim2.new(1, -12, 0, 26)
		caption.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
		caption.BackgroundTransparency = 0.25
		caption.Font = Enum.Font.GothamBold
		caption.TextSize = 16
		caption.TextColor3 = Color3.new(1, 1, 1)
		caption.Text = "OPUS  •  " .. player.DisplayName
		corner(caption, 6)

		table.insert(_G.OpusPlacedGraffiti, {cframe = sticker.CFrame, id = cleanId, owner = player.DisplayName})
		playSound(true)
		showToast("Граффити нанесено [B]", true)
	end

	-- ==========================================
	-- 6. ЭМОЦИИ ИЗ КАТАЛОГА ROBLOX БЕЗ ПОКУПКИ
	-- ==========================================
	local currentEmoteTrack = nil
	local EMOTE_PRESETS = {
		{name = "Floss", r15 = "rbxassetid://5917459365", r6 = "rbxassetid://182435998"},
		{name = "Dolphin", r15 = "rbxassetid://5918726674", r6 = "rbxassetid://182436842"},
		{name = "Shrug", r15 = "rbxassetid://3360692915", r6 = "rbxassetid://182436935"},
		{name = "Tilt", r15 = "rbxassetid://3360689775", r6 = "rbxassetid://182435998"},
		{name = "Salute", r15 = "rbxassetid://3360686498", r6 = "rbxassetid://182436842"},
		{name = "Spin", r15 = "rbxassetid://5915648917", r6 = "rbxassetid://182436935"},
	}

	local function stopEmote()
		if currentEmoteTrack then
			pcall(function() currentEmoteTrack:Stop(0.2) end)
			currentEmoteTrack = nil
		end
	end

	local function playCatalogEmote(animIdStr, labelName)
		stopEmote()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hum then return end

		local clean = animIdStr:gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then return end
		if clean:match("^%d+$") then clean = "rbxassetid://" .. clean end

		local anim = Instance.new("Animation")
		anim.AnimationId = clean

		local ok, track = pcall(function()
			local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
			return animator:LoadAnimation(anim)
		end)
		if ok and track then
			track.Priority = Enum.AnimationPriority.Action
			track.Looped = true
			track:Play(0.2)
			currentEmoteTrack = track
			showToast("Эмоция: " .. (labelName or clean), true)
		else
			showToast("Не удалось запустить анимацию", false)
		end
	end

	-- ==========================================
	-- ОПТИМИЗАЦИЯ (FPS BOOST)
	-- ==========================================
	CFG.Optimize = CFG.Optimize or false
	local optLight = nil
	local optFx = nil
	local optTex = nil
	local optTerrain = nil
	local optConn = nil

	local function optIsOurs(inst)
		if inst:IsDescendantOf(vFolder) then return true end
		-- Свои эффекты живут и вне vFolder: трейлы/аура в персонаже,
		-- постэффекты в Lighting. Любое имя с префиксом Opus — наше.
		local n = inst
		while n and n ~= game do
			local nm = n.Name
			if nm == "CharVisualExtras" or nm:sub(1, 4) == "Opus" then return true end
			n = n.Parent
		end
		return false
	end

	-- Лица персонажей: Decal на Head модели с Humanoid не трогаем.
	local function optIsFace(d)
		local p = d.Parent
		while p and p ~= workspace do
			if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then return true end
			p = p.Parent
		end
		return false
	end

	local function optApply()
		if optFx then return end
		optLight = {}
		optFx = {}
		optTex = {}
		local Lighting = game:GetService("Lighting")
		-- Тени — отдельная галочка: их снятие даёт больше всего FPS.
		if CFG.OptShadows ~= false then
			optLight.GlobalShadows = Lighting.GlobalShadows
			optLight.ShadowSoftness = Lighting.ShadowSoftness
			Lighting.GlobalShadows = false
			Lighting.ShadowSoftness = 0
		end
		-- Чужие частицы и постэффекты: свои эффекты (prefixed Opus) не трогаем.
		if CFG.OptFx ~= false then
			for _, ch in ipairs(Lighting:GetChildren()) do
				if ch:IsA("PostEffect") and not optIsOurs(ch) then
					optFx[ch] = ch.Enabled
					ch.Enabled = false
				elseif ch:IsA("Atmosphere") then
					optLight[ch] = ch.Density
					ch.Density = 0
				end
			end
		end
		-- Вода: волны гасим только своей галочкой.
		if CFG.OptWater ~= false then
			optTerrain = workspace:FindFirstChildOfClass("Terrain")
			if optTerrain then
				optLight.WaterWaveSize = optTerrain.WaterWaveSize
				optLight.WaterWaveSpeed = optTerrain.WaterWaveSpeed
				optTerrain.WaterWaveSize = 0
				optTerrain.WaterWaveSpeed = 0
			end
		end
		for _, d in ipairs(workspace:GetDescendants()) do
			if not optIsOurs(d) then
				if CFG.OptFx ~= false and (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire")
					or d:IsA("Sparkles") or d:IsA("Beam") or d:IsA("Trail")) then
					optFx[d] = d.Enabled
					d.Enabled = false
				elseif CFG.OptTex ~= false and (d:IsA("Texture") or d:IsA("Decal")) and not optIsFace(d) then
					optTex[d] = d.Transparency
					d.Transparency = 1
				end
			end
		end
		optConn = workspace.DescendantAdded:Connect(function(d)
			if not CFG.Optimize then return end
			task.defer(function()
				if not CFG.Optimize or not d.Parent or optIsOurs(d) then return end
				if CFG.OptFx ~= false and (d:IsA("ParticleEmitter") or d:IsA("Smoke") or d:IsA("Fire")
					or d:IsA("Sparkles") or d:IsA("Beam") or d:IsA("Trail")) then
					if optFx[d] == nil then
						optFx[d] = d.Enabled
						d.Enabled = false
					end
				elseif CFG.OptTex ~= false and (d:IsA("Texture") or d:IsA("Decal")) and not optIsFace(d) then
					if optTex[d] == nil then
						optTex[d] = d.Transparency
						d.Transparency = 1
					end
				end
			end)
		end)
	end

	local function optRestore()
		if optConn then
			optConn:Disconnect()
			optConn = nil
		end
		local Lighting = game:GetService("Lighting")
		if optLight then
			pcall(function()
				Lighting.GlobalShadows = optLight.GlobalShadows
				Lighting.ShadowSoftness = optLight.ShadowSoftness
			end)
			for ch, val in pairs(optLight) do
				if typeof(ch) == "Instance" and ch.Parent then
					pcall(function() ch.Density = val end)
				end
			end
			if optTerrain and optTerrain.Parent then
				pcall(function()
					optTerrain.WaterWaveSize = optLight.WaterWaveSize
					optTerrain.WaterWaveSpeed = optLight.WaterWaveSpeed
				end)
			end
		end
		if optFx then
			for inst, val in pairs(optFx) do
				if typeof(inst) == "Instance" and inst.Parent then
					pcall(function() inst.Enabled = val end)
				end
			end
		end
		if optTex then
			for inst, val in pairs(optTex) do
				if typeof(inst) == "Instance" and inst.Parent then
					pcall(function() inst.Transparency = val end)
				end
			end
		end
		optLight, optFx, optTex, optTerrain = nil, nil, nil, nil
	end

	_G.OpusOptimizeRestore = optRestore

	-- Пересборка оптимизации после смены под-галочек; мастер выключен — не делаем.
	_G.OpusOptReapply = function()
		if not CFG.Optimize then return end
		optRestore()
		optApply()
	end

	addCard(tabMisc, "Оптимизация", "Отключает тени, постэффекты, частицы и текстуры мира. Выключение возвращает всё назад.", "Optimize", function(on)
		if on then
			showToast("Оптимизация включена", true)
			optApply()
		else
			optRestore()
		end
	end)
	if CFG.Optimize then
		task.defer(optApply)
	end

	-- ==========================================
	-- КАРТОЧКИ И НАСТРОЙКИ ВО ВКЛАДКЕ «РАЗНОЕ»
	-- ==========================================
	addCard(tabMisc, "Wall Hop", "Позволяет взбираться и отпрыгивать даже от ровных стен (Зажать Пробел).", "WallHop")
	addCard(tabMisc, "Быстрый Рывок [Клавиша Q]", "Дальний мгновенный рывок вперёд со звуковым кольцом.", "SuperDash")
	addCard(tabMisc, "Antifling", "Не даёт рейдж-читерам выкинуть вас за карту.", "Antifling", function(on)
		if not on and _G.OpusAntiflingRestore then _G.OpusAntiflingRestore() end
	end)
addCard(tabMisc, "HP Counter", "Счётчик здоровья рядом со шкалой: точное число HP, цвет по проценту.", "HpCounter")
	addCard(tabMisc, "Растяжение экрана", "Растягивает экран через матрицу камеры без потери качества.", "ScreenStretch")
	addCard(tabMisc, "Car", "Добавляет управляемую машину с настраиваемой скоростью.", "SpawnCar", function(on)
		if on then buildCar() else destroyCar() end
	end)
	addCard(tabMisc, "Граффити в мире [Клавиша B]", "Ставит ваш стикер на любую стену или пол по нажатию B (G занят аимом).", "GraffitiMode")

	-- Anti-AFK: карточка включает VirtualUser, в гире — быстрый перезаход.
	addCard(tabMisc, "Anti-AFK", "Отвечает на простой кликом, чтобы сервер не кикал за AFK. В гире — мгновенный перезаход.", "AntiAfk", setAfk)
	-- Наблюдение: камера на игроке, N — следующий, после последнего — возврат к себе.
	addCard(tabMisc, "Наблюдение [Клавиша N]", "Камера следует за любым игроком сервера. N — следующий, после последнего — возврат к себе.", "Spectate", function(on)
		if on then specNext(1) else specStop() end
	end)
	-- Паника: одна кнопка выгружает клиент через штатный выгрузчик.
	addCard(tabMisc, "Паника [ПКМ — бинд]", "Одной кнопкой выгружает клиент и чистит все эффекты, не выходя из игры. Сам в выключенном состоянии не остаётся.", "Panic", function(on)
		if not on then return end
		CFG.Panic = false
		task.defer(function()
			if type(_G.OpusClientUnload) == "function" then pcall(_G.OpusClientUnload) end
		end)
	end)
	-- Масштаб меню: значение слайдера живёт в гире карточки.
	addCard(tabMisc, "Масштаб меню", "Уменьшает окно меню для ноутбуков и маленьких экранов. Процент — в гире карточки.", "MenuScale", function()
		UI.applyMenuScale()
	end)

	-- Сохранённые из прошлого запуска включённые модули: поднимаем обработчики.
	if CFG.AntiAfk then task.defer(function() setAfk(true) end) end
	if CFG.Spectate then task.defer(function() specNext(1) end) end

	-- Карточка настройки параметров (Скорость машины, Коэффициент растяжения, ID граффити)
local function OpusParamCardBuild()
		tabMisc.count += 1
		local paramCard = Instance.new("Frame", tabMisc.page)
		paramCard.LayoutOrder = tabMisc.count
		themeBg(paramCard, "card")
		corner(paramCard, 4)
		stroke(paramCard, THEME.stroke, 0.2, 1)

		local pmTitle = Instance.new("TextLabel", paramCard)
		pmTitle.Position = UDim2.fromOffset(10, 5)
		pmTitle.Size = UDim2.new(1, -20, 0, 15)
		pmTitle.BackgroundTransparency = 1
		pmTitle.Font = Enum.Font.GothamMedium
		pmTitle.TextSize = 11
		pmTitle.TextXAlignment = Enum.TextXAlignment.Left
		themeText(pmTitle, "text")
		pmTitle.Text = "Настройки: Скорость Car / Stretch / ID Граффити"

		local carSpdBox = Instance.new("TextBox", paramCard)
		carSpdBox.Position = UDim2.fromOffset(10, 25)
		carSpdBox.Size = UDim2.new(0.28, -4, 0, 22)
		themeBg(carSpdBox, "bgBottom")
		carSpdBox.Font = Enum.Font.GothamMedium
		carSpdBox.TextSize = 11
		themeText(carSpdBox, "accent")
		carSpdBox.PlaceholderText = "Car (95)"
		carSpdBox.ClearTextOnFocus = false
		carSpdBox.Text = tostring(CAR_SPEED)
		corner(carSpdBox, 3)

		local stretchBox = Instance.new("TextBox", paramCard)
		stretchBox.Position = UDim2.new(0.28, 8, 0, 25)
		stretchBox.Size = UDim2.new(0.28, -4, 0, 22)
		themeBg(stretchBox, "bgBottom")
		stretchBox.Font = Enum.Font.GothamMedium
		stretchBox.TextSize = 11
		themeText(stretchBox, "accent")
		stretchBox.PlaceholderText = "0.72"
		stretchBox.ClearTextOnFocus = false
		stretchBox.Text = tostring(STRETCH_RATIO)
		corner(stretchBox, 3)

		local grafIdBox = Instance.new("TextBox", paramCard)
		grafIdBox.Position = UDim2.new(0.56, 6, 0, 25)
		grafIdBox.Size = UDim2.new(0.44, -16, 0, 22)
		themeBg(grafIdBox, "bgBottom")
		grafIdBox.Font = Enum.Font.Gotham
		grafIdBox.TextSize = 10
		themeText(grafIdBox, "text")
		grafIdBox.PlaceholderText = "ID стикера..."
		grafIdBox.ClearTextOnFocus = false
		grafIdBox.Text = GRAFFITI_ID
		corner(grafIdBox, 3)

		bind(carSpdBox.FocusLost, function()
			local v = tonumber(carSpdBox.Text)
			if v then CAR_SPEED = math.clamp(v, 20, 450) end
			carSpdBox.Text = tostring(CAR_SPEED)
			CFG.CarSpeed = CAR_SPEED
			saveConfig()
		end)
		bind(stretchBox.FocusLost, function()
			local v = tonumber(stretchBox.Text)
			if v then STRETCH_RATIO = math.clamp(v, 0.4, 1.5) end
			stretchBox.Text = tostring(STRETCH_RATIO)
			CFG.StretchRatio = STRETCH_RATIO
			saveConfig()
		end)
		bind(grafIdBox.FocusLost, function()
			if grafIdBox.Text ~= "" then
				GRAFFITI_ID = grafIdBox.Text
				CFG.GraffitiId = GRAFFITI_ID
				saveConfig()
			end
		end)

		_G.OpusSetCarSpeed = function(v)
			CAR_SPEED = math.clamp(v, 20, 450)
			carSpdBox.Text = tostring(CAR_SPEED)
			CFG.CarSpeed = CAR_SPEED
			saveConfig()
		end
		_G.OpusSetStretch = function(v)
			STRETCH_RATIO = math.clamp(v, 0.4, 1.5)
			stretchBox.Text = tostring(STRETCH_RATIO)
			CFG.StretchRatio = STRETCH_RATIO
			saveConfig()
		end
		_G.OpusSetGraffitiId = function(raw)
			GRAFFITI_ID = raw
			grafIdBox.Text = raw
			CFG.GraffitiId = raw
			saveConfig()
		end
end
OpusParamCardBuild()

	-- Карточка Эмоций из каталога Roblox
	tabMisc.count += 1
	local emoteCard = Instance.new("Frame", tabMisc.page)
	emoteCard.LayoutOrder = tabMisc.count
	themeBg(emoteCard, "card")
	corner(emoteCard, 4)
	stroke(emoteCard, THEME.stroke, 0.2, 1)

	local emTitle = Instance.new("TextLabel", emoteCard)
	emTitle.Position = UDim2.fromOffset(10, 4)
	emTitle.Size = UDim2.new(1, -65, 0, 15)
	emTitle.BackgroundTransparency = 1
	emTitle.Font = Enum.Font.GothamMedium
	emTitle.TextSize = 11
	emTitle.TextXAlignment = Enum.TextXAlignment.Left
	themeText(emTitle, "text")
	emTitle.Text = "Эмоции Roblox (Без покупки)"

	local stopEmoteBtn = Instance.new("TextButton", emoteCard)
	stopEmoteBtn.Position = UDim2.new(1, -54, 0, 4)
	stopEmoteBtn.Size = UDim2.fromOffset(44, 16)
	themeBg(stopEmoteBtn, "bgBottom")
	stopEmoteBtn.Font = Enum.Font.GothamMedium
	stopEmoteBtn.TextSize = 9
	themeText(stopEmoteBtn, "sub")
	stopEmoteBtn.Text = "Стоп"
	corner(stopEmoteBtn, 3)
	stopEmoteBtn.MouseButton1Click:Connect(stopEmote)

	local emHolder = Instance.new("Frame", emoteCard)
	emHolder.Position = UDim2.fromOffset(10, 24)
	emHolder.Size = UDim2.new(1, -20, 0, 24)
	emHolder.BackgroundTransparency = 1
	local emLayout = Instance.new("UIListLayout", emHolder)
	emLayout.FillDirection = Enum.FillDirection.Horizontal
	emLayout.Padding = UDim.new(0, 4)

	for _, em in ipairs(EMOTE_PRESETS) do
		local b = Instance.new("TextButton", emHolder)
		b.Size = UDim2.new(1 / #EMOTE_PRESETS, -4, 1, 0)
		themeBg(b, "bgBottom")
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 9
		themeText(b, "accent")
		b.Text = em.name
		corner(b, 3)
		b.MouseButton1Click:Connect(function()
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local isR6 = hum and hum.RigType == Enum.HumanoidRigType.R6
			playCatalogEmote(isR6 and em.r6 or em.r15, em.name)
		end)
	end

	-- Обработка клавиш Q (Супер-рывок), B (Граффити) и Space (Wall Hop в цикле ниже)
	bind(UIS.InputBegan, function(inp, gpe)
		if gpe or UIS:GetFocusedTextBox() then return end
		if inp.KeyCode == Enum.KeyCode.Q then
			triggerSuperDash()
		elseif inp.KeyCode == Enum.KeyCode.B then
			-- G занят Aim (секция 4) и пользовательскими биндами, поэтому граффити на B.
			placeGraffitiSticker()
		elseif inp.KeyCode == Enum.KeyCode.N and CFG.Spectate then
			specNext(1)
		end
	end)

	-- ==========================================
	-- ГЛАВНЫЙ ЦИКЛ ЧАСТИ 5
	-- ==========================================
	local savedStretchFov = nil

	OPUS.tick(function()
		if not isAlive then return end
		local col = getVisualColor()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		-- 1. Wall Hop при зажатом Пробеле
		if CFG.WallHop and not UIS:GetFocusedTextBox() and UIS:IsKeyDown(Enum.KeyCode.Space) then
			tryWallHop()
		end

		-- 1.5 Spectate: раз в секунду проверяем цель; мертва/вышла — следующий.
		if os.clock() > specCheckAt then
			specCheckAt = os.clock() + 1
			if CFG.Spectate then
				local h = specSubject and specSubject.Character
					and specSubject.Character:FindFirstChildOfClass("Humanoid")
				if not h or h.Health <= 0 then
					specNext(1)
				elseif camera and camera.CameraSubject ~= h then
					camera.CameraSubject = h
				end
			elseif _G.OpusSpectating then
				specStop()
			end
		end

		-- 2. Машина (скорость + перекраска неоновых деталей)
		if CFG.SpawnCar then
			if not carModel or not carModel.Parent then
				buildCar()
			end
			if hum then
				hum.WalkSpeed = CAR_SPEED
			end
			for _, p in ipairs(carNeonParts) do
				if p and p.Parent then p.Color = col end
			end
		end

		-- 3. Имитация растяжения 4:3 через FOV.
		-- Исходная формула camera.CFrame * CFrame.new(... R11=STRETCH_RATIO ...) применялась
		-- КАЖДЫЙ кадр: матрица возводилась в степень и камера «схлопывалась»/дрейфовала.
		-- Roblox не даёт менять aspect ratio из LocalScript, поэтому безопасный аналог —
		-- плавный широкий FOV с обязательным возвратом при выключении.
		if CFG.ScreenStretch and camera then
			if savedStretchFov == nil then savedStretchFov = camera.FieldOfView end
			local targetFov = math.clamp(DEFAULT_FOV / STRETCH_RATIO, 60, 120)
			camera.FieldOfView = camera.FieldOfView + (targetFov - camera.FieldOfView) * 0.18
		elseif savedStretchFov ~= nil then
			if camera then camera.FieldOfView = savedStretchFov end
			savedStretchFov = nil
		end
	end)

	bind(player.CharacterAdded, function()
		task.wait(0.5)
		if CFG.SpawnCar then buildCar() end
	end)

	-- Новая вкладка создана ПОСЛЕ Части 1, поэтому первичный проход биндов её не покрыл.
	if type(_G.OpusAttachBindToCard) == "function" then
		for _, ch in ipairs(tabMisc.page:GetChildren()) do
			_G.OpusAttachBindToCard(ch)
		end
		bind(tabMisc.page.ChildAdded, function(ch)
			task.defer(_G.OpusAttachBindToCard, ch)
		end)
	end

	-- Стартовое применение сохранённого спорткара и чистая выгрузка Части 5.
	if CFG.SpawnCar and player.Character then buildCar() end
	_G.OpusPart5Unload = function()
		destroyCar()
		stopEmote()
		for part in pairs(savedCollide) do
			if part and part.Parent then part.CanCollide = true end
		end
		table.clear(savedCollide)
		if savedStretchFov ~= nil and camera then camera.FieldOfView = savedStretchFov end
		savedStretchFov = nil
		if _G.OpusSpectating then specStop() end
		table.clear(_G.OpusPlacedGraffiti)
	end
end
OpusPart5Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 6: МУЗЫКА (СЕЙЧАС ИГРАЕТ + 3D ТЕКСТ В 1-М ЛИЦЕ + ФАЙЛЫ), ЧАТ КЛИЕНТОВ И СИНХРОНИЗАЦИЯ
-- ==========================================
local function OpusPart6Build()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	CFG.NowPlayingWidget = CFG.NowPlayingWidget or false
	CFG.SongLyrics = CFG.SongLyrics or false
	CFG.ClientSync = (CFG.ClientSync == nil) and true or CFG.ClientSync
	CFG.ChatNotifications = (CFG.ChatNotifications == nil) and true or CFG.ChatNotifications
	CFG.ChatRainbowNick = CFG.ChatRainbowNick or false
	CFG.ChatStarNick = CFG.ChatStarNick or false

	local p6Folder = Instance.new("Folder", vFolder)
	p6Folder.Name = "OpusPart6SyncAndLyrics"

	-- ==========================================
	-- 1. МУЗЫКА: ИСПРАВЛЕНИЕ ФАЙЛОВ, «СЕЙЧАС ИГРАЕТ…» И ТЕКСТ ПЕСНИ (2D + 3D В 1-М ЛИЦЕ)
	-- ==========================================
	-- Поддержка добавления локальных аудиофайлов (.mp3 / .ogg / .wav) через getcustomasset / getsynasset
	local customAssetFn = getcustomasset or getsynasset
	if pathInput then
		pathInput.PlaceholderText = "ID, путь (workspace.Sound) или файл (song.mp3)..."
	end

	-- Кнопка быстрого добавления локального файла во вкладке «Музыка»
	if tabMusic then
		tabMusic.count = (tabMusic.count or 4) + 1
		local fileCard = Instance.new("TextButton", tabMusic.page)
		fileCard.LayoutOrder = tabMusic.count
		themeBg(fileCard, "card")
		fileCard.AutoButtonColor = false
		fileCard.Text = ""
		corner(fileCard, 4)
		stroke(fileCard, THEME.stroke, 0.25, 1)

		local fTitle = Instance.new("TextLabel", fileCard)
		fTitle.Position = UDim2.fromOffset(10, 7)
		fTitle.Size = UDim2.new(1, -20, 0, 16)
		fTitle.BackgroundTransparency = 1
		fTitle.Font = Enum.Font.GothamMedium
		fTitle.TextSize = 12
		fTitle.TextXAlignment = Enum.TextXAlignment.Left
		themeText(fTitle, "text")
		fTitle.Text = "+ Загрузить трек из файла (.mp3 / .ogg)"

		local fDesc = Instance.new("TextLabel", fileCard)
		fDesc.Position = UDim2.fromOffset(10, 24)
		fDesc.Size = UDim2.new(1, -20, 0, 26)
		fDesc.BackgroundTransparency = 1
		fDesc.Font = Enum.Font.Gotham
		fDesc.TextSize = 10
		fDesc.TextWrapped = true
		fDesc.TextXAlignment = Enum.TextXAlignment.Left
		themeText(fDesc, "sub")
		fDesc.Text = "Впиши имя файла в поле выше и нажми сюда для загрузки."

		fileCard.MouseButton1Click:Connect(function()
			local raw = pathInput and pathInput.Text:gsub("^%s+", ""):gsub("%s+$", "") or ""
			if raw == "" then
				showToast("Впиши путь к файлу в поле!", false)
				return
			end
			local assetUrl = raw
			if customAssetFn then
				local ok, res = pcall(customAssetFn, raw)
				if ok and res then assetUrl = res end
			elseif not raw:find("^rbxassetid://") and not raw:find("^rbxasset://") then
				assetUrl = "rbxasset://" .. raw
			end

			local cName = (nameInput and nameInput.Text ~= "") and nameInput.Text or ("File: " .. raw)
			table.insert(playlist, {name = cName, path = assetUrl})
			if pathInput then pathInput.Text = "" end
			if nameInput then nameInput.Text = "" end
			if rebuildPlaylistUI then rebuildPlaylistUI() end
			if musicSound then
				musicSound.SoundId = assetUrl
				musicSound:Play()
				-- Синхронизируем состояние плеера: иначе PLAY/номер/название
				-- остаются от предыдущего трека.
				currentIndex = #playlist
				isPlaying = true
				UI.btnPlay.Text = "PAUSE"
				UI.trackTitleLbl.Text = string.format("%02d. %s", currentIndex, cName)
			end
			showToast("Файл добавлен: " .. cName, true)
		end)
	end

	-- Виджет «Сейчас играет…» (сверху экрана под вотермаркой)
	local nowPlayingFrame = Instance.new("Frame", gui)
	nowPlayingFrame.Position = UDim2.fromOffset(12, 44)
	nowPlayingFrame.Size = UDim2.fromOffset(235, 36)
	themeBg(nowPlayingFrame, "bgBottom")
	nowPlayingFrame.BackgroundTransparency = 0.05
	nowPlayingFrame.Visible = CFG.NowPlayingWidget
	corner(nowPlayingFrame, 4)
	local npStroke = stroke(nowPlayingFrame, THEME.stroke, 0.15, 1)
	UI.makeHudDraggable(nowPlayingFrame, "NpX", "NpY")

	local npBar = Instance.new("Frame", nowPlayingFrame)
	npBar.Size = UDim2.new(0, 2, 1, 0)
	themeBg(npBar, "accent")
	npBar.BorderSizePixel = 0

	local npHeader = Instance.new("TextLabel", nowPlayingFrame)
	npHeader.Position = UDim2.fromOffset(10, 4)
	npHeader.Size = UDim2.new(1, -16, 0, 12)
	npHeader.BackgroundTransparency = 1
	npHeader.Font = Enum.Font.Gotham
	npHeader.TextSize = 9
	npHeader.TextXAlignment = Enum.TextXAlignment.Left
	themeText(npHeader, "sub")
	npHeader.Text = "Сейчас играет..."

	local npTrack = Instance.new("TextLabel", nowPlayingFrame)
	npTrack.Position = UDim2.fromOffset(10, 16)
	npTrack.Size = UDim2.new(1, -16, 0, 16)
	npTrack.BackgroundTransparency = 1
	npTrack.Font = Enum.Font.GothamMedium
	npTrack.TextSize = 11
	npTrack.TextXAlignment = Enum.TextXAlignment.Left
	npTrack.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(npTrack, "text")
	npTrack.Text = "Нет активного трека"

	-- Текст трека (2D на экране и 3D в мире при виде от 1-го лица)
	local LYRICS_LINES = {
		"♪ Opus Client v4.0 — Audio Stream ♪",
		"Синхронизация ритма и визуальных потоков...",
		"Ночной город светится неоновыми огнями",
		"Скорость за гранью — летим сквозь матрицу",
		"Чистый звук, плавный стиль, полный контроль",
		"♪ . . . ♪",
	}

	local lyrics2D = Instance.new("TextLabel", gui)
	lyrics2D.AnchorPoint = Vector2.new(0.5, 1)
	lyrics2D.Position = UDim2.new(0.5, 0, 1, -125)
	lyrics2D.Size = UDim2.fromOffset(500, 32)
	lyrics2D.BackgroundTransparency = 1
	lyrics2D.Font = Enum.Font.GothamBold
	lyrics2D.TextSize = 16
	lyrics2D.TextStrokeTransparency = 0.2
	themeText(lyrics2D, "text")
	lyrics2D.Text = ""
	lyrics2D.Visible = false

	-- 3D-панель текста песни в мире (появляется перед игроком при виде от первого лица)
	local lyrics3DPart = Instance.new("Part", p6Folder)
	lyrics3DPart.Size = Vector3.new(6.5, 1.4, 0.05)
	lyrics3DPart.Anchored, lyrics3DPart.CanCollide, lyrics3DPart.CanQuery = true, false, false
	lyrics3DPart.Transparency = 1

	local lyrics3DGui = Instance.new("SurfaceGui", lyrics3DPart)
	lyrics3DGui.Face = Enum.NormalId.Back
	lyrics3DGui.CanvasSize = Vector2.new(650, 140)
	lyrics3DGui.LightInfluence = 0
	lyrics3DGui.AlwaysOnTop = true
	lyrics3DGui.Enabled = false

	local lyrics3DBox = Instance.new("Frame", lyrics3DGui)
	lyrics3DBox.Size = UDim2.fromScale(1, 1)
	themeBg(lyrics3DBox, "bgBottom")
	lyrics3DBox.BackgroundTransparency = 0.25
	corner(lyrics3DBox, 10)
	local l3dStroke = stroke(lyrics3DBox, THEME.accent, 0.15, 2)

	local lyrics3DLabel = Instance.new("TextLabel", lyrics3DBox)
	lyrics3DLabel.Size = UDim2.fromScale(1, 1)
	lyrics3DLabel.BackgroundTransparency = 1
	lyrics3DLabel.Font = Enum.Font.GothamBold
	lyrics3DLabel.TextSize = 32
	lyrics3DLabel.TextWrapped = true
	themeText(lyrics3DLabel, "text")
	lyrics3DLabel.Text = ""

	if tabMusic then
		addCard(tabMusic, "Сейчас играет...", "Отображает виджет с информацией о текущей песне на экране.", "NowPlayingWidget", function(on)
			nowPlayingFrame.Visible = on
		end)
		addCard(tabMusic, "Текст трека", "Показывает текст песни (от 1-го лица текст парит прямо в мире).", "SongLyrics", function(on)
			if not on then
				lyrics2D.Visible = false
				lyrics3DGui.Enabled = false
			end
		end)

		-- Поле для ввода своего текста песни
		tabMusic.count += 1
		local customLyricsCard = Instance.new("Frame", tabMusic.page)
		customLyricsCard.LayoutOrder = tabMusic.count
		themeBg(customLyricsCard, "card")
		corner(customLyricsCard, 4)
		stroke(customLyricsCard, THEME.stroke, 0.25, 1)

		local clTitle = Instance.new("TextLabel", customLyricsCard)
		clTitle.Position = UDim2.fromOffset(10, 5)
		clTitle.Size = UDim2.new(1, -20, 0, 15)
		clTitle.BackgroundTransparency = 1
		clTitle.Font = Enum.Font.GothamMedium
		clTitle.TextSize = 11
		clTitle.TextXAlignment = Enum.TextXAlignment.Left
		themeText(clTitle, "text")
		clTitle.Text = "Свой текст песни (через запятую или |)"

		local clInput = Instance.new("TextBox", customLyricsCard)
		clInput.Position = UDim2.fromOffset(10, 24)
		clInput.Size = UDim2.new(1, -20, 0, 22)
		themeBg(clInput, "bgBottom")
		clInput.Font = Enum.Font.Gotham
		clInput.TextSize = 10
		themeText(clInput, "accent")
		clInput.PlaceholderText = "Строка 1 | Строка 2 | Строка 3..."
		clInput.PlaceholderColor3 = THEME.sub
		clInput.ClearTextOnFocus = false
		clInput.Text = ""
		corner(clInput, 3)

		bind(clInput.FocusLost, function()
			local raw = clInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
			if raw ~= "" then
				local newLines = {}
				for part in raw:gmatch("[^|,]+") do
					table.insert(newLines, part:gsub("^%s+", ""):gsub("%s+$", ""))
				end
				if #newLines > 0 then
					LYRICS_LINES = newLines
					showToast("Текст песни обновлён (" .. #newLines .. " стр.)", true)
				end
			end
		end)
	end

	-- ==========================================
	-- 2. РАЗДЕЛ «ЧАТ» (ЧАТ ПОЛЬЗОВАТЕЛЕЙ КЛИЕНТА, НИКИ, ЗВЁЗДОЧКИ, РАДУГА, ОНЛАЙН)
	-- ==========================================
	local tabChat = tabs["Чат"] or createTab("Чат", "")
	if tabChat.page:FindFirstChildOfClass("UIGridLayout") then
		tabChat.page:FindFirstChildOfClass("UIGridLayout"):Destroy()
	end

	local chatNickColor = (CFG.ChatNickR and Color3.fromRGB(CFG.ChatNickR, CFG.ChatNickG, CFG.ChatNickB)) or THEME.accent
	local chatMessages = {}
	local rainbowNickLabels = {}

	-- Верхняя панель чата (Онлайн + Настройки ника + Очистка)
	local chatTopBar = Instance.new("Frame", tabChat.page)
	chatTopBar.Size = UDim2.new(1, 0, 0, 62)
	themeBg(chatTopBar, "card")
	corner(chatTopBar, 4)
	stroke(chatTopBar, THEME.stroke, 0.2, 1)

	local onlineLbl = Instance.new("TextLabel", chatTopBar)
	onlineLbl.Position = UDim2.fromOffset(10, 6)
	onlineLbl.Size = UDim2.fromOffset(210, 16)
	onlineLbl.BackgroundTransparency = 1
	onlineLbl.Font = Enum.Font.GothamMedium
	onlineLbl.TextSize = 11
	onlineLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(onlineLbl, "text")
	onlineLbl.Text = "В сети: 1 игроков"

	local function makeChatToggleBtn(text, pos, size, initVal, callback)
		local b = Instance.new("TextButton", chatTopBar)
		b.Position = pos
		b.Size = size
		b.BackgroundColor3 = initVal and THEME.accent or THEME.bgBottom
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 10
		themeText(b, "text")
		b.Text = text
		corner(b, 3)
		stroke(b, THEME.stroke, 0.3, 1)
		local state = initVal
		b.MouseButton1Click:Connect(function()
			state = not state
			b.BackgroundColor3 = state and THEME.accent or THEME.bgBottom
			playSound(state)
			callback(state)
			saveConfig()
		end)
		return b
	end

	makeChatToggleBtn("★ Звёзды", UDim2.new(1, -245, 0, 5), UDim2.fromOffset(58, 20), CFG.ChatStarNick, function(v)
		CFG.ChatStarNick = v
	end)
	makeChatToggleBtn("RGB Ник", UDim2.new(1, -182, 0, 5), UDim2.fromOffset(58, 20), CFG.ChatRainbowNick, function(v)
		CFG.ChatRainbowNick = v
	end)
	makeChatToggleBtn("Уведомл.", UDim2.new(1, -119, 0, 5), UDim2.fromOffset(58, 20), CFG.ChatNotifications, function(v)
		CFG.ChatNotifications = v
	end)

	local clearChatBtn = Instance.new("TextButton", chatTopBar)
	clearChatBtn.Position = UDim2.new(1, -56, 0, 5)
	clearChatBtn.Size = UDim2.fromOffset(48, 20)
	themeBg(clearChatBtn, "bgBottom")
	clearChatBtn.Font = Enum.Font.GothamMedium
	clearChatBtn.TextSize = 10
	themeText(clearChatBtn, "sub")
	clearChatBtn.Text = "Очист."
	corner(clearChatBtn, 3)
	stroke(clearChatBtn, THEME.stroke, 0.3, 1)

	-- Палитра выбора цвета ника
	local nickColorTitle = Instance.new("TextLabel", chatTopBar)
	nickColorTitle.Position = UDim2.fromOffset(10, 34)
	nickColorTitle.Size = UDim2.fromOffset(70, 20)
	nickColorTitle.BackgroundTransparency = 1
	nickColorTitle.Font = Enum.Font.Gotham
	nickColorTitle.TextSize = 10
	nickColorTitle.TextXAlignment = Enum.TextXAlignment.Left
	themeText(nickColorTitle, "sub")
	nickColorTitle.Text = "Цвет ника:"

	local NICK_PALETTE = {
		Color3.fromRGB(110, 145, 255),
		Color3.fromRGB(56, 189, 248),
		Color3.fromRGB(52, 211, 153),
		Color3.fromRGB(245, 158, 11),
		Color3.fromRGB(239, 68, 68),
		Color3.fromRGB(192, 132, 252),
		Color3.fromRGB(244, 114, 182),
		Color3.fromRGB(250, 250, 252),
	}

	for idx, c in ipairs(NICK_PALETTE) do
		local sw = Instance.new("TextButton", chatTopBar)
		sw.Position = UDim2.fromOffset(75 + (idx - 1) * 24, 35)
		sw.Size = UDim2.fromOffset(18, 18)
		sw.BackgroundColor3 = c
		sw.Text = ""
		corner(sw, 3)
		sw.MouseButton1Click:Connect(function()
			chatNickColor = c
			CFG.ChatRainbowNick = false
			CFG.ChatNickR = math.floor(c.R * 255)
			CFG.ChatNickG = math.floor(c.G * 255)
			CFG.ChatNickB = math.floor(c.B * 255)
			saveConfig()
			playSound(true)
			showToast("Цвет ника выбран", true)
		end)
	end

	-- Лента сообщений
	local chatLog = Instance.new("ScrollingFrame", tabChat.page)
	chatLog.Position = UDim2.fromOffset(0, 68)
	chatLog.Size = UDim2.new(1, 0, 1, -104)
	themeBg(chatLog, "card")
	chatLog.BorderSizePixel = 0
	chatLog.ScrollBarThickness = 2
	themeScroll(chatLog, "accent")
	chatLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
	chatLog.CanvasSize = UDim2.new()
	corner(chatLog, 4)
	stroke(chatLog, THEME.stroke, 0.2, 1)

	local chatPad = Instance.new("UIPadding", chatLog)
	chatPad.PaddingTop = UDim.new(0, 6)
	chatPad.PaddingBottom = UDim.new(0, 6)
	chatPad.PaddingLeft = UDim.new(0, 8)
	chatPad.PaddingRight = UDim.new(0, 8)

	local chatLogLayout = Instance.new("UIListLayout", chatLog)
	chatLogLayout.Padding = UDim.new(0, 4)
	chatLogLayout.SortOrder = Enum.SortOrder.LayoutOrder

	-- Нижняя строка ввода сообщения
	local chatBottom = Instance.new("Frame", tabChat.page)
	chatBottom.Position = UDim2.new(0, 0, 1, -30)
	chatBottom.Size = UDim2.new(1, 0, 0, 28)
	chatBottom.BackgroundTransparency = 1

	local chatInput = Instance.new("TextBox", chatBottom)
	chatInput.Size = UDim2.new(1, -84, 1, 0)
	themeBg(chatInput, "card")
	chatInput.Font = Enum.Font.Gotham
	chatInput.TextSize = 11
	chatInput.TextXAlignment = Enum.TextXAlignment.Left
	themeText(chatInput, "text")
	chatInput.PlaceholderText = "Написать в чат клиентов (Enter)..."
	chatInput.PlaceholderColor3 = THEME.sub
	chatInput.ClearTextOnFocus = false
	chatInput.Text = ""
	corner(chatInput, 4)
	stroke(chatInput, THEME.stroke, 0.2, 1)
	local ciPad = Instance.new("UIPadding", chatInput)
	ciPad.PaddingLeft = UDim.new(0, 8)

	local chatSendBtn = Instance.new("TextButton", chatBottom)
	chatSendBtn.Position = UDim2.new(1, -78, 0, 0)
	chatSendBtn.Size = UDim2.fromOffset(78, 28)
	themeBg(chatSendBtn, "accent")
	chatSendBtn.Font = Enum.Font.GothamMedium
	chatSendBtn.TextSize = 11
	chatSendBtn.TextColor3 = contrastText(THEME.accent)
	chatSendBtn.Text = "Отправить"
	corner(chatSendBtn, 4)
	UI.chatSendBtn = chatSendBtn

	local msgOrder = 0
	local function appendChatMessage(senderName, text, nickCol, isRainbow, hasStars, fromOther)
		msgOrder += 1
		local row = Instance.new("Frame", chatLog)
		row.LayoutOrder = msgOrder
		row.Size = UDim2.new(1, 0, 0, 20)
		row.AutomaticSize = Enum.AutomaticSize.Y
		row.BackgroundTransparency = 1

		local displayNick = hasStars and ("★ " .. senderName .. " ★") or senderName
		local timeStr = os.date("%H:%M")

		local nickLbl = Instance.new("TextLabel", row)
		nickLbl.Size = UDim2.new(1, 0, 0, 18)
		nickLbl.AutomaticSize = Enum.AutomaticSize.Y
		nickLbl.BackgroundTransparency = 1
		nickLbl.Font = Enum.Font.GothamMedium
		nickLbl.TextSize = 11
		nickLbl.TextWrapped = true
		nickLbl.TextXAlignment = Enum.TextXAlignment.Left
		nickLbl.RichText = true
		nickLbl.TextColor3 = nickCol or THEME.accent

		local safeText = text:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		nickLbl.Text = string.format('<font color="#7D808A">[%s]</font> %s: <font color="#E6E8EE">%s</font>', timeStr, displayNick, safeText)

		if isRainbow then
			table.insert(rainbowNickLabels, nickLbl)
		end

		table.insert(chatMessages, row)
		task.defer(function()
			if chatLog and chatLog.Parent then
				chatLog.CanvasPosition = Vector2.new(0, 99999)
			end
		end)

		if fromOther and CFG.ChatNotifications then
			showToast("Чат [" .. displayNick .. "]", true)
		end
	end

	clearChatBtn.MouseButton1Click:Connect(function()
		for _, r in ipairs(chatMessages) do
			if r and r.Parent then r:Destroy() end
		end
		table.clear(chatMessages)
		table.clear(rainbowNickLabels)
		showToast("Чат очищен", false)
	end)

	-- Реальная отправка в чат игры: сторонние клиенты получают сообщение через
	-- обычный chat-канал, а не через локальный StringValue.
	local TextChatService = game:GetService("TextChatService")
	local legacyChatEvents = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")

	-- Канал чата ищем динамически: имя RBXGeneral есть не в каждой игре.
	local chatChannel = nil
	local function resolveChatChannel()
		if chatChannel and chatChannel.Parent then return chatChannel end
		chatChannel = nil
		if TextChatService.ChatVersion ~= Enum.ChatVersion.TextChatService then return nil end
		local channels = TextChatService:FindFirstChild("TextChannels")
		if not channels then return nil end
		local fallback = nil
		for _, ch in ipairs(channels:GetChildren()) do
			if ch:IsA("TextChannel") then
				if ch.Name == "RBXGeneral" then chatChannel = ch; return ch end
				fallback = fallback or ch
			end
		end
		chatChannel = fallback
		return fallback
	end

	local function sendRealChat(text)
		if type(text) ~= "string" or text == "" then return false end
		local channel = resolveChatChannel()
		if channel then
			local ok = pcall(function() channel:SendAsync(text) end)
			if ok then return true end
		end
		local say = legacyChatEvents and legacyChatEvents:FindFirstChild("SayMessageRequest")
		if not say then return false end
		return pcall(function() say:FireServer(text, "All") end)
	end

	local function sendMyChatMessage()
		local msg = chatInput.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if msg == "" then return end
		chatInput.Text = ""

		appendChatMessage(player.DisplayName, msg, chatNickColor, CFG.ChatRainbowNick, CFG.ChatStarNick, false)
		playSound(true)
		task.spawn(sendRealChat, msg)
	end

	chatSendBtn.MouseButton1Click:Connect(sendMyChatMessage)
	bind(chatInput.FocusLost, function(enterPressed)
		if enterPressed then sendMyChatMessage() end
	end)

	-- syncFeed перехватывает служебные токены синхронизации до вывода в чат.
	local syncFeed

	local function attachIncomingChat(plr)
		bind(plr.Chatted, function(msg)
			if plr == player then return end
			if syncFeed and syncFeed(plr, msg) then return end
			appendChatMessage(plr.DisplayName, msg, THEME.accent2, false, false, true)
		end)
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then attachIncomingChat(plr) end
	end
	bind(Players.PlayerAdded, function(plr) attachIncomingChat(plr) end)

	appendChatMessage("Opus System", "Чат клиентов активен. Выберите цвет ника, RGB или ★ сверху.", THEME.accent, false, true, false)

	-- ==========================================
	-- 3. СИНХРОНИЗАЦИЯ КЛИЕНТОВ
	-- Клиентские правки не реплицируются между игроками, поэтому состояние
	-- передаётся коротким ASCII-токеном: через общий файл исполнителя на этом
	-- же ПК и через обычный чат игры (для игроков на других машинах).
	-- ==========================================
	local syncedVisualsFolder = Instance.new("Folder", p6Folder)
	syncedVisualsFolder.Name = "SyncedPlayersFX"

	local syncState = {}      -- [userId] = state
	local syncHolders = {}    -- [character] = Folder
	local syncHolderKey = {}  -- [character] = key
	local syncRx = 0          -- сколько токенов принято (диагностика)
	local syncTx = 0          -- сколько токенов отправлено в чат (диагностика)
	local syncSendToken      -- назначается ниже: повторная отправка после приёма
	local syncLastRxAt = 0

	local HEAD_LIST = {"Нимб", "Шляпа", "Корона", "Рога"}
	local WING_LIST = {"Ангел", "Тьма", "Свет", "Демон"}
	local TRAIL_LIST = {"Неон", "Силуэт", "Дым", "Кристаллы"}
	local PET_LIST = {"Смайлик", "Заяц"}
	local AURA_LIST = {"Спираль", "Энергия", "Ореон"}

	local function listIndex(list, value)
		for i = 1, #list do
			if list[i] == value then return i end
		end
		return 1
	end

	local function buildSyncKey()
		local grafId = tostring(CFG.GraffitiId or ""):match("(%d+)%s*$") or "0"
		return table.concat({
			CFG.Headgear and "1" or "0", tostring(listIndex(HEAD_LIST, CFG.HeadType)),
			CFG.Wings and "1" or "0", tostring(listIndex(WING_LIST, CFG.WingType)),
			CFG.Trail and "1" or "0", tostring(listIndex(TRAIL_LIST, CFG.TrailType)),
			CFG.Pets and "1" or "0", tostring(listIndex(PET_LIST, CFG.PetType)),
			CFG.Aura and "1" or "0", tostring(listIndex(AURA_LIST, CFG.AuraType)),
			CFG.GraffitiMode and "1" or "0", grafId,
		}, " ")
	end

	-- Токен из обычных слов и цифр: фильтр чата Roblox не вырезает такой текст.
	-- Последнее поле — одноразовый номер, чтобы чат не счёл повторы спамом.
	local function buildSyncToken(key)
		return "OpusSync " .. player.UserId .. " " .. os.time() .. " " .. key .. " " .. math.random(1000, 9999)
	end

	local function parseSyncToken(msg)
		if type(msg) ~= "string" then return nil end
		local start = msg:find("OpusSync", 1, true)
		if not start then return nil end
		local f = {}
		for word in msg:sub(start):gmatch("[%w]+") do
			f[#f + 1] = word
		end
		if #f < 16 or f[1] ~= "OpusSync" then return nil end
		local uid, ts = tonumber(f[2]), tonumber(f[3])
		if not uid or not ts then return nil end
		return {
			uid = uid,
			ts = ts,
			key = table.concat(f, "|", 4, 15),
			headgear = f[4] == "1",
			headType = tonumber(f[5]) or 1,
			wings = f[6] == "1",
			wingType = tonumber(f[7]) or 1,
			trail = f[8] == "1",
			trailType = tonumber(f[9]) or 1,
			pets = f[10] == "1",
			petType = tonumber(f[11]) or 1,
			aura = f[12] == "1",
			auraType = tonumber(f[13]) or 1,
			graffiti = f[14] == "1",
			graffitiId = f[15] or "0",
		}
	end

	local function syncPart(parent, base, size, color, c0, shape, trans)
		local p = Instance.new("Part", parent)
		if shape then p.Shape = shape end
		p.Size = size
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = trans or 0
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless, p.CastShadow = true, false
		local w = Instance.new("Weld", p)
		w.Part0, w.Part1 = base, p
		w.C0 = c0 or CFrame.new()
		return p
	end

	local function syncBuildHead(holder, head, st, col)
		if not st.headgear then return end
		local t = st.headType
		if t == 1 then
			syncPart(holder, head, Vector3.new(0.1, 2.2, 2.2), col, CFrame.new(0, 1.45, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
		elseif t == 2 then
			for i = 1, 6 do
				local r = 3.0 - i * 0.42
				syncPart(holder, head, Vector3.new(0.08, r, r), col, CFrame.new(0, 0.75 + i * 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, 0.35)
			end
		elseif t == 3 then
			syncPart(holder, head, Vector3.new(0.18, 1.5, 1.5), col, CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, 0.05)
			for i = 1, 6 do
				local ang = (i / 6) * math.pi * 2
				syncPart(holder, head, Vector3.new(0.14, 0.45, 0.14), col, CFrame.new(math.cos(ang) * 0.68, 1.12, math.sin(ang) * 0.68) * CFrame.Angles(0, -ang, 0))
			end
		else
			for _, side in ipairs({-1, 1}) do
				for seg = 1, 5 do
					local tt = seg / 5
					local s = 0.26 * (1 - tt * 0.65)
					syncPart(holder, head, Vector3.new(s, 0.32, s), col,
						CFrame.new(side * (0.45 + tt * 0.55), 0.55 + tt * 0.95, -0.05 - tt * 0.25)
						* CFrame.Angles(math.rad(-15 * tt), 0, side * math.rad(-28 * tt)))
				end
			end
		end
	end

	local function syncBuildWings(holder, torso, st, col)
		if not st.wings then return end
		local t = st.wingType
		if t == 1 then
			for _, side in ipairs({-1, 1}) do
				for i = 1, 6 do
					syncPart(holder, torso, Vector3.new(0.08, 0.32, 2.5 - i * 0.28), col,
						CFrame.new(side * (0.35 + i * 0.32), 0.7 - i * 0.2, 0.6)
						* CFrame.Angles(0, side * math.rad(65), side * math.rad(18 - i * 7)), nil, 0.2)
				end
			end
		elseif t == 2 then
			for _, side in ipairs({-1, 1}) do
				for i = 1, 7 do
					syncPart(holder, torso, Vector3.new(0.1, 0.38, 3.0 - i * 0.32), Color3.fromRGB(18, 12, 25),
						CFrame.new(side * (0.4 + i * 0.34), 0.85 - i * 0.22, 0.65)
						* CFrame.Angles(0, side * math.rad(68), side * math.rad(22 - i * 8)), nil, 0.1)
					syncPart(holder, torso, Vector3.new(0.12, 0.08, 3.0 - i * 0.32), col,
						CFrame.new(side * (0.4 + i * 0.34), 1.03 - i * 0.22, 0.65)
						* CFrame.Angles(0, side * math.rad(68), side * math.rad(22 - i * 8)))
				end
			end
		elseif t == 3 then
			for _, side in ipairs({-1, 1}) do
				syncPart(holder, torso, Vector3.new(0.35, 0.35, 0.35), Color3.fromRGB(255, 250, 220),
					CFrame.new(side * 0.75, 0.4, 0.6), Enum.PartType.Ball, 0.1)
				for i = 1, 8 do
					syncPart(holder, torso, Vector3.new(0.06, 0.22, 3.3 - i * 0.3), Color3.fromRGB(255, 245, 200),
						CFrame.new(side * (0.5 + i * 0.3), 1.0 - i * 0.2, 0.6)
						* CFrame.Angles(0, side * math.rad(72), side * math.rad(28 - i * 7)), nil, 0.05)
				end
			end
		else
			for _, side in ipairs({-1, 1}) do
				for i = 1, 5 do
					local bone = syncPart(holder, torso, Vector3.new(0.12, 0.12, 2.6 - i * 0.3), col,
						CFrame.new(side * (0.45 + i * 0.35), 0.75 - i * 0.24, 0.65)
						* CFrame.Angles(0, side * math.rad(62), side * math.rad(-10 - i * 9)))
					syncPart(holder, bone, Vector3.new(0.04, 0.55, 2.4 - i * 0.3), Color3.fromRGB(30, 10, 15),
						CFrame.new(0, -0.28, 0), nil, 0.35)
				end
			end
		end
	end

	local function syncBuildTrail(holder, hrp, st, col)
		if not st.trail then return end
		local base = syncPart(holder, hrp, Vector3.new(0.15, 0.15, 0.15), col, CFrame.new(0, 0, 0), nil, 1)
		if st.trailType == 1 then
			local a0 = Instance.new("Attachment", base)
			a0.Position = Vector3.new(0, 1.5, 0)
			local a1 = Instance.new("Attachment", base)
			a1.Position = Vector3.new(0, -1.5, 0)
			local tr = Instance.new("Trail", holder)
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = CFG.TrailLife or 0.9
			tr.LightEmission = 1
			tr.FaceCamera = true
			tr.Transparency = NumberSequence.new(0.2, 1)
			tr.Color = ColorSequence.new(col, SECOND_COLOR)
		else
			local smoke = Instance.new("ParticleEmitter", base)
			smoke.Rate = 28
			smoke.Lifetime = NumberRange.new(0.7, 1.3)
			smoke.Speed = NumberRange.new(0.5, 1.5)
			smoke.SpreadAngle = Vector2.new(45, 45)
			smoke.LightEmission = 0.7
			smoke.Size = NumberSequence.new(1.0, 2.4)
			smoke.Transparency = NumberSequence.new(0.45, 1)
			smoke.Color = ColorSequence.new(col)
			if st.trailType == 2 then
				smoke.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			elseif st.trailType == 3 then
				smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
			else
				smoke.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				smoke.Size = NumberSequence.new(0.6, 1.4)
			end
		end
	end

	local function syncBuildPet(holder, hrp, st, col)
		if not st.pets then return end
		if st.petType == 1 then
			local ball = syncPart(holder, hrp, Vector3.new(1.8, 1.8, 1.8), Color3.fromRGB(255, 235, 40), CFrame.new(3.2, 2.2, 1.2), Enum.PartType.Ball)
			local gui = Instance.new("SurfaceGui", ball)
			gui.Face = Enum.NormalId.Front
			local lbl = Instance.new("TextLabel", gui)
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBlack
			lbl.Text = ":)"
			lbl.TextScaled = true
			lbl.TextColor3 = Color3.new(0, 0, 0)
			lbl.Rotation = 90
			for _, side in ipairs({-1, 1}) do
				syncPart(holder, ball, Vector3.new(0.1, 0.5, 1.2), Color3.new(1, 1, 1), CFrame.new(side * 1.1, 0.2, 0), nil, 0.1)
			end
		else
			local body = syncPart(holder, hrp, Vector3.new(0.95, 0.8, 1.15), col, CFrame.new(-3.0, -1.8, 1.5), Enum.PartType.Ball, 0.05)
			syncPart(holder, body, Vector3.new(0.7, 0.7, 0.7), col, CFrame.new(0, 0.45, -0.45), Enum.PartType.Ball, 0.05)
			syncPart(holder, body, Vector3.new(0.16, 0.75, 0.22), col, CFrame.new(-0.2, 0.95, -0.4) * CFrame.Angles(math.rad(-10), 0, math.rad(8)), nil, 0.05)
			syncPart(holder, body, Vector3.new(0.16, 0.75, 0.22), col, CFrame.new(0.2, 0.95, -0.4) * CFrame.Angles(math.rad(-10), 0, math.rad(-8)), nil, 0.05)
			syncPart(holder, body, Vector3.new(0.32, 0.32, 0.32), col, CFrame.new(0, 0.1, 0.62), Enum.PartType.Ball, 0.05)
		end
	end

	local function syncBuildAura(holder, torso, st, col)
		if not st.aura then return end
		for i = 1, 8 do
			local ang = (i - 1) / 8 * math.pi * 2
			local orbCol = (st.auraType == 3) and Color3.fromRGB(255, 255, 255) or col
			syncPart(holder, torso, Vector3.new(0.28, 0.28, 0.28), orbCol,
				CFrame.new(math.cos(ang) * 2.6, math.sin(i * 1.3) * 1.2, math.sin(ang) * 2.6), Enum.PartType.Ball)
		end
	end

	local function syncBuildGraffiti(holder, torso, st)
		if not st.graffiti then return end
		local id = tostring(st.graffitiId or ""):match("^(%d+)$")
		if not id or id == "0" then return end
		local plate = syncPart(holder, torso, Vector3.new(1.5, 1.5, 0.06), Color3.fromRGB(0, 0, 0), CFrame.new(0, 0.1, -0.62), nil, 0.99)
		local decal = Instance.new("Decal", plate)
		decal.Face = Enum.NormalId.Front
		decal.Texture = "rbxassetid://" .. id
	end

	local function syncDropChar(char)
		local holder = syncHolders[char]
		if holder and holder.Parent then holder:Destroy() end
		syncHolders[char] = nil
		syncHolderKey[char] = nil
	end

	local function syncBuildFor(targetChar, st)
		if not targetChar or targetChar == player.Character then return end
		local head = targetChar:FindFirstChild("Head")
		local torso = targetChar:FindFirstChild("UpperTorso") or targetChar:FindFirstChild("Torso")
		local hrp = targetChar:FindFirstChild("HumanoidRootPart")
		if not head or not torso or not hrp then return end

		syncDropChar(targetChar)
		local holder = Instance.new("Folder", syncedVisualsFolder)
		holder.Name = targetChar.Name .. "_SyncFX"
		syncHolders[targetChar] = holder
		syncHolderKey[targetChar] = st.key

		local col = getVisualColor()
		syncBuildHead(holder, head, st, col)
		syncBuildWings(holder, torso, st, col)
		syncBuildTrail(holder, hrp, st, col)
		syncBuildPet(holder, hrp, st, col)
		syncBuildAura(holder, torso, st, col)
		syncBuildGraffiti(holder, torso, st)
	end

	local function syncApply(plr, st)
		if not plr or not st or st.uid ~= plr.UserId or st.uid == player.UserId then return end
		local prev = syncState[st.uid]
		if prev and prev.key == st.key then return end
		syncState[st.uid] = st
		syncRx += 1
		syncLastRxAt = os.clock()
		if not prev then
			print(string.format("[Opus] sync: принят токен от %s (ключ %s)", plr.Name, st.key))
			showToast("Sync: связь с " .. plr.DisplayName, true)
			-- Отвечаем своим токеном, чтобы второй клиент увидел нас без ожидания.
			task.delay(1.2, function()
				if CFG.ClientSync and syncSendToken then syncSendToken(true) end
			end)
		end
		if CFG.ClientSync and plr.Character then
			syncBuildFor(plr.Character, st)
		end
	end

	syncFeed = function(plr, msg)
		if not msg:find("OpusSync", 1, true) then return false end
		local st = parseSyncToken(msg)
		if st then syncApply(plr, st) end
		return true
	end

	-- Player.Chatted не приходит по чужим сообщениям в TextChatService:
	-- принимаем токены из MessageReceived.
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		bind(TextChatService.MessageReceived, function(message)
			local src = message.TextSource
			if not src then return end
			local plr = Players:GetPlayerByUserId(src.UserId)
			if not plr or plr == player then return end
			local st = parseSyncToken(message.Text)
			if st then
				syncApply(plr, st)
			elseif message.Text:find("OpusSync", 1, true) then
				-- Отфильтрованный или битый токен: глотаем, в чат его не выводим.
				return
			else
				appendChatMessage(plr.DisplayName, message.Text, THEME.accent2, false, false, true)
			end
		end)
	end

	local syncFileEnabled = type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"
	local syncChatEnabled = false
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		local channels = TextChatService:FindFirstChild("TextChannels")
		syncChatEnabled = channels ~= nil and channels:FindFirstChild("RBXGeneral") ~= nil
	else
		syncChatEnabled = legacyChatEvents ~= nil and legacyChatEvents:FindFirstChild("SayMessageRequest") ~= nil
	end
	local jobKey = tostring(game.JobId):gsub("[^%w]", "")
	local syncBusId = string.format("%d_%s", game.PlaceId, jobKey:sub(1, 10))
	local syncMyFile = string.format("OpusClient/sync_%s_%d.txt", syncBusId, player.UserId)

	local function syncWriteFile(token)
		if not syncFileEnabled then return end
		pcall(function()
			if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("OpusClient") then
				makefolder("OpusClient")
			end
			writefile(syncMyFile, token)
		end)
	end

	local function syncReadOneFile(path, expectedUid)
		local ok, data = pcall(readfile, path)
		if not ok or type(data) ~= "string" then return end
		local st = parseSyncToken(data)
		if not st or os.time() - st.ts > 20 then return end
		-- expectedUid == nil: обход всех файлов, uid берётся из токена.
		if expectedUid ~= nil and st.uid ~= expectedUid then return end
		local plr = Players:GetPlayerByUserId(st.uid)
		if plr and plr ~= player then syncApply(plr, st) end
	end

	local function syncReadFiles()
		if not syncFileEnabled then return end
		-- Основной путь: имя файла известно заранее, listfiles не нужен.
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local path = string.format("OpusClient/sync_%s_%d.txt", syncBusId, p.UserId)
				if isfile(path) then
					syncReadOneFile(path, p.UserId)
				end
			end
		end
		if type(listfiles) ~= "function" then return end
		local ok, files = pcall(listfiles, "OpusClient")
		if not ok or type(files) ~= "table" then return end
		for _, path in ipairs(files) do
			local name = path:match("([^\\/]+)$") or path
			if name:sub(1, 5) == "sync_" and path ~= syncMyFile then
				syncReadOneFile(path, nil)
			end
		end
	end

	local syncSendWarned = false
	local function syncSendChat(token)
		if #Players:GetPlayers() < 2 then return end
		task.spawn(function()
			local ok = sendRealChat(token)
			if ok then syncTx += 1 end
			if not ok and not syncSendWarned then
				syncSendWarned = true
				print("[Opus] sync: чат не принял токен — канал закрыт или фильтр блокирует")
				showToast("Sync: чат недоступен, работают файл и ручной обмен", false)
			end
		end)
	end

	-- Ручная отправка: карточка, статус и ответ на чужой токен.
	syncSendToken = function(burst)
		if not CFG.ClientSync then return false end
		local key = buildSyncKey()
		syncSendChat(buildSyncToken(key))
		if burst then
			task.delay(2, function()
				if CFG.ClientSync then syncSendChat(buildSyncToken(key)) end
			end)
			task.delay(5, function()
				if CFG.ClientSync then syncSendChat(buildSyncToken(key)) end
			end)
		end
		return true
	end
	_G.OpusSyncSend = function() return syncSendToken(true) end

	_G.OpusSyncStatus = function()
		local keys = {}
		for uid, st in pairs(syncState) do
			keys[#keys + 1] = string.format("%d:%s", uid, st.key)
		end
		local channel = resolveChatChannel()
		local lastRx = syncLastRxAt > 0 and string.format("%.0f с назад", os.clock() - syncLastRxAt) or "нет"
		local line = string.format(
			"игроков %d | файл %s | канал %s | отправлено %d | принято %d (%s) | %s",
			#Players:GetPlayers(),
			syncFileEnabled and "on" or "off",
			channel and channel.Name or "нет",
			syncTx,
			syncRx,
			lastRx,
			#keys > 0 and table.concat(keys, "  ") or "нет данных"
		)
		print("[Opus] sync status: " .. line)
		showToast("Sync: " .. line, syncRx > 0)
		return line
	end

	local tabMisc = tabs["Разное"] or tabCombat
	addCard(tabMisc, "Синхронизация", "Обмен аксессуарами между клиентами Opus: файл на одном ПК, чат между машинами.", "ClientSync", function(on)
		if on then
			local token = buildSyncToken(buildSyncKey())
			local before = syncRx
			syncWriteFile(token)
			syncReadFiles()
			syncSendToken(true)
			local channel = resolveChatChannel()
			print(string.format("[Opus] sync: файлы %s, канал %s, игроков %d",
				syncFileEnabled and "вкл" or "выкл",
				channel and channel.Name or "нет",
				#Players:GetPlayers()))
			showToast(string.format("Sync: файлы %s / канал %s", syncFileEnabled and "on" or "off", channel and channel.Name or "нет"), true)
			task.delay(7, function()
				if not CFG.ClientSync then return end
				if syncRx == before and #Players:GetPlayers() > 1 then
					showToast("Sync: токены не пришли. У второго клиента включите синхронизацию и ту же версию файла.", false)
				end
			end)
		else
			for char in pairs(syncHolders) do syncDropChar(char) end
			table.clear(syncState)
		end
	end)

	CFG.SyncDemoBtn = false
	addCard(tabMisc, "Синхр.: Тест на игроках/NPC", "Строит ваши аксессуары на всех персонажах рядом — проверка без второго клиента.", "SyncDemoBtn", function(on)
		if not on then return end
		refreshTrackedModels()
		local demo = parseSyncToken(buildSyncToken(buildSyncKey()))
		local count = 0
		if demo then
			demo.uid = 0
			for _, entry in ipairs(trackedModels) do
				if entry.model and entry.model.Parent then
					syncBuildFor(entry.model, demo)
					count += 1
				end
			end
		end
		showToast("Синхронизировано моделей: " .. count, count > 0)
		CFG.SyncDemoBtn = false
		refreshAllCards()
	end)

	CFG.SyncStatusBtn = false
	addCard(tabMisc, "Синхр.: Статус канала", "Печатает состояние обмена: игроки, файл, чат, принятые токены.", "SyncStatusBtn", function(on)
		if not on then return end
		if type(_G.OpusSyncStatus) == "function" then _G.OpusSyncStatus() end
		CFG.SyncStatusBtn = false
		refreshAllCards()
	end)

	-- ==========================================
	-- ГЛАВНЫЙ ЦИКЛ ЧАСТИ 6
	-- ==========================================
	local syncTimer = 0
	local syncLastKey, syncLastChat, syncLastWrite = nil, 0, 0
	OPUS.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local col = getVisualColor()
		local char = player.Character
		local head = char and char:FindFirstChild("Head")

		-- 1. Виджет «Сейчас играет…»
		if CFG.NowPlayingWidget then
			npBar.BackgroundColor3 = col
			local curItem = playlist and playlist[currentIndex]
			if isPlaying and curItem then
				npTrack.Text = string.format("▶ %s", curItem.name)
				npTrack.TextColor3 = col
			else
				npTrack.Text = "Пауза / Ожидание"
				themeText(npTrack, "text")
			end
		end

		-- 2. Текст трека (2D от 3-го лица / 3D в мире от 1-го лица)
		-- Крутится только пока музыка реально играет.
		if CFG.SongLyrics and isPlaying and #LYRICS_LINES > 0 then
			local lineIdx = (math.floor(now / 3.2) % #LYRICS_LINES) + 1
			local currentLine = LYRICS_LINES[lineIdx]
			local isFirstPerson = head and camera and ((camera.CFrame.Position - head.Position).Magnitude < 1.8)

			if isFirstPerson then
				-- В первом лице: текст появляется прямо в 3D-мире перед глазами
				lyrics2D.Visible = false
				lyrics3DGui.Enabled = true
				lyrics3DPart.CFrame = camera.CFrame * CFrame.new(0, 0.35, -5.5)
				lyrics3DLabel.Text = currentLine
				lyrics3DLabel.TextColor3 = col
				l3dStroke.Color = col
			else
				-- В третьем лице: аккуратные субтитры на экране
				lyrics3DGui.Enabled = false
				lyrics2D.Visible = true
				lyrics2D.Text = currentLine
				lyrics2D.TextColor3 = col
			end
		else
			lyrics2D.Visible = false
			lyrics3DGui.Enabled = false
		end

		-- 3. Радужные ники в чате
		if #rainbowNickLabels > 0 then
			for idx, lbl in ipairs(rainbowNickLabels) do
				if lbl and lbl.Parent then
					lbl.TextColor3 = Color3.fromHSV(((now * 0.35) + idx * 0.1) % 1, 0.75, 1)
				end
			end
		end

		-- 4. Синхронизация: обмен токенами и пересборка чужих аксессуаров
		syncTimer += dt
		if syncTimer >= 1.0 then
			syncTimer = 0
			local allPlrs = Players:GetPlayers()
			if CFG.ClientSync then
				local key = buildSyncKey()
				local token = buildSyncToken(key)
				local keyChanged = key ~= syncLastKey
				if keyChanged or now - syncLastWrite >= 4 then
					syncLastKey = key
					syncLastWrite = now
					syncWriteFile(token)
				end
				if keyChanged or now - syncLastChat >= 20 then
					syncLastChat = now
					syncSendChat(token)
				end
				syncReadFiles()
				for uid, st in pairs(syncState) do
					local plr = Players:GetPlayerByUserId(uid)
					if not plr or os.time() - st.ts > 60 then
						syncState[uid] = nil
					elseif plr.Character and syncHolderKey[plr.Character] ~= st.key then
						syncBuildFor(plr.Character, st)
					end
				end
			end
			for char in pairs(syncHolders) do
				if not char.Parent or not char:FindFirstChild("Head") then
					syncDropChar(char)
				end
			end
			local opusUsers = 1
			for uid in pairs(syncState) do
				if uid ~= player.UserId then opusUsers += 1 end
			end
			onlineLbl.Text = string.format("В сети: %d игр.  ·  Opus: %d", #allPlrs, math.min(opusUsers, #allPlrs))
		end
	end)

	-- Вкладка «Чат» создана после Части 1: подключаем ПКМ-бинды к её карточкам.
	if type(_G.OpusAttachBindToCard) == "function" then
		bind(tabChat.page.ChildAdded, function(ch)
			task.defer(_G.OpusAttachBindToCard, ch)
		end)
	end

	_G.OpusPart6Unload = function()
		lyrics2D.Visible = false
		lyrics3DGui.Enabled = false
		nowPlayingFrame.Visible = false
		syncedVisualsFolder:ClearAllChildren()
		table.clear(syncState)
		table.clear(syncHolders)
		table.clear(syncHolderKey)
		table.clear(chatMessages)
		table.clear(rainbowNickLabels)
		if syncFileEnabled and type(delfile) == "function" then pcall(delfile, syncMyFile) end
	end
end
OpusPart6Build()

-- ==========================================
-- 7. КРАСИВЫЙ ESP (ОТДЕЛЬНАЯ ФУНКЦИЯ)
-- ==========================================
local function OpusPart7ESP()
	CFG.BeautyESP = CFG.BeautyESP or false
	CFG.BeautyEspStyle = CFG.BeautyEspStyle or "Уголки"
	CFG.BeautyEspColor = CFG.BeautyEspColor or "#FF4D4D"
	CFG.BeautyEspAlpha = CFG.BeautyEspAlpha or 90
	CFG.BeautyEspRange = CFG.BeautyEspRange or 600
	CFG.BeautyEspHealth = (CFG.BeautyEspHealth == nil) and true or CFG.BeautyEspHealth
	CFG.BeautyEspNames = (CFG.BeautyEspNames == nil) and true or CFG.BeautyEspNames
	CFG.BeautyEspDist = (CFG.BeautyEspDist == nil) and true or CFG.BeautyEspDist
	CFG.BeautyEspSkeleton = (CFG.BeautyEspSkeleton == nil) and true or CFG.BeautyEspSkeleton
	CFG.BeautyEspGlow = (CFG.BeautyEspGlow == nil) and true or CFG.BeautyEspGlow

	local layer = Instance.new("ScreenGui")
	layer.Name = "OpusBeautyESP"
	layer.IgnoreGuiInset = true
	layer.ResetOnSpawn = false
	layer.DisplayOrder = 1
	local layerParent = playerGui
	if type(gethui) == "function" then
		pcall(function() layerParent = gethui() or playerGui end)
	end
	-- Старая копия слоя (в playerGui или gethui) убираем до создания новой.
	for _, holder in ipairs({ playerGui, layerParent }) do
		local old = holder and holder:FindFirstChild("OpusBeautyESP")
		if old then old:Destroy() end
	end
	layer.Parent = layerParent
	UI.beautyEspLayer = layer

	local cache = {}

	local function makeBar(parent, col)
		local f = Instance.new("Frame", parent)
		f.BackgroundColor3 = col
		f.BorderSizePixel = 0
		f.BackgroundTransparency = 0
		return f
	end

	local function setLine(f, a, b, thick, col, alpha)
		-- Якорь в центре: иначе начало отрезка уезжает на половину длины.
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local diff = b - a
		f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
		f.Size = UDim2.fromOffset(math.max(diff.Magnitude, 1), thick)
		f.Rotation = math.deg(math.atan2(diff.Y, diff.X))
		f.BackgroundColor3 = col
		f.BackgroundTransparency = alpha
		f.Visible = true
	end

	local function createEntry(model)
		local holder = Instance.new("Frame", layer)
		holder.BackgroundTransparency = 1
		holder.Visible = false

		local outline = Instance.new("Frame", holder)
		outline.BackgroundTransparency = 1
		outline.BorderSizePixel = 0
		local outlineStroke = stroke(outline, Color3.new(1, 1, 1), 0.6, 1)

		local corners = {}
		for i = 1, 4 do
			corners[i] = {h = makeBar(holder, Color3.new(1, 1, 1)), v = makeBar(holder, Color3.new(1, 1, 1))}
		end

		local hpBg = makeBar(holder, Color3.fromRGB(18, 18, 18))
		hpBg.BackgroundTransparency = 0.35
		local hpGrad = Instance.new("UIGradient", hpBg)
		hpGrad.Rotation = 90
		hpGrad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(185, 185, 185))
		local hpFill = makeBar(hpBg, Color3.new(1, 1, 1))

		local nameLbl = Instance.new("TextLabel", holder)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = 12
		nameLbl.TextColor3 = Color3.new(1, 1, 1)
		nameLbl.TextStrokeTransparency = 0.4
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd

		local infoLbl = Instance.new("TextLabel", holder)
		infoLbl.BackgroundTransparency = 1
		infoLbl.Font = Enum.Font.Gotham
		infoLbl.TextSize = 10
		infoLbl.TextColor3 = Color3.fromRGB(220, 220, 220)
		infoLbl.TextStrokeTransparency = 0.5
		infoLbl.TextXAlignment = Enum.TextXAlignment.Left

		local skel = {}
		for i = 1, 6 do
			skel[i] = makeBar(holder, Color3.new(1, 1, 1))
			skel[i].Visible = false
		end

		local headDot = Instance.new("Frame", holder)
		headDot.BackgroundColor3 = Color3.new(1, 1, 1)
		headDot.BorderSizePixel = 0
		corner(headDot, 20)

		local glow = Instance.new("Highlight", vFolder)
		glow.Name = "OpusBeautyGlow"
		glow.Adornee = model
		glow.FillTransparency = 0.82
		glow.OutlineTransparency = 1

		return {
			holder = holder, outline = outline, outlineStroke = outlineStroke,
			corners = corners, hpBg = hpBg, hpFill = hpFill,
			nameLbl = nameLbl, infoLbl = infoLbl, skel = skel,
			headDot = headDot, glow = glow,
		}
	end

	local function destroyEntry(model)
		local e = cache[model]
		if not e then return end
		if e.glow and e.glow.Parent then e.glow:Destroy() end
		if e.holder and e.holder.Parent then e.holder:Destroy() end
		cache[model] = nil
	end

	local function updateEntry(e, model, head, hum, root, col, alpha)
		local hPos, onScreen = camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.7, 0))
		local fPos = camera:WorldToViewportPoint(root.Position - Vector3.new(0, 2.5, 0))
		if not onScreen or hPos.Z <= 0 or fPos.Z <= 0 then
			e.holder.Visible = false
			e.glow.Enabled = false
			return
		end
		local top, bottom = hPos.Y, fPos.Y
		if bottom - top < 10 then
			e.holder.Visible = false
			e.glow.Enabled = false
			return
		end
		local boxH = bottom - top
		local boxW = boxH * 0.48
		local left = hPos.X - boxW / 2
		local right = left + boxW

		-- Сглаживание: рамка не дрожит при повороте камеры.
		if e.sx then
			left = e.sx + (left - e.sx) * 0.45
			top = e.sy + (top - e.sy) * 0.45
			boxW = e.sw + (boxW - e.sw) * 0.45
			boxH = e.sh + (boxH - e.sh) * 0.45
			right = left + boxW
			bottom = top + boxH
		end
		e.sx, e.sy, e.sw, e.sh = left, top, boxW, boxH

		local cornerSize = math.clamp(boxH * 0.14, 6, 16)
		local thick = math.clamp(boxH * 0.012, 1, 2)

		e.holder.Visible = true
		e.outline.Position = UDim2.fromOffset(left, top)
		e.outline.Size = UDim2.fromOffset(boxW, boxH)
		e.outlineStroke.Color = col
		e.outlineStroke.Transparency = alpha + 0.25
		e.outlineStroke.Thickness = 1

		local cornerAlpha = alpha
		local bracketStyle = CFG.BeautyEspStyle ~= "Рамка"
		e.outline.Visible = not bracketStyle
		for i = 1, 4 do
			local c = e.corners[i]
			local isRight = (i == 2 or i == 4)
			local isBottom = (i == 3 or i == 4)
			-- Горизонталь тянется от угла вдоль ближайшей стороны,
			-- вертикаль — от угла вниз/вверх по противоположному краю.
			local hx = isRight and (right - cornerSize) or left
			local hy = isBottom and (bottom - thick) or top
			local vx = isRight and (right - thick) or left
			local vy = isBottom and (bottom - cornerSize) or top
			c.h.Visible = bracketStyle
			c.v.Visible = bracketStyle
			c.h.BackgroundColor3 = col
			c.v.BackgroundColor3 = col
			c.h.BackgroundTransparency = cornerAlpha
			c.v.BackgroundTransparency = cornerAlpha
			c.h.Position = UDim2.fromOffset(hx, hy)
			c.h.Size = UDim2.fromOffset(cornerSize, thick)
			c.v.Position = UDim2.fromOffset(vx, vy)
			c.v.Size = UDim2.fromOffset(thick, cornerSize)
		end

		local hp = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
		e.hpBg.Visible = CFG.BeautyEspHealth
		e.hpBg.Position = UDim2.fromOffset(left - 6, top)
		e.hpBg.Size = UDim2.fromOffset(3, boxH)
		e.hpFill.Visible = CFG.BeautyEspHealth
		e.hpFill.AnchorPoint = Vector2.new(0, 1)
		e.hpFill.Position = UDim2.new(0, 0, 1, 0)
		e.hpFill.Size = UDim2.new(1, 0, hp, 0)
		e.hpFill.BackgroundColor3 = hp > 0.6 and Color3.fromRGB(85, 230, 120)
			or (hp > 0.3 and Color3.fromRGB(240, 200, 70) or Color3.fromRGB(240, 80, 80))

		e.nameLbl.Visible = CFG.BeautyEspNames
		e.nameLbl.Position = UDim2.fromOffset(left, top - 16)
		e.nameLbl.Size = UDim2.fromOffset(math.max(boxW, 90), 14)
		e.nameLbl.TextColor3 = col
		e.nameLbl.Text = model.Name

		local dist = (root.Position - camera.CFrame.Position).Magnitude
		local infoParts = {}
		if CFG.BeautyEspHealth then infoParts[#infoParts + 1] = math.ceil(hum.Health) .. " HP" end
		if CFG.BeautyEspDist then infoParts[#infoParts + 1] = math.floor(dist / 3.5) .. " m" end
		e.infoLbl.Visible = #infoParts > 0
		e.infoLbl.Position = UDim2.fromOffset(left, bottom + 2)
		e.infoLbl.Size = UDim2.fromOffset(math.max(boxW, 90), 13)
		e.infoLbl.Text = table.concat(infoParts, "   ·   ")

		local showSkel = CFG.BeautyEspSkeleton
		for i = 1, 6 do e.skel[i].Visible = showSkel end
		if showSkel then
			local cx = (left + right) / 2
			local shoulderY = top + boxH * 0.28
			local pelvisY = top + boxH * 0.62
			local skelAlpha = math.min(alpha + 0.15, 1)
			setLine(e.skel[1], Vector2.new(cx, top + boxH * 0.2), Vector2.new(cx, pelvisY), 1, col, skelAlpha)
			setLine(e.skel[2], Vector2.new(left + boxW * 0.26, shoulderY), Vector2.new(right - boxW * 0.26, shoulderY), 1, col, skelAlpha)
			setLine(e.skel[3], Vector2.new(left + boxW * 0.26, shoulderY), Vector2.new(left + boxW * 0.12, pelvisY), 1, col, skelAlpha)
			setLine(e.skel[4], Vector2.new(right - boxW * 0.26, shoulderY), Vector2.new(right - boxW * 0.12, pelvisY), 1, col, skelAlpha)
			setLine(e.skel[5], Vector2.new(cx, pelvisY), Vector2.new(left + boxW * 0.3, bottom), 1, col, skelAlpha)
			setLine(e.skel[6], Vector2.new(cx, pelvisY), Vector2.new(right - boxW * 0.3, bottom), 1, col, skelAlpha)
			e.headDot.Visible = true
			e.headDot.Position = UDim2.fromOffset(cx - boxH * 0.07, top + boxH * 0.08)
			e.headDot.Size = UDim2.fromOffset(boxH * 0.14, boxH * 0.14)
			e.headDot.BackgroundColor3 = col
			e.headDot.BackgroundTransparency = alpha
		else
			e.headDot.Visible = false
		end

		e.glow.Enabled = CFG.BeautyEspGlow
		e.glow.FillColor = col
	end

	OPUS.tick(function()
		if not isAlive then return end
		if not CFG.BeautyESP then
			for model in pairs(cache) do destroyEntry(model) end
			return
		end
		local col = hexToColor3(CFG.BeautyEspColor, Color3.fromRGB(255, 77, 77))
		local alpha = 1 - math.clamp(CFG.BeautyEspAlpha or 90, 0, 100) / 100
		local range = CFG.BeautyEspRange or 600
		local myChar = player.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local origin = myRoot and myRoot.Position or camera.CFrame.Position
		local seen = {}
		local count = 0
		for _, entry in ipairs(trackedModels) do
			local model, hum, head = entry.model, entry.hum, entry.head
			if count < 12 and model.Parent and hum.Parent and head.Parent and hum.Health > 0 then
				local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
				if root and (root.Position - origin).Magnitude <= range then
					seen[model] = true
					count += 1
					local data = cache[model]
					if not data then
						data = createEntry(model)
						cache[model] = data
					end
					updateEntry(data, model, head, hum, root, col, alpha)
				end
			end
		end
		for model in pairs(cache) do
			if not seen[model] then destroyEntry(model) end
		end
	end)

	local tabCombatBeauty = tabs["Бой и Мувмент"] or tabCombat
	addCard(tabCombatBeauty, "Красивый ESP", "Рамка с уголками, HP-бар, ник, дистанция и скелет. Не зависит от обычного ESP.", "BeautyESP", function(on)
		if not on then
			for model in pairs(cache) do destroyEntry(model) end
		end
	end)
end
OpusPart7ESP()

-- ==========================================
-- 8. ЦВЕТ МИРА: ТУМАН, ОБЛАКА, АТМОСФЕРА
-- ==========================================
local function OpusPart8World()
	CFG.WorldColor = CFG.WorldColor or false
	CFG.WorldColorHex = CFG.WorldColorHex or "#7C9BD6"
	CFG.WorldFogStart = CFG.WorldFogStart or 0
	CFG.WorldFogEnd = CFG.WorldFogEnd or 1400
	CFG.WorldBrightness = CFG.WorldBrightness or 2
	CFG.WorldHaze = CFG.WorldHaze or 2
	CFG.WorldDensity = CFG.WorldDensity or 0.3
	CFG.WorldClouds = (CFG.WorldClouds == nil) and true or CFG.WorldClouds
	CFG.WorldCloudCover = CFG.WorldCloudCover or 0.6

	local saved = nil

	local function worldColor()
		return hexToColor3(CFG.WorldColorHex, Color3.fromRGB(124, 155, 214))
	end

	local function applyWorldColor()
		if not saved then
			local atm = Lighting:FindFirstChildOfClass("Atmosphere")
			-- Clouds рендерится только под workspace.Terrain, в Lighting он мёртв.
			local terrain = workspace:FindFirstChildOfClass("Terrain")
			local cld = terrain and terrain:FindFirstChildOfClass("Clouds")
			saved = {
				fogColor = Lighting.FogColor,
				fogStart = Lighting.FogStart,
				fogEnd = Lighting.FogEnd,
				ambient = Lighting.Ambient,
				outdoor = Lighting.OutdoorAmbient,
				brightness = Lighting.Brightness,
				atm = atm,
				atmDensity = atm and atm.Density or nil,
				atmHaze = atm and atm.Haze or nil,
				atmColor = atm and atm.Color or nil,
				atmDecay = atm and atm.Decay or nil,
				clouds = cld,
				cloudsEnabled = cld and cld.Enabled or nil,
				cloudsCover = cld and cld.Cover or nil,
				cloudsColor = cld and cld.Color or nil,
			}
		end
		local col = worldColor()
		Lighting.FogColor = col
		Lighting.FogStart = CFG.WorldFogStart or 0
		Lighting.FogEnd = math.max(CFG.WorldFogEnd or 1400, (CFG.WorldFogStart or 0) + 20)
		Lighting.Ambient = col:Lerp(Color3.new(0, 0, 0), 0.62)
		Lighting.OutdoorAmbient = col:Lerp(Color3.new(1, 1, 1), 0.25)
		Lighting.Brightness = CFG.WorldBrightness or 2

		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if not atm then
			atm = Instance.new("Atmosphere", Lighting)
			atm.Name = "OpusWorldAtmosphere"
		end
		atm.Color = col
		atm.Decay = col:Lerp(Color3.new(0, 0, 0), 0.4)
		atm.Density = math.clamp(CFG.WorldDensity or 0.3, 0, 1)
		atm.Haze = math.clamp(CFG.WorldHaze or 2, 0, 20)
		atm.Glare = 0
		atm.Offset = 0.2

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		local cld = terrain and terrain:FindFirstChildOfClass("Clouds")
		if not cld and terrain then
			cld = Instance.new("Clouds", terrain)
			cld.Name = "OpusWorldClouds"
		end
		if cld then
			cld.Enabled = CFG.WorldClouds ~= false
			cld.Cover = math.clamp(CFG.WorldCloudCover or 0.6, 0, 1)
			cld.Density = 0.7
			cld.Color = col:Lerp(Color3.new(1, 1, 1), 0.55)
		end
	end

	local function restoreWorldColor()
		if not saved then return end
		pcall(function()
			Lighting.FogColor = saved.fogColor
			Lighting.FogStart = saved.fogStart
			Lighting.FogEnd = saved.fogEnd
			Lighting.Ambient = saved.ambient
			Lighting.OutdoorAmbient = saved.outdoor
			Lighting.Brightness = saved.brightness
		end)
		if saved.atm and saved.atm.Parent then
			pcall(function()
				saved.atm.Density = saved.atmDensity
				saved.atm.Haze = saved.atmHaze
				saved.atm.Color = saved.atmColor
				saved.atm.Decay = saved.atmDecay
			end)
		else
			-- Игры не было атмосферы: убираем созданную нами.
			local own = Lighting:FindFirstChild("OpusWorldAtmosphere")
			if own then own:Destroy() end
		end
		if saved.clouds and saved.clouds.Parent then
			pcall(function()
				saved.clouds.Enabled = saved.cloudsEnabled
				saved.clouds.Cover = saved.cloudsCover
				saved.clouds.Color = saved.cloudsColor
			end)
		else
			local own = workspace:FindFirstChild("OpusWorldClouds")
				or (workspace:FindFirstChildOfClass("Terrain") and workspace.Terrain:FindFirstChild("OpusWorldClouds"))
			if own then own:Destroy() end
		end
		saved = nil
	end

	_G.OpusWorldApply = applyWorldColor
	_G.OpusWorldRestore = restoreWorldColor

	local tabWorldColor = tabs["Мир и Небо"] or tabWorld
	addCard(tabWorldColor, "Цвет мира: туман, облака, атмосфера", "Один цвет для тумана, атмосферы и облаков. Плюс яркость, дистанция тумана и плотность.", "WorldColor", function(on)
		if on then
			applyWorldColor()
		else
			restoreWorldColor()
			-- Возврат к состоянию SpaceNight / CustomLighting / CustomSkybox.
			task.defer(function()
				if type(_G.OpusReapplySkybox) == "function" then _G.OpusReapplySkybox() end
				if type(_G.OpusReapplySpace) == "function" then _G.OpusReapplySpace() end
			end)
		end
	end)
	if CFG.WorldColor then
		task.defer(applyWorldColor)
	end
end
OpusPart8World()

-- ==========================================
-- 9. МАСТЕР КОНФИГА: ВОПРОСЫ → ГОТОВЫЙ КОНФИГ
-- ==========================================
local function OpusWizardBuild()
	local steps = {
		{key = "focus", q = "Что важнее всего?", opts = {"PvP", "Визуал", "Производительность", "Всё сразу"}},
		{key = "level", q = "Насколько заметно?", opts = {"Минимум", "Средне", "Максимум"}},
		{key = "extras", q = "Аксессуары: нимб, крылья, шлейф, питомец?", opts = {"Включить", "Выключить"}},
		{key = "music", q = "Музыка и виджеты?", opts = {"Включить", "Выключить"}},
		{key = "perf", q = "Оптимизация FPS (туман, частицы, тени)?", opts = {"Включить", "Выключить"}},
		{key = "sync", q = "Синхронизация эффектов с друзьями?", opts = {"Включить", "Выключить"}},
		{key = "theme", q = "Цветовая тема", opts = {"Steel Blue", "Cyan", "Crimson", "Emerald", "Violet", "Amber", "Monochrome", "Furry"}},
	}
	local answers = {}
	local index = 1

	local panel = Instance.new("Frame", UI.contentArea)
	panel.Size = UDim2.fromScale(1, 1)
	themeBg(panel, "bgBottom")
	panel.BackgroundTransparency = 0.02
	panel.Visible = false
	panel.ZIndex = 30
	corner(panel, 12)
	stroke(panel, THEME.stroke, 0.2, 1)
	UI.wizardPanel = panel

	local titleLbl = Instance.new("TextLabel", panel)
	titleLbl.Position = UDim2.fromOffset(16, 14)
	titleLbl.Size = UDim2.new(1, -120, 0, 26)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 17
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(titleLbl, "text")
	titleLbl.Text = "Мастер конфига"

	local subLbl = Instance.new("TextLabel", panel)
	subLbl.Position = UDim2.fromOffset(16, 40)
	subLbl.Size = UDim2.new(1, -120, 0, 18)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 12
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(subLbl, "sub")
	subLbl.Text = "Ответьте на вопросы — настройки соберутся сами."

	local progressLbl = Instance.new("TextLabel", panel)
	progressLbl.AnchorPoint = Vector2.new(1, 0)
	-- Справа от заголовка, но левее closeBtn (1, -12, ширина 22).
	progressLbl.Position = UDim2.new(1, -44, 0, 15)
	progressLbl.Size = UDim2.fromOffset(96, 26)
	progressLbl.BackgroundTransparency = 1
	progressLbl.Font = Enum.Font.GothamBold
	progressLbl.TextSize = 13
	progressLbl.TextXAlignment = Enum.TextXAlignment.Right
	themeText(progressLbl, "accent")
	progressLbl.Text = "1 / 7"

	local qLbl = Instance.new("TextLabel", panel)
	qLbl.Position = UDim2.fromOffset(16, 78)
	qLbl.Size = UDim2.new(1, -32, 0, 26)
	qLbl.BackgroundTransparency = 1
	qLbl.Font = Enum.Font.GothamBold
	qLbl.TextSize = 14
	qLbl.TextWrapped = true
	qLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(qLbl, "text")
	qLbl.Text = ""

	local optHolder = Instance.new("ScrollingFrame", panel)
	optHolder.Position = UDim2.fromOffset(16, 112)
	optHolder.Size = UDim2.new(1, -32, 1, -176)
	optHolder.BackgroundTransparency = 1
	optHolder.BorderSizePixel = 0
	optHolder.ScrollBarThickness = 2
	themeScroll(optHolder, "accent")
	optHolder.AutomaticCanvasSize = Enum.AutomaticSize.Y
	optHolder.CanvasSize = UDim2.new()
	local optGrid = Instance.new("UIGridLayout", optHolder)
	optGrid.CellSize = UDim2.new(0.5, -5, 0, 46)
	optGrid.CellPadding = UDim2.fromOffset(10, 10)
	optGrid.SortOrder = Enum.SortOrder.LayoutOrder

	local backBtn = Instance.new("TextButton", panel)
	backBtn.Position = UDim2.new(0, 16, 1, -50)
	backBtn.Size = UDim2.fromOffset(110, 32)
	themeBg(backBtn, "card")
	backBtn.BorderSizePixel = 0
	backBtn.AutoButtonColor = false
	backBtn.Font = Enum.Font.GothamMedium
	backBtn.TextSize = 12
	themeText(backBtn, "sub")
	backBtn.Text = "Назад"
	corner(backBtn, 4)
	stroke(backBtn, THEME.stroke, 0.25, 1)

	local skipBtn = Instance.new("TextButton", panel)
	skipBtn.Position = UDim2.new(0, 136, 1, -50)
	skipBtn.Size = UDim2.fromOffset(130, 32)
	themeBg(skipBtn, "card")
	skipBtn.BorderSizePixel = 0
	skipBtn.AutoButtonColor = false
	skipBtn.Font = Enum.Font.GothamMedium
	skipBtn.TextSize = 12
	themeText(skipBtn, "sub")
	skipBtn.Text = "Пропустить"
	corner(skipBtn, 4)
	stroke(skipBtn, THEME.stroke, 0.25, 1)

	local doneBtn = Instance.new("TextButton", panel)
	doneBtn.AnchorPoint = Vector2.new(1, 1)
	doneBtn.Position = UDim2.new(1, -16, 1, -14)
	doneBtn.Size = UDim2.fromOffset(160, 36)
	themeBg(doneBtn, "accent")
	doneBtn.BorderSizePixel = 0
	doneBtn.AutoButtonColor = false
	doneBtn.Font = Enum.Font.GothamBold
	doneBtn.TextSize = 13
	doneBtn.TextColor3 = contrastText(THEME.accent)
	doneBtn.Text = "Готово"
	corner(doneBtn, 4)
	UI.wizardDone = doneBtn

	local closeBtn = Instance.new("TextButton", panel)
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -12, 0, 10)
	closeBtn.Size = UDim2.fromOffset(22, 22)
	themeBg(closeBtn, "card")
	closeBtn.BorderSizePixel = 0
	closeBtn.AutoButtonColor = false
	closeBtn.Font = Enum.Font.GothamMedium
	closeBtn.TextSize = 11
	themeText(closeBtn, "sub")
	closeBtn.Text = "X"
	corner(closeBtn, 4)

	local function clearOptions()
		for _, ch in ipairs(optHolder:GetChildren()) do
			if ch:IsA("TextButton") then ch:Destroy() end
		end
	end

	local function applyAnswers()
		local pvp = answers.focus == "PvP" or answers.focus == "Всё сразу"
		local vis = answers.focus == "Визуал" or answers.focus == "Всё сразу"
		local perf = answers.focus == "Производительность"
		local lvl = answers.level or "Средне"

		CFG.Aim = pvp
		-- «Максимум» = максимально заметная наводка (alpha 0.45), «Минимум» = едва заметная (0.12).
		CFG.AimSmooth = (lvl == "Максимум") and 45 or ((lvl == "Минимум") and 12 or 25)
		CFG.ESP = pvp
		CFG.BeautyESP = pvp or vis
		CFG.Tracers = pvp and lvl == "Максимум"
		CFG.BeautyEspSkeleton = lvl ~= "Минимум"
		CFG.BeautyEspAlpha = (lvl == "Максимум") and 100 or 80
		CFG.BeautyEspRange = (lvl == "Максимум") and 1200 or 600
		CFG.Bhop = pvp
		CFG.SuperDash = pvp
		CFG.WallHop = pvp

		local extras = answers.extras == "Включить"
		CFG.Headgear, CFG.Wings, CFG.Trail, CFG.Pets = extras, extras, extras, extras
		CFG.Aura = extras and vis
		if extras then
			CFG.HeadType = CFG.HeadType or "Нимб"
			CFG.WingType = CFG.WingType or "Ангел"
			CFG.TrailType = CFG.TrailType or "Неон"
			CFG.PetType = CFG.PetType or "Смайлик"
		end

		local music = answers.music == "Включить"
		CFG.ShowMusicPlayer = music
		CFG.NowPlayingWidget = music

		CFG.Optimize = (answers.perf == "Включить") or perf
		CFG.ClientSync = answers.sync == "Включить"

		if answers.theme then
			for _, preset in ipairs(COLOR_THEMES) do
				if preset.name == answers.theme then
					applyColorTheme(preset, true)
				end
			end
		end

		for _, key in ipairs({
			"Optimize", "ClientSync", "ShowMusicPlayer", "NowPlayingWidget",
			"Aim", "ESP", "Tracers", "BeautyESP", "Hitboxes", "TargetEspShards",
			"HitEffectMyHits", "WorldColor", "CustomSkybox", "SpaceNight",
			"ArrayList", "PngArt", "Fly", "Bhop", "Particles", "Headgear",
			"Wings", "Trail", "Pets", "Aura", "SelfChams", "HeadlessKorblox",
			"CustomModel", "HpCounter", "Antifling", "SuperDash", "Dash",
		}) do
			local fn = _G.OpusCardChange and _G.OpusCardChange[key]
			if typeof(fn) == "function" then
				pcall(fn, CFG[key])
			end
		end
		-- Списки/эффекты вне карточек.
		if IGNORE and IGNORE.reload then IGNORE.reload() end
		if _G.OpusParticlesApply and CFG.Particles then _G.OpusParticlesApply() end

		refreshAllCards()
		saveConfig()
		panel.Visible = false
		showToast("Конфиг собран: " .. (answers.focus or "вручную") .. ", " .. lvl, true)
	end

	local function render()
		local step = steps[index]
		qLbl.Text = step.q
		progressLbl.Text = string.format("%d / %d", index, #steps)
		backBtn.Visible = index > 1
		clearOptions()
		for i, opt in ipairs(step.opts) do
			local b = Instance.new("TextButton", optHolder)
			b.LayoutOrder = i
			themeBg(b, "card")
			b.BorderSizePixel = 0
			b.AutoButtonColor = false
			b.Font = Enum.Font.GothamMedium
			b.TextSize = 13
			themeText(b, "text")
			b.Text = opt
			b.TextTruncate = Enum.TextTruncate.AtEnd
			corner(b, 4)
			stroke(b, THEME.stroke, 0.25, 1)
			b.MouseEnter:Connect(function() themeBg(b, "cardHover") end)
			b.MouseLeave:Connect(function() themeBg(b, "card") end)
			b.MouseButton1Click:Connect(function()
				playSound(true)
				answers[step.key] = opt
				if index < #steps then
					index += 1
					render()
				else
					applyAnswers()
				end
			end)
		end
	end

	backBtn.MouseButton1Click:Connect(function()
		if index > 1 then
			index -= 1
			render()
		end
	end)

	skipBtn.MouseButton1Click:Connect(function()
		if index < #steps then
			index += 1
			render()
		end
	end)

	doneBtn.MouseButton1Click:Connect(function()
		applyAnswers()
	end)

	closeBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	UI.wizardBtn.MouseButton1Click:Connect(function()
		playSound(true)
		index = 1
		answers = {}
		render()
		panel.Visible = true
	end)
end
OpusWizardBuild()

-- ==========================================
-- 10. ПАРТИКЛЫ: ВСЁ В ОДНОЙ ФУНКЦИИ
-- ==========================================
local function OpusPart9Particles()
	CFG.Particles = CFG.Particles or false
	CFG.ParticleStyle = CFG.ParticleStyle or "Искры"
	CFG.ParticleColorHex = CFG.ParticleColorHex or "#8FB3FF"
	CFG.ParticleRate = CFG.ParticleRate or 60
	CFG.ParticleSize = CFG.ParticleSize or 0.4
	CFG.ParticleSpeed = CFG.ParticleSpeed or 2
	CFG.ParticleLife = CFG.ParticleLife or 3
	CFG.ParticleRange = CFG.ParticleRange or 24
	CFG.ParticleFollow = CFG.ParticleFollow or "Персонаж"
	CFG.ParticleGlow = (CFG.ParticleGlow == nil) and true or CFG.ParticleGlow

	local STYLES = {
		["Искры"] = {tex = "rbxasset://textures/particles/sparkles_main.dds", light = 1, size = 0.35, rate = 70, life = 3.5, speed = 2},
		["Огонь"] = {tex = "rbxasset://textures/particles/fire_main.dds", light = 1, size = 0.8, rate = 90, life = 1.4, speed = 3},
		["Дым"] = {tex = "rbxasset://textures/particles/smoke_main.dds", light = 0, size = 1.6, rate = 24, life = 5, speed = 1.4},
		["Пыль"] = {tex = "rbxasset://textures/particles/smoke_main.dds", light = 0, size = 0.7, rate = 40, life = 4, speed = 1},
		["Снег"] = {tex = "rbxasset://textures/particles/sparkles_main.dds", light = 0.4, size = 0.25, rate = 55, life = 6, speed = 1.6},
		["Звёзды"] = {tex = "rbxasset://textures/particles/sparkles_main.dds", light = 1, size = 0.5, rate = 45, life = 4, speed = 2.2},
	}

	local function makeHolder(size)
		local part = Instance.new("Part", vFolder)
		part.Size = Vector3.new(size, size * 0.7, size)
		part.Transparency = 1
		part.Anchored, part.CanCollide, part.CanQuery = true, false, false
		return part
	end

	-- 1. Своя система частиц вокруг персонажа или камеры
	local mainPart = makeHolder(CFG.ParticleRange or 24)
	local mainEmitter = Instance.new("ParticleEmitter", mainPart)
	mainEmitter.Shape = Enum.ParticleEmitterShape.Box
	mainEmitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	mainEmitter.SpreadAngle = Vector2.new(180, 180)
	mainEmitter.Enabled = false

	-- 2. Мировые искры (карточка World Sparkles)
	local worldPart = makeHolder(60)
	local worldEmitter = Instance.new("ParticleEmitter", worldPart)
	worldEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	worldEmitter.Shape = Enum.ParticleEmitterShape.Box
	worldEmitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	worldEmitter.Rate = 70
	worldEmitter.Lifetime = NumberRange.new(3, 5)
	worldEmitter.Speed = NumberRange.new(0.5, 2)
	worldEmitter.SpreadAngle = Vector2.new(180, 180)
	worldEmitter.LightEmission = 1
	worldEmitter.Size = NumberSequence.new(0.35)
	worldEmitter.Enabled = false

	-- 3. Орбиты (карточка Aura Orbs)
	local orbs = {}
	for i = 1, 4 do
		local orb = Instance.new("Part", vFolder)
		orb.Shape = Enum.PartType.Ball
		orb.Size = Vector3.new(0.45, 0.45, 0.45)
		orb.Material = Enum.Material.Neon
		orb.Anchored, orb.CanCollide, orb.CanQuery = true, false, false
		orb.Transparency = 1

		local a0 = Instance.new("Attachment", orb)
		a0.Position = Vector3.new(0, 0.2, 0)
		local a1 = Instance.new("Attachment", orb)
		a1.Position = Vector3.new(0, -0.2, 0)
		local tr = Instance.new("Trail", orb)
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Lifetime = 0.35
		tr.LightEmission = 1
		tr.Transparency = NumberSequence.new(0.1, 1)
		tr.Enabled = false
		orbs[i] = {part = orb, trail = tr}
	end

	local function applyParticleStyle()
		local st = STYLES[CFG.ParticleStyle] or STYLES["Искры"]
		local range = math.clamp(CFG.ParticleRange or 24, 4, 200)
		local size = math.clamp(CFG.ParticleSize or st.size, 0.05, 3)
		mainPart.Size = Vector3.new(range, range * 0.7, range)
		mainEmitter.Texture = st.tex
		mainEmitter.LightEmission = CFG.ParticleGlow and st.light or 0
		mainEmitter.Rate = math.clamp(CFG.ParticleRate or st.rate, 1, 300)
		mainEmitter.Lifetime = NumberRange.new(math.clamp(CFG.ParticleLife or st.life, 0.2, 12))
		mainEmitter.Speed = NumberRange.new(math.clamp(CFG.ParticleSpeed or st.speed, 0, 20))
		mainEmitter.Size = NumberSequence.new(size)
	end

	_G.OpusParticlesApply = applyParticleStyle
	applyParticleStyle()

	-- 4. Текстовые частицы (перенос из части 4): доллар и бинарный код
	if CFG.ParticleBinaryV2 then CFG.ParticleText = "Код V2"
	elseif CFG.ParticleBinaryV1 then CFG.ParticleText = "Код V1"
	elseif CFG.ParticleDollars then CFG.ParticleText = "Доллар ($)" end
	CFG.ParticleDollars, CFG.ParticleBinaryV1, CFG.ParticleBinaryV2 = false, false, false
	CFG.ParticleText = CFG.ParticleText or "Нет"
	CFG.Constellations = CFG.Constellations or false

	local CONST_GROUPS, CONST_NODES = 5, 5
	local CONST_PATTERNS = {
		{Vector3.new(0, 0, 0), Vector3.new(4, 2, 1), Vector3.new(8, 1, -2), Vector3.new(11, 5, 0), Vector3.new(6, 7, 2)},
		{Vector3.new(0, 2, 0), Vector3.new(3, 6, 2), Vector3.new(7, 4, -1), Vector3.new(5, 0, 3), Vector3.new(10, 2, 1)},
		{Vector3.new(0, 0, 0), Vector3.new(2, 4, -3), Vector3.new(6, 6, 0), Vector3.new(9, 3, 2), Vector3.new(4, -2, 2)},
	}
	local constellations = {}

	local function makeFxPart(size, shape)
		local p = Instance.new("Part", vFolder)
		if shape then p.Shape = shape end
		p.Size = size
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1
		return p
	end

	for g = 1, CONST_GROUPS do
		local stars, lines = {}, {}
		local pattern = CONST_PATTERNS[((g - 1) % #CONST_PATTERNS) + 1]
		for i = 1, CONST_NODES do
			stars[i] = makeFxPart(Vector3.new(0.55, 0.55, 0.55), Enum.PartType.Ball)
			if i < CONST_NODES then
				lines[i] = makeFxPart(Vector3.new(0.08, 0.08, 1))
			end
		end
		constellations[g] = {
			stars = stars, lines = lines, pattern = pattern,
			angle = (g / CONST_GROUPS) * math.pi * 2,
			dist = 55 + (g % 3) * 18,
			height = 28 + (g % 2) * 14,
		}
	end

	local TEXT_COUNT = 26
	local textPool = {}
	for i = 1, TEXT_COUNT do
		local p = Instance.new("Part", vFolder)
		p.Size = Vector3.new(1.3, 0.65, 0.04)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1

		local bb = Instance.new("BillboardGui", p)
		bb.Size = UDim2.fromOffset(75, 42)
		bb.AlwaysOnTop = false
		bb.Enabled = false

		local lbl = Instance.new("TextLabel", bb)
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Code
		lbl.TextSize = 15
		lbl.TextStrokeTransparency = 0.25
		lbl.TextColor3 = Color3.fromRGB(90, 255, 120)
		lbl.Text = "01"

		textPool[i] = {
			part = p, bb = bb, lbl = lbl,
			offset = Vector3.new((math.random() - 0.5) * 65, (math.random() - 0.5) * 32, (math.random() - 0.5) * 65),
			vel = Vector3.new((math.random() - 0.5) * 2, -4 - math.random() * 6, (math.random() - 0.5) * 2),
			rot = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
			timer = math.random() * 0.5,
		}
	end

	OPUS.tick(function(dt)
		if not isAlive then return end
		local clock = os.clock()
		local rainbow = CFG.RainbowMode
		local base = getVisualColor()
		local pcol = rainbow and base or hexToColor3(CFG.ParticleColorHex, base)

		mainEmitter.Enabled = CFG.Particles
		if CFG.Particles then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local anchor = (CFG.ParticleFollow == "Камера" or not root) and camera.CFrame.Position or root.Position
			mainPart.CFrame = CFrame.new(anchor)
			mainEmitter.Color = ColorSequence.new(pcol)
		end

		worldEmitter.Enabled = CFG.WorldParticles
		if CFG.WorldParticles then
			worldPart.CFrame = CFrame.new(camera.CFrame.Position)
			worldEmitter.Color = ColorSequence.new(pcol, Color3.new(1, 1, 1))
		end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if CFG.AuraOrbs and hrp then
			for i, orb in ipairs(orbs) do
				local angle = clock * 2.5 + (i * math.pi / 2)
				local yOff = math.sin(clock * 3 + i) * 1.8
				orb.part.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(angle) * 3.2, yOff, math.sin(angle) * 3.2))
				orb.part.Color = rainbow and getVisualColor(i * 0.15) or pcol
				orb.part.Transparency = 0
				orb.trail.Color = ColorSequence.new(orb.part.Color)
				orb.trail.Enabled = true
			end
		else
			for _, orb in ipairs(orbs) do
				if orb.part.Transparency ~= 1 then
					orb.part.Transparency = 1
					orb.trail.Enabled = false
				end
			end
		end

		-- Созвездия
		if CFG.Constellations then
			local col2 = getVisualColor(0.35)
			local camPos = camera.CFrame.Position
			for g, group in ipairs(constellations) do
				local baseAngle = group.angle + clock * 0.05
				local center = camPos + Vector3.new(
					math.cos(baseAngle) * group.dist,
					group.height + math.sin(clock * 0.8 + g) * 2.5,
					math.sin(baseAngle) * group.dist
				)
				local points = {}
				for i, rel in ipairs(group.pattern) do
					local w = center + rel
					points[i] = w
					local star = group.stars[i]
					star.CFrame = CFrame.new(w)
					star.Color = pcol
					star.Transparency = 0.05
				end
				for i, line in ipairs(group.lines) do
					local a, b = points[i], points[i + 1]
					line.Size = Vector3.new(0.07, 0.07, (b - a).Magnitude)
					line.CFrame = CFrame.lookAt((a + b) / 2, b)
					line.Color = col2
					line.Transparency = 0.45
				end
			end
		elseif constellations[1].stars[1].Transparency ~= 1 then
			for _, group in ipairs(constellations) do
				for _, s in ipairs(group.stars) do s.Transparency = 1 end
				for _, l in ipairs(group.lines) do l.Transparency = 1 end
			end
		end

		-- Доллар и бинарный код
		local textMode = CFG.ParticleText or "Нет"
		if textMode ~= "Нет" then
			local camPos = camera.CFrame.Position
			for i, p in ipairs(textPool) do
				p.offset += p.vel * dt
				if p.offset.Y < -18 then
					p.offset = Vector3.new((math.random() - 0.5) * 65, 22, (math.random() - 0.5) * 65)
				end
				local worldPos = camPos + p.offset
				p.bb.Enabled = true
				if textMode == "Код V2" then
					p.part.Transparency = 1
					p.timer += dt
					if p.timer >= 0.12 then
						p.timer = 0
						p.lbl.Text = string.format("%d\n%d\n%d\n%d", math.random(0, 1), math.random(0, 1), math.random(0, 1), math.random(0, 1))
					end
					p.lbl.TextSize = 13
					p.lbl.TextColor3 = (i % 3 == 0) and pcol or Color3.fromRGB(65, 255, 115)
					p.part.CFrame = CFrame.new(worldPos)
				elseif textMode == "Код V1" then
					p.part.Transparency = 1
					p.lbl.Text = (i % 2 == 0) and "1" or "0"
					p.lbl.TextSize = 18
					p.lbl.TextColor3 = pcol
					p.part.CFrame = CFrame.new(worldPos)
				else
					p.rot = p.rot * CFrame.Angles(dt * 1.5, dt * 2.1, dt * 0.9)
					p.part.CFrame = CFrame.new(worldPos) * p.rot
					p.part.Color = Color3.fromRGB(85, 185, 100)
					p.part.Transparency = 0.15
					p.lbl.Text = "$"
					p.lbl.TextSize = 20
					p.lbl.TextColor3 = Color3.fromRGB(210, 255, 215)
				end
			end
		else
			for _, p in ipairs(textPool) do
				if p.bb.Enabled then
					p.part.Transparency = 1
					p.bb.Enabled = false
				end
			end
		end
	end)

	local tabParticles = tabs["Персонаж"] or tabChar
	addCard(tabParticles, "Партиклы: всё в одной функции", "Искры, огонь, дым, пыль, снег, звёзды, созвездия, доллары и бинарный код — всё здесь.", "Particles", function(on)
		if not on then
			mainEmitter.Enabled = false
		else
			applyParticleStyle()
		end
	end)
	if CFG.Particles then
		task.defer(applyParticleStyle)
	end
end
OpusPart9Particles()

-- ==========================================
-- 10.1 КРАСИВЫЕ ВИЗУАЛЫ (СВОЯ ФУНКЦИЯ)
-- Каждый эффект — отдельные части в vFolder, обновляются одним тиком.
-- ==========================================
local function OpusPart10Visuals()
	CFG.Halo = CFG.Halo or false
	CFG.Crystals = CFG.Crystals or false
	CFG.EnergySphere = CFG.EnergySphere or false
	CFG.GroundPulse = CFG.GroundPulse or false
	CFG.LightCloak = CFG.LightCloak or false
	CFG.HaloSpeed = CFG.HaloSpeed or 100
	CFG.HaloHeight = CFG.HaloHeight or 1.6
	CFG.CrystalCount = CFG.CrystalCount or 6
	CFG.CrystalRadius = CFG.CrystalRadius or 2.6
	CFG.VfxScale = CFG.VfxScale or 100

	local function fxPart(size, shape, trans)
		local p = Instance.new("Part", vFolder)
		p.Size = size
		if shape then p.Shape = shape end
		p.Material = Enum.Material.Neon
		p.Transparency = trans or 1
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		return p
	end

	local haloTop = fxPart(Vector3.new(0.06, 2, 2), Enum.PartType.Cylinder)
	local haloLow = fxPart(Vector3.new(0.04, 2, 2), Enum.PartType.Cylinder)

	local crystals = {}
	for i = 1, 8 do
		crystals[i] = fxPart(Vector3.new(0.42, 0.42, 0.42), Enum.PartType.Block)
	end

	local sphere = {}
	for i = 1, 3 do
		sphere[i] = fxPart(Vector3.new(0.07, 2, 2), Enum.PartType.Cylinder)
	end
	local sphereAxis = {
		CFrame.Angles(0, 0, math.rad(90)),
		CFrame.Angles(math.rad(90), 0, math.rad(90)),
		CFrame.Angles(math.rad(55), 0, math.rad(90)),
	}

	local cloak = {}
	for i = 1, 5 do
		cloak[i] = fxPart(Vector3.new(0.14, 3, 0.05), Enum.PartType.Block)
	end

	-- Пульс земли: кольцо расходится от ступней раз в 2.2 с.
	local pulseTimer = 0
	local function spawnPulse(root, col, scale)
		local rp = RaycastParams.new()
		rp.FilterDescendantsInstances = {player.Character, vFolder}
		rp.FilterType = Enum.RaycastFilterType.Exclude
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -14, 0), rp)
		local pos = (hit and hit.Position or (root.Position - Vector3.new(0, 3, 0))) + Vector3.new(0, 0.08, 0)
		local ring = fxPart(Vector3.new(0.04, 0.8, 0.8), Enum.PartType.Cylinder, 0.15)
		ring.Color = col
		ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		local target = 12 * scale
		TweenService:Create(ring, TweenInfo.new(1.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.04, target, target),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 1.25)
	end

	OPUS.tick(function(dt)
		if not isAlive then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local head = char and char:FindFirstChild("Head")
		local clock = os.clock()
		local col = getVisualColor()
		local scale = math.clamp((CFG.VfxScale or 100) / 100, 0.4, 2)
		local spd = math.clamp((CFG.HaloSpeed or 100) / 100, 0.1, 4)

		-- 1. Ореол: два кольца с лёгким покачиванием.
		if hrp and head and CFG.Halo then
			local bob = math.sin(clock * 2 * spd) * 0.1
			local basePos = head.Position + Vector3.new(0, (CFG.HaloHeight or 1.6) * scale + bob, 0)
			haloTop.Size = Vector3.new(0.06, 3.4 * scale, 3.4 * scale)
			haloTop.Color = col
			haloTop.Transparency = 0.12
			haloTop.CFrame = CFrame.new(basePos) * CFrame.Angles(math.rad(12), clock * 0.5 * spd, math.rad(90))
			haloLow.Size = Vector3.new(0.04, 2.2 * scale, 2.2 * scale)
			haloLow.Color = SECOND_COLOR
			haloLow.Transparency = 0.3
			haloLow.CFrame = CFrame.new(basePos - Vector3.new(0, 0.16, 0)) * CFrame.Angles(math.rad(-10), -clock * 0.8 * spd, math.rad(90))
		else
			haloTop.Transparency = 1
			haloLow.Transparency = 1
		end

		-- 2. Кристаллы: орбита с вращением вокруг своей оси.
		local count = math.clamp(math.floor(CFG.CrystalCount or 6), 3, 8)
		if hrp and CFG.Crystals then
			local radius = (CFG.CrystalRadius or 2.6) * scale
			for i, p in ipairs(crystals) do
				if i <= count then
					local ang = clock * 1.3 * spd + i * (math.pi * 2 / count)
					local y = 0.4 + math.sin(clock * 2 + i * 1.1) * 1.1
					p.Size = Vector3.new(0.42, 0.42, 0.42) * scale
					p.Color = (i % 2 == 0) and SECOND_COLOR or col
					p.Transparency = 0.05
					p.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(ang) * radius, y, math.sin(ang) * radius))
						* CFrame.Angles(clock * 2 * spd + i, clock * 1.7 * spd, math.rad(45))
				else
					p.Transparency = 1
				end
			end
		else
			for _, p in ipairs(crystals) do p.Transparency = 1 end
		end

		-- 3. Энергосфера: три кольца в разных плоскостях.
		if hrp and CFG.EnergySphere then
			local pulse = 4.4 * scale + math.sin(clock * 2.4) * 0.35 * scale
			local center = hrp.Position + Vector3.new(0, 0.6 * scale, 0)
			for i, p in ipairs(sphere) do
				p.Size = Vector3.new(0.07, pulse, pulse)
				p.Color = (i == 2) and SECOND_COLOR or col
				p.Transparency = 0.2 + i * 0.08
				p.CFrame = CFrame.new(center) * CFrame.Angles(clock * (0.8 + i * 0.25), clock * 0.6, 0) * sphereAxis[i]
			end
		else
			for _, p in ipairs(sphere) do p.Transparency = 1 end
		end

		-- 4. Плащ света: вертикальные полосы за спиной.
		if hrp and CFG.LightCloak then
			for i, p in ipairs(cloak) do
				local wave = math.sin(clock * 2.2 + i * 0.8) * 0.12
				p.Size = Vector3.new(0.14 * scale, (3.2 + math.sin(clock * 1.6 + i) * 0.4) * scale, 0.05)
				p.Color = (i % 2 == 0) and SECOND_COLOR or col
				p.Transparency = 0.35
				p.CFrame = hrp.CFrame * CFrame.new((i - 3) * 0.5 * scale, -0.2, 0.85 + wave)
					* CFrame.Angles(0, 0, math.rad(wave * 40))
			end
		else
			for _, p in ipairs(cloak) do p.Transparency = 1 end
		end

		-- 5. Пульс земли.
		if hrp and CFG.GroundPulse then
			pulseTimer += dt
			if pulseTimer >= 2.2 then
				pulseTimer = 0
				spawnPulse(hrp, col, scale)
			end
		else
			pulseTimer = 0
		end
	end)

	local tabVisuals = tabs["Персонаж"] or tabChar
	addCard(tabVisuals, "Ореол", "Два светящихся кольца над головой: медленно вращаются и покачиваются.", "Halo")
	addCard(tabVisuals, "Кристаллы", "Кристаллы на орбите вокруг персонажа. Цвет чередуется с акцентом темы.", "Crystals")
	addCard(tabVisuals, "Энергосфера", "Три пульсирующих кольца вокруг торса — мягкое свечение без нагрузки.", "EnergySphere")
	addCard(tabVisuals, "Плащ света", "Вертикальные полосы света за спиной, волнами следуют за движением.", "LightCloak")
	addCard(tabVisuals, "Пульс земли", "Кольцо расходится от ступней каждые 2.2 секунды.", "GroundPulse")
end
OpusPart10Visuals()

-- ==========================================
-- 11. ПАНЕЛЬ ROBLOX: ЧТОБЫ НЕ ПЕРЕКРЫВАЛА МЕНЮ
-- ==========================================
local function OpusTopbarBuild()
	CFG.HideCoreGui = CFG.HideCoreGui or false

	local function applyCoreGui(hidden)
		local starterGui = game:GetService("StarterGui")
		pcall(function() starterGui:SetCore("TopbarEnabled", not hidden) end)
		pcall(function()
			starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, not hidden)
			starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, not hidden)
			starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not hidden)
			starterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, not hidden)
		end)
	end
	_G.OpusCoreGui = applyCoreGui

	local tabMiscTop = tabs["Разное"] or tabChar
	addCard(tabMiscTop, "Скрыть панель Roblox", "Убирает иконки чата, рюкзака, списка игроков и настроек сверху, чтобы меню Opus ничем не перекрывалось.", "HideCoreGui", function(on)
		applyCoreGui(on)
	end)
	if CFG.HideCoreGui then
		task.defer(function() applyCoreGui(true) end)
	end
end
OpusTopbarBuild()

-- Глобальная функция чистой выгрузки
-- ==========================================
-- 7. НАСТРОЙКИ ФУНКЦИЙ (ШЕСТЕРЁНКА НА КАРТОЧКЕ)
-- Все значения хранятся в CFG и переживают перезапуск.
-- ==========================================
local function OpusSettingsBuild()
	local panel = Instance.new("Frame", UI.contentArea)
	panel.Size = UDim2.fromScale(1, 1)
	themeBg(panel, "bgBottom")
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Active = true
	panel.ZIndex = 5
	corner(panel, 8)
	stroke(panel, THEME.stroke, 0.1, 1)
	UI.settingsPanel = panel

	local backBtn = Instance.new("TextButton", panel)
	backBtn.Position = UDim2.fromOffset(16, 14)
	backBtn.Size = UDim2.fromOffset(64, 28)
	themeBg(backBtn, "card")
	backBtn.BackgroundTransparency = 0.2
	backBtn.AutoButtonColor = false
	backBtn.Font = Enum.Font.GothamMedium
	backBtn.TextSize = 11
	themeText(backBtn, "text")
	backBtn.Text = "Назад"
	corner(backBtn, 8)
	stroke(backBtn, THEME.stroke, 0.5, 1)

	local headLbl = Instance.new("TextLabel", panel)
	headLbl.Position = UDim2.fromOffset(94, 10)
	headLbl.Size = UDim2.new(1, -110, 0, 20)
	headLbl.BackgroundTransparency = 1
	headLbl.Font = Enum.Font.GothamBold
	headLbl.TextSize = 14
	headLbl.TextXAlignment = Enum.TextXAlignment.Left
	headLbl.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(headLbl, "text")

	local subLbl = Instance.new("TextLabel", panel)
	subLbl.Position = UDim2.fromOffset(94, 30)
	subLbl.Size = UDim2.new(1, -110, 0, 14)
	subLbl.BackgroundTransparency = 1
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 10
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(subLbl, "sub")

	local headSep = Instance.new("Frame", panel)
	headSep.Position = UDim2.fromOffset(16, 50)
	headSep.Size = UDim2.new(1, -32, 0, 1)
	themeBg(headSep, "stroke")
	headSep.BackgroundTransparency = 0.5
	headSep.BorderSizePixel = 0

	local clipper = Instance.new("ScrollingFrame", panel)
	clipper.Position = UDim2.fromOffset(0, 56)
	clipper.Size = UDim2.new(1, 0, 1, -56)
	clipper.BackgroundTransparency = 1
	clipper.BorderSizePixel = 0
	clipper.ScrollBarThickness = 2
	themeScroll(clipper, "accent")
	clipper.AutomaticCanvasSize = Enum.AutomaticSize.Y
	clipper.CanvasSize = UDim2.new()

	local cPad = Instance.new("UIPadding", clipper)
	cPad.PaddingTop = UDim.new(0, 8)
	cPad.PaddingLeft = UDim.new(0, 16)
	cPad.PaddingRight = UDim.new(0, 16)
	cPad.PaddingBottom = UDim.new(0, 16)

	local cLayout = Instance.new("UIListLayout", clipper)
	cLayout.SortOrder = Enum.SortOrder.LayoutOrder
	cLayout.Padding = UDim.new(0, 5)

	local rowOrder = 0
	local currentCard = nil
	local activeSlider, activeCommit = nil, nil

	local function makeRow(height)
		rowOrder += 1
		local row = Instance.new("Frame", clipper)
		row.LayoutOrder = rowOrder
		row.Size = UDim2.new(1, 0, 0, height)
		themeBg(row, "card")
		row.BackgroundTransparency = 0.3
		row.BorderSizePixel = 0
		corner(row, 8)
		stroke(row, THEME.stroke, 0.55, 1)
		return row
	end

	local function makeLabel(row, text, x, y, widthOff, height, size, color)
		local lbl = Instance.new("TextLabel", row)
		lbl.Position = UDim2.fromOffset(x, y)
		lbl.Size = UDim2.new(1, widthOff, 0, height)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = size or 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.TextColor3 = color or THEME.text
		lbl.Text = text
		return lbl
	end

	local function fmtNum(v, step)
		if step >= 1 then
			return tostring(math.floor(v + 0.5))
		end
		return (string.format("%.2f", v):gsub("0+$", ""):gsub("%.$", ""))
	end

	local function rNote(text)
		local row = makeRow(24)
		makeLabel(row, text, 10, 0, -20, 24, 10, THEME.sub)
	end

	local function rToggle(label, field, cb, toggler)
		local row = makeRow(32)
		makeLabel(row, label, 10, 0, -70, 32)
		local pill = Instance.new("Frame", row)
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.Position = UDim2.new(1, -12, 0.5, 0)
		pill.Size = UDim2.fromOffset(34, 18)
		themeBg(pill, "off")
		pill.BorderSizePixel = 0
		corner(pill, 9)
		local knob = Instance.new("Frame", pill)
		knob.Size = UDim2.fromOffset(14, 14)
		themeBg(knob, "text")
		knob.BorderSizePixel = 0
		corner(knob, 7)

		local function refresh()
			local on = CFG[field] and true or false
			pill.BackgroundColor3 = on and THEME.accent or THEME.off
			knob.Position = on and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
			knob.BackgroundColor3 = on and contrastText(THEME.accent) or THEME.text
		end

		local hit = Instance.new("TextButton", row)
		hit.Size = UDim2.fromScale(1, 1)
		hit.BackgroundTransparency = 1
		hit.Text = ""
		hit.MouseButton1Click:Connect(function()
			if toggler then
				toggler()
			else
				CFG[field] = not CFG[field]
			end
			refresh()
			playSound(CFG[field] and true or false)
			if cb then cb(CFG[field]) end
			saveConfig()
		end)
		refresh()
	end

	local function rSlider(label, field, minValue, maxValue, step, cb)
		local row = makeRow(52)
		makeLabel(row, label, 10, 4, -84, 16)
		local box = Instance.new("TextBox", row)
		box.AnchorPoint = Vector2.new(1, 0)
		box.Position = UDim2.new(1, -10, 0, 3)
		box.Size = UDim2.fromOffset(56, 20)
		themeBg(box, "off")
		box.BorderSizePixel = 0
		box.Font = Enum.Font.GothamBold
		box.TextSize = 11
		themeText(box, "text")
		box.ClearTextOnFocus = false
		box.Text = fmtNum(tonumber(CFG[field]) or minValue, step)
		corner(box, 3)

		local track = Instance.new("TextButton", row)
		track.Position = UDim2.fromOffset(10, 36)
		track.Size = UDim2.new(1, -20, 0, 5)
		themeBg(track, "off")
		track.BorderSizePixel = 0
		track.AutoButtonColor = false
		track.Text = ""
		corner(track, 2)

		local fill = Instance.new("Frame", track)
		fill.Size = UDim2.fromScale(0, 1)
		themeBg(fill, "accent")
		fill.BorderSizePixel = 0
		corner(fill, 2)

		local knob = Instance.new("Frame", track)
		knob.AnchorPoint = Vector2.new(0.5, 0.5)
		knob.Position = UDim2.fromScale(0, 0.5)
		knob.Size = UDim2.fromOffset(12, 12)
		themeBg(knob, "text")
		knob.BorderSizePixel = 0
		knob.ZIndex = 2
		corner(knob, 3)

		local range = maxValue - minValue

		local function refresh()
			local value = math.clamp(tonumber(CFG[field]) or minValue, minValue, maxValue)
			local alpha = range > 0 and (value - minValue) / range or 0
			fill.Size = UDim2.fromScale(alpha, 1)
			knob.Position = UDim2.fromScale(alpha, 0.5)
			if not box:IsFocused() then
				box.Text = fmtNum(value, step)
			end
		end

		local function applyFromX(x)
			local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			local value = minValue + alpha * range
			value = math.floor(value / step + 0.5) * step
			CFG[field] = math.clamp(value, minValue, maxValue)
			refresh()
		end

		track.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				activeSlider = applyFromX
				activeCommit = function()
					if cb then cb(CFG[field]) end
					saveConfig()
				end
				applyFromX(input.Position.X)
			end
		end)

		box.FocusLost:Connect(function()
			local value = tonumber(box.Text)
			if value then
				CFG[field] = math.clamp(value, minValue, maxValue)
			end
			refresh()
			if cb then cb(CFG[field]) end
			saveConfig()
		end)

		refresh()
	end

	local function rChoice(label, field, options, cb)
		local cols = math.min(#options, 3)
		local rowsN = math.ceil(#options / cols)
		local row = makeRow(36 + rowsN * 30)
		makeLabel(row, label, 10, 4, -20, 16)

		local grid = Instance.new("Frame", row)
		grid.Position = UDim2.fromOffset(10, 26)
		grid.Size = UDim2.new(1, -20, 0, rowsN * 30)
		grid.BackgroundTransparency = 1
		local gl = Instance.new("UIGridLayout", grid)
		gl.CellSize = UDim2.new(1 / cols, -6, 0, 24)
		gl.CellPadding = UDim2.fromOffset(6, 6)
		gl.SortOrder = Enum.SortOrder.LayoutOrder

		local chips = {}
		local function refresh()
			for option, chip in pairs(chips) do
				local selected = CFG[field] == option
				chip.btn.BackgroundColor3 = selected and THEME.accent or THEME.off
				chip.btn.TextColor3 = selected and contrastText(THEME.accent) or THEME.sub
				chip.stroke.Color = selected and THEME.accent or THEME.stroke
				chip.stroke.Transparency = selected and 0.1 or 0.55
			end
		end

		for index, option in ipairs(options) do
			local chip = Instance.new("TextButton", grid)
			chip.LayoutOrder = index
			themeBg(chip, "off")
			chip.AutoButtonColor = false
			chip.Font = Enum.Font.GothamMedium
			chip.TextSize = 11
			themeText(chip, "sub")
			chip.TextTruncate = Enum.TextTruncate.AtEnd
			chip.Text = option
			corner(chip, 3)
			local chStroke = stroke(chip, THEME.stroke, 0.55, 1)
			chips[option] = {btn = chip, stroke = chStroke}
			chip.MouseButton1Click:Connect(function()
				if CFG[field] ~= option then
					CFG[field] = option
					refresh()
					playSound(true)
					if cb then cb(option) end
					saveConfig()
				end
			end)
		end
		refresh()
	end

	local PALETTE = {
		"#6E91FF", "#A0BEFF", "#FFFFFF", "#FF5A7A", "#FF9F43", "#FFD93D",
		"#4CD97B", "#3ED6D6", "#9B6BFF", "#FF77C8", "#8A93A6", "#FF3B3B",
		-- Тона Material Design 3
		"#A9C2FF", "#D6E2FF", "#C4E7FF", "#B9F0D1", "#FFE08A", "#FFD0C2",
		"#F2B8FF", "#9FE8D8", "#E4E1E9", "#434750",
	}

	local function rColor(label, field, cb)
		-- 22 цвета в две строки: 2 ряда по 20 px + зазор 5 = 45 px сетки.
		local row = makeRow(78)
		makeLabel(row, label, 10, 4, -20, 16)

		local grid = Instance.new("Frame", row)
		grid.Position = UDim2.fromOffset(10, 26)
		grid.Size = UDim2.new(1, -20, 0, 45)
		grid.BackgroundTransparency = 1
		local gl = Instance.new("UIGridLayout", grid)
		gl.CellSize = UDim2.fromOffset(22, 20)
		gl.CellPadding = UDim2.fromOffset(5, 5)
		gl.SortOrder = Enum.SortOrder.LayoutOrder

		local swatches = {}
		local function refresh()
			local current = string.lower(tostring(CFG[field] or ""))
			for _, s in ipairs(swatches) do
				local selected = (current == string.lower(s.hex))
				s.stroke.Color = selected and THEME.accent or Color3.fromRGB(0, 0, 0)
				s.stroke.Transparency = selected and 0 or 0.55
				s.stroke.Thickness = selected and 2 or 1
			end
		end

		for index, hex in ipairs(PALETTE) do
			local swatch = Instance.new("TextButton", grid)
			swatch.LayoutOrder = index
			swatch.BackgroundColor3 = hexToColor3(hex, THEME.off)
			swatch.AutoButtonColor = false
			swatch.Text = ""
			swatch:SetAttribute("IsColorPreview", true)
			corner(swatch, 3)
			local swStroke = stroke(swatch, Color3.fromRGB(0, 0, 0), 0.55, 1)
			swatches[index] = {hex = hex, stroke = swStroke}
			swatch.MouseButton1Click:Connect(function()
				CFG[field] = hex
				refresh()
				playSound(true)
				if cb then cb(hex) end
				saveConfig()
			end)
		end
		refresh()
	end

	local function rText(label, field, maxLen, cb)
		local row = makeRow(34)
		makeLabel(row, label, 10, 0, -160, 34)
		local box = Instance.new("TextBox", row)
		box.AnchorPoint = Vector2.new(1, 0)
		box.Position = UDim2.new(1, -10, 0, 6)
		box.Size = UDim2.fromOffset(140, 22)
		themeBg(box, "off")
		box.BorderSizePixel = 0
		box.Font = Enum.Font.Gotham
		box.TextSize = 11
		themeText(box, "text")
		box.PlaceholderText = "пусто"
		box.PlaceholderColor3 = THEME.sub
		box.ClearTextOnFocus = false
		box.Text = tostring(CFG[field] or "")
		corner(box, 3)
		box.FocusLost:Connect(function()
			local text = string.sub(box.Text, 1, maxLen)
			CFG[field] = text
			box.Text = text
			if cb then cb(text) end
			saveConfig()
		end)
	end

	local function rAction(label, btnText, run)
		local row = makeRow(34)
		makeLabel(row, label, 10, 0, -120, 34)
		local btn = Instance.new("TextButton", row)
		btn.AnchorPoint = Vector2.new(1, 0)
		btn.Position = UDim2.new(1, -10, 0, 6)
		btn.Size = UDim2.fromOffset(100, 22)
		themeBg(btn, "accent")
		btn.BackgroundTransparency = 0.1
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.TextColor3 = contrastText(THEME.accent)
		btn.Text = btnText
		corner(btn, 3)
		btn.MouseButton1Click:Connect(function()
			playSound(true)
			if run then run() end
		end)
	end

	local function clearRows()
		for _, ch in ipairs(clipper:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		rowOrder = 0
	end

	local function callCard(key, on)
		local fn = _G.OpusCardChange and _G.OpusCardChange[key]
		if fn then fn(on) end
	end

	local DEFS = {
		Aim = {
			{t = "choice", n = "Режим цели", f = "AimMode", opts = {"Ближайший", "На кого смотрю"}, cb = function()
				lockedModel = nil
				if CFG.Aim then lockedModel = findTarget() end
			end},
			{t = "slider", n = "Плавность наводки", f = "AimSmooth", min = 5, max = 100, step = 1},
			{t = "choice", n = "Стены", f = "AimWalls", opts = {"Нельзя через стены", "Можно через стены"}, cb = function()
				lockedModel = nil
				if CFG.Aim then lockedModel = findTarget() end
			end},
			{t = "action", n = "Взять цель заново", b = "Заново", run = function()
				if CFG.Aim then
					refreshTrackedModels()
					lockedModel = findTarget()
				end
			end},
		},
		ClientSync = {
			{t = "action", n = "Отправить токен в чат сейчас", b = "Отправить", run = function()
				if _G.OpusSyncSend then _G.OpusSyncSend() end
			end},
			{t = "action", n = "Состояние канала", b = "Статус", run = function()
				if _G.OpusSyncStatus then _G.OpusSyncStatus() end
			end},
		},
		Bhop = {
			{t = "slider", n = "Максимальная скорость", f = "BhopMax", min = 20, max = 200, step = 1},
			{t = "slider", n = "Разгон за прыжок", f = "BhopBoost", min = 0.5, max = 20, step = 0.5},
		},
		Fly = {
			{t = "slider", n = "Скорость полёта", f = "FlySpeed", min = 10, max = 300, step = 5},
		},
		CustomModel = {
			{t = "choice", n = "Модель", f = "ModelType", opts = {"Картофель", "Бревно"}, cb = function() callCard("CustomModel", CFG.CustomModel) end},
			{t = "toggle", n = "Флинг игроков", f = "BatFling", cb = function() callCard("CustomModel", CFG.CustomModel) end},
			{t = "toggle", n = "Удар битой", f = "BatHit", cb = function() callCard("CustomModel", CFG.CustomModel) end},
		},
		Dash = {
			{t = "slider", n = "Дистанция рывка", f = "DashDist", min = 8, max = 80, step = 1},
			{t = "slider", n = "Время рывка", f = "DashTime", min = 0.1, max = 1, step = 0.05},
		},
		ESP = {
			{t = "slider", n = "Прозрачность заливки", f = "EspFill", min = 0, max = 95, step = 1},
			{t = "color", n = "Цвет подсветки", f = "EspColor"},
			{t = "toggle", n = "Полоска HP над головой", f = "EspHpBar"},
			{t = "action", n = "Обновить список целей", b = "Обновить", run = function() refreshTrackedModels() end},
		},
		BeautyESP = {
			{t = "choice", n = "Стиль рамки", f = "BeautyEspStyle", opts = {"Уголки", "Рамка"}},
			{t = "color", n = "Цвет ESP", f = "BeautyEspColor"},
			{t = "slider", n = "Яркость", f = "BeautyEspAlpha", min = 0, max = 100, step = 5},
			{t = "slider", n = "Дистанция (студы)", f = "BeautyEspRange", min = 50, max = 2000, step = 50},
			{t = "toggle", n = "HP-бар", f = "BeautyEspHealth"},
			{t = "toggle", n = "Ник", f = "BeautyEspNames"},
			{t = "toggle", n = "HP и дистанция снизу", f = "BeautyEspDist"},
			{t = "toggle", n = "Скелет", f = "BeautyEspSkeleton"},
			{t = "toggle", n = "Подсветка модели", f = "BeautyEspGlow"},
			{t = "action", n = "Обновить список целей", b = "Обновить", run = function() refreshTrackedModels() end},
		},
		WorldColor = {
			{t = "color", n = "Цвет мира", f = "WorldColorHex", cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
			{t = "slider", n = "Яркость", f = "WorldBrightness", min = 0, max = 4, step = 0.1, cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
			{t = "slider", n = "Туман: начало", f = "WorldFogStart", min = 0, max = 2000, step = 25, cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
			{t = "slider", n = "Туман: конец", f = "WorldFogEnd", min = 100, max = 5000, step = 50, cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
			{t = "slider", n = "Плотность атмосферы", f = "WorldDensity", min = 0, max = 1, step = 0.05, cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
			{t = "slider", n = "Дымка", f = "WorldHaze", min = 0, max = 10, step = 0.5, cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
			{t = "toggle", n = "Облака", f = "WorldClouds", cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
			{t = "slider", n = "Плотность облаков", f = "WorldCloudCover", min = 0, max = 1, step = 0.05, cb = function() if CFG.WorldColor and type(_G.OpusWorldApply) == "function" then _G.OpusWorldApply() end end},
		},
		Particles = {
			{t = "choice", n = "Стиль частиц", f = "ParticleStyle", opts = {"Искры", "Огонь", "Дым", "Пыль", "Снег", "Звёзды"}, cb = function() if type(_G.OpusParticlesApply) == "function" then _G.OpusParticlesApply() end end},
			{t = "color", n = "Цвет частиц", f = "ParticleColorHex"},
			{t = "slider", n = "Количество", f = "ParticleRate", min = 1, max = 300, step = 5, cb = function() if type(_G.OpusParticlesApply) == "function" then _G.OpusParticlesApply() end end},
			{t = "slider", n = "Размер", f = "ParticleSize", min = 0.05, max = 3, step = 0.05, cb = function() if type(_G.OpusParticlesApply) == "function" then _G.OpusParticlesApply() end end},
			{t = "slider", n = "Скорость", f = "ParticleSpeed", min = 0, max = 20, step = 0.5, cb = function() if type(_G.OpusParticlesApply) == "function" then _G.OpusParticlesApply() end end},
			{t = "slider", n = "Время жизни", f = "ParticleLife", min = 0.2, max = 12, step = 0.2, cb = function() if type(_G.OpusParticlesApply) == "function" then _G.OpusParticlesApply() end end},
			{t = "slider", n = "Радиус", f = "ParticleRange", min = 4, max = 200, step = 2, cb = function() if type(_G.OpusParticlesApply) == "function" then _G.OpusParticlesApply() end end},
			{t = "choice", n = "Центр", f = "ParticleFollow", opts = {"Персонаж", "Камера"}},
			{t = "toggle", n = "Свечение", f = "ParticleGlow", cb = function() if type(_G.OpusParticlesApply) == "function" then _G.OpusParticlesApply() end end},
			{t = "toggle", n = "Мировые искры", f = "WorldParticles"},
			{t = "toggle", n = "Орбиты", f = "AuraOrbs"},
			{t = "choice", n = "Текст-частицы", f = "ParticleText", opts = {"Нет", "Доллар ($)", "Код V1", "Код V2"}},
			{t = "toggle", n = "Созвездия", f = "Constellations"},
		},
		Tracers = {
			{t = "slider", n = "Толщина линии", f = "TracerThick", min = 1, max = 8, step = 0.5},
			{t = "color", n = "Цвет линий", f = "TracerColor"},
			{t = "choice", n = "Начало линии", f = "TracerOrigin", opts = {"Низ экрана", "Верх экрана", "Центр", "Прицел"}},
		},
		HyperFOV = {
			{t = "slider", n = "Угол обзора", f = "FovValue", min = 70, max = 140, step = 1},
		},
		Aura = {
			{t = "choice", n = "Тип ауры", f = "AuraType", opts = {"Спираль", "Энергия", "Ореон"}, cb = function() callCard("Aura", CFG.Aura) end},
			{t = "slider", n = "Скорость", f = "AuraSpeed", min = 20, max = 300, step = 5},
			{t = "slider", n = "Размер", f = "AuraScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		Halo = {
			{t = "slider", n = "Скорость", f = "HaloSpeed", min = 20, max = 300, step = 5},
			{t = "slider", n = "Высота над головой", f = "HaloHeight", min = 0.4, max = 4, step = 0.1},
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		Crystals = {
			{t = "slider", n = "Количество", f = "CrystalCount", min = 3, max = 8, step = 1},
			{t = "slider", n = "Радиус", f = "CrystalRadius", min = 1, max = 6, step = 0.25},
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		EnergySphere = {
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		LightCloak = {
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "slider", n = "Скорость волны", f = "HaloSpeed", min = 20, max = 300, step = 5},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		GroundPulse = {
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		Wings = {
			{t = "choice", n = "Тип крыльев", f = "WingType", opts = {"Ангел", "Тьма", "Свет", "Демон"}, cb = function() callCard("Wings", CFG.Wings) end},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		Headgear = {
			{t = "choice", n = "Тип головного", f = "HeadType", opts = {"Нимб", "Шляпа", "Корона", "Рога"}, cb = function() callCard("Headgear", CFG.Headgear) end},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		Pets = {
			{t = "choice", n = "Тип питомца", f = "PetType", opts = {"Смайлик", "Заяц"}, cb = function() callCard("Pets", CFG.Pets) end},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		Trail = {
			{t = "choice", n = "Тип шлейфа", f = "TrailType", opts = {"Неон", "Силуэт", "Дым", "Кристаллы"}, cb = function() callCard("Trail", CFG.Trail) end},
			{t = "slider", n = "Длина шлейфа", f = "TrailLife", min = 0.1, max = 3, step = 0.05, cb = function() callCard("Trail", CFG.Trail) end},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		JumpCircle = {
			{t = "choice", n = "Тип кругов", f = "JumpCircleType", opts = {"Двойные", "Гексагон"}},
			{t = "slider", n = "Размер колец (%)", f = "JumpCircleSize", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		Hitboxes = {
			{t = "slider", n = "Прозрачность (%)", f = "HitboxTrans", min = 0, max = 95, step = 1},
		},
		HitEffectMyHits = {
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
		},
		ShowMusicPlayer = {
			{t = "slider", n = "Громкость (%)", f = "MusicVolume", min = 0, max = 200, step = 5, cb = function(v) musicSound.Volume = v / 100 end},
			{t = "toggle", n = "Повтор трека", f = "MusicLoop", cb = function(on)
				isLooping = on
				musicSound.Looped = on
				UI.btnLoop.TextColor3 = on and THEME.accent or THEME.text
			end},
			{t = "action", n = "Следующий трек", b = "Далее", run = function() playTrack(currentIndex + 1) end},
		},
		SpawnCar = {
			{t = "slider", n = "Скорость машины", f = "CarSpeed", min = 20, max = 450, step = 5, cb = function(v)
				if _G.OpusSetCarSpeed then _G.OpusSetCarSpeed(v) end
			end},
		},
		ScreenStretch = {
			{t = "slider", n = "Пропорция экрана", f = "StretchRatio", min = 0.4, max = 1.5, step = 0.05, cb = function(v)
				if _G.OpusSetStretch then _G.OpusSetStretch(v) end
			end},
		},
		GraffitiMode = {
			{t = "text", n = "ID стикера", f = "GraffitiId", max = 120, cb = function(v)
				if _G.OpusSetGraffitiId then _G.OpusSetGraffitiId(v) end
			end},
		},
		CustomSkybox = {
			{t = "text", n = "Путь / ID неба", f = "SkyboxId", max = 400, cb = function(v)
				if _G.OpusSetSkyboxId then _G.OpusSetSkyboxId(v) end
			end},
		},
		SuperDash = {
			{t = "slider", n = "Дистанция", f = "SuperDashDist", min = 20, max = 200, step = 5},
		},
		PngArt = {
			{t = "action", n = "Картинка меняется во вкладке «Темы»", b = "Темы", run = function()
				if tabs["Темы"] then tabs["Темы"].select() end
			end},
		},
		FurryTheme = {
			{t = "action", n = "Тема настраивается во вкладке «Темы»", b = "Темы", run = function()
				if tabs["Темы"] then tabs["Темы"].select() end
			end},
		},
		ACBypass = {
			{t = "action", n = "Полный скан вкладок и CoreGui", b = "Скан", run = function()
				if _G.OpusACScan then _G.OpusACScan(true) end
			end},
			{t = "action", n = "Статус в консоль", b = "Статус", run = function()
				if _G.OpusACStatus then _G.OpusACStatus() end
			end},
			{t = "slider", n = "Порог скорости", f = "ACSafeSpeed", min = 16, max = 100, step = 1},
		},
		ACSafeMove = {
			{t = "slider", n = "Порог скорости", f = "ACSafeSpeed", min = 16, max = 100, step = 1},
		},
		ACBlockReports = {
			{t = "action", n = "Сбросить счётчик блокировок", b = "Сброс", run = function()
				if _G.OpusAC then _G.OpusAC.blocked = 0 end
			end},
		},
		Optimize = {
			{t = "color", n = "Цвет эффектов", f = "FxColor"},
			{t = "toggle", n = "Тени", f = "OptShadows", cb = function() if type(_G.OpusOptReapply) == "function" then _G.OpusOptReapply() end end},
			{t = "toggle", n = "Чужие частицы и постэффекты", f = "OptFx", cb = function() if type(_G.OpusOptReapply) == "function" then _G.OpusOptReapply() end end},
			{t = "toggle", n = "Текстуры мира (кроме лиц)", f = "OptTex", cb = function() if type(_G.OpusOptReapply) == "function" then _G.OpusOptReapply() end end},
			{t = "toggle", n = "Волны воды", f = "OptWater", cb = function() if type(_G.OpusOptReapply) == "function" then _G.OpusOptReapply() end end},
		},
		AntiAfk = {
			{t = "action", n = "Быстрый перезаход на этот же сервер", b = "Перезаход", run = function()
				pcall(function()
					game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
				end)
			end},
		},
		Spectate = {
			{t = "action", n = "Следующий игрок", b = "Далее", run = function() if _G.OpusSpectateNext then _G.OpusSpectateNext() end end},
			{t = "action", n = "Вернуть камеру к себе", b = "К себе", run = function() if _G.OpusSpectateStop then _G.OpusSpectateStop() end end},
		},
		MenuScale = {
			{t = "slider", n = "Масштаб окна (%)", f = "UIScale", min = 0.6, max = 1.2, step = 0.05, cb = function()
				if UI.applyMenuScale then UI.applyMenuScale() end
			end},
		},
	}

	local function openSettings(card)
		local key = card:GetAttribute("OpusCfgKey")
		if not key then return end
		currentCard = card
		clearRows()

		local titleObj = card:FindFirstChildOfClass("TextLabel")
		local title = titleObj and titleObj.Text or key
		headLbl.Text = title
		subLbl.Text = (_G.OpusCardDesc and _G.OpusCardDesc[key]) or ""
		panel.Visible = true

		local toggler = _G.OpusCardToggles and _G.OpusCardToggles[key]
		rToggle("Функция включена", key, nil, toggler)

		local defs = DEFS[key]
		if defs then
			for _, d in ipairs(defs) do
				if d.t == "slider" then
					rSlider(d.n, d.f, d.min, d.max, d.step, d.cb)
				elseif d.t == "toggle" then
					rToggle(d.n, d.f, d.cb)
				elseif d.t == "choice" then
					rChoice(d.n, d.f, d.opts, d.cb)
				elseif d.t == "color" then
					rColor(d.n, d.f, d.cb)
				elseif d.t == "text" then
					rText(d.n, d.f, d.max or 64, d.cb)
				elseif d.t == "action" then
					rAction(d.n, d.b or "Выполнить", d.run)
				end
			end
		else
			rColor("Цвет эффектов", "FxColor")
			rNote("У этой функции нет отдельных параметров.")
		end

		if key == "Aim" and _G.OpusIgnorePanel then
			_G.OpusIgnorePanel()
		end

		local binds = _G.OpusKeybinds or {}
		local bindName = binds[title]
		rAction("Клавиша: " .. (bindName and ("[" .. bindName .. "]") or "не задана"), "Назначить", function()
			if _G.OpusBeginBind then _G.OpusBeginBind(currentCard) end
		end)
	end

	-- Список «кого не трогать» живёт в панели аима.
	local function ignoreNames()
		local out = {}
		for part in tostring(CFG.AimIgnore or ""):gmatch("[^,;\n]+") do
			local name = part:gsub("^%s+", ""):gsub("%s+$", "")
			if name ~= "" then out[#out + 1] = name end
		end
		return out
	end

	local function ignoreHas(list, name)
		for _, v in ipairs(list) do
			if v:lower() == name:lower() then return true end
		end
		return false
	end

	local function ignoreCommit(list)
		CFG.AimIgnore = table.concat(list, ", ")
		IGNORE.reload()
		saveConfig()
		if lockedModel and IGNORE.check(lockedModel) then lockedModel = nil end
	end

	local function ignoreRebuild()
		if currentCard then openSettings(currentCard) end
	end

	local function ignoreAdd(name)
		name = tostring(name or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if name == "" then return end
		local list = ignoreNames()
		if ignoreHas(list, name) then
			showToast("Уже в списке: " .. name, false)
			return
		end
		list[#list + 1] = name
		ignoreCommit(list)
		showToast("Не трогать: " .. name, true)
		ignoreRebuild()
	end

	_G.OpusIgnorePanel = function()
		rNote("Кого не трогать: аим пропускает эти ники.")
		local inputRow = makeRow(34)
		makeLabel(inputRow, "Ник", 10, 0, -260, 34)

		local box = Instance.new("TextBox", inputRow)
		box.AnchorPoint = Vector2.new(1, 0)
		box.Position = UDim2.new(1, -104, 0, 6)
		box.Size = UDim2.fromOffset(140, 22)
		themeBg(box, "off")
		box.BorderSizePixel = 0
		box.Font = Enum.Font.Gotham
		box.TextSize = 11
		themeText(box, "text")
		box.PlaceholderText = "ник"
		box.PlaceholderColor3 = THEME.sub
		box.Text = ""
		box.ClearTextOnFocus = false
		corner(box, 3)

		local addBtn = Instance.new("TextButton", inputRow)
		addBtn.AnchorPoint = Vector2.new(1, 0)
		addBtn.Position = UDim2.new(1, -10, 0, 6)
		addBtn.Size = UDim2.fromOffset(84, 22)
		themeBg(addBtn, "accent")
		addBtn.AutoButtonColor = false
		addBtn.Font = Enum.Font.GothamBold
		addBtn.TextSize = 11
		addBtn.Text = "Добавить"
		addBtn.TextColor3 = contrastText(THEME.accent)
		corner(addBtn, 3)

		addBtn.MouseButton1Click:Connect(function()
			ignoreAdd(box.Text)
		end)
		box.FocusLost:Connect(function(enter)
			if enter then ignoreAdd(box.Text) end
		end)

		local names = ignoreNames()
		if #names == 0 then
			rNote("Список пуст: аим трогает всех.")
		else
			for _, name in ipairs(names) do
				rAction("Не трогать: " .. name, "Убрать", function()
					local list = ignoreNames()
					for i = #list, 1, -1 do
						if list[i] == name then table.remove(list, i) end
					end
					ignoreCommit(list)
					ignoreRebuild()
				end)
			end
		end

		rAction("Добавить всех на сервере", "Всех", function()
			local list = ignoreNames()
			local added = 0
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and not ignoreHas(list, plr.Name) then
					list[#list + 1] = plr.Name
					added += 1
				end
			end
			if added == 0 then
				showToast("Все уже в списке", false)
				return
			end
			ignoreCommit(list)
			showToast("Добавлено: " .. added, true)
			ignoreRebuild()
		end)

		if #names > 0 then
			rAction("Очистить список", "Очистить", function()
				ignoreCommit({})
				ignoreRebuild()
			end)
		end

		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and not ignoreHas(names, plr.Name) then
				rAction(plr.DisplayName .. "  @" .. plr.Name, "Добавить", function()
					ignoreAdd(plr.Name)
				end)
			end
		end
	end

	backBtn.MouseButton1Click:Connect(function()
		panel.Visible = false
	end)

	bind(UIS.InputChanged, function(input)
		if activeSlider and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			activeSlider(input.Position.X)
		end
	end)
	bind(UIS.InputEnded, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if activeCommit then activeCommit() end
			activeSlider, activeCommit = nil, nil
		end
	end)

	_G.OpusOpenSettings = openSettings
end
OpusSettingsBuild()

-- ==========================================
-- 12.1 ВКЛАДКА «КОНФИГИ»: СОХРАНЕНИЕ В ФАЙЛ
-- Слоты лежат в OpusClient/configs/<имя>.json
-- ==========================================
local function OpusConfigsBuild()
	local SLOT_DIR = CONFIG_DIR .. "/configs"
	local tabCfg = tabs["Конфиги"] or createTab("Конфиги", "")
	local page = tabCfg.page

	-- Сетка карточек здесь не нужна: своя вертикальная раскладка.
	for _, ch in ipairs(page:GetChildren()) do
		if ch:IsA("UIGridLayout") then ch:Destroy() end
	end
	page.CanvasSize = UDim2.new()
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local layout = Instance.new("UIListLayout", page)
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder

	local function sanitize(name)
		local clean = tostring(name or ""):gsub('[\\/:*?"<>|]', "_"):gsub("%c", ""):gsub("%s+", " ")
		clean = clean:gsub("^%s+", ""):gsub("%s+$", "")
		return clean:sub(1, 32)
	end

	local function ensureSlots()
		if not fileIOReady() then return false end
		if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder(SLOT_DIR) then
			pcall(makefolder, SLOT_DIR)
		end
		return true
	end

	local function encodeSlot()
		local keys = {}
		for key, v in pairs(CFG) do
			local t = type(v)
			if t == "boolean" or t == "number" or t == "string" then
				keys[#keys + 1] = key
			end
		end
		table.sort(keys)
		local parts = {}
		for _, key in ipairs(keys) do
			parts[#parts + 1] = string.format("%q: %s", key, encodeCfgValue(CFG[key]))
		end
		return table.concat(parts, ",\n\t")
	end

	-- Применяем только известные ключи и только с совпадающим типом.
	local function applySlotData(data)
		local applied = 0
		for key, value in pairs(parseCfgValues(data)) do
			local t = type(value)
			if (t == "boolean" or t == "number" or t == "string") then
				local cur = CFG[key]
				if cur ~= nil and type(cur) == t then
					CFG[key] = value
					applied += 1
				end
			end
		end
		return applied
	end

	-- Как в мастере: перезапускаем обработчики всех ключей, что умеют применяться в рантайме.
	local function applyAllChanges()
		local changes = _G.OpusCardChange
		if not changes then return end
		for _, key in ipairs({
			"Optimize", "ClientSync", "ShowMusicPlayer", "NowPlayingWidget",
			"Aim", "ESP", "Tracers", "BeautyESP", "Hitboxes", "TargetEspShards",
			"HitEffectMyHits", "WorldColor", "CustomSkybox", "SpaceNight",
			"ArrayList", "PngArt", "Fly", "Bhop", "Particles", "Headgear",
			"Wings", "Trail", "Pets", "Aura", "SelfChams", "HeadlessKorblox",
			"CustomModel", "HpCounter", "Antifling", "SuperDash", "Dash",
			"AntiAfk", "Spectate", "MenuScale",
		}) do
			local fn = changes[key]
			if type(fn) == "function" then
				pcall(fn, CFG[key])
			end
		end
		-- Под-галочки оптимизации: мастер мог уже быть включён.
		if CFG.Optimize and type(_G.OpusOptReapply) == "function" then
			pcall(_G.OpusOptReapply)
		end
		-- Цвета и списки, которые не живут в карточках.
		if CFG.RainbowMode == false and CFG.Theme then
			for _, preset in ipairs(COLOR_THEMES) do
				if preset.name == CFG.Theme then
					applyColorTheme(preset, true)
					break
				end
			end
		end
		if IGNORE and IGNORE.reload then IGNORE.reload() end
		if _G.OpusParticlesApply and CFG.Particles then _G.OpusParticlesApply() end
		refreshAllCards()
		saveConfig()
	end

	local topRow = Instance.new("Frame", page)
	topRow.LayoutOrder = 1
	topRow.Size = UDim2.new(1, 0, 0, 40)
	topRow.BackgroundTransparency = 1

	local nameBox = Instance.new("TextBox", topRow)
	nameBox.Size = UDim2.new(1, -152, 0, 38)
	themeBg(nameBox, "card")
	nameBox.BackgroundTransparency = 0.15
	nameBox.BorderSizePixel = 0
	nameBox.Font = Enum.Font.Gotham
	nameBox.TextSize = 12
	themeText(nameBox, "text")
	nameBox.PlaceholderText = "Имя конфига, например pvp"
	nameBox.PlaceholderColor3 = THEME.sub
	nameBox.Text = ""
	nameBox.ClearTextOnFocus = false
	nameBox.TextXAlignment = Enum.TextXAlignment.Left
	corner(nameBox, 9)
	local namePad = Instance.new("UIPadding", nameBox)
	namePad.PaddingLeft = UDim.new(0, 12)
	stroke(nameBox, THEME.stroke, 0.35, 1)

	local saveBtn = Instance.new("TextButton", topRow)
	saveBtn.AnchorPoint = Vector2.new(1, 0)
	saveBtn.Position = UDim2.new(1, 0, 0, 0)
	saveBtn.Size = UDim2.fromOffset(140, 38)
	themeBg(saveBtn, "accent")
	saveBtn.AutoButtonColor = false
	saveBtn.Font = Enum.Font.GothamBold
	saveBtn.TextSize = 12
	saveBtn.Text = "Сохранить"
	saveBtn.TextColor3 = contrastText(THEME.accent)
	corner(saveBtn, 9)
	saveBtn.MouseEnter:Connect(function() saveBtn.BackgroundTransparency = 0.12 end)
	saveBtn.MouseLeave:Connect(function() saveBtn.BackgroundTransparency = 0 end)

	local hint = Instance.new("TextLabel", page)
	hint.LayoutOrder = 2
	hint.Size = UDim2.new(1, 0, 0, 18)
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 10
	hint.TextXAlignment = Enum.TextXAlignment.Left
	themeText(hint, "sub")
	hint.Text = fileIOReady()
		and ("Файлы: " .. SLOT_DIR .. ". Имя без расширения. Сохранение перезаписывает слот.")
		or "Файловые функции исполнителя недоступны: сохранение выключено."

	local toolsRow = Instance.new("Frame", page)
	toolsRow.LayoutOrder = 3
	toolsRow.Size = UDim2.new(1, 0, 0, 30)
	toolsRow.BackgroundTransparency = 1

	local refreshBtn = Instance.new("TextButton", toolsRow)
	refreshBtn.Size = UDim2.fromOffset(140, 28)
	themeBg(refreshBtn, "card")
	refreshBtn.BackgroundTransparency = 0.2
	refreshBtn.AutoButtonColor = false
	refreshBtn.Font = Enum.Font.GothamMedium
	refreshBtn.TextSize = 11
	themeText(refreshBtn, "text")
	refreshBtn.Text = "Обновить список"
	corner(refreshBtn, 8)
	stroke(refreshBtn, THEME.stroke, 0.45, 1)

	local openCfgBtn = Instance.new("TextButton", toolsRow)
	openCfgBtn.Position = UDim2.fromOffset(150, 0)
	openCfgBtn.Size = UDim2.fromOffset(170, 28)
	themeBg(openCfgBtn, "card")
	openCfgBtn.BackgroundTransparency = 0.2
	openCfgBtn.AutoButtonColor = false
	openCfgBtn.Font = Enum.Font.GothamMedium
	openCfgBtn.TextSize = 11
	themeText(openCfgBtn, "text")
	openCfgBtn.Text = "Сохранить текущий config.json"
	corner(openCfgBtn, 8)
	stroke(openCfgBtn, THEME.stroke, 0.45, 1)

	local sectionLbl = Instance.new("TextLabel", page)
	sectionLbl.LayoutOrder = 4
	sectionLbl.Size = UDim2.new(1, 0, 0, 16)
	sectionLbl.BackgroundTransparency = 1
	sectionLbl.Font = Enum.Font.GothamBold
	sectionLbl.TextSize = 9
	sectionLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(sectionLbl, "sub")
	sectionLbl.Text = "СОХРАНЁННЫЕ КОНФИГИ"

	local listHolder = Instance.new("Frame", page)
	listHolder.LayoutOrder = 5
	listHolder.Size = UDim2.new(1, 0, 0, 0)
	listHolder.AutomaticSize = Enum.AutomaticSize.Y
	listHolder.BackgroundTransparency = 1
	local listLayout = Instance.new("UIListLayout", listHolder)
	listLayout.Padding = UDim.new(0, 8)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder

	local searchAnchor = Instance.new("TextButton", page)
	searchAnchor.LayoutOrder = 0
	searchAnchor.Size = UDim2.new(1, 0, 0, 1)
	searchAnchor.BackgroundTransparency = 1
	searchAnchor.Text = ""
	searchAnchor.AutoButtonColor = false

	local function loadSlot(path, base)
		if not fileIOReady() then return end
		local ok, data = pcall(readfile, path)
		if not ok or type(data) ~= "string" or data == "" then
			showToast("Конфиг: чтение не удалось", false)
			return
		end
		local applied = applySlotData(data)
		saveConfig()
		refreshAllCards()
		applyAllChanges()
		playSound(true)
		showToast(string.format("Конфиг «%s»: применено %d", base, applied), applied > 0)
	end

	local function deleteSlot(path, base)
		if type(delfile) ~= "function" then return end
		if pcall(delfile, path) then
			showToast("Конфиг удалён: " .. base, false)
			playSound(false)
		end
	end

	local renderList

	local function makeSlotRow(item, index)
		local row = Instance.new("Frame", listHolder)
		row.LayoutOrder = index
		row.Size = UDim2.new(1, 0, 0, 48)
		themeBg(row, "card")
		row.BackgroundTransparency = 0.1
		row.BorderSizePixel = 0
		corner(row, 9)
		stroke(row, THEME.stroke, 0.45, 1)

		local nameLbl = Instance.new("TextLabel", row)
		nameLbl.Position = UDim2.fromOffset(14, 0)
		nameLbl.Size = UDim2.new(1, -170, 1, 0)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.GothamMedium
		nameLbl.TextSize = 12
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		themeText(nameLbl, "text")
		nameLbl.Text = item.base

		local loadBtn = Instance.new("TextButton", row)
		loadBtn.AnchorPoint = Vector2.new(1, 0.5)
		loadBtn.Position = UDim2.new(1, -52, 0.5, 0)
		loadBtn.Size = UDim2.fromOffset(88, 30)
		themeBg(loadBtn, "accent")
		loadBtn.BackgroundTransparency = 0.1
		loadBtn.AutoButtonColor = false
		loadBtn.Font = Enum.Font.GothamBold
		loadBtn.TextSize = 11
		loadBtn.TextColor3 = contrastText(THEME.accent)
		loadBtn.Text = "Загрузить"
		corner(loadBtn, 8)
		loadBtn.MouseButton1Click:Connect(function()
			loadSlot(item.path, item.base)
		end)

		local delBtn = Instance.new("TextButton", row)
		delBtn.AnchorPoint = Vector2.new(1, 0.5)
		delBtn.Position = UDim2.new(1, -12, 0.5, 0)
		delBtn.Size = UDim2.fromOffset(30, 30)
		themeBg(delBtn, "off")
		delBtn.BackgroundTransparency = 0.35
		delBtn.AutoButtonColor = false
		delBtn.Font = Enum.Font.GothamBold
		delBtn.TextSize = 12
		themeText(delBtn, "sub")
		delBtn.Text = "X"
		corner(delBtn, 8)
		delBtn.MouseEnter:Connect(function() delBtn.TextColor3 = Color3.fromRGB(255, 110, 110) end)
		delBtn.MouseLeave:Connect(function() themeText(delBtn, "sub") end)
		delBtn.MouseButton1Click:Connect(function()
			deleteSlot(item.path, item.base)
			renderList()
		end)

		row.MouseEnter:Connect(function()
			themeBg(row, "cardHover")
		end)
		row.MouseLeave:Connect(function()
			themeBg(row, "card")
		end)
	end

	renderList = function()
		for _, ch in ipairs(listHolder:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end

		local items = {}
		if fileIOReady() and type(listfiles) == "function" then
			local ok, files = pcall(listfiles, SLOT_DIR)
			if ok and type(files) == "table" then
				for _, path in ipairs(files) do
					local fileName = path:match("([^\\/]+)$") or path
					if fileName:sub(-5) == ".json" then
						items[#items + 1] = {path = path, base = fileName:sub(1, -6)}
					end
				end
			end
		end
		table.sort(items, function(a, b) return a.base:lower() < b.base:lower() end)

		sectionLbl.Text = string.format("СОХРАНЁННЫЕ КОНФИГИ (%d)", #items)
		if #items == 0 then
			local empty = Instance.new("TextLabel", listHolder)
			empty.LayoutOrder = 1
			empty.Size = UDim2.new(1, 0, 0, 34)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.Gotham
			empty.TextSize = 11
			empty.TextXAlignment = Enum.TextXAlignment.Left
			themeText(empty, "sub")
			empty.Text = "Пока пусто: введите имя сверху и нажмите «Сохранить»."
			return
		end
		for i, item in ipairs(items) do
			makeSlotRow(item, i)
		end
	end

	local function saveSlot()
		local base = sanitize(nameBox.Text)
		if base == "" then
			showToast("Конфиг: введите имя файла", false)
			return
		end
		if not ensureSlots() then
			showToast("Конфиг: нет доступа к файлам", false)
			return
		end
		nameBox.Text = base
		local path = SLOT_DIR .. "/" .. base .. ".json"
		local existed = type(isfile) == "function" and isfile(path)
		local ok = pcall(writefile, path, "{\n\t" .. encodeSlot() .. "\n}\n")
		if ok then
			playSound(true)
			showToast(existed and ("Конфиг перезаписан: " .. base) or ("Конфиг сохранён: " .. base), true)
			renderList()
		else
			showToast("Конфиг: запись не удалась", false)
		end
	end

	saveBtn.MouseButton1Click:Connect(saveSlot)
	nameBox.FocusLost:Connect(function(enter)
		if enter then saveSlot() end
	end)
	refreshBtn.MouseButton1Click:Connect(function()
		playSound(true)
		renderList()
	end)
	openCfgBtn.MouseButton1Click:Connect(function()
		playSound(true)
		saveConfig()
		showToast("config.json обновлён: " .. CONFIG_PATH, true)
	end)

	UI.cardIndex[#UI.cardIndex + 1] = {
		card = searchAnchor, tab = tabCfg,
		title = "Сохранить конфиг в файл",
		desc = "Слоты конфигов: имя, сохранение, загрузка, удаление.",
		key = "ConfigsSave",
	}
	UI.cardIndex[#UI.cardIndex + 1] = {
		card = searchAnchor, tab = tabCfg,
		title = "Загрузить конфиг из файла",
		desc = "Список слотов в OpusClient/configs, загрузка и удаление.",
		key = "ConfigsLoad",
	}

	if not fileIOReady() then
		saveBtn.Active = false
		saveBtn.BackgroundTransparency = 0.6
		openCfgBtn.Active = false
	end
	renderList()
end
OpusConfigsBuild()

-- ==========================================
-- 12.2 АНТИЧИТ: ГЛУШЕНИЕ ДЕТЕКТА
-- Хуки через executor API, всё в pcall: без них модуль просто молчит.
-- ==========================================
local function OpusAntiCheat()
	CFG.ACBypass = CFG.ACBypass or false
	CFG.ACAutoScan = (CFG.ACAutoScan == nil) and true or CFG.ACAutoScan
	CFG.ACBlockReports = (CFG.ACBlockReports == nil) and true or CFG.ACBlockReports
	CFG.ACKickGuard = (CFG.ACKickGuard == nil) and true or CFG.ACKickGuard
	CFG.ACSafeMove = CFG.ACSafeMove or false
	CFG.ACSafeSpeed = CFG.ACSafeSpeed or 32

	local AC = _G.OpusAC or { removed = 0, blocked = 0, scans = 0, hooks = 0, last = "—" }
	_G.OpusAC = AC

	local tabAC = tabs["Античит"] or createTab("Античит", "")
	local page = tabAC.page

	-- Широкий список: что считаем клиентским автобан-скриптом.
	local AC_ANY = {
		"anticheat", "antichit", "watchdog", "cheatdetect", "cheatcheck",
		"aimdetect", "espdetect", "speeddetect", "flydetect", "noclipdetect",
		"autoban", "banhammer", "sentinel", "cheatguard", "acscript",
		"aclocal", "serverguard", "exploithub", "suspicious",
	}
	-- Узкий список: что глушим на отправке в сервер.
	local AC_STRICT = {
		"anticheat", "antichit", "watchdog", "cheatdetect",
		"aimdetect", "espdetect", "speeddetect", "flydetect",
		"noclipdetect", "banhammer", "serverguard",
	}

	local function norm(s)
		return tostring(s or ""):lower():gsub("[%s_%-%./%[%]%(%)]", "")
	end

	local function matches(name, set)
		local n = norm(name)
		if n == "" then return false end
		for _, word in ipairs(set) do
			if n:find(word, 1, true) then return true end
		end
		return false
	end

	local function rootsList(deep)
		local out = {}
		pcall(function() out[#out + 1] = game:GetService("ReplicatedFirst") end)
		local ps = player:FindFirstChild("PlayerScripts")
		if ps then out[#out + 1] = ps end
		local pg = player:FindFirstChild("PlayerGui")
		if pg then out[#out + 1] = pg end
		if deep then
			pcall(function() out[#out + 1] = game:GetService("CoreGui") end)
			out[#out + 1] = workspace
		end
		return out
	end

	local function acScan(deep)
		local hits = 0
		for _, root in ipairs(rootsList(deep)) do
			local ok, descs = pcall(function() return root:GetDescendants() end)
			if ok and descs then
				for _, d in ipairs(descs) do
					if d:IsA("LocalScript") and not d.Disabled and matches(d.Name, AC_ANY) then
						if pcall(function() d.Disabled = true end) then
							hits += 1
						end
					end
				end
			end
		end
		AC.removed += hits
		AC.scans += 1
		AC.last = os.date("%H:%M:%S")
		return hits
	end

	-- ---------- Хуки ----------
	local function hookKick()
		if AC.kickHooked then return true end
		if type(hookfunction) ~= "function" then return false end
		local orig
		local ok = pcall(function()
			orig = hookfunction(player.Kick, function(self, ...)
				if CFG.ACBypass and CFG.ACKickGuard then
					AC.blocked += 1
					return nil
				end
				if orig then return orig(self, ...) end
				return nil
			end)
		end)
		if ok and orig ~= nil then
			AC.kickHooked = true
			AC.hooks += 1
			return true
		end
		return false
	end

	local function hookNamecall()
		if AC.nameHooked then return true end
		if type(hookmetamethod) ~= "function" or type(getnamecallmethod) ~= "function" then return false end
		local old
		local ok = pcall(function()
			old = hookmetamethod(game, "__namecall", function(self, ...)
				local method = getnamecallmethod()
				if CFG.ACBypass then
					if method == "Kick" and CFG.ACKickGuard then
						AC.blocked += 1
						return nil
					end
					if CFG.ACBlockReports and (method == "FireServer" or method == "InvokeServer" or method == "Fire") then
						-- Сначала checkcaller: свои вызовы не трогаем вообще,
						-- чтение self.Name — только для чужих.
						local mine = type(checkcaller) == "function" and checkcaller() or false
						if not mine and typeof(self) == "Instance" then
							local okName, nm = pcall(function() return self.Name end)
							if okName and matches(nm, AC_STRICT) then
								AC.blocked += 1
								return nil
							end
						end
					end
				end
				return old(self, ...)
			end)
		end)
		if ok and old ~= nil then
			AC.nameHooked = true
			AC.hooks += 1
			return true
		end
		return false
	end

	-- ---------- Автоскан ----------
	local scanConns = {}
	local pending = false
	_G.OpusAntiCheatUnload = function()
		for _, c in ipairs(scanConns) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(scanConns)
	end
	local function queueScan()
		if pending then return end
		pending = true
		task.delay(0.6, function()
			pending = false
			if CFG.ACBypass and CFG.ACAutoScan then acScan(false) end
		end)
	end

	local function watchRoots()
		if #scanConns > 0 then return end
		pcall(function()
			scanConns[#scanConns + 1] = game:GetService("ReplicatedFirst").ChildAdded:Connect(queueScan)
		end)
		local function bindPlayerArea()
			for _, areaName in ipairs({ "PlayerScripts", "PlayerGui" }) do
				local area = player:FindFirstChild(areaName)
				if area then
					scanConns[#scanConns + 1] = area.ChildAdded:Connect(queueScan)
				end
			end
		end
		bindPlayerArea()
		scanConns[#scanConns + 1] = player.ChildAdded:Connect(function(child)
			if child.Name == "PlayerScripts" or child.Name == "PlayerGui" then
				task.defer(function()
					scanConns[#scanConns + 1] = child.ChildAdded:Connect(queueScan)
					queueScan()
				end)
			end
		end)
	end

	local function acApply()
		local hitScripts = acScan(true)
		local kick = hookKick()
		local name = hookNamecall()
		if CFG.ACAutoScan then watchRoots() end
		AC.last = os.date("%H:%M:%S")
		AC.hooks = (kick and 1 or 0) + (name and 1 or 0)
		print(string.format("[Opus] античит: выключено %d скриптов, хуки: kick=%s namecall=%s",
			hitScripts, tostring(kick), tostring(name)))
		showToast(string.format("Защита: скриптов %d, хуки %d/2", hitScripts, AC.hooks), true)
		return hitScripts, kick, name
	end

	_G.OpusACScan = function(deep)
		if not CFG.ACBypass then return 0 end
		local hits = acScan(deep ~= false)
		hookKick()
		hookNamecall()
		return hits
	end

	_G.OpusACStatus = function()
		print(string.format("[Opus] античит: активно=%s, сканов=%d, скриптов выкл=%d, вызовов блок=%d, хуки=%d, последний=%s",
			tostring(CFG.ACBypass), AC.scans, AC.removed, AC.blocked, AC.hooks, tostring(AC.last)))
		return AC
	end

	-- ---------- Карточки ----------
	addCard(tabAC, "Обход античита", "Выключает локальные скрипты детекта и ставит хуки на Kick и отчёты в сервер.", "ACBypass", function(on)
		if on then
			acApply()
		else
			showToast("Обход выключен, хуки в режиме пропуска", false)
		end
	end)

	addCard(tabAC, "Автопоиск детекта", "Каждые новые скрипты в PlayerScripts, PlayerGui и ReplicatedFirst проверяются и гасятся.", "ACAutoScan", function(on)
		if on and CFG.ACBypass then
			watchRoots()
			acScan(false)
		end
	end)

	addCard(tabAC, "Глушить отчёты", "Блокирует FireServer и InvokeServer к ремоутам с именами вида AntiCheat, Watchdog, SpeedDetect.", "ACBlockReports", function(on)
		if on then hookNamecall() end
	end)

	addCard(tabAC, "Перехват Kick", "Гасит локальный вызов Player:Kick и namecall Kick, пока обход включён.", "ACKickGuard", function(on)
		if on then hookKick() end
	end)

	addCard(tabAC, "Тихий мувмент", "Держит WalkSpeed не выше порога, чтобы серверный чек скорости не срабатывал.", "ACSafeMove", function(on)
		if on and CFG.ACBypass then
			showToast(string.format("Скорость ограничена: %d", CFG.ACSafeSpeed), true)
		end
	end)

	CFG.ACScanBtn = false
	addCard(tabAC, "Пересканировать", "Полный проход по CoreGui, workspace, PlayerGui и PlayerScripts. Счётчики в консоли.", "ACScanBtn", function(on)
		if not on then return end
		local hits = acScan(true)
		hookKick()
		hookNamecall()
		CFG.ACScanBtn = false
		refreshAllCards()
		showToast(string.format("Скан: выключено %d, всего %d", hits, AC.removed), true)
	end)

	CFG.ACStatusBtn = false
	addCard(tabAC, "Статус защиты", "Печатает в консоль: сканы, выключенные скрипты, заблокированные вызовы, хуки.", "ACStatusBtn", function(on)
		if not on then return end
		_G.OpusACStatus()
		CFG.ACStatusBtn = false
		refreshAllCards()
		showToast(string.format("Сканов %d, скриптов %d, блок %d", AC.scans, AC.removed, AC.blocked), true)
	end)

	-- ---------- Тихий мувмент ----------
	local moveTimer = 0
	OPUS.tick(function(dt)
		if not CFG.ACBypass or not CFG.ACSafeMove then return end
		-- Спорткар живёт на своей скорости: резать её каждые 0.2 с —
		-- бесконечный конфликт, машина то едет, то дёргается.
		if CFG.SpawnCar then return end
		moveTimer += dt
		if moveTimer < 0.2 then return end
		moveTimer = 0
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.WalkSpeed > CFG.ACSafeSpeed then
			hum.WalkSpeed = CFG.ACSafeSpeed
		end
	end)

	-- Хуки ставим сразу: при выключенном обходе они просто пропускают вызов.
	-- Скан и watchRoots — только с включённым обходом: без него глушить
	-- чужие LocalScript нельзя.
	task.defer(function()
		hookKick()
		hookNamecall()
		if CFG.ACBypass then
			acApply()
		end
	end)

	-- Вкладка создана после Части 1: ПКМ-бинды к её карточкам подключаем здесь.
	if type(_G.OpusAttachBindToCard) == "function" then
		for _, ch in ipairs(page:GetChildren()) do
			_G.OpusAttachBindToCard(ch)
		end
		bind(page.ChildAdded, function(ch)
			task.defer(_G.OpusAttachBindToCard, ch)
		end)
	end
end
OpusAntiCheat()


-- ==========================================
-- Заставка запуска удалена: меню открывается сразу.
-- Сохранённый масштаб меню применяем здесь.
-- ==========================================
UI.applyMenuScale()

_G.OpusClientUnload = function()
	isAlive = false
	-- Единый реестр выгрузчиков частей: новые части просто добавляют имя в список.
	for _, name in ipairs(OPUS.unloadNames) do
		local fn = _G[name]
		if type(fn) == "function" then pcall(fn) end
	end
	table.clear(OPUS.tickers)
	for _, conn in pairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(connections)

	for _, co in pairs(threads) do
		pcall(function() task.cancel(co) end)
	end
	table.clear(threads)

	clearEsp()
	clearCyberGrid()
	clearTrailAttachments()

	-- Восстановление прозрачности скина и аксессуаров
	local char = player.Character
	if char then
		local hl = char:FindFirstChild("SelfChams")
		if hl then hl:Destroy() end
		local ex = char:FindFirstChild("CharVisualExtras")
		if ex then ex:Destroy() end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.WalkSpeed = BASE_SPEED end
	end
	for p, t in pairs(savedTrans) do
		if p and p.Parent then p.Transparency = t end
	end
	table.clear(savedTrans)

	-- Восстановление камеры, мыши и освещения
	if _G.OpusSpectating then
		_G.OpusSpectating = false
		local myHum = char and char:FindFirstChildOfClass("Humanoid")
		if camera and myHum then camera.CameraSubject = myHum end
	end
	if OPUS.afkConn then
		pcall(function() OPUS.afkConn:Disconnect() end)
		OPUS.afkConn = nil
	end
	if cursorHidByScript then UIS.MouseIconEnabled = true end
	if camera then camera.FieldOfView = DEFAULT_FOV end
	Lighting.ClockTime = DEFAULT_CLOCK
	Lighting.FogEnd = DEFAULT_FOG_END
	Lighting.FogColor = DEFAULT_FOG_COLOR
	if bloom and bloom.Parent then bloom.Enabled = false end
	if colorCorr and colorCorr.Parent then colorCorr.Enabled = false end
	if UI.launchBlurTween then
		pcall(function() UI.launchBlurTween:Cancel() end)
		UI.launchBlurTween = nil
	end
	if menuBlur and menuBlur.Parent then menuBlur.Size = 0 end
	if customSky and customSky.Parent then customSky:Destroy() end
	if musicSound and musicSound.Parent then musicSound:Stop() end

	if type(_G.OpusOptimizeRestore) == "function" then pcall(_G.OpusOptimizeRestore) end
	if type(_G.OpusWorldRestore) == "function" then pcall(_G.OpusWorldRestore) end
	if type(_G.OpusCoreGui) == "function" then pcall(_G.OpusCoreGui, false) end
	if UI.beautyEspLayer and UI.beautyEspLayer.Parent then UI.beautyEspLayer:Destroy() end
	if vFolder and vFolder.Parent then vFolder:Destroy() end
	if gui and gui.Parent then gui:Destroy() end
end

-- Первый сбор вкладки «Избранное»: копии карточек со звёздочками.
if OPUS.fav then OPUS.fav.rebuild() end

