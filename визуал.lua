-- ==========================================
-- ClearSight v3.0 (FIXED & OPTIMIZED)
-- LocalScript: StarterPlayer -> StarterPlayerScripts -> ClearSight
-- ==========================================


-- 1. Выгрузка предыдущей копии скрипта при повторном запуске
if type(_G.ClearSightClientUnload) == "function" then
	pcall(_G.ClearSightClientUnload)
end
-- Одиночный LogBat (старая версия скрипта) перед встраиванием: убираем его модель
-- и коннекты, иначе скрытый персонаж останется после правки скрипта.
if type(_G.LogBatCleanup) == "function" then
	pcall(_G.LogBatCleanup)
	_G.LogBatCleanup = nil
end

local Players = game:GetService("Players")
local StatsService = game:GetService("Stats")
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
-- ЕДИНЫЙ РЕЕСТР РАНТАЙМА ClearSight (v4.0)
-- Один RenderStepped на весь скрипт: части регистрируют тикеры через ClearSight.tick().
-- serviceKeys — служебные флаги конфига, которые не должны попадать в ArrayList.
-- ==========================================
local ClearSight = {
	tickers = {},
	unloadNames = {
		"ClearSightPart2Unload", "ClearSightPart3Unload", "ClearSightPart4Unload",
		"ClearSightPart5Unload", "ClearSightPart6Unload",
		"ClearSightPart12Unload", "ClearSightPart13Unload", "ClearSightPart14Unload", "ClearSightPart15Unload", "ClearSightPart16Unload",
		"ClearSightAntiCheatUnload", "ClearSightFlyStop", "ClearSightAntiflingRestore",
	},
	serviceKeys = {
		Theme = true, PngArt = true,
		ArrayList = true,
		ClientSync = true, ChatNotifications = true, ChatRainbowNick = true, ChatStarNick = true,
		StealSkinBtn = true,
		EspNames = true,
		TargetMarker = true, SpoofDetect = true,
		SkyboxId = true, CarSpeed = true, StretchRatio = true, GraffitiId = true,
		PngArtId = true, ArtSprite = true,
		ArtSize = true, ArtCols = true, ArtRows = true, ArtFps = true,
		ArtTexW = true, ArtTexH = true, ArtX = true, ArtY = true,
		ArtGifFrames = true,
		MenuSounds = true, MenuSoundPreset = true, MenuSoundVol = true, MenuSoundCustom = true,
		MenuMusic = true, MenuMusicVol = true, MenuMusicId = true,
		SpinSpeed = true,
		MusicId = true, MusicVol = true, MusicX = true, MusicY = true,
		MusicLyrics = true, MusicLyricsText = true, MusicLyricsStep = true,
		BatSantaHat = true,
		WinterMenu = true, WinterMenuHat = true, WinterMenuBgSnow = true, WinterSnowRegrow = true,
		WingsHDStyle = true, WingsHDScale = true, WingsHDColor = true, WingsHDTrails = true,
		KaguneCount = true, KaguneStyle = true, KaguneScale = true, KaguneFX = true,
		ChatNickR = true, ChatNickG = true, ChatNickB = true,
		-- Поднастройки модулей: true по умолчанию, но модуль выключен —
		-- в ArrayList им не место.
		BatFling = true, BatHit = true, EspHpBar = true,
		BeautyEspHealth = true, BeautyEspNames = true, BeautyEspDist = true,
		BeautyEspSkeleton = true, BeautyEspGlow = true,
		BeautyEspStyle = true, BeautyEspAlpha = true, BeautyEspRange = true,
		TargetEspShards = true,
		WorldClouds = true, ParticleGlow = true,
		ACAutoScan = true, ACBlockReports = true, ACKickGuard = true,
		MigratedLegacy = true, AimIgnore = true, ModelType = true,
		MenuScale = true, Panic = true, EmotePreset = true,
		PlayerTpSpeed = true,
		UiVisuals = true, BeautyESP = true, EspHighlight = true,
		WmAvatar = true, WmName = true, WmPing = true, WmHealth = true, WmY = true, WmX = true,
		WmPlace = true, WmSpeed = true,
		BhopAutoJump = true,
		RainFullMap = true, RainRadius = true, RainCount = true,
		CubesFullMap = true, CubesRadius = true, CubesCount = true,
		LightningFullMap = true, LightningRadius = true,
		GridFullMap = true, GridRadius = true, GridLimit = true,
		ScannerFullMap = true, ScannerRadius = true,
		SparklesFullMap = true, SparklesRadius = true, ParticlesFullMap = true,
		HaloSpeed = true, HaloHeight = true,
		CrystalCount = true, CrystalRadius = true, VfxScale = true, BottomType = true,
		SkyObjectType = true, SynthSunColor = true,
		BackWeaponType = true, BackWeaponColor = true,
		BladeFanCount = true,
		GlowEyes = true, GlowEyesColor = true, FaceMaskType = true, FaceMaskColor = true,
		LimbFlowType = true, BraceletsColor = true,
		GroundFxType = true, StepPrintColor = true, LandImpact = true, LandImpactColor = true,
		SakuraColor = true, FirefliesColor = true,
		WorldRunesColor = true, GroundMistColor = true,
		KillEffectType = true, KillEffectColor = true,
		Hitmarker = true, HitmarkerSound = true, HitmarkerColor = true,
		ShotTracers = true, ShotTracerColor = true, CameraTilt = true, CameraTiltAngle = true,
		Keystrokes = true, KeystrokesX = true, KeystrokesY = true, VignetteMode = true,
		VignetteLowHp = true, VignetteColor = true,
		DroneSpeed = true, DroneRadius = true, DronePower = true,
		DroneFling = true, DroneColor = true, MigratedSubEffectsV2 = true,
		OptShadows = true, OptFx = true, OptTex = true, OptWater = true,
	},
	noSettings = { ClientSync = true },
}
_G.ClearSightRuntime = ClearSight

-- Ввод пользователя → рабочий ресурс: цифры → rbxassetid://, URL/asset → как есть,
-- путь к файлу на диске → getcustomasset (Xeno). nil, если прочитать не удалось.
function ClearSight.resolveAsset(raw)
	if type(raw) ~= "string" then return nil end
	local s = raw:gsub("^%s+", ""):gsub("%s+$", "")
	-- Внешние кавычки Windows «Копировать как путь»: "C:\..." и 'C:\...'
	s = s:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
	s = s:gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" then return nil end
	if s:match("^%d+$") then return "rbxassetid://" .. s end
	local low = s:lower()
	if low:match("^https?://") or low:match("^rbxasset") then return s end
	local looksPath = s:match("^%a:[/\\]") or s:match("^\\\\") or s:match("[/\\]") or low:match("%.[a-z0-9]+$")
	if looksPath then
		local fn = getcustomasset or getsynasset
		if type(fn) == "function" then
			local ok, asset = pcall(fn, s)
			if ok and type(asset) == "string" and asset ~= "" then return asset end
		end
		-- Абсолютный путь Windows: копируем байты в ClearSight/assets и берём оттуда.
		local isAbs = s:match("^%a:[/\\]") or s:match("^\\\\")
		if isAbs and type(readfile) == "function" and type(writefile) == "function" then
			local name = s:match("([^/\\]+)$") or "asset"
			local okR, data = pcall(readfile, s)
			if okR and type(data) == "string" and data ~= "" then
				local dest = "ClearSight/assets/" .. name
				local okW = pcall(function()
					if type(isfolder) == "function" and type(makefolder) == "function" then
						-- Родитель ClearSight создаём первым: на чистом запуске
						-- makefolder("ClearSight/assets") падает без него.
						if not isfolder("ClearSight") then makefolder("ClearSight") end
						if not isfolder("ClearSight/assets") then makefolder("ClearSight/assets") end
					end
					writefile(dest, data)
				end)
				if okW and type(fn) == "function" then
					local okA, asset = pcall(fn, dest)
					if okA and type(asset) == "string" and asset ~= "" then return asset end
				end
			end
		end
		return nil
	end
	return s
end

-- Безопасный разбор клавиши из конфига: опечатка не роняет InputBegan.
local function resolveKeyCode(raw, fallback)
	local name = tostring(raw or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if name ~= "" then
		local ok, code = pcall(function() return Enum.KeyCode:FromName(name) end)
		if ok and typeof(code) == "EnumItem" then return code end
	end
	return fallback
end

-- Регистрация тикера возвращает функцию отписки: каждый тикер можно выключить отдельно.
function ClearSight.tick(fn)
	if type(fn) ~= "function" then
		return function() end
	end
	local entry = {fn = fn, off = false}
	table.insert(ClearSight.tickers, entry)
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
	GridFullMap = false,
	GridRadius = 120,
	GridLimit = 45,
	BlackHoleSky = false,
	SkyObjectType = "Чёрная дыра",
	SynthSunColor = "",
	LightningStorm = false,
	LightningFullMap = false,
	LightningRadius = 85,
	WorldScanner = false,
	ScannerFullMap = false,
	ScannerRadius = 170,
	MagicCircle = false,
	FloatingCubes = false,
	CubesFullMap = false,
	CubesRadius = 50,
	CubesCount = 16,
	NeonRain = false,
	RainFullMap = false,
	RainRadius = 90,
	RainCount = 80,
	SpaceNight = false,
	HyperFOV = false,
	CameraTilt = false,
	CameraTiltAngle = 3.5,
	SakuraColor = "",
	FirefliesColor = "",
	WorldRunesColor = "",
	GroundMistColor = "",

	-- Боевые, камерные и HUD-визуалы
	KillEffectType = "Столб света",
	KillEffectColor = "",
	Hitmarker = false,
	HitmarkerSound = "Колокольчик",
	HitmarkerColor = "",
	ShotTracers = false,
	ShotTracerColor = "",
	Keystrokes = false,
	KeystrokesX = -99999,
	KeystrokesY = -99999,
	VignetteMode = "Нет",
	VignetteLowHp = true,
	VignetteColor = "",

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
	Trail = false,
	TrailType = "Неон",
	JumpCircle = false,
	JumpCircleType = "Двойные",
	GroundCards = false,
	GroundFxType = "Карточки",
	StepPrintColor = "",
	WorldParticles = false,
	ParticlesFullMap = false,
	SparklesFullMap = false,
	SparklesRadius = 70,
	BackWeaponType = "Нет",
	BackWeaponColor = "",
	BladeFanCount = 5,
	GlowEyes = false,
	GlowEyesColor = "",
	FaceMaskType = "Нет",
	FaceMaskColor = "",
	LimbFlowType = "Линии",
	BraceletsColor = "",
	LandImpact = false,
	LandImpactColor = "",

	-- Вкладка: Бой и Движение
	Aim = false,
	Bhop = false,
	Dash = false,
	ESP = false,
	Tracers = false,
	CustomCrosshair = false,
	FpvDrone = false,
	DroneSpeed = 75,
	DroneRadius = 26,
	DronePower = 140,
	DroneFling = true,
	DroneColor = "",
	MigratedSubEffectsV2 = false,
	Theme = "Steel Blue",

	-- Параметры функций (шестерёнка на карточке)
	Fly = false,
	FlySpeed = 80,
	AimSmooth = 35,
	AimMode = "Ближайший",
	AimWalls = "Нельзя через стены",
	AimIgnore = "",
	AimKey = "G",
	FovValue = 108,
	BhopMax = 48,
	BhopBoost = 3.5,
	BhopAutoJump = false,
	DashDist = 26,
	DashTime = 0.3,
	DashKey = "LeftControl",
	FarDashKey = "Q",
	SuperDashDist = 55,
	EspFill = 65,
	EspNames = true,
	EspHpBar = true,
	EspHighlight = true,
	EspColor = "#A0BEFF",
	BeautyESP = false,
	BeautyEspStyle = "Уголки",
	BeautyEspColor = "#FF4D4D",
	BeautyEspAlpha = 90,
	BeautyEspRange = 600,
	BeautyEspHealth = true,
	BeautyEspNames = true,
	BeautyEspDist = true,
	BeautyEspSkeleton = true,
	BeautyEspGlow = true,
	TargetEspShards = false,
	TargetEspColor = "",
	TargetMarker = false,
	TracerThick = 2,
	TracerColor = "#A0BEFF",
	TracerOrigin = "Низ экрана",
	HitboxTrans = 65,
	JumpCircleSize = 100,
	TrailLife = 0.9,
	-- Собственные цвета эффектов: "" = акцент темы (см. getVisualColor).
	FxColor = "#6E91FF",
	LightningColor = "",
	ScannerColor = "",
	MagicCircleColor = "",
	CubesColor = "",
	RainColor = "",
	GridColor = "",
	BlackHoleColor = "",
	WingsColor = "",
	HeadgearColor = "",
	AuraColor = "",
	TrailColor = "",
	BottomColor = "",
	JumpCircleColor = "",
	PetsColor = "",
	SelfChamsColor = "",
	HitEffectColor = "",
	DashColor = "",
	StandColor = "",
	-- Цвета эффектов (12 пипеток в настройках функций)
	MeteorColor = "",
	ShineColor = "",
	DomeColor = "",
	BeamColor = "",
	StardustColor = "",
	TraceColor = "",
	VisorColor = "",
	OrbitColor = "",
	RibbonColor = "",
	DischargeColor = "",
	DamageTextColor = "",
	LandingWaveColor = "",
	Aura = false,
	AuraType = "Flame Aura",
	AuraSpeed = 100,
	AuraScale = 100,
	BottomType = "Кольцо",
	HaloSpeed = 100,
	HaloHeight = 1.6,
	CrystalCount = 6,
	CrystalRadius = 2.6,
	VfxScale = 100,
	Emotes = false,
	EmotePreset = "Floss",
	SkyboxId = "rbxassetid://159454299",
	GraffitiId = "rbxassetid://6882765159",
	PngArtId = "rbxassetid://6882765159",
	ArtSize = 145,
	ArtSprite = false,
	ArtCols = 1,
	ArtRows = 1,
	ArtFps = 12,
	ArtTexW = 512,
	ArtTexH = 512,
	ArtGifFrames = "",
	ArtX = -99999, ArtY = -99999,
	CarSpeed = 95,
	StretchRatio = 0.72,

	-- Новые модули (Anti-AFK, Spectate, масштаб меню, избранное, паника)
	AntiAfk = false,
	Spectate = false,
	PlayerTeleport = false,
	PlayerTpSpeed = 32,
	-- Третье лицо там, где игра запирает камеру на первом лице
	ThirdPerson = false,
	TpZoom = 60,
	Panic = false,
	MenuScale = false,
	UIScale = 0.85,
	MenuSounds = true,
	MenuSoundPreset = "Мяу",
	MenuSoundVol = 28,
	MenuSoundCustom = "",
	MenuMusic = true,
	MenuMusicVol = 22,
	MenuMusicId = "rbxassetid://1837849285",
	Music = false,
	MusicId = "",
	MusicVol = 30,
	MusicLyrics = false,
	MusicLyricsText = "",
	MusicLyricsStep = 3.2,
	MusicX = -99999, MusicY = -99999,
	BatSantaHat = true,
	WinterMenu = true,
	WinterMenuHat = true,
	WinterMenuBgSnow = true,
	WinterSnowRegrow = true,
	WingsHD = false,
	WingsHDStyle = "Ледяной серафим",
	WingsHDScale = 100,
	WingsHDColor = "",
	WingsHDTrails = true,
	Kagune = false,
	KaguneCount = "4 (Классика)",
	KaguneStyle = "Ринкаку (Классика)",
	KaguneScale = 100,
	KaguneFX = true,
	SpinSpeed = 180,
	SpinCam = "Вперёд",
	-- Вотермарка (карточка «Ватермарка»)
	UiVisuals = true,
	WmAvatar = true,
	WmName = true,
	WmPing = true,
	WmHealth = false,
	WmPlace = true,
	WmSpeed = true,
	Favs = "",
	-- Раздельная оптимизация FPS
	OptShadows = true,
	OptFx = true,
	OptTex = true,
	OptWater = true,
	-- Сохранённые позиции HUD; -99999 = «пользователь не двигал»
	-- WmY — и позиция перетаскивания, и высота: дефолт 100 валиден, X остаётся -99999 до перетаскивания.
	WmX = -99999, WmY = 100,
	AlX = -99999, AlY = -99999,
	HpX = -99999, HpY = -99999,
	WdwX = -99999, WdwY = -99999,
	-- Вебхук-отчёт в Discord, фильтр кика, детект спуфа скорости
	WhOn = false,
	WhEvery = 10,
	WhUrl = "",
	KickFilter = false,
	SpoofDetect = false,
}

local CFG = _G.ClearSightSavedCFG or {}
for k, v in pairs(DEFAULT_CFG) do
	if CFG[k] == nil then
		CFG[k] = v
	end
end
_G.ClearSightSavedCFG = CFG

-- ==========================================
-- КОНФИГ НА ДИСКЕ (переживает перезапуск исполнителя)
-- ==========================================
local CONFIG_DIR = "ClearSight"
local CONFIG_PATH = CONFIG_DIR .. "/config.json"

local function fileIOReady()
	return type(readfile) == "function"
		and type(writefile) == "function"
		and type(isfile) == "function"
end

-- Старая папка OpusClient: переносим конфиг, слоты и ассеты в ClearSight.
local function migrateLegacyFolder()
	if not fileIOReady() then return end
	if type(isfolder) ~= "function" or type(makefolder) ~= "function" then return end
	if type(listfiles) ~= "function" then return end
	local legacy = "OpusClient"
	if isfolder(CONFIG_DIR) or not isfolder(legacy) then return end
	pcall(function()
		makefolder(CONFIG_DIR)
		for _, sub in ipairs({"", "/configs", "/assets"}) do
			local src = legacy .. sub
			if isfolder(src) then
				if sub ~= "" then makefolder(CONFIG_DIR .. sub) end
				for _, path in ipairs(listfiles(src)) do
					local name = path:match("([^\\/]+)$") or path
					local ok, bytes = pcall(readfile, path)
					if ok and type(bytes) == "string" then
						pcall(writefile, CONFIG_DIR .. sub .. "/" .. name, bytes)
					end
				end
			end
		end
	end)
end
migrateLegacyFolder()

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
		print("[ClearSight] конфиг не сохранён: " .. CONFIG_PATH)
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

-- Адрес релея теперь живёт только в коде и не пишется в открытый config.json.
CFG.SyncUrl = nil
-- Старый config.json мог хранить адрес: перезапись убирает ключ с диска.
saveConfig()

-- Старые значения ModelType из прошлых версий конфига.
if CFG.ModelType == "Картошка" then
	CFG.ModelType = "Картофель"
elseif CFG.ModelType == "Тун тун сахур" then
	CFG.ModelType = "Бревно"
end

-- Новогоднее обновление: убранные типы переводим на ближайшие актуальные.
if CFG.AuraType == "Спираль" or CFG.AuraType == "Энергия" then
	CFG.AuraType = "Flame Aura"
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

-- offset — фаза радуги, key — собственный ключ цвета функции в CFG:
-- заданный вручную цвет важнее темы, пустая строка = акцент темы.
local function getVisualColor(offset, key)
	if CFG.RainbowMode then
		return Color3.fromHSV(((os.clock() * 0.22) + (offset or 0)) % 1, 0.75, 1)
	end
	if key then
		return hexToColor3(CFG[key], MAIN_COLOR)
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

-- Границы карты для мировых эффектов: фоновая разведка раз в 5 сек,
-- рендер-тик читает только готовый кэш.
ClearSight.mapBoundsCache = {at = -1, center = Vector3.zero, radius = 0, ready = false}
function ClearSight.getAreaBounds(originPos, fullMap, userRadius, maxCap)
	local radius = math.clamp(tonumber(userRadius) or 20, 1, maxCap or 4000)
	if not fullMap then return originPos, radius end
	local cache = ClearSight.mapBoundsCache
	if not cache.ready then return originPos, radius end
	local mapRadius = math.max(cache.radius or 0, 50)
	if maxCap and maxCap > 0 then mapRadius = math.min(mapRadius, maxCap) end
	return cache.center or originPos, mapRadius
end
function ClearSight.refreshMapBounds(originPos, fallbackRadius)
	local cache = ClearSight.mapBoundsCache
	local clock = os.clock()
	if clock - (cache.at or -1) < 5 then return end
	cache.at = clock
	local fallback = math.clamp(tonumber(fallbackRadius) or 500, 1, 4000)
	local ok, box = pcall(function()
		local minP, maxP = nil, nil
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") and obj.Anchored and not obj:IsDescendantOf(vFolder) then
				local parent = obj.Parent
				local isChar = parent ~= nil and parent:FindFirstChildOfClass("Humanoid") ~= nil
				if not isChar and obj.Size.Magnitude >= 24 then
					local p = obj.Position
					if not minP then
						minP, maxP = p, p
					else
						minP = Vector3.new(math.min(minP.X, p.X), math.min(minP.Y, p.Y), math.min(minP.Z, p.Z))
						maxP = Vector3.new(math.max(maxP.X, p.X), math.max(maxP.Y, p.Y), math.max(maxP.Z, p.Z))
					end
				end
			end
		end
		return {min = minP, max = maxP}
	end)
	if ok and box and box.min and box.max then
		cache.center = (box.min + box.max) * 0.5
		local span = box.max - box.min
		cache.radius = math.max(span.X, span.Z) * 0.5
		cache.ready = true
	else
		cache.center = originPos or cache.center or Vector3.zero
		cache.radius = fallback
		cache.ready = false
	end
end
spawnThread(function()
	while isAlive do
		task.wait(5)
		if CFG.GridFullMap or CFG.LightningFullMap or CFG.ScannerFullMap
			or CFG.CubesFullMap or CFG.RainFullMap or CFG.ParticlesFullMap
			or CFG.SparklesFullMap then
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local origin = hrp and hrp.Position or (camera and camera.CFrame.Position) or Vector3.zero
			ClearSight.refreshMapBounds(origin, 500)
		end
	end
end)

-- Get-or-create звук клика: «Мяу» вместо щелчка.
local clickSound = SoundService:FindFirstChild("ClearSightClickSound") or Instance.new("Sound", SoundService)
clickSound.Name = "ClearSightClickSound"
clickSound.SoundId = "rbxassetid://5104257032"
clickSound.Volume = 0.28
clickSound.PlaybackSpeed = 2.6

-- Пресеты звука меню: id, базовая скорость, громкость по умолчанию.
ClearSight.clickPresets = {
	["Мяу"] = {id = "rbxassetid://5104257032", speed = 2.6, vol = 28},
	["Клик"] = {id = "rbxassetid://6895079853", speed = 1, vol = 50},
	["Щелчок"] = {id = "rbxassetid://12222216", speed = 1, vol = 50},
	["Пузырёк"] = {id = "rbxassetid://113457728400315", speed = 1, vol = 50},
	["Мягкий"] = {id = "rbxassetid://552900451", speed = 1, vol = 35},
	["Свой звук"] = {custom = true, speed = 1, vol = 50},
}

-- Применить пресет и громкость из конфига к звуку клика.
local function applyMenuSound()
	local p = ClearSight.clickPresets[CFG.MenuSoundPreset] or ClearSight.clickPresets["Мяу"]
	local id = p.id
	if p.custom then
		id = ClearSight.resolveAsset(CFG.MenuSoundCustom) or id
	end
	if id then clickSound.SoundId = id end
	clickSound.Volume = math.clamp((tonumber(CFG.MenuSoundVol) or p.vol) / 100, 0, 1)
	clickSound.PlaybackSpeed = p.speed or 1
	ClearSight.clickBaseSpeed = p.speed or 1
end
ClearSight.applyMenuSound = applyMenuSound
applyMenuSound()

local function playSound(on)
	if CFG.MenuSounds == false then return end
	local base = ClearSight.clickBaseSpeed or 1
	clickSound.PlaybackSpeed = on and base or base * 0.88
	clickSound:Play()
end

-- Фоновая музыка: зацикленный трек, путь/ID и громкость из конфига.
-- Несколько треков через запятую — плейлист, пропуск и пауза на плеере.
local musicSound = SoundService:FindFirstChild("ClearSightMusic") or Instance.new("Sound", SoundService)
musicSound.Name = "ClearSightMusic"
musicSound.Looped = true

-- Новогодняя песня меню: звучит только при открытом меню и не мешает основному плееру.
local menuBgm = SoundService:FindFirstChild("ClearSightMenuBgm") or Instance.new("Sound", SoundService)
menuBgm.Name = "ClearSightMenuBgm"
menuBgm.Looped = true
menuBgm.Volume = 0
ClearSight.menuBgm = menuBgm
ClearSight.menuBgmRaw = nil
ClearSight.menuBgmWanted = false
ClearSight.menuBgmBlocked = false

-- Плавное появление/затухание меню-трека. ClearSight.menuOpen ставит toggleMenu.
ClearSight.applyMenuBgm = function(force)
	local snd = ClearSight.menuBgm
	if not snd or not snd.Parent then return end
	local raw = tostring(CFG.MenuMusicId or "")
	if force or ClearSight.menuBgmRaw ~= raw then
		ClearSight.menuBgmRaw = raw
		snd.SoundId = ClearSight.resolveAsset(raw) or ""
	end
	if snd.SoundId == "" then
		snd:Stop()
		return
	end
	local blocked = CFG.Music == true and musicSound.IsPlaying
	ClearSight.menuBgmBlocked = blocked
	local want = CFG.MenuMusic ~= false and ClearSight.menuOpen == true and not blocked
	ClearSight.menuBgmWanted = want
	local target = want and math.clamp((tonumber(CFG.MenuMusicVol) or 22) / 100, 0, 1) or 0
	if want and not snd.IsPlaying then snd:Play() end
	if ClearSight.menuBgmTween then
		pcall(function() ClearSight.menuBgmTween:Cancel() end)
		ClearSight.menuBgmTween = nil
	end
	ClearSight.menuBgmTween = TweenService:Create(snd,
		TweenInfo.new(want and 0.8 or 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Volume = target })
	ClearSight.menuBgmTween:Play()
end

local function musicTracks()
	local list = {}
	for entry in (CFG.MusicId or ""):gmatch("[^,;]+") do
		local e = entry:gsub("^%s+", ""):gsub("%s+$", "")
		if #e > 0 then list[#list + 1] = e end
	end
	return list
end

local function musicTitle()
	local list = musicTracks()
	local n = #list
	if n == 0 then return "" end
	local raw = list[((ClearSight.musicIdx or 1) - 1) % n + 1]
	raw = raw:gsub('^"(.*)"$', "%1"):gsub("^'(.*)'$", "%1")
	return raw:match("([^/\\]+)$") or raw
end

local function applyMusic()
	musicSound.Volume = math.clamp((tonumber(CFG.MusicVol) or 30) / 100, 0, 1)
	if ClearSight.musicPlayer then ClearSight.musicPlayer.Visible = CFG.Music == true end
	local list = musicTracks()
	local n = #list
	if not CFG.Music or n == 0 then
		musicSound:Stop()
		if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm() end
		return
	end
	ClearSight.musicIdx = ((ClearSight.musicIdx or 1) - 1) % n + 1
	local raw = list[ClearSight.musicIdx]
	if ClearSight.musicRaw ~= raw then
		musicSound.SoundId = ClearSight.resolveAsset(raw) or ""
		ClearSight.musicRaw = raw
	end
	if ClearSight.musicPaused then
		musicSound:Pause()
		if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm() end
		return
	end
	if musicSound.SoundId ~= "" then
		if not musicSound.IsPlaying then musicSound:Play() end
	else
		musicSound:Stop()
	end
	if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm() end
end

local function musicSkip(step)
	local n = #musicTracks()
	if n == 0 then return end
	ClearSight.musicIdx = (((ClearSight.musicIdx or 1) - 1 + step) % n) + 1
	ClearSight.musicRaw = nil
	applyMusic()
end

ClearSight.applyMusic = applyMusic
ClearSight.musicSkip = musicSkip
ClearSight.musicTitle = musicTitle
applyMusic()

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
-- 1. МЕНЮ ClearSight CLIENT [RightShift / Insert / M]
-- ==========================================

-- Общая таблица хэндлов интерфейса: держит регистры главного чанка ниже лимита Roblox (200)
local UI = {}
-- Старую копию ищем и в playerGui, и в gethui(): иначе после перезапуска
-- под CoreGui остаётся второй экземпляр меню.
local oldGui = playerGui:FindFirstChild("ClearSightBeautifulGui")
if not oldGui and type(gethui) == "function" then
	pcall(function()
		local h = gethui()
		if h then oldGui = h:FindFirstChild("ClearSightBeautifulGui") end
	end)
end
if oldGui then oldGui:Destroy() end

local menuBlur = Lighting:FindFirstChild("ClearSightMenuBlur") or Instance.new("BlurEffect", Lighting)
menuBlur.Name = "ClearSightMenuBlur"
menuBlur.Size = 8

local guiParent = playerGui
if type(gethui) == "function" then
	pcall(function() guiParent = gethui() or playerGui end)
end
local gui = Instance.new("ScreenGui", guiParent)
gui.Name = "ClearSightBeautifulGui"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 3

-- Строгая плоская вотермарка слева сверху; высота — в «Настройки визуалов»
UI.watermark = Instance.new("Frame", gui)
UI.watermark.Position = UDim2.fromOffset(12, CFG.WmY or 100)
UI.watermark.Size = UDim2.fromOffset(230, 26)
themeBg(UI.watermark, "bgBottom")
UI.watermark.BackgroundTransparency = 0.05
corner(UI.watermark, 4)
UI.wmStroke = stroke(UI.watermark, THEME.stroke, 0.1, 1)

UI.wmDot = Instance.new("Frame", UI.watermark)
UI.wmDot.Position = UDim2.fromOffset(0, 0)
UI.wmDot.Size = UDim2.new(0, 2, 1, 0)
themeBg(UI.wmDot, "accent")
UI.wmDot.BorderSizePixel = 0

-- Аватарка игрока слева внутри вотермарки
UI.wmAv = Instance.new("ImageLabel", UI.watermark)
UI.wmAv.Position = UDim2.fromOffset(6, 4)
UI.wmAv.Size = UDim2.fromOffset(18, 18)
UI.wmAv.BackgroundTransparency = 1
UI.wmAv.Image = ""
corner(UI.wmAv, 9)

UI.wmText = Instance.new("TextLabel", UI.watermark)
UI.wmText.Position = UDim2.fromOffset(30, 0)
UI.wmText.Size = UDim2.new(1, -36, 1, 0)
UI.wmText.BackgroundTransparency = 1
UI.wmText.Font = Enum.Font.GothamMedium
UI.wmText.TextSize = 11
UI.wmText.TextXAlignment = Enum.TextXAlignment.Left
UI.wmText.RichText = true
themeText(UI.wmText, "text")
UI.wmText.Text = "ClearSight  |  60 fps  |  00:00"

-- Применение настроек вотермарки (карточка «Ватермарка»)
local TextService = game:GetService("TextService")

-- Ширина рамки под реальный текст: без RichText-тегов + аватарка + правый край.
local function sizeWatermark()
	local raw = UI.wmText.Text or ""
	local plain = raw:gsub("<[^>]+>", "")
	local okSize, tsz = pcall(function()
		return TextService:GetTextSize(plain, UI.wmText.TextSize, UI.wmText.Font, Vector2.new(1000, 40))
	end)
	local textW = (okSize and tsz.X) or 160
	local avPad = (CFG.WmAvatar ~= false) and 36 or 16
	UI.watermark.Size = UDim2.fromOffset(math.ceil(textW) + avPad + 10, 26)
end

local function applyWatermark()
	UI.watermark.Visible = CFG.UiVisuals ~= false
	local avOn = CFG.WmAvatar ~= false
	UI.wmAv.Visible = avOn
	UI.wmText.Position = avOn and UDim2.fromOffset(30, 0) or UDim2.fromOffset(10, 0)
	UI.wmText.Size = avOn and UDim2.new(1, -36, 1, 0) or UDim2.new(1, -16, 1, 0)
	-- X не трогаем: слайдер высоты меняет только Y.
	local wy = CFG.WmY
	if type(wy) ~= "number" or wy < -90000 then wy = 100 end
	local wx = (type(CFG.WmX) == "number" and CFG.WmX > -99999) and CFG.WmX or 12
	UI.watermark.Position = UDim2.fromOffset(wx, wy)
	sizeWatermark()
end
applyWatermark()

spawnThread(function()
	local ok, thumb = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok and type(thumb) == "string" then
		UI.wmAv.Image = thumb
	end
end)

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
UI.window.Position = UDim2.new(0.5, 0, 0.5, 0)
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
ClearSight.menuOpen = true
-- Песня меню: стартовое состояние и сторож после затухания/основного плеера.
if ClearSight.applyMenuBgm then task.defer(function() ClearSight.applyMenuBgm() end) end
ClearSight.tick(function(dt)
	ClearSight.menuBgmAcc = (ClearSight.menuBgmAcc or 0) + dt
	if ClearSight.menuBgmAcc < 0.5 then return end
	ClearSight.menuBgmAcc = 0
	local snd = ClearSight.menuBgm
	if not snd then return end
	local blocked = CFG.Music == true and musicSound.IsPlaying
	if ClearSight.menuBgmBlocked ~= blocked then
		if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm() end
	elseif not ClearSight.menuBgmWanted and snd.Volume <= 0.001 and snd.IsPlaying then
		snd:Pause()
	end
end)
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

-- Быстрый клон окна для снимка: скрытые вкладки, панели и ViewportFrame
-- не копируются — осколки собираются за один кадр без подвисания.
local function shatterClone(src, isRoot)
	if not isRoot and src:IsA("GuiObject") and not src.Visible then return nil end
	-- Масштаб окна уже применён к слою осколков (UI.shatterScale):
	-- копия UI.uiScale дала бы двойное сжатие и прыжок в конце анимации.
	if src == UI.uiScale then return nil end
	if src:IsA("ViewportFrame") then
		-- Тяжёлая 3D-сцена в снимок не нужна: плейсхолдер того же размера.
		local ph = Instance.new("Frame")
		ph.Name = src.Name
		ph.Size = src.Size
		ph.Position = src.Position
		ph.AnchorPoint = src.AnchorPoint
		ph.BackgroundColor3 = src.BackgroundColor3
		ph.BackgroundTransparency = src.BackgroundTransparency
		ph.BorderSizePixel = 0
		ph.Visible = src.Visible
		return ph
	end
	if not src:IsA("GuiObject") then
		return src:Clone() -- скругления, обводки, градиенты, раскладки
	end
	local dst = Instance.new(src.ClassName)
	dst.Name = src.Name
	dst.AnchorPoint = src.AnchorPoint
	dst.Position = src.Position
	dst.Size = src.Size
	dst.Rotation = src.Rotation
	dst.Visible = src.Visible
	dst.ZIndex = src.ZIndex
	dst.LayoutOrder = src.LayoutOrder
	dst.BackgroundColor3 = src.BackgroundColor3
	dst.BackgroundTransparency = src.BackgroundTransparency
	dst.BorderSizePixel = src.BorderSizePixel
	dst.BorderColor3 = src.BorderColor3
	dst.ClipsDescendants = src.ClipsDescendants
	dst.Active = src.Active
	dst.Selectable = src.Selectable
	if src:IsA("GuiButton") then dst.AutoButtonColor = src.AutoButtonColor end
	if src:IsA("TextLabel") or src:IsA("TextButton") or src:IsA("TextBox") then
		dst.Text = src.Text
		dst.Font = src.Font
		dst.TextSize = src.TextSize
		dst.TextColor3 = src.TextColor3
		dst.TextTransparency = src.TextTransparency
		dst.TextStrokeColor3 = src.TextStrokeColor3
		dst.TextStrokeTransparency = src.TextStrokeTransparency
		dst.TextWrapped = src.TextWrapped
		dst.TextScaled = src.TextScaled
		dst.RichText = src.RichText
		dst.TextXAlignment = src.TextXAlignment
		dst.TextYAlignment = src.TextYAlignment
		dst.TextTruncate = src.TextTruncate
	end
	if src:IsA("TextBox") then
		dst.PlaceholderText = src.PlaceholderText
		dst.PlaceholderColor3 = src.PlaceholderColor3
		dst.ClearTextOnFocus = src.ClearTextOnFocus
	end
	if src:IsA("ImageLabel") or src:IsA("ImageButton") then
		dst.Image = src.Image
		dst.ImageColor3 = src.ImageColor3
		dst.ImageTransparency = src.ImageTransparency
		dst.ImageRectOffset = src.ImageRectOffset
		dst.ImageRectSize = src.ImageRectSize
		dst.ScaleType = src.ScaleType
	end
	if src:IsA("ScrollingFrame") then
		dst.CanvasSize = src.CanvasSize
		dst.CanvasPosition = src.CanvasPosition
		dst.ScrollBarThickness = src.ScrollBarThickness
		dst.ScrollingEnabled = src.ScrollingEnabled
		dst.AutomaticCanvasSize = src.AutomaticCanvasSize
	end
	for _, child in ipairs(src:GetChildren()) do
		local c = shatterClone(child)
		if c then c.Parent = dst end
	end
	return dst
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

	-- Снимок: копия окна без UIScale (масштаб уже на слое осколков),
	-- только видимое содержимое — скрытые вкладки и ViewportFrame не клонируются.
	local snap = shatterClone(UI.window, true)
	if not snap then return end
	snap.Name = "Snapshot"
	snap.Visible = true
	snap.AnchorPoint = Vector2.new(0, 0)
	snap.Position = UDim2.fromOffset(0, 0)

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

	-- Снимок снимаем до скрытия окна: shatterClone пропускает невидимые GuiObject.
	UI.shatterBuild()
	local pieces = UI.shatterPieces
	if not pieces or #pieces == 0 then
		UI.window.Visible = opening
		return
	end
	UI.window.Visible = false -- окно скрыто: его роль играют осколки

	local total = UI.shMaxDelay + UI.shCrackTime + UI.shFlyTime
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
	ClearSight.menuOpen = menuOpen
	if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm() end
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

-- Кнопка мастера конфига удалена: освободили место под список вкладок.
UI.sideSplit = Instance.new("Frame", UI.sidebar)
UI.sideSplit.Position = UDim2.fromOffset(14, 60)
UI.sideSplit.Size = UDim2.new(1, -28, 0, 1)
themeBg(UI.sideSplit, "stroke")
UI.sideSplit.BackgroundTransparency = 0.45
UI.sideSplit.BorderSizePixel = 0

UI.tabsLbl = Instance.new("TextLabel", UI.sidebar)
UI.tabsLbl.Position = UDim2.fromOffset(18, 72)
UI.tabsLbl.Size = UDim2.new(1, -36, 0, 14)
UI.tabsLbl.BackgroundTransparency = 1
UI.tabsLbl.Font = Enum.Font.GothamBold
UI.tabsLbl.TextSize = 9
UI.tabsLbl.TextXAlignment = Enum.TextXAlignment.Left
themeText(UI.tabsLbl, "sub")
UI.tabsLbl.Text = "ФУНКЦИИ"

UI.tabHolder = Instance.new("ScrollingFrame", UI.sidebar)
UI.tabHolder.Position = UDim2.fromOffset(10, 92)
UI.tabHolder.Size = UDim2.new(1, -20, 1, -152)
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
UI.footerLbl.Text = "build 3.4   ·   config: ClearSight"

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
local function ClearSightSearchBuild()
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
	TargetMarker = "marker маркер цель ближайший",
	Hitboxes = "hitbox hitboxes",
	Bhop = "bhop bunnyhop jump",
	Fly = "fly flight полет полёт летать",
	FpvDrone = "fpv drone дрон камера полёт полет летать взрыв",
	Dash = "dash sprint speed boost q ctrl рывок",
	WallHop = "wall jump climb",
	Antifling = "fling antifling",
	Headgear = "hat halo crown horns headgear oreol ореол santa новогодняя шапка новый год глаза маска они кибер eyes mask",
	Wings = "wings angel demon cloak плащ крылья спин тьма darkness оружие клинки веер катана меч back weapon",
	Trail = "trail trace crystals искры кристаллы глитч glitch",
	Pets = "pet companion верити verity дрон drone",
	GroundCards = "steps prints traces cracks ice cards следы трещины лёд лед отпечатки карточки",
	JumpCircle = "jump circle ring снежинка snowflake приземление волна удар падение landing impact",
	Aura = "aura glow crystals sphere orbs аура кристаллы энергосфера орбы flame пламя огонь щит shield",
	BottomCircle = "circle ring bottom pulse ground снежинка snowflake воронка пустоты void",
	LimbFlow = "limbs flow ленты поток браслеты руны запястья щиколотки bracelets rune",
	MagicCircle = "magic circle",
	GraffitiMode = "graffiti sticker decal",
	SpawnCar = "car vehicle",
	PngArt = "png art image gif картинка на экране изображение picture photo анимация кадры",
	ClientSync = "sync synchronization синхронизация",
	BeautyESP = "esp beauty beautiful box skeleton health",
	WorldColor = "world color fog clouds atmosphere sky weather",
	Particles = "particles sparks fire smoke dust snow stars emitter снежинки снег сакура лепестки светлячки руны туман",
	CustomSkybox = "skybox sky",
	SpaceNight = "space night stars",
	BlackHoleSky = "black hole sky ретровейв солнце synth sun",
	HitEffectMyHits = "hit effect kill death хитмаркер попадание звук колокольчик лучи выстрелы убийства смерть столб молния осколки",
	PlayerTeleport = "teleport tp player players телепорт к игрокам к игроку приблизиться рывок",
	NeonRain = "rain neon ливень дождь",
	LightningStorm = "lightning storm thunder молнии",
	FloatingCubes = "cubes floating кубы",
	RainbowMode = "rainbow theme",
	ShadersPro = "shaders lighting graphics",
	ScreenStretch = "stretch aspect screen",
	HyperFOV = "fov zoom наклон камеры tilt",
	UiVisuals = "watermark вотермарка ватермарка hud визуалы интерфейс avatar аватарка ping пинг health здоровье клавиши keystrokes виньетка vignette",
	WorldScanner = "scanner scan list сканер",
	CyberGridWorld = "grid cyber сетка",
	Stand = "stand jojo",
	SelfChams = "chams color character",
	CustomModel = "custom model кастомная модель картофель бревно верити verity новогодняя шапка",
	HpCounter = "hp counter health счётчик хп здоровье",
	ParticleText = "text particles dollars binary code one zero",
	HeadlessKorblox = "headless korblox",
	CustomCrosshair = "crosshair aim",
	Arraylist = "arraylist list active",
	ArrayList = "arraylist list active",
	StealSkinBtn = "skin steal",
	SpinChar = "spin крутилка крутится вращение rotate поворот",
	MenuSounds = "sound звук меню click клик щелчок",
	WinterMenu = "winter snow menu santa hat зима снег шапка меню сугроб новогоднее",
	WingsHD = "wings hd seraph angel phoenix cyber крылья ангел серафим феникс перья",
	Kagune = "kagune kaneki ken tokyo ghoul rinkaku tentacles кагуне канеки гуль щупальца ринкаку",
	Music = "music музыка трек song фоновая текст lyrics слова песни",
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

-- Карточки без панели настроек: «···» не нужна.
-- Список хранится в ClearSight.noSettings: нужен и поиску, и addCard.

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

-- Подсветка карточки после клика по результату: яркая обводка и импульс
-- фона, через 1.8 с плавный возврат к текущему состоянию карточки.
local hlTok = setmetatable({}, {__mode = "k"})
local function searchHighlight(card)
	if not card or not card.Parent then return end
	hlTok[card] = (hlTok[card] or 0) + 1
	local tok = hlTok[card]
	local cs = card:FindFirstChildOfClass("UIStroke")
	if cs then
		cs.Color = THEME.accent
		cs.Transparency = 0.05
	end
	TweenService:Create(card, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {BackgroundColor3 = THEME.accent}):Play()
	task.delay(1.8, function()
		if hlTok[card] ~= tok or not card.Parent then return end
		local key = card:GetAttribute("ClearSightCfgKey")
		local on = key and CFG[key]
		if cs and cs.Parent then
			-- Возврат строго к состоянию из CFG: старый цвет мог быть accent
			-- от прерванной подсветки.
			local backC = on and THEME.accent or THEME.stroke
			local backT = on and 0.35 or 0.55
			TweenService:Create(cs, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {Color = backC, Transparency = backT}):Play()
		end
		TweenService:Create(card, TweenInfo.new(0.5, Enum.EasingStyle.Quad), {BackgroundColor3 = THEME.card}):Play()
	end)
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
			tagLbl.Position = UDim2.new(1, -98, 0, 3)
			tagLbl.Size = UDim2.fromOffset(86, 13)
			tagLbl.BackgroundTransparency = 1
			tagLbl.Font = Enum.Font.Gotham
			tagLbl.TextSize = 9
			tagLbl.TextXAlignment = Enum.TextXAlignment.Right
			themeText(tagLbl, "sub")
			tagLbl.TextTruncate = Enum.TextTruncate.AtEnd
			tagLbl.Text = entry.tab.name or ""

			-- Быстрое вкл/выкл найденной функции, если у карточки есть тумблер.
			local isAction = entry.key and _G.ClearSightCardActions and _G.ClearSightCardActions[entry.key]
			local tog = entry.key and _G.ClearSightCardToggles and _G.ClearSightCardToggles[entry.key]
			if tog then
				local togBtn = Instance.new("TextButton", row)
				togBtn.AnchorPoint = Vector2.new(1, 0)
				togBtn.Position = UDim2.new(1, -50, 0, 17)
				togBtn.Size = UDim2.fromOffset(36, 28)
				themeBg(togBtn, "off")
				togBtn.BackgroundTransparency = 0.35
				togBtn.AutoButtonColor = false
				togBtn.Font = Enum.Font.GothamBold
				togBtn.TextSize = 9
				-- У action-карточек («Паника») нет состояния: всегда «Запуск».
				if isAction then
					togBtn.Text = "Запуск"
					themeText(togBtn, "accent")
				else
					togBtn.Text = CFG[entry.key] and "Вкл" or "Выкл"
					themeText(togBtn, CFG[entry.key] and "accent" or "sub")
				end
				corner(togBtn, 7)
				togBtn.ZIndex = 2
				togBtn.MouseButton1Click:Connect(function()
					tog()
					if not isAction then
						togBtn.Text = CFG[entry.key] and "Вкл" or "Выкл"
						themeText(togBtn, CFG[entry.key] and "accent" or "sub")
					end
				end)
				togBtn.MouseEnter:Connect(function() togBtn.BackgroundTransparency = 0.1 end)
				togBtn.MouseLeave:Connect(function() togBtn.BackgroundTransparency = 0.35 end)
			end

			-- «···»: открыть настройки найденной функции (у action их нет).
			if not isAction and not ClearSight.noSettings[entry.key] then
			local dots = Instance.new("TextButton", row)
			dots.AnchorPoint = Vector2.new(1, 0)
			dots.Position = UDim2.new(1, -12, 0, 17)
			dots.Size = UDim2.fromOffset(32, 28)
			themeBg(dots, "off")
			dots.BackgroundTransparency = 0.35
			dots.AutoButtonColor = false
			dots.Font = Enum.Font.GothamBold
			dots.TextSize = 12
			dots.Text = "···"
			themeText(dots, "sub")
			corner(dots, 7)
			dots.ZIndex = 2
			dots.MouseButton1Click:Connect(function()
				if entry.card.Parent and _G.ClearSightOpenSettings then _G.ClearSightOpenSettings(entry.card) end
			end)
			dots.MouseEnter:Connect(function()
				themeText(dots, "accent")
				dots.BackgroundTransparency = 0.1
			end)
			dots.MouseLeave:Connect(function()
				themeText(dots, "sub")
				dots.BackgroundTransparency = 0.35
			end)
			end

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
						searchHighlight(entry.card)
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
ClearSightSearchBuild()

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
	_G.ClearSightCardToggles = _G.ClearSightCardToggles or {}
	_G.ClearSightCardToggles[key] = toggleCard
	_G.ClearSightCardChange = _G.ClearSightCardChange or {}
	_G.ClearSightCardChange[key] = onChange
	_G.ClearSightCardDesc = _G.ClearSightCardDesc or {}
	_G.ClearSightCardDesc[key] = descText
	card:SetAttribute("ClearSightCfgKey", key)
	card.MouseButton1Click:Connect(toggleCard)
	UI.cardIndex[#UI.cardIndex + 1] = {card = card, tab = tabObj, title = titleText, desc = descText, key = key}

	local gear = Instance.new("TextButton", card)
	gear.Visible = not ClearSight.noSettings[key]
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
		if _G.ClearSightOpenSettings then _G.ClearSightOpenSettings(card) end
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
		if ClearSight.fav and key and ClearSight.fav.has(key) then
			star.Text = "★"
			themeText(star, "accent")
		else
			star.Text = "☆"
			themeText(star, "sub")
		end
	end
	star.MouseButton1Click:Connect(function()
		if ClearSight.fav and key then ClearSight.fav.toggle(key) end
	end)
	star.MouseEnter:Connect(function()
		if not (ClearSight.fav and key and ClearSight.fav.has(key)) then themeText(star, "text") end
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

local function ClearSightHpCounterLoop()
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
spawnThread(ClearSightHpCounterLoop)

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
for i = 1, 48 do
	local cube = Instance.new("Part", vFolder)
	cube.Size = Vector3.new(2.2, 2.2, 2.2)
	cube.Anchored, cube.CanCollide, cube.CanQuery = true, false, false
	cube.Material = Enum.Material.Neon
	cube.Transparency = 1
	monoCubes[i] = {
		part = cube,
		angle = math.random() * math.pi * 2,
		normDist = 0.25 + math.random() * 0.75,
		normH = 0.2 + math.random() * 0.8,
		spin = 0.6 + math.random() * 0.8,
	}
end

local rainDrops = {}
for i = 1, 180 do
	local drop = Instance.new("Part", vFolder)
	drop.Size = Vector3.new(0.08, 2.8, 0.08)
	drop.Anchored, drop.CanCollide, drop.CanQuery = true, false, false
	drop.Material = Enum.Material.Neon
	drop.Transparency = 1
	rainDrops[i] = {
		part = drop,
		nx = math.random() - 0.5,
		nz = math.random() - 0.5,
		ny = math.random() * 60,
		speed = 55 + math.random() * 25,
	}
end

local function spawnLightningBolt(originPos, radius, width)
	if not isAlive or not vFolder.Parent then return end
	local spread = math.max(radius or 85, 20)
	local strikeX = originPos.X + (math.random() - 0.5) * spread * 2
	local strikeZ = originPos.Z + (math.random() - 0.5) * spread * 2

	local rp = RaycastParams.new()
	rp.FilterDescendantsInstances = {player.Character, vFolder}
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(Vector3.new(strikeX, originPos.Y + 80, strikeZ), Vector3.new(0, -160, 0), rp)
	local groundPos = hit and hit.Position or Vector3.new(strikeX, originPos.Y - 3, strikeZ)
	local skyPos = groundPos + Vector3.new((math.random() - 0.5) * 15, 95, (math.random() - 0.5) * 15)

	local col = getVisualColor(math.random() * 0.3, "LightningColor")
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
		local w = math.max(0.45, tonumber(width) or 0.45)
		seg.Size = Vector3.new(w, w, len)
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

local function spawnScannerPulse(centerPos, radius, duration)
	if not isAlive or not vFolder.Parent then return end
	local rad = math.max(tonumber(radius) or 170, 20)
	local life = math.clamp(tonumber(duration) or 1.8, 1.8, 3.2)
	local pulse = Instance.new("Part", vFolder)
	pulse.Shape = Enum.PartType.Ball
	pulse.Anchored, pulse.CanCollide, pulse.CanQuery = true, false, false
	pulse.Material = Enum.Material.ForceField
	pulse.Color = getVisualColor(0, "ScannerColor")
	pulse.Transparency = 0.2
	pulse.Size = Vector3.new(2, 2, 2)
	pulse.CFrame = CFrame.new(centerPos)

	TweenService:Create(pulse, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(rad * 2, rad * 2, rad * 2),
		Transparency = 1
	}):Play()
	Debris:AddItem(pulse, life + 0.05)
end

-- Cyber Grid (GetPartBoundsInRadius + Prune по дистанции)
local gridBoxes = {}
local function clearCyberGrid()
	for obj, box in pairs(gridBoxes) do
		if box then box:Destroy() end
		gridBoxes[obj] = nil
	end
end

local lastGridSig = nil
local function refreshCyberGrid()
	if not isAlive or not vFolder.Parent then return end
	if not CFG.CyberGridWorld then
		clearCyberGrid()
		return
	end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local fullMap = CFG.GridFullMap == true
	local userRadius = math.clamp(tonumber(CFG.GridRadius) or 120, 60, 500)
	local limit = math.clamp(math.floor(tonumber(CFG.GridLimit) or 45), 25, 120)
	local origin, radius = ClearSight.getAreaBounds(hrp.Position, fullMap, userRadius, 500)
	local sig = tostring(fullMap) .. ":" .. tostring(math.floor(radius)) .. ":" .. tostring(limit)
	if sig ~= lastGridSig then
		lastGridSig = sig
		clearCyberGrid()
	end

	-- 1. Prune далеких или удаленных объектов
	local pruneDist = radius + 35
	local activeCount = 0
	for obj, box in pairs(gridBoxes) do
		local keep = obj and obj.Parent and box and box.Parent
		if keep then
			local p = obj.Position
			local dx, dz = p.X - origin.X, p.Z - origin.Z
			if math.sqrt(dx * dx + dz * dz) > pruneDist then keep = false end
		end
		if not keep then
			if box then box:Destroy() end
			gridBoxes[obj] = nil
		else
			activeCount += 1
		end
	end

	if activeCount >= limit then return end

	-- 2. Быстрый пространственный запрос GetPartBoundsInRadius
	local op = OverlapParams.new()
	op.FilterDescendantsInstances = {char, vFolder}
	op.FilterType = Enum.RaycastFilterType.Exclude
	op.MaxParts = math.max(200, limit * 4)

	local nearbyParts = workspace:GetPartBoundsInRadius(origin, radius, op)
	for _, obj in ipairs(nearbyParts) do
		if activeCount >= limit then break end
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
			local full = CFG.LightningFullMap == true
			local radius = math.clamp(tonumber(CFG.LightningRadius) or 85, 40, 500)
			local center, areaR = ClearSight.getAreaBounds(hrp.Position, full, radius, 500)
			local width = full and math.clamp(areaR / 85, 1, 4) * 0.45 or 0.45
			spawnLightningBolt(center, areaR, width)
		end
	end
end)

spawnThread(function()
	while isAlive do
		task.wait(2.4)
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and CFG.WorldScanner then
			local full = CFG.ScannerFullMap == true
			local radius = math.clamp(tonumber(CFG.ScannerRadius) or 170, 80, 600)
			local center, areaR = ClearSight.getAreaBounds(hrp.Position, full, radius, 600)
			local duration = 1.8 + math.clamp(areaR / 600, 0, 1) * 1.4
			spawnScannerPulse(center, areaR, duration)
		end
	end
end)

-- Космос + Ночь (Get-or-create без дубликатов)
local bloom = Lighting:FindFirstChild("ClearSightBloom") or Instance.new("BloomEffect", Lighting)
bloom.Name = "ClearSightBloom"
bloom.Intensity = 1.1
bloom.Size = 32
bloom.Threshold = 0.8
bloom.Enabled = false

local colorCorr = Lighting:FindFirstChild("ClearSightColorCorrection") or Instance.new("ColorCorrectionEffect", Lighting)
colorCorr.Name = "ClearSightColorCorrection"
colorCorr.Contrast = 0.18
colorCorr.Saturation = 0.25
colorCorr.Enabled = false

local customSky = Lighting:FindFirstChild("ClearSightCustomSky")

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
			customSky = Lighting:FindFirstChild("ClearSightCustomSky") or Instance.new("Sky", Lighting)
			customSky.Name = "ClearSightCustomSky"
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
_G.ClearSightReapplySpace = updateSpaceWorld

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
_G.ClearSightIgnoreReload = IGNORE.reload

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
			part.Color = i == 1 and getVisualColor(0, "JumpCircleColor") or SECOND_COLOR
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

	if CFG.JumpCircle and CFG.JumpCircleType == "Снежинка" and canCircle then
		canCircle = false
		task.delay(0.3, function() canCircle = true end)

		local holder = Instance.new("Folder", vFolder)
		local col = getVisualColor(0, "JumpCircleColor")
		local col2 = getVisualColor(0.35, "JumpCircleColor")
		local items = {}

		local core = Instance.new("Part", holder)
		core.Shape = Enum.PartType.Cylinder
		core.Material = Enum.Material.Neon
		core.Anchored, core.CanCollide, core.CanQuery = true, false, false
		core.CastShadow = false
		core.Color = col
		core.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
		table.insert(items, {part = core, kind = "core"})

		for i = 1, 6 do
			local ang = (i - 1) / 6 * math.pi * 2
			local ray = Instance.new("Part", holder)
			ray.Material = Enum.Material.Neon
			ray.Anchored, ray.CanCollide, ray.CanQuery = true, false, false
			ray.CastShadow = false
			ray.Color = col
			table.insert(items, {part = ray, kind = "ray", ang = ang})

			for b = 1, 2 do
				local branch = Instance.new("Part", holder)
				branch.Material = Enum.Material.Neon
				branch.Anchored, branch.CanCollide, branch.CanQuery = true, false, false
				branch.CastShadow = false
				branch.Color = b == 1 and col2 or col
				table.insert(items, {
					part = branch, kind = "branch", ang = ang,
					tilt = (b == 1 and 1 or -1) * math.rad(42),
				})
			end
		end

		local startAt = os.clock()
		local duration = 0.8
		local conn
		conn = bind(RunService.RenderStepped, function()
			local t = (os.clock() - startAt) / duration
			if t >= 1 or not holder.Parent then
				conn:Disconnect()
				holder:Destroy()
				return
			end
			local eased = 1 - (1 - t) ^ 3
			local mul = (0.5 + 3.4 * eased) * ((CFG.JumpCircleSize or 100) / 100)
			local rot = t * math.rad(55)
			local fade = 0.05 + 0.92 * t
			local base = CFrame.new(pos)
			for _, it in ipairs(items) do
				if it.kind == "core" then
					local d = 1.15 * mul
					it.part.Size = Vector3.new(0.06, d, d)
					it.part.CFrame = base * CFrame.Angles(0, rot, math.rad(90))
				elseif it.kind == "ray" then
					local len = 2.5 * mul
					it.part.Size = Vector3.new(0.15, 0.05, len)
					it.part.CFrame = base * CFrame.Angles(0, it.ang + rot, 0)
						* CFrame.new(len / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
				else
					local r = 1.55 * mul
					local len = 0.72 * mul
					it.part.Size = Vector3.new(0.11, 0.045, len)
					it.part.CFrame = base * CFrame.Angles(0, it.ang + rot, 0)
						* CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2 - it.tilt, 0)
				end
				it.part.Transparency = fade
			end
		end)
	end

	if CFG.GroundCards and (CFG.GroundFxType or "Карточки") == "Карточки" then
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
	if not gpe and input.KeyCode == resolveKeyCode(CFG.AimKey, Enum.KeyCode.G) then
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

	if not gpe and CFG.Dash and not dashBusy
		and input.KeyCode == resolveKeyCode(CFG.DashKey, Enum.KeyCode.LeftControl) then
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
		pe.Color = ColorSequence.new(getVisualColor(0, "DashColor"))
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
			if type(_G.ClearSightRebuildP2) == "function" then _G.ClearSightRebuildP2() end
		end
	end

	if charExtras then charExtras:Destroy() end
	table.clear(wingParts)
	clearTrailAttachments()

	charExtras = Instance.new("Folder", char)
	charExtras.Name = "CharVisualExtras"

	-- Нимб: тонкое белое кольцо из сегментов + внешний цветной виток и PointLight.
	if CFG.Headgear and CFG.HeadType == "Нимб" then
		local scale = math.clamp((CFG.VfxScale or 100) / 100, 0.5, 2)
		local core = Instance.new("Part", charExtras)
		core.Name = "NimbusCore"
		core.Size = Vector3.new(0.2, 0.2, 0.2)
		core.Transparency = 1
		core.CanCollide, core.Massless, core.CanQuery = false, true, false
		local cw = Instance.new("Weld", core)
		cw.Part0, cw.Part1 = head, core
		cw.C0 = CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(13), 0, 0)

		local light = Instance.new("PointLight", core)
		light.Name = "NimbusLight"
		light.Brightness = 1.4
		light.Range = 9 * scale
		light.Color = Color3.fromRGB(214, 236, 255)
		light.Shadows = false

		for i = 1, 20 do
			local seg = Instance.new("Part", core)
			seg.Name = "NimbusRing"
			seg.Size = Vector3.new(0.075, 0.075, 0.33 * scale)
			seg.Material = Enum.Material.Neon
			seg.Color = Color3.fromRGB(245, 252, 255)
			seg.Transparency = 0
			seg.CanCollide, seg.Massless, seg.CanQuery = false, true, false
			seg.CastShadow = false
			local sw = Instance.new("Weld", seg)
			sw.Part0, sw.Part1 = core, seg
			local ang = (i - 1) / 20 * math.pi * 2
			local r = 1.02 * scale
			sw.C0 = CFrame.new(math.cos(ang) * r, 0, math.sin(ang) * r)
				* CFrame.Angles(0, -ang, 0)
		end

		local glow = Instance.new("Part", charExtras)
		glow.Name = "NimbusGlow"
		glow.Size = Vector3.new(0.2, 0.2, 0.2)
		glow.Transparency = 1
		glow.CanCollide, glow.Massless, glow.CanQuery = false, true, false
		local gw = Instance.new("Weld", glow)
		gw.Part0, gw.Part1 = head, glow
		gw.C0 = CFrame.new(0, 1.55, 0) * CFrame.Angles(math.rad(19), 0, math.rad(2))

		for i = 1, 18 do
			local seg = Instance.new("Part", glow)
			seg.Name = "NimbusGlowSeg"
			seg.Size = Vector3.new(0.16, 0.06, 0.42 * scale)
			seg.Material = Enum.Material.Neon
			seg.Color = Color3.fromRGB(214, 236, 255)
			seg.Transparency = 0.62
			seg.CanCollide, seg.Massless, seg.CanQuery = false, true, false
			seg.CastShadow = false
			local sw = Instance.new("Weld", seg)
			sw.Part0, sw.Part1 = glow, seg
			local ang = (i - 1) / 18 * math.pi * 2
			local r = 1.16 * scale
			sw.C0 = CFrame.new(math.cos(ang) * r, math.sin(ang * 2) * 0.035, math.sin(ang) * r)
				* CFrame.Angles(0, -ang, math.rad(math.sin(ang * 3) * 7))
		end
	end

	if CFG.Headgear and CFG.HeadType == "Шляпа" then
		for i = 1, 6 do
			local disk = Instance.new("Part", charExtras)
			disk.Name = "HeadColorPart"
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
				feather.Name = "WingColorPart"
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
		a0.Name = "ClearSightTrailA0"
		a0.Position = Vector3.new(0, 1.5, 0)
		local a1 = Instance.new("Attachment", hrp)
		a1.Name = "ClearSightTrailA1"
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

	-- Миграция одиночных ключей эффектов в типы объединённых карточек:
	-- Ореол → Головное, Плащ света → Крылья, Кристаллы/Энергосфера/Орбы → Аура,
	-- Пульс земли → Эффекты под ногами.
	if CFG.Halo then
		CFG.Headgear, CFG.HeadType, CFG.Halo = true, "Ореол", false
	end
	if CFG.LightCloak then
		CFG.Wings, CFG.WingType, CFG.LightCloak = true, "Плащ света", false
	end
	if CFG.Crystals then
		CFG.Aura, CFG.AuraType, CFG.Crystals = true, "Кристаллы", false
	end
	if CFG.EnergySphere then
		CFG.Aura, CFG.AuraType, CFG.EnergySphere = true, "Энергосфера", false
	end
	if CFG.AuraOrbs then
		CFG.Aura, CFG.AuraType, CFG.AuraOrbs = true, "Орбы", false
	end
	if CFG.GroundPulse then
		CFG.BottomCircle, CFG.BottomType, CFG.GroundPulse = true, "Пульс земли", false
	end
end

-- Подэффекты встроены в родительские карточки: старые флаги переносим
-- в новые ключи, чтобы сохранённые конфиги не теряли включённые эффекты.
do
	if not CFG.MigratedSubEffectsV2 then
		if CFG.BackWeapon or CFG.BladeFan then
			if not CFG.Wings then CFG.WingType = "Нет" end
			CFG.Wings = true
			if CFG.BladeFan then
				CFG.BackWeaponType = "Веер клинков"
			elseif CFG.BackWeaponType == nil or CFG.BackWeaponType == "Нет" then
				CFG.BackWeaponType = "Катана"
			end
		end
		if CFG.GlowEyes or CFG.FaceMask then
			if not CFG.Headgear then CFG.HeadType = "Нет" end
			CFG.Headgear = true
			if CFG.FaceMask and (CFG.FaceMaskType == nil or CFG.FaceMaskType == "Нет") then
				CFG.FaceMaskType = "Кибер"
			end
		end
		if CFG.RuneBracelets then
			local hadLines = CFG.LimbFlow == true
			CFG.LimbFlow = true
			CFG.LimbFlowType = hadLines and "Оба" or "Браслеты"
		end
		if CFG.StepPrints then
			CFG.GroundCards = true
			CFG.GroundFxType = (CFG.StepPrintType == "Лёд") and "Лёд" or "Трещины"
		end
		if CFG.LandImpact then CFG.JumpCircle = true end
		if CFG.KillEffect or CFG.Hitmarker or CFG.ShotTracers then
			CFG.HitEffectMyHits = true
		end
		if CFG.CameraTilt then CFG.HyperFOV = true end
		if CFG.Keystrokes or CFG.ScreenVignette then
			CFG.UiVisuals = true
			if CFG.ScreenVignette and (CFG.VignetteMode == nil or CFG.VignetteMode == "Нет") then
				CFG.VignetteMode = "Виньетка"
			end
		end
		if CFG.SynthSun then
			if CFG.BlackHoleSky then
				CFG.SkyObjectType = "Оба"
			else
				CFG.SkyObjectType = "Ретровейв-солнце"
			end
			CFG.BlackHoleSky = true
		end
		if CFG.SakuraPetals or CFG.Fireflies or CFG.WorldRunes or CFG.GroundMist then
			CFG.Particles = true
			if CFG.SakuraPetals then CFG.ParticleStyle = "Сакура"
			elseif CFG.Fireflies then CFG.ParticleStyle = "Светлячки"
			elseif CFG.WorldRunes then CFG.ParticleStyle = "Руны"
			else CFG.ParticleStyle = "Туман у земли" end
		end
		CFG.BackWeapon, CFG.BladeFan, CFG.RuneBracelets = false, false, false
		CFG.StepPrints, CFG.KillEffect = false, false
		CFG.ScreenVignette = false
		CFG.SynthSun, CFG.SakuraPetals, CFG.Fireflies = false, false, false
		CFG.WorldRunes, CFG.GroundMist = false, false
		CFG.StepPrintType = nil
		CFG.MigratedSubEffectsV2 = true
		saveConfig()
	end
end

-- ==========================================
-- 6. НАПОЛНЕНИЕ ВКЛАДОК КАРТОЧКАМИ
-- ==========================================
local tabWorld, tabChar, tabCombat

-- Вкладки, «Избранное» и стартовые карточки: одна сборочная функция,
-- чтобы главный чанк не тратил регистры на построение меню.
local function ClearSightTabsCardsBuild()
	tabWorld = createTab("Мир и Небо", "🌍")
	tabChar = createTab("Персонаж", "✨")
	tabCombat = createTab("Бой и Мувмент", "⚔️")

	-- «Избранное»: копии карточек, отмеченных звёздочкой ★ на самой карточке.
	createTab("Избранное", "★")
	ClearSight.favTab = tabs["Избранное"]
	ClearSight.favTab.btn.LayoutOrder = -1
	ClearSight.favTab.hint = Instance.new("TextLabel", ClearSight.favTab.page)
	ClearSight.favTab.hint.LayoutOrder = 0
	ClearSight.favTab.hint.BackgroundTransparency = 1
	ClearSight.favTab.hint.Font = Enum.Font.Gotham
	ClearSight.favTab.hint.TextSize = 12
	ClearSight.favTab.hint.TextWrapped = true
	ClearSight.favTab.hint.TextXAlignment = Enum.TextXAlignment.Left
	themeText(ClearSight.favTab.hint, "sub")
	ClearSight.favTab.hint.Text = "Пока пусто: нажмите ★ на карточке, чтобы собрать здесь свои главные модули."

	ClearSight.fav = {list = {}}
	function ClearSight.fav.parse()
		table.clear(ClearSight.fav.list)
		for k in tostring(CFG.Favs or ""):gmatch("[^,]+") do
			ClearSight.fav.list[k] = true
		end
	end
	ClearSight.fav.parse()
	function ClearSight.fav.has(key)
		return key ~= nil and ClearSight.fav.list[key] == true
	end
	function ClearSight.fav.rebuild()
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

		ClearSight.fav.parse()
		-- Сначала собираем список, потом добавляем: addCard дописывает UI.cardIndex.
		local toCopy = {}
		for _, e in ipairs(UI.cardIndex) do
			-- Только настоящие карточки addCard: ручные записи (слоты конфигов) не дублируем.
			if e.key and ClearSight.fav.list[e.key] and _G.ClearSightCardToggles and _G.ClearSightCardToggles[e.key] then
				toCopy[#toCopy + 1] = e
			end
		end
		for _, e in ipairs(toCopy) do
			local builder = _G.ClearSightCardBuilders and _G.ClearSightCardBuilders[e.key]
			if builder then
				builder(ClearSight.favTab, e.title, e.desc, e.key)
			else
				addCard(ClearSight.favTab, e.title, e.desc, e.key, _G.ClearSightCardChange and _G.ClearSightCardChange[e.key])
			end
			local ce = UI.cardIndex[#UI.cardIndex]
			if ce then ce.favCopy = true end
		end
		local count = #toCopy
		if ClearSight.favTab.hint then ClearSight.favTab.hint.Visible = (count == 0) end
	end
	function ClearSight.fav.toggle(key)
		if not key then return end
		ClearSight.fav.parse()
		if ClearSight.fav.list[key] then
			ClearSight.fav.list[key] = nil
		else
			ClearSight.fav.list[key] = true
		end
		local keys = {}
		for k in pairs(ClearSight.fav.list) do keys[#keys + 1] = k end
		table.sort(keys)
		CFG.Favs = table.concat(keys, ",")
		saveConfig()
		ClearSight.fav.rebuild()
	end

	addCard(tabWorld, "Cyber Grid", "Голографическая сетка на постройках; радиус, лимит или вся карта — в настройках.", "CyberGridWorld", function(on) if not on then clearCyberGrid() else refreshCyberGrid() end end)
	addCard(tabWorld, "Black Hole Sky", "Чёрная дыра или ретровейв-солнце в небе — объект и цвета в настройках.", "BlackHoleSky")
	addCard(tabWorld, "3D Lightning", "Удары неоновых молний; радиус или вся карта — в настройках.", "LightningStorm")
	addCard(tabWorld, "World Scanner", "Импульсная сфера-радар; радиус или вся карта — в настройках.", "WorldScanner")
	addCard(tabWorld, "Magic Seal", "Двойная вращающаяся магическая печать под ногами.", "MagicCircle")
	addCard(tabWorld, "Floating Cubes", "Левитирующие кубы; радиус, количество или вся карта — в настройках.", "FloatingCubes")
	addCard(tabWorld, "Neon Rain", "Неоновый ливень; радиус, количество или вся карта — в настройках.", "NeonRain")
	addCard(tabWorld, "World Sparkles", "Парящие светящиеся искры вокруг; радиус или вся карта — в настройках.", "WorldParticles")
	addCard(tabWorld, "Space & Bloom", "Космическое небо, огромная луна и глубокое свечение.", "SpaceNight", updateSpaceWorld)
	addCard(tabWorld, "Hyper FOV", "Широкий киберспортивный обзор с ускорением и наклоном камеры.", "HyperFOV", function(on)
		if not on and camera then camera.FieldOfView = DEFAULT_FOV end
		if _G.ClearSightSetCameraTilt then _G.ClearSightSetCameraTilt(on and CFG.CameraTilt) end
	end)
	-- Третье лицо: исходные настройки камеры возвращаем при выключении и выгрузке.
	function ClearSight.restoreThirdPerson()
		if not ClearSight.tpSaved then return end
		ClearSight.tpSaved = false
		pcall(function()
			player.CameraMode = ClearSight.tpMode
			player.CameraMaxZoomDistance = ClearSight.tpZoom
		end)
	end
	addCard(tabWorld, "Третье лицо", "Снимает запертый на первом лице камер-режим: классическая камера и отдаление колесом. Дистанция — в шестерёнке.", "ThirdPerson", function(on)
		if on then
			pcall(function()
				if not ClearSight.tpSaved then
					ClearSight.tpSaved = true
					ClearSight.tpMode = player.CameraMode
					ClearSight.tpZoom = player.CameraMaxZoomDistance
				end
				player.CameraMode = Enum.CameraMode.Classic
				player.CameraMaxZoomDistance = math.clamp(tonumber(CFG.TpZoom) or 60, 10, 200)
			end)
		else
			ClearSight.restoreThirdPerson()
		end
	end)
	ClearSight.tick(function()
		if not CFG.ThirdPerson then return end
		pcall(function()
			if player.CameraMode ~= Enum.CameraMode.Classic then
				player.CameraMode = Enum.CameraMode.Classic
			end
			local zoom = math.clamp(tonumber(CFG.TpZoom) or 60, 10, 200)
			if player.CameraMaxZoomDistance ~= zoom then
				player.CameraMaxZoomDistance = zoom
			end
		end)
	end)

	addCard(tabChar, "Rainbow RGB", "Плавное радужное переливание абсолютно всех эффектов.", "RainbowMode")
	addCard(tabChar, "Self Chams", "Прозрачный силуэт персонажа с яркой неоновой обводкой.", "SelfChams", rebuildCharacterVisuals)
	addCard(tabChar, "Крылья и плащ", "Ангел, крылья тьмы, сияющие крылья света, демон, плащ света или без крыльев; оружие за спиной — в настройках.", "Wings", function(on)
		rebuildCharacterVisuals()
		if _G.ClearSightRebuildP2 then _G.ClearSightRebuildP2() end
		if _G.ClearSightRebuildP12 then _G.ClearSightRebuildP12() end
	end)
	addCard(tabChar, "Крылья (HD)", "Роскошные объёмные 3D-крылья из сияющих многослойных перьев: кристаллическое ядро, двойной ореол, шлейфы и искры.", "WingsHD", function()
		if ClearSight.rebuildWingsKagune then ClearSight.rebuildWingsKagune() end
	end)
	addCard(tabChar, "Кагуне Канеки", "HD Ринкаку Кена Канеки: объёмные глянцевые щупальца, неоновые вены и плавники, изогнутые когти, ядро с шипами, шлейфы и частицы.", "Kagune", function()
		if ClearSight.rebuildWingsKagune then ClearSight.rebuildWingsKagune() end
	end)
	addCard(tabChar, "Головное", "Нимб, шляпа, корона, рога, ореол, новогодняя шапка или без головного; глаза и маска — в настройках.", "Headgear", function(on)
		rebuildCharacterVisuals()
		if _G.ClearSightRebuildP2 then _G.ClearSightRebuildP2() end
		if _G.ClearSightRebuildP12 then _G.ClearSightRebuildP12() end
	end)
	addCard(tabChar, "Питомец", "Смайлик, заяц, Верити или дрон-разведчик — тип выбирается в настройках.", "Pets", function(on)
		if _G.ClearSightRebuildP2 then _G.ClearSightRebuildP2() end
	end)
	addCard(tabChar, "Шлейф", "Неон, силуэт, дым, кристаллы или глитч — тип выбирается в настройках.", "Trail", function(on)
		rebuildCharacterVisuals()
		if _G.ClearSightRebuildP3FX then _G.ClearSightRebuildP3FX() end
	end)
	addCard(tabChar, "Круги прыжка", "Двойные кольца, гексагон, снежинка и ударная волна приземления — тип в настройках.", "JumpCircle")
	addCard(tabChar, "Ground Cards", "Карточки, трещины или лёд на полу — тип и цвет в настройках.", "GroundCards")

	addCard(tabCombat, "Target Aim", "Клавиша — в шестерёнке (по умолчанию G). Там же режим цели, стены, плавность и список «кого не трогать».", "Aim", function(on) if not on then lockedModel = nil else refreshTrackedModels() end end)
	addCard(tabCombat, "BunnyHop", "Разгон на прыжках: каждый прыжок на ходу добавляет скорость до предела. Скорость держится, пока бежишь.", "Bhop", function(on) if onBhopChanged then onBhopChanged(on) end end)
	addCard(tabCombat, "Fly", "Свободный полёт: WASD по камере, Space вверх, LeftShift вниз. Скорость — в шестерёнке.", "Fly", function(on) if not on and _G.ClearSightFlyStop then _G.ClearSightFlyStop() end end)
	addCard(tabCombat, "Рывок", "Плавный рывок по WASD и дальний рывок вперёд — клавиши, дистанции и цвет в шестерёнке (по умолчанию Ctrl и Q).", "Dash")
	addCard(tabCombat, "ESP", "Подсветка моделей, 2D-рамка и Target ESP — режимы и цвета в настройках (···).", "ESP", function(on) if on then refreshTrackedModels() end end)
	addCard(tabCombat, "Tracers", "Линии от низа экрана к каждому противнику.", "Tracers", function(on) if on then refreshTrackedModels() end end)
	addCard(tabCombat, "Spin Crosshair", "Кастомный вращающийся неоновый прицел.", "CustomCrosshair")
end
ClearSightTabsCardsBuild()

-- ==========================================
-- 7. 3D ПРЕВЬЮ ПЕРСОНАЖА СПРАВА В МЕНЮ
-- ==========================================
local cloneModel, origMaterials, origColors, origTrans, chamsShells
local pHalo, pPet, pPetWingL, pPetWingR, pPetGui
local pHatDisks, pWings, pOrbs, pSealOuter, pSealInner
local autoSpin, yawAngle, vpCam
local clonePlayerCharacter

-- 3D-превью персонажа: панель, камера, клон и эффекты вокруг него.
local function ClearSightPreviewBuild()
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
		pHalo.Size = Vector3.new(0.2, 0.2, 0.2)
		pHalo.Transparency = 1
		pHalo.CanCollide, pHalo.CanQuery = false, false
		pHalo.Material = Enum.Material.Neon
		pHalo.Anchored = true
		local nimbusFolder = Instance.new("Folder", fxFolder)
		nimbusFolder.Name = "PreviewNimbus"
		UI.prevNimbus = nimbusFolder
		for i = 1, 16 do
			local seg = Instance.new("Part", nimbusFolder)
			seg.Size = Vector3.new(0.075, 0.075, 0.33)
			seg.Material = Enum.Material.Neon
			seg.Anchored = true
			seg.CanCollide, seg.CanQuery = false, false
			seg.Name = "NimbusCore"
		end
		for i = 1, 12 do
			local seg = Instance.new("Part", nimbusFolder)
			seg.Size = Vector3.new(0.16, 0.06, 0.42)
			seg.Material = Enum.Material.Neon
			seg.Anchored = true
			seg.CanCollide, seg.CanQuery = false, false
			seg.Name = "NimbusGlow"
		end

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
			for i = 1, 9 do
				local len = 3.5 - i * 0.22
				local feather = Instance.new("Part", fxFolder)
				feather.Size = Vector3.new(0.13, 0.3, len)
				feather.Material = Enum.Material.Neon
				feather.Anchored = true
				table.insert(pWings, {part = feather, side = side, idx = i})
				local glow = Instance.new("Part", fxFolder)
				glow.Size = Vector3.new(0.28, 0.26, len * 1.04)
				glow.Material = Enum.Material.Neon
				glow.Anchored = true
				table.insert(pWings, {part = glow, side = side, idx = i, glow = true})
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
				or obj.Name == "CharVisualExtras" or obj.Name == "ClearSightPart2CharFX" then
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
ClearSightPreviewBuild()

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
	CFG.Theme = preset.name

	MAIN_COLOR = preset.main
	SECOND_COLOR = preset.second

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
			-- Текст на акцентной плашке (например «ЗАПУСК» на «Панике»)
			-- держит контраст и при светлых акцентах.
			if role == "accent" and (obj:IsA("TextLabel") or obj:IsA("TextButton")) then
				obj.TextColor3 = contrastText(THEME.accent)
			end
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

	if UI.chatSendBtn then UI.chatSendBtn.TextColor3 = contrastText(THEME.accent) end
	-- Кнопки чата держат своё состояние: после темы пересчитываем фон и контраст.
	if UI.chatBtnSyncs then
		for _, fn in ipairs(UI.chatBtnSyncs) do pcall(fn) end
	end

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
-- 10. ЕДИНЫЙ ГЛАВНЫЙ ЦИКЛ RENDERSTEPPED (БЕЗ ЛИШНИХ ЗАПИСЕЙ В ОТКЛЮЧЕННЫЕ ОБЪЕКТЫ)
-- ==========================================
local BASE_SPEED = 16
local speed = BASE_SPEED
local fpsCount, fpsTimer, curFps = 0, 0, 60
-- Название плейса: один сетевой запрос, ответ живёт весь сеанс.
local wmPlaceName = "Place " .. game.PlaceId
task.spawn(function()
	local ok, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	end)
	if ok and type(info) == "table" and type(info.Name) == "string" and info.Name ~= "" then
		wmPlaceName = info.Name
	end
end)
local cursorHidByScript = false
local bhopTimer = nil
local bhopIdle = 0
local bhopGround = 0
local lastAimScan = 0

-- ==========================================
-- МАРКЕР ЦЕЛИ: вращающаяся картинка над ближайшим живым игроком в 60 стадах.
-- Пул BillboardGui на якоре в камере, рисуется в главном цикле (см. ниже).
-- ==========================================
local MARKER = {
	image = "rbxassetid://114677874909839",
	scale = 2.6,
	range = 60,
	colorKey = "TargetEspColor",
	anchor = nil, -- Part в CurrentCamera, держит BillboardGui
	items = {},   -- {gui, img}
	used = 0,
	target = nil,
	last = nil,   -- цель, ушедшая из радиуса: кадр догоняет анимацию
	prog = 0,     -- 0..1, плавное появление
	scanT = 0,
	rotAngle = 0,
	rotSpeed = 0,
	reversing = false,
}

local function markerAnchor()
	if MARKER.anchor and MARKER.anchor.Parent then return MARKER.anchor end
	local a = Instance.new("Part")
	a.Name = "ClearSightMarkerAnchor"
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(0.1, 0.1, 0.1)
	a.Parent = workspace.CurrentCamera
	MARKER.anchor = a
	MARKER.items = {} -- старые билборды ушли вместе со старым якорем
	MARKER.used = 0
	return a
end

local function markerItem()
	local anchor = markerAnchor()
	local gui = Instance.new("BillboardGui")
	gui.Adornee = anchor
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	gui.Size = UDim2.fromScale(1, 1)
	gui.Enabled = false

	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Image = MARKER.image
	img.Parent = gui
	gui.Parent = anchor

	local item = { gui = gui, img = img }
	MARKER.items[#MARKER.items + 1] = item
	return item
end

local function markerScan()
	local char = player.Character
	local myRoot = char and char:FindFirstChild("HumanoidRootPart")
	local best, bestDist = nil, MARKER.range
	if myRoot then
		for _, plr in ipairs(Players:GetPlayers()) do
			local ch = plr ~= player and plr.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local d = (root.Position - myRoot.Position).Magnitude
				if d < bestDist then best, bestDist = ch, d end
			end
		end
	end
	MARKER.target = best
end

local function markerHide()
	for _, it in ipairs(MARKER.items) do
		if it.gui.Enabled then it.gui.Enabled = false end
	end
	MARKER.used = 0
end

local function markerStep(dt)
	MARKER.scanT += dt
	if MARKER.scanT >= 0.2 then
		MARKER.scanT = 0
		markerScan()
	end

	local t = MARKER.target
	local has = t ~= nil and t.Parent ~= nil
	if has then MARKER.last = t end

	MARKER.prog = math.clamp(MARKER.prog + (has and 1 or -1) * (dt / 0.4), 0, 1)
	local ease = 1 - (1 - MARKER.prog) ^ 3
	if not has and MARKER.prog <= 0 then MARKER.last = nil end

	MARKER.used = 0
	local box = MARKER.last
	if box and box.Parent and ease > 0.01 then
		local anchor = markerAnchor()
		-- Позиция цели без тяжёлого bounding box: корень, затем голова.
		local root = box:FindFirstChild("HumanoidRootPart") or box:FindFirstChild("Head")
		anchor.Position = root and root.Position or box:GetBoundingBox().Position

		-- Вращение с разгоном и обратным ходом, как в оригинале.
		local k = dt * 60
		if not MARKER.reversing then
			MARKER.rotSpeed += 0.01 * k
			if MARKER.rotSpeed > 2.3 then
				MARKER.rotSpeed = 2.3
				MARKER.reversing = true
			end
		else
			MARKER.rotSpeed -= 0.01 * k
			if MARKER.rotSpeed < -2.3 then
				MARKER.rotSpeed = -2.3
				MARKER.reversing = false
			end
		end
		MARKER.rotAngle = (MARKER.rotAngle + MARKER.rotSpeed * k) % 360

		MARKER.used = 1
		local item = MARKER.items[1] or markerItem()
		local side = 1.8 * ease * MARKER.scale
		item.gui.Enabled = true
		item.gui.Size = UDim2.fromScale(side, side)
		item.img.ImageTransparency = 1 - ease
		item.img.ImageColor3 = getVisualColor(0, MARKER.colorKey)
		item.img.Rotation = MARKER.rotAngle
	end
	for i = MARKER.used + 1, #MARKER.items do
		local it = MARKER.items[i]
		if it.gui.Enabled then it.gui.Enabled = false end
	end
end

local function markerDestroy()
	if MARKER.anchor then MARKER.anchor:Destroy() end
	MARKER.anchor = nil
	MARKER.items = {}
	MARKER.used = 0
	MARKER.target, MARKER.last = nil, nil
	MARKER.prog = 0
end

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
_G.ClearSightFlyStop = flyStop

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
		flyBV.Name = "ClearSightFlyVelocity"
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
}

-- connections/threads — массивы с числовыми индексами: мёртвые записи не
-- убирает GC. Периодический свип вычищает отключённые соединения и
-- завершённые корутины (RenderStepped на каждый прыжок, подписки на мобов).
-- Счётчик — поле ClearSight, чтобы не добавлять регистр главному чанку.
ClearSight.connSweep = 0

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
	local tickCount = #ClearSight.tickers
	for i = 1, tickCount do
		local entry = ClearSight.tickers[i]
		if entry and not entry.off then
			local ok, err = pcall(entry.fn, dt)
			if not ok then warn("[ClearSight] ticker error: " .. tostring(err)) end
		end
	end

	ClearSight.connSweep += dt
	if ClearSight.connSweep >= 5 then
		ClearSight.connSweep = 0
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

		local seg = {}
		if CFG.WmName ~= false then
			seg[#seg + 1] = "ClearSight"
		end
		if CFG.WmPlace ~= false then
			-- RichText: имя плейса экранируем, там могут быть < и &.
			-- RichText: угловые скобки в имени плейса дали бы свой тег.
			seg[#seg + 1] = wmPlaceName:gsub("[<>]", "")
		end
		seg[#seg + 1] = string.format('<font color="#6E91FF">%d fps</font>', curFps)
		if CFG.WmSpeed ~= false and hrp then
			local v = hrp.AssemblyLinearVelocity
			local ground = Vector3.new(v.X, 0, v.Z).Magnitude
			seg[#seg + 1] = string.format('<font color="#6E91FF">%d studs/s</font>', math.floor(ground + 0.5))
		end
		if CFG.WmPing ~= false then
			local okPing, pingVal = pcall(function()
				return StatsService.Network.ServerStatsItem["Data Ping"]:GetValue()
			end)
			if okPing and type(pingVal) == "number" then
				seg[#seg + 1] = string.format('<font color="#6E91FF">%d ms</font>', math.floor(pingVal + 0.5))
			end
		end
		if CFG.WmHealth then
			local wmHum = char and char:FindFirstChildOfClass("Humanoid")
			if wmHum and wmHum.Health > 0 then
				seg[#seg + 1] = string.format('<font color="#6E91FF">%d/%d HP</font>',
					math.ceil(wmHum.Health), math.ceil(wmHum.MaxHealth))
			end
		end
		seg[#seg + 1] = os.date("%H:%M")
		UI.wmText.Text = table.concat(seg, "  |  ")
		sizeWatermark()
	end
	UI.wmDot.BackgroundColor3 = col
	UI.wmStroke.Color = col
	UI.winStroke.Color = col

	-- Маркер цели: картинка над ближайшим игроком
	if CFG.TargetMarker then
		markerStep(dt)
	elseif MARKER.used > 0 or MARKER.target then
		markerHide()
		MARKER.target, MARKER.last = nil, nil
		MARKER.prog = 0
	end

	-- Банихоп: только ускорение. Скорость держим, пока персонаж бежит.
	if CFG.Bhop then
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			if hum.MoveDirection.Magnitude > 0.05 then
				bhopIdle = 0
				-- Разгон держится только серией прыжков: бег по земле без
				-- прыжков дольше 0.28 с — сбрасываем скорость.
				if hum.FloorMaterial ~= Enum.Material.Air then
					bhopGround += dt
					if bhopGround > 0.28 and speed > BASE_SPEED then
						speed = BASE_SPEED
						hum.WalkSpeed = BASE_SPEED
						bhopGround = 0
					end
				else
					bhopGround = 0
				end
				-- Потолок считаем строго после сброса: иначе старое значение
				-- cap тут же возвращает WalkSpeed выше BASE_SPEED.
				local cap = speed
				if CFG.ACBypass and CFG.ACSafeMove then
					cap = math.min(speed, CFG.ACSafeSpeed or 32)
				end
				if hum.WalkSpeed < cap then hum.WalkSpeed = cap end
				-- Автопрыжок — только по тумблеру «Автоматически прыгать»:
				-- включён — прыгаем сразу, как встали на землю при движении (WASD);
				-- выключен — прыгает сам игрок, модуль лишь ускоряет прыжки.
				if CFG.BhopAutoJump and hum.FloorMaterial ~= Enum.Material.Air then
					hum.Jump = true
				end
			else
				bhopIdle += dt
				bhopGround = 0
				if bhopIdle > 0.6 and speed > BASE_SPEED then
					speed = BASE_SPEED
					hum.WalkSpeed = BASE_SPEED
				end
			end
		end
	end

	-- Полет: WASD в плоскости камеры, Space вверх, LeftShift вниз.
	updateFly(char, hrp)

	-- 1. Гипер-FOV (растяжение экрана больше не пишет FieldOfView — конфликта нет)
	if CFG.HyperFOV then
		local bonus = dashBusy and 15 or math.max(0, (speed - BASE_SPEED) * 0.45)
		camera.FieldOfView = camera.FieldOfView + (((CFG.FovValue or 108) + bonus) - camera.FieldOfView) * 0.2
	end

	-- 2. Черная Дыра в небе (солнце-режим скрывает дыру)
	local skyKind = CFG.SkyObjectType or "Чёрная дыра"
	if CFG.BlackHoleSky and skyKind ~= "Ретровейв-солнце" then
		visActive.BlackHoleSky = true
		local bhCenter = camPos + Vector3.new(80, 185, -190)
		bhCore.CFrame = CFrame.new(bhCenter)
		bhCore.Transparency = 0
		for r, ring in ipairs(bhRings) do
			local radius = 52 + r * 20
			local count = #ring
			local segLen = 2 * math.pi * radius / count * 1.08
			local tilt = CFrame.Angles(math.rad(25 * r), now * (0.6 + r * 0.25) * (r % 2 == 0 and 1 or -1), math.rad(15))
			local rColor = getVisualColor(r * 0.2, "BlackHoleColor")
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
				part.Color = g == 1 and getVisualColor(0, "MagicCircleColor") or getVisualColor(0.35, "MagicCircleColor")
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
		local cubeCenter, cubeRadius = ClearSight.getAreaBounds(hrp.Position, CFG.CubesFullMap, CFG.CubesRadius, 500)
		local cubeBase = Vector3.new(cubeCenter.X, hrp.Position.Y, cubeCenter.Z)
		local cubeCount = math.clamp(math.floor(tonumber(CFG.CubesCount) or 16), 8, 48)
		local cubeSize = 2.2 + (4.0 - 2.2) * math.clamp((cubeRadius - 50) / 450, 0, 1)
		for i, m in ipairs(monoCubes) do
			if i <= cubeCount then
				local a = m.angle + now * 0.25
				local yBob = math.sin(now * 2 + i) * 2.5
				local r = cubeRadius * m.normDist
				local h = m.normH * math.max(cubeRadius * 0.45, 6)
				local pos = cubeBase + Vector3.new(math.cos(a) * r, h + yBob, math.sin(a) * r)
				m.part.Size = Vector3.new(cubeSize, cubeSize, cubeSize)
				m.part.CFrame = CFrame.new(pos) * CFrame.Angles(now * m.spin + i, now * 0.7, 0)
				m.part.Color = getVisualColor(i * 0.08, "CubesColor")
				m.part.Transparency = 0.2
			else
				m.part.Transparency = 1
			end
		end
	elseif visActive.FloatingCubes then
		visActive.FloatingCubes = false
		for _, m in ipairs(monoCubes) do m.part.Transparency = 1 end
	end

	-- 5. Неоновый дождь
	if CFG.NeonRain then
		visActive.NeonRain = true
		local rainCenter, rainRadius = ClearSight.getAreaBounds(camPos, CFG.RainFullMap, CFG.RainRadius, 500)
		local rainBase = Vector3.new(rainCenter.X, camPos.Y, rainCenter.Z)
		local rainCount = math.clamp(math.floor(tonumber(CFG.RainCount) or 80), 40, 180)
		local dropHeight = 2.8 + (5.5 - 2.8) * math.clamp((rainRadius - 90) / 410, 0, 1)
		for i, drop in ipairs(rainDrops) do
			if i <= rainCount then
				drop.ny -= drop.speed * dt
				if drop.ny < -20 then
					drop.ny = 55
					drop.nx = math.random() - 0.5
					drop.nz = math.random() - 0.5
				end
				drop.part.Size = Vector3.new(0.08, dropHeight, 0.08)
				drop.part.CFrame = CFrame.new(rainBase + Vector3.new(
					drop.nx * rainRadius * 2, drop.ny - 30, drop.nz * rainRadius * 2))
				drop.part.Color = i % 2 == 0 and getVisualColor(0, "RainColor") or SECOND_COLOR
				drop.part.Transparency = 0.25
			else
				drop.part.Transparency = 1
			end
		end
	elseif visActive.NeonRain then
		visActive.NeonRain = false
		for _, drop in ipairs(rainDrops) do drop.part.Transparency = 1 end
	end

	-- 6. Кибер-сетка
	if CFG.CyberGridWorld then
		for obj, box in pairs(gridBoxes) do
			if obj and obj.Parent and box and box.Parent then
				box.Color3 = getVisualColor(0, "GridColor")
				box.SurfaceColor3 = getVisualColor(0.35, "GridColor")
			else
				if box then box:Destroy() end
				gridBoxes[obj] = nil
			end
		end
	end

	-- 7. Кастомный прицел (скрыт, пока открыто меню; системный курсор возвращается в меню)
	UI.crosshair.Visible = CFG.CustomCrosshair and not menuOpen and not _G.ClearSightDroneActive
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
			-- Во время наблюдения (Spectate) или полёта дрона камеру держит цель/дрон, а не аим.
			if not _G.ClearSightSpectating and not _G.ClearSightDroneActive then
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
		if hl then
			local chamsCol = getVisualColor(0, "SelfChamsColor")
			hl.FillColor, hl.OutlineColor = chamsCol, chamsCol
		end
		if charExtras then
			for _, p in ipairs(charExtras:GetChildren()) do
				if p:IsA("BasePart") then
					if p.Name == "HeadColorPart" then
						p.Color = getVisualColor(0, "HeadgearColor")
					elseif p.Name == "WingColorPart" then
						p.Color = getVisualColor(0, "WingsColor")
					elseif p.Name == "ColorPart" then
						p.Color = col
					end
				end
			end
		end
		if charTrail then charTrail.Color = ColorSequence.new(getVisualColor(0, "TrailColor"), SECOND_COLOR) end
		for _, w in ipairs(wingParts) do
			local flap = math.sin(now * 3.5 + w.idx * 0.3) * math.rad(16)
			w.weld.C0 = w.base * CFrame.Angles(0, w.side * flap, 0)
		end

		-- Нимб: два витка вращаются в разные стороны, ореол дышит цветом.
		local nCore = charExtras and charExtras:FindFirstChild("NimbusCore")
		local nGlow = charExtras and charExtras:FindFirstChild("NimbusGlow")
		if nCore and nGlow then
			local hSpeed = math.clamp((CFG.HaloSpeed or 100) / 100, 0.2, 3)
			local hBase = math.clamp(CFG.HaloHeight or 1.6, 0.6, 3.4)
				+ math.sin(now * 1.8) * 0.05
			local cw = nCore:FindFirstChildOfClass("Weld")
			local gw = nGlow:FindFirstChildOfClass("Weld")
			if cw then
				cw.C0 = CFrame.new(0, hBase, 0)
					* CFrame.Angles(math.rad(13), now * 1.6 * hSpeed, 0)
			end
			if gw then
				gw.C0 = CFrame.new(0, hBase + 0.05, 0)
					* CFrame.Angles(math.rad(19), -now * 1.1 * hSpeed, math.rad(2))
			end
			local glowCol = getVisualColor(0, "HeadgearColor")
			if not CFG.RainbowMode and (CFG.HeadgearColor == nil or CFG.HeadgearColor == "") then
				glowCol = Color3.fromRGB(214, 236, 255)
			end
			local light = nCore:FindFirstChild("NimbusLight")
			if light then light.Color = glowCol end
			for i, seg in ipairs(nGlow:GetChildren()) do
				if seg:IsA("BasePart") then
					seg.Color = glowCol
					seg.Transparency = 0.58 + math.sin(now * 2.2 + i * 0.4) * 0.06
				end
			end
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

	-- Партиклы и орбиты живут в ClearSightPart9Particles (отдельная функция).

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

				data.hl.Enabled = CFG.ESP and CFG.EspHighlight ~= false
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
							p.Color = getVisualColor(0, "SelfChamsColor")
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
						item.shell.Color = getVisualColor(0, "SelfChamsColor")
						item.shell.Transparency = CFG.SelfChams and 0.65 or 1
					end
				end

				if pHalo then
					local haloCF = cHead.CFrame * CFrame.new(0, CFG.HaloHeight or 1.6, 0)
						* CFrame.Angles(math.rad(13), now * 1.2, 0)
					pHalo.CFrame = haloCF
					pHalo.Transparency = 1
					local nimbus = UI.prevNimbus
					local nimbusOn = CFG.Headgear and CFG.HeadType == "Нимб"
					if nimbus then
						local coreIdx, glowIdx = 0, 0
						for _, seg in ipairs(nimbus:GetChildren()) do
							if seg:IsA("BasePart") then
								if seg.Name == "NimbusCore" then
									coreIdx += 1
									local ang = (coreIdx - 1) / 16 * math.pi * 2
									seg.CFrame = haloCF * CFrame.new(math.cos(ang) * 1.02, 0, math.sin(ang) * 1.02)
										* CFrame.Angles(0, -ang, 0)
									seg.Color = Color3.fromRGB(245, 252, 255)
									seg.Transparency = nimbusOn and 0 or 1
								else
									glowIdx += 1
									local ang = (glowIdx - 1) / 12 * math.pi * 2
									seg.CFrame = haloCF * CFrame.new(math.cos(ang) * 1.18, math.sin(ang * 2) * 0.04, math.sin(ang) * 1.18)
										* CFrame.Angles(0, -ang, math.rad(math.sin(ang * 3) * 7))
									seg.Color = (not CFG.RainbowMode and (CFG.HeadgearColor == nil or CFG.HeadgearColor == ""))
										and Color3.fromRGB(214, 236, 255) or getVisualColor(0, "HeadgearColor")
									seg.Transparency = nimbusOn and (0.58 + math.sin(now * 2.2 + glowIdx * 0.4) * 0.06) or 1
								end
							end
						end
					end
				end

				for i, disk in ipairs(pHatDisks) do
					disk.CFrame = cHead.CFrame * CFrame.new(0, 0.75 + i * 0.1, 0) * CFrame.Angles(0, 0, math.rad(90))
					disk.Color = getVisualColor(0, "HeadgearColor")
					disk.Transparency = (CFG.Headgear and CFG.HeadType == "Шляпа") and 0.3 or 1
				end

				local angelWings = CFG.Wings and CFG.WingType == "Ангел"
				local lightWings = CFG.Wings and CFG.WingType == "Свет"
				for _, w in ipairs(pWings) do
					local visible = lightWings or (angelWings and w.idx <= 6 and not w.glow)
					if visible then
						local flap = math.sin(now * 3.5 + w.idx * 0.3) * math.rad(16)
						local cf
						if lightWings then
							local tt = w.idx / 9
							local len = 3.5 - w.idx * 0.22
							cf = CFrame.new(w.side * (0.42 + w.idx * 0.27),
								1.05 + math.sin(tt * 2.2) * 0.55 - w.idx * 0.035, 0.62)
								* CFrame.Angles(0, w.side * math.rad(66), w.side * math.rad(34 - w.idx * 8))
							if w.glow then
								w.part.Size = Vector3.new(0.28, 0.26, len * 1.04)
								cf = cf * CFrame.new(0, -0.14, 0.1)
								w.part.Color = getVisualColor(0, "WingsColor")
								w.part.Transparency = 0.82
							else
								w.part.Size = Vector3.new(0.13, 0.3, len)
								w.part.Color = Color3.fromRGB(245, 252, 255)
								w.part.Transparency = 0.02
							end
						else
							w.part.Size = Vector3.new(0.08, 0.32, 2.5 - w.idx * 0.28)
							cf = CFrame.new(w.side * (0.35 + w.idx * 0.32), 0.7 - w.idx * 0.2, 0.6)
								* CFrame.Angles(0, w.side * math.rad(65), w.side * math.rad(18 - w.idx * 7))
							w.part.Color = getVisualColor(0, "WingsColor")
							w.part.Transparency = 0.15
						end
						w.part.CFrame = cTorso.CFrame * cf * CFrame.Angles(0, w.side * flap, 0)
					else
						w.part.Transparency = 1
					end
				end

				for i, orb in ipairs(pOrbs) do
					local ang = now * 2.5 + (i * math.pi / 2)
					local yOff = math.sin(now * 3 + i) * 1.5
					orb.CFrame = CFrame.new(math.cos(ang) * 2.6, yOff, math.sin(ang) * 2.6)
					orb.Color = getVisualColor(i * 0.15, "AuraColor")
					orb.Transparency = (CFG.Aura and CFG.AuraType == "Орбы") and 0 or 1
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
						part.Color = g == 1 and getVisualColor(0, "MagicCircleColor") or getVisualColor(0.35, "MagicCircleColor")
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

				local activeList = {"SelfChams", "Wings", "Headgear", "Pets", "Aura", "MagicCircle", "Trail", "BottomCircle"}
				local activeCount = 0
				for _, k in ipairs(activeList) do
					if CFG[k] then activeCount += 1 end
				end
				UI.prevStatus.Text = string.format("Активно на скине: %d / %d", activeCount, #activeList)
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
local function ClearSightPart1Build()
	local TextService = game:GetService("TextService")
	CFG.ArrayList = (CFG.ArrayList == nil) and true or CFG.ArrayList
	CFG.PngArt = CFG.PngArt or false

	local KEYBINDS = _G.ClearSightKeybinds or {}
	_G.ClearSightKeybinds = KEYBINDS
	local MENU_KEY = _G.ClearSightMenuKey or "RightShift" -- заготовка под смену клавиши меню (Часть 2)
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
	_G.ClearSightAttachBindToCard = attachBindToCard
	_G.ClearSightBeginBind = function(cardBtn)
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
							local cfgKey = ch:GetAttribute("ClearSightCfgKey")
							if not (cfgKey and fired[cfgKey]) then
								if cfgKey then fired[cfgKey] = true end
								local toggle = cfgKey and _G.ClearSightCardToggles and _G.ClearSightCardToggles[cfgKey]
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
	ClearSight.tick(function(dt)
		if not isAlive or not arrayHolder.Visible then return end
		arrayTimer += dt
		if arrayTimer < 0.15 then return end
		arrayTimer = 0

		local col = getVisualColor()
		local active = {}
		for k, v in pairs(CFG) do
			if v == true and not ClearSight.serviceKeys[k] then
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

	-- 3. КАРТИНКА НА ЭКРАНЕ: перетаскивается, размер — слайдер в настройках (···)
	local pngArt = Instance.new("ImageLabel", gui)
	pngArt.AnchorPoint = Vector2.new(0, 1)
	pngArt.Position = UDim2.new(0, 14, 1, -14)
	pngArt.Size = UDim2.fromOffset(CFG.ArtSize or 145, CFG.ArtSize or 145)
	pngArt.BackgroundTransparency = 1
	pngArt.ScaleType = Enum.ScaleType.Fit
	pngArt.Image = ClearSight.resolveAsset(CFG.PngArtId) or "rbxassetid://6882765159"
	pngArt.Visible = CFG.PngArt
	UI.makeHudDraggable(pngArt, "ArtX", "ArtY")

	addCard(tabs["Разное"] or createTab("Разное", ""), "Картинка на экране", "Любое изображение или GIF на экране: путь/ID, размер, спрайт-лист и кадры GIF — в настройках (···). Перетаскивается мышью.", "PngArt", function(on)
		pngArt.Visible = on
	end)

	_G.ClearSightSetPngArtId = function(raw, noAutoEnable)
		local asset = ClearSight.resolveAsset(raw)
		if not asset then
			showToast("Картинка: файл не читается", false)
			return
		end
		pngArt.Image = asset
		if not CFG.PngArt and not noAutoEnable then
			local toggle = _G.ClearSightCardToggles and _G.ClearSightCardToggles["PngArt"]
			if toggle then toggle() end
		end
	end

	_G.ClearSightSetArtSize = function(v)
		local size = math.clamp(math.floor(v + 0.5), 40, 600)
		CFG.ArtSize = size
		pngArt.Size = UDim2.fromOffset(size, size)
	end

	-- Анимация спрайт-листа (столбцы × строк) либо GIF: список кадров через запятую.
	-- ImageRectSize/Offset принимают Vector2 в пикселях, не UDim2.
	local artFrameIdx, artFrameT = 0, 0
	local artGifRaw, artGifFrames, artGifIdx, artGifT = nil, {}, 0, 0
	ClearSight.tick(function(dt)
		local gifRaw = tostring(CFG.ArtGifFrames or "")
		if gifRaw ~= artGifRaw then
			artGifRaw = gifRaw
			table.clear(artGifFrames)
			for part in string.gmatch(gifRaw, "[^,|]+") do
				local asset = ClearSight.resolveAsset(part)
				if asset then table.insert(artGifFrames, asset) end
			end
			if #artGifFrames == 0 then
				-- GIF очищен: возвращаем статичную картинку, иначе залипает кадр.
				pngArt.Image = ClearSight.resolveAsset(CFG.PngArtId) or "rbxassetid://6882765159"
				artGifIdx, artGifT = 0, 0
			end
		end
		if not CFG.PngArt then
			pngArt.ImageRectOffset = Vector2.zero
			pngArt.ImageRectSize = Vector2.zero
			return
		end
		local fps = math.clamp(tonumber(CFG.ArtFps) or 12, 1, 60)
		if #artGifFrames > 0 then
			pngArt.ImageRectOffset = Vector2.zero
			pngArt.ImageRectSize = Vector2.zero
			artGifT += dt
			if artGifT >= 1 / fps then
				artGifT = 0
				artGifIdx = (artGifIdx % #artGifFrames) + 1
				pngArt.Image = artGifFrames[artGifIdx]
			end
			return
		end
		local cols = math.max(1, math.floor(tonumber(CFG.ArtCols) or 1))
		local rows = math.max(1, math.floor(tonumber(CFG.ArtRows) or 1))
		if not CFG.ArtSprite or cols * rows <= 1 then
			pngArt.ImageRectOffset = Vector2.zero
			pngArt.ImageRectSize = Vector2.zero
			return
		end
		local texW = math.max(1, tonumber(CFG.ArtTexW) or 512)
		local texH = math.max(1, tonumber(CFG.ArtTexH) or 512)
		local frameW = texW / cols
		local frameH = texH / rows
		artFrameT += dt
		if artFrameT >= 1 / fps then
			artFrameT = 0
			artFrameIdx = (artFrameIdx % (cols * rows)) + 1
			local col = (artFrameIdx - 1) % cols
			local row = math.floor((artFrameIdx - 1) / cols)
			pngArt.ImageRectSize = Vector2.new(frameW, frameH)
			pngArt.ImageRectOffset = Vector2.new(col * frameW, row * frameH)
		end
	end)

	-- Текст песни на экране: строки через «|», смена по интервалу MusicLyricsStep.
	local songText = Instance.new("TextLabel", gui)
	songText.Name = "MusicLyricsHud"
	songText.AnchorPoint = Vector2.new(0.5, 1)
	songText.Position = UDim2.new(0.5, 0, 1, -104)
	songText.Size = UDim2.new(0.7, 0, 0, 48)
	songText.BackgroundTransparency = 1
	songText.Text = ""
	songText.TextWrapped = true
	songText.TextSize = 26
	songText.Font = Enum.Font.GothamBold
	songText.Visible = false
	songText.ZIndex = 60
	songText.TextColor3 = MAIN_COLOR
	local songTextStroke = Instance.new("UIStroke", songText)
	songTextStroke.Thickness = 2
	songTextStroke.Transparency = 0.2
	songTextStroke.Color = Color3.fromRGB(0, 0, 0)

	local lyricRaw, lyricLines = nil, {}
	ClearSight.tick(function()
		local raw = tostring(CFG.MusicLyricsText or "")
		if raw ~= lyricRaw then
			lyricRaw = raw
			table.clear(lyricLines)
			for part in string.gmatch(raw, "[^|]+") do
				local line = part:gsub("^%s+", ""):gsub("%s+$", "")
				if line ~= "" then table.insert(lyricLines, line) end
			end
		end
		local active = CFG.Music and CFG.MusicLyrics and #lyricLines > 0
			and musicSound.IsPlaying and not ClearSight.musicPaused
		if not active then
			songText.Visible = false
			return
		end
		local step = math.clamp(tonumber(CFG.MusicLyricsStep) or 3.2, 1, 10)
		local idx = math.floor((musicSound.TimePosition or 0) / step) % #lyricLines + 1
		local line = lyricLines[idx]
		if songText.Text ~= line then songText.Text = line end
		songText.TextColor3 = getVisualColor(0)
		songTextStroke.Color = getVisualColor(0.5)
		songText.Visible = true
	end)

	-- Плеер музыки на экране: крутящийся кружок-обложка, название, время,
	-- ««» пауза «»». Перетаскивается мышью, позиция в MusicX/MusicY.
	local mp = Instance.new("Frame", gui)
	mp.Name = "MusicPlayer"
	mp.Size = UDim2.fromOffset(244, 64)
	mp.Position = UDim2.new(1, -258, 1, -78)
	themeBg(mp, "card")
	mp.BackgroundTransparency = 0.2
	mp.BorderSizePixel = 0
	corner(mp, 14)
	stroke(mp, THEME.stroke, 0.4, 1)
	mp.Visible = CFG.Music == true
	UI.makeHudDraggable(mp, "MusicX", "MusicY")
	ClearSight.musicPlayer = mp

	local cover = Instance.new("TextLabel", mp)
	cover.Position = UDim2.fromOffset(8, 8)
	cover.Size = UDim2.fromOffset(48, 48)
	themeBg(cover, "accentSoft")
	cover.Text = "♪"
	cover.Font = Enum.Font.GothamBold
	cover.TextSize = 22
	themeText(cover, "accent")
	corner(cover, 24)

	local titleLbl = Instance.new("TextLabel", mp)
	titleLbl.Position = UDim2.fromOffset(66, 13)
	titleLbl.Size = UDim2.new(1, -160, 0, 16)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamMedium
	titleLbl.TextSize = 12
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
	themeText(titleLbl, "text")

	local timeLbl = Instance.new("TextLabel", mp)
	timeLbl.Position = UDim2.fromOffset(66, 35)
	timeLbl.Size = UDim2.new(1, -160, 0, 14)
	timeLbl.BackgroundTransparency = 1
	timeLbl.Font = Enum.Font.Gotham
	timeLbl.TextSize = 10
	timeLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeText(timeLbl, "sub")

	local function mpBtn(text, xOff, onTap)
		local b = Instance.new("TextButton", mp)
		b.AnchorPoint = Vector2.new(1, 0)
		b.Position = UDim2.new(1, xOff, 0, 20)
		b.Size = UDim2.fromOffset(24, 24)
		themeBg(b, "off")
		b.BackgroundTransparency = 0.3
		b.AutoButtonColor = false
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.Text = text
		themeText(b, "text")
		corner(b, 8)
		b.MouseButton1Click:Connect(onTap)
		b.MouseEnter:Connect(function()
			themeText(b, "accent")
			b.BackgroundTransparency = 0.1
		end)
		b.MouseLeave:Connect(function()
			themeText(b, "text")
			b.BackgroundTransparency = 0.3
		end)
		return b
	end

	mpBtn("«", -64, function() ClearSight.musicSkip(-1) end)
	local playBtn
	playBtn = mpBtn(ClearSight.musicPaused and "▶" or "II", -36, function()
		ClearSight.musicPaused = not ClearSight.musicPaused
		playBtn.Text = ClearSight.musicPaused and "▶" or "II"
		ClearSight.applyMusic()
	end)
	mpBtn("»", -8, function() ClearSight.musicSkip(1) end)

	-- Кружок крутится только пока трек играет; время — 4 раза в секунду.
	local mpT = 0
	ClearSight.tick(function(dt)
		if not mp.Visible then return end
		if not ClearSight.musicPaused and musicSound.IsPlaying then
			cover.Rotation = (cover.Rotation + dt * 45) % 360
		end
		mpT += dt
		if mpT >= 0.25 then
			mpT = 0
			titleLbl.Text = ClearSight.musicTitle()
			local pos = musicSound.TimePosition or 0
			local len = musicSound.TimeLength or 0
			timeLbl.Text = string.format("%d:%02d / %d:%02d",
				math.floor(pos / 60), math.floor(pos % 60),
				math.floor(len / 60), math.floor(len % 60))
		end
	end)

end
ClearSightPart1Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 2: BACK (ТЬМА/СВЕТ/ДЕМОН), HAT (КОРОНА/РОГА), STAND, ЗАЯЦ, СКИН-ЧЕЙНДЖЕР И БУЛЬБА
-- ==========================================
local function ClearSightPart2Build()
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
	local p2WingLights = {}
	local p2WingEmitters = {}
	local savedLimbState = {}

	-- Скин-чейнджер: резервная копия родного скина и копии украденных вещей.
	local savedSkin = nil
	local function isSkinItem(inst)
		return inst:IsA("Shirt") or inst:IsA("Pants") or inst:IsA("ShirtGraphic")
			or inst:IsA("BodyColors") or inst:IsA("CharacterMesh")
	end
	local function clearSavedSkin()
		if not savedSkin then return end
		for _, inst in ipairs(savedSkin.copied) do
			if inst then pcall(function() inst:Destroy() end) end
		end
		for _, inst in ipairs(savedSkin.items) do
			if inst then pcall(function() inst:Destroy() end) end
		end
		if savedSkin.faceClone then pcall(function() savedSkin.faceClone:Destroy() end) end
		savedSkin = nil
	end
	local function captureSavedSkin(char)
		if savedSkin or not char then return end
		local data = {items = {}, colors = {}, copied = {}, faceDecal = nil, faceTexture = nil, faceClone = nil}
		for _, ch in ipairs(char:GetChildren()) do
			if isSkinItem(ch) then
				local c = ch:Clone()
				c.Parent = nil
				table.insert(data.items, c)
			elseif ch:IsA("BasePart") then
				data.colors[ch] = ch.Color
			end
		end
		local head = char:FindFirstChild("Head")
		local face = head and head:FindFirstChildOfClass("Decal")
		if face then
			data.faceDecal = face
			data.faceTexture = face.Texture
			local fc = face:Clone()
			fc.Parent = nil
			data.faceClone = fc
		end
		savedSkin = data
	end
	local function restorePlayerSkin(silent)
		local char = player.Character
		if savedSkin and char then
			for _, ch in ipairs(char:GetChildren()) do
				if isSkinItem(ch) then ch:Destroy() end
			end
			table.clear(savedSkin.copied)
			for _, tmpl in ipairs(savedSkin.items) do
				if tmpl then
					local c = tmpl:Clone()
					c.Parent = char
				end
			end
			for part, color in pairs(savedSkin.colors) do
				if part and part.Parent then part.Color = color end
			end
			local head = char:FindFirstChild("Head")
			if savedSkin.faceDecal and savedSkin.faceDecal.Parent then
				savedSkin.faceDecal.Texture = savedSkin.faceTexture
			elseif savedSkin.faceClone and head then
				local existing = head:FindFirstChildOfClass("Decal")
				if existing then existing:Destroy() end
				local fc = savedSkin.faceClone:Clone()
				fc.Parent = head
			end
		end
		CFG.StealSkinBtn = false
		if type(clonePlayerCharacter) == "function" then clonePlayerCharacter() end
		refreshAllCards()
		saveConfig()
		if not silent then showToast("Скин восстановлен", true) end
	end
	local function stealPlayerSkin(onlyPlr)
		local char = player.Character
		if not char then return false end
		if onlyPlr == player then return false end
		local targetPlr = onlyPlr
		if not targetPlr then
			local others = {}
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and plr.Character then
					table.insert(others, plr)
				end
			end
			if #others == 0 then
				showToast("Нет других игроков на сервере", false)
				return false
			end
			targetPlr = others[math.random(1, #others)]
		end
		local tChar = targetPlr.Character
		if not tChar then
			showToast("У игрока нет персонажа", false)
			return false
		end
		captureSavedSkin(char)
		if savedSkin then table.clear(savedSkin.copied) end
		for _, ch in ipairs(char:GetChildren()) do
			if isSkinItem(ch) then ch:Destroy() end
		end
		for _, ch in ipairs(tChar:GetChildren()) do
			if isSkinItem(ch) then
				local c = ch:Clone()
				c.Parent = char
				if savedSkin then table.insert(savedSkin.copied, c) end
			end
		end
		CFG.StealSkinBtn = true
		saveConfig()
		refreshAllCards()
		if type(clonePlayerCharacter) == "function" then clonePlayerCharacter() end
		showToast("Скопирован скин: " .. targetPlr.DisplayName, true)
		return true
	end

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

	-- Новогодняя шапка: белая опушка, красный конус из сегментов и помпон.
	-- anchorPart задаёт систему координат, offsetCF — точку и наклон основания.
	local function buildSantaHat(parent, anchorPart, offsetCF)
		local white = Color3.fromRGB(248, 248, 252)
		local red = Color3.fromRGB(198, 34, 46)
		local base = offsetCF or CFrame.new(0, 0.55, 0)

		local spine = makePart(parent, Vector3.new(0.1, 0.1, 0.1), Enum.Material.SmoothPlastic, white, 1)
		spine.Name = "SantaHatSpine"
		weldTo(anchorPart, spine, base * CFrame.Angles(math.rad(14), 0, 0))

		local brim = makePart(parent, Vector3.new(0.3, 1.5, 1.5), Enum.Material.SmoothPlastic, white, 0, Enum.PartType.Cylinder)
		brim.Name = "SantaHatBrim"
		weldTo(spine, brim, CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0, math.rad(90)))

		local segs = {
			{y = 0.28, d = 1.32, len = 0.5},
			{y = 0.66, d = 1.06, len = 0.48},
			{y = 1.00, d = 0.82, len = 0.46},
			{y = 1.32, d = 0.6, len = 0.44},
		}
		for i, spec in ipairs(segs) do
			local seg = makePart(parent, Vector3.new(spec.len, spec.d, spec.d), Enum.Material.Fabric, red, 0, Enum.PartType.Cylinder)
			seg.Name = "SantaHatCone"
			weldTo(spine, seg, CFrame.new(0, spec.y, 0.04 * i)
				* CFrame.Angles(math.rad(10 + i * 4), 0, math.rad(90)))
		end

		local pom = makePart(parent, Vector3.new(0.52, 0.52, 0.52), Enum.Material.SmoothPlastic, white, 0, Enum.PartType.Ball)
		pom.Name = "SantaHatPom"
		weldTo(spine, pom, CFrame.new(0, 1.62, 0.24))
	end

	-- Верити: процедурная мини-модель с ушками, светящимися глазами, крылышками,
	-- хвостом и неоновыми акцентами. Ноги и руки качаются при ходьбе.
	local verityRig = {}
	local function buildVerityModel(hrp, folder)
		table.clear(verityRig)
		verityRig.walkPhase = 0
		local rotZ90 = CFrame.Angles(0, 0, math.rad(90))
		local cream = Color3.fromRGB(244, 240, 232)
		local soft = Color3.fromRGB(228, 220, 208)
		local dark = Color3.fromRGB(24, 22, 28)

		local root = makePart(folder, Vector3.new(0.5, 0.5, 0.5), Enum.Material.SmoothPlastic, cream, 1)
		root.Name = "VerityRoot"
		root.CFrame = hrp.CFrame
		weldTo(hrp, root, CFrame.new())
		verityRig.root = root

		local body = makePart(folder, Vector3.new(2.1, 2.5, 1.6), Enum.Material.SmoothPlastic, cream, 0, Enum.PartType.Ball)
		body.Name = "VerityBody"
		weldTo(root, body, CFrame.new(0, -0.1, 0))

		local belly = makePart(folder, Vector3.new(1.35, 1.5, 0.4), Enum.Material.SmoothPlastic, Color3.fromRGB(255, 255, 255), 0.15, Enum.PartType.Ball)
		weldTo(body, belly, CFrame.new(0, -0.15, -0.72))

		local head = makePart(folder, Vector3.new(1.55, 1.45, 1.4), Enum.Material.SmoothPlastic, cream, 0, Enum.PartType.Ball)
		head.Name = "VerityHead"
		weldTo(root, head, CFrame.new(0, 1.3, -0.06))

		local muzzle = makePart(folder, Vector3.new(0.72, 0.5, 0.5), Enum.Material.SmoothPlastic, soft, 0, Enum.PartType.Ball)
		weldTo(head, muzzle, CFrame.new(0, -0.28, -0.62))

		local nose = makePart(folder, Vector3.new(0.2, 0.16, 0.16), Enum.Material.Neon, dark, 0, Enum.PartType.Ball)
		weldTo(muzzle, nose, CFrame.new(0, 0.08, -0.26))

		for _, side in ipairs({-1, 1}) do
			local ear = makePart(folder, Vector3.new(0.42, 0.78, 0.32), Enum.Material.SmoothPlastic, cream, 0)
			weldTo(head, ear, CFrame.new(side * 0.42, 0.82, 0.02) * CFrame.Angles(0, 0, side * math.rad(-14)))
			local inner = makePart(folder, Vector3.new(0.2, 0.5, 0.22), Enum.Material.Neon, soft, 0)
			inner.Name = "PetColored"
			weldTo(ear, inner, CFrame.new(0, 0.02, -0.1))

			local eye = makePart(folder, Vector3.new(0.3, 0.32, 0.2), Enum.Material.Neon, soft, 0, Enum.PartType.Ball)
			eye.Name = "PetColored"
			weldTo(head, eye, CFrame.new(side * 0.35, 0.12, -0.66))
			local pupil = makePart(folder, Vector3.new(0.13, 0.16, 0.1), Enum.Material.Neon, dark, 0, Enum.PartType.Ball)
			weldTo(eye, pupil, CFrame.new(0, 0, -0.1))

			local glint = makePart(folder, Vector3.new(0.06, 0.06, 0.05), Enum.Material.Neon, Color3.new(1, 1, 1), 0, Enum.PartType.Ball)
			weldTo(eye, glint, CFrame.new(0.06, 0.08, -0.14))
		end

		-- Мини-крылышки: три пера на сторону с неоновой кромкой.
		for _, side in ipairs({-1, 1}) do
			for i = 1, 3 do
				local blade = makePart(folder, Vector3.new(0.08, 0.3, 1.25 - i * 0.2), Enum.Material.SmoothPlastic, soft, 0.1)
				weldTo(root, blade, CFrame.new(side * (0.55 + i * 0.16), 0.7 - i * 0.16, 0.72)
					* CFrame.Angles(0, side * math.rad(58), side * math.rad(20 - i * 8)))
				local tip = makePart(folder, Vector3.new(0.09, 0.09, 1.25 - i * 0.2), Enum.Material.Neon, soft, 0)
				tip.Name = "PetColored"
				weldTo(blade, tip, CFrame.new(0, 0.15, 0))
			end
		end

		local collar = makePart(folder, Vector3.new(0.22, 1.15, 1.15), Enum.Material.Neon, soft, 0.05, Enum.PartType.Cylinder)
		collar.Name = "PetColored"
		weldTo(root, collar, CFrame.new(0, 0.72, -0.02) * rotZ90)

		local gem = makePart(folder, Vector3.new(0.32, 0.32, 0.32), Enum.Material.Neon, soft, 0, Enum.PartType.Ball)
		gem.Name = "PetColored"
		weldTo(body, gem, CFrame.new(0, 0.35, -0.82))

		-- Хвост из трёх шаров с неоновым кончиком.
		local tailBase = makePart(folder, Vector3.new(0.4, 0.4, 0.4), Enum.Material.SmoothPlastic, cream, 0, Enum.PartType.Ball)
		weldTo(body, tailBase, CFrame.new(0, -0.7, 0.85))
		local tailMid = makePart(folder, Vector3.new(0.34, 0.34, 0.34), Enum.Material.SmoothPlastic, cream, 0, Enum.PartType.Ball)
		weldTo(tailBase, tailMid, CFrame.new(0.1, 0.28, 0.28))
		local tailTip = makePart(folder, Vector3.new(0.3, 0.3, 0.3), Enum.Material.Neon, soft, 0, Enum.PartType.Ball)
		tailTip.Name = "PetColored"
		weldTo(tailMid, tailTip, CFrame.new(0.1, 0.24, 0.24))

		local legC1 = (CFrame.new(0, -0.8, 0) * rotZ90):Inverse()
		local armC1 = (CFrame.new(0, -0.62, 0) * rotZ90):Inverse()
		verityRig.legBase = {CFrame.new(-0.45, -0.78, 0), CFrame.new(0.45, -0.78, 0)}
		verityRig.armBase = {
			CFrame.new(-1.02, 0.72, 0) * CFrame.Angles(0, 0, math.rad(8)),
			CFrame.new(1.02, 0.72, 0) * CFrame.Angles(0, 0, math.rad(-8)),
		}
		local legs, arms = {}, {}
		for i = 1, 2 do
			local leg = makePart(folder, Vector3.new(1.6, 0.32, 0.32), Enum.Material.SmoothPlastic, cream, 0, Enum.PartType.Cylinder)
			legs[i] = weldTo(root, leg, verityRig.legBase[i], legC1)
			local foot = makePart(folder, Vector3.new(0.48, 0.36, 0.6), Enum.Material.SmoothPlastic, soft, 0, Enum.PartType.Ball)
			weldTo(leg, foot, CFrame.new(-0.78, 0, -0.12))

			local arm = makePart(folder, Vector3.new(1.24, 0.28, 0.28), Enum.Material.SmoothPlastic, cream, 0, Enum.PartType.Cylinder)
			arms[i] = weldTo(root, arm, verityRig.armBase[i], armC1)
			local hand = makePart(folder, Vector3.new(0.36, 0.36, 0.36), Enum.Material.SmoothPlastic, soft, 0, Enum.PartType.Ball)
			weldTo(arm, hand, CFrame.new(-0.64, 0, 0))
		end
		verityRig.legs, verityRig.arms = legs, arms
	end

	-- Анимация ходьбы Верити: ноги и руки в противофазе, лёгкое покачивание.
	local function tickVerity(dt, hum)
		local r = verityRig
		if not r.root or not r.root.Parent or not r.legs or not r.arms then return end
		local moving = hum and hum.MoveDirection.Magnitude > 0.1
		r.walkPhase += dt * (moving and 10 or 2)
		local amp = moving and math.rad(36) or math.rad(2)
		local swing = math.sin(r.walkPhase) * amp
		r.legs[1].C0 = r.legBase[1] * CFrame.Angles(swing, 0, 0)
		r.legs[2].C0 = r.legBase[2] * CFrame.Angles(-swing, 0, 0)
		r.arms[1].C0 = r.armBase[1] * CFrame.Angles(-swing * 0.8, 0, 0)
		r.arms[2].C0 = r.armBase[2] * CFrame.Angles(swing * 0.8, 0, 0)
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
		if CFG.BatSantaHat ~= false then
			buildSantaHat(folder, topCap, CFrame.new(0.06, 0, 0) * CFrame.Angles(0, 0, math.rad(-90)))
		end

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
		_G.ClearSightImpactLock = true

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
		_G.ClearSightImpactLock = false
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
		table.clear(p2WingLights)
		table.clear(p2WingEmitters)

		-- Восстанавливаем конечности после Headless/Korblox/кастомной модели
		for obj, st in pairs(savedLimbState) do
			if obj and obj.Parent then
				obj.Transparency = st
			end
		end
		table.clear(savedLimbState)

		p2CharFolder = Instance.new("Folder", char)
		p2CharFolder.Name = "ClearSightPart2CharFX"

		local wingCol = getVisualColor(0, "WingsColor")
		local headCol = getVisualColor(0, "HeadgearColor")

		-- А) Крылья Тьмы: два яруса обсидиановых лезвий, неоновая кромка,
		-- светящиеся узлы у плеч и тёмный дым с кончиков.
		if CFG.Wings and CFG.WingType == "Тьма" then
			local obsidian = Color3.fromRGB(14, 10, 18)
			for _, side in ipairs({-1, 1}) do
				local node = makePart(p2CharFolder, Vector3.new(0.55, 0.55, 0.55), Enum.Material.Neon, wingCol, 0.05, Enum.PartType.Ball)
				node.Name = "WingColored"
				weldTo(torso, node, CFrame.new(side * 0.55, 1.0, 0.4))
				local nodeCore = makePart(p2CharFolder, Vector3.new(0.26, 0.26, 0.26), Enum.Material.Neon, Color3.new(1, 1, 1), 0.15, Enum.PartType.Ball)
				weldTo(node, nodeCore, CFrame.new(0, 0, 0))

				for i = 1, 7 do
					local blade = makePart(p2CharFolder, Vector3.new(0.12, 0.42, 3.1 - i * 0.3), Enum.Material.SmoothPlastic, obsidian, 0.05)
					local edge = makePart(p2CharFolder, Vector3.new(0.14, 0.09, 3.1 - i * 0.3), Enum.Material.Neon, wingCol, 0)
					edge.Name = "WingColored"
					weldTo(blade, edge, CFrame.new(0, 0.2, 0))
					local baseC0 = CFrame.new(side * (0.4 + i * 0.34), 0.9 - i * 0.2, 0.68)
						* CFrame.Angles(0, side * math.rad(68), side * math.rad(24 - i * 7))
					local w = weldTo(torso, blade, baseC0)
					table.insert(p2WingMotors, {weld = w, base = baseC0, side = side, idx = i})

					if i == 7 then
						local smoke = Instance.new("ParticleEmitter", blade)
						smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
						smoke.Rate = 9
						smoke.Lifetime = NumberRange.new(0.7, 1.4)
						smoke.Speed = NumberRange.new(0.3, 1.1)
						smoke.SpreadAngle = Vector2.new(30, 30)
						smoke.LightEmission = 0.15
						smoke.Size = NumberSequence.new(0.8, 2.2)
						smoke.Transparency = NumberSequence.new(0.55, 1)
						smoke.Color = ColorSequence.new(obsidian, Color3.fromRGB(48, 34, 66))

						local embers = Instance.new("ParticleEmitter", blade)
						embers.Name = "WingEmbers"
						embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
						embers.Rate = 14
						embers.Lifetime = NumberRange.new(0.5, 1)
						embers.Speed = NumberRange.new(0.5, 2)
						embers.SpreadAngle = Vector2.new(45, 45)
						embers.LightEmission = 1
						embers.Size = NumberSequence.new(0.28)
						embers.Transparency = NumberSequence.new(0.1, 1)
						embers.Color = ColorSequence.new(wingCol)
						table.insert(p2WingEmitters, {e = embers})
					end
				end

				-- Второй ярус: короткие лезвия ниже и ближе к спине.
				for i = 1, 5 do
					local blade = makePart(p2CharFolder, Vector3.new(0.1, 0.3, 1.95 - i * 0.22), Enum.Material.SmoothPlastic, obsidian, 0.15)
					local edge = makePart(p2CharFolder, Vector3.new(0.11, 0.07, 1.95 - i * 0.22), Enum.Material.Neon, wingCol, 0.1)
					edge.Name = "WingColored"
					weldTo(blade, edge, CFrame.new(0, 0.14, 0))
					local baseC0 = CFrame.new(side * (0.42 + i * 0.3), 0.35 - i * 0.14, 0.78)
						* CFrame.Angles(0, side * math.rad(58), side * math.rad(8 - i * 6))
					local w = weldTo(torso, blade, baseC0)
					table.insert(p2WingMotors, {weld = w, base = baseC0, side = side, idx = i + 10})
				end
			end
		end

		-- Б) Крылья Света: белое неоновое ядро из изогнутых перьев и цветной ореол.
		if CFG.Wings and CFG.WingType == "Свет" then
			local coreCol = Color3.fromRGB(245, 252, 255)
			local scale = math.clamp((CFG.VfxScale or 100) / 100, 0.5, 2)
			for _, side in ipairs({-1, 1}) do
				local node = makePart(p2CharFolder, Vector3.new(0.5, 0.5, 0.5), Enum.Material.Neon, coreCol, 0.05, Enum.PartType.Ball)
				weldTo(torso, node, CFrame.new(side * 0.55, 0.95, 0.5))
				local seed = makePart(p2CharFolder, Vector3.new(0.34, 0.34, 0.34), Enum.Material.Neon, wingCol, 0.25, Enum.PartType.Ball)
				seed.Name = "WingColored"
				weldTo(node, seed, CFrame.new(0, 0.06, 0.08))

				local light = Instance.new("PointLight", node)
				light.Name = "WingLight"
				light.Brightness = 1.2
				light.Range = 7 * scale
				light.Color = wingCol
				light.Shadows = false
				table.insert(p2WingLights, light)

				for i = 1, 9 do
					local t = i / 9
					local len = (3.5 - i * 0.22) * scale
					local baseC0 = CFrame.new(
						side * (0.42 + i * 0.27),
						1.05 + math.sin(t * 2.2) * 0.55 - i * 0.035,
						0.62
					) * CFrame.Angles(0, side * math.rad(66), side * math.rad(34 - i * 8))

					local feather = makePart(p2CharFolder, Vector3.new(0.13, 0.3, len), Enum.Material.Neon, coreCol, 0.02)
					local w = weldTo(torso, feather, baseC0)
					table.insert(p2WingMotors, {weld = w, base = baseC0, side = side, idx = i})

					-- Полупрозрачная оболочка приваривается к перу: взмах общий.
					local glow = makePart(p2CharFolder, Vector3.new(0.28, 0.26, len * 1.04), Enum.Material.Neon, wingCol, 0.82)
					glow.Name = "WingColored"
					weldTo(feather, glow, CFrame.new(0, -0.14, 0.1))

					if i >= 7 then
						local dust = Instance.new("ParticleEmitter", feather)
						dust.Name = "WingDust"
						dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
						dust.Rate = 8
						dust.Lifetime = NumberRange.new(0.7, 1.4)
						dust.Speed = NumberRange.new(0.3, 1.1)
						dust.SpreadAngle = Vector2.new(40, 40)
						dust.LightEmission = 1
						dust.Size = NumberSequence.new(0.3)
						dust.Transparency = NumberSequence.new(0.15, 1)
						dust.Color = ColorSequence.new(coreCol, wingCol)
						table.insert(p2WingEmitters, {e = dust, core = true})
					end
				end
			end
		end

		-- В) Крылья Демона (Перепончатые с костями)
		if CFG.Wings and CFG.WingType == "Демон" then
			for _, side in ipairs({-1, 1}) do
				for i = 1, 5 do
					local bone = makePart(p2CharFolder, Vector3.new(0.12, 0.12, 2.6 - i * 0.3), Enum.Material.Neon, wingCol, 0)
					bone.Name = "WingColored"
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
			local ring = makePart(p2CharFolder, Vector3.new(0.18, 1.5, 1.5), Enum.Material.Neon, headCol, 0.05, Enum.PartType.Cylinder)
			ring.Name = "HeadColored"
			weldTo(head, ring, CFrame.new(0, 0.85, 0) * CFrame.Angles(0, 0, math.rad(90)))
			for i = 1, 6 do
				local ang = (i / 6) * math.pi * 2
				local spike = makePart(p2CharFolder, Vector3.new(0.14, 0.45, 0.14), Enum.Material.Neon, headCol, 0)
				spike.Name = "HeadColored"
				weldTo(head, spike, CFrame.new(math.cos(ang) * 0.68, 1.12, math.sin(ang) * 0.68) * CFrame.Angles(0, -ang, 0))
			end
		end

		-- Д) Hat: Новогодняя шапка
		if CFG.Headgear and CFG.HeadType == "Новогодняя шапка" then
			buildSantaHat(p2CharFolder, head, CFrame.new(0, 0.62, 0.02))
		end

		-- Е) Hat: Рога
		if CFG.Headgear and CFG.HeadType == "Рога" then
			for _, side in ipairs({-1, 1}) do
				for seg = 1, 5 do
					local t = seg / 5
					local s = 0.26 * (1 - t * 0.65)
					local hornPart = makePart(p2CharFolder, Vector3.new(s, 0.32, s), Enum.Material.Neon, headCol, 0)
					hornPart.Name = "HeadColored"
					local cf = CFrame.new(side * (0.45 + t * 0.55), 0.55 + t * 0.95, -0.05 - t * 0.25)
						* CFrame.Angles(math.rad(-15 * t), 0, side * math.rad(-28 * t))
					weldTo(head, hornPart, cf)
				end
			end
		end

		-- Ж) Скин-чейнджер: Headless + Korblox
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

		-- З) Custom Model (Картофель, Бревно или Верити)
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
			elseif CFG.ModelType == "Верити" then
				buildVerityModel(hrp, p2CharFolder)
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
	standFolder.Name = "ClearSightStand"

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
	bunnyFolder.Name = "ClearSightBunnyPet"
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

	-- Питомец «Верити»: корпус, голова с ушками, глаза, мини-крылья, хвост, акцент.
	local verityFolder = Instance.new("Folder", vFolder)
	verityFolder.Name = "ClearSightVerityPet"
	local verityPetParts = {}
	local function addVerityPetPart(size, off, shape, fixedColor)
		local p = Instance.new("Part", verityFolder)
		if shape then p.Shape = shape end
		p.Size = size
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Transparency = 1
		table.insert(verityPetParts, {part = p, off = off, fixed = fixedColor})
		return p
	end
	local vWhite = Color3.fromRGB(250, 250, 255)
	addVerityPetPart(Vector3.new(0.95, 0.85, 1.2), CFrame.new(0, 0, 0), Enum.PartType.Ball)
	addVerityPetPart(Vector3.new(0.78, 0.72, 0.72), CFrame.new(0, 0.55, -0.35), Enum.PartType.Ball)
	addVerityPetPart(Vector3.new(0.16, 0.62, 0.22), CFrame.new(-0.22, 1.02, -0.32) * CFrame.Angles(math.rad(-12), 0, math.rad(9)))
	addVerityPetPart(Vector3.new(0.16, 0.62, 0.22), CFrame.new(0.22, 1.02, -0.32) * CFrame.Angles(math.rad(-12), 0, math.rad(-9)))
	addVerityPetPart(Vector3.new(0.1, 0.34, 0.12), CFrame.new(-0.22, 1.0, -0.4) * CFrame.Angles(math.rad(-12), 0, math.rad(9)))
	addVerityPetPart(Vector3.new(0.1, 0.34, 0.12), CFrame.new(0.22, 1.0, -0.4) * CFrame.Angles(math.rad(-12), 0, math.rad(-9)))
	addVerityPetPart(Vector3.new(0.16, 0.18, 0.12), CFrame.new(-0.16, 0.62, -0.68), Enum.PartType.Ball, vWhite)
	addVerityPetPart(Vector3.new(0.16, 0.18, 0.12), CFrame.new(0.16, 0.62, -0.68), Enum.PartType.Ball, vWhite)
	addVerityPetPart(Vector3.new(0.06, 0.34, 0.9), CFrame.new(-0.5, 0.32, 0.58) * CFrame.Angles(0, math.rad(52), math.rad(22)))
	addVerityPetPart(Vector3.new(0.06, 0.34, 0.9), CFrame.new(0.5, 0.32, 0.58) * CFrame.Angles(0, math.rad(-52), math.rad(-22)))
	addVerityPetPart(Vector3.new(0.28, 0.28, 0.28), CFrame.new(0, 0.05, 0.66), Enum.PartType.Ball)
	addVerityPetPart(Vector3.new(0.22, 0.22, 0.22), CFrame.new(0.08, 0.28, 0.82), Enum.PartType.Ball)
	addVerityPetPart(Vector3.new(0.06, 0.86, 0.86), CFrame.new(0, 0.26, -0.12) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)

	-- Питомец «Дрон»: сферический корпус, гиро-кольцо, объектив и луч-сканер.
	local droneFolder = Instance.new("Folder", vFolder)
	droneFolder.Name = "ClearSightDronePet"
	local function makeDronePart(size, mat, col, shape, trans)
		local p = Instance.new("Part", droneFolder)
		if shape then p.Shape = shape end
		p.Size = size
		p.Material = mat
		p.Color = col
		p.Transparency = trans or 1
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		return p
	end
	local droneBody = makeDronePart(Vector3.new(0.86, 0.86, 0.86), Enum.Material.Metal, Color3.fromRGB(30, 34, 44), Enum.PartType.Ball)
	local droneRing = makeDronePart(Vector3.new(0.08, 1.3, 1.3), Enum.Material.Neon, MAIN_COLOR, Enum.PartType.Cylinder)
	local droneLens = makeDronePart(Vector3.new(0.3, 0.3, 0.3), Enum.Material.Neon, MAIN_COLOR, Enum.PartType.Ball)
	local droneBeam = makeDronePart(Vector3.new(0.05, 0.05, 5.5), Enum.Material.Neon, MAIN_COLOR, nil, 0.72)

	-- 3. СКИН-ЧЕЙНДЖЕР: КРАЖА СКИНА У ИГРОКОВ НА СЕРВЕРЕ
	_G.ClearSightStealSkinFrom = function(plr)
		if plr == player then
			CFG.StealSkinBtn = false
			refreshAllCards()
			return
		end
		if not stealPlayerSkin(plr) then
			CFG.StealSkinBtn = false
			refreshAllCards()
		end
	end
	_G.ClearSightRestoreSkin = function()
		restorePlayerSkin(false)
	end

	-- Добавление карточек во вкладку «Персонаж»
	addCard(tabChar, "Stand", "Виртуальный персонаж-защитник позади вас.", "Stand", buildStand)
	addCard(tabChar, "Headless + Korblox", "Скрывает голову и заменяет правую ногу на Korblox.", "HeadlessKorblox", rebuildPart2Char)
	addCard(tabChar, "Кастомная модель", "Заменяет модель персонажа на картофель, деревянную фигуру с битой (и новогодней шапкой) или Верити. Бревно бьётся — флингует других игроков.", "CustomModel", rebuildPart2Char)

	CFG.StealSkinBtn = false
	addCard(tabChar, "Украсть скин игрока", "Копирует одежду и цвета случайного игрока на сервере.", "StealSkinBtn", function(on)
		if on then
			if not stealPlayerSkin() then
				CFG.StealSkinBtn = false
				refreshAllCards()
				saveConfig()
			end
		else
			restorePlayerSkin(false)
		end
	end)

	local spinHoldsRotate = false
	local spinYaw = 0
	-- Крутится: непрерывное вращение персонажа вокруг вертикальной оси.
	CFG.SpinChar = CFG.SpinChar or false
	addCard(tabChar, "Крутилка", "Персонаж непрерывно вращается вокруг оси и может смотреть вверх/вниз — наклон задаётся в настройках (···). Камера остаётся свободной.", "SpinChar", function() end)
	ClearSight.tick(function(dt)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		-- Во время удара битой вращение и AutoRotate не трогаем: физику держит LogBat.
		if CFG.SpinChar and isAlive and not _G.ClearSightImpactLock then
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then
				local radPerSec = math.rad(math.clamp(tonumber(CFG.SpinSpeed) or 180, 15, 3600))
				spinYaw = (spinYaw + radPerSec * dt) % (math.pi * 2)
				-- Наклон персонажа задаётся в настройках; камера при этом свободная.
				local aim = CFG.SpinCam
				local pitch = (aim == "Вверх") and math.rad(55)
					or (aim == "Вниз") and math.rad(-55) or 0
				hrp.CFrame = CFrame.new(hrp.Position)
					* CFrame.Angles(0, spinYaw, 0)
					* CFrame.Angles(pitch, 0, 0)
			end
			if hum and hum.AutoRotate then
				hum.AutoRotate = false
				spinHoldsRotate = true
			end
		elseif spinHoldsRotate and not _G.ClearSightImpactLock then
			spinHoldsRotate = false
			if hum and not hum.AutoRotate then hum.AutoRotate = true end
		end
	end)

	-- Цикл анимации Стенда, Зайца и Крыльев
	local standCF = CFrame.new()
	local bunnyPos = Vector3.zero
	local bunnyWasVisible = false
	local verityPos = Vector3.zero
	local verityWasVisible = false
	local dronePos = nil
	local droneCF = nil
	local droneWasVisible = false

	ClearSight.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local wingCol = getVisualColor(0, "WingsColor")
		local headCol = getVisualColor(0, "HeadgearColor")
		local standCol = getVisualColor(0, "StandColor")
		local petCol = getVisualColor(0, "PetsColor")
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")

		if p2CharFolder and p2CharFolder.Parent then
			for _, obj in ipairs(p2CharFolder:GetChildren()) do
				if obj:IsA("BasePart") then
					if obj.Name == "WingColored" then
						obj.Color = wingCol
					elseif obj.Name == "HeadColored" then
						obj.Color = headCol
					elseif obj.Name == "PetColored" then
						obj.Color = petCol
					end
				end
			end
			for _, light in ipairs(p2WingLights) do
				if light.Parent then light.Color = wingCol end
			end
			for _, entry in ipairs(p2WingEmitters) do
				if entry.e.Parent then
					entry.e.Color = entry.core
						and ColorSequence.new(Color3.fromRGB(245, 252, 255), wingCol)
						or ColorSequence.new(wingCol)
				end
			end
			for _, m in ipairs(p2WingMotors) do
				if m.weld and m.weld.Parent then
					local flap = math.sin(now * 3.6 + m.idx * 0.35) * math.rad(15)
					m.weld.C0 = m.base * CFrame.Angles(0, m.side * flap, 0)
				end
			end

			-- Анимация кастомных моделей: бревно (бита) и Верити (ходьба).
			if CFG.CustomModel and CFG.ModelType == "Бревно" then
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				tickBat(dt, hum)
			elseif CFG.CustomModel and CFG.ModelType == "Верити" then
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				tickVerity(dt, hum)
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
				sp.part.Color = standCol
			end
		end

		-- Анимация питомца «Верити»: левитация, поворот по движению.
		if CFG.Pets and CFG.PetType == "Верити" and hrp then
			verityWasVisible = true
			local targetPos = hrp.CFrame:PointToWorldSpace(Vector3.new(2.8, 0.6, 1.4))
			if (targetPos - verityPos).Magnitude > 50 then
				verityPos = targetPos
			else
				verityPos = verityPos:Lerp(targetPos, math.clamp(dt * 6, 0, 1))
			end
			local bob = math.sin(now * 3.2) * 0.28
			local moveDir = (hrp.AssemblyLinearVelocity.Magnitude > 1) and hrp.AssemblyLinearVelocity
				or hrp.CFrame.LookVector
			local face = Vector3.new(moveDir.X, 0, moveDir.Z)
			if face.Magnitude < 0.05 then face = hrp.CFrame.LookVector end
			local vCF = CFrame.lookAt(verityPos + Vector3.new(0, bob, 0), verityPos + face.Unit * 2 + Vector3.new(0, bob, 0))
			for _, entry in ipairs(verityPetParts) do
				entry.part.CFrame = vCF * entry.off
				entry.part.Color = entry.fixed or petCol
				entry.part.Transparency = 0.05
			end
		elseif verityWasVisible then
			verityWasVisible = false
			for _, entry in ipairs(verityPetParts) do entry.part.Transparency = 1 end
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
				p.Color = petCol
				p.Transparency = 0.05
			end
		elseif bunnyWasVisible then
			bunnyWasVisible = false
			for _, p in pairs(bunnyParts) do p.Transparency = 1 end
		end

		-- Анимация дрона: полёт у плеча, цель в радиусе 80 и луч-сканер.
		if CFG.Pets and CFG.PetType == "Дрон" and hrp then
			droneWasVisible = true
			local targetPos = hrp.CFrame:PointToWorldSpace(Vector3.new(2.2, 1.7, 0.4))
			if not dronePos or (targetPos - dronePos).Magnitude > 50 then
				dronePos = targetPos
			else
				dronePos = dronePos:Lerp(targetPos, math.clamp(dt * 6, 0, 1))
			end
			local bob = math.sin(now * 2.6) * 0.18
			local best, bestDist = nil, 80
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player then
					local c = plr.Character
					local r = c and c:FindFirstChild("HumanoidRootPart")
					local h = c and c:FindFirstChildOfClass("Humanoid")
					if r and h and h.Health > 0 then
						local d = (r.Position - dronePos).Magnitude
						if d < bestDist then best, bestDist = r, d end
					end
				end
			end
			local look = best and (best.Position - dronePos) or hrp.CFrame.LookVector * 4
			if look.Magnitude < 0.1 then look = hrp.CFrame.LookVector end
			local desired = CFrame.lookAt(dronePos + Vector3.new(0, bob, 0),
				dronePos + look.Unit * 3 + Vector3.new(0, bob, 0))
			droneCF = droneCF and droneCF:Lerp(desired, math.clamp(dt * 7, 0, 1)) or desired
			droneBody.CFrame = droneCF
			droneBody.Transparency = 0.02
			droneRing.CFrame = droneCF * CFrame.Angles(now * 2.4, now * 0.9, math.rad(90))
			droneRing.Color = petCol
			droneRing.Transparency = 0.05
			droneLens.CFrame = droneCF * CFrame.new(0, 0, -0.42)
			droneLens.Color = petCol
			droneLens.Transparency = 0.02
			droneBeam.CFrame = droneCF * CFrame.new(0, 0, -3.1)
			droneBeam.Color = petCol
			droneBeam.Transparency = 0.72 + math.sin(now * 3) * 0.06
		elseif droneWasVisible then
			droneWasVisible = false
			droneCF = nil
			for _, p in ipairs({droneBody, droneRing, droneLens, droneBeam}) do p.Transparency = 1 end
		end
	end)

	bind(player.CharacterAdded, function()
		clearSavedSkin()
		if CFG.StealSkinBtn then
			CFG.StealSkinBtn = false
			refreshAllCards()
			saveConfig()
		end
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
	_G.ClearSightRebuildP2 = rebuildPart2Char

	-- Чистая выгрузка Части 2: без этого повторный запуск скрипта оставит
	-- скрытую голову/ноги и детали «ClearSightPart2CharFX» на персонаже.
	_G.ClearSightPart2Unload = function()
		-- LogBat: вернуть физику персонажа, если выгрузили на середине удара.
		local function restoreBatPhysics()
			_G.ClearSightImpactLock = false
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
		restorePlayerSkin(true)
		clearSavedSkin()

		for obj, st in pairs(savedLimbState) do
			if obj and obj.Parent then obj.Transparency = st end
		end
		table.clear(savedLimbState)
		if p2CharFolder and p2CharFolder.Parent then p2CharFolder:Destroy() end
		standFolder:ClearAllChildren()
		table.clear(standParts)
		for _, p in pairs(bunnyParts) do p.Transparency = 1 end
		for _, p in ipairs({droneBody, droneRing, droneLens, droneBeam}) do p.Transparency = 1 end
	end
end
ClearSightPart2Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 3: AURAS (СПИРАЛЬ/ЭНЕРГИЯ/ОРЕОН), TRAILS (СИЛУЭТ/ДЫМ/КРИСТАЛЛЫ), ПОТОК, BOTTOM, JUMP HEX
-- ==========================================
local function ClearSightPart3Build()
	if CFG.AuraSpiral or CFG.AuraEnergy or CFG.AuraOreon then
		CFG.Aura = true
		CFG.AuraType = CFG.AuraOreon and "Ореон" or "Flame Aura"
		CFG.AuraSpiral, CFG.AuraEnergy, CFG.AuraOreon = false, false, false
	end
	CFG.Aura = CFG.Aura or false
	CFG.AuraType = CFG.AuraType or "Flame Aura"
	CFG.TrailType = CFG.TrailType or "Неон"
	CFG.JumpCircleType = CFG.JumpCircleType or "Двойные"
	CFG.LimbFlow = CFG.LimbFlow or false
	CFG.BottomCircle = CFG.BottomCircle or false

	local p3Folder = Instance.new("Folder", vFolder)
	p3Folder.Name = "ClearSightPart3FX"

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

	-- 1. AURA «FLAME AURA»: вращающееся кольцо неоновых языков пламени у ног.
	local FLAME_RING_COUNT = 14
	local flameRing = {}
	for i = 1, FLAME_RING_COUNT do
		flameRing[i] = newFxPart(Vector3.new(0.34, 0.7, 0.34))
	end
	local flameCore = newFxPart(Vector3.new(0.6, 0.5, 0.6), Enum.PartType.Ball)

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
	local bottomLight = Instance.new("PointLight", bottomDisk)
	bottomLight.Name = "BottomLight"
	bottomLight.Brightness = 0
	bottomLight.Range = 9
	bottomLight.Shadows = false
	local bottomRay = RaycastParams.new()
	bottomRay.FilterType = Enum.RaycastFilterType.Exclude
	bottomRay.FilterDescendantsInstances = {player.Character, vFolder}

	-- «Снежинка» под ногами: 6 лучей, 12 ответвлений и центральный шестигранник.
	local snowRays, snowBranches = {}, {}
	for i = 1, 6 do
		snowRays[i] = newFxPart(Vector3.new(0.16, 0.05, 1))
	end
	for i = 1, 12 do
		snowBranches[i] = newFxPart(Vector3.new(0.12, 0.04, 1))
	end
	local snowCore = newFxPart(Vector3.new(0.05, 1.2, 1.2), Enum.PartType.Cylinder)
	local snowPos = Vector3.zero

	-- Last Stand: два пульсирующих кольца, расходящихся от торса.
	local LAST_PULSE_COUNT = 12
	local lastPulse = {}
	for i = 1, LAST_PULSE_COUNT * 2 do
		lastPulse[i] = newFxPart(Vector3.new(0.16, 0.05, 0.8))
	end

	-- Аура «Щит»: сфера ForceField и вращающиеся шестигранные рёбра-кольца.
	local shieldSphere = newFxPart(Vector3.new(5.6, 5.6, 5.6), Enum.PartType.Ball)
	shieldSphere.Material = Enum.Material.ForceField
	local SHIELD_RIBS = 18
	local shieldRibs = {}
	for i = 1, SHIELD_RIBS do
		shieldRibs[i] = newFxPart(Vector3.new(0.07, 0.07, 1))
	end
	local shieldActive = false

	-- «Воронка пустоты»: тёмный диск-ядро, светящаяся кромка и спиральные осколки.
	local VOID_SHARDS = 14
	local voidDisk = newFxPart(Vector3.new(0.04, 4.9, 4.9), Enum.PartType.Cylinder)
	voidDisk.Material = Enum.Material.SmoothPlastic
	local voidRim = {}
	for i = 1, 20 do
		voidRim[i] = newFxPart(Vector3.new(0.2, 0.05, 0.8))
	end
	local voidShards = {}
	for i = 1, VOID_SHARDS do
		voidShards[i] = newFxPart(Vector3.new(0.22, 0.22, 0.22), Enum.PartType.Ball)
	end
	local voidPos = Vector3.zero
	local voidRay = RaycastParams.new()
	voidRay.FilterType = Enum.RaycastFilterType.Exclude
	voidRay.FilterDescendantsInstances = {player.Character, vFolder}

	-- 4. FLAME EMITTERS, TRAIL «ДЫМ» И «ПОТОК» (Линии от рук и ног)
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
		local auraCol = getVisualColor(0, "AuraColor")
		local trailCol = getVisualColor(0, "TrailColor")

		-- Flame Aura: поднимающиеся языки пламени и искры вокруг частей тела.
		if CFG.Aura and CFG.AuraType == "Flame Aura" then
			local speedMul = math.clamp((CFG.AuraSpeed or 100) / 100, 0.2, 3)
			local scaleMul = math.clamp((CFG.AuraScale or 100) / 100, 0.5, 2)
			for _, part in ipairs(char:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					local flame = Instance.new("ParticleEmitter", part)
					flame.Name = "ClearSightFlameEmitter"
					flame.Texture = "rbxasset://textures/particles/fire_main.dds"
					flame.Rate = 20 * speedMul
					flame.Lifetime = NumberRange.new(0.4, 0.8)
					flame.Speed = NumberRange.new(1.6 * speedMul, 3.2 * speedMul)
					flame.Acceleration = Vector3.new(0, 7, 0)
					flame.SpreadAngle = Vector2.new(22, 22)
					flame.LightEmission = 1
					flame.Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.25 * scaleMul),
						NumberSequenceKeypoint.new(0.35, 0.9 * scaleMul),
						NumberSequenceKeypoint.new(1, 0),
					})
					flame.Transparency = NumberSequence.new(0.3, 1)
					flame.Color = ColorSequence.new(auraCol)
					table.insert(charFxObjects, flame)
				end
			end
			local sparks = Instance.new("ParticleEmitter", hrp)
			sparks.Name = "ClearSightFlameSparks"
			sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparks.Rate = 26 * speedMul
			sparks.Lifetime = NumberRange.new(0.6, 1.2)
			sparks.Speed = NumberRange.new(2, 5)
			sparks.Acceleration = Vector3.new(0, 3, 0)
			sparks.SpreadAngle = Vector2.new(70, 70)
			sparks.LightEmission = 1
			sparks.Size = NumberSequence.new(0.42 * scaleMul)
			sparks.Transparency = NumberSequence.new(0.1, 1)
			sparks.Color = ColorSequence.new(auraCol, getVisualColor(0.4, "AuraColor"))
			table.insert(charFxObjects, sparks)
		end

		-- Saiyan: восходящие потоки энергии и электрические разряды.
		if CFG.Aura and CFG.AuraType == "Saiyan" then
			local speedMul = math.clamp((CFG.AuraSpeed or 100) / 100, 0.2, 3)
			local scaleMul = math.clamp((CFG.AuraScale or 100) / 100, 0.5, 2)
			for _, part in ipairs(char:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					local stream = Instance.new("ParticleEmitter", part)
					stream.Name = "ClearSightAuraStream"
					stream.Texture = "rbxasset://textures/particles/fire_main.dds"
					stream.Rate = 16 * speedMul
					stream.Lifetime = NumberRange.new(0.45, 0.85)
					stream.Speed = NumberRange.new(3.5 * speedMul, 6.5 * speedMul)
					stream.Acceleration = Vector3.new(0, 14, 0)
					stream.SpreadAngle = Vector2.new(10, 10)
					stream.LightEmission = 1
					stream.Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 0.22 * scaleMul),
						NumberSequenceKeypoint.new(0.4, 0.85 * scaleMul),
						NumberSequenceKeypoint.new(1, 0),
					})
					stream.Transparency = NumberSequence.new(0.15, 1)
					stream.Color = ColorSequence.new(auraCol, getVisualColor(0.3, "AuraColor"))
					table.insert(charFxObjects, stream)
				end
			end
			local sparks = Instance.new("ParticleEmitter", hrp)
			sparks.Name = "ClearSightAuraSparks"
			sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			sparks.Rate = 26 * speedMul
			sparks.Lifetime = NumberRange.new(0.12, 0.3)
			sparks.Speed = NumberRange.new(4 * speedMul, 9 * speedMul)
			sparks.SpreadAngle = Vector2.new(85, 85)
			sparks.LightEmission = 1
			sparks.Size = NumberSequence.new(0.32 * scaleMul)
			sparks.Transparency = NumberSequence.new(0.05, 1)
			sparks.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), auraCol)
			table.insert(charFxObjects, sparks)
		end

		-- Last Stand: поднимающиеся угли вокруг корпуса.
		if CFG.Aura and CFG.AuraType == "Last Stand" then
			local speedMul = math.clamp((CFG.AuraSpeed or 100) / 100, 0.2, 3)
			local scaleMul = math.clamp((CFG.AuraScale or 100) / 100, 0.5, 2)
			local ember = Instance.new("ParticleEmitter", hrp)
			ember.Name = "ClearSightAuraEmber"
			ember.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			ember.Rate = 20 * speedMul
			ember.Lifetime = NumberRange.new(1.2, 2.2)
			ember.Speed = NumberRange.new(1.2 * speedMul, 2.8 * speedMul)
			ember.Acceleration = Vector3.new(0, 5, 0)
			ember.SpreadAngle = Vector2.new(70, 70)
			ember.LightEmission = 1
			ember.Size = NumberSequence.new(0.34 * scaleMul)
			ember.Transparency = NumberSequence.new(0.1, 1)
			ember.Color = ColorSequence.new(auraCol, getVisualColor(0.35, "AuraColor"))
			table.insert(charFxObjects, ember)
		end

		-- Cold Era: морозный туман у ног, ледяные кристаллы и редкий иней.
		if CFG.Aura and CFG.AuraType == "Cold Era" then
			local speedMul = math.clamp((CFG.AuraSpeed or 100) / 100, 0.2, 3)
			local scaleMul = math.clamp((CFG.AuraScale or 100) / 100, 0.5, 2)
			local mistPart = Instance.new("Part", char)
			mistPart.Name = "ClearSightAuraMistAnchor"
			mistPart.Size = Vector3.new(0.1, 0.1, 0.1)
			mistPart.Transparency = 1
			mistPart.CanCollide, mistPart.CanQuery, mistPart.CanTouch = false, false, false
			mistPart.Massless = true
			mistPart.Anchored = false
			local mw = Instance.new("Weld", mistPart)
			mw.Part0, mw.Part1 = hrp, mistPart
			mw.C0 = CFrame.new(0, -2.55, 0)
			local mist = Instance.new("ParticleEmitter", mistPart)
			mist.Name = "ClearSightAuraMist"
			mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
			mist.Rate = 12 * speedMul
			mist.Lifetime = NumberRange.new(1.4, 2.4)
			mist.Speed = NumberRange.new(0.2, 0.7)
			mist.SpreadAngle = Vector2.new(180, 180)
			mist.LightEmission = 0.25
			mist.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1.2 * scaleMul),
				NumberSequenceKeypoint.new(1, 4.2 * scaleMul),
			})
			mist.Transparency = NumberSequence.new(0.55, 1)
			mist.Color = ColorSequence.new(getVisualColor(0, "AuraColor"), getVisualColor(0.4, "AuraColor"))
			table.insert(charFxObjects, mistPart)
			table.insert(charFxObjects, mist)

			local snow = Instance.new("ParticleEmitter", hrp)
			snow.Name = "ClearSightAuraSnow"
			snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			snow.Rate = 10 * speedMul
			snow.Lifetime = NumberRange.new(1.4, 2.6)
			snow.Speed = NumberRange.new(0.2, 1.0)
			snow.SpreadAngle = Vector2.new(70, 70)
			snow.LightEmission = 1
			snow.Size = NumberSequence.new(0.22 * scaleMul)
			snow.Transparency = NumberSequence.new(0.15, 1)
			snow.Color = ColorSequence.new(Color3.fromRGB(226, 244, 255), getVisualColor(0, "AuraColor"))
			table.insert(charFxObjects, snow)
		end

		-- Trail «Дым»
		if CFG.Trail and CFG.TrailType == "Дым" then
			local smoke = Instance.new("ParticleEmitter", hrp)
			smoke.Name = "ClearSightSmokeTrail"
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
			smoke.Color = ColorSequence.new(trailCol)
			table.insert(charFxObjects, smoke)
		end

		-- «Поток» (Линии от рук и ног)
		if CFG.LimbFlow and CFG.LimbFlowType ~= "Браслеты" then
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
					tr.Name = "ClearSightLimbFlowTrail"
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
					tr.Color = ColorSequence.new(trailCol)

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
	local lastGlitchTime = 0

	local function spawnGlitch(char, col)
		local folder = Instance.new("Folder", p3Folder)
		local side = (math.random() < 0.5) and -1 or 1
		local shift = side * (0.18 + math.random() * 0.34)
		local flick = 0.35 + math.random() * 0.15
		local pink = Color3.fromRGB(255, 46, 99)
		local cyan = Color3.fromRGB(8, 247, 254)
		local names = {
			"Head", "UpperTorso", "Torso", "LeftUpperArm", "RightUpperArm",
			"LeftUpperLeg", "RightUpperLeg", "Left Arm", "Right Arm", "Left Leg", "Right Leg",
		}
		for _, name in ipairs(names) do
			local part = char:FindFirstChild(name)
			if part and part:IsA("BasePart") and part.Transparency < 1 then
				for layer = 1, 2 do
					local ghost = Instance.new("Part", folder)
					ghost.Size = part.Size
					local off = (layer == 1 and shift or -shift)
					ghost.CFrame = part.CFrame * CFrame.new(off, (math.random() - 0.5) * 0.08, (math.random() - 0.5) * 0.12)
					ghost.Anchored = true
					ghost.CanCollide, ghost.CanQuery, ghost.CanTouch = false, false, false
					ghost.CastShadow = false
					ghost.Material = Enum.Material.Neon
					if layer == 1 then
						ghost.Color = (math.random() < 0.5) and pink or col
					else
						ghost.Color = cyan
					end
					ghost.Transparency = 0.2 + math.random() * 0.35
					TweenService:Create(ghost, TweenInfo.new(flick, Enum.EasingStyle.Linear), { Transparency = 1 }):Play()
				end
			end
		end
		Debris:AddItem(folder, 0.55)
	end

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
		local life = math.clamp(tonumber(CFG.TrailLife) or 0.9, 0.3, 3)
		local col2 = getVisualColor(0.35, "TrailColor")
		local base = hrp.CFrame
		local spin = math.rad(math.random(160, 280))

		-- Основной заострённый осколок: поднимается, вращается и тает.
		local main = Instance.new("Part", p3Folder)
		main.Size = Vector3.new(0.34, 1.25, 0.34)
		main.Anchored, main.CanCollide, main.CanQuery = true, false, false
		main.CanTouch, main.CastShadow = false, false
		main.Material = Enum.Material.Neon
		main.Color = col
		main.Transparency = 0.05
		local startPos = base:PointToWorldSpace(Vector3.new((math.random() - 0.5) * 2.2, (math.random() - 0.5) * 1.4, 1.5))
		main.CFrame = CFrame.new(startPos) * CFrame.Angles(math.rad(math.random(-40, 40)), math.rad(math.random(0, 360)), math.rad(math.random(-40, 40)))
		TweenService:Create(main, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.05, 1.9, 0.05),
			CFrame = main.CFrame * CFrame.new(0, 1.1, 0) * CFrame.Angles(0, spin, 0),
			Transparency = 1,
		}):Play()
		Debris:AddItem(main, life + 0.1)

		-- Мелкие искры-осколки вокруг, разлетаются и крутятся.
		for i = 1, 3 do
			local spark = Instance.new("Part", p3Folder)
			local s = 0.09 + math.random() * 0.1
			spark.Size = Vector3.new(s, s * 2.1, s)
			spark.Anchored, spark.CanCollide, spark.CanQuery = true, false, false
			spark.CanTouch, spark.CastShadow = false, false
			spark.Material = Enum.Material.Neon
			spark.Color = (i % 2 == 0) and col2 or col
			spark.Transparency = 0.1
			local off = Vector3.new((math.random() - 0.5) * 2.6, (math.random() - 0.4) * 1.4, 1.2 + math.random() * 0.8)
			spark.CFrame = CFrame.new(base:PointToWorldSpace(off))
				* CFrame.Angles(math.rad(math.random(-50, 50)), math.rad(math.random(0, 360)), math.rad(math.random(-50, 50)))
			TweenService:Create(spark, TweenInfo.new(life * 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = spark.CFrame * CFrame.new(off.X * 0.4, 0.8 + math.random() * 0.8, 0)
					* CFrame.Angles(0, spin * (i % 2 == 0 and -1 or 1), 0),
				Transparency = 1,
			}):Play()
			Debris:AddItem(spark, life * 0.7 + 0.05)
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
		local col = getVisualColor(0, "JumpCircleColor")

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
	addCard(tabChar, "Аура", "Flame Aura, Ореон, кристаллы, энергосфера, орбы, Saiyan, Last Stand, Cold Era или Щит — тип выбирается в настройках.", "Aura", rebuildCharP3FX)
	addCard(tabChar, "Поток", "Энергетические линии, идущие от рук и ног.", "LimbFlow", function()
		rebuildCharP3FX()
		if _G.ClearSightRebuildP12 then _G.ClearSightRebuildP12() end
	end)
	addCard(tabChar, "Эффекты под ногами", "Кольцо, пульс земли, снежинка, Ambient-вихрь или Воронка пустоты — тип выбирается в настройках.", "BottomCircle")

	-- Цикл рендера Части 3 (с защитой от лишних записей при выключенных модулях)
	local p3Active = {flame = false, oreon = false, bottom = false, snow = false, last = false, void = false}

	ClearSight.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local auraCol = getVisualColor(0, "AuraColor")
		local auraCol2 = getVisualColor(0.35, "AuraColor")
		local trailCol = getVisualColor(0, "TrailColor")
		local trailCol2 = getVisualColor(0.35, "TrailColor")
		local bottomCol = getVisualColor(0, "BottomColor")
		local bottomCol2 = getVisualColor(0.35, "BottomColor")
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		-- Обновление цвета эмиттеров и Потока
		if #charFxObjects > 0 then
			for _, obj in ipairs(charFxObjects) do
				if obj and obj.Parent and (obj:IsA("ParticleEmitter") or obj:IsA("Trail")) then
					-- Пламя Flame Aura — свой цвет ауры, остальное — шлейфы/поток.
					local n = obj.Name
					if n == "ClearSightAuraSnow" then
						-- Cold Era: бело-ледяной градиент сохраняется.
						obj.Color = ColorSequence.new(Color3.fromRGB(226, 244, 255), auraCol)
					elseif n == "ClearSightAuraStream" or n == "ClearSightAuraSparks" then
						-- Saiyan без своего цвета — золотой градиент, как у кольца.
						if (CFG.AuraColor == nil or CFG.AuraColor == "") and not CFG.RainbowMode then
							obj.Color = ColorSequence.new(Color3.fromRGB(255, 196, 64), Color3.fromRGB(255, 236, 150))
						else
							obj.Color = ColorSequence.new(auraCol)
						end
					elseif n == "ClearSightFlameEmitter" or n == "ClearSightFlameSparks"
						or n:sub(1, 14) == "ClearSightAura" then
						obj.Color = ColorSequence.new(auraCol)
					else
						obj.Color = ColorSequence.new(trailCol, trailCol2)
					end
				end
			end
		end

		-- 1. Flame Aura / Saiyan: вращающееся кольцо энергии у ног.
		if CFG.Aura and (CFG.AuraType == "Flame Aura" or CFG.AuraType == "Saiyan") and hrp then
			p3Active.flame = true
			local saiyan = CFG.AuraType == "Saiyan"
			local center = hrp.Position
			local scale = math.clamp((CFG.AuraScale or 100) / 100, 0.5, 2)
			local speed = math.clamp((CFG.AuraSpeed or 100) / 100, 0.2, 3)
			local colA = saiyan and (CFG.AuraColor == "" and not CFG.RainbowMode
				and Color3.fromRGB(255, 196, 64) or auraCol) or auraCol
			local colB = saiyan and (CFG.AuraColor == "" and not CFG.RainbowMode
				and Color3.fromRGB(255, 236, 150) or auraCol2) or auraCol2
			local radius = (saiyan and 1.7 or 2.0) * scale
			for i, tongue in ipairs(flameRing) do
				local ang = (i - 1) / #flameRing * math.pi * 2 + now * (saiyan and 2.6 or 1.9) * speed
				local h = saiyan
					and (1.0 + math.sin(now * 6 + i * 1.1) * 0.28)
					or (0.7 + math.sin(now * 4.4 + i * 0.9) * 0.35)
				tongue.Size = Vector3.new((saiyan and 0.24 or 0.34) * scale, h * scale, (saiyan and 0.24 or 0.34) * scale)
				tongue.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * radius, -2.55 + h * 0.5, math.sin(ang) * radius))
					* CFrame.Angles(math.rad(saiyan and -6 or -16), -ang, math.rad(saiyan and 4 or 10))
				tongue.Color = (i % 2 == 0) and colA or colB
				tongue.Transparency = saiyan and 0.28 or 0.12
			end
			local coreD = (saiyan and 1.4 or 0.9) * scale
			flameCore.Size = Vector3.new(coreD, coreD * 0.6, coreD)
			flameCore.CFrame = CFrame.new(center + Vector3.new(0, -2.62, 0))
			flameCore.Color = colB
			flameCore.Transparency = saiyan and 0.4 or 0.72
		elseif p3Active.flame then
			p3Active.flame = false
			for _, tongue in ipairs(flameRing) do tongue.Transparency = 1 end
			flameCore.Transparency = 1
		end

		-- 2. Аура «Ореон» / Last Stand: звёзды и угли вокруг торса.
		if CFG.Aura and (CFG.AuraType == "Ореон" or CFG.AuraType == "Last Stand") and hrp then
			p3Active.oreon = true
			local last = CFG.AuraType == "Last Stand"
			local center = hrp.Position
			local pts = {}
			local aScale = (CFG.AuraScale or 100) / 100
			local aSpeed = (CFG.AuraSpeed or 100) / 100
			for i = 1, OREON_COUNT do
				local ang = (i - 1) / OREON_COUNT * math.pi * 2 + now * (last and 1.6 or 1.1) * aSpeed
				local r = last
					and (2.1 + math.sin(now * 2.2 + i) * 0.35) * aScale
					or (3.4 + math.sin(now * 2.5 + i * 1.7) * 0.55) * aScale
				local y = last
					and (0.2 + math.sin(now * 3.1 + i * 1.4) * 1.3) * aScale
					or math.cos(now * 2.0 + i * 1.3) * 1.6 * aScale
				pts[i] = center + Vector3.new(math.cos(ang) * r, y, math.sin(ang) * r)
				oreonStars[i].CFrame = CFrame.new(pts[i])
				oreonStars[i].Color = last and auraCol2 or auraCol
				oreonStars[i].Transparency = last and 0.15 or 0.05
			end
			if last then
				for i = 1, OREON_COUNT do oreonLinks[i].Transparency = 1 end
			else
				for i = 1, OREON_COUNT do
					local nxt = pts[(i % OREON_COUNT) + 1]
					local cur = pts[i]
					oreonLinks[i].Size = Vector3.new(0.05, 0.05, (nxt - cur).Magnitude)
					oreonLinks[i].CFrame = CFrame.lookAt((cur + nxt) / 2, nxt)
					oreonLinks[i].Color = auraCol2
					oreonLinks[i].Transparency = 0.35
				end
			end
		elseif p3Active.oreon then
			p3Active.oreon = false
			for i = 1, OREON_COUNT do
				oreonStars[i].Transparency = 1
				oreonLinks[i].Transparency = 1
			end
		end

		-- 2.1 Last Stand: пульс, расходящийся от торса.
		if CFG.Aura and CFG.AuraType == "Last Stand" and hrp then
			p3Active.last = true
			local lScale = math.clamp((CFG.AuraScale or 100) / 100, 0.5, 2)
			local lSpeed = math.clamp((CFG.AuraSpeed or 100) / 100, 0.2, 3)
			local center = hrp.Position + Vector3.new(0, 0.2 * lScale, 0)
			for ring = 1, 2 do
				local phase = (now * 0.75 * lSpeed + (ring - 1) * 0.5) % 1
				local rad = (0.7 + phase * 4.2) * lScale
				local edge = 2 * math.pi * rad / LAST_PULSE_COUNT * 1.12
				for i = 1, LAST_PULSE_COUNT do
					local p = lastPulse[(ring - 1) * LAST_PULSE_COUNT + i]
					local ang = (i - 1) / LAST_PULSE_COUNT * math.pi * 2 + now * 0.5 * lSpeed
					p.Size = Vector3.new(0.16 * lScale, 0.05, edge)
					p.CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad))
						* CFrame.Angles(0, -ang, 0)
					p.Color = (ring == 1) and auraCol or auraCol2
					p.Transparency = 0.1 + phase * 0.8
				end
			end
		elseif p3Active.last then
			p3Active.last = false
			for _, p in ipairs(lastPulse) do p.Transparency = 1 end
		end

		-- 2.2 Аура «Щит»: сфера ForceField и вращающийся шестигранный каркас.
		if CFG.Aura and CFG.AuraType == "Щит" and hrp then
			shieldActive = true
			local sScale = math.clamp((CFG.AuraScale or 100) / 100, 0.5, 2)
			local sSpeed = math.clamp((CFG.AuraSpeed or 100) / 100, 0.2, 3)
			local active = 0
			if hum then
				if hum.MoveDirection.Magnitude > 0.1 then active = active + 0.6 end
				if hum:GetState() == Enum.HumanoidStateType.Jumping
					or hum:GetState() == Enum.HumanoidStateType.Freefall then
					active = active + 0.4
				end
			end
			active = math.clamp(active, 0, 1)
			local center = hrp.Position + Vector3.new(0, 0.35 * sScale, 0)
			local radius = 3.0 * sScale
			local pulse = 0.5 + math.sin(now * 3.2 * sSpeed) * 0.5
			shieldSphere.Size = Vector3.new(radius * 2, radius * 2, radius * 2)
			shieldSphere.CFrame = CFrame.new(center)
			shieldSphere.Color = auraCol
			shieldSphere.Transparency = 0.88 - active * 0.16 - pulse * 0.03
			for i, rib in ipairs(shieldRibs) do
				local ring = (i - 1) % 3
				local ang = math.floor((i - 1) / 3) / 6 * math.pi * 2 + now * (0.55 + ring * 0.12) * sSpeed
				local tilt = CFrame.Angles(
					ring == 0 and 0 or (ring == 1 and math.rad(62) or math.rad(-62)), 0, 0)
				local edgeLen = radius * 1.02
				local apothem = radius * 0.866
				rib.Size = Vector3.new(0.07 * sScale, 0.07 * sScale, edgeLen)
				rib.CFrame = CFrame.new(center) * tilt * CFrame.Angles(0, ang, 0)
					* CFrame.new(0, 0, apothem) * CFrame.Angles(0, math.rad(90), 0)
				rib.Color = (ring == 1) and auraCol2 or auraCol
				rib.Transparency = 0.2 - active * 0.1
			end
		elseif shieldActive then
			shieldActive = false
			shieldSphere.Transparency = 1
			for _, rib in ipairs(shieldRibs) do rib.Transparency = 1 end
		end

		-- 3. Bottom: «Кольцо» или Ambient-вихрь. Пульс земли рисуется отдельно.
		if CFG.BottomCircle and (CFG.BottomType == "Кольцо" or CFG.BottomType == "Ambient") and hrp then
			p3Active.bottom = true
			local ambient = CFG.BottomType == "Ambient"
			local scale = math.clamp((CFG.VfxScale or 100) / 100, 0.5, 2)
			local targetGround
			if ambient then
				bottomRay.FilterDescendantsInstances = {char, vFolder}
				local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -16, 0), bottomRay)
				targetGround = (hit and hit.Position or (hrp.Position - Vector3.new(0, 2.92, 0))) + Vector3.new(0, 0.06, 0)
			else
				targetGround = Vector3.new(hrp.Position.X, hrp.Position.Y - 2.92, hrp.Position.Z)
			end
			if (targetGround - bottomPos).Magnitude > 40 then
				bottomPos = targetGround
			else
				bottomPos = bottomPos:Lerp(targetGround, math.clamp(dt * 14, 0, 1))
			end

			if ambient then
				local rot = now * 0.65
				for arm = 0, 2 do
					for i = 1, 8 do
						local seg = bottomRing[arm * 8 + i]
						local tt = i / 8
						local ang = arm * (math.pi * 2 / 3) + tt * 2.1 + rot
						local r = (0.7 + tt * 2.8) * scale
						seg.Size = Vector3.new(0.22 * scale, 0.05, 0.9 * scale)
						seg.CFrame = CFrame.new(bottomPos + Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r))
							* CFrame.Angles(0, -ang + math.pi / 2, 0)
						seg.Color = (i % 2 == 0) and bottomCol or bottomCol2
						seg.Transparency = 0.08 + tt * 0.42
					end
				end
				local coreD = 2.1 * scale
				bottomDisk.Size = Vector3.new(0.03, coreD, coreD)
				bottomDisk.CFrame = CFrame.new(bottomPos - Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
				bottomDisk.Color = bottomCol2
				bottomDisk.Transparency = 0.55
				bottomLight.Brightness = 1.3 + math.sin(now * 2.4) * 0.25
				bottomLight.Color = bottomCol
				bottomLight.Range = 9 * scale
			else
				local rad = 3.1 + math.sin(now * 3) * 0.15
				local segLen = 2 * math.pi * rad / BOTTOM_SEGS * 1.08
				for i, seg in ipairs(bottomRing) do
					local ang = (i - 1) / BOTTOM_SEGS * math.pi * 2 + now * 0.8
					seg.Size = Vector3.new(0.16, 0.05, segLen)
					seg.CFrame = CFrame.new(bottomPos) * CFrame.Angles(0, ang, 0) * CFrame.new(rad, 0, 0)
					seg.Color = bottomCol
					seg.Transparency = 0.1
				end
				bottomDisk.Size = Vector3.new(0.03, rad * 1.95, rad * 1.95)
				bottomDisk.CFrame = CFrame.new(bottomPos - Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
				bottomDisk.Color = bottomCol2
				bottomDisk.Transparency = 0.78
				bottomLight.Brightness = 0
			end
		elseif p3Active.bottom then
			p3Active.bottom = false
			for _, seg in ipairs(bottomRing) do seg.Transparency = 1 end
			bottomDisk.Transparency = 1
			bottomLight.Brightness = 0
		end

		-- 3.1 Bottom «Снежинка»: вращающаяся плоская снежинка под ногами.
		if CFG.BottomCircle and CFG.BottomType == "Снежинка" and hrp then
			p3Active.snow = true
			local targetGround = Vector3.new(hrp.Position.X, hrp.Position.Y - 2.92, hrp.Position.Z)
			if (targetGround - snowPos).Magnitude > 40 then
				snowPos = targetGround
			else
				snowPos = snowPos:Lerp(targetGround, math.clamp(dt * 14, 0, 1))
			end
			local scale = math.clamp((CFG.VfxScale or 100) / 100, 0.5, 2)
			local rot = now * 0.55
			local base = CFrame.new(snowPos)
			local rayLen = 2.9 * scale
			for i, ray in ipairs(snowRays) do
				local ang = (i - 1) / 6 * math.pi * 2 + rot
				ray.Size = Vector3.new(0.16 * scale, 0.05, rayLen)
				ray.CFrame = base * CFrame.Angles(0, ang, 0)
					* CFrame.new(rayLen / 2, 0, 0) * CFrame.Angles(0, math.pi / 2, 0)
				ray.Color = bottomCol
				ray.Transparency = 0.08
				for b = 1, 2 do
					local branch = snowBranches[(i - 1) * 2 + b]
					local tilt = (b == 1 and 1 or -1) * math.rad(46)
					local r = 1.65 * scale
					local len = 0.9 * scale
					branch.Size = Vector3.new(0.12 * scale, 0.04, len)
					branch.CFrame = base * CFrame.Angles(0, ang, 0)
						* CFrame.new(r, 0, 0) * CFrame.Angles(0, math.pi / 2 - tilt, 0)
					branch.Color = bottomCol2
					branch.Transparency = 0.12
				end
			end
			local coreD = 1.2 * scale
			snowCore.Size = Vector3.new(0.05, coreD, coreD)
			snowCore.CFrame = base * CFrame.Angles(0, rot, math.rad(90))
			snowCore.Color = bottomCol
			snowCore.Transparency = 0.05
		elseif p3Active.snow then
			p3Active.snow = false
			for _, p in ipairs(snowRays) do p.Transparency = 1 end
			for _, p in ipairs(snowBranches) do p.Transparency = 1 end
			snowCore.Transparency = 1
		end

		-- 3.2 Bottom «Воронка пустоты»: тёмный диск, кромка и спиральные осколки.
		if CFG.BottomCircle and CFG.BottomType == "Воронка пустоты" and hrp then
			p3Active.void = true
			local scale = math.clamp((CFG.VfxScale or 100) / 100, 0.5, 2)
			voidRay.FilterDescendantsInstances = {char, vFolder}
			local hit = workspace:Raycast(hrp.Position, Vector3.new(0, -16, 0), voidRay)
			local targetGround = (hit and hit.Position or (hrp.Position - Vector3.new(0, 2.92, 0))) + Vector3.new(0, 0.05, 0)
			if (targetGround - voidPos).Magnitude > 40 then
				voidPos = targetGround
			else
				voidPos = voidPos:Lerp(targetGround, math.clamp(dt * 14, 0, 1))
			end
			local rimR = 2.7 * scale
			local rimLen = 2 * math.pi * rimR / #voidRim * 1.06
			for i, seg in ipairs(voidRim) do
				local ang = (i - 1) / #voidRim * math.pi * 2 + now * 0.8
				seg.Size = Vector3.new(0.2 * scale, 0.05, rimLen)
				seg.CFrame = CFrame.new(voidPos) * CFrame.Angles(0, ang, 0) * CFrame.new(rimR, 0, 0)
				seg.Color = (i % 2 == 0) and bottomCol or bottomCol2
				seg.Transparency = 0.08 + math.sin(now * 3 + i * 0.7) * 0.05
			end
			voidDisk.Size = Vector3.new(0.04, 4.9 * scale, 4.9 * scale)
			voidDisk.CFrame = CFrame.new(voidPos - Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
			voidDisk.Color = Color3.fromRGB(8, 8, 14)
			voidDisk.Transparency = 0.25
			for i, shard in ipairs(voidShards) do
				local phase = (now * 0.55 + (i - 1) / #voidShards) % 1
				local r = (2.5 - phase * 2.15) * scale
				local ang = i * (math.pi * 2 / #voidShards) + phase * math.pi * 6 + now * 0.4
				local y = 0.25 + math.sin(phase * math.pi) * 0.7 * scale
				local sz = (0.22 * scale) * (1 - phase * 0.85)
				shard.Size = Vector3.new(sz, sz, sz)
				shard.CFrame = CFrame.new(voidPos + Vector3.new(math.cos(ang) * r, y, math.sin(ang) * r))
					* CFrame.Angles(now * 2 + i, now * 1.3 + i, 0)
				shard.Color = bottomCol
				shard.Transparency = 0.1 + phase * 0.75
			end
		elseif p3Active.void then
			p3Active.void = false
			voidDisk.Transparency = 1
			for _, seg in ipairs(voidRim) do seg.Transparency = 1 end
			for _, shard in ipairs(voidShards) do shard.Transparency = 1 end
		end

		-- 4. Спавн Trail «Силуэт» и «Кристаллы» при движении
		local isMoving = hum and hum.MoveDirection.Magnitude > 0.1
		if isMoving and hrp and char then
			if CFG.Trail and CFG.TrailType == "Силуэт" and (now - lastSilhouetteTime >= 0.14) then
				lastSilhouetteTime = now
				spawnSilhouette(char, trailCol)
			end
			if CFG.Trail and CFG.TrailType == "Кристаллы" and (now - lastCrystalTime >= 0.1) then
				lastCrystalTime = now
				spawnCrystalShard(hrp, trailCol)
			end
			if CFG.Trail and CFG.TrailType == "Глитч" and (now - lastGlitchTime >= 0.09) then
				lastGlitchTime = now
				spawnGlitch(char, trailCol)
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
	_G.ClearSightPart3Unload = function()
		clearCharP3FX()
	end
	_G.ClearSightRebuildP3FX = rebuildCharP3FX
end
ClearSightPart3Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 4: CONSTELLATIONS, PARTICLES (ДОЛЛАР/БИНАРНЫЙ КОД V1-V2), SKYBOX, TARGET ESP (ОСКОЛКИ), HITBOX, HITEFFECT
-- ==========================================
local function ClearSightPart4Build()
	CFG.CustomSkybox = CFG.CustomSkybox or false
	CFG.ShadersPro = CFG.ShadersPro or false
	CFG.TargetEspShards = CFG.TargetEspShards or false
	CFG.Hitboxes = CFG.Hitboxes or false
	CFG.HitEffectMyHits = CFG.HitEffectMyHits or false

	local p4Folder = Instance.new("Folder", vFolder)
	p4Folder.Name = "ClearSightPart4FX"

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
	-- Перенесены в ClearSightPart9Particles.
	-- ==========================================

	-- ==========================================
	-- 3. SKYBOX (СВОЁ НЕБО ПО ID), ОТДЕЛЬНОЕ ОСВЕЩЕНИЕ И SHADERS
	-- ==========================================
	local customSkyboxId = CFG.SkyboxId or "rbxassetid://159454299"
	local skyboxInstance = nil
	local dofEffect = Lighting:FindFirstChild("ClearSightDOF") or Instance.new("DepthOfFieldEffect", Lighting)
	dofEffect.Name = "ClearSightDOF"
	dofEffect.FarIntensity = 0.22
	dofEffect.FocusDistance = 28
	dofEffect.InFocusRadius = 35
	dofEffect.Enabled = false

	local sunRaysEffect = Lighting:FindFirstChild("ClearSightSunRays") or Instance.new("SunRaysEffect", Lighting)
	sunRaysEffect.Name = "ClearSightSunRays"
	sunRaysEffect.Intensity = 0.12
	sunRaysEffect.Spread = 0.85
	sunRaysEffect.Enabled = false

	local DEFAULT_AMBIENT = Lighting.Ambient
	local DEFAULT_OUTDOOR = Lighting.OutdoorAmbient
	local DEFAULT_BRIGHTNESS = Lighting.Brightness

	local function resolveSkyAsset(raw)
		return ClearSight.resolveAsset(raw) or "rbxassetid://159454299"
	end

	local function updateSkyboxAndLighting()
		if CFG.CustomSkybox then
			if not skyboxInstance or not skyboxInstance.Parent then
				skyboxInstance = Lighting:FindFirstChild("ClearSightUserSkybox") or Instance.new("Sky", Lighting)
				skyboxInstance.Name = "ClearSightUserSkybox"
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
			-- уберёт свой ClearSightCustomSky, иначе в Lighting два Sky.
			if type(_G.ClearSightReapplySpace) == "function" then _G.ClearSightReapplySpace() end
		else
			if skyboxInstance and skyboxInstance.Parent then
				skyboxInstance:Destroy()
				skyboxInstance = nil
			end
			-- Skybox выключен: небо SpaceNight (если активен) нужно вернуть.
			if CFG.SpaceNight and type(_G.ClearSightReapplySpace) == "function" then
				_G.ClearSightReapplySpace()
			end
		end

		-- Цвет мира владеет Ambient/Outdoor/Brightness, пока включён.
		if not CFG.WorldColor then
			Lighting.Ambient = DEFAULT_AMBIENT
			Lighting.OutdoorAmbient = DEFAULT_OUTDOOR
			Lighting.Brightness = DEFAULT_BRIGHTNESS
		end

		dofEffect.Enabled = CFG.ShadersPro
		sunRaysEffect.Enabled = CFG.ShadersPro
	end
	_G.ClearSightReapplySkybox = updateSkyboxAndLighting

	-- Skybox ID задаётся только в настройках (···) карточки SkyBox.
	_G.ClearSightSetSkyboxId = function(raw)
		customSkyboxId = raw
		CFG.SkyboxId = raw
		if CFG.CustomSkybox then updateSkyboxAndLighting() end
		saveConfig()
	end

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
		local col = getVisualColor(0, "HitEffectColor")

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
	addCard(tabWorld, "SkyBox", "Своё небо по ID или пути — значение задаётся в настройках (···), на все 6 граней.", "CustomSkybox", updateSkyboxAndLighting)
	addCard(tabWorld, "Shaders", "Улучшает картинку мира: размытие фона и солнечные лучи.", "ShadersPro", updateSkyboxAndLighting)

	addCard(tabCombat, "Hitbox", "Отрисовка полупрозрачных хитбоксов на всех игроках и NPC.", "Hitboxes", function(on)
		if not on then clearAllHitboxes() end
		if on then refreshTrackedModels() end
	end)
	addCard(tabCombat, "HitEffect", "Исправленный эффект попадания и урона только от ваших атак.", "HitEffectMyHits", function(on) if on then refreshTrackedModels() end end)

	-- ==========================================
	-- ГЛАВНЫЙ ЦИКЛ ЧАСТИ 4
	-- ==========================================
	local p4State = {constellations = false, particles = false, targetShards = false}

	ClearSight.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local col = getVisualColor()
		local tgtCol = getVisualColor(0, "TargetEspColor")
		local tgtCol2 = getVisualColor(0.35, "TargetEspColor")
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")

		-- 1. Партиклы, текстовые частицы и созвездия — в ClearSightPart9Particles.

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

		if CFG.ESP and CFG.TargetEspShards and bestTarget and bestTarget.Parent then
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
					shard.Color = (i % 2 == 0) and tgtCol or tgtCol2
					shard.Transparency = outer and 0.08 or 0.2
					shard.Size = Vector3.new(0.22, (outer and 0.75 or 0.5) * pulse, 0.42)
				end

				targetDisplayAnchor.CFrame = CFrame.new(center)
				targetDisplayGui.Enabled = true
				tdStroke.Color = tgtCol
				tdName.Text = bestTarget.Name

				local distStuds = hrp and math.floor((center - hrp.Position).Magnitude) or 0
				tdInfo.Text = string.format("HP: %d/%d  ·  %d studs", math.ceil(tHum.Health), math.ceil(tHum.MaxHealth), distStuds)

				local equippedTool = bestTarget:FindFirstChildOfClass("Tool")
				tdTool.Text = "Оружие: " .. (equippedTool and equippedTool.Name or "Нет")
				tdTool.TextColor3 = tgtCol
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
								if CFG.Hitmarker and _G.ClearSightTriggerHitmarker then _G.ClearSightTriggerHitmarker() end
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
	_G.ClearSightPart4Unload = function()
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
ClearSightPart4Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 5: MISC (WALL HOP, РАСТЯЖЕНИЕ ЭКРАНА, ANTIFLING, МАШИНА, ГРАФФИТИ, ЭМОЦИИ)
-- ==========================================
local function ClearSightPart5Build()
	local tabMisc = tabs["Разное"] or createTab("Разное", "")

	CFG.WallHop = CFG.WallHop or false
	CFG.Antifling = CFG.Antifling or false
	CFG.ScreenStretch = CFG.ScreenStretch or false
	CFG.SpawnCar = CFG.SpawnCar or false
	CFG.GraffitiMode = CFG.GraffitiMode or false
	CFG.PlayerTeleport = CFG.PlayerTeleport or false
	CFG.PlayerTpSpeed = math.clamp(tonumber(CFG.PlayerTpSpeed) or 32, 16, 100)

	local p5Folder = Instance.new("Folder", vFolder)
	p5Folder.Name = "ClearSightPart5Misc"

	local STRETCH_RATIO = CFG.StretchRatio or 0.72
	local CAR_SPEED = CFG.CarSpeed or 95
	local GRAFFITI_ID = CFG.GraffitiId or "rbxassetid://6882765159"

	-- Настоящее растяжение 4:3 через матрицу камеры. Базис нормализуется
	-- перед умножением, поэтому матрица не накапливается между кадрами.
	local STRETCH_NAME = "ClearSightScreenStretch"
	local stretchBound = false

	local function stretchRender()
		if not CFG.ScreenStretch or not camera then return end
		local cf = camera.CFrame
		local base = CFrame.fromMatrix(cf.Position, cf.XVector.Unit, cf.YVector.Unit, cf.ZVector.Unit)
		camera.CFrame = base * CFrame.new(0, 0, 0, 1, 0, 0, 0, STRETCH_RATIO, 0, 0, 0, 1)
	end

	local function setStretch(on)
		if on and not stretchBound then
			RunService:BindToRenderStep(STRETCH_NAME, Enum.RenderPriority.Camera.Value + 2, stretchRender)
			stretchBound = true
		elseif not on and stretchBound then
			RunService:UnbindFromRenderStep(STRETCH_NAME)
			stretchBound = false
		end
	end
	setStretch(CFG.ScreenStretch)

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
			if ClearSight.afkConn then return end
			local vu = game:GetService("VirtualUser")
			ClearSight.afkConn = player.Idled:Connect(function()
				pcall(function()
					local cf = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CFrame.new()
					vu:Button2Down(Vector2.new(0, 0), cf)
					task.wait(0.1)
					vu:Button2Up(Vector2.new(0, 0), cf)
				end)
			end)
		elseif ClearSight.afkConn then
			pcall(function() ClearSight.afkConn:Disconnect() end)
			ClearSight.afkConn = nil
		end
	end

	-- Spectate: список живих игроков, N — следующий, после последнего — к себе.
	local specList, specIndex, specSubject, specCheckAt = {}, 0, nil, 0

	local function specStop()
		specSubject = nil
		specIndex = 0
		_G.ClearSightSpectating = false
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
		_G.ClearSightSpectating = true
		if camera then camera.CameraSubject = h end
	end

	-- Кнопки «Далее» / «К себе» в гире карточки Spectate.
	_G.ClearSightSpectateNext = function()
		if not CFG.Spectate then
			CFG.Spectate = true
			refreshAllCards()
		end
		specNext(1)
	end
	_G.ClearSightSpectateStop = function()
		if CFG.Spectate then
			CFG.Spectate = false
			refreshAllCards()
			saveConfig()
		end
		specStop()
	end
	-- Наблюдение за конкретным игроком из списка в настройках (···).
	_G.ClearSightSpectateTo = function(plr)
		if not plr or plr == player then return end
		local h = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then
			showToast("Игрок недоступен", false)
			return
		end
		if not CFG.Spectate then
			CFG.Spectate = true
			refreshAllCards()
		end
		table.clear(specList)
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player and p.Character then
				local ph = p.Character:FindFirstChildOfClass("Humanoid")
				if ph and ph.Health > 0 then specList[#specList + 1] = p end
			end
		end
		for i, p in ipairs(specList) do
			if p == plr then specIndex = i break end
		end
		specSubject = plr
		_G.ClearSightSpectating = true
		if camera then camera.CameraSubject = h end
	end

	-- ==========================================
	-- ТЕЛЕПОРТ К ИГРОКАМ (ПЛАВНЫЙ РЫВОК, АНТИЧИТ-СКОРОСТЬ)
	-- ==========================================
	local playerTpTarget = nil

	local function stopPlayerTp(silent)
		local hadTarget = playerTpTarget ~= nil
		playerTpTarget = nil
		_G.ClearSightTeleporting = false
		if hadTarget and not silent then showToast("Телепорт остановлен", false) end
	end

	local function liveRootOf(plr)
		local char = plr and plr.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum and hum.Health > 0 then return root end
		return nil
	end

	_G.ClearSightTeleportTo = function(plr)
		if not plr or plr == player then return end
		if not liveRootOf(plr) then
			showToast("Игрок недоступен", false)
			return
		end
		local myChar = player.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not myRoot or not myHum or myHum.Health <= 0 then
			showToast("Персонаж не найден", false)
			return
		end
		if not CFG.PlayerTeleport then
			CFG.PlayerTeleport = true
			refreshAllCards()
		end
		playerTpTarget = plr
		_G.ClearSightTeleporting = true
		showToast("Телепорт к " .. (plr.DisplayName or plr.Name), true)
	end

	_G.ClearSightTeleportStop = function()
		stopPlayerTp(false)
	end

	ClearSight.tick(function(dt)
		if not isAlive then return end
		if not CFG.PlayerTeleport then
			if playerTpTarget then stopPlayerTp(true) end
			return
		end
		if not playerTpTarget then return end

		local myChar = player.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
		if not myRoot or not myHum or myHum.Health <= 0 then
			stopPlayerTp(true)
			return
		end
		local targetRoot = liveRootOf(playerTpTarget)
		if not targetRoot then
			local targetName = playerTpTarget.DisplayName or playerTpTarget.Name
			stopPlayerTp(true)
			showToast("Цель недоступна: " .. targetName, false)
			return
		end
		local delta = targetRoot.Position - myRoot.Position
		local dist = delta.Magnitude
		local stopDist = 4.5
		if dist <= stopDist then
			stopPlayerTp(true)
			showToast("Телепорт: на месте", true)
			return
		end
		local speed = math.clamp(tonumber(CFG.PlayerTpSpeed) or 32, 16, 100)
		-- Если включён «Тихий мувмент», не превышаем и его порог скорости.
		if CFG.ACBypass and CFG.ACSafeMove then
			speed = math.min(speed, math.clamp(tonumber(CFG.ACSafeSpeed) or 32, 16, 100))
		end
		local stepDist = math.min(dist - stopDist, speed * math.min(dt or 0, 0.1))
		if stepDist > 0 then
			myRoot.CFrame = myRoot.CFrame + delta.Unit * stepDist
			myRoot.AssemblyLinearVelocity = Vector3.zero
		end
	end)

	-- ==========================================
	-- 2. БЫСТРЫЙ ДАЛЬНИЙ РЫВОК ВПЕРЁД [Клавиша Q]
	-- ==========================================
	local superDashBusy = false
	local function triggerSuperDash()
		if not CFG.Dash or superDashBusy then return end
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
	_G.ClearSightAntiflingRestore = restoreCollide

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
		-- Во время удара битой (_G.ClearSightImpactLock) скорость наша: не гасим.
		local linVel = myHrp.AssemblyLinearVelocity
		local angVel = myHrp.AssemblyAngularVelocity
		if not _G.ClearSightImpactLock and (angVel.Magnitude > 85 or linVel.Magnitude > 280) then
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
			player.Character:SetAttribute("ClearSightCarActive", false)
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

		char:SetAttribute("ClearSightCarActive", true)
		carModel = Instance.new("Folder", p5Folder)
		carModel.Name = "ClearSightCyberCar"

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
	_G.ClearSightPlacedGraffiti = _G.ClearSightPlacedGraffiti or {}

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
		sticker.Name = "ClearSightGraffiti"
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
		local cleanId = ClearSight.resolveAsset(GRAFFITI_ID)
		if not cleanId then
			showToast("Стикер: файл не читается", false)
			cleanId = GRAFFITI_ID
		end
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
		caption.Text = "ClearSight  •  " .. player.DisplayName
		corner(caption, 6)

		table.insert(_G.ClearSightPlacedGraffiti, {cframe = sticker.CFrame, id = cleanId, owner = player.DisplayName})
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
		-- постэффекты в Lighting. Любое имя с префиксом ClearSight — наше.
		local n = inst
		while n and n ~= game do
			local nm = n.Name
			if nm == "CharVisualExtras" or nm:sub(1, 10) == "ClearSight" then return true end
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
		-- Чужие частицы и постэффекты: свои эффекты (prefixed ClearSight) не трогаем.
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

	_G.ClearSightOptimizeRestore = optRestore

	-- Пересборка оптимизации после смены под-галочек; мастер выключен — не делаем.
	_G.ClearSightOptReapply = function()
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

	addCard(tabMisc, "Antifling", "Не даёт рейдж-читерам выкинуть вас за карту.", "Antifling", function(on)
		if not on and _G.ClearSightAntiflingRestore then _G.ClearSightAntiflingRestore() end
	end)
addCard(tabMisc, "HP Counter", "Счётчик здоровья рядом со шкалой: точное число HP, цвет по проценту.", "HpCounter")
	addCard(tabMisc, "Растяжение экрана", "Настоящее растяжение 4:3 через матрицу камеры без потери качества.", "ScreenStretch", function(on)
		setStretch(on)
	end)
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
	-- Телепорт к игрокам: плавный рывок к выбранному игроку (выбор и скорость — в ···).
	addCard(tabMisc, "Телепорт к игрокам", "Плавный рывок к выбранному игроку как медленный рывок. Игрок и скорость (античит) — в шестерёнке (···).", "PlayerTeleport", function(on)
		if on then
			showToast("Выбери игрока в настройках (···)", true)
		else
			stopPlayerTp(true)
		end
	end)
	-- Карточка-кнопка действия: без состояния и ползунка, бинд на ПКМ работает.
	local function addActionCard(tabObj, titleText, descText, key, run)
		tabObj.count += 1
		local card = Instance.new("TextButton", tabObj.page)
		card.LayoutOrder = tabObj.count
		themeBg(card, "card")
		card.BackgroundTransparency = 0
		card.AutoButtonColor = false
		card.Text = ""
		corner(card, 10)
		local cStroke = stroke(card, THEME.stroke, 0.35, 1)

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

		local act = Instance.new("TextLabel", card)
		act.AnchorPoint = Vector2.new(1, 0)
		act.Position = UDim2.new(1, -16, 0, 16)
		act.Size = UDim2.fromOffset(52, 18)
		themeBg(act, "accent")
		act.Font = Enum.Font.GothamBold
		act.TextSize = 10
		act.TextColor3 = contrastText(THEME.accent)
		act.Text = "ЗАПУСК"
		corner(act, 9)

		_G.ClearSightCardToggles[key] = run
		-- Action-карточка: в поиске кнопка «Запуск», панель настроек не открывать.
		_G.ClearSightCardActions = _G.ClearSightCardActions or {}
		_G.ClearSightCardActions[key] = true
		_G.ClearSightCardChange = _G.ClearSightCardChange or {}
		_G.ClearSightCardChange[key] = run
		_G.ClearSightCardDesc = _G.ClearSightCardDesc or {}
		_G.ClearSightCardDesc[key] = descText
		-- Избранное: билдер action-карточки, чтобы «Паника» осталась кнопкой.
		_G.ClearSightCardBuilders = _G.ClearSightCardBuilders or {}
		_G.ClearSightCardBuilders[key] = function(tab, title, desc, k)
			addActionCard(tab, title, desc, k, run)
		end
		card:SetAttribute("ClearSightCfgKey", key)
		card.MouseButton1Click:Connect(run)
		UI.cardIndex[#UI.cardIndex + 1] = {card = card, tab = tabObj, title = titleText, desc = descText, key = key}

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
			if ClearSight.fav and ClearSight.fav.has(key) then
				star.Text = "★"
				themeText(star, "accent")
			else
				star.Text = "☆"
				themeText(star, "sub")
			end
		end
		star.MouseButton1Click:Connect(function()
			if ClearSight.fav and key then ClearSight.fav.toggle(key) end
		end)
		refreshStar()

		card.MouseEnter:Connect(function()
			themeBg(card, "cardHover")
			cStroke.Transparency = 0.15
		end)
		card.MouseLeave:Connect(function()
			themeBg(card, "card")
			cStroke.Transparency = 0.35
		end)
	end

	-- Паника: одна кнопка выгружает клиент через штатный выгрузчик.
	addActionCard(tabMisc, "Паника [ПКМ — бинд]", "Одной кнопкой выгружает клиент и чистит все эффекты, не выходя из игры.", "Panic", function()
		CFG.Panic = false
		task.defer(function()
			if type(_G.ClearSightClientUnload) == "function" then pcall(_G.ClearSightClientUnload) end
		end)
	end)
	-- Масштаб меню: значение слайдера живёт в гире карточки.
	addCard(tabMisc, "Масштаб меню", "Уменьшает окно меню для ноутбуков и маленьких экранов. Процент — в гире карточки.", "MenuScale", function()
		UI.applyMenuScale()
	end)

	addCard(tabMisc, "Звуки меню", "Щелчки при нажатиях карточек. Пресет, громкость и свой звук — в настройках (···).", "MenuSounds", function() end)

	addCard(tabMisc, "Песня меню", "Новогодняя мелодия при открытом меню. Трек, громкость и выключение — в настройках (···).", "MenuMusic", function()
		if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm(true) end
	end)

	addCard(tabMisc, "Зимнее меню", "Снежная шапка и новогодний колпак сверху меню — при перетаскивании окна снег осыпается вниз.", "WinterMenu", function()
		if ClearSight.applyWinterMenu then ClearSight.applyWinterMenu() end
	end)

	addCard(tabMisc, "Музыка", "Фоновый трек или плейлист (через запятую). Плеер на экране перетаскивается, текст песни выводится снизу — строки, интервал и включение в настройках (···).", "Music", function()
		if ClearSight.applyMusic then ClearSight.applyMusic() end
	end)

	addCard(tabMisc, "Ватермарка", "Настраивает ватермарку: аватарка, название, пинг, здоровье и высота. Всё — в гире карточки (···).", "UiVisuals", function()
		applyWatermark()
	end)

	-- Сохранённые из прошлого запуска включённые модули: поднимаем обработчики.
	if CFG.AntiAfk then task.defer(function() setAfk(true) end) end
	if CFG.Spectate then task.defer(function() specNext(1) end) end

	-- Параметры задаются только в настройках (···) своих карточек (Car / Растяжение / Граффити).
	_G.ClearSightSetCarSpeed = function(v)
		CAR_SPEED = math.clamp(v, 20, 450)
		CFG.CarSpeed = CAR_SPEED
	end
	_G.ClearSightSetStretch = function(v)
		STRETCH_RATIO = math.clamp(v, 0.4, 1.5)
		CFG.StretchRatio = STRETCH_RATIO
	end
	_G.ClearSightSetGraffitiId = function(raw)
		GRAFFITI_ID = raw
		CFG.GraffitiId = raw
		saveConfig()
	end

	-- Эмоции: тумблер включает/выключает выбранную эмоцию, выбор и стоп — в настройках (···).
	local function playSelectedEmote()
		local preset = nil
		for _, em in ipairs(EMOTE_PRESETS) do
			if em.name == CFG.EmotePreset then
				preset = em
				break
			end
		end
		if not preset then return end
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local isR6 = hum and hum.RigType == Enum.HumanoidRigType.R6
		playCatalogEmote(isR6 and preset.r6 or preset.r15, preset.name)
	end
	_G.ClearSightEmotePlay = playSelectedEmote
	_G.ClearSightEmoteStop = stopEmote

	addCard(tabMisc, "Эмоции", "Играет выбранную эмоцию каталога Roblox без покупки. Выбор и стоп — в настройках (···).", "Emotes", function(on)
		if on then
			playSelectedEmote()
		else
			stopEmote()
		end
	end)
	if CFG.Emotes then task.defer(playSelectedEmote) end

	-- Обработка клавиш Q (дальний рывок), B (Граффити) и Space (Wall Hop в цикле ниже)
	bind(UIS.InputBegan, function(inp, gpe)
		if gpe or UIS:GetFocusedTextBox() then return end
		if inp.KeyCode == resolveKeyCode(CFG.FarDashKey, Enum.KeyCode.Q) then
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

	ClearSight.tick(function()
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
			elseif _G.ClearSightSpectating then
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

		-- 3. Растяжение экрана живёт в ClearSightScreenStretch (BindToRenderStep после камеры).
	end)

	bind(player.CharacterAdded, function()
		task.wait(0.5)
		if CFG.SpawnCar then buildCar() end
	end)

	-- Новая вкладка создана ПОСЛЕ Части 1, поэтому первичный проход биндов её не покрыл.
	if type(_G.ClearSightAttachBindToCard) == "function" then
		for _, ch in ipairs(tabMisc.page:GetChildren()) do
			_G.ClearSightAttachBindToCard(ch)
		end
		bind(tabMisc.page.ChildAdded, function(ch)
			task.defer(_G.ClearSightAttachBindToCard, ch)
		end)
	end

	-- Стартовое применение сохранённого спорткара и чистая выгрузка Части 5.
	if CFG.SpawnCar and player.Character then buildCar() end
	_G.ClearSightPart5Unload = function()
		destroyCar()
		stopEmote()
		for part in pairs(savedCollide) do
			if part and part.Parent then part.CanCollide = true end
		end
		table.clear(savedCollide)
		setStretch(false)
		if _G.ClearSightSpectating then specStop() end
		stopPlayerTp(true)
		table.clear(_G.ClearSightPlacedGraffiti)
	end
end
ClearSightPart5Build()

-- ==========================================
-- ОБНОВЛЕНИЕ ЧАСТЬ 6: МУЗЫКА (СЕЙЧАС ИГРАЕТ + 3D ТЕКСТ В 1-М ЛИЦЕ + ФАЙЛЫ), ЧАТ КЛИЕНТОВ И СИНХРОНИЗАЦИЯ
-- ==========================================
local function ClearSightPart6Build()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")

	CFG.ClientSync = (CFG.ClientSync == nil) and true or CFG.ClientSync
	CFG.ChatNotifications = (CFG.ChatNotifications == nil) and true or CFG.ChatNotifications
	CFG.ChatRainbowNick = CFG.ChatRainbowNick or false
	CFG.ChatStarNick = CFG.ChatStarNick or false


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
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 10
		b.Text = text
		corner(b, 3)
		stroke(b, THEME.stroke, 0.3, 1)
		local state = initVal == true
		local function syncBtn()
			b.BackgroundColor3 = state and THEME.accent or THEME.bgBottom
			-- На светлых темах белый текст на акценте не читается: контраст считаем.
			b.TextColor3 = state and contrastText(THEME.accent) or THEME.text
		end
		syncBtn()
		UI.chatBtnSyncs = UI.chatBtnSyncs or {}
		table.insert(UI.chatBtnSyncs, syncBtn)
		b.MouseButton1Click:Connect(function()
			state = not state
			syncBtn()
			playSound(state)
			callback(state)
			saveConfig()
		end)
		return b, function(v)
			state = v == true
			syncBtn()
		end
	end

	makeChatToggleBtn("★ Звёзды", UDim2.new(1, -245, 0, 5), UDim2.fromOffset(58, 20), CFG.ChatStarNick, function(v)
		CFG.ChatStarNick = v
	end)
	local _, rgbBtnSet = makeChatToggleBtn("RGB Ник", UDim2.new(1, -182, 0, 5), UDim2.fromOffset(58, 20), CFG.ChatRainbowNick, function(v)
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
			if rgbBtnSet then rgbBtnSet(false) end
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
		local safeNick = displayNick:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		nickLbl.Text = string.format('<font color="#7D808A">[%s]</font> %s: <font color="#E6E8EE">%s</font>', timeStr, safeNick, safeText)

		if isRainbow then
			table.insert(rainbowNickLabels, nickLbl)
		end

		table.insert(chatMessages, row)

		-- Буфер: последние 100 сообщений, старые удаляем вместе с ссылкой на радугу.
		while #chatMessages > 100 do
			local oldest = table.remove(chatMessages, 1)
			if oldest and oldest.Parent then oldest:Destroy() end
		end
		for i = #rainbowNickLabels, 1, -1 do
			local lbl = rainbowNickLabels[i]
			if not lbl or not lbl.Parent then table.remove(rainbowNickLabels, i) end
		end

		task.defer(function()
			if chatLog and chatLog.Parent then
				-- Реальная высота контента, а не магическое 99999.
				chatLog.CanvasPosition = Vector2.new(0, math.max(0,
					chatLogLayout.AbsoluteContentSize.Y - chatLog.AbsoluteWindowSize.Y))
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

	local function attachIncomingChat(plr)
		-- В TextChatService входящие идут через MessageReceived: Chatted даёт дубли.
		if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then return end
		bind(plr.Chatted, function(msg)
			if plr == player then return end
			appendChatMessage(plr.DisplayName, msg, THEME.accent2, false, false, true)
		end)
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then attachIncomingChat(plr) end
	end
	bind(Players.PlayerAdded, function(plr) attachIncomingChat(plr) end)

	appendChatMessage("ClearSight System", "Чат клиентов активен. Выберите цвет ника, RGB или ★ сверху.", THEME.accent, false, true, false)

	-- ==========================================
	-- 3. СИНХРОНИЗАЦИЯ КЛИЕНТОВ
	-- Состояние визуалов уходит JSON-пакетом на релей: HTTP PUT/GET/DELETE
	-- по схеме .../rooms/<roomId>/<userId>.json. Без связи с релеем работает файловый
	-- фолбэк ClearSight/sync_<roomId>_<userId>.json на общем диске.
	-- ==========================================
	local HttpService = game:GetService("HttpService")
	local httpReq = request or http_request
		or (syn and syn.request) or (http and http.request)
	local syncJson = type(HttpService.JSONEncode) == "function"
		and type(HttpService.JSONDecode) == "function"
	-- Адрес релея зашит в код: в интерфейсе и конфиге его больше нет.
	local SYNC_URL = "https://clears-46656-default-rtdb.europe-west1.firebasedatabase.app"

	local syncedVisualsFolder = Instance.new("Folder", vFolder)
	syncedVisualsFolder.Name = "SyncedPlayersFX"

	local syncState = {}      -- [userId] = пакет
	local syncHolders = {}    -- [character] = Folder
	local syncHolderKey = {}  -- [character] = ключ пакета
	local syncSavedTrans = {} -- [character] = {inst = исходная прозрачность}
	local syncRx = 0          -- сколько пакетов принято (диагностика)
	local syncTx = 0          -- сколько пакетов отправлено по HTTP (диагностика)
	local syncLastRxAt = 0
	local jobKey16 = (tostring(game.JobId):gsub("[^%w]", "")):sub(1, 16)
	local roomId = string.format("%d_%s", game.PlaceId, jobKey16)

	local HEAD_LIST = {"Нимб", "Шляпа", "Корона", "Рога", "Ореол", "Новогодняя шапка"}
	local WING_LIST = {"Ангел", "Тьма", "Свет", "Демон", "Плащ света"}
	local TRAIL_LIST = {"Неон", "Силуэт", "Дым", "Кристаллы", "Глитч"}
	local PET_LIST = {"Смайлик", "Заяц", "Верити", "Дрон"}
	local AURA_LIST = {"Flame Aura", "Ореон", "Кристаллы", "Энергосфера", "Орбы", "Saiyan", "Last Stand", "Cold Era", "Щит"}

	local function listIndex(list, value)
		for i = 1, #list do
			if list[i] == value then return i end
		end
		return 1
	end

	local function syncRoomBase()
		return SYNC_URL .. "/rooms/" .. roomId
	end

	local function syncHttp(method, path, body)
		if not httpReq then return nil, "нет request" end
		local ok, res = pcall(httpReq, {
			Url = path,
			Method = method,
			Headers = body and { ["Content-Type"] = "application/json" } or nil,
			Body = body,
		})
		if not ok then return nil, tostring(res) end
		if type(res) ~= "table" then return nil, "пустой ответ" end
		local code = tonumber(res.StatusCode)
		if code and (code < 200 or code >= 300) then return nil, "HTTP " .. code end
		return res
	end

	local function syncEncode(packet)
		if not syncJson then return nil end
		local ok, s = pcall(HttpService.JSONEncode, HttpService, packet)
		return ok and s or nil
	end

	local function syncDecode(raw)
		if not syncJson or type(raw) ~= "string" then return nil end
		local ok, t = pcall(HttpService.JSONDecode, HttpService, raw)
		if not ok or type(t) ~= "table" then return nil end
		return t
	end

	local function hexKey(key)
		if type(CFG[key]) == "string" and CFG[key] ~= "" then return CFG[key] end
		return colorToHex(MAIN_COLOR)
	end

	local function syncBuildPacket()
		return {
			uid = player.UserId,
			ts = os.time(),
			rainbow = CFG.RainbowMode == true,
			head = CFG.Headgear == true,
			headType = tostring(CFG.HeadType or ""),
			headCol = hexKey("HeadgearColor"),
			wings = CFG.Wings == true,
			wingType = tostring(CFG.WingType or ""),
			wingsCol = hexKey("WingsColor"),
			aura = CFG.Aura == true,
			auraType = tostring(CFG.AuraType or ""),
			auraCol = hexKey("AuraColor"),
			trail = CFG.Trail == true,
			trailType = tostring(CFG.TrailType or ""),
			trailCol = hexKey("TrailColor"),
			pets = CFG.Pets == true,
			petType = tostring(CFG.PetType or ""),
			petsCol = hexKey("PetsColor"),
			chams = CFG.SelfChams == true,
			chamsCol = hexKey("SelfChamsColor"),
			stand = CFG.Stand == true,
			standCol = hexKey("StandColor"),
			bottom = CFG.BottomCircle == true,
			bottomType = tostring(CFG.BottomType or "Кольцо"),
			bottomCol = hexKey("BottomColor"),
			headless = CFG.HeadlessKorblox == true,
			model = CFG.CustomModel == true,
			modelType = tostring(CFG.ModelType or "Картофель"),
			graffiti = CFG.GraffitiMode == true,
			graffitiId = tostring(CFG.GraffitiId or ""):match("(%d+)%s*$") or "0",
		}
	end

	local function syncPacketKey(p)
		return table.concat({
			tostring(p.rainbow), tostring(p.head), tostring(p.headType), tostring(p.headCol),
			tostring(p.wings), tostring(p.wingType), tostring(p.wingsCol),
			tostring(p.aura), tostring(p.auraType), tostring(p.auraCol),
			tostring(p.trail), tostring(p.trailType), tostring(p.trailCol),
			tostring(p.pets), tostring(p.petType), tostring(p.petsCol),
			tostring(p.chams), tostring(p.chamsCol),
			tostring(p.stand), tostring(p.standCol),
			tostring(p.bottom), tostring(p.bottomType), tostring(p.bottomCol),
			tostring(p.headless), tostring(p.model), tostring(p.modelType),
			tostring(p.graffiti), tostring(p.graffitiId),
		}, "|")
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
		p.Name = "SyncColored"
		local w = Instance.new("Weld", p)
		w.Part0, w.Part1 = base, p
		w.C0 = c0 or CFrame.new()
		return p
	end

	local function syncBuildHead(holder, head, st, col)
		if not st.head then return end
		local t = st.headType
		if t == 0 or t == "Нет" then return end
		if t == 1 then
			-- Нимб: тонкое белое кольцо из сегментов и мягкий цветной ореол.
			local core = syncPart(holder, head, Vector3.new(0.2, 0.2, 0.2), col, CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(13), 0, 0), nil, 1)
			for i = 1, 16 do
				local ang = (i - 1) / 16 * math.pi * 2
				syncPart(holder, core, Vector3.new(0.07, 0.07, 0.34), Color3.fromRGB(245, 252, 255),
					CFrame.new(math.cos(ang) * 1.02, 0, math.sin(ang) * 1.02) * CFrame.Angles(0, -ang, 0))
			end
			for i = 1, 12 do
				local ang = (i - 1) / 12 * math.pi * 2
				syncPart(holder, core, Vector3.new(0.14, 0.06, 0.42), col,
					CFrame.new(math.cos(ang) * 1.18, math.sin(ang * 2) * 0.04, math.sin(ang) * 1.18)
					* CFrame.Angles(0, -ang, math.rad(math.sin(ang * 3) * 7)), nil, 0.62)
			end
			local light = Instance.new("PointLight", core)
			light.Brightness = 1.2
			light.Range = 8
			light.Color = col
			light.Shadows = false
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
		elseif t == 5 then
			-- Ореол: два покачивающихся кольца над головой.
			syncPart(holder, head, Vector3.new(0.06, 3.4, 3.4), col, CFrame.new(0, 1.6, 0) * CFrame.Angles(math.rad(12), 0, math.rad(90)), Enum.PartType.Cylinder, 0.12)
			syncPart(holder, head, Vector3.new(0.04, 2.2, 2.2), SECOND_COLOR, CFrame.new(0, 1.44, 0) * CFrame.Angles(math.rad(-10), 0, math.rad(90)), Enum.PartType.Cylinder, 0.3)
		elseif t == 6 then
			-- Новогодняя шапка: опушка, красные сегменты и помпон.
			local white = Color3.fromRGB(248, 248, 252)
			local red = Color3.fromRGB(198, 34, 46)
			syncPart(holder, head, Vector3.new(0.28, 1.5, 1.5), white,
				CFrame.new(0, 0.68, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder)
			for i = 1, 4 do
				local d = 1.3 - i * 0.2
				syncPart(holder, head, Vector3.new(0.46, d, d), red,
					CFrame.new(0, 0.88 + i * 0.28, 0.05 * i) * CFrame.Angles(math.rad(8 + i * 4), 0, math.rad(90)),
					Enum.PartType.Cylinder)
			end
			syncPart(holder, head, Vector3.new(0.5, 0.5, 0.5), white,
				CFrame.new(0, 2.2, 0.26), Enum.PartType.Ball)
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
		if t == 0 or t == "Нет" then return end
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
			-- Крылья Света: белое неоновое ядро и мягкий цветной ореол.
			local coreCol = Color3.fromRGB(245, 252, 255)
			for _, side in ipairs({-1, 1}) do
				local node = syncPart(holder, torso, Vector3.new(0.4, 0.4, 0.4), coreCol,
					CFrame.new(side * 0.55, 0.95, 0.5), Enum.PartType.Ball)
				local light = Instance.new("PointLight", node)
				light.Brightness = 1.1
				light.Range = 7
				light.Color = col
				light.Shadows = false
				for i = 1, 9 do
					local tt = i / 9
					local len = 3.5 - i * 0.22
					local cf = CFrame.new(side * (0.42 + i * 0.27), 1.05 + math.sin(tt * 2.2) * 0.55 - i * 0.035, 0.62)
						* CFrame.Angles(0, side * math.rad(66), side * math.rad(34 - i * 8))
					syncPart(holder, torso, Vector3.new(0.28, 0.26, len * 1.04), col,
						cf * CFrame.new(0, -0.14, 0.1), nil, 0.82)
					syncPart(holder, torso, Vector3.new(0.13, 0.3, len), coreCol, cf, nil, 0.02)
				end
			end
		elseif t == 5 then
			-- Плащ света: вертикальные полосы за спиной.
			for i = 1, 6 do
				local wave = math.sin(i * 0.8) * 0.12
				syncPart(holder, torso, Vector3.new(0.14, 3.2, 0.05), (i % 2 == 0) and SECOND_COLOR or col,
					CFrame.new((i - 3) * 0.5, -0.2, 0.85 + wave) * CFrame.Angles(0, 0, math.rad(wave * 40)), nil, 0.35)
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
		elseif st.trailType == 5 then
			local a0 = Instance.new("Attachment", base)
			a0.Position = Vector3.new(0, 1.4, 0)
			local a1 = Instance.new("Attachment", base)
			a1.Position = Vector3.new(0, -1.4, 0)
			local tr = Instance.new("Trail", holder)
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 0.35
			tr.LightEmission = 1
			tr.FaceCamera = true
			tr.Transparency = NumberSequence.new(0.15, 1)
			tr.Color = ColorSequence.new(Color3.fromRGB(255, 46, 99), Color3.fromRGB(8, 247, 254))
			local a2 = Instance.new("Attachment", base)
			a2.Position = Vector3.new(0.3, 1.2, 0)
			local a3 = Instance.new("Attachment", base)
			a3.Position = Vector3.new(0.3, -1.2, 0)
			local tr2 = Instance.new("Trail", holder)
			tr2.Attachment0, tr2.Attachment1 = a2, a3
			tr2.Lifetime = 0.35
			tr2.LightEmission = 1
			tr2.FaceCamera = true
			tr2.Transparency = NumberSequence.new(0.25, 1)
			tr2.Color = ColorSequence.new(Color3.fromRGB(8, 247, 254), col)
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
		elseif st.petType == 4 then
			-- Дрон: корпус, гиро-кольцо, объектив и полупрозрачный луч.
			local body = syncPart(holder, hrp, Vector3.new(0.86, 0.86, 0.86), Color3.fromRGB(30, 34, 44), CFrame.new(2.2, 1.7, 0.4), Enum.PartType.Ball)
			body.Material = Enum.Material.Metal
			syncPart(holder, body, Vector3.new(0.08, 1.3, 1.3), col, CFrame.new() * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, 0.05)
			syncPart(holder, body, Vector3.new(0.3, 0.3, 0.3), col, CFrame.new(0, 0, -0.42), Enum.PartType.Ball)
			syncPart(holder, body, Vector3.new(0.05, 0.05, 5.5), col, CFrame.new(0, 0, -3.1), nil, 0.72)
		elseif st.petType ~= 3 then
			local body = syncPart(holder, hrp, Vector3.new(0.95, 0.8, 1.15), col, CFrame.new(-3.0, -1.8, 1.5), Enum.PartType.Ball, 0.05)
			syncPart(holder, body, Vector3.new(0.7, 0.7, 0.7), col, CFrame.new(0, 0.45, -0.45), Enum.PartType.Ball, 0.05)
			syncPart(holder, body, Vector3.new(0.16, 0.75, 0.22), col, CFrame.new(-0.2, 0.95, -0.4) * CFrame.Angles(math.rad(-10), 0, math.rad(8)), nil, 0.05)
			syncPart(holder, body, Vector3.new(0.16, 0.75, 0.22), col, CFrame.new(0.2, 0.95, -0.4) * CFrame.Angles(math.rad(-10), 0, math.rad(-8)), nil, 0.05)
			syncPart(holder, body, Vector3.new(0.32, 0.32, 0.32), col, CFrame.new(0, 0.1, 0.62), Enum.PartType.Ball, 0.05)
		else
			-- Верити: корпус, голова с ушками, крылья, хвост и акцент.
			local body = syncPart(holder, hrp, Vector3.new(0.95, 0.85, 1.2), col, CFrame.new(2.8, 0.6, 1.4), Enum.PartType.Ball, 0.05)
			syncPart(holder, body, Vector3.new(0.78, 0.72, 0.72), col, CFrame.new(0, 0.55, -0.35), Enum.PartType.Ball, 0.05)
			syncPart(holder, body, Vector3.new(0.16, 0.62, 0.22), col, CFrame.new(-0.22, 1.02, -0.32) * CFrame.Angles(0, 0, math.rad(6)), nil, 0.05)
			syncPart(holder, body, Vector3.new(0.16, 0.62, 0.22), col, CFrame.new(0.22, 1.02, -0.32) * CFrame.Angles(0, 0, math.rad(-6)), nil, 0.05)
			syncPart(holder, body, Vector3.new(0.14, 0.2, 0.12), Color3.new(1, 1, 1), CFrame.new(-0.16, 0.62, -0.68), Enum.PartType.Ball)
			syncPart(holder, body, Vector3.new(0.14, 0.2, 0.12), Color3.new(1, 1, 1), CFrame.new(0.16, 0.62, -0.68), Enum.PartType.Ball)
			syncPart(holder, body, Vector3.new(0.06, 0.34, 0.9), col, CFrame.new(-0.5, 0.32, 0.58) * CFrame.Angles(0, math.rad(52), math.rad(22)), nil, 0.1)
			syncPart(holder, body, Vector3.new(0.06, 0.34, 0.9), col, CFrame.new(0.5, 0.32, 0.58) * CFrame.Angles(0, math.rad(-52), math.rad(-22)), nil, 0.1)
			syncPart(holder, body, Vector3.new(0.3, 0.3, 0.3), col, CFrame.new(0, 0.1, 0.7), Enum.PartType.Ball, 0.05)
		end
	end

	local function syncBuildAura(holder, torso, st, col)
		if not st.aura then return end
		local t = st.auraType
		if t == 1 then
			-- Flame Aura: кольцо языков пламени и раскалённое ядро у ног.
			for i = 1, 14 do
				local ang = (i - 1) / 14 * math.pi * 2
				syncPart(holder, torso, Vector3.new(0.34, 0.8, 0.34), (i % 2 == 0) and col or SECOND_COLOR,
					CFrame.new(math.cos(ang) * 2.0, -2.5, math.sin(ang) * 2.0)
					* CFrame.Angles(math.rad(-16), -ang, math.rad(10)), nil, 0.12)
			end
			syncPart(holder, torso, Vector3.new(0.9, 0.6, 0.9), SECOND_COLOR,
				CFrame.new(0, -2.6, 0), Enum.PartType.Ball, 0.72)
		elseif t == 2 then
			-- Ореон: два кольца со смещением по высоте.
			for ring, y in ipairs({ 1.7, -1.4 }) do
				for i = 1, 12 do
					local ang = (i - 1) / 12 * math.pi * 2 + ring * 0.3
					syncPart(holder, torso, Vector3.new(0.22, 0.22, 0.22), col,
						CFrame.new(math.cos(ang) * 2.9, y, math.sin(ang) * 2.9), Enum.PartType.Ball)
				end
			end
		elseif t == 3 then
			-- Кристаллы: шесть вертикальных гранёных столбов вокруг.
			for i = 1, 6 do
				local ang = (i - 1) / 6 * math.pi * 2
				syncPart(holder, torso, Vector3.new(0.35, 1.5, 0.35), col,
					CFrame.new(math.cos(ang) * 2.7, 1.1, math.sin(ang) * 2.7)
					* CFrame.Angles(math.rad(14), ang, 0), nil, 0.15)
			end
		elseif t == 4 then
			-- Энергосфера: большая полупрозрачная сфера и ядро.
			syncPart(holder, torso, Vector3.new(5.8, 5.8, 5.8), col,
				CFrame.new(0, 0.3, 0), Enum.PartType.Ball, 0.78)
			syncPart(holder, torso, Vector3.new(1.4, 1.4, 1.4), Color3.new(1, 1, 1),
				CFrame.new(0, 0.3, 0), Enum.PartType.Ball, 0.25)
		elseif t == 5 then
			-- Орбы: классическое кольцо из сфер.
			for i = 1, 8 do
				local ang = (i - 1) / 8 * math.pi * 2
				syncPart(holder, torso, Vector3.new(0.28, 0.28, 0.28), col,
					CFrame.new(math.cos(ang) * 2.6, math.sin(i * 1.3) * 1.2, math.sin(ang) * 2.6),
					Enum.PartType.Ball)
			end
		elseif t == 6 then
			-- Saiyan: плотный столб энергии и силовое кольцо у земли.
			for i = 1, 16 do
				local ang = (i - 1) / 16 * math.pi * 2
				syncPart(holder, torso, Vector3.new(0.3, 1.1, 0.3), (i % 2 == 0) and col or SECOND_COLOR,
					CFrame.new(math.cos(ang) * 1.6, -2.1, math.sin(ang) * 1.6)
					* CFrame.Angles(math.rad(-8), -ang, math.rad(10)), nil, 0.15)
			end
			syncPart(holder, torso, Vector3.new(1.1, 0.5, 1.1), SECOND_COLOR,
				CFrame.new(0, -2.55, 0), Enum.PartType.Ball, 0.55)
		elseif t == 7 then
			-- Last Stand: два наклонных кольца и пульс от торса.
			for ring = 1, 2 do
				for i = 1, 12 do
					local ang = (i - 1) / 12 * math.pi * 2
					syncPart(holder, torso, Vector3.new(0.18, 0.18, 0.18), col,
						CFrame.new(math.cos(ang) * 2.4, ring == 1 and 0.9 or -0.3, math.sin(ang) * 2.4)
						* CFrame.Angles(ring == 1 and math.rad(60) or math.rad(-60), ang, 0))
				end
			end
			for i = 1, 10 do
				local ang = (i - 1) / 10 * math.pi * 2
				syncPart(holder, torso, Vector3.new(0.12, 0.06, 0.55), SECOND_COLOR,
					CFrame.new(math.cos(ang) * 3.2, 0.2, math.sin(ang) * 3.2)
					* CFrame.Angles(0, -ang, 0), nil, 0.25)
			end
		elseif t == 8 then
			-- Cold Era: морозные кристаллы и ледяное кольцо.
			for i = 1, 8 do
				local ang = (i - 1) / 8 * math.pi * 2
				local y = 0.4 + math.sin(i * 1.3) * 1.1
				syncPart(holder, torso, Vector3.new(0.32, 1.0, 0.32), (i % 2 == 0) and SECOND_COLOR or col,
					CFrame.new(math.cos(ang) * 2.7, y, math.sin(ang) * 2.7)
					* CFrame.Angles(math.rad(20), ang, math.rad(25)), nil, 0.15)
			end
			for i = 1, 10 do
				local ang = (i - 1) / 10 * math.pi * 2
				syncPart(holder, torso, Vector3.new(0.4, 0.06, 0.4), col,
					CFrame.new(math.cos(ang) * 2.3, -2.7, math.sin(ang) * 2.3), nil, 0.2)
			end
		else
			-- Щит: полупрозрачная сфера и шестигранный каркас из колец.
			local shell = syncPart(holder, torso, Vector3.new(5.6, 5.6, 5.6), col,
				CFrame.new(0, 0.3, 0), Enum.PartType.Ball, 0.86)
			shell.Material = Enum.Material.ForceField
			for ring = 0, 2 do
				for i = 1, 6 do
					local ang = (i - 1) / 6 * math.pi * 2
					local tilt = CFrame.Angles(ring == 0 and 0 or (ring == 1 and math.rad(62) or math.rad(-62)), 0, 0)
					syncPart(holder, torso, Vector3.new(0.08, 0.08, 2.8), (i % 2 == 0) and SECOND_COLOR or col,
						CFrame.new(0, 0.3, 0) * tilt * CFrame.Angles(0, ang, 0)
						* CFrame.new(0, 0, 2.45) * CFrame.Angles(0, math.rad(90), 0), nil, 0.2)
				end
			end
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

	local function syncRestoreChar(char)
		local saved = syncSavedTrans[char]
		if not saved then return end
		for inst, trans in pairs(saved) do
			if inst and inst.Parent then inst.Transparency = trans end
		end
		syncSavedTrans[char] = nil
	end

	local function syncDropChar(char)
		local holder = syncHolders[char]
		if holder and holder.Parent then holder:Destroy() end
		syncHolders[char] = nil
		syncHolderKey[char] = nil
		syncRestoreChar(char)
	end

	-- Headless + Korblox: прячем голову и правую ногу, чужие прозрачности сохраняем.
	-- model: кастомная модель прячет все части и декали, чтобы скин не торчал.
	local function syncHideChar(char, st)
		if not st.headless and not st.model then return end
		local saved = syncSavedTrans[char]
		if not saved then
			saved = {}
			syncSavedTrans[char] = saved
		end
		local function hide(inst)
			if not inst then return end
			if saved[inst] == nil then saved[inst] = inst.Transparency end
			inst.Transparency = 1
		end
		if st.model then
			for _, desc in ipairs(char:GetDescendants()) do
				if desc:IsA("BasePart") then
					if desc.Name ~= "HumanoidRootPart" then hide(desc) end
				elseif desc:IsA("Decal") then
					hide(desc)
				end
			end
		end
		if st.headless then
			for _, name in ipairs({ "Head", "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" }) do
				local part = char:FindFirstChild(name)
				if part and part:IsA("BasePart") then
					hide(part)
				end
				local face = part and part:FindFirstChildOfClass("Decal")
				if face then hide(face) end
			end
		end
	end

	local function syncBuildStand(holder, hrp, st, col)
		if not st.stand then return end
		local specs = {
			{ Vector3.new(1.15, 1.15, 1.15), CFrame.new(0, 1.6, -2.4), Enum.PartType.Ball },
			{ Vector3.new(1.9, 1.9, 0.95), CFrame.new(0, 0.2, -2.4) },
			{ Vector3.new(0.85, 1.85, 0.85), CFrame.new(-1.4, 0.3, -2.3) * CFrame.Angles(math.rad(25), 0, math.rad(-10)) },
			{ Vector3.new(0.85, 1.85, 0.85), CFrame.new(1.4, 0.3, -2.3) * CFrame.Angles(math.rad(25), 0, math.rad(10)) },
			{ Vector3.new(0.85, 1.85, 0.85), CFrame.new(-0.5, -1.6, -2.4) },
			{ Vector3.new(0.85, 1.85, 0.85), CFrame.new(0.5, -1.6, -2.4) },
		}
		for _, spec in ipairs(specs) do
			syncPart(holder, hrp, spec[1], col, spec[2], spec[3], 0.25)
		end
	end

	local function syncBuildBottom(holder, hrp, st, col)
		if not st.bottom then return end
		if st.bottomType == "Ambient" then
			-- Ambient: мягкое ядро и три закрученные ленты-вихря под ногами.
			local core = syncPart(holder, hrp, Vector3.new(0.05, 1.7, 1.7), SECOND_COLOR,
				CFrame.new(0, -3.02, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, 0.55)
			local light = Instance.new("PointLight", core)
			light.Brightness = 1.3
			light.Range = 9
			light.Color = col
			light.Shadows = false
			for arm = 0, 2 do
				for i = 1, 7 do
					local tt = i / 7
					local ang = arm * (math.pi * 2 / 3) + tt * 1.8
					local r = 0.7 + tt * 2.8
					syncPart(holder, hrp, Vector3.new(0.18, 0.05, 0.7), (i % 2 == 0) and SECOND_COLOR or col,
						CFrame.new(math.cos(ang) * r, -2.98, math.sin(ang) * r)
						* CFrame.Angles(0, -ang + math.pi / 2, 0), nil, 0.1 + tt * 0.35)
				end
			end
			return
		end
		if st.bottomType == "Снежинка" then
			for i = 1, 6 do
				local ang = (i - 1) / 6 * math.pi * 2
				syncPart(holder, hrp, Vector3.new(0.14, 0.06, 2.6), col,
					CFrame.new(0, -3.05, 0) * CFrame.Angles(0, ang, 0)
					* CFrame.new(1.3, 0, 0) * CFrame.Angles(0, math.pi / 2, 0), nil, 0.12)
				for b = 1, 2 do
					local tilt = (b == 1 and 1 or -1) * math.rad(46)
					syncPart(holder, hrp, Vector3.new(0.1, 0.05, 0.8), col,
						CFrame.new(0, -3.03, 0) * CFrame.Angles(0, ang, 0)
						* CFrame.new(1.5, 0, 0) * CFrame.Angles(0, math.pi / 2 - tilt, 0), nil, 0.16)
				end
			end
			syncPart(holder, hrp, Vector3.new(0.05, 1.0, 1.0), col,
				CFrame.new(0, -3.04, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, 0.08)
			return
		end
		if st.bottomType == "Воронка пустоты" then
			-- Воронка: тёмный диск, светящаяся кромка и осколки у центра.
			syncPart(holder, hrp, Vector3.new(0.04, 4.8, 4.8), Color3.fromRGB(8, 8, 14),
				CFrame.new(0, -3.0, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.PartType.Cylinder, 0.25)
			for i = 1, 18 do
				local ang = (i - 1) / 18 * math.pi * 2
				syncPart(holder, hrp, Vector3.new(0.18, 0.05, 0.75), (i % 2 == 0) and col or SECOND_COLOR,
					CFrame.new(math.cos(ang) * 2.6, -2.97, math.sin(ang) * 2.6)
					* CFrame.Angles(0, -ang, 0), nil, 0.12)
			end
			for i = 1, 10 do
				local ang = i * math.pi * 2 / 10
				local r = 0.5 + (i % 3) * 0.6
				syncPart(holder, hrp, Vector3.new(0.18, 0.18, 0.18), col,
					CFrame.new(math.cos(ang) * r, -2.85, math.sin(ang) * r), Enum.PartType.Ball, 0.1)
			end
			return
		end
		local pulse = st.bottomType ~= "Кольцо"
		local n = pulse and 24 or 16
		local radius = pulse and 2.6 or 2.1
		for i = 1, n do
			local ang = (i - 1) / n * math.pi * 2
			syncPart(holder, hrp, Vector3.new(0.45, 0.08, 0.45), col,
				CFrame.new(math.cos(ang) * radius, -3.1, math.sin(ang) * radius)
				* CFrame.Angles(0, -ang, 0), nil, 0.15)
		end
	end

	local function syncBuildModel(holder, hrp, st, col)
		if not st.model then return end
		if st.modelType == "Бревно" then
			syncPart(holder, hrp, Vector3.new(1.1, 1.1, 3.0), col,
				CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Enum.PartType.Cylinder, 0.1)
		elseif st.modelType == "Верити" then
			local body = syncPart(holder, hrp, Vector3.new(2.1, 2.5, 1.6), col,
				CFrame.new(0, -0.1, 0), Enum.PartType.Ball, 0.05)
			syncPart(holder, body, Vector3.new(1.55, 1.45, 1.4), col,
				CFrame.new(0, 1.4, -0.06), Enum.PartType.Ball, 0.05)
			for _, side in ipairs({-1, 1}) do
				syncPart(holder, body, Vector3.new(0.42, 0.78, 0.32), col,
					CFrame.new(side * 0.42, 2.2, 0) * CFrame.Angles(0, 0, side * math.rad(-14)))
				syncPart(holder, body, Vector3.new(0.08, 0.3, 1.1), col,
					CFrame.new(side * 0.62, 0.6, 0.75) * CFrame.Angles(0, side * math.rad(52), side * math.rad(18)))
			end
			syncPart(holder, body, Vector3.new(0.3, 0.3, 0.3), SECOND_COLOR,
				CFrame.new(0, 0.35, -0.8), Enum.PartType.Ball)
		else
			syncPart(holder, hrp, Vector3.new(1.7, 2.2, 1.5), col,
				CFrame.new(0, 0.1, 0), Enum.PartType.Ball, 0.1)
		end
	end

	local function syncBuildChams(holder, char, st, col)
		if not st.chams then return end
		local hl = Instance.new("Highlight", holder)
		hl.Name = "SyncChams"
		hl.Adornee = char
		hl.FillTransparency = 0.78
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.FillColor = col
		hl.OutlineColor = col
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

		-- Цвета приходят HEX из пакета; пусто/бито → акцент темы.
		local function hexCol(hex) return hexToColor3(hex, MAIN_COLOR) end
		syncBuildHead(holder, head, st, hexCol(st.headCol))
		syncBuildWings(holder, torso, st, hexCol(st.wingsCol))
		syncBuildTrail(holder, hrp, st, hexCol(st.trailCol))
		syncBuildPet(holder, hrp, st, hexCol(st.petsCol))
		syncBuildAura(holder, torso, st, hexCol(st.auraCol))
		syncBuildGraffiti(holder, torso, st)
		syncBuildStand(holder, hrp, st, hexCol(st.standCol))
		syncBuildBottom(holder, hrp, st, hexCol(st.bottomCol))
		syncBuildModel(holder, hrp, st, hexCol(st.chamsCol))
		syncBuildChams(holder, targetChar, st, hexCol(st.chamsCol))
		syncHideChar(targetChar, st)
	end

	-- Нормализует входящий JSON: bool как true/false, типы списков — индексы.
	local function syncNormalize(p)
		p.rainbow = p.rainbow == true
		p.head = p.head == true
		p.wings = p.wings == true
		p.aura = p.aura == true
		p.trail = p.trail == true
		p.pets = p.pets == true
		p.chams = p.chams == true
		p.stand = p.stand == true
		p.bottom = p.bottom == true
		p.headless = p.headless == true
		p.model = p.model == true
		p.graffiti = p.graffiti == true
		local ht = p.headType
		if ht == "Нет" or ht == "0" or ht == 0 then p.headType = 0 else p.headType = listIndex(HEAD_LIST, ht) end
		local wt = p.wingType
		if wt == "Нет" or wt == "0" or wt == 0 then p.wingType = 0 else p.wingType = listIndex(WING_LIST, wt) end
		p.trailType = listIndex(TRAIL_LIST, p.trailType)
		p.petType = listIndex(PET_LIST, p.petType)
		p.auraType = listIndex(AURA_LIST, p.auraType)
		p.key = syncPacketKey(p)
		return p
	end

	-- Назначается ниже: burst после первого принятого пакета.
	local syncPut

	local function syncApply(plr, st)
		if not plr or not st or st.uid ~= plr.UserId or st.uid == player.UserId then return end
		st = syncNormalize(st)
		local prev = syncState[st.uid]
		local changed = not prev or prev.key ~= st.key
		st.rxAt = os.clock()
		syncState[st.uid] = st
		syncRx += 1
		syncLastRxAt = os.clock()
		if not prev then
			print(string.format("[ClearSight] sync: принят пакет от %s", plr.Name))
			showToast("Sync: связь с " .. plr.DisplayName, true)
			-- Отвечаем своим пакетом, чтобы второй клиент увидел нас без ожидания.
			task.delay(1.2, function()
				if CFG.ClientSync and syncPut then syncPut(true) end
			end)
		end
		if changed and CFG.ClientSync and plr.Character then
			syncBuildFor(plr.Character, st)
		end
	end

	-- Player.Chatted не приходит по чужим сообщениям в TextChatService.
	if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
		bind(TextChatService.MessageReceived, function(message)
			local src = message.TextSource
			if not src then return end
			local plr = Players:GetPlayerByUserId(src.UserId)
			if not plr or plr == player then return end
			appendChatMessage(plr.DisplayName, message.Text, THEME.accent2, false, false, true)
		end)
	end

	local syncFileEnabled = type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"
	local syncMyFile = string.format("ClearSight/sync_%s_%d.json", roomId, player.UserId)

	local function syncWriteFile(body)
		if not syncFileEnabled or type(body) ~= "string" then return end
		pcall(function()
			if type(isfolder) == "function" and type(makefolder) == "function" and not isfolder("ClearSight") then
				makefolder("ClearSight")
			end
			writefile(syncMyFile, body)
		end)
	end

	local function syncReadOneFile(path, expectedUid)
		local ok, data = pcall(readfile, path)
		if not ok or type(data) ~= "string" then return false end
		local st = syncDecode(data)
		if not st or type(st.uid) ~= "number" then return false end
		if os.time() - (tonumber(st.ts) or 0) > 30 then return false end
		-- expectedUid == nil: обход всех файлов, uid берётся из пакета.
		if expectedUid ~= nil and st.uid ~= expectedUid then return false end
		local plr = Players:GetPlayerByUserId(st.uid)
		if plr and plr ~= player then syncApply(plr, st) end
		return true
	end

	local function syncReadFiles()
		if not syncFileEnabled then return end
		-- Основной путь: имя файла известно заранее, listfiles не нужен.
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then
				local path = string.format("ClearSight/sync_%s_%d.json", roomId, p.UserId)
				if isfile(path) then syncReadOneFile(path, p.UserId) end
			end
		end
		if type(listfiles) ~= "function" then return end
		local ok, files = pcall(listfiles, "ClearSight")
		if not ok or type(files) ~= "table" then return end
		for _, path in ipairs(files) do
			local name = path:match("([^\\/]+)$") or path
			if name:sub(1, 5) == "sync_" and path ~= syncMyFile then
				syncReadOneFile(path, nil)
			end
		end
	end

	-- Отправка: debounce 0.6 с, heartbeat 10 с; файл пишем всегда,
	-- HTTP-PUT уходит в отдельном потоке и не блокирует кадр.
	local syncLastPutAt, syncLastPutKey, syncPutWarned = 0, nil, false
	syncPut = function(force)
		if not CFG.ClientSync then return false end
		local pkt = syncBuildPacket()
		local body = syncEncode(pkt)
		if not body then return false end
		local now = os.clock()
		if not force then
			if now - syncLastPutAt < 0.6 then return false end
			local key = syncPacketKey(pkt)
			if key == syncLastPutKey and now - syncLastPutAt < 10 then return false end
			syncLastPutKey = key
		else
			syncLastPutKey = syncPacketKey(pkt)
		end
		syncLastPutAt = now
		syncWriteFile(body)
		local base = syncRoomBase()
		if not base then return true end -- только файл
		task.spawn(function()
			local res, err = syncHttp("PUT", base .. "/" .. player.UserId .. ".json", body)
			if res then
				syncTx += 1
			elseif not syncPutWarned then
				syncPutWarned = true
				print("[ClearSight] sync: PUT не прошёл — " .. tostring(err))
			end
		end)
		return true
	end

	local function syncDelete()
		local base = syncRoomBase()
		if base and httpReq then
			task.spawn(function() syncHttp("DELETE", base .. "/" .. player.UserId .. ".json") end)
		end
		if syncFileEnabled and type(delfile) == "function" then pcall(delfile, syncMyFile) end
	end

	-- Один общий GET на всю комнату вместо запроса на каждого игрока.
	local function syncPullAll()
		local base = syncRoomBase()
		if not base then
			syncReadFiles()
			return 0
		end
		local res = syncHttp("GET", base .. ".json")
		if not res or type(res.Body) ~= "string" then
			syncReadFiles()
			return 0
		end
		local body = res.Body
		-- Firebase на пустом пути отдаёт "null": комната пуста, это не ошибка.
		if body == "" or body == "null" then return 0 end
		local room = syncDecode(body)
		if type(room) ~= "table" then
			syncReadFiles()
			return 0
		end
		local got = 0
		local now = os.time()
		for _, st in pairs(room) do
			if type(st) == "table" and type(st.uid) == "number" and st.uid ~= player.UserId
				and now - (tonumber(st.ts) or 0) <= 25 then
				local plr = Players:GetPlayerByUserId(st.uid)
				if plr then
					syncApply(plr, st)
					got += 1
				end
			end
		end
		return got
	end

	-- Опрос релея: раз в 2.5 с, только пока включена синхронизация.
	local syncAlive = true
	task.spawn(function()
		while syncAlive do
			task.wait(2.5)
			if not syncAlive then return end
			if CFG.ClientSync and #Players:GetPlayers() > 1 then syncPullAll() end
		end
	end)

	-- Отправка в фоне: запись JSON на диск не даёт микро-фризов главному потоку.
	task.spawn(function()
		while syncAlive do
			task.wait(1.0)
			if not syncAlive then return end
			if CFG.ClientSync then syncPut(false) end
		end
	end)

	_G.ClearSightSyncSend = function()
		local ok = syncPut(true)
		-- Кнопка «Синхронизировать сейчас» сразу читает комнату в фоне.
		task.spawn(syncPullAll)
		return ok
	end

	_G.ClearSightSyncStatus = function()
		local clients = 0
		for _ in pairs(syncState) do clients += 1 end
		local lastRx = syncLastRxAt > 0 and string.format("%.0f с назад", os.clock() - syncLastRxAt) or "нет"
		local line = string.format(
			"транспорт %s | комната %s | клиентов %d | отправлено %d | принято %d (последнее %s)",
			httpReq and "HTTP" or "файл",
			roomId,
			clients,
			syncTx,
			syncRx,
			lastRx
		)
		print("[ClearSight] sync status: " .. line)
		return line
	end

	-- Автозапуск: синхронизация работает сразу после старта, без ручного тумблера.
	if CFG.ClientSync == true then
		task.defer(function()
			if not CFG.ClientSync then return end
			syncPut(true)
			task.spawn(syncPullAll)
		end)
	end

	local tabMisc = tabs["Разное"] or tabCombat
	addCard(tabMisc, "Синхронизация", "Автоматически показывает ваши визуалы другим игрокам с ClearSight на этом сервере.", "ClientSync", function(on)
		if on then
			syncPut(true)
			task.spawn(syncPullAll)
		else
			syncDelete()
			for char in pairs(syncHolders) do syncDropChar(char) end
			table.clear(syncState)
		end
	end)

	-- ==========================================
	-- ВЕБХУК-ОТЧЁТ В DISCORD
	-- ==========================================
	local whStart = os.clock()
	local whTimer = 0

	local function whNormUrl()
		return (tostring(CFG.WhUrl or ""):gsub("^%s+", ""):gsub("%s+$", ""))
	end

	local function whPing()
		local ok, v = pcall(function()
			return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
		end)
		return ok and math.floor(tonumber(v) + 0.5) or 0
	end

	local function whOptionsOn()
		local n = 0
		for key, default in pairs(DEFAULT_CFG) do
			if type(default) == "boolean" and CFG[key] == true then n += 1 end
		end
		return n
	end

	local function whEmbed(kind)
		local session = os.clock() - whStart
		local mins = math.floor(session / 60)
		local sessText = mins >= 60
			and string.format("%dч %02dм", math.floor(mins / 60), mins % 60)
			or string.format("%dм %02dс", mins, math.floor(session % 60))
		local color = tonumber((colorToHex(MAIN_COLOR):gsub("#", "")), 16) or 0
		return {
			title = kind == "test" and "ClearSight · тест вебхука" or "ClearSight · отчёт о сессии",
			description = string.format("**Игрок** `%s`\n**Сервер** `%s` · **Место** `%d`",
				player.Name, tostring(game.JobId):sub(1, 8), game.PlaceId),
			color = color,
			fields = {
				{name = "Игроков на сервере", value = tostring(#Players:GetPlayers()), inline = true},
				{name = "Пинг", value = whPing() .. " мс", inline = true},
				{name = "Сессия", value = sessText, inline = true},
				{name = "Опций включено", value = tostring(whOptionsOn()), inline = true},
				{name = "Синхронизация", value = CFG.ClientSync and (httpReq and "HTTP" or "файл") or "выкл", inline = true},
			},
			footer = {text = "ClearSight"},
			timestamp = DateTime.now():ToIsoDate(),
		}
	end

	local function whSend(kind)
		if not syncJson then return false, "нет JSON-сервиса" end
		local url = whNormUrl()
		if not url:match("^https://discord%.com/api/webhooks/%d+/[%w%-%_]+$") then
			return false, "URL не похож на discord.com/api/webhooks/..."
		end
		local body = syncEncode({username = "ClearSight", embeds = {whEmbed(kind)}})
		if not body then return false, "не собрал JSON" end
		if httpReq then
			local ok, res = pcall(httpReq, {
				Url = url, Method = "POST",
				Headers = {["Content-Type"] = "application/json"},
				Body = body,
			})
			if not ok then return false, tostring(res) end
			local code = type(res) == "table" and tonumber(res.StatusCode or res.status) or 0
			if code < 200 or code >= 300 then return false, "HTTP " .. tostring(code) end
			return true
		end
		-- Фолбэк без executor-запроса: тот же HttpService, что и у синхронизации.
		local ok, err = pcall(HttpService.PostAsync, HttpService, url, body,
			Enum.HttpContentType.ApplicationJson, false)
		if not ok then return false, tostring(err) end
		return true
	end
	_G.ClearSightWebhookSend = whSend

	addCard(tabMisc, "Вебхук Discord", "Отчёт о сессии в Discord-вебхук: пинг, игроки, время сессии. URL и интервал — в шестерёнке карточки.", "WhOn", function(on)
		if on then
			local ok, err = whSend("test")
			showToast(ok and "Вебхук: тест отправлен" or ("Вебхук: " .. tostring(err)), ok)
		end
	end)

	-- ==========================================
	-- ГЛАВНЫЙ ЦИКЛ ЧАСТИ 6
	-- ==========================================
	local syncTimer, syncRainbowAcc = 0, 0
	ClearSight.tick(function(dt)
		if not isAlive then return end
		local now = os.clock()
		local col = getVisualColor()
		local char = player.Character
		local head = char and char:FindFirstChild("Head")

		-- Вебхук-отчёт: повтор раз в WhEvery минут, пока карточка включена.
		if CFG.WhOn then
			whTimer += dt
			if whTimer >= math.clamp(tonumber(CFG.WhEvery) or 10, 1, 240) * 60 then
				whTimer = 0
				task.spawn(function()
					local ok, err = whSend("report")
					if not ok then print("[ClearSight] вебхук: " .. tostring(err)) end
				end)
			end
		else
			whTimer = 0
		end

		-- 3. Радужные ники в чате
		if #rainbowNickLabels > 0 then
			for idx, lbl in ipairs(rainbowNickLabels) do
				if lbl and lbl.Parent then
					lbl.TextColor3 = Color3.fromHSV(((now * 0.35) + idx * 0.1) % 1, 0.75, 1)
				end
			end
		end

		-- 4. Радуга чужих пакетов: перекраска деталей SyncColored
		if CFG.ClientSync then
			syncRainbowAcc += dt
			if syncRainbowAcc >= 0.05 then
				syncRainbowAcc = 0
				for uid, st in pairs(syncState) do
					if st.rainbow then
						local plr = Players:GetPlayerByUserId(uid)
						local holder = plr and plr.Character and syncHolders[plr.Character]
						if holder then
							local hue = Color3.fromHSV((now * 0.25) % 1, 0.85, 1)
							for _, d in ipairs(holder:GetDescendants()) do
								if d.Name == "SyncColored" and d:IsA("BasePart") then
									d.Color = hue
								end
							end
						end
					end
				end
			end
		end

		-- 5. Синхронизация: heartbeat-отправка, staleness и пересборка
		syncTimer += dt
		if syncTimer >= 1.0 then
			syncTimer = 0
			local allPlrs = Players:GetPlayers()
			if CFG.ClientSync then
				for uid, st in pairs(syncState) do
					local plr = Players:GetPlayerByUserId(uid)
					if not plr or now - (st.rxAt or 0) > 25 then
						-- Данные протухли: чужие детали убираем.
						if plr and plr.Character then syncDropChar(plr.Character) end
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
			local clearSightUsers = 1
			for uid in pairs(syncState) do
				if uid ~= player.UserId then clearSightUsers += 1 end
			end
			onlineLbl.Text = string.format("В сети: %d игр.  ·  ClearSight: %d", #allPlrs, math.min(clearSightUsers, #allPlrs))
		end
	end)

	-- Вкладка «Чат» создана после Части 1: подключаем ПКМ-бинды к её карточкам.
	if type(_G.ClearSightAttachBindToCard) == "function" then
		bind(tabChat.page.ChildAdded, function(ch)
			task.defer(_G.ClearSightAttachBindToCard, ch)
		end)
	end

	_G.ClearSightPart6Unload = function()
		syncAlive = false
		for char in pairs(syncHolders) do syncDropChar(char) end
		syncedVisualsFolder:ClearAllChildren()
		table.clear(syncState)
		table.clear(syncHolders)
		table.clear(syncHolderKey)
		table.clear(syncSavedTrans)
		table.clear(chatMessages)
		table.clear(rainbowNickLabels)
		syncDelete()
	end
end
ClearSightPart6Build()

-- ==========================================
-- 7. КРАСИВЫЙ ESP (ОТДЕЛЬНАЯ ФУНКЦИЯ)
-- ==========================================
local function ClearSightPart7ESP()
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
	layer.Name = "ClearSightBeautyESP"
	layer.IgnoreGuiInset = true
	layer.ResetOnSpawn = false
	layer.DisplayOrder = 1
	local layerParent = playerGui
	if type(gethui) == "function" then
		pcall(function() layerParent = gethui() or playerGui end)
	end
	-- Старая копия слоя (в playerGui или gethui) убираем до создания новой.
	for _, holder in ipairs({ playerGui, layerParent }) do
		local old = holder and holder:FindFirstChild("ClearSightBeautyESP")
		if old then old:Destroy() end
	end
	layer.Parent = layerParent
	UI.beautyEspLayer = layer

	local cache = {}
	-- Детект спуфа скорости: состояние на модель, живёт только внутри Part 7.
	local spoof = {}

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
		glow.Name = "ClearSightBeautyGlow"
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
		spoof[model] = nil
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

	ClearSight.tick(function()
		if not isAlive then return end
		if not CFG.ESP or not CFG.BeautyESP then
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

					-- Детект спуфа: заявленная скорость не совпадает со смещением.
					-- Окно 0.25с; флаг держится, пока модель в кэше.
					if CFG.SpoofDetect then
						local sp = spoof[model]
						if not sp then
							sp = {t = 0, sus = 0, hit = false}
							spoof[model] = sp
						end
						local stamp = os.clock()
						if sp.t == 0 then
							sp.t, sp.p = stamp, root.Position
						elseif stamp - sp.t >= 0.25 then
							local expect = root.AssemblyLinearVelocity.Magnitude * (stamp - sp.t)
							local moved = (root.Position - sp.p).Magnitude
							local suspect = (expect > 8 and moved < expect * 0.35)
								or (expect < 4 and moved > 12)
							sp.sus = suspect and (sp.sus + 1) or math.max(0, sp.sus - 1)
							if sp.sus >= 4 and not sp.hit then
								sp.hit = true
								showToast("Спуф скорости: " .. model.Name, false)
							end
							sp.t, sp.p = stamp, root.Position
						end
						if sp.hit then
							data.nameLbl.Text = model.Name .. " ⚠SPOOF"
							data.nameLbl.TextColor3 = Color3.fromRGB(255, 82, 82)
						end
					end
				end
			end
		end
		for model in pairs(cache) do
			if not seen[model] then destroyEntry(model) end
		end
	end)

	_G.ClearSightBeautyEspOff = function()
		for model in pairs(cache) do destroyEntry(model) end
	end
end
ClearSightPart7ESP()

-- ==========================================
-- 8. ЦВЕТ МИРА: ТУМАН, ОБЛАКА, АТМОСФЕРА
-- ==========================================
local function ClearSightPart8World()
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
			atm.Name = "ClearSightWorldAtmosphere"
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
			cld.Name = "ClearSightWorldClouds"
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
			local own = Lighting:FindFirstChild("ClearSightWorldAtmosphere")
			if own then own:Destroy() end
		end
		if saved.clouds and saved.clouds.Parent then
			pcall(function()
				saved.clouds.Enabled = saved.cloudsEnabled
				saved.clouds.Cover = saved.cloudsCover
				saved.clouds.Color = saved.cloudsColor
			end)
		else
			local own = workspace:FindFirstChild("ClearSightWorldClouds")
				or (workspace:FindFirstChildOfClass("Terrain") and workspace.Terrain:FindFirstChild("ClearSightWorldClouds"))
			if own then own:Destroy() end
		end
		saved = nil
	end

	_G.ClearSightWorldApply = applyWorldColor
	_G.ClearSightWorldRestore = restoreWorldColor

	local tabWorldColor = tabs["Мир и Небо"] or tabWorld
	addCard(tabWorldColor, "Цвет мира", "Один цвет для тумана, атмосферы и облаков. Плюс яркость, дистанция тумана и плотность.", "WorldColor", function(on)
		if on then
			applyWorldColor()
		else
			restoreWorldColor()
			-- Возврат к состоянию SpaceNight / CustomSkybox.
			task.defer(function()
				if type(_G.ClearSightReapplySkybox) == "function" then _G.ClearSightReapplySkybox() end
				if type(_G.ClearSightReapplySpace) == "function" then _G.ClearSightReapplySpace() end
			end)
		end
	end)
	if CFG.WorldColor then
		task.defer(applyWorldColor)
	end
end
ClearSightPart8World()

-- ==========================================
-- 10. ПАРТИКЛЫ: ВСЁ В ОДНОЙ ФУНКЦИИ
-- ==========================================
local function ClearSightPart9Particles()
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
		["Снежинки"] = {tex = "rbxasset://textures/particles/sparkles_main.dds", light = 0.8, size = 0.6, rate = 40, life = 7, speed = 1.4},
		["Сакура"] = {custom = true, tex = "rbxasset://textures/particles/sparkles_main.dds", light = 1, size = 0.6, rate = 40, life = 6, speed = 1.2},
		["Светлячки"] = {custom = true, tex = "rbxasset://textures/particles/sparkles_main.dds", light = 1, size = 0.35, rate = 35, life = 5, speed = 0.8},
		["Руны"] = {custom = true, tex = "rbxasset://textures/particles/sparkles_main.dds", light = 1, size = 0.5, rate = 30, life = 6, speed = 0.6},
		["Туман у земли"] = {custom = true, tex = "rbxasset://textures/particles/smoke_main.dds", light = 0.6, size = 1.2, rate = 20, life = 6, speed = 0.6},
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

	-- 3.1 «Снежинки»: пул лёгких BillboardGui со знаком ❄, падают и качаются.
	local SNOWFLAKE_POOL = 30
	local snowPool = {}
	for i = 1, SNOWFLAKE_POOL do
		local part = Instance.new("Part", vFolder)
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.Transparency = 1
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
		part.CastShadow = false

		local bb = Instance.new("BillboardGui", part)
		bb.Size = UDim2.fromOffset(46, 46)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 220
		bb.Enabled = false
		local lbl = Instance.new("TextLabel", bb)
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = "❄"
		lbl.TextScaled = true
		lbl.TextColor3 = Color3.new(1, 1, 1)
		lbl.TextStrokeTransparency = 0.35

		snowPool[i] = {
			part = part, gui = bb, lbl = lbl,
			ox = (math.random() - 0.5) * 2,
			oz = (math.random() - 0.5) * 2,
			oy = math.random(),
			phase = math.random() * math.pi * 2,
			fall = 0.7 + math.random() * 0.6,
		}
	end

	local function applyParticleStyle()
		local st = STYLES[CFG.ParticleStyle] or STYLES["Искры"]
		local range = math.clamp(CFG.ParticleRange or 24, 20, 500)
		local size = math.clamp(CFG.ParticleSize or st.size, 0.05, 3)
		mainPart.Size = Vector3.new(range * 2, range * 1.4, range * 2)
		mainEmitter.Texture = st.tex
		mainEmitter.LightEmission = CFG.ParticleGlow and st.light or 0
		mainEmitter.Rate = math.clamp(CFG.ParticleRate or st.rate, 1, 300)
		mainEmitter.Lifetime = NumberRange.new(math.clamp(CFG.ParticleLife or st.life, 0.2, 12))
		mainEmitter.Speed = NumberRange.new(math.clamp(CFG.ParticleSpeed or st.speed, 0, 20))
		mainEmitter.Size = NumberSequence.new(size)
	end

	_G.ClearSightParticlesApply = applyParticleStyle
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

	ClearSight.tick(function(dt)
		if not isAlive then return end
		local clock = os.clock()
		local rainbow = CFG.RainbowMode
		local base = getVisualColor()
		local pcol = rainbow and base or hexToColor3(CFG.ParticleColorHex, base)

		-- Кастомные стили (сакура/светлячки/руны/туман) рисуют свои пулы в Части 13.
		local style = STYLES[CFG.ParticleStyle] or STYLES["Искры"]
		local customStyle = style.custom == true
		mainEmitter.Enabled = CFG.Particles and not customStyle and CFG.ParticleStyle ~= "Снежинки"
		if mainEmitter.Enabled then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local anchor = (CFG.ParticleFollow == "Камера" or not root) and camera.CFrame.Position or root.Position
			local areaPos, areaRadius = ClearSight.getAreaBounds(anchor, CFG.ParticlesFullMap, CFG.ParticleRange, 500)
			mainPart.CFrame = CFrame.new(areaPos)
			mainPart.Size = Vector3.new(areaRadius * 2, math.max(areaRadius * 1.2, 12), areaRadius * 2)
			mainEmitter.Color = ColorSequence.new(pcol)
		end

		worldEmitter.Enabled = CFG.Particles and CFG.WorldParticles
		if worldEmitter.Enabled then
			local areaPos, areaRadius = ClearSight.getAreaBounds(camera.CFrame.Position, CFG.SparklesFullMap, CFG.SparklesRadius, 500)
			worldPart.CFrame = CFrame.new(areaPos)
			worldPart.Size = Vector3.new(areaRadius * 2, math.max(areaRadius * 1.2, 12), areaRadius * 2)
			worldEmitter.Color = ColorSequence.new(pcol, Color3.new(1, 1, 1))
		end

		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if CFG.Aura and CFG.AuraType == "Орбы" and hrp then
			for i, orb in ipairs(orbs) do
				local angle = clock * 2.5 + (i * math.pi / 2)
				local yOff = math.sin(clock * 3 + i) * 1.8
				orb.part.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(angle) * 3.2, yOff, math.sin(angle) * 3.2))
				orb.part.Color = rainbow and getVisualColor(i * 0.15, "AuraColor") or hexToColor3(CFG.AuraColor, base)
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

		-- Снежинки ❄: падают вокруг персонажа или камеры, покачиваются, тают.
		local snowActive = CFG.Particles and CFG.ParticleStyle == "Снежинки"
		local snowCount = math.clamp(math.floor((CFG.ParticleRate or 60) * 0.5), 6, SNOWFLAKE_POOL)
		local snowRange = math.clamp(CFG.ParticleRange or 24, 20, 500)
		local snowSize = math.clamp(CFG.ParticleSize or 0.6, 0.05, 3)
		local snowSpeed = math.clamp(CFG.ParticleSpeed or 1.4, 0, 20)
		local snowFocus = camera.CFrame.Position
		local sChar = player.Character
		local sRoot = sChar and sChar:FindFirstChild("HumanoidRootPart")
		if CFG.ParticleFollow ~= "Камера" and sRoot then
			snowFocus = sRoot.Position
		end
		for i, it in ipairs(snowPool) do
			local on = snowActive and i <= snowCount
			it.gui.Enabled = on
			if on then
				it.oy -= dt * (0.55 + snowSpeed * 0.45) * it.fall / math.max(snowRange * 0.12, 1)
				if it.oy < -0.5 then it.oy = 0.5 end
				local swayX = math.sin(clock * 1.6 + it.phase) * snowRange * 0.12
				local swayZ = math.cos(clock * 1.3 + it.phase) * snowRange * 0.12
				local offset = Vector3.new(
					it.ox * snowRange * 0.5 + swayX,
					it.oy * snowRange,
					it.oz * snowRange * 0.5 + swayZ
				)
				it.part.CFrame = CFrame.new(snowFocus + offset)
				it.gui.Size = UDim2.fromOffset(snowSize * 70, snowSize * 70)
				it.lbl.TextColor3 = pcol
				it.lbl.TextTransparency = 0.05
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
	addCard(tabParticles, "Партиклы", "Искры, огонь, дым, пыль, снег, звёзды, падающие снежинки ❄, созвездия, доллары и бинарный код — всё здесь.", "Particles", function(on)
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
ClearSightPart9Particles()

-- ==========================================
-- 10.1 КРАСИВЫЕ ВИЗУАЛЫ (СВОЯ ФУНКЦИЯ)
-- Каждый эффект — отдельные части в vFolder, обновляются одним тиком.
-- ==========================================
local function ClearSightPart10Visuals()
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

	ClearSight.tick(function(dt)
		if not isAlive then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local head = char and char:FindFirstChild("Head")
		local clock = os.clock()
		local headCol = getVisualColor(0, "HeadgearColor")
		local auraCol = getVisualColor(0, "AuraColor")
		local wingCol = getVisualColor(0, "WingsColor")
		local bottomCol = getVisualColor(0, "BottomColor")
		local scale = math.clamp((CFG.VfxScale or 100) / 100, 0.4, 2)
		local spd = math.clamp((CFG.HaloSpeed or 100) / 100, 0.1, 4)

		-- 1. Ореол: два кольца с лёгким покачиванием.
		if hrp and head and CFG.Headgear and CFG.HeadType == "Ореол" then
			local bob = math.sin(clock * 2 * spd) * 0.1
			local basePos = head.Position + Vector3.new(0, (CFG.HaloHeight or 1.6) * scale + bob, 0)
			haloTop.Size = Vector3.new(0.06, 3.4 * scale, 3.4 * scale)
			haloTop.Color = headCol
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

		-- 2. Кристаллы / Cold Era: орбита с вращением вокруг своей оси.
		local cold = CFG.Aura and CFG.AuraType == "Cold Era"
		local count = cold and 8 or math.clamp(math.floor(CFG.CrystalCount or 6), 3, 8)
		if hrp and CFG.Aura and (CFG.AuraType == "Кристаллы" or CFG.AuraType == "Cold Era") then
			local radius = (cold and 2.7 or (CFG.CrystalRadius or 2.6)) * scale
			local coldCol = (CFG.AuraColor == "" and not CFG.RainbowMode)
				and Color3.fromRGB(176, 228, 255) or auraCol
			for i, p in ipairs(crystals) do
				if i <= count then
					local ang = clock * (cold and 0.75 or 1.3) * spd + i * (math.pi * 2 / count)
					local y = cold
						and (0.3 + math.sin(clock * 1.6 + i * 1.1) * 1.2)
						or (0.4 + math.sin(clock * 2 + i * 1.1) * 1.1)
					p.Size = cold
						and Vector3.new(0.3, 1.05, 0.3) * scale
						or Vector3.new(0.42, 0.42, 0.42) * scale
					p.Color = cold and coldCol or ((i % 2 == 0) and SECOND_COLOR or auraCol)
					p.Transparency = cold and 0.18 or 0.05
					p.CFrame = CFrame.new(hrp.Position + Vector3.new(math.cos(ang) * radius, y, math.sin(ang) * radius))
						* CFrame.Angles(math.rad(cold and 24 or 45), clock * (cold and 0.6 or 1.7) * spd + i,
							math.rad(cold and 14 or 45))
				else
					p.Transparency = 1
				end
			end
		else
			for _, p in ipairs(crystals) do p.Transparency = 1 end
		end

		-- 3. Энергосфера / Last Stand: три кольца в разных плоскостях.
		if hrp and CFG.Aura and (CFG.AuraType == "Энергосфера" or CFG.AuraType == "Last Stand") then
			local last = CFG.AuraType == "Last Stand"
			local pulse = (last and 2.6 or 4.4) * scale + math.sin(clock * 2.4) * (last and 0.18 or 0.35) * scale
			local center = hrp.Position + Vector3.new(0, 0.6 * scale, 0)
			for i, p in ipairs(sphere) do
				p.Size = Vector3.new(0.07, pulse, pulse)
				p.Color = (i == 2) and SECOND_COLOR or auraCol
				p.Transparency = last and 0.28 or (0.2 + i * 0.08)
				p.CFrame = CFrame.new(center)
					* CFrame.Angles(clock * ((last and (i == 1 and 1.4 or -1.4) or (0.8 + i * 0.25))), clock * 0.6, 0)
					* sphereAxis[i]
			end
		else
			for _, p in ipairs(sphere) do p.Transparency = 1 end
		end

		-- 4. Плащ света: вертикальные полосы за спиной.
		if hrp and CFG.Wings and CFG.WingType == "Плащ света" then
			for i, p in ipairs(cloak) do
				local wave = math.sin(clock * 2.2 + i * 0.8) * 0.12
				p.Size = Vector3.new(0.14 * scale, (3.2 + math.sin(clock * 1.6 + i) * 0.4) * scale, 0.05)
				p.Color = (i % 2 == 0) and SECOND_COLOR or wingCol
				p.Transparency = 0.35
				p.CFrame = hrp.CFrame * CFrame.new((i - 3) * 0.5 * scale, -0.2, 0.85 + wave)
					* CFrame.Angles(0, 0, math.rad(wave * 40))
			end
		else
			for _, p in ipairs(cloak) do p.Transparency = 1 end
		end

		-- 5. Пульс земли.
		if hrp and CFG.BottomCircle and CFG.BottomType == "Пульс земли" then
			pulseTimer += dt
			if pulseTimer >= 2.2 then
				pulseTimer = 0
				spawnPulse(hrp, bottomCol, scale)
			end
		else
			pulseTimer = 0
		end
	end)

	local tabVisuals = tabs["Персонаж"] or tabChar
end
ClearSightPart10Visuals()

-- ==========================================
-- 10.2 МИРОВЫЕ ВИЗУАЛЫ: САКУРА, РЕТРОВЕЙВ-СОЛНЦЕ, СВЕТЛЯЧКИ,
-- ПАРЯЩИЕ РУНЫ И ТУМАН У ЗЕМЛИ (ОДИН ТИКЕР, СВОЯ ПАПКА)
-- ==========================================
local function ClearSightPart13WorldExtras()
	local fx = Instance.new("Folder", vFolder)
	fx.Name = "ClearSightPart13FX"

	local function makeWorldPart(size, trans, mat, shape)
		local p = Instance.new("Part", fx)
		if shape then p.Shape = shape end
		p.Size = size
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Material = mat or Enum.Material.Neon
		p.Transparency = trans or 1
		return p
	end

	-- Явно заданный цвет важнее дефолта; в RainbowMode всегда радуга.
	local function resolveColor(key, defaultCol, phase)
		if CFG.RainbowMode then return getVisualColor(phase or 0, key) end
		if type(CFG[key]) == "string" and CFG[key] ~= "" then
			return getVisualColor(phase or 0, key)
		end
		return defaultCol
	end

	-- 1. Сакура: 40 тонких пластинок, кружащих вокруг камеры.
	local SAKURA_COUNT = 40
	local SAKURA_DEFAULT = Color3.fromRGB(255, 158, 207)
	local sakura = {}
	for i = 1, SAKURA_COUNT do
		local p = makeWorldPart(
			Vector3.new(0.12 + math.random() * 0.08, 0.025, 0.2 + math.random() * 0.12),
			1, Enum.Material.Neon)
		p.Name = "SakuraPetal"
		sakura[i] = {
			p = p,
			baseSize = p.Size,
			ox = (math.random() - 0.5) * 56,
			oy = -6 + math.random() * 24,
			oz = (math.random() - 0.5) * 56,
			sx = 1.0 + math.random() * 1.4,
			sy = 0.8 + math.random() * 1.2,
			sz = 0.9 + math.random() * 1.5,
			phase = math.random() * math.pi * 2,
			fall = 0.7 + math.random() * 0.9,
			sway = 0.7 + math.random() * 0.9,
		}
	end

	-- 2. Ретровейв-солнце: 9 неоновых полос на горизонте.
	local SUN_BANDS = 9
	local SUN_RADIUS = 150
	local SUN_DIST = 900
	local sunParts = {}
	local sunEdges = {
		{-0.95, -0.82}, {-0.81, -0.67}, {-0.66, -0.52}, {-0.51, -0.37},
		{-0.36, -0.22}, {-0.21, -0.06}, {0.05, 0.20}, {0.32, 0.47}, {0.62, 0.78},
	}
	for i = 1, SUN_BANDS do
		local p = makeWorldPart(Vector3.new(1, 1, 0.6), 1, Enum.Material.Neon)
		p.Name = "SynthSunBand"
		sunParts[i] = p
	end

	-- 3. Светлячки: 27 крошечных неоновых шариков.
	local FIREFLY_COUNT = 27
	local FIREFLY_DEFAULT = Color3.fromRGB(212, 255, 110)
	local fireflies = {}
	for i = 1, FIREFLY_COUNT do
		local s = 0.14 + math.random() * 0.08
		local p = makeWorldPart(Vector3.new(s, s, s), 1, Enum.Material.Neon, Enum.PartType.Ball)
		p.Name = "Firefly"
		fireflies[i] = {
			p = p,
			baseSize = s,
			angle = math.random() * math.pi * 2,
			radius = 4 + math.random() * 10,
			height = 0.5 + math.random() * 2.6,
			phase = math.random() * math.pi * 2,
			speed = 0.18 + math.random() * 0.22,
			blink = 1.2 + math.random() * 1.8,
			bob = 0.3 + math.random() * 0.4,
		}
	end

	-- 4. Парящие руны: 20 якорей с BillboardGui.
	local RUNE_CHARS = {
		"ᚠ", "ᚢ", "ᚦ", "ᚨ", "ᚱ", "ᚲ", "ᚷ", "ᚹ", "ᚺ", "ᚾ", "ᛁ", "ᛃ",
		"ᛇ", "ᛈ", "ᛉ", "ᛊ", "ᛏ", "ᛒ", "ᛖ", "ᛗ", "ᛚ", "ᛜ", "ᛞ", "ᛟ",
	}
	local RUNE_COUNT = 20
	local RUNE_HEIGHT = 12
	local runes = {}
	for i = 1, RUNE_COUNT do
		local anchor = makeWorldPart(Vector3.new(0.05, 0.05, 0.05), 1, Enum.Material.Neon)
		anchor.Name = "WorldRuneAnchor"
		local gui = Instance.new("BillboardGui", anchor)
		gui.Name = "RuneGui"
		gui.Size = UDim2.fromOffset(34, 38)
		gui.AlwaysOnTop = false
		gui.LightInfluence = 0
		gui.MaxDistance = 120
		gui.Enabled = false
		local label = Instance.new("TextLabel", gui)
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.SourceSansBold
		label.TextScaled = true
		label.Text = RUNE_CHARS[math.random(1, #RUNE_CHARS)]
		label.TextTransparency = 1
		label.TextColor3 = MAIN_COLOR
		runes[i] = {
			part = anchor,
			gui = gui,
			label = label,
			rune = label.Text,
			dx = (math.random() - 0.5) * 26,
			dz = (math.random() - 0.5) * 26,
			phase = math.random(),
			speed = 0.07 + math.random() * 0.06,
			wobble = 0.4 + math.random() * 0.5,
			phase2 = math.random() * math.pi * 2,
		}
	end

	-- 5. Туман у земли: невидимый плоский эмиттер 65×1.5×65.
	local mistPart = makeWorldPart(Vector3.new(65, 1.5, 65), 1, Enum.Material.SmoothPlastic)
	mistPart.Name = "GroundMistEmitter"
	local mistEmitter = Instance.new("ParticleEmitter", mistPart)
	mistEmitter.Name = "GroundMistParticles"
	mistEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mistEmitter.Enabled = false
	mistEmitter.Rate = 16
	mistEmitter.Lifetime = NumberRange.new(2.6, 4.2)
	mistEmitter.Speed = NumberRange.new(0.2, 0.7)
	mistEmitter.SpreadAngle = Vector2.new(180, 180)
	mistEmitter.LightEmission = 0.65
	mistEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 7),
		NumberSequenceKeypoint.new(0.45, 12),
		NumberSequenceKeypoint.new(1, 18),
	})
	mistEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.78),
		NumberSequenceKeypoint.new(0.6, 0.9),
		NumberSequenceKeypoint.new(1, 1),
	})
	mistEmitter.Color = ColorSequence.new(MAIN_COLOR)

	local sakuraActive = false
	local sunActive = false
	local fireflyActive = false
	local runesActive = false
	local mistActive = false

	ClearSight.tick(function(dt)
		local now = os.clock()
		local cam = workspace.CurrentCamera or camera
		local camPos = cam and cam.CFrame.Position or Vector3.zero
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local pScale = math.clamp((CFG.ParticleSize or 0.6) / 0.6, 0.5, 3)
		local pRange = math.clamp((CFG.ParticleRange or 24) / 24, 0.5, 4)

		-- 1. Лепестки сакуры.
		if CFG.Particles and CFG.ParticleStyle == "Сакура" and cam then
			if not sakuraActive then
				sakuraActive = true
				for _, e in ipairs(sakura) do e.p.Transparency = 0.12 end
			end
			for _, e in ipairs(sakura) do
				e.oy = e.oy - e.fall * dt
				e.ox = e.ox + (0.7 + math.sin(now * 0.9 + e.phase) * e.sway) * dt
				e.oz = e.oz + math.cos(now * 0.7 + e.phase) * 0.5 * dt
				if e.oy < -8 then
					e.oy = e.oy + 28
					e.ox = (math.random() - 0.5) * 56
					e.oz = (math.random() - 0.5) * 56
				end
				if e.ox > 28 then e.ox = e.ox - 56 elseif e.ox < -28 then e.ox = e.ox + 56 end
				if e.oz > 28 then e.oz = e.oz - 56 elseif e.oz < -28 then e.oz = e.oz + 56 end
				local swayX = math.sin(now * 1.3 + e.phase) * 0.5
				e.p.Size = e.baseSize * pScale
				e.p.CFrame = CFrame.new(camPos + Vector3.new((e.ox + swayX) * pRange, e.oy * pRange, e.oz * pRange))
					* CFrame.Angles(now * e.sx + e.phase, now * e.sy + e.phase * 2, now * e.sz)
				e.p.Color = resolveColor("SakuraColor", SAKURA_DEFAULT, e.phase * 0.12)
			end
		elseif sakuraActive then
			sakuraActive = false
			for _, e in ipairs(sakura) do e.p.Transparency = 1 end
		end

		-- 2. Ретровейв-солнце на горизонте (под-режим Black Hole Sky).
		if CFG.BlackHoleSky and (CFG.SkyObjectType == "Ретровейв-солнце" or CFG.SkyObjectType == "Оба") and cam then
			if not sunActive then
				sunActive = true
				for _, p in ipairs(sunParts) do p.Transparency = 0.04 end
			end
			local look = cam.CFrame.LookVector
			look = Vector3.new(look.X, 0, look.Z)
			if look.Magnitude < 0.05 then look = Vector3.new(0, 0, -1) else look = look.Unit end
			local center = camPos + look * SUN_DIST + Vector3.new(0, 140, 0)
			local topCol, bottomCol
			if CFG.RainbowMode then
				topCol = getVisualColor(0, "SynthSunColor")
				bottomCol = getVisualColor(0.5, "SynthSunColor")
			elseif type(CFG.SynthSunColor) == "string" and CFG.SynthSunColor ~= "" then
				topCol = getVisualColor(0, "SynthSunColor")
				bottomCol = topCol:Lerp(Color3.new(1, 1, 1), 0.22)
			else
				topCol = Color3.fromRGB(255, 46, 147)
				bottomCol = Color3.fromRGB(255, 174, 0)
			end
			for i, p in ipairs(sunParts) do
				local y0, y1 = sunEdges[i][1], sunEdges[i][2]
				local yc = (y0 + y1) * 0.5
				local half = (y1 - y0) * 0.5 * SUN_RADIUS
				local edge = math.max(math.abs(y0), math.abs(y1))
				if edge > 1 then edge = 1 end
				local chord = 2 * math.sqrt(math.max(0, 1 - edge * edge)) * SUN_RADIUS * 0.96
				local pos = center + Vector3.new(0, -yc * SUN_RADIUS, 0)
				p.Size = Vector3.new(chord, math.max(1, half * 2), 0.6)
				p.CFrame = CFrame.lookAt(pos, pos + look)
				p.Color = topCol:Lerp(bottomCol, (i - 1) / (SUN_BANDS - 1))
			end
		elseif sunActive then
			sunActive = false
			for _, p in ipairs(sunParts) do p.Transparency = 1 end
		end

		-- 3. Светлячки вокруг игрока.
		if CFG.Particles and CFG.ParticleStyle == "Светлячки" and (hrp or cam) then
			if not fireflyActive then
				fireflyActive = true
				for _, e in ipairs(fireflies) do e.p.Transparency = 0.5 end
			end
			local base = hrp and hrp.Position or camPos
			for _, e in ipairs(fireflies) do
				local ang = e.angle + now * e.speed
				local r = (e.radius + math.sin(now * 0.4 + e.phase) * 1.4) * pRange
				local y = (e.height + math.sin(now * 0.8 + e.phase * 1.7) * e.bob) * pRange
				local x = math.cos(ang) * r
				local z = math.sin(ang) * r
				e.p.CFrame = CFrame.new(base + Vector3.new(x + math.sin(now * 0.6 + e.phase) * 0.6, y, z))
				e.p.Size = Vector3.new(e.baseSize, e.baseSize, e.baseSize) * pScale
				e.p.Color = resolveColor("FirefliesColor", FIREFLY_DEFAULT, e.phase * 0.1)
				e.p.Transparency = 0.5 + math.sin(now * e.blink + e.phase) * 0.45
			end
		elseif fireflyActive then
			fireflyActive = false
			for _, e in ipairs(fireflies) do e.p.Transparency = 1 end
		end

		-- 4. Парящие руны.
		if CFG.Particles and CFG.ParticleStyle == "Руны" and (hrp or cam) then
			if not runesActive then
				runesActive = true
				for _, e in ipairs(runes) do e.gui.Enabled = true end
			end
			local base = hrp and hrp.Position or camPos
			for i, e in ipairs(runes) do
				e.phase = (e.phase + dt * e.speed) % 1
				local fade = 1
				if e.phase < 0.15 then
					fade = e.phase / 0.15
				elseif e.phase > 0.65 then
					fade = (1 - e.phase) / 0.35
				end
				local wob = math.sin(now * 0.6 + e.phase2) * e.wobble
				local y = (-3 + e.phase * RUNE_HEIGHT) * pRange
				e.part.CFrame = CFrame.new(base + Vector3.new(
					e.dx * pRange + wob, y, e.dz * pRange + math.cos(now * 0.5 + e.phase2) * 0.35))
				e.gui.Size = UDim2.fromOffset(34 * pScale, 38 * pScale)
				e.label.TextTransparency = 1 - math.clamp(fade, 0, 1)
				e.label.TextColor3 = getVisualColor(i * 0.05 + e.phase * 0.2, "WorldRunesColor")
			end
		elseif runesActive then
			runesActive = false
			for _, e in ipairs(runes) do
				e.gui.Enabled = false
				e.part.Transparency = 1
			end
		end

		-- 5. Неоновый туман у земли.
		if CFG.Particles and CFG.ParticleStyle == "Туман у земли" and hrp then
			if not mistActive then
				mistActive = true
				mistEmitter.Enabled = true
			end
			local base = hrp.Position
			mistPart.Size = Vector3.new(65 * pRange, 1.5, 65 * pRange)
			mistPart.CFrame = CFrame.new(base.X, base.Y - 2.6, base.Z)
			mistEmitter.Rate = 16 * math.clamp(pScale, 1, 2)
			mistEmitter.Color = ColorSequence.new(
				getVisualColor(0, "GroundMistColor"),
				getVisualColor(0.3, "GroundMistColor"))
		elseif mistActive then
			mistActive = false
			mistEmitter.Enabled = false
		end
	end)

	ClearSight.worldExtrasUnload = function()
		if fx.Parent then fx:Destroy() end
		table.clear(sakura)
		table.clear(sunParts)
		table.clear(fireflies)
		table.clear(runes)
		sakuraActive, sunActive, fireflyActive, runesActive, mistActive = false, false, false, false, false
	end
end
ClearSightPart13WorldExtras()

-- ==========================================
-- 14. БОЕВЫЕ, КАМЕРНЫЕ И HUD-ВИЗУАЛЫ
-- Эффекты убийства, хитмаркер, лучи выстрелов, наклон камеры,
-- клавиши (Keystrokes) и виньетка/кино-полосы.
-- ==========================================
local function ClearSightPart13CombatHud()
	CFG.KillEffectType = CFG.KillEffectType or "Столб света"
	CFG.KillEffectColor = CFG.KillEffectColor or ""
	CFG.HitmarkerSound = CFG.HitmarkerSound or "Колокольчик"
	CFG.HitmarkerColor = CFG.HitmarkerColor or ""
	CFG.ShotTracerColor = CFG.ShotTracerColor or ""
	CFG.CameraTiltAngle = math.clamp(tonumber(CFG.CameraTiltAngle) or 3.5, 1, 8)
	CFG.KeystrokesX = CFG.KeystrokesX or -99999
	CFG.KeystrokesY = CFG.KeystrokesY or -99999
	CFG.VignetteMode = CFG.VignetteMode or "Нет"
	CFG.VignetteLowHp = (CFG.VignetteLowHp == nil) and true or CFG.VignetteLowHp
	CFG.VignetteColor = CFG.VignetteColor or ""

	local p14Folder = Instance.new("Folder", vFolder)
	p14Folder.Name = "ClearSightPart13CombatFX"

	local function makePart(size, shape, col, trans, mat)
		local p = Instance.new("Part", p14Folder)
		if shape then p.Shape = shape end
		p.Size = size
		p.Material = mat or Enum.Material.Neon
		p.Color = col or Color3.new(1, 1, 1)
		p.Transparency = trans or 0
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		return p
	end

	-- 1. Эффекты убийства: луч, молния или осколки в точке смерти.
	local killRay = RaycastParams.new()
	killRay.FilterType = Enum.RaycastFilterType.Exclude

	local function groundBelow(pos)
		local char = player.Character
		killRay.FilterDescendantsInstances = char and {char, vFolder} or {vFolder}
		local hit = workspace:Raycast(pos + Vector3.new(0, 1.5, 0), Vector3.new(0, -16, 0), killRay)
		return hit and hit.Position or (pos - Vector3.new(0, 2.6, 0))
	end

	local function spawnKillBeam(pos, col)
		local base = groundBelow(pos)
		local beam = makePart(Vector3.new(112, 1.5, 1.5), Enum.PartType.Cylinder, col, 0.04)
		beam.CFrame = CFrame.new(base + Vector3.new(0, 55.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
		TweenService:Create(beam, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
		}):Play()
		Debris:AddItem(beam, 0.95)
		local ring = makePart(Vector3.new(0.14, 2.6, 2.6), Enum.PartType.Cylinder, col, 0.02)
		ring.CFrame = CFrame.new(base + Vector3.new(0, 0.28, 0)) * CFrame.Angles(0, 0, math.rad(90))
		TweenService:Create(ring, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.14, 16, 16),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.95)
	end

	local function spawnKillLightning(pos, col)
		local top = pos + Vector3.new(0, 56, 0)
		local steps = 8
		local prev = top
		for i = 1, steps do
			local t = i / steps
			local nxt = top:Lerp(pos, t)
			if i < steps then
				nxt = nxt + Vector3.new((math.random() - 0.5) * 6, (math.random() - 0.5) * 2, (math.random() - 0.5) * 6)
			end
			local mid = (prev + nxt) * 0.5
			local len = math.max((nxt - prev).Magnitude, 0.2)
			local seg = makePart(Vector3.new(0.16, 0.16, len), nil, col, 0.02)
			seg.CFrame = CFrame.lookAt(mid, nxt)
			TweenService:Create(seg, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
			}):Play()
			Debris:AddItem(seg, 0.5)
			prev = nxt
		end
		local flash = makePart(Vector3.new(0.2, 0.2, 0.2), nil, col, 1)
		flash.CFrame = CFrame.new(pos)
		local light = Instance.new("PointLight", flash)
		light.Color = col
		light.Range = 30
		light.Brightness = 9
		TweenService:Create(light, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Brightness = 0,
			Range = 8,
		}):Play()
		Debris:AddItem(flash, 0.55)
	end

	local function spawnKillShards(pos, col)
		local col2 = getVisualColor(0.3, "KillEffectColor")
		local count = math.random(12, 16)
		for i = 1, count do
			local shard = Instance.new("WedgePart", p14Folder)
			shard.Anchored = true
			shard.CanCollide, shard.CanQuery, shard.CanTouch = false, false, false
			shard.CastShadow = false
			shard.Material = Enum.Material.Neon
			shard.Color = (i % 2 == 0) and col2 or col
			shard.Transparency = 0.04
			shard.Size = Vector3.new(
				0.26 + math.random() * 0.24,
				0.6 + math.random() * 0.7,
				0.18 + math.random() * 0.16)
			local ang = (i - 1) / count * math.pi * 2 + math.random() * 0.5
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			local startPos = pos + dir * 0.4 + Vector3.new(0, (math.random() - 0.5) * 1.2, 0)
			local endPos = pos + dir * (5 + math.random() * 6) + Vector3.new(0, 1.2 + math.random() * 3.2, 0)
			shard.CFrame = CFrame.new(startPos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			TweenService:Create(shard, TweenInfo.new(0.78, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(endPos) * CFrame.Angles(math.random() * 12, math.random() * 12, math.random() * 12),
				Transparency = 1,
			}):Play()
			Debris:AddItem(shard, 0.84)
		end
	end

	local function spawnKillEffect(model)
		local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head")
		if not root or not root:IsA("BasePart") then return end
		local pos = root.Position
		local col = getVisualColor(0, "KillEffectColor")
		local kind = CFG.KillEffectType or "Столб света"
		if kind == "Молния" then
			spawnKillLightning(pos, col)
		elseif kind == "Осколки" then
			spawnKillShards(pos, col)
		else
			spawnKillBeam(pos, col)
		end
	end

	local killWatch = {}

	-- 2. Хитмаркер: четыре диагональных штриха в центре экрана и звук.
	local hmLayer = Instance.new("Frame", gui)
	hmLayer.Name = "ClearSightHitmarker"
	hmLayer.AnchorPoint = Vector2.new(0.5, 0.5)
	hmLayer.Position = UDim2.fromScale(0.5, 0.5)
	hmLayer.Size = UDim2.fromOffset(44, 44)
	hmLayer.BackgroundTransparency = 1
	hmLayer.BorderSizePixel = 0
	hmLayer.ZIndex = 6
	hmLayer.Visible = false
	local hmStrokes = {}
	local hmDefs = {
		{0.22, 0.22, 45},
		{0.78, 0.22, -45},
		{0.22, 0.78, -45},
		{0.78, 0.78, 45},
	}
	for i, d in ipairs(hmDefs) do
		local s = Instance.new("Frame", hmLayer)
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromScale(d[1], d[2])
		s.Size = UDim2.fromOffset(2, 11)
		s.BackgroundColor3 = MAIN_COLOR
		s.BackgroundTransparency = 1
		s.BorderSizePixel = 0
		s.Rotation = d[3]
		hmStrokes[i] = s
	end
	local hitmarkerSound = SoundService:FindFirstChild("ClearSightHitmarkerSound") or Instance.new("Sound", SoundService)
	hitmarkerSound.Name = "ClearSightHitmarkerSound"
	local HIT_SOUNDS = {
		["Колокольчик"] = { id = "rbxassetid://6042053626", speed = 1.0, vol = 0.45 },
		["Щелчок"] = { id = "rbxassetid://12222216", speed = 1.15, vol = 0.5 },
		["Звон"] = { id = "rbxassetid://552900451", speed = 1.0, vol = 0.5 },
	}
	local function playHitmarkerSound()
		local preset = HIT_SOUNDS[CFG.HitmarkerSound] or HIT_SOUNDS["Колокольчик"]
		hitmarkerSound.SoundId = preset.id
		hitmarkerSound.PlaybackSpeed = preset.speed
		hitmarkerSound.Volume = preset.vol
		hitmarkerSound:Play()
	end
	local hmToken = 0
	local hmTweens = {}
	_G.ClearSightTriggerHitmarker = function()
		if not (CFG.HitEffectMyHits and CFG.Hitmarker) then return end
		hmToken += 1
		local tok = hmToken
		for _, tw in ipairs(hmTweens) do pcall(function() tw:Cancel() end) end
		table.clear(hmTweens)
		local col = getVisualColor(0, "HitmarkerColor")
		hmLayer.Visible = true
		hmLayer.Size = UDim2.fromOffset(42, 42)
		local info = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		local tw = TweenService:Create(hmLayer, info, { Size = UDim2.fromOffset(64, 64) })
		tw:Play()
		hmTweens[#hmTweens + 1] = tw
		for _, s in ipairs(hmStrokes) do
			s.BackgroundColor3 = col
			s.BackgroundTransparency = 0
			local stw = TweenService:Create(s, info, { BackgroundTransparency = 1 })
			stw:Play()
			hmTweens[#hmTweens + 1] = stw
		end
		playHitmarkerSound()
		task.delay(0.23, function()
			if hmToken == tok and hmLayer.Parent then
				hmLayer.Visible = false
			end
		end)
	end

	-- 3. Лучи выстрелов: тонкий луч от правой руки к точке Raycast (до 220 студов).
	local shotRay = RaycastParams.new()
	shotRay.FilterType = Enum.RaycastFilterType.Exclude
	bind(UIS.InputBegan, function(inp, gpe)
		if gpe or menuOpen or not CFG.HitEffectMyHits or not CFG.ShotTracers then return end
		if inp.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
		if not camera then return end
		local myChar = player.Character
		local hand = myChar and (myChar:FindFirstChild("RightHand") or myChar:FindFirstChild("Right Arm"))
		if hand and not hand:IsA("BasePart") then hand = nil end
		if not hand then
			hand = myChar and myChar:FindFirstChild("HumanoidRootPart")
		end
		if not hand or not hand:IsA("BasePart") then return end
		local ray = camera:ViewportPointToRay(inp.Position.X, inp.Position.Y)
		shotRay.FilterDescendantsInstances = myChar and {myChar, vFolder} or {vFolder}
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 220, shotRay)
		local endPos = hit and hit.Position or (ray.Origin + ray.Direction * 220)
		local startPos = hand.Position
		local delta = endPos - startPos
		local dist = delta.Magnitude
		if dist < 0.5 then return end
		local tracer = makePart(Vector3.new(0.12, 0.12, dist), nil, getVisualColor(0, "ShotTracerColor"), 0.06)
		tracer.CFrame = CFrame.lookAt((startPos + endPos) * 0.5, endPos)
		TweenService:Create(tracer, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
		}):Play()
		Debris:AddItem(tracer, 0.45)
	end)

	-- 4. Наклон камеры при стрейфах: roll после камеры (Camera + 1),
	-- 4:3-растяжение в Части 5 идёт ещё позже (Camera + 2).
	local tiltBound = false
	local tiltRoll = 0
	local function tiltRender(dt)
		if not camera then return end
		local target = 0
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local lateral = hum.MoveDirection:Dot(camera.CFrame.RightVector)
			local maxAngle = math.clamp(tonumber(CFG.CameraTiltAngle) or 3.5, 1, 8)
			local boost = dashBusy and 1.4 or 1
			target = math.clamp(-lateral, -1, 1) * maxAngle * boost
		end
		tiltRoll += (target - tiltRoll) * math.clamp(dt * 10, 0, 1)
		if math.abs(tiltRoll) < 0.01 then tiltRoll = 0 end
		if tiltRoll ~= 0 then
			camera.CFrame = camera.CFrame * CFrame.Angles(0, 0, math.rad(tiltRoll))
		end
	end
	local function setCameraTilt(on)
		if on and not tiltBound then
			tiltRoll = 0
			RunService:BindToRenderStep("ClearSightCameraTilt", Enum.RenderPriority.Camera.Value + 1, tiltRender)
			tiltBound = true
		elseif not on and tiltBound then
			RunService:UnbindFromRenderStep("ClearSightCameraTilt")
			tiltBound = false
			tiltRoll = 0
		end
	end
	setCameraTilt(CFG.HyperFOV and CFG.CameraTilt)
	_G.ClearSightSetCameraTilt = setCameraTilt

	-- 6. Виньетка / кино-полосы: слой ZIndex=0 под меню и HUD, клики не блокирует.
	local vignetteLayer = Instance.new("Frame", gui)
	vignetteLayer.Name = "ClearSightVignetteLayer"
	vignetteLayer.Position = UDim2.fromScale(0, 0)
	vignetteLayer.Size = UDim2.fromScale(1, 1)
	vignetteLayer.BackgroundTransparency = 1
	vignetteLayer.BorderSizePixel = 0
	vignetteLayer.Active = false
	vignetteLayer.ZIndex = 0
	vignetteLayer.ClipsDescendants = false
	local VIGNETTE_DARK = Color3.fromRGB(6, 6, 10)
	local function makeVignetteEdge(position, size, rotation)
		local edge = Instance.new("Frame", vignetteLayer)
		edge.Position = position
		edge.Size = size
		edge.BackgroundColor3 = VIGNETTE_DARK
		edge.BackgroundTransparency = 0
		edge.BorderSizePixel = 0
		edge.Active = false
		edge.ZIndex = 0
		edge.Visible = false
		local grad = Instance.new("UIGradient", edge)
		grad.Rotation = rotation
		grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(0.45, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		})
		return edge
	end
	local vignetteEdges = {
		makeVignetteEdge(UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.26), 90),
		makeVignetteEdge(UDim2.fromScale(0, 0.74), UDim2.fromScale(1, 0.26), 270),
		makeVignetteEdge(UDim2.fromScale(0, 0), UDim2.fromScale(0.26, 1), 0),
		makeVignetteEdge(UDim2.fromScale(0.74, 0), UDim2.fromScale(0.26, 1), 180),
	}
	local function makeCinemaBar(position)
		local bar = Instance.new("Frame", vignetteLayer)
		bar.Position = position
		bar.Size = UDim2.fromScale(1, 0.07)
		bar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		bar.BackgroundTransparency = 0.02
		bar.BorderSizePixel = 0
		bar.Active = false
		bar.ZIndex = 0
		bar.Visible = false
		return bar
	end
	local cinemaTop = makeCinemaBar(UDim2.fromScale(0, 0))
	local cinemaBottom = makeCinemaBar(UDim2.fromScale(0, 0.93))

	-- 5. Keystrokes HUD: W / A S D / SPACE / LMB RMB + CPS.
	local ksFrame = Instance.new("Frame", gui)
	ksFrame.Name = "ClearSightKeystrokes"
	ksFrame.AnchorPoint = Vector2.new(1, 1)
	ksFrame.Position = UDim2.new(1, -16, 1, -16)
	ksFrame.Size = UDim2.fromOffset(144, 135)
	themeBg(ksFrame, "bgBottom")
	ksFrame.BackgroundTransparency = 0.06
	ksFrame.BorderSizePixel = 0
	ksFrame.ZIndex = 0
	ksFrame.Visible = false
	corner(ksFrame, 4)
	stroke(ksFrame, THEME.stroke, 0.15, 1)
	local function makeKeyCell(text, x, y, w)
		local cell = Instance.new("TextLabel", ksFrame)
		cell.Text = text
		cell.Position = UDim2.fromOffset(x, y)
		cell.Size = UDim2.fromOffset(w, 24)
		cell.Font = Enum.Font.GothamMedium
		cell.TextSize = 10
		cell.BorderSizePixel = 0
		themeBg(cell, "off")
		cell.BackgroundTransparency = 0.12
		themeText(cell, "text")
		corner(cell, 3)
		return cell
	end
	local ksCells = {
		W = makeKeyCell("W", 52, 8, 40),
		A = makeKeyCell("A", 8, 37, 40),
		S = makeKeyCell("S", 52, 37, 40),
		D = makeKeyCell("D", 96, 37, 40),
		SPACE = makeKeyCell("SPACE", 8, 66, 128),
		LMB = makeKeyCell("LMB", 8, 95, 40),
		RMB = makeKeyCell("RMB", 52, 95, 40),
	}
	local cpsLabel = Instance.new("TextLabel", ksFrame)
	cpsLabel.Position = UDim2.fromOffset(96, 95)
	cpsLabel.Size = UDim2.fromOffset(40, 24)
	cpsLabel.BackgroundTransparency = 1
	cpsLabel.Font = Enum.Font.GothamBold
	cpsLabel.TextSize = 9
	cpsLabel.Text = "CPS 0"
	themeText(cpsLabel, "accent")
	UI.makeHudDraggable(ksFrame, "KeystrokesX", "KeystrokesY")

	local keyMap = {
		[Enum.KeyCode.W] = ksCells.W,
		[Enum.KeyCode.A] = ksCells.A,
		[Enum.KeyCode.S] = ksCells.S,
		[Enum.KeyCode.D] = ksCells.D,
		[Enum.KeyCode.Space] = ksCells.SPACE,
	}
	local cpsClicks = {}
	local function paintKsCell(cell, lit)
		if not cell or not cell.Parent then return end
		if lit then
			cell.BackgroundColor3 = THEME.accent
			cell.BackgroundTransparency = 0.05
			cell.TextColor3 = contrastText(THEME.accent)
		else
			themeBg(cell, "off")
			cell.BackgroundTransparency = 0.12
			themeText(cell, "text")
		end
	end
	bind(UIS.InputBegan, function(inp)
		if not (CFG.UiVisuals and CFG.Keystrokes) then return end
		local keyCell = keyMap[inp.KeyCode]
		if keyCell then paintKsCell(keyCell, true) end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			paintKsCell(ksCells.LMB, true)
			cpsClicks[#cpsClicks + 1] = os.clock()
		elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
			paintKsCell(ksCells.RMB, true)
			cpsClicks[#cpsClicks + 1] = os.clock()
		end
	end)
	bind(UIS.InputEnded, function(inp)
		local keyCell = keyMap[inp.KeyCode]
		if keyCell then paintKsCell(keyCell, false) end
		if inp.UserInputType == Enum.UserInputType.MouseButton1 then
			paintKsCell(ksCells.LMB, false)
		elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
			paintKsCell(ksCells.RMB, false)
		end
	end)

	local ksActive = false
	local ksLastCps = -1
	local vignetteActive = false
	local barsActive = false
	local vigRed = 0
	local lastVigR, lastVigG, lastVigB = -1, -1, -1

	ClearSight.tick(function(dt)
		local now = os.clock()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")

		-- 1. Эффекты убийства: переход здоровья в <= 0 один раз на смерть.
		if CFG.HitEffectMyHits and (CFG.KillEffectType or "Нет") ~= "Нет" then
			for _, entry in ipairs(trackedModels) do
				local m = entry.model
				local eh = entry.hum
				if m and m.Parent and eh and eh.Health > 0 and not killWatch[m] then
					killWatch[m] = { hum = eh, prev = eh.Health }
				end
			end
			for model, rec in pairs(killWatch) do
				local mHum = rec.hum
				if not model.Parent or not mHum or not mHum.Parent then
					killWatch[model] = nil
				else
					local hp = mHum.Health
					if rec.prev > 0 and hp <= 0 then
						killWatch[model] = nil
						spawnKillEffect(model)
					elseif hp > 0 then
						rec.prev = hp
					end
				end
			end
		elseif next(killWatch) ~= nil then
			table.clear(killWatch)
		end

		-- 5. Keystrokes HUD: окно CPS 1 секунда.
		if CFG.UiVisuals and CFG.Keystrokes then
			if not ksActive then
				ksActive = true
				ksLastCps = -1
				ksFrame.Visible = true
			end
			local cutoff = now - 1
			while cpsClicks[1] and cpsClicks[1] < cutoff do
				table.remove(cpsClicks, 1)
			end
			local cps = #cpsClicks
			if cps ~= ksLastCps then
				ksLastCps = cps
				cpsLabel.Text = "CPS " .. cps
			end
		elseif ksActive then
			ksActive = false
			ksFrame.Visible = false
			table.clear(cpsClicks)
			ksLastCps = -1
			cpsLabel.Text = "CPS 0"
			for _, cell in pairs(ksCells) do paintKsCell(cell, false) end
		end

		-- 6. Виньетка / кино-полосы.
		local mode = (CFG.UiVisuals and (CFG.VignetteMode or "Нет") ~= "Нет") and (CFG.VignetteMode or "Нет") or ""
		local showVig = (mode == "Виньетка" or mode == "Оба")
		local showBars = (mode == "Кино-полосы" or mode == "Оба")
		if showVig ~= vignetteActive then
			vignetteActive = showVig
			for _, edge in ipairs(vignetteEdges) do edge.Visible = showVig end
			if not showVig then vigRed = 0 end
			lastVigR, lastVigG, lastVigB = -1, -1, -1
		end
		if showBars ~= barsActive then
			barsActive = showBars
			cinemaTop.Visible = showBars
			cinemaBottom.Visible = showBars
		end
		if showVig then
			local targetRed = 0
			if CFG.VignetteLowHp and hum and hum.MaxHealth > 0 and hum.Health > 0
				and (hum.Health / hum.MaxHealth) < 0.3 then
				targetRed = 1
			end
			vigRed += (targetRed - vigRed) * math.clamp(dt * 6, 0, 1)
			local pulse = 0.6 + 0.4 * math.sin(now * 6.5)
			local base
			if CFG.RainbowMode then
				base = getVisualColor(0, "VignetteColor")
			elseif type(CFG.VignetteColor) == "string" and CFG.VignetteColor ~= "" then
				base = getVisualColor(0, "VignetteColor")
			else
				base = VIGNETTE_DARK
			end
			local col = base:Lerp(Color3.fromRGB(235, 45, 55), math.clamp(vigRed * pulse, 0, 1))
			if math.abs(col.R - lastVigR) > 0.004
				or math.abs(col.G - lastVigG) > 0.004
				or math.abs(col.B - lastVigB) > 0.004 then
				lastVigR, lastVigG, lastVigB = col.R, col.G, col.B
				for _, edge in ipairs(vignetteEdges) do edge.BackgroundColor3 = col end
			end
		end
	end)

	_G.ClearSightPart13Unload = function()
		if ClearSight.worldExtrasUnload then pcall(ClearSight.worldExtrasUnload) end
		setCameraTilt(false)
		pcall(function() RunService:UnbindFromRenderStep("ClearSightCameraTilt") end)
		_G.ClearSightTriggerHitmarker = nil
		hmToken += 1
		for _, tw in ipairs(hmTweens) do pcall(function() tw:Cancel() end) end
		table.clear(hmTweens)
		if hmLayer and hmLayer.Parent then hmLayer:Destroy() end
		if hitmarkerSound and hitmarkerSound.Parent then
			hitmarkerSound:Stop()
			hitmarkerSound:Destroy()
		end
		if ksFrame and ksFrame.Parent then ksFrame:Destroy() end
		if vignetteLayer and vignetteLayer.Parent then vignetteLayer:Destroy() end
		if p14Folder and p14Folder.Parent then p14Folder:Destroy() end
		table.clear(killWatch)
		table.clear(cpsClicks)
	end
end
ClearSightPart13CombatHud()

-- ==========================================
-- 14. FPV-ДРОН
-- ==========================================
function ClearSightPart14Drone()
	local S = {
		active = false,
		detonating = false,
		token = 0,
		drone = nil,
		osd = nil,
		sound = nil,
	}
	local savedState = nil
	local spawnChar = nil
	local spawnCF = nil
	local pos = Vector3.zero
	local vel = Vector3.zero
	local yaw, pitch = 0, 0
	local bodyPitch, bodyRoll = 0, 0
	local rotorAngle = 0
	local rearView = false
	local lmbQueued = false
	local hitDelayUntil = 0
	local mouseLocked = false
	local droneFolder = nil
	local camAnchor = nil
	local trailObj = nil
	local blastAnchor = nil
	local flingTargets = {}
	local droneParts = {}
	local neonParts = {}
	local osdData = nil
	local osdRoll = 0
	local osdSpeedScroll = 0
	local droneHidden = nil
	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Exclude
	local OSD_WHITE = Color3.fromRGB(245, 248, 255)
	local OSD_BLACK = Color3.fromRGB(0, 0, 0)

	local function getLiveCam()
		return workspace.CurrentCamera or camera
	end

	local function isKeyDown(keyCode)
		local ok, res = pcall(function()
			return UIS:IsKeyDown(keyCode)
		end)
		return ok and res == true
	end

	local function zeroCharVelocity(char)
		if not char then return end
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.AssemblyLinearVelocity = Vector3.zero
				obj.AssemblyAngularVelocity = Vector3.zero
			end
		end
	end

	local function makeDronePart(parent, name, size, color, material, shape, transparency)
		local p = Instance.new("Part", parent)
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.Metal
		if shape then p.Shape = shape end
		if transparency ~= nil then p.Transparency = transparency end
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CastShadow = false
		return p
	end

	local function destroyDroneModel()
		if droneFolder and droneFolder.Parent then droneFolder:Destroy() end
		local old = vFolder:FindFirstChild("ClearSightFpvDrone")
		if old and old ~= droneFolder then old:Destroy() end
		droneFolder = nil
		S.drone = nil
		camAnchor = nil
		trailObj = nil
		droneHidden = nil
		table.clear(droneParts)
		table.clear(neonParts)
	end

	local function addOsdStroke(obj)
		local st = Instance.new("UIStroke", obj)
		st.Color = OSD_BLACK
		st.Thickness = 1.2
		st.Transparency = 0.25
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		return st
	end

	local function osdLine(parent, name, size, pos, anchor, rotation)
		local f = Instance.new("Frame", parent)
		f.Name = name
		f.Size = size
		f.Position = pos or UDim2.fromOffset(0, 0)
		if anchor then f.AnchorPoint = anchor end
		f.BackgroundColor3 = OSD_WHITE
		f.BackgroundTransparency = 0
		f.BorderSizePixel = 0
		if rotation then f.Rotation = rotation end
		addOsdStroke(f)
		return f
	end

	local function osdBox(parent, name, size, pos, anchor)
		local f = Instance.new("Frame", parent)
		f.Name = name
		f.Size = size or UDim2.fromOffset(0, 0)
		if pos then f.Position = pos end
		if anchor then f.AnchorPoint = anchor end
		f.BackgroundTransparency = 1
		f.BorderSizePixel = 0
		f.Active = false
		return f
	end

	local function destroyOsd()
		if S.osd and S.osd.Parent then S.osd:Destroy() end
		local old = gui:FindFirstChild("FpvOsd")
		if old and old ~= S.osd then old:Destroy() end
		S.osd = nil
		osdData = nil
	end

	local function createOsd()
		destroyOsd()
		local root = Instance.new("Frame", gui)
		root.Name = "FpvOsd"
		root.Size = UDim2.fromScale(1, 1)
		root.BackgroundTransparency = 1
		root.BorderSizePixel = 0
		root.Active = false
		root.ZIndex = 2
		root.Visible = false
		S.osd = root

		-- Центральное полое кольцо: тёмный внешний контур + белое кольцо 2 px.
		local ring = osdBox(root, "CenterRing", UDim2.fromOffset(14, 14), UDim2.new(0.5, 0, 0.5, 0), Vector2.new(0.5, 0.5))
		local ringCorner = Instance.new("UICorner", ring)
		ringCorner.CornerRadius = UDim.new(0, 7)
		local ringOutline = Instance.new("UIStroke", ring)
		ringOutline.Color = OSD_BLACK
		ringOutline.Thickness = 4.4
		ringOutline.Transparency = 0.25
		ringOutline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		local ringWhite = osdBox(ring, "WhiteRing", UDim2.fromScale(1, 1), UDim2.new(0, 0, 0, 0))
		local whiteCorner = Instance.new("UICorner", ringWhite)
		whiteCorner.CornerRadius = UDim.new(0, 7)
		local whiteStroke = Instance.new("UIStroke", ringWhite)
		whiteStroke.Color = OSD_WHITE
		whiteStroke.Thickness = 2
		whiteStroke.Transparency = 0
		whiteStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

		-- Искусственный горизонт: две полоски по бокам кольца.
		local horizon = osdBox(root, "Horizon", UDim2.fromOffset(0, 0), UDim2.new(0.5, 0, 0.5, 0), Vector2.new(0.5, 0.5))
		osdLine(horizon, "LeftBar", UDim2.fromOffset(22, 2), UDim2.new(0, -14, 0.5, 0), Vector2.new(1, 0.5))
		osdLine(horizon, "RightBar", UDim2.fromOffset(22, 2), UDim2.new(0, 14, 0.5, 0), Vector2.new(0, 0.5))

		-- Верхняя шкала компаса: только штрихи, без букв и цифр.
		local compass = osdBox(root, "Compass", UDim2.fromOffset(260, 22), UDim2.new(0.5, 0, 0.13, 0), Vector2.new(0.5, 0.5))
		compass.ClipsDescendants = true
		local compassTicks = {}
		for i = 0, 31 do
			local long = (i % 2 == 0)
			local tick = osdLine(compass, "Tick" .. tostring(i), UDim2.fromOffset(2, long and 10 or 5), UDim2.new(0, 0, 0.5, 0), Vector2.new(0.5, 0.5))
			compassTicks[#compassTicks + 1] = {frame = tick, base = i * 10}
		end
		local compassMarker = osdBox(root, "CompassMarker", UDim2.fromOffset(12, 8), UDim2.new(0.5, 0, 0.13, -13), Vector2.new(0.5, 0.5))
		osdLine(compassMarker, "ArmLeft", UDim2.fromOffset(6, 2), UDim2.new(0.5, -2.12, 0.5, 0), Vector2.new(0.5, 0.5), 45)
		osdLine(compassMarker, "ArmRight", UDim2.fromOffset(6, 2), UDim2.new(0.5, 2.12, 0.5, 0), Vector2.new(0.5, 0.5), -45)

		local function makeScale(name, posX, mirrored)
			local scale = osdBox(root, name, UDim2.fromOffset(28, 210), UDim2.new(posX, 0, 0.5, 0), Vector2.new(0.5, 0.5))
			scale.ClipsDescendants = true
			local lineX = mirrored and 1 or 25
			osdLine(scale, "Line", UDim2.fromOffset(2, 210), UDim2.new(0, lineX, 0.5, 0), Vector2.new(0, 0.5))
			local ticks = {}
			local tickX = mirrored and 3 or 25
			local tickAnchor = mirrored and Vector2.new(0, 0.5) or Vector2.new(1, 0.5)
			for i = 0, 25 do
				local long = (i % 2 == 0)
				local tick = osdLine(scale, "Tick" .. tostring(i), UDim2.fromOffset(long and 10 or 5, 2), UDim2.new(0, tickX, 0, 0), tickAnchor)
				ticks[#ticks + 1] = {frame = tick, base = i * 9, x = tickX}
			end
			local marker = osdBox(scale, "Marker", UDim2.fromOffset(12, 12), UDim2.new(0, mirrored and 4 or 24, 0.5, 0), Vector2.new(0.5, 0.5))
			if mirrored then
				osdLine(marker, "ArmTop", UDim2.fromOffset(6, 2), UDim2.new(0.5, 2.12, 0.5, -2.12), Vector2.new(0.5, 0.5), -45)
				osdLine(marker, "ArmBottom", UDim2.fromOffset(6, 2), UDim2.new(0.5, 2.12, 0.5, 2.12), Vector2.new(0.5, 0.5), 45)
			else
				osdLine(marker, "ArmTop", UDim2.fromOffset(6, 2), UDim2.new(0.5, -2.12, 0.5, -2.12), Vector2.new(0.5, 0.5), 45)
				osdLine(marker, "ArmBottom", UDim2.fromOffset(6, 2), UDim2.new(0.5, -2.12, 0.5, 2.12), Vector2.new(0.5, 0.5), -45)
			end
			return ticks
		end

		osdData = {
			horizon = horizon,
			compassTicks = compassTicks,
			leftTicks = makeScale("SpeedScale", 0.24, false),
			rightTicks = makeScale("AltScale", 0.76, true),
		}
	end

	local function updateOsd(dt, speedMag)
		if not osdData or not S.osd then return end
		local targetRoll = math.deg(bodyRoll) * 0.9
		osdRoll = osdRoll + (targetRoll - osdRoll) * math.clamp(dt * 8, 0, 1)
		local horizon = osdData.horizon
		horizon.Rotation = osdRoll
		horizon.Position = UDim2.new(0.5, 0, 0.5, math.clamp(pitch * 70, -64, 64))

		local shift = ((-yaw * 48) % 320)
		for _, t in ipairs(osdData.compassTicks) do
			local x = ((t.base + shift) % 320) - 30
			t.frame.Position = UDim2.new(0, x, 0.5, 0)
		end

		osdSpeedScroll = (osdSpeedScroll + (speedMag or 0) * dt * 0.45) % 234
		for _, t in ipairs(osdData.leftTicks) do
			local y = ((t.base + osdSpeedScroll) % 234) - 12
			t.frame.Position = UDim2.new(0, t.x, 0, y)
		end

		local altScroll = (pos.Y * 0.9) % 234
		for _, t in ipairs(osdData.rightTicks) do
			local y = ((t.base + altScroll) % 234) - 12
			t.frame.Position = UDim2.new(0, t.x, 0, y)
		end
	end

	local function cleanupResources(destroyBlast)
		destroyDroneModel()
		destroyOsd()
		if destroyBlast then
			if S.sound then
				pcall(function() S.sound:Stop() end)
				if S.sound.Parent then S.sound:Destroy() end
				S.sound = nil
			end
			local oldSound = SoundService:FindFirstChild("ClearSightFpvDroneSound")
			if oldSound then
				pcall(function() oldSound:Stop() end)
				if oldSound.Parent then oldSound:Destroy() end
			end
			local blast = vFolder:FindFirstChild("ClearSightFpvBlast")
			if blast then blast:Destroy() end
			if blastAnchor and blastAnchor.Parent then blastAnchor:Destroy() end
		end
		blastAnchor = nil
		table.clear(flingTargets)
		pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
		mouseLocked = false
	end

	local function captureCameraState()
		local cam = getLiveCam()
		return {
			subject = cam and cam.CameraSubject or nil,
			camType = cam and cam.CameraType or nil,
			maxZoom = player.CameraMaxZoomDistance,
			camMode = player.CameraMode,
			mouseBehavior = UIS.MouseBehavior,
			mouseIcon = UIS.MouseIconEnabled,
			hrpAnchored = false,
		}
	end

	local function restoreCameraState(hum)
		local st = savedState
		local cam = getLiveCam()
		if cam then
			local subject = hum or (st and st.subject) or nil
			if subject then
				pcall(function() cam.CameraSubject = subject end)
			end
			if st and st.camType ~= nil then
				pcall(function() cam.CameraType = st.camType end)
			end
		end
		if st then
			if st.maxZoom ~= nil then
				pcall(function() player.CameraMaxZoomDistance = st.maxZoom end)
			end
			if st.camMode ~= nil then
				pcall(function() player.CameraMode = st.camMode end)
			end
			if st.mouseIcon ~= nil then
				pcall(function() UIS.MouseIconEnabled = st.mouseIcon end)
			end
			if st.mouseBehavior ~= nil then
				pcall(function() UIS.MouseBehavior = st.mouseBehavior end)
			else
				pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
			end
		else
			pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
		end
	end

	local function restoreCharacter(useSpawnCF)
		local char = player.Character
		if not char then return end
		zeroCharVelocity(char)
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			if useSpawnCF and spawnCF and char == spawnChar then
				pcall(function() hrp.CFrame = spawnCF end)
			end
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.Anchored = false
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			pcall(function() hum.PlatformStand = false end)
			pcall(function() hum.AutoRotate = true end)
			pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
		end
	end

	local function setCardOff()
		if CFG.FpvDrone then
			CFG.FpvDrone = false
		end
		refreshAllCards()
		saveConfig()
	end

	local function refreshCrosshair()
		if UI.crosshair then
			UI.crosshair.Visible = CFG.CustomCrosshair and not menuOpen and not _G.ClearSightDroneActive
		end
	end

	local function setDroneHidden(hidden)
		hidden = hidden == true
		if droneHidden == hidden then return end
		droneHidden = hidden
		if trailObj then
			trailObj.Enabled = not hidden
		end
		if droneFolder then
			for _, obj in ipairs(droneFolder:GetDescendants()) do
				if obj:IsA("BasePart") then
					obj.LocalTransparencyModifier = hidden and 1 or 0
				end
			end
		end
	end

	local function updateDroneRig(droneCF, neon)
		for _, e in ipairs(droneParts) do
			local cf = e.localCF
			if e.spin then
				cf = cf * CFrame.Angles(0, rotorAngle, 0) * CFrame.Angles(0, 0, math.rad(90))
			end
			e.part.CFrame = droneCF * cf
		end
		for _, p in ipairs(neonParts) do
			p.Color = neon
		end
		if trailObj then
			trailObj.Color = ColorSequence.new(neon)
		end
	end

	local function placeCamera(origin, look)
		local cam = getLiveCam()
		if not cam then return end
		local camPos
		if rearView then
			camPos = origin - look * 6.5 + Vector3.new(0, 2.2, 0)
		else
			camPos = origin + look * 0.25 + Vector3.new(0, 0.18, 0)
		end
		cam.CFrame = CFrame.lookAt(camPos, camPos + look)
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			pcall(function() cam.CameraType = Enum.CameraType.Scriptable end)
		end
		if camAnchor and cam.CameraSubject ~= camAnchor then
			pcall(function() cam.CameraSubject = camAnchor end)
		end
	end

	local function isTriggerHit(hit, char)
		local inst = hit and hit.Instance
		if not inst then return false end
		if inst:IsDescendantOf(vFolder) then return false end
		if char and (inst == char or inst:IsDescendantOf(char)) then return false end
		local node = inst
		while node and node ~= workspace do
			local hum = node:FindFirstChildOfClass("Humanoid")
			if hum then
				return hum.Health > 0
			end
			node = node.Parent
		end
		if inst.ClassName == "Terrain" then return true end
		if inst:IsA("BasePart") then
			return inst.CanCollide == true
		end
		return false
	end

	local function getHumanoidModel(part)
		local node = part
		while node and node ~= workspace do
			local hum = node:FindFirstChildOfClass("Humanoid")
			if hum then return node, hum end
			node = node.Parent
		end
		return nil, nil
	end

	local function impulsePart(root, dir, power)
		if not root or not root.Parent then return end
		if root.Anchored then return end
		local d = dir
		if not d or d.Magnitude < 0.001 then
			d = Vector3.new(0, 1, 0)
		else
			d = d.Unit
		end
		local impulse = d * power + Vector3.new(0, power * 0.75, 0)
		local mass = 1
		pcall(function()
			local m = tonumber(root.AssemblyMass)
			if m and m > 0 then mass = m end
		end)
		root.AssemblyLinearVelocity = impulse
		root.AssemblyAngularVelocity = Vector3.new(
			math.random(-18, 18),
			math.random(-24, 24),
			math.random(-18, 18)
		)
		pcall(function()
			root:ApplyImpulse(impulse * mass)
		end)
	end

	local function applyBlast(center, radius, power)
		local targets = {}
		local ownChar = player.Character
		local seenParts = {}
		local seenModels = {}
		local okQuery, candidates = pcall(function()
			local op = OverlapParams.new()
			op.FilterType = Enum.RaycastFilterType.Exclude
			local filter = {vFolder}
			if ownChar then filter[#filter + 1] = ownChar end
			op.FilterDescendantsInstances = filter
			return workspace:GetPartBoundsInRadius(center, radius, op)
		end)
		if not okQuery or type(candidates) ~= "table" then
			local okScan, list = pcall(function()
				return workspace:GetDescendants()
			end)
			candidates = (okScan and type(list) == "table") and list or {}
		end
		for _, obj in ipairs(candidates) do
			if typeof(obj) == "Instance" and obj:IsA("BasePart") and not seenParts[obj] then
				seenParts[obj] = true
				if not obj:IsDescendantOf(vFolder)
					and not (ownChar and (obj == ownChar or obj:IsDescendantOf(ownChar))) then
					local model, hum = getHumanoidModel(obj)
					if hum and model then
						if not seenModels[model] then
							seenModels[model] = true
							local ignored = false
							if IGNORE and IGNORE.check then
								local okI, res = pcall(IGNORE.check, model)
								ignored = okI and res == true
							end
							if not ignored and hum.Health > 0 and model ~= ownChar then
								local root = model:FindFirstChild("HumanoidRootPart")
								if not root and obj:IsA("BasePart") then root = obj end
								if root and root:IsA("BasePart") and not root.Anchored then
									if (root.Position - center).Magnitude <= radius then
										impulsePart(root, root.Position - center, power)
										targets[#targets + 1] = root
									end
								end
							end
						end
					elseif not obj.Anchored then
						if (obj.Position - center).Magnitude <= radius then
							impulsePart(obj, obj.Position - center, power)
						end
					end
				end
			end
		end
		return targets
	end

	local function spawnExplosionFX(folder, center, radius, neon)
		local flash = Instance.new("Part", folder)
		flash.Name = "Flash"
		flash.Shape = Enum.PartType.Ball
		flash.Size = Vector3.new(3, 3, 3)
		flash.Color = neon
		flash.Material = Enum.Material.Neon
		flash.Transparency = 0.05
		flash.Anchored = true
		flash.CanCollide = false
		flash.CanQuery = false
		flash.CanTouch = false
		flash.Massless = true
		flash.CastShadow = false
		flash.CFrame = CFrame.new(center)
		local light = Instance.new("PointLight", flash)
		light.Color = neon
		light.Brightness = 9
		light.Range = math.clamp(radius * 1.6 + 12, 24, 170)
		light.Shadows = false
		pcall(function()
			TweenService:Create(flash, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(radius * 0.9, radius * 0.9, radius * 0.9),
				Transparency = 1,
			}):Play()
		end)
		Debris:AddItem(flash, 0.5)

		local ring = Instance.new("Part", folder)
		ring.Name = "Shockwave"
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.18, 3, 3)
		ring.Color = neon
		ring.Material = Enum.Material.Neon
		ring.Transparency = 0.15
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.Massless = true
		ring.CastShadow = false
		ring.CFrame = CFrame.new(center - Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
		local finalDiameter = math.max(8, radius * 2)
		pcall(function()
			TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.08, finalDiameter, finalDiameter),
				Transparency = 1,
			}):Play()
		end)
		Debris:AddItem(ring, 0.65)

		local shardCount = math.random(12, 16)
		for i = 1, shardCount do
			local shard = Instance.new("Part", folder)
			shard.Name = "Shard" .. tostring(i)
			shard.Size = Vector3.new(
				math.random(18, 42) / 100,
				math.random(18, 42) / 100,
				math.random(30, 65) / 100
			)
			shard.Color = neon
			shard.Material = Enum.Material.Neon
			shard.Anchored = true
			shard.CanCollide = false
			shard.CanQuery = false
			shard.CanTouch = false
			shard.Massless = true
			shard.CastShadow = false
			local theta = math.random() * math.pi * 2
			local elev = (math.random() * 70 - 15) * math.pi / 180
			local dir = Vector3.new(
				math.cos(theta) * math.cos(elev),
				math.sin(elev) + 0.35,
				math.sin(theta) * math.cos(elev)
			)
			if dir.Magnitude < 0.01 then
				dir = Vector3.new(0, 1, 0)
			else
				dir = dir.Unit
			end
			local startPos = center + dir * 0.8
			local endPos = center + dir * (radius * (0.55 + math.random() * 0.45)) + Vector3.new(0, 1.5, 0)
			shard.CFrame = CFrame.new(startPos) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
			pcall(function()
				TweenService:Create(shard, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(endPos) * CFrame.Angles(math.random() * 12, math.random() * 12, math.random() * 12),
					Transparency = 1,
				}):Play()
			end)
			Debris:AddItem(shard, 0.7)
		end

		local fxAnchor = Instance.new("Part", folder)
		fxAnchor.Name = "FxAnchor"
		fxAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
		fxAnchor.Transparency = 1
		fxAnchor.Anchored = true
		fxAnchor.CanCollide = false
		fxAnchor.CanQuery = false
		fxAnchor.CanTouch = false
		fxAnchor.Massless = true
		fxAnchor.CFrame = CFrame.new(center)
		Debris:AddItem(fxAnchor, 1.4)

		local fire = Instance.new("ParticleEmitter", fxAnchor)
		fire.Name = "Fire"
		fire.Color = ColorSequence.new(neon)
		fire.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 2.6),
			NumberSequenceKeypoint.new(1, 0.2),
		})
		fire.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		fire.Lifetime = NumberRange.new(0.25, 0.55)
		fire.Speed = NumberRange.new(10, 26)
		fire.SpreadAngle = Vector2.new(180, 180)
		fire.Rate = 0
		fire.Drag = 4
		fire.LightEmission = 1
		fire.Acceleration = Vector3.new(0, 8, 0)
		pcall(function() fire:Emit(58) end)

		local sparks = Instance.new("ParticleEmitter", fxAnchor)
		sparks.Name = "Sparks"
		sparks.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255))
		sparks.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 0.05),
		})
		sparks.Transparency = NumberSequence.new(0.05, 1)
		sparks.Lifetime = NumberRange.new(0.2, 0.6)
		sparks.Speed = NumberRange.new(24, 52)
		sparks.SpreadAngle = Vector2.new(180, 180)
		sparks.Rate = 0
		sparks.LightEmission = 1
		pcall(function() sparks:Emit(95) end)

		local oldSound = SoundService:FindFirstChild("ClearSightFpvDroneSound")
		if oldSound then oldSound:Destroy() end
		local sound = Instance.new("Sound", SoundService)
		sound.Name = "ClearSightFpvDroneSound"
		sound.SoundId = "rbxassetid://9066432626"
		sound.Volume = 1
		sound.PlaybackSpeed = 1
		pcall(function() sound:Play() end)
		Debris:AddItem(sound, 3)
		S.sound = sound
		Debris:AddItem(folder, 2.6)
	end

	local function startFling(token, blastCenter)
		if not CFG.DroneFling then return end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hrp or not hum then return end
		_G.ClearSightImpactLock = true
		local savedCF = spawnCF or hrp.CFrame
		local savedCollide = hrp.CanCollide
		local savedAutoRotate = hum.AutoRotate
		local targets = flingTargets
		local initialDir = Vector3.new(0, 0.35, 0)
		if #targets > 0 and targets[1] and targets[1].Parent then
			local d = targets[1].Position - blastCenter
			if d.Magnitude > 0.1 then initialDir = d.Unit end
		else
			local d = hrp.Position - blastCenter
			if d.Magnitude > 0.1 then
				initialDir = Vector3.new(d.X, 0.25, d.Z).Unit
			end
		end
		task.spawn(function()
			if not isAlive or token ~= S.token or not hrp.Parent or not hum.Parent then
				_G.ClearSightImpactLock = false
				return
			end
			pcall(function()
				hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
				hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
			end)
			hum.AutoRotate = false
			if blastAnchor and blastAnchor.Parent then
				local cam = getLiveCam()
				if cam then
					pcall(function() cam.CameraSubject = blastAnchor end)
				end
			end
			hrp.Anchored = false
			hrp.CanCollide = true

			local startT = os.clock()
			local iter = 0
			local dir = initialDir
			while isAlive and token == S.token and (os.clock() - startT) < 0.18 and iter < 60 do
				iter += 1
				local targetRoot = nil
				local bestDist = 1e9
				for _, tr in ipairs(targets) do
					if tr and tr.Parent and not tr.Anchored then
						local d = (tr.Position - hrp.Position).Magnitude
						if d < bestDist then
							bestDist = d
							targetRoot = tr
						end
					end
				end
				if targetRoot then
					local flat = targetRoot.Position - blastCenter
					if flat.Magnitude > 0.1 then
						dir = flat.Unit
					else
						dir = initialDir
					end
					local predicted = targetRoot.Position + targetRoot.AssemblyLinearVelocity * 0.04
					local hitPos2 = predicted - dir * 0.45
					hrp.CFrame = CFrame.lookAt(hitPos2, hitPos2 + dir)
					hrp.AssemblyLinearVelocity = dir * 420 + Vector3.new(0, 165, 0)
					targetRoot.AssemblyAngularVelocity = Vector3.new(48, 72, 48)
					targetRoot.AssemblyLinearVelocity = targetRoot.AssemblyLinearVelocity + Vector3.new(0, 12, 0)
				else
					local travel = 8 + iter * 5
					local p = blastCenter + dir * (travel % 40)
					hrp.CFrame = CFrame.lookAt(p, p + dir)
					hrp.AssemblyLinearVelocity = dir * 360 + Vector3.new(0, 140, 0)
				end
				hrp.AssemblyAngularVelocity = Vector3.new(70, 140, 70)
				RunService.Heartbeat:Wait()
			end

			if hrp.Parent then
				hrp.Anchored = true
				hrp.CanCollide = savedCollide
				zeroCharVelocity(char)
				hrp.CFrame = savedCF
				RunService.Heartbeat:Wait()
				zeroCharVelocity(char)
				hrp.CFrame = savedCF
				hrp.Anchored = false
			end
			if hum and hum.Parent then
				hum.PlatformStand = false
				hum.AutoRotate = savedAutoRotate
				pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
			end
			_G.ClearSightImpactLock = false
		end)
	end

	local function startDrone()
		if S.active then return true end
		if S.detonating then return false end
		if not isAlive then return false end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hrp or not hum or hum.Health <= 0 then return false end
		local cam = getLiveCam()
		if not cam then return false end

		S.token += 1
		spawnChar = char
		spawnCF = hrp.CFrame
		savedState = captureCameraState()
		savedState.hrpAnchored = hrp.Anchored

		pos = (hrp.CFrame * CFrame.new(0, 2, -4)).Position
		local look = cam.CFrame.LookVector
		if look and look.Magnitude > 0.01 then
			yaw = math.atan2(-look.X, -look.Z)
			pitch = math.asin(math.clamp(look.Y / look.Magnitude, -1, 1))
		else
			yaw = 0
			pitch = 0
		end
		vel = Vector3.zero
		bodyPitch, bodyRoll = 0, 0
		rotorAngle = 0
		rearView = false
		lmbQueued = false
		hitDelayUntil = os.clock() + 0.35
		mouseLocked = false
		osdRoll = 0
		osdSpeedScroll = 0
		droneHidden = nil

		hrp.Anchored = true
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero

		destroyDroneModel()
		droneFolder = Instance.new("Folder", vFolder)
		droneFolder.Name = "ClearSightFpvDrone"
		S.drone = droneFolder

		local darkMetal = Color3.fromRGB(28, 31, 38)
		local neon = getVisualColor(0, "DroneColor")

		local centerPart = makeDronePart(droneFolder, "Center", Vector3.new(0.95, 0.3, 0.95), darkMetal, Enum.Material.Metal)
		droneParts[#droneParts + 1] = {part = centerPart, localCF = CFrame.new(0, 0, 0), spin = false}

		for _, corner in ipairs({{1, 1}, {1, -1}, {-1, 1}, {-1, -1}}) do
			local dx, dz = corner[1], corner[2]
			local arm = makeDronePart(droneFolder, "Arm", Vector3.new(0.14, 0.12, 1.5), darkMetal, Enum.Material.Metal)
			local armCF = CFrame.new(dx * 0.56, 0.02, dz * 0.56) * CFrame.Angles(0, math.atan2(dx, dz), 0)
			droneParts[#droneParts + 1] = {part = arm, localCF = armCF, spin = false}
			local rotor = makeDronePart(droneFolder, "Rotor", Vector3.new(0.05, 0.92, 0.92), neon, Enum.Material.Neon, Enum.PartType.Cylinder, 0.25)
			droneParts[#droneParts + 1] = {part = rotor, localCF = CFrame.new(dx * 0.92, 0.16, dz * 0.92), spin = true}
			neonParts[#neonParts + 1] = rotor
		end

		local lens = makeDronePart(droneFolder, "CameraLens", Vector3.new(0.18, 0.18, 0.18), neon, Enum.Material.Neon, Enum.PartType.Ball)
		droneParts[#droneParts + 1] = {part = lens, localCF = CFrame.new(0, -0.02, -0.58), spin = false}
		neonParts[#neonParts + 1] = lens

		local rear = makeDronePart(droneFolder, "Rear", Vector3.new(0.2, 0.16, 0.22), neon, Enum.Material.Neon)
		droneParts[#droneParts + 1] = {part = rear, localCF = CFrame.new(0, 0, 0.62), spin = false}
		neonParts[#neonParts + 1] = rear
		local att0 = Instance.new("Attachment", rear)
		att0.Position = Vector3.new(0, 0.12, 0)
		local att1 = Instance.new("Attachment", rear)
		att1.Position = Vector3.new(0, -0.12, 0)
		local trail = Instance.new("Trail", rear)
		trail.Attachment0 = att0
		trail.Attachment1 = att1
		trail.Lifetime = 0.22
		trail.MinLength = 0.1
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.Transparency = NumberSequence.new(0.05, 1)
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Color = ColorSequence.new(neon)
		trail.Enabled = true
		trailObj = trail

		camAnchor = makeDronePart(droneFolder, "camAnchor", Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, nil, 1)
		droneParts[#droneParts + 1] = {part = camAnchor, localCF = CFrame.new(0, 0.22, -0.72), spin = false}

		createOsd()

		local yawCF = CFrame.Angles(0, yaw, 0)
		local droneCF = CFrame.new(pos) * yawCF * CFrame.Angles(bodyPitch, 0, bodyRoll)
		updateDroneRig(droneCF, neon)

		local cp = math.cos(pitch)
		local lookDir = Vector3.new(-math.sin(yaw) * cp, math.sin(pitch), -math.cos(yaw) * cp)
		pcall(function()
			cam.CameraSubject = camAnchor
			player.CameraMode = Enum.CameraMode.Classic
			cam.CameraType = Enum.CameraType.Scriptable
		end)
		placeCamera(pos, lookDir)
		if S.osd then S.osd.Visible = true end
		updateOsd(0, 0)
		setDroneHidden(true)

		_G.ClearSightDroneActive = true
		_G.ClearSightImpactLock = false
		refreshCrosshair()
		S.active = true
		pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
		return true
	end

	local function detonateDrone(hitPos)
		if not S.active or S.detonating then return end
		local token = S.token
		S.active = false
		S.detonating = true
		lmbQueued = false
		hitPos = hitPos or pos
		local radius = math.clamp(tonumber(CFG.DroneRadius) or 26, 10, 60)
		local power = math.clamp(tonumber(CFG.DronePower) or 140, 60, 300)
		local neon = getVisualColor(0, "DroneColor")
		destroyOsd()

		local oldBlast = vFolder:FindFirstChild("ClearSightFpvBlast")
		if oldBlast then oldBlast:Destroy() end
		local blastFolder = Instance.new("Folder", vFolder)
		blastFolder.Name = "ClearSightFpvBlast"

		blastAnchor = Instance.new("Part", blastFolder)
		blastAnchor.Name = "BlastAnchor"
		blastAnchor.Size = Vector3.new(0.2, 0.2, 0.2)
		blastAnchor.Transparency = 1
		blastAnchor.Anchored = true
		blastAnchor.CanCollide = false
		blastAnchor.CanQuery = false
		blastAnchor.CanTouch = false
		blastAnchor.Massless = true
		blastAnchor.CFrame = CFrame.new(hitPos + Vector3.new(0, 1.5, 0))

		local cam = getLiveCam()
		if cam then
			pcall(function()
				cam.CameraType = Enum.CameraType.Scriptable
				cam.CameraSubject = blastAnchor
			end)
		end

		flingTargets = applyBlast(hitPos, radius, power)
		spawnExplosionFX(blastFolder, hitPos, radius, neon)
		startFling(token, hitPos)

		task.spawn(function()
			task.wait(0.35)
			if token ~= S.token then return end
			S.detonating = false
			destroyDroneModel()
			destroyOsd()
			restoreCharacter(true)
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			restoreCameraState(hum)
			_G.ClearSightDroneActive = false
			_G.ClearSightImpactLock = false
			savedState = nil
			spawnCF = nil
			spawnChar = nil
			blastAnchor = nil
			table.clear(flingTargets)
			vel = Vector3.zero
			S.token += 1
			setCardOff()
			refreshCrosshair()
		end)
	end

	local function stopDrone()
		S.token += 1
		S.active = false
		S.detonating = false
		lmbQueued = false
		cleanupResources(true)
		_G.ClearSightDroneActive = false
		_G.ClearSightImpactLock = false
		restoreCharacter(true)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		restoreCameraState(hum)
		savedState = nil
		spawnCF = nil
		spawnChar = nil
		vel = Vector3.zero
		setCardOff()
		refreshCrosshair()
	end

	_G.ClearSightFpvDroneStart = startDrone
	_G.ClearSightFpvDroneStop = stopDrone
	_G.ClearSightPart14Unload = function()
		S.token += 1
		S.active = false
		S.detonating = false
		lmbQueued = false
		cleanupResources(true)
		_G.ClearSightDroneActive = false
		_G.ClearSightImpactLock = false
		CFG.FpvDrone = false
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			zeroCharVelocity(char)
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.Anchored = false
		end
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local cam = getLiveCam()
		if cam and hum then
			pcall(function() cam.CameraSubject = hum end)
		end
		restoreCameraState(hum)
		refreshCrosshair()
		savedState = nil
		spawnCF = nil
		spawnChar = nil
		vel = Vector3.zero
	end

	bind(player.CharacterAdded, function(newChar)
		if not (S.active or S.detonating or S.drone or S.osd or _G.ClearSightDroneActive) then return end
		S.token += 1
		S.active = false
		S.detonating = false
		lmbQueued = false
		cleanupResources(true)
		_G.ClearSightDroneActive = false
		_G.ClearSightImpactLock = false
		local char = player.Character or newChar
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.Anchored = false
		end
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local cam = getLiveCam()
		if cam and hum then
			pcall(function() cam.CameraSubject = hum end)
		end
		restoreCameraState(hum)
		savedState = nil
		spawnCF = nil
		spawnChar = nil
		vel = Vector3.zero
		setCardOff()
		refreshCrosshair()
	end)

	bind(UIS.InputChanged, function(input)
		if not S.active then return end
		if input.UserInputType ~= Enum.UserInputType.MouseWheel then return end
		local focused = false
		pcall(function() focused = UIS:GetFocusedTextBox() ~= nil end)
		if menuOpen or focused then return end
		rearView = not rearView
	end)

	bind(UIS.InputBegan, function(input, gpe)
		if not S.active then return end
		local focused = false
		pcall(function() focused = UIS:GetFocusedTextBox() ~= nil end)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if not menuOpen and not focused then
				lmbQueued = true
			end
		elseif input.KeyCode == Enum.KeyCode.X then
			if not gpe and not focused then
				if type(_G.ClearSightFpvDroneStop) == "function" then
					pcall(_G.ClearSightFpvDroneStop)
				end
			end
		end
	end)

	ClearSight.tick(function(dt)
		if not S.active then return end
		if not isAlive then
			stopDrone()
			return
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hrp or not hum or hum.Health <= 0 then
			stopDrone()
			return
		end
		local cam = getLiveCam()
		if not cam then
			stopDrone()
			return
		end

		local focused = false
		pcall(function() focused = UIS:GetFocusedTextBox() ~= nil end)
		local controlsOn = not menuOpen and not focused
		if controlsOn then
			if not mouseLocked then
				pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end)
				mouseLocked = true
			end
			local okMD, md = pcall(function()
				return UIS:GetMouseDelta()
			end)
			if okMD and md then
				local mdx = tonumber(md.X) or 0
				local mdy = tonumber(md.Y) or 0
				yaw -= mdx * 0.0045
				pitch = math.clamp(pitch - mdy * 0.0045, -1.35, 1.35)
			end
		elseif mouseLocked then
			pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.Default end)
			mouseLocked = false
		end

		local cp = math.cos(pitch)
		local lookDir = Vector3.new(-math.sin(yaw) * cp, math.sin(pitch), -math.cos(yaw) * cp)
		placeCamera(pos, lookDir)

		local camCF = cam.CFrame
		local forwardAxis = camCF.LookVector
		local rightAxis = camCF.RightVector
		local fwd, strafe, vertical = 0, 0, 0
		if controlsOn then
			if isKeyDown(Enum.KeyCode.W) then fwd += 1 end
			if isKeyDown(Enum.KeyCode.S) then fwd -= 1 end
			if isKeyDown(Enum.KeyCode.D) then strafe += 1 end
			if isKeyDown(Enum.KeyCode.A) then strafe -= 1 end
			if isKeyDown(Enum.KeyCode.Space) then vertical += 1 end
			if isKeyDown(Enum.KeyCode.LeftShift) then vertical -= 1 end
		end
		local speed = math.clamp(tonumber(CFG.DroneSpeed) or 75, 30, 180)
		local moveVec = forwardAxis * fwd + rightAxis * strafe + Vector3.new(0, vertical, 0)
		if moveVec.Magnitude > 0.001 then
			moveVec = moveVec.Unit
		end
		local desiredVel = moveVec * speed
		vel = vel + (desiredVel - vel) * math.clamp(dt * 6, 0, 1)

		local targetBP = -fwd * 0.22 + vertical * 0.08
		local targetBR = -strafe * 0.3
		local tiltBlend = math.clamp(dt * 8, 0, 1)
		bodyPitch += (targetBP - bodyPitch) * tiltBlend
		bodyRoll += (targetBR - bodyRoll) * tiltBlend

		local oldPos = pos
		pos = pos + vel * dt
		local moveDelta = pos - oldPos
		rotorAngle = (rotorAngle + dt * (20 + speed * 0.25)) % (math.pi * 2)

		local neon = getVisualColor(0, "DroneColor")
		local yawCF = CFrame.Angles(0, yaw, 0)
		local droneCF = CFrame.new(pos) * yawCF * CFrame.Angles(bodyPitch, 0, bodyRoll)
		updateDroneRig(droneCF, neon)
		placeCamera(pos, lookDir)
		setDroneHidden((not rearView) or ((cam.CFrame.Position - pos).Magnitude < 5.5))
		updateOsd(dt, vel.Magnitude)

		if lmbQueued then
			lmbQueued = false
			if controlsOn then
				detonateDrone(pos)
				return
			end
		end

		if os.clock() >= hitDelayUntil then
			rayParams.FilterDescendantsInstances = {char, vFolder}
			local hitPos = nil
			local dMag = moveDelta.Magnitude
			local fwdDir = dMag > 0.001 and moveDelta.Unit or lookDir
			local fwdHit = workspace:Raycast(pos, fwdDir * (dMag + 1.4), rayParams)
			if fwdHit and isTriggerHit(fwdHit, char) then
				hitPos = fwdHit.Position or (fwdHit.Instance and fwdHit.Instance.Position) or pos
			end
			if not hitPos then
				local downHit = workspace:Raycast(pos, Vector3.new(0, -1.1, 0), rayParams)
				if downHit and isTriggerHit(downHit, char) then
					hitPos = downHit.Position or (downHit.Instance and downHit.Instance.Position) or pos
				end
			end
			if hitPos then
				detonateDrone(hitPos)
				return
			end
		end
	end)

	local tabMisc = tabs["Разное"] or createTab("Разное", "")
	addCard(tabMisc, "FPV-дрон", "Спавнит управляемый дрон с видом от его камеры. При ударе о землю или цель взрывается и раскидывает игроков вокруг.", "FpvDrone", function(on)
		if on then
			local okStart = false
			if type(_G.ClearSightFpvDroneStart) == "function" then
				local sOk, res = pcall(_G.ClearSightFpvDroneStart)
				okStart = sOk and res == true
			end
			if not okStart then
				CFG.FpvDrone = false
				refreshAllCards()
				saveConfig()
				showToast("FPV-дрон: нет персонажа", false)
			end
		else
			if type(_G.ClearSightFpvDroneStop) == "function" then
				pcall(_G.ClearSightFpvDroneStop)
			end
		end
	end)
end
ClearSightPart14Drone()

-- ==========================================
-- 15. ЗИМНЕЕ ОФОРМЛЕНИЕ МЕНЮ: сугробы, шапка Санты, осыпание и снегопад
-- Вынесено в отдельную функцию, чтобы не тратить лимит 200 локалов главного чанка.
-- ==========================================
function ClearSightPart15WinterUI()
	local FALL_POOL_SIZE = 64
	local BG_SNOW_COUNT = 50
	local MOUND_COUNT = 28
	local BASE_HAT_ROT = -15

	-- Три лёгких контейнера прямо в gui (не внутри UI.window с ClipsDescendants).
	local winterBgSnow = Instance.new("Frame", gui)
	winterBgSnow.Name = "ClearSightWinterBgSnow"
	winterBgSnow.BackgroundTransparency = 1
	winterBgSnow.BorderSizePixel = 0
	winterBgSnow.Active = false
	winterBgSnow.Selectable = false
	winterBgSnow.ClipsDescendants = true
	winterBgSnow.Size = UDim2.fromScale(1, 1)
	winterBgSnow.ZIndex = 0
	winterBgSnow.Visible = false

	local winterCapLayer = Instance.new("Frame", gui)
	winterCapLayer.Name = "ClearSightWinterCapLayer"
	winterCapLayer.BackgroundTransparency = 1
	winterCapLayer.BorderSizePixel = 0
	winterCapLayer.Active = false
	winterCapLayer.Selectable = false
	winterCapLayer.ClipsDescendants = false
	winterCapLayer.Size = UDim2.fromOffset(1080, 650)
	winterCapLayer.ZIndex = 10 -- ниже ShardLayer (ZIndex = 50)
	winterCapLayer.Visible = false

	local winterFallLayer = Instance.new("Frame", gui)
	winterFallLayer.Name = "ClearSightWinterFallLayer"
	winterFallLayer.BackgroundTransparency = 1
	winterFallLayer.BorderSizePixel = 0
	winterFallLayer.Active = false
	winterFallLayer.Selectable = false
	winterFallLayer.ClipsDescendants = true
	winterFallLayer.Size = UDim2.fromScale(1, 1)
	winterFallLayer.ZIndex = 11
	winterFallLayer.Visible = false

	local function makeGuiBox(parent, zIndex, bgColor)
		local f = Instance.new("Frame", parent)
		f.BorderSizePixel = 0
		f.Active = false
		f.Selectable = false
		f.ZIndex = zIndex
		if bgColor then
			f.BackgroundColor3 = bgColor
		else
			f.BackgroundTransparency = 1
		end
		return f
	end

	local function addCoolSnowGrad(frame, topCol, botCol, rot)
		local g = Instance.new("UIGradient", frame)
		g.Color = ColorSequence.new(topCol or Color3.fromHex("F4F8FF"), botCol or Color3.fromHex("DCE9FF"))
		g.Rotation = rot or 90
		return g
	end

	local snowColTop = Color3.fromHex("F4F8FF")
	local snowColBot = Color3.fromHex("DCE9FF")

	-- Сплошная мягкая подложка вдоль верхней границы окна, чтобы между сугробами не было швов.
	local baseStrip = makeGuiBox(winterCapLayer, 10, snowColTop)
	baseStrip.Name = "SnowBaseStrip"
	baseStrip.AnchorPoint = Vector2.new(0, 0.72)
	baseStrip.Position = UDim2.fromOffset(20, 0)
	baseStrip.Size = UDim2.fromOffset(1040, 7)
	Instance.new("UICorner", baseStrip).CornerRadius = UDim.new(1, 0)
	addCoolSnowGrad(baseStrip, snowColTop, snowColBot, 90)

	-- Пышный волнистый сугроб из 28 сильно перекрывающихся округлых холмиков.
	local mounds = {}
	local heightPattern = {10, 14, 19, 13, 18, 23, 12, 16, 21, 11, 15, 22, 14, 20, 12, 17, 24, 13, 18, 21, 11, 16, 20, 14, 18, 13, 15, 10}
	local widthPattern =  {50, 66, 74, 58, 78, 84, 62, 70, 76, 56, 68, 82, 60, 78, 56, 72, 84, 64, 70, 76, 56, 68, 74, 60, 72, 58, 62, 48}

	for i = 1, MOUND_COUNT do
		local ratio = (i - 1) / (MOUND_COUNT - 1)
		local baseW = widthPattern[i] or 64
		local baseH = heightPattern[i] or 16
		local f = makeGuiBox(winterCapLayer, 10, snowColTop)
		f.AnchorPoint = Vector2.new(0.5, 0.78)
		f.Size = UDim2.fromOffset(baseW, baseH)
		f.Position = UDim2.fromOffset(20, 0)
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		addCoolSnowGrad(f, snowColTop, snowColBot, 90)
		mounds[i] = {
			frame = f,
			xRatio = ratio,
			baseW = baseW,
			baseH = baseH,
			fill = 1.0,
		}
	end

	-- Шапка Санты на левом верхнем углу окна (из примитивов GUI).
	local hatHolder = makeGuiBox(winterCapLayer, 12, nil)
	hatHolder.Name = "SantaHatHolder"
	hatHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	hatHolder.Size = UDim2.fromOffset(66, 56)
	hatHolder.Position = UDim2.fromOffset(12, 4)
	hatHolder.Rotation = BASE_HAT_ROT

	local hatRed = Color3.fromRGB(215, 38, 50)
	local hatRedDark = Color3.fromRGB(162, 22, 34)

	-- 3 наклонных сужающихся красных сегмента с изгибом.
	local seg1 = makeGuiBox(hatHolder, 12, hatRed)
	seg1.AnchorPoint = Vector2.new(0.5, 0.5)
	seg1.Position = UDim2.fromOffset(35, 30)
	seg1.Size = UDim2.fromOffset(42, 21)
	seg1.Rotation = -4
	Instance.new("UICorner", seg1).CornerRadius = UDim.new(0.45, 0)
	addCoolSnowGrad(seg1, hatRed, hatRedDark, 95)

	local seg2 = makeGuiBox(hatHolder, 12, hatRed)
	seg2.AnchorPoint = Vector2.new(0.5, 0.5)
	seg2.Position = UDim2.fromOffset(29, 20)
	seg2.Size = UDim2.fromOffset(31, 16)
	seg2.Rotation = -18
	Instance.new("UICorner", seg2).CornerRadius = UDim.new(0.45, 0)
	addCoolSnowGrad(seg2, hatRed, hatRedDark, 100)

	local seg3 = makeGuiBox(hatHolder, 12, hatRed)
	seg3.AnchorPoint = Vector2.new(0.5, 0.5)
	seg3.Position = UDim2.fromOffset(16, 17)
	seg3.Size = UDim2.fromOffset(22, 12)
	seg3.Rotation = -38
	Instance.new("UICorner", seg3).CornerRadius = UDim.new(0.45, 0)
	addCoolSnowGrad(seg3, hatRed, hatRedDark, 110)

	-- Белый круглый помпон на кончике.
	local pom = makeGuiBox(hatHolder, 13, snowColTop)
	pom.AnchorPoint = Vector2.new(0.5, 0.5)
	pom.Position = UDim2.fromOffset(7, 25)
	pom.Size = UDim2.fromOffset(14, 14)
	Instance.new("UICorner", pom).CornerRadius = UDim.new(1, 0)
	addCoolSnowGrad(pom, Color3.new(1, 1, 1), snowColBot, 115)

	-- Белая пушистая опушка (капсула).
	local brim = makeGuiBox(hatHolder, 13, snowColTop)
	brim.AnchorPoint = Vector2.new(0.5, 0.5)
	brim.Position = UDim2.fromOffset(35, 40)
	brim.Size = UDim2.fromOffset(50, 14)
	Instance.new("UICorner", brim).CornerRadius = UDim.new(0.5, 0)
	addCoolSnowGrad(brim, Color3.new(1, 1, 1), snowColBot, 90)

	-- Пул осыпающихся снежинок/комков (64 шт.).
	local fallPool = {}
	for i = 1, FALL_POOL_SIZE do
		local f = makeGuiBox(winterFallLayer, 11, snowColTop)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Visible = false
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		fallPool[i] = {
			frame = f,
			active = false,
			x = 0, y = 0,
			vx = 0, vy = 0,
			size = 5,
			life = 1.8,
			age = 0,
			baseTrans = 0.06,
			swayFreq = 2.6,
			swayAmp = 22,
			phase = 0,
		}
	end

	-- Пул фонового снегопада (50 шт.).
	local bgPool = {}
	local rng = Random.new()
	local initVp = (camera and camera.ViewportSize) or Vector2.new(1920, 1080)
	for i = 1, BG_SNOW_COUNT do
		local sz = rng:NextNumber(2, 5)
		local bt = rng:NextNumber(0.15, 0.55)
		local f = makeGuiBox(winterBgSnow, 0, snowColTop)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Size = UDim2.fromOffset(sz, sz)
		f.BackgroundTransparency = bt
		Instance.new("UICorner", f).CornerRadius = UDim.new(1, 0)
		bgPool[i] = {
			frame = f,
			x = rng:NextNumber(0, math.max(300, initVp.X)),
			y = rng:NextNumber(0, math.max(300, initVp.Y)),
			vy = rng:NextNumber(28, 66),
			vx = rng:NextNumber(-14, 14),
			swayFreq = rng:NextNumber(0.9, 2.4),
			swayAmp = rng:NextNumber(8, 22),
			phase = rng:NextNumber(0, math.pi * 2),
			baseTrans = bt,
		}
	end

	local function refillMounds()
		for i = 1, MOUND_COUNT do
			mounds[i].fill = 1.0
		end
	end

	local function clearFallPool()
		for i = 1, FALL_POOL_SIZE do
			local p = fallPool[i]
			p.active = false
			if p.frame and p.frame.Parent then p.frame.Visible = false end
		end
	end

	local function spawnFallFlake(x, y, vx, vy, sz)
		for i = 1, FALL_POOL_SIZE do
			local p = fallPool[i]
			if not p.active then
				p.active = true
				p.x = x
				p.y = y
				p.vx = vx
				p.vy = vy
				p.size = sz or rng:NextNumber(3, 9)
				p.life = rng:NextNumber(1.5, 2.2)
				p.age = 0
				p.baseTrans = rng:NextNumber(0.02, 0.22)
				p.swayFreq = rng:NextNumber(1.8, 3.6)
				p.swayAmp = rng:NextNumber(12, 30)
				p.phase = rng:NextNumber(0, math.pi * 2)
				p.frame.Size = UDim2.fromOffset(p.size, p.size)
				p.frame.Position = UDim2.fromOffset(p.x, p.y)
				p.frame.BackgroundTransparency = p.baseTrans
				p.frame.Visible = true
				return true
			end
		end
		return false
	end

	local function updateMoundLayout(absSize, scale)
		local leftPad = 20 * scale
		local span = math.max(40, absSize.X - leftPad * 2)
		local fillSum = 0
		for i = 1, MOUND_COUNT do
			local m = mounds[i]
			fillSum = fillSum + m.fill
			if m.fill < 0.04 then
				m.frame.Visible = false
			else
				m.frame.Visible = true
				local h = math.max(4, m.baseH * scale * m.fill)
				local w = m.baseW * scale * (0.78 + 0.22 * m.fill)
				m.frame.Size = UDim2.fromOffset(w, h)
				m.frame.Position = UDim2.fromOffset(leftPad + m.xRatio * span, 0)
			end
		end
		local avgFill = fillSum / MOUND_COUNT
		if avgFill < 0.08 then
			baseStrip.Visible = false
		else
			baseStrip.Visible = true
			baseStrip.Position = UDim2.fromOffset(leftPad, 0)
			baseStrip.Size = UDim2.fromOffset(span, math.max(3, 7 * scale * avgFill))
		end
	end

	local prevPos = nil
	local lastRelPos = nil
	local lastAbsSize = nil
	local wasVisible = false
	local hatRot = BASE_HAT_ROT
	local hatVel = 0

	local function shakeOffRoof(relPos, absSize, scale)
		if not relPos or not absSize then return end
		local leftPad = 20 * scale
		local span = math.max(40, absSize.X - leftPad * 2)
		local spawned = 0
		for i = 1, MOUND_COUNT do
			local m = mounds[i]
			if m.fill > 0.05 then
				local sx = relPos.X + leftPad + m.xRatio * span
				local sy = relPos.Y
				local count = (m.fill > 0.55) and 2 or 1
				for _ = 1, count do
					if spawned < 42 then
						spawnFallFlake(
							sx + rng:NextNumber(-10, 10),
							sy + rng:NextNumber(-4, 4),
							rng:NextNumber(-65, 65),
							rng:NextNumber(-15, 55),
							rng:NextNumber(3.5, 9) * math.clamp(scale, 0.75, 1.15)
						)
						spawned = spawned + 1
					end
				end
				m.fill = 0
				m.frame.Visible = false
			end
		end
		baseStrip.Visible = false
	end

	local function applyWinterMenu()
		local enabled = (CFG.WinterMenu ~= false)
		hatHolder.Visible = enabled and (CFG.WinterMenuHat ~= false)
		if not enabled then
			winterCapLayer.Visible = false
			winterBgSnow.Visible = false
			clearFallPool()
			winterFallLayer.Visible = false
			prevPos = nil
			wasVisible = false
			hatRot = BASE_HAT_ROT
			hatVel = 0
			hatHolder.Rotation = BASE_HAT_ROT
		else
			if not (CFG.WinterMenuBgSnow ~= false) then
				winterBgSnow.Visible = false
			end
			refillMounds()
		end
	end
	ClearSight.applyWinterMenu = applyWinterMenu

	local stopTick = ClearSight.tick(function(dt)
		if not isAlive then return end
		dt = math.clamp(dt or (1 / 60), 1 / 240, 0.08)

		local vp = (camera and camera.ViewportSize) or Vector2.new(1920, 1080)
		local winOk = UI.window and UI.window.Parent ~= nil
		local curVis = winOk and (CFG.WinterMenu ~= false) and UI.window.Visible
		local scale = (UI.uiScale and UI.uiScale.Scale) or 1

		-- Осыпание оставшегося снега при закрытии меню.
		if wasVisible and not curVis then
			winterCapLayer.Visible = false
			winterBgSnow.Visible = false
			if (CFG.WinterMenu ~= false) and lastRelPos and lastAbsSize then
				shakeOffRoof(lastRelPos, lastAbsSize, scale)
			end
			prevPos = nil
			hatRot = BASE_HAT_ROT
			hatVel = 0
			hatHolder.Rotation = BASE_HAT_ROT
		elseif (not wasVisible) and curVis then
			-- При каждом открытии меню (включая завершение shatter-анимации)
			-- гарантируем полную пышную снежную шапку и сбрасываем prevPos.
			refillMounds()
			prevPos = nil
			hatRot = BASE_HAT_ROT
			hatVel = 0
			hatHolder.Rotation = BASE_HAT_ROT
		end
		wasVisible = curVis

		local menuDist = 0
		if curVis then
			local guiOrigin = gui.AbsolutePosition
			local absPos = UI.window.AbsolutePosition
			local absSize = UI.window.AbsoluteSize
			local relX = absPos.X - guiOrigin.X
			local relY = absPos.Y - guiOrigin.Y
			lastRelPos = Vector2.new(relX, relY)
			lastAbsSize = absSize

			-- Синхронизация слоя шапки и сугробов в локальных координатах gui (учёт IgnoreGuiInset / топбара).
			winterCapLayer.Position = UDim2.fromOffset(relX, relY)
			winterCapLayer.Size = UDim2.fromOffset(absSize.X, absSize.Y)
			if not winterCapLayer.Visible then
				winterCapLayer.Visible = true
			end

			hatHolder.Visible = (CFG.WinterMenuHat ~= false)
			hatHolder.Position = UDim2.fromOffset(12 * scale, 4 * scale)
			hatHolder.Size = UDim2.fromOffset(66 * scale, 56 * scale)

			-- Отслеживание перемещения окна (игнорируем первый кадр и скачки layout/масштаба > 400 px).
			local dx, dy = 0, 0
			if prevPos then
				local rawDx = relX - prevPos.X
				local rawDy = relY - prevPos.Y
				local rawDist = math.sqrt(rawDx * rawDx + rawDy * rawDy)
				if rawDist <= 400 then
					dx, dy = rawDx, rawDy
					menuDist = rawDist
				end
			end
			prevPos = Vector2.new(relX, relY)

			-- Пружинная инерция шапки от горизонтального смещения.
			local targetRot = BASE_HAT_ROT + math.clamp(-dx * 0.9, -24, 24)
			local springForce = (targetRot - hatRot) * 140
			hatVel = (hatVel + springForce * dt) * math.exp(-10 * dt)
			hatRot = hatRot + hatVel * dt
			hatHolder.Rotation = hatRot

			-- Снег осыпается при перетаскивании (dist > 1.5 px).
			if menuDist > 1.5 then
				local leftPad = 20 * scale
				local span = math.max(40, absSize.X - leftPad * 2)
				local lossBase = math.clamp(menuDist * 0.0042, 0.003, 0.12)
				local maxSpawns = math.clamp(math.floor(menuDist * 0.25) + 1, 1, 7)
				local spawned = 0
				for i = 1, MOUND_COUNT do
					local m = mounds[i]
					if m.fill > 0.05 then
						local loss = lossBase * rng:NextNumber(0.45, 1.55)
						m.fill = math.max(0, m.fill - loss)
						if spawned < maxSpawns and rng:NextNumber() < 0.35 then
							local sx = relX + leftPad + m.xRatio * span + rng:NextNumber(-10, 10)
							local sy = relY + rng:NextNumber(-4, 4)
							spawnFallFlake(
								sx, sy,
								-dx * 0.25 + math.random(-55, 55),
								math.random(-20, 45) + math.max(0, dy * 0.25),
								rng:NextNumber(3, 9) * math.clamp(scale, 0.75, 1.15)
							)
							spawned = spawned + 1
						end
					end
				end
			elseif (CFG.WinterSnowRegrow ~= false) then
				-- Базовое медленное наметание снега в покое (~10-15 с до полной шапки).
				for i = 1, MOUND_COUNT do
					local m = mounds[i]
					if m.fill < 1.0 then
						m.fill = math.min(1.0, m.fill + dt * 0.04)
					end
				end
			end

			updateMoundLayout(absSize, scale)

			-- Фоновый снегопад (пока меню открыто и включён WinterMenuBgSnow).
			if (CFG.WinterMenuBgSnow ~= false) then
				if not winterBgSnow.Visible then winterBgSnow.Visible = true end
				local leftEdge = relX + 18 * scale
				local rightEdge = relX + absSize.X - 18 * scale
				local topEdge = relY
				local roofSpan = math.max(20, rightEdge - leftEdge)
				for i = 1, BG_SNOW_COUNT do
					local b = bgPool[i]
					local oldY = b.y
					b.y = b.y + b.vy * dt
					b.x = b.x + (b.vx + math.sin(os.clock() * b.swayFreq + b.phase) * b.swayAmp) * dt
					if b.x < -8 then b.x = vp.X + 6 elseif b.x > vp.X + 8 then b.x = -6 end

					-- Попадание снежинки на крышу меню в покое -> подрастает ближайший холмик.
					if menuDist < 1.5 and oldY <= topEdge and b.y >= topEdge and b.x >= leftEdge and b.x <= rightEdge then
						if (CFG.WinterSnowRegrow ~= false) then
							local ratio = (b.x - leftEdge) / roofSpan
							local idx = math.clamp(math.floor(ratio * (MOUND_COUNT - 1) + 0.5) + 1, 1, MOUND_COUNT)
							local m = mounds[idx]
							if m and m.fill < 1.0 then
								m.fill = math.min(1.0, m.fill + 0.08)
							end
						end
						b.y = rng:NextNumber(-18, -4)
						b.x = rng:NextNumber(0, vp.X)
					elseif b.y > vp.Y + 12 then
						b.y = rng:NextNumber(-18, -4)
						b.x = rng:NextNumber(0, vp.X)
					end
					b.frame.Position = UDim2.fromOffset(b.x, b.y)
				end
			else
				if winterBgSnow.Visible then winterBgSnow.Visible = false end
			end
		end

		-- Обновление физики всех активных осыпающихся снежинок.
		local anyActive = false
		for i = 1, FALL_POOL_SIZE do
			local p = fallPool[i]
			if p.active then
				p.age = p.age + dt
				if p.age >= p.life or p.y > vp.Y + 24 then
					p.active = false
					p.frame.Visible = false
				else
					anyActive = true
					p.vy = p.vy + 520 * dt
					p.x = p.x + (p.vx + math.sin(p.age * p.swayFreq + p.phase) * p.swayAmp) * dt
					p.y = p.y + p.vy * dt
					local t = p.age / p.life
					p.frame.Position = UDim2.fromOffset(p.x, p.y)
					p.frame.BackgroundTransparency = math.clamp(p.baseTrans + (1 - p.baseTrans) * t, 0, 1)
				end
			end
		end
		if winterFallLayer.Visible ~= anyActive then
			winterFallLayer.Visible = anyActive
		end
	end)

	_G.ClearSightPart15Unload = function()
		if stopTick then stopTick(); stopTick = nil end
		clearFallPool()
		table.clear(fallPool)
		table.clear(bgPool)
		table.clear(mounds)
		if winterBgSnow and winterBgSnow.Parent then winterBgSnow:Destroy() end
		if winterCapLayer and winterCapLayer.Parent then winterCapLayer:Destroy() end
		if winterFallLayer and winterFallLayer.Parent then winterFallLayer:Destroy() end
		ClearSight.applyWinterMenu = nil
		prevPos = nil
		lastRelPos = nil
		lastAbsSize = nil
		wasVisible = false
	end

	applyWinterMenu()
end
ClearSightPart15WinterUI()

-- ==========================================
-- 16. ДЕТАЛИЗИРОВАННЫЕ 3D-КРЫЛЬЯ (HD) И КАГУНЕ КЕНА КАНЕКИ (RINKAKU)
-- Вынесено в отдельную глобальную функцию (0 новых локалов в главном чанке).
-- ==========================================
function ClearSightPart16WingsKagune()
	local fxRoot = Instance.new("Folder", workspace)
	fxRoot.Name = "ClearSightWingsKaguneFX"

	local function makePart(parent, className, size, color, material, trans, refl)
		local p = Instance.new(className or "Part")
		p.Size = size
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.Transparency = trans or 0
		p.Reflectance = refl or 0
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
		return p
	end

	local function parseHexOpt(raw)
		if type(raw) ~= "string" or raw == "" then return nil end
		local ok, col = pcall(function() return Color3.fromHex(raw) end)
		if ok and typeof(col) == "Color3" then return col end
		return nil
	end

	local function getWingPalette()
		local style = CFG.WingsHDStyle or "Ледяной серафим"
		local custom = parseHexOpt(CFG.WingsHDColor)
		if style == "Золотой ангел" then
			local body = custom or Color3.fromRGB(255, 208, 98)
			return body, Color3.fromRGB(255, 166, 28), Color3.fromRGB(255, 246, 205), body:Lerp(Color3.fromRGB(110, 46, 4), 0.62)
		elseif style == "Тёмный феникс" then
			local body = custom or Color3.fromRGB(132, 20, 24)
			return body, Color3.fromRGB(255, 74, 22), Color3.fromRGB(255, 196, 78), body:Lerp(Color3.fromRGB(18, 4, 8), 0.72)
		elseif style == "Кибер-неон" then
			local body = custom or Color3.fromRGB(34, 68, 128)
			return body, Color3.fromRGB(0, 228, 255), Color3.fromRGB(196, 64, 255), body:Lerp(Color3.fromRGB(6, 8, 26), 0.74)
		else -- "Ледяной серафим"
			local body = custom or Color3.fromRGB(150, 222, 255)
			return body, Color3.fromRGB(64, 192, 255), Color3.fromRGB(232, 247, 255), body:Lerp(Color3.fromRGB(10, 34, 116), 0.68)
		end
	end

	local function getKagunePalette()
		local style = CFG.KaguneStyle or "Ринкаку (Классика)"
		if style == "Чёрный жнец" then
			return Color3.fromRGB(14, 10, 14), Color3.fromRGB(196, 12, 32), Color3.fromRGB(255, 34, 58), Color3.fromRGB(255, 132, 148)
		elseif style == "Кровавый неон" then
			return Color3.fromRGB(36, 6, 12), Color3.fromRGB(255, 22, 52), Color3.fromRGB(255, 110, 125), Color3.fromRGB(255, 202, 214)
		else -- "Ринкаку (Классика)"
			return Color3.fromRGB(18, 8, 10), Color3.fromRGB(225, 14, 38), Color3.fromRGB(255, 30, 60), Color3.fromRGB(255, 138, 136)
		end
	end

	local wingData = nil
	local kaguneData = nil

	local function clearWings()
		if wingData then
			if wingData.folder and wingData.folder.Parent then
				wingData.folder:Destroy()
			end
			wingData = nil
		end
	end

	local function clearKagune()
		if kaguneData then
			if kaguneData.folder and kaguneData.folder.Parent then
				kaguneData.folder:Destroy()
			end
			kaguneData = nil
		end
	end

	local WING_ARM_PTS = {
		{0.06, 0.02, 0.00},
		{0.30, 0.40, 0.04},
		{0.62, 0.80, 0.08},
		{1.00, 1.14, 0.12},
		{1.44, 1.36, 0.14},
		{1.92, 1.40, 0.12},
		{2.42, 1.18, 0.08},
		{2.86, 0.76, 0.04},
	}

	local WING_FEATHERS = {
		-- Tier 1: длинные маховые перья.
		{tier = 1, t = 0.42, ang = 18, len = 2.65, w = 0.62, z = 0.02, segs = 3},
		{tier = 1, t = 0.50, ang = 28, len = 3.00, w = 0.68, z = 0.04, segs = 3},
		{tier = 1, t = 0.58, ang = 37, len = 3.28, w = 0.72, z = 0.06, segs = 3},
		{tier = 1, t = 0.66, ang = 45, len = 3.50, w = 0.75, z = 0.08, segs = 3},
		{tier = 1, t = 0.74, ang = 52, len = 3.66, w = 0.76, z = 0.10, segs = 3},
		{tier = 1, t = 0.82, ang = 59, len = 3.62, w = 0.74, z = 0.11, segs = 3},
		{tier = 1, t = 0.90, ang = 66, len = 3.44, w = 0.70, z = 0.12, segs = 3},
		{tier = 1, t = 0.99, ang = 73, len = 3.08, w = 0.64, z = 0.13, segs = 3, anchor = true},
		-- Tier 2: средние перья.
		{tier = 2, t = 0.08, ang = 2, len = 1.72, w = 0.52, z = 0.12, segs = 2},
		{tier = 2, t = 0.14, ang = 6, len = 1.96, w = 0.56, z = 0.13, segs = 2},
		{tier = 2, t = 0.20, ang = 10, len = 2.18, w = 0.59, z = 0.14, segs = 2},
		{tier = 2, t = 0.26, ang = 13, len = 2.36, w = 0.62, z = 0.15, segs = 2},
		{tier = 2, t = 0.32, ang = 16, len = 2.54, w = 0.64, z = 0.16, segs = 2},
		{tier = 2, t = 0.38, ang = 19, len = 2.66, w = 0.64, z = 0.17, segs = 2},
		{tier = 2, t = 0.43, ang = 21, len = 2.58, w = 0.62, z = 0.17, segs = 2},
		{tier = 2, t = 0.48, ang = 23, len = 2.42, w = 0.58, z = 0.16, segs = 2},
		-- Tier 3: кроющие перья, плотный многослойный веер.
		{tier = 3, t = 0.05, ang = 12, len = 1.02, w = 0.44, z = 0.22, segs = 2},
		{tier = 3, t = 0.13, ang = 20, len = 1.20, w = 0.46, z = 0.23, segs = 2},
		{tier = 3, t = 0.22, ang = 27, len = 1.38, w = 0.48, z = 0.24, segs = 2},
		{tier = 3, t = 0.31, ang = 33, len = 1.54, w = 0.50, z = 0.24, segs = 2},
		{tier = 3, t = 0.40, ang = 38, len = 1.68, w = 0.52, z = 0.24, segs = 2},
		{tier = 3, t = 0.49, ang = 43, len = 1.80, w = 0.53, z = 0.23, segs = 2},
		{tier = 3, t = 0.58, ang = 47, len = 1.84, w = 0.52, z = 0.22, segs = 2},
		{tier = 3, t = 0.67, ang = 51, len = 1.74, w = 0.50, z = 0.21, segs = 2},
		{tier = 3, t = 0.76, ang = 55, len = 1.52, w = 0.46, z = 0.20, segs = 2},
		-- Tier 4: мягкие нижние перья у основания.
		{tier = 4, t = 0.04, ang = -6, len = 0.96, w = 0.46, z = 0.00, segs = 1},
		{tier = 4, t = 0.10, ang = 0, len = 1.12, w = 0.50, z = 0.01, segs = 1},
		{tier = 4, t = 0.16, ang = 6, len = 1.26, w = 0.52, z = 0.02, segs = 1},
		{tier = 4, t = 0.23, ang = 12, len = 1.36, w = 0.50, z = 0.03, segs = 1},
	}

	local WING_MANTLE = {
		{t = 0.03, ox = 0.04, oy = 0.00, z = 0.26, w = 0.92, th = 0.46, len = 1.05, glow = 0.10, bright = 0.05},
		{t = 0.12, ox = 0.16, oy = 0.10, z = 0.28, w = 0.82, th = 0.40, len = 0.98, glow = 0.28, bright = 0.10},
		{t = 0.24, ox = 0.20, oy = 0.10, z = 0.27, w = 0.72, th = 0.34, len = 0.88, glow = 0.42, bright = 0.16},
		{t = 0.37, ox = 0.22, oy = 0.08, z = 0.25, w = 0.62, th = 0.29, len = 0.78, glow = 0.56, bright = 0.22},
		{t = 0.50, ox = 0.20, oy = 0.06, z = 0.23, w = 0.54, th = 0.25, len = 0.68, glow = 0.68, bright = 0.28},
		{t = 0.63, ox = 0.16, oy = 0.04, z = 0.20, w = 0.46, th = 0.22, len = 0.58, glow = 0.78, bright = 0.32},
	}

	local WING_WISPS = {
		{
			rootT = 0.84, phase = 0.0,
			offsets = {
				{0.00, 0.00, 0.00},
				{0.62, 0.14, 0.16},
				{1.26, 0.02, 0.30},
				{1.86, -0.38, 0.42},
			},
		},
		{
			rootT = 0.58, phase = 1.9,
			offsets = {
				{0.00, 0.00, 0.00},
				{0.40, -0.42, 0.14},
				{0.84, -0.98, 0.28},
				{1.18, -1.64, 0.38},
			},
		},
	}

	local function addJoint(rig, name)
		local a = Instance.new("Attachment", rig)
		a.Name = name or "WingJoint"
		a.Visible = false
		return a
	end

	local function addWingBeam(parent, a0, a1, w0, w1, c0, c1, t0, t1, bright, zoff, name)
		local b = Instance.new("Beam", parent)
		b.Name = name or "WingBeam"
		b.Attachment0 = a0
		b.Attachment1 = a1
		b.Width0 = w0
		b.Width1 = w1
		b.Color = ColorSequence.new(c0, c1)
		b.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, math.clamp(t0, 0, 1)),
			NumberSequenceKeypoint.new(1, math.clamp(t1, 0, 1)),
		})
		b.LightEmission = 1
		b.LightInfluence = 0
		b.Brightness = bright or 1
		b.ZOffset = zoff or 0
		b.FaceCamera = true
		b.Texture = ""
		b.TextureSpeed = 0
		b.CurveSize0 = 0
		b.CurveSize1 = 0
		b.Segments = 1
		b.Enabled = true
		return b
	end

	local function armSample(ctrl, t)
		t = math.clamp(t, 0, 1)
		local n = #ctrl
		local f = t * (n - 1)
		local i = math.floor(f) + 1
		if i >= n then i = n - 1 end
		local u = f - (i - 1)
		local p0 = ctrl[math.max(1, i - 1)]
		local p1 = ctrl[i]
		local p2 = ctrl[i + 1]
		local p3 = ctrl[math.min(n, i + 2)]
		local u2 = u * u
		local u3 = u2 * u
		local x = 0.5 * ((2 * p1[1]) + (-p0[1] + p2[1]) * u
			+ (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * u2
			+ (-p0[1] + 3 * p1[1] - 3 * p2[1] + p3[1]) * u3)
		local y = 0.5 * ((2 * p1[2]) + (-p0[2] + p2[2]) * u
			+ (2 * p0[2] - 5 * p1[2] + 4 * p2[2] - p3[2]) * u2
			+ (-p0[2] + 3 * p1[2] - 3 * p2[2] + p3[2]) * u3)
		local z = 0.5 * ((2 * p1[3]) + (-p0[3] + p2[3]) * u
			+ (2 * p0[3] - 5 * p1[3] + 4 * p2[3] - p3[3]) * u2
			+ (-p0[3] + 3 * p1[3] - 3 * p2[3] + p3[3]) * u3)
		return x, y, z
	end

	local function wingPoint(pose, side, x, y, z)
		local fx = x * pose.fc - y * pose.fs
		local fy = x * pose.fs + y * pose.fc
		local sx = fx * pose.wc - z * pose.ws
		local sz = fx * pose.ws + z * pose.wc
		local m = pose.sc
		return CFrame.new(
			pose.bx + pose.rx * (side * sx * m) + pose.ux * (fy * m) + pose.kx * (sz * m),
			pose.by + pose.ry * (side * sx * m) + pose.uy * (fy * m) + pose.ky * (sz * m),
			pose.bz + pose.rz * (side * sx * m) + pose.uz * (fy * m) + pose.kz * (sz * m)
		)
	end

	local function wingVec(pose, side, x, y, z)
		local fx = x * pose.fc - y * pose.fs
		local fy = x * pose.fs + y * pose.fc
		local sx = fx * pose.wc - z * pose.ws
		local sz = fx * pose.ws + z * pose.wc
		local m = pose.sc
		return Vector3.new(
			(pose.rx * (side * sx) + pose.ux * fy + pose.kx * sz) * m,
			(pose.ry * (side * sx) + pose.uy * fy + pose.ky * sz) * m,
			(pose.rz * (side * sx) + pose.uz * fy + pose.kz * sz) * m
		)
	end

	local function segProfile(nSeg, k)
		if nSeg <= 1 then return 0.92 end
		if nSeg == 2 then return (k == 1) and 0.86 or 0.74 end
		return (k == 1 and 0.76) or ((k == 2 and 1.0) or 0.62)
	end

	local function buildWings()
		clearWings()
		if not CFG.WingsHD or not isAlive then return end
		local folder = Instance.new("Folder", fxRoot)
		folder.Name = "WingsHD"
		local bodyCol, glowCol, accentCol, deepCol = getWingPalette()
		local sc = math.clamp((tonumber(CFG.WingsHDScale) or 100) / 100, 0.6, 1.6)
		local wantFX = (CFG.WingsHDTrails ~= false)
		local white = Color3.new(1, 1, 1)

		local data = {
			folder = folder,
			socket = nil,
			socketInner = nil,
			socketAura = nil,
			socketAura2 = nil,
			petals = {},
			halo = nil,
			sides = {},
			sc = sc,
			style = CFG.WingsHDStyle or "Ледяной серафим",
			colorKey = tostring(CFG.WingsHDColor or ""),
			fx = wantFX,
		}

		-- Невидимый якорь в начале координат: к нему крепятся Attachment'ы лучей и ореола.
		local rig = Instance.new("Part", folder)
		rig.Name = "WingsHDRig"
		rig.Size = Vector3.new(0.05, 0.05, 0.05)
		rig.CFrame = CFrame.new(0, 0, 0)
		rig.Anchored = true
		rig.CanCollide = false
		rig.CanTouch = false
		rig.CanQuery = false
		rig.Massless = true
		rig.CastShadow = false
		rig.Transparency = 1
		rig.TopSurface = Enum.SurfaceType.Smooth
		rig.BottomSurface = Enum.SurfaceType.Smooth
		data.rig = rig

		local function tierColors(tier)
			if tier == 1 then
				return deepCol:Lerp(bodyCol, 0.58), bodyCol:Lerp(glowCol, 0.52), glowCol:Lerp(accentCol, 0.72)
			elseif tier == 2 then
				return deepCol:Lerp(bodyCol, 0.42), bodyCol:Lerp(glowCol, 0.34), glowCol:Lerp(accentCol, 0.46)
			elseif tier == 3 then
				return deepCol:Lerp(bodyCol, 0.50), bodyCol:Lerp(glowCol, 0.16), glowCol:Lerp(accentCol, 0.30)
			end
			return deepCol:Lerp(bodyCol, 0.26), deepCol:Lerp(bodyCol, 0.54), bodyCol:Lerp(glowCol, 0.42)
		end
		local function vaneColor(tier, u)
			local c0, c1, c2 = tierColors(tier)
			if u < 0.5 then return c0:Lerp(c1, u * 2) end
			return c1:Lerp(c2, (u - 0.5) * 2)
		end
		local function coreColor(tier, u)
			local mix = (tier == 1 and 0.56) or ((tier == 2 and 0.46) or 0.36)
			return glowCol:Lerp(accentCol, mix):Lerp(white, 0.18 + 0.42 * u)
		end

		-- Центральный кристалл-эмблема на спине.
		local socket = makePart(folder, "Part", Vector3.new(0.46, 0.72, 0.34) * sc, glowCol, Enum.Material.Neon, 0.02, 0)
		socket.Name = "WingCore"
		socket.Shape = Enum.PartType.Ball
		socket.CFrame = CFrame.new(0, 50000, 0)
		data.socket = socket

		local inner = makePart(folder, "Part", Vector3.new(0.24, 0.42, 0.18) * sc, accentCol:Lerp(white, 0.55), Enum.Material.Neon, 0.0, 0)
		inner.Name = "WingCoreLight"
		inner.Shape = Enum.PartType.Ball
		inner.CFrame = CFrame.new(0, 50000, 0)
		data.socketInner = inner

		local aura = makePart(folder, "Part", Vector3.new(0.86, 0.86, 0.86) * sc, accentCol, Enum.Material.Glass, 0.48, 0.3)
		aura.Name = "WingCoreAura"
		aura.Shape = Enum.PartType.Ball
		aura.CFrame = CFrame.new(0, 50000, 0)
		data.socketAura = aura

		local aura2 = makePart(folder, "Part", Vector3.new(1.45, 1.45, 1.45) * sc, glowCol, Enum.Material.Glass, 0.80, 0.15)
		aura2.Name = "WingCoreHalo"
		aura2.Shape = Enum.PartType.Ball
		aura2.CFrame = CFrame.new(0, 50000, 0)
		data.socketAura2 = aura2

		for i = 1, 4 do
			local petal = makePart(folder, "Part", Vector3.new(0.18, 0.46, 0.10) * sc, accentCol:Lerp(white, 0.2), Enum.Material.Glass, 0.22, 0.45)
			petal.Name = "WingCorePetal"
			petal.Shape = Enum.PartType.Ball
			petal.CFrame = CFrame.new(0, 50000, 0)
			data.petals[i] = petal
		end

		if wantFX then
			local light = Instance.new("PointLight", socket)
			light.Name = "WingGlow"
			light.Color = glowCol
			light.Range = 12 * sc
			light.Brightness = 2.0
			light.Shadows = false
		end

		-- Парящий двойной ореол с кристаллами и лучами.
		local haloCount = 28
		local haloInner = 20
		local haloRay = 8
		local haloAtts, innerAtts, rayIn, rayOut = {}, {}, {}, {}
		for i = 1, haloCount do haloAtts[i] = addJoint(rig, "WingHaloJoint") end
		for i = 1, haloInner do innerAtts[i] = addJoint(rig, "WingHaloJoint") end
		for i = 1, haloCount do
			local j = (i % haloCount) + 1
			addWingBeam(folder, haloAtts[i], haloAtts[j], 0.11 * sc, 0.11 * sc,
				glowCol, accentCol, 0.14, 0.14, 1.5, 0.01, "WingHalo")
		end
		for i = 1, haloInner do
			local j = (i % haloInner) + 1
			addWingBeam(folder, innerAtts[i], innerAtts[j], 0.055 * sc, 0.055 * sc,
				accentCol:Lerp(white, 0.35), glowCol, 0.26, 0.26, 1.45, 0.02, "WingHaloInner")
		end
		for i = 1, haloRay do
			rayIn[i] = addJoint(rig, "WingHaloRayJoint")
			rayOut[i] = addJoint(rig, "WingHaloRayJoint")
			addWingBeam(folder, rayIn[i], rayOut[i], 0.15 * sc, 0.025 * sc,
				accentCol:Lerp(white, 0.4), glowCol, 0.10, 0.55, 1.6, 0.03, "WingHaloRay")
		end
		local haloGems = {}
		for i = 1, 8 do
			local gs = ((i % 2 == 0) and 0.22 or 0.28) * sc
			local gcol = (i % 2 == 0) and accentCol:Lerp(white, 0.35) or glowCol:Lerp(accentCol, 0.25)
			local gp = makePart(folder, "Part", Vector3.new(gs, gs, gs), gcol, Enum.Material.Neon, 0.02, 0)
			gp.Name = "WingHaloGem"
			gp.Shape = Enum.PartType.Ball
			haloGems[i] = gp
		end
		data.halo = {
			atts = haloAtts, count = haloCount,
			inner = innerAtts, innerCount = haloInner,
			rayIn = rayIn, rayOut = rayOut, rayCount = haloRay,
			gems = haloGems, gemCount = 8,
		}

		local armVaneW = {0.20, 0.34, 0.38, 0.36, 0.32, 0.27, 0.22, 0.15}
		local armCoreW = {0.06, 0.10, 0.12, 0.12, 0.11, 0.10, 0.08, 0.05}

		for _, side in ipairs({-1, 1}) do
			local sd = {
				side = side,
				armAtts = {},
				orbs = {},
				feathers = {},
				mantle = {},
				wisps = {},
				trailFeather = nil,
				trailPart = nil,
				fxAtt = nil,
				lightAtt = nil,
			}

			for i = 1, #WING_ARM_PTS do
				sd.armAtts[i] = addJoint(rig, "WingArmJoint")
			end
			for seg = 1, #WING_ARM_PTS - 1 do
				addWingBeam(folder, sd.armAtts[seg], sd.armAtts[seg + 1],
					armVaneW[seg] * sc, armVaneW[seg + 1] * sc,
					accentCol:Lerp(glowCol, 0.35), glowCol:Lerp(accentCol, 0.25),
					0.30, 0.24, 1.15, 0.0, "WingArmGlow")
				addWingBeam(folder, sd.armAtts[seg], sd.armAtts[seg + 1],
					armCoreW[seg] * sc, armCoreW[seg + 1] * sc,
					glowCol:Lerp(white, 0.35), glowCol:Lerp(white, 0.55),
					0.02, 0.06, 1.5, 0.03 * sc, "WingArmCore")
			end

			for i = 1, #WING_ARM_PTS do
				local osize = ((i == 1 and 0.46) or (i >= 6 and 0.34) or 0.28) * sc
				local orb = makePart(folder, "Part", Vector3.new(osize, osize, osize),
					accentCol:Lerp(glowCol, 0.35):Lerp(white, 0.25), Enum.Material.Neon, 0.04, 0)
				orb.Name = "WingArmGem"
				orb.Shape = Enum.PartType.Ball
				orb.CFrame = CFrame.new(0, 50000, 0)
				sd.orbs[i] = orb
			end

			for fi, spec in ipairs(WING_FEATHERS) do
				local nJ = spec.segs + 1
				local vanes, cores, shells = {}, {}, {}
				local widths, coreOffs = {}, {}
				for k = 1, spec.segs do
					local uMid = (k - 0.5) / spec.segs
					local w = spec.w * sc * segProfile(spec.segs, k)
					local segLen = spec.len * sc / spec.segs
					local th = math.max(0.055 * sc, w * 0.26)
					local vc = vaneColor(spec.tier, uMid)
					local vane = makePart(folder, "Part", Vector3.new(w, th, segLen * 1.46), vc, Enum.Material.Neon, 0.06, 0)
					vane.Name = "WingFeatherVane"
					vane.Shape = Enum.PartType.Ball
					vanes[k] = vane
					widths[k] = w
					local cc = coreColor(spec.tier, uMid)
					local cw = math.max(0.085 * sc, w * 0.24)
					local core = makePart(folder, "Part", Vector3.new(cw, cw * 0.8, segLen * 1.24), cc, Enum.Material.Neon, 0.0, 0)
					core.Name = "WingFeatherCore"
					core.Shape = Enum.PartType.Ball
					cores[k] = core
					coreOffs[k] = th * 0.58
					if spec.tier == 1 then
						local sh = makePart(folder, "Part", Vector3.new(w * 1.26, math.max(0.04 * sc, w * 0.16), segLen * 1.58),
							glowCol:Lerp(accentCol, 0.55), Enum.Material.Glass, 0.62, 0.3)
						sh.Name = "WingFeatherAura"
						sh.Shape = Enum.PartType.Ball
						shells[k] = sh
					end
				end
				local fe = {
					spec = spec, t = spec.t, tier = spec.tier, len = spec.len,
					z = spec.z, ang = math.rad(spec.ang),
					vanes = vanes, cores = cores, shells = shells,
					widths = widths, coreOffs = coreOffs,
					px = {}, py = {}, pz = {}, wx = {}, wy = {}, wz = {},
					phase = (fi - 1) * 0.43 + (spec.tier - 1) * 0.61,
					anchor = spec.anchor == true,
					tip = nil,
				}
				sd.feathers[#sd.feathers + 1] = fe
				if spec.anchor then sd.trailFeather = fe end
			end

			for mi, ms in ipairs(WING_MANTLE) do
				local mcol = bodyCol:Lerp(glowCol, ms.glow):Lerp(accentCol, ms.bright)
				local mp = makePart(folder, "Part", Vector3.new(ms.w * sc, ms.th * sc, ms.len * sc),
					mcol, Enum.Material.Neon, 0.04, 0)
				mp.Name = "WingMantle"
				mp.Shape = Enum.PartType.Ball
				mp.CFrame = CFrame.new(0, 50000, 0)
				sd.mantle[mi] = { spec = ms, part = mp, phase = mi * 0.7 }
			end

			if wantFX then
				for _, spec in ipairs(WING_WISPS) do
					local n = #spec.offsets
					local atts = {}
					for j = 1, n do
						atts[j] = addJoint(rig, "WingWispJoint")
					end
					for seg = 1, n - 1 do
						local u0 = (seg - 1) / (n - 1)
						local u1 = seg / (n - 1)
						local wa = math.max(0.016 * sc, (0.24 - 0.19 * u0) * sc)
						local wb = math.max(0.016 * sc, (0.24 - 0.19 * u1) * sc)
						addWingBeam(folder, atts[seg], atts[seg + 1], wa, wb,
							accentCol:Lerp(glowCol, u0), glowCol:Lerp(accentCol, u1),
							0.10 + 0.45 * u0, 0.10 + 0.45 * u1, 1.35, 0.03 * sc, "WingWisp")
					end
					sd.wisps[#sd.wisps + 1] = { spec = spec, atts = atts, phase = spec.phase }
				end

				local fxAtt = addJoint(rig, "WingFxJoint")
				local emitter = Instance.new("ParticleEmitter", fxAtt)
				emitter.Name = "WingSparkles"
				emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				emitter.Color = ColorSequence.new(glowCol:Lerp(white, 0.25), accentCol)
				emitter.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.24 * sc),
					NumberSequenceKeypoint.new(0.55, 0.12 * sc),
					NumberSequenceKeypoint.new(1, 0),
				})
				emitter.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.05),
					NumberSequenceKeypoint.new(1, 1),
				})
				emitter.Lifetime = NumberRange.new(0.8, 1.6)
				emitter.Rate = 10
				emitter.Speed = NumberRange.new(0.5, 1.6)
				emitter.SpreadAngle = Vector2.new(85, 85)
				emitter.Acceleration = Vector3.new(0, 0.5, 0)
				emitter.LightEmission = 1
				emitter.LightInfluence = 0
				emitter.Enabled = true

				local dust = Instance.new("ParticleEmitter", fxAtt)
				dust.Name = "WingFeatherDust"
				dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				dust.Color = ColorSequence.new(accentCol, glowCol)
				dust.Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.30 * sc),
					NumberSequenceKeypoint.new(0.6, 0.16 * sc),
					NumberSequenceKeypoint.new(1, 0),
				})
				dust.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.35),
					NumberSequenceKeypoint.new(1, 1),
				})
				dust.Lifetime = NumberRange.new(2.0, 3.2)
				dust.Rate = 3
				dust.Speed = NumberRange.new(0.2, 0.6)
				dust.SpreadAngle = Vector2.new(120, 120)
				dust.Acceleration = Vector3.new(0, -1.1, 0)
				dust.LightEmission = 0.9
				dust.LightInfluence = 0
				dust.Enabled = true
				sd.fxAtt = fxAtt

				local lightAtt = addJoint(rig, "WingLightJoint")
				local wl = Instance.new("PointLight", lightAtt)
				wl.Name = "WingSideGlow"
				wl.Color = glowCol
				wl.Range = 8 * sc
				wl.Brightness = 1.2
				wl.Shadows = false
				sd.lightAtt = lightAtt

				local trailPart = Instance.new("Part", folder)
				trailPart.Name = "WingTrailAnchor"
				trailPart.Size = Vector3.new(0.05, 0.05, 0.05)
				trailPart.CFrame = CFrame.new(0, 50000, 0)
				trailPart.Anchored = true
				trailPart.CanCollide = false
				trailPart.CanTouch = false
				trailPart.CanQuery = false
				trailPart.Massless = true
				trailPart.CastShadow = false
				trailPart.Transparency = 1
				trailPart.TopSurface = Enum.SurfaceType.Smooth
				trailPart.BottomSurface = Enum.SurfaceType.Smooth
				local ta0 = Instance.new("Attachment", trailPart)
				ta0.Name = "TrailA"
				ta0.Position = Vector3.new(-0.30 * sc, 0, 0)
				local ta1 = Instance.new("Attachment", trailPart)
				ta1.Name = "TrailB"
				ta1.Position = Vector3.new(0.30 * sc, 0, 0)
				local trail = Instance.new("Trail", trailPart)
				trail.Name = "WingTrail"
				trail.Attachment0 = ta0
				trail.Attachment1 = ta1
				trail.Color = ColorSequence.new(accentCol, glowCol)
				trail.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.06),
					NumberSequenceKeypoint.new(0.5, 0.48),
					NumberSequenceKeypoint.new(1, 1),
				})
				trail.WidthScale = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1.15),
					NumberSequenceKeypoint.new(1, 0.10),
				})
				trail.Lifetime = 0.55
				trail.MinLength = 0.05
				trail.FaceCamera = true
				trail.LightEmission = 1
				trail.LightInfluence = 0
				trail.Brightness = 1.3
				trail.Texture = ""
				trail.Enabled = true
				sd.trailPart = trailPart
			end

			data.sides[#data.sides + 1] = sd
		end

		wingData = data
	end

	local KAGUNE_CYL_Z = CFrame.Angles(0, math.pi / 2, 0)
	local KAGUNE_CYL_Y = CFrame.Angles(0, 0, math.pi / 2)
	local KAGUNE_CLAW_LEN = {0.28, 0.25, 0.22, 0.19, 0.16}
	local KAGUNE_CLAW_RAD = {0.118, 0.096, 0.076, 0.056, 0.036}
	local KAGUNE_CLAW_BEND = {-0.24, -0.30, -0.36, -0.42, -0.48}
	local KAGUNE_BARB_LEN = {0.20, 0.17, 0.14}
	local KAGUNE_BARB_RAD = {0.080, 0.060, 0.038}
	local KAGUNE_BARB_BEND = {-0.30, -0.36, -0.42}

	local function buildKagune()
		clearKagune()
		if not CFG.Kagune or not isAlive then return end
		local folder = Instance.new("Folder", fxRoot)
		folder.Name = "KanekiKagune"
		local shellCol, veinCol, tipCol, hotCol = getKagunePalette()
		local sc = math.clamp((tonumber(CFG.KaguneScale) or 100) / 100, 0.6, 1.6)
		local count = (tostring(CFG.KaguneCount or "") == "6 (Ярость)") and 6 or 4
		local wantFX = (CFG.KaguneFX ~= false)
		local segCount = 14
		local white = Color3.new(1, 1, 1)

		local data = {
			folder = folder,
			root = nil,
			rootGlow = nil,
			rootAura = nil,
			rootSpurs = {},
			rootGems = {},
			tentacles = {},
			sc = sc,
			count = count,
			style = CFG.KaguneStyle or "Ринкаку (Классика)",
			fx = wantFX,
		}

		-- Органическое обсидиановое ядро-карапас на пояснице с багровым гребнем и воротником из шипов.
		local root = makePart(folder, "Part", Vector3.new(0.62 * sc, 0.98 * sc, 1.08 * sc), shellCol, Enum.Material.SmoothPlastic, 0, 0.34)
		root.Name = "KaguneRoot"
		root.Shape = Enum.PartType.Cylinder
		root.CFrame = CFrame.new(0, 50000, 0)
		local rootGlow = makePart(folder, "Part", Vector3.new(0.52 * sc, 0.22 * sc, 0.46 * sc), veinCol:Lerp(tipCol, 0.45), Enum.Material.Neon, 0.04, 0)
		rootGlow.Name = "KaguneRootGlow"
		rootGlow.Shape = Enum.PartType.Cylinder
		rootGlow.CFrame = CFrame.new(0, 50000, 0)
		local rootAura = makePart(folder, "Part", Vector3.new(0.80 * sc, 1.36 * sc, 1.44 * sc), veinCol:Lerp(tipCol, 0.25), Enum.Material.Glass, 0.74, 0.36)
		rootAura.Name = "KaguneRootAura"
		rootAura.Shape = Enum.PartType.Cylinder
		rootAura.CFrame = CFrame.new(0, 50000, 0)
		data.root = root
		data.rootGlow = rootGlow
		data.rootAura = rootAura

		for i = 1, 6 do
			local ang = (i - 1) / 6 * math.pi * 2 + math.pi / 6
			local baseLen = 0.38 * sc
			local tipLen = 0.34 * sc
			local baseCol = shellCol:Lerp(veinCol, 0.34)
			local base = makePart(folder, "Part", Vector3.new(baseLen, 0.17 * sc, 0.17 * sc), baseCol, Enum.Material.SmoothPlastic, 0, 0.30)
			base.Name = "KaguneRootSpur"
			base.Shape = Enum.PartType.Cylinder
			base.CFrame = CFrame.new(0, 50000, 0)
			local tip = makePart(folder, "Part", Vector3.new(tipLen, 0.078 * sc, 0.078 * sc), veinCol:Lerp(tipCol, 0.35):Lerp(hotCol, 0.12), Enum.Material.Neon, 0.03, 0)
			tip.Name = "KaguneRootSpur"
			tip.Shape = Enum.PartType.Cylinder
			tip.CFrame = CFrame.new(0, 50000, 0)
			data.rootSpurs[i] = { base = base, tip = tip, ang = ang, baseLen = baseLen, tipLen = tipLen }
		end

		for i = 1, 6 do
			local ang = (i - 1) / 6 * math.pi * 2 + math.pi / 3
			local gemLen = 0.24 * sc
			local gemDia = 0.10 * sc
			local gem = makePart(folder, "Part", Vector3.new(gemLen, gemDia, gemDia), hotCol:Lerp(white, 0.15), Enum.Material.Neon, 0.0, 0)
			gem.Name = "KaguneRootGem"
			gem.Shape = Enum.PartType.Cylinder
			gem.CFrame = CFrame.new(0, 50000, 0)
			data.rootGems[i] = { part = gem, ang = ang, len = gemLen, dia = gemDia }
		end

		if wantFX then
			local att = Instance.new("Attachment", root)
			local embers = Instance.new("ParticleEmitter", att)
			embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			embers.Color = ColorSequence.new(tipCol:Lerp(hotCol, 0.35), veinCol)
			embers.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.26 * sc),
				NumberSequenceKeypoint.new(0.6, 0.14 * sc),
				NumberSequenceKeypoint.new(1, 0),
			})
			embers.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.10),
				NumberSequenceKeypoint.new(1, 1),
			})
			embers.Lifetime = NumberRange.new(0.7, 1.4)
			embers.Rate = 14
			embers.Speed = NumberRange.new(1.0, 2.8)
			embers.Acceleration = Vector3.new(0, 2.2, 0)
			embers.SpreadAngle = Vector2.new(85, 85)
			embers.LightEmission = 0.95

			local wisps = Instance.new("ParticleEmitter", att)
			wisps.Texture = "rbxasset://textures/particles/smoke_main.dds"
			wisps.Color = ColorSequence.new(veinCol, Color3.fromRGB(16, 4, 8))
			wisps.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.35 * sc),
				NumberSequenceKeypoint.new(1, 0.95 * sc),
			})
			wisps.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.62),
				NumberSequenceKeypoint.new(1, 1),
			})
			wisps.Lifetime = NumberRange.new(0.6, 1.1)
			wisps.Rate = 7
			wisps.Speed = NumberRange.new(0.6, 1.8)
			wisps.Acceleration = Vector3.new(0, 1.5, 0)
			wisps.SpreadAngle = Vector2.new(65, 65)

			local light = Instance.new("PointLight", rootGlow)
			light.Name = "KaguneGlow"
			light.Color = tipCol
			light.Range = 10 * sc
			light.Brightness = 1.8
			light.Shadows = false
		end

		-- Схемы раскладки 4 (классика) или 6 (ярость) щупалец.
		local layout = (count == 6) and {
			{side = -1, yaw = -58, pitch = 52, arch = 1.04, phase = 0.0, scale = 1.06},
			{side = -1, yaw = -30, pitch = 60, arch = 0.92, phase = 1.3, scale = 0.98},
			{side = -1, yaw = -78, pitch = 42, arch = 1.12, phase = 2.6, scale = 0.88},
			{side =  1, yaw =  58, pitch = 52, arch = 1.04, phase = 0.7, scale = 1.06},
			{side =  1, yaw =  30, pitch = 60, arch = 0.92, phase = 2.0, scale = 0.98},
			{side =  1, yaw =  78, pitch = 42, arch = 1.12, phase = 3.3, scale = 0.88},
		} or {
			{side = -1, yaw = -52, pitch = 52, arch = 1.02, phase = 0.0, scale = 1.05},
			{side = -1, yaw = -28, pitch = 60, arch = 0.90, phase = 1.6, scale = 0.95},
			{side =  1, yaw =  52, pitch = 52, arch = 1.02, phase = 0.8, scale = 1.05},
			{side =  1, yaw =  28, pitch = 60, arch = 0.90, phase = 2.4, scale = 0.95},
		}

		for _, cfg in ipairs(layout) do
			local segs = {}
			local tSc = sc * cfg.scale
			for s = 1, segCount do
				local u = (s - 1) / (segCount - 1)
				local rad = (0.24 * (1 - 0.78 * u) + 0.035 * math.sin(math.pi * u)) * tSc
				local segLen = (0.43 - 0.13 * u) * tSc

				local bodyCol = shellCol:Lerp(veinCol, 0.06 + 0.16 * u)
				local body = makePart(folder, "Part", Vector3.new(segLen * 1.72, rad * 2.04, rad * 2.04), bodyCol, Enum.Material.SmoothPlastic, 0, 0.30)
				body.Name = "KaguneBody"
				body.Shape = Enum.PartType.Cylinder
				body.CFrame = CFrame.new(0, 50000, 0)

				local auraCol = veinCol:Lerp(tipCol, 0.22 + 0.55 * u)
				local aura = makePart(folder, "Part", Vector3.new(segLen * 1.92, rad * 2.80, rad * 2.80), auraCol, Enum.Material.Glass, 0.80 - 0.10 * u, 0.32)
				aura.Name = "KaguneAura"
				aura.Shape = Enum.PartType.Cylinder
				aura.CFrame = CFrame.new(0, 50000, 0)

				local veinColCur = veinCol:Lerp(tipCol, 0.25 + 0.75 * u):Lerp(hotCol, 0.10 + 0.42 * u)
				local vein = makePart(folder, "Part", Vector3.new(segLen * 1.62, rad * 0.44, rad * 0.44), veinColCur, Enum.Material.Neon, 0.02, 0)
				vein.Name = "KaguneVein"
				vein.Shape = Enum.PartType.Cylinder
				vein.CFrame = CFrame.new(0, 50000, 0)

				local spBase, spTip, spBaseLen, spTipLen = nil, nil, 0, 0
				if s % 3 == 0 and s <= 12 then
					local finCol = veinCol:Lerp(tipCol, 0.20 + 0.70 * u):Lerp(hotCol, 0.18 * u)
					spBaseLen = (0.44 - 0.13 * u) * tSc
					spTipLen = (0.38 - 0.12 * u) * tSc
					local baseRad = (0.088 - 0.028 * u) * tSc
					local tipRad = (0.044 - 0.014 * u) * tSc
					spBase = makePart(folder, "Part", Vector3.new(spBaseLen, baseRad * 2, baseRad * 2), finCol, Enum.Material.Neon, 0.03, 0)
					spBase.Name = "KaguneSpine"
					spBase.Shape = Enum.PartType.Cylinder
					spBase.CFrame = CFrame.new(0, 50000, 0)
					spTip = makePart(folder, "Part", Vector3.new(spTipLen, tipRad * 2, tipRad * 2), finCol:Lerp(hotCol, 0.25), Enum.Material.Neon, 0.0, 0)
					spTip.Name = "KaguneSpine"
					spTip.Shape = Enum.PartType.Cylinder
					spTip.CFrame = CFrame.new(0, 50000, 0)
				end

				segs[s] = { body = body, aura = aura, vein = vein, spBase = spBase, spTip = spTip, spBaseLen = spBaseLen, spTipLen = spTipLen, len = segLen, rad = rad, u = u }
			end

			local claws, clawAuras = {}, {}
			for k = 1, #KAGUNE_CLAW_LEN do
				local ln = KAGUNE_CLAW_LEN[k] * tSc
				local rd = KAGUNE_CLAW_RAD[k] * tSc
				local bc = tipCol:Lerp(hotCol, 0.22 + 0.16 * k):Lerp(white, 0.07 * k)
				local body = makePart(folder, "Part", Vector3.new(ln * 1.35, rd * 2, rd * 2), bc, Enum.Material.Neon, 0.0, 0)
				body.Name = "KaguneClaw"
				body.Shape = Enum.PartType.Cylinder
				body.CFrame = CFrame.new(0, 50000, 0)
				local aura = makePart(folder, "Part", Vector3.new(ln * 1.55, rd * 2.55, rd * 2.55), tipCol:Lerp(hotCol, 0.42), Enum.Material.Glass, 0.58, 0.35)
				aura.Name = "KaguneClawAura"
				aura.Shape = Enum.PartType.Cylinder
				aura.CFrame = CFrame.new(0, 50000, 0)
				claws[k] = body
				clawAuras[k] = aura
			end

			local barbs = {}
			for b = 1, 2 do
				local bsegs = {}
				for k = 1, #KAGUNE_BARB_LEN do
					local ln = KAGUNE_BARB_LEN[k] * tSc
					local rd = KAGUNE_BARB_RAD[k] * tSc
					local bc = tipCol:Lerp(hotCol, 0.30 + 0.15 * k)
					local body = makePart(folder, "Part", Vector3.new(ln * 1.42, rd * 2, rd * 2), bc, Enum.Material.Neon, 0.02, 0)
					body.Name = "KaguneClaw"
					body.Shape = Enum.PartType.Cylinder
					body.CFrame = CFrame.new(0, 50000, 0)
					bsegs[k] = body
				end
				barbs[b] = bsegs
			end

			local tipAnchor = nil
			if wantFX then
				local trailPart = Instance.new("Part", folder)
				trailPart.Name = "KaguneTrailAnchor"
				trailPart.Size = Vector3.new(0.05, 0.05, 0.05)
				trailPart.CFrame = CFrame.new(0, 50000, 0)
				trailPart.Anchored = true
				trailPart.CanCollide = false
				trailPart.CanTouch = false
				trailPart.CanQuery = false
				trailPart.Massless = true
				trailPart.CastShadow = false
				trailPart.Transparency = 1
				trailPart.TopSurface = Enum.SurfaceType.Smooth
				trailPart.BottomSurface = Enum.SurfaceType.Smooth
				local ta0 = Instance.new("Attachment", trailPart)
				ta0.Name = "TrailA"
				ta0.Position = Vector3.new(-0.14 * tSc, 0, 0)
				local ta1 = Instance.new("Attachment", trailPart)
				ta1.Name = "TrailB"
				ta1.Position = Vector3.new(0.14 * tSc, 0, 0)
				local trail = Instance.new("Trail", trailPart)
				trail.Name = "KaguneTrail"
				trail.Attachment0 = ta0
				trail.Attachment1 = ta1
				trail.Color = ColorSequence.new(tipCol:Lerp(hotCol, 0.45), veinCol)
				trail.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0.04),
					NumberSequenceKeypoint.new(0.45, 0.42),
					NumberSequenceKeypoint.new(1, 1),
				})
				trail.WidthScale = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1.15),
					NumberSequenceKeypoint.new(1, 0.08),
				})
				trail.Lifetime = 0.42
				trail.MinLength = 0.05
				trail.FaceCamera = true
				trail.LightEmission = 1
				trail.LightInfluence = 0
				trail.Brightness = 1.4
				trail.Texture = ""
				trail.Enabled = true
				tipAnchor = trailPart
			end

			table.insert(data.tentacles, {
				cfg = cfg, segs = segs, claws = claws, clawAuras = clawAuras, barbs = barbs,
				clawLen = KAGUNE_CLAW_LEN, barbLen = KAGUNE_BARB_LEN, tipAnchor = tipAnchor, tSc = tSc,
			})
		end

		kaguneData = data
	end
	local function rebuildAll()
		buildWings()
		buildKagune()
	end
	ClearSight.rebuildWingsKagune = rebuildAll

	local lastChar = player.Character
	local charConn = player.CharacterAdded:Connect(function(ch)
		lastChar = ch
		task.delay(0.25, function()
			if isAlive then rebuildAll() end
		end)
	end)

	local stopTick = ClearSight.tick(function(dt)
		if not isAlive then return end
		local char = player.Character
		if not char then
			if wingData then clearWings() end
			if kaguneData then clearKagune() end
			return
		end
		if char ~= lastChar then
			lastChar = char
			rebuildAll()
		end

		local hrp = char:FindFirstChild("HumanoidRootPart")
		local upperTorso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or hrp
		local lowerTorso = char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso") or hrp
		if not upperTorso or not lowerTorso or not hrp then return end

		local vel = hrp.AssemblyLinearVelocity or hrp.Velocity or Vector3.new(0, 0, 0)
		local horizSpd = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
		local vertSpd = vel.Y
		local tNow = os.clock()

		-- Пересборка при смене стиля/цвета/масштаба в настройках.
		if CFG.WingsHD then
			local sc = math.clamp((tonumber(CFG.WingsHDScale) or 100) / 100, 0.6, 1.6)
			if (not wingData)
				or wingData.sc ~= sc
				or wingData.style ~= (CFG.WingsHDStyle or "Ледяной серафим")
				or wingData.colorKey ~= tostring(CFG.WingsHDColor or "")
				or wingData.fx ~= (CFG.WingsHDTrails ~= false)
			then
				buildWings()
			end
		elseif wingData then
			clearWings()
		end

		if CFG.Kagune then
			local sc = math.clamp((tonumber(CFG.KaguneScale) or 100) / 100, 0.6, 1.6)
			local cnt = (tostring(CFG.KaguneCount or "") == "6 (Ярость)") and 6 or 4
			if (not kaguneData)
				or kaguneData.sc ~= sc
				or kaguneData.count ~= cnt
				or kaguneData.style ~= (CFG.KaguneStyle or "Ринкаку (Классика)")
				or kaguneData.fx ~= (CFG.KaguneFX ~= false)
			then
				buildKagune()
			end
		elseif kaguneData then
			clearKagune()
		end

		-- Анимация детализированных крыльев: объёмные перья, ореол и шлейфы.
		if wingData and wingData.socket and wingData.socket.Parent then
			local sc = wingData.sc
			local runBlend = math.clamp(horizSpd / 18, 0, 1)
			local airBlend = math.clamp(math.abs(vertSpd) / 14, 0, 1)
			local flapSpeed = 2.0 + runBlend * 1.4 + airBlend * 2.2
			local flap = 0.08 + airBlend * 0.30 + runBlend * 0.02
				+ math.sin(tNow * flapSpeed) * (0.14 + runBlend * 0.06 + airBlend * 0.20)
			local sweep = 0.12 + runBlend * 0.34 + airBlend * 0.10
				+ math.sin(tNow * flapSpeed * 0.5 + 0.8) * 0.04
			local torsoCF = upperTorso.CFrame
			local baseCF = torsoCF * CFrame.new(0, 0.30 * sc, 0.52 * sc)
			local basePos = baseCF.Position
			local rightDir = torsoCF.RightVector
			local upDir = torsoCF.UpVector
			local backDir = -torsoCF.LookVector
			local pose = {
				bx = basePos.X, by = basePos.Y, bz = basePos.Z,
				rx = rightDir.X, ry = rightDir.Y, rz = rightDir.Z,
				ux = upDir.X, uy = upDir.Y, uz = upDir.Z,
				kx = backDir.X, ky = backDir.Y, kz = backDir.Z,
				sc = sc,
				fc = math.cos(flap), fs = math.sin(flap),
				wc = math.cos(sweep), ws = math.sin(sweep),
			}

			local gemCF = baseCF * CFrame.new(0, 0.16 * sc, 0.14 * sc)
			wingData.socket.CFrame = gemCF * CFrame.Angles(0, tNow * 0.6, 0)
			if wingData.socketInner and wingData.socketInner.Parent then
				wingData.socketInner.CFrame = gemCF * CFrame.new(0, 0, 0.10 * sc)
			end
			local pulse = 1 + 0.055 * math.sin(tNow * 2.1)
			if wingData.socketAura and wingData.socketAura.Parent then
				wingData.socketAura.CFrame = gemCF
				local s1 = 0.86 * sc * pulse
				wingData.socketAura.Size = Vector3.new(s1, s1, s1)
			end
			if wingData.socketAura2 and wingData.socketAura2.Parent then
				wingData.socketAura2.CFrame = gemCF
				local s2 = 1.45 * sc * (0.94 + 0.08 * math.sin(tNow * 1.4 + 1))
				wingData.socketAura2.Size = Vector3.new(s2, s2, s2)
			end
			if wingData.petals then
				for i, p in ipairs(wingData.petals) do
					if p.Parent then
						local ps = 0.92 + 0.10 * math.sin(tNow * 2.4 + i * 1.5)
						p.CFrame = gemCF * CFrame.Angles(0, 0, tNow * 0.55 + (i - 1) * math.pi * 0.5) * CFrame.new(0, 0.50 * sc, 0)
						p.Size = Vector3.new(0.18 * sc, 0.46 * sc * ps, 0.10 * sc)
					end
				end
			end

			local halo = wingData.halo
			if halo then
				local hcx = basePos.X + upDir.X * (0.62 * sc) - backDir.X * (0.10 * sc)
				local hcy = basePos.Y + upDir.Y * (0.62 * sc) - backDir.Y * (0.10 * sc)
				local hcz = basePos.Z + upDir.Z * (0.62 * sc) - backDir.Z * (0.10 * sc)
				local rad = (1.55 + 0.04 * math.sin(tNow * 1.7)) * sc
				local spin = tNow * 0.42
				local nH = halo.count
				for i = 1, nH do
					local a = spin + (i - 1) / nH * math.pi * 2
					local ox = math.cos(a) * rad
					local oy = math.sin(a) * rad * 0.96
					halo.atts[i].CFrame = CFrame.new(
						hcx + rightDir.X * ox + upDir.X * oy,
						hcy + rightDir.Y * ox + upDir.Y * oy,
						hcz + rightDir.Z * ox + upDir.Z * oy
					)
				end
				local rad2 = (1.05 + 0.03 * math.sin(tNow * 2.0 + 0.8)) * sc
				local spin2 = -tNow * 0.62
				local nI = halo.innerCount
				for i = 1, nI do
					local a = spin2 + (i - 1) / nI * math.pi * 2
					local ox = math.cos(a) * rad2
					local oy = math.sin(a) * rad2 * 0.96
					halo.inner[i].CFrame = CFrame.new(
						hcx + rightDir.X * ox + upDir.X * oy,
						hcy + rightDir.Y * ox + upDir.Y * oy,
						hcz + rightDir.Z * ox + upDir.Z * oy
					)
				end
				for i = 1, halo.gemCount do
					local a = spin + (i - 1) / halo.gemCount * math.pi * 2
					local gr = rad + 0.04 * sc
					local ox = math.cos(a) * gr
					local oy = math.sin(a) * gr * 0.96
					local gp = halo.gems[i]
					gp.CFrame = CFrame.new(
						hcx + rightDir.X * ox + upDir.X * oy,
						hcy + rightDir.Y * ox + upDir.Y * oy,
						hcz + rightDir.Z * ox + upDir.Z * oy
					)
					local gsz = ((i % 2 == 0) and 0.22 or 0.28) * sc * (1 + 0.12 * math.sin(tNow * 3.0 + i * 1.1))
					gp.Size = Vector3.new(gsz, gsz, gsz)
				end
				for i = 1, halo.rayCount do
					local a = spin + (i - 1) / halo.rayCount * math.pi * 2 + math.pi * 0.125
					local ca, sa = math.cos(a), math.sin(a)
					local r0 = rad + (0.16 + 0.03 * math.sin(tNow * 2.6 + i)) * sc
					local r1 = rad + (0.46 + 0.10 * math.sin(tNow * 2.2 + i * 0.9)) * sc
					local r0x, r0y = ca * r0, sa * r0 * 0.96
					local r1x, r1y = ca * r1, sa * r1 * 0.96
					halo.rayIn[i].CFrame = CFrame.new(
						hcx + rightDir.X * r0x + upDir.X * r0y,
						hcy + rightDir.Y * r0x + upDir.Y * r0y,
						hcz + rightDir.Z * r0x + upDir.Z * r0y
					)
					halo.rayOut[i].CFrame = CFrame.new(
						hcx + rightDir.X * r1x + upDir.X * r1y,
						hcy + rightDir.Y * r1x + upDir.Y * r1y,
						hcz + rightDir.Z * r1x + upDir.Z * r1y
					)
				end
			end

			local ctrl = {}
			local spread = 1 + 0.035 * math.sin(tNow * flapSpeed - 0.7) + airBlend * 0.06
			for i = 1, #WING_ARM_PTS do
				local p = WING_ARM_PTS[i]
				local ri = (i - 1) / (#WING_ARM_PTS - 1)
				local wv = math.sin(tNow * flapSpeed - i * 0.52) * (0.025 + 0.15 * ri)
					* (0.55 + airBlend * 0.9 + runBlend * 0.25)
				local lift = airBlend * 0.10 * ri
				local dz = math.cos(tNow * flapSpeed * 0.9 - i * 0.45) * 0.04 * ri
				ctrl[i] = { p[1] * spread, p[2] + wv + lift, p[3] + dz }
			end

			for _, sd in ipairs(wingData.sides) do
				local side = sd.side
				local nrm = wingVec(pose, side, 0, 0, 1)
				for i = 1, #sd.armAtts do
					local a = ctrl[i]
					sd.armAtts[i].CFrame = wingPoint(pose, side, a[1], a[2], a[3])
					if sd.orbs[i] then
						sd.orbs[i].CFrame = sd.armAtts[i].CFrame + nrm * (0.10 * sc)
					end
				end

				for _, mn in ipairs(sd.mantle) do
					local ms = mn.spec
					local rx, ry, rz = armSample(ctrl, ms.t)
					local tx, ty, tz = armSample(ctrl, math.min(1, ms.t + 0.06))
					local bx, by, bz = armSample(ctrl, math.max(0, ms.t - 0.06))
					local mdir = wingVec(pose, side, tx - bx, ty - by, tz - bz)
					local mpos = wingPoint(pose, side, rx + ms.ox, ry + ms.oy, rz + ms.z).Position
					mn.part.CFrame = CFrame.lookAt(mpos, mpos + mdir, nrm)
				end

				for _, fe in ipairs(sd.feathers) do
					local rx, ry, rz = armSample(ctrl, fe.t)
					local spec = fe.spec
					local ang = fe.ang * (1 + 0.035 * math.sin(tNow * flapSpeed - 0.55) + airBlend * 0.055)
					local dirX, dirY = math.sin(ang), -math.cos(ang)
					local perpX, perpY = math.cos(ang), math.sin(ang)
					local nJ = spec.segs + 1
					local bowK = (fe.tier == 1 and 0.135) or ((fe.tier == 2 and 0.115) or ((fe.tier == 3 and 0.10) or 0.08))
					local tipCurl = (fe.tier == 1 and 0.085) or ((fe.tier == 2 and 0.065) or ((fe.tier == 3 and 0.06) or 0.04))
					local rippleAmp = 0.035 + airBlend * 0.075 + runBlend * 0.025
					for j = 1, nJ do
						local u = (j - 1) / spec.segs
						local u2 = u * u
						local bow = math.sin(math.pi * u * 0.92) * bowK * spec.len + u2 * tipCurl * spec.len
						local ripple = math.sin(tNow * flapSpeed - fe.phase - u * 2.3) * rippleAmp * u * spec.len * 0.40
						local out = bow + ripple
						local x = rx + dirX * spec.len * u + perpX * out
						local y = ry + dirY * spec.len * u + perpY * out
						local z = rz + spec.z + math.sin(math.pi * u) * (0.04 + fe.tier * 0.012)
							+ math.cos(tNow * flapSpeed * 0.8 - fe.phase - u * 1.7) * 0.035 * u
						local wp = wingPoint(pose, side, x, y, z).Position
						fe.wx[j] = wp.X
						fe.wy[j] = wp.Y
						fe.wz[j] = wp.Z
					end
					if fe.anchor then
						fe.tip = CFrame.new(fe.wx[nJ], fe.wy[nJ], fe.wz[nJ])
					end
					local nSeg = #fe.vanes
					for k = 1, nSeg do
						local x0, y0, z0 = fe.wx[k], fe.wy[k], fe.wz[k]
						local x1, y1, z1 = fe.wx[k + 1], fe.wy[k + 1], fe.wz[k + 1]
						local mid = Vector3.new((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
						local tx, ty, tz = x1 - x0, y1 - y0, z1 - z0
						local tl = math.sqrt(tx * tx + ty * ty + tz * tz)
						if tl < 0.0001 then tl = 1 end
						local tan = Vector3.new(tx / tl, ty / tl, tz / tl)
						local cf = CFrame.lookAt(mid, mid + tan, nrm)
						fe.vanes[k].CFrame = cf
						if fe.cores[k] then
							fe.cores[k].CFrame = cf + nrm * fe.coreOffs[k]
						end
						if fe.shells[k] then
							fe.shells[k].CFrame = cf - nrm * (fe.widths[k] * 0.04)
						end
					end
				end

				for _, wp in ipairs(sd.wisps) do
					local rx, ry, rz = armSample(ctrl, wp.spec.rootT)
					local offs = wp.spec.offsets
					local nW = #offs
					for j = 1, nW do
						local off = offs[j]
						local k = (j - 1) / (nW - 1)
						local wave = math.sin(tNow * flapSpeed * 0.85 - wp.phase - j * 0.95)
							* (0.10 + airBlend * 0.18 + runBlend * 0.06) * k
						local wave2 = math.cos(tNow * flapSpeed * 0.6 - wp.phase * 1.3 - j * 0.8) * 0.08 * k
						local x = rx + off[1] + wave * 0.35 + wave2 * 0.2
						local y = ry + off[2] + wave + airBlend * 0.10 * k
						local z = rz + off[3] + wave2
						wp.atts[j].CFrame = wingPoint(pose, side, x, y, z)
					end
				end

				if sd.trailPart and sd.trailFeather and sd.trailFeather.tip and sd.trailPart.Parent then
					local tip = sd.trailFeather.tip.Position
					sd.trailPart.CFrame = CFrame.lookAt(tip, tip + backDir)
				end

				if sd.fxAtt then
					local ex, ey, ez = armSample(ctrl, 0.46)
					sd.fxAtt.CFrame = wingPoint(pose, side, ex, ey - 0.12, ez + 0.16)
				end
				if sd.lightAtt then
					local lx, ly, lz = armSample(ctrl, 0.60)
					sd.lightAtt.CFrame = wingPoint(pose, side, lx, ly + 0.14, lz + 0.20)
				end
			end
		end

		-- Анимация Кагуне Кена Канеки: цилиндрические щупальца, плавниковые шипы и когти-крючья.
		if kaguneData and kaguneData.root and kaguneData.root.Parent then
			local sc = kaguneData.sc
			local runBlend = math.clamp(horizSpd / 18, 0, 1)
			local airBlend = math.clamp(math.abs(vertSpd) / 14, 0, 1)
			local rootCF = lowerTorso.CFrame * CFrame.new(0, 0.05 * sc, 0.58 * sc)
			kaguneData.root.CFrame = rootCF * KAGUNE_CYL_Z
			local pulse = 1 + 0.05 * math.sin(tNow * 3.1)
			kaguneData.rootGlow.CFrame = rootCF * CFrame.new(0, 0.39 * sc, 0.02 * sc) * KAGUNE_CYL_Z
			kaguneData.rootGlow.Size = Vector3.new(0.52 * sc * pulse, 0.22 * sc * pulse, 0.46 * sc * pulse)
			if kaguneData.rootAura and kaguneData.rootAura.Parent then
				kaguneData.rootAura.CFrame = rootCF * KAGUNE_CYL_Z
				local as = 0.97 + 0.05 * math.sin(tNow * 2.2 + 0.5)
				kaguneData.rootAura.Size = Vector3.new(0.80 * sc * as, 1.36 * sc * as, 1.44 * sc * as)
			end
			for _, sp in ipairs(kaguneData.rootSpurs) do
				local spCF = rootCF * CFrame.Angles(0, 0, sp.ang) * CFrame.new(0, 0.44 * sc, 0.04 * sc)
				sp.base.CFrame = spCF * CFrame.new(0, sp.baseLen * 0.5, 0) * KAGUNE_CYL_Y
				local tipBase = spCF * CFrame.new(0, sp.baseLen * 0.84, 0) * CFrame.Angles(0, 0, -0.26)
				sp.tip.CFrame = tipBase * CFrame.new(0, sp.tipLen * 0.5, 0) * KAGUNE_CYL_Y
			end
			local gemSpin = tNow * 0.4
			for _, gm in ipairs(kaguneData.rootGems) do
				local gpul = 0.88 + 0.22 * math.sin(tNow * 3.6 + gm.ang * 2.0)
				gm.part.CFrame = rootCF * CFrame.Angles(0, 0, gm.ang + gemSpin) * CFrame.new(0, 0.56 * sc, 0.26 * sc) * KAGUNE_CYL_Y
				gm.part.Size = Vector3.new(gm.len * (0.92 + 0.18 * gpul), gm.dia * gpul, gm.dia * gpul)
			end

			local speed = 2.6 + runBlend * 2.1 + airBlend * 1.3
			for _, tn in ipairs(kaguneData.tentacles) do
				local cfg = tn.cfg
				local s = cfg.side
				local baseYaw = math.rad(cfg.yaw) * (1 - runBlend * 0.20 + airBlend * 0.14)
				local basePitch = math.rad(cfg.pitch) + airBlend * 0.12 - runBlend * 0.20
				local curCF = rootCF
					* CFrame.new(s * 0.26 * sc, 0.06 * sc, 0.08 * sc)
					* CFrame.Angles(basePitch, baseYaw, 0)

				local segCount = #tn.segs
				for i = 1, segCount do
					local sg = tn.segs[i]
					local u = sg.u
					local w1 = math.sin(tNow * speed - i * 0.44 + cfg.phase)
					local w2 = math.cos(tNow * (speed * 0.67) - i * 0.34 + cfg.phase * 1.3)
					local amp = (0.036 + u * 0.105) * (1 + runBlend * 0.38 + airBlend * 0.24)
					-- Плавная дуга Ринкаку: раскрывается назад-вниз и упруго загибается вверх.
					local bendPitch = (-0.060 - 0.170 * u) * cfg.arch + w1 * amp
					local bendYaw = s * (0.060 - 0.120 * u) * (1 + runBlend * 0.22) + w2 * amp * 0.70
					local bendRoll = s * w2 * amp * 0.20
					curCF = curCF * CFrame.Angles(bendPitch, bendYaw, bendRoll)
					local mid = curCF * CFrame.new(0, 0, sg.len * 0.5)
					sg.body.CFrame = mid * KAGUNE_CYL_Z
					sg.aura.CFrame = mid * KAGUNE_CYL_Z
					sg.vein.CFrame = mid * CFrame.new(0, sg.rad * 0.86, 0) * KAGUNE_CYL_Z
					if sg.spBase then
						local spCF = mid * CFrame.Angles(0.96 - 0.24 * u, 0, 0) * CFrame.new(0, sg.rad * 0.70, 0)
						sg.spBase.CFrame = spCF * CFrame.new(0, sg.spBaseLen * 0.5, 0) * KAGUNE_CYL_Y
						local tipBase = spCF * CFrame.new(0, sg.spBaseLen * 0.82, 0) * CFrame.Angles(-0.24, 0, 0)
						sg.spTip.CFrame = tipBase * CFrame.new(0, sg.spTipLen * 0.5, 0) * KAGUNE_CYL_Y
					end
					curCF = curCF * CFrame.new(0, 0, sg.len)
				end

				-- Три изогнутых когтя-крючья: основной с аурой и два боковых шипа.
				local clawCF = curCF * CFrame.Angles(math.rad(-12), s * math.rad(-5), s * math.rad(7))
				local tipCF = curCF
				for k = 1, #tn.claws do
					clawCF = clawCF * CFrame.Angles(KAGUNE_CLAW_BEND[k], -s * 0.055, 0)
					local ln = tn.clawLen[k] * tn.tSc
					local cmid = clawCF * CFrame.new(0, 0, ln * 0.5)
					tn.claws[k].CFrame = cmid * KAGUNE_CYL_Z
					tn.clawAuras[k].CFrame = cmid * KAGUNE_CYL_Z
					tipCF = clawCF * CFrame.new(0, 0, ln)
					clawCF = clawCF * CFrame.new(0, 0, ln * 0.86)
				end
				for bj = 1, #tn.barbs do
					local dir = (bj == 1) and -1 or 1
					local barbCF = curCF * CFrame.Angles(math.rad(-6), s * dir * math.rad(30), dir * math.rad(16))
					local bsegs = tn.barbs[bj]
					for k = 1, #bsegs do
						barbCF = barbCF * CFrame.Angles(KAGUNE_BARB_BEND[k], -s * dir * 0.06, 0)
						local ln = tn.barbLen[k] * tn.tSc
						local bmid = barbCF * CFrame.new(0, 0, ln * 0.5)
						bsegs[k].CFrame = bmid * KAGUNE_CYL_Z
						barbCF = barbCF * CFrame.new(0, 0, ln * 0.86)
					end
				end
				if tn.tipAnchor then
					tn.tipAnchor.CFrame = tipCF
				end
			end
		end
	end)

	_G.ClearSightPart16Unload = function()
		if stopTick then stopTick(); stopTick = nil end
		if charConn then pcall(function() charConn:Disconnect() end); charConn = nil end
		clearWings()
		clearKagune()
		if fxRoot and fxRoot.Parent then fxRoot:Destroy() end
		ClearSight.rebuildWingsKagune = nil
	end

	rebuildAll()
end
ClearSightPart16WingsKagune()



-- ==========================================
-- 12. ДОПОЛНИТЕЛЬНЫЕ ВИЗУАЛЫ ПЕРСОНАЖА
-- Оружие за спиной, веер клинков, глаза, маска и рунические браслеты.
-- ==========================================
local function ClearSightPart12Integrations()
	CFG.BladeFanCount = math.clamp(tonumber(CFG.BladeFanCount) or 5, 4, 6)

	local fx = Instance.new("Folder", vFolder)
	fx.Name = "ClearSightPart12FX"
	local weaponFolder = Instance.new("Folder", fx)
	weaponFolder.Name = "BackWeapon"
	local fanFolder = Instance.new("Folder", fx)
	fanFolder.Name = "BladeFan"
	local eyesFolder = Instance.new("Folder", fx)
	eyesFolder.Name = "GlowEyes"
	local maskFolder = Instance.new("Folder", fx)
	maskFolder.Name = "FaceMask"
	local braceletFolder = Instance.new("Folder", fx)
	braceletFolder.Name = "RuneBracelets"

	local DARK = Color3.fromRGB(24, 26, 34)
	local weaponParts, weaponTorso = {}, nil
	local fanParts = {}
	local fanCF = nil
	local eyeParts = {}
	local eyeHead = nil
	local maskNeon = {}
	local maskHead = nil
	local braceletParts = {}
	local moveFolder = Instance.new("Folder", fx)
	moveFolder.Name = "MoveFX"
	local stepRay = RaycastParams.new()
	stepRay.FilterType = Enum.RaycastFilterType.Exclude
	local landRay = RaycastParams.new()
	landRay.FilterType = Enum.RaycastFilterType.Exclude
	local stepAccum, stepLastPos, stepSide = 0, nil, 1
	local wasGrounded, peakY = true, 0
	local lastWeaponKind, lastMaskType = nil, nil

	local function makeFxPart(folder, size, color, trans, mat, shape)
		local p = Instance.new("Part", folder)
		if shape then p.Shape = shape end
		p.Size = size
		p.Material = mat or Enum.Material.Neon
		p.Color = color
		p.Transparency = trans or 0
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless, p.CastShadow = true, false
		return p
	end

	local function weldToBase(p, base, c0)
		local w = Instance.new("Weld", p)
		w.Part0, w.Part1 = base, p
		w.C0 = c0
		return w
	end

	-- 1. Катана / два клинка / кибер-меч за спиной.
	local function addWeapon(base, c0, size, mat, color, phase, paint)
		local p = makeFxPart(weaponFolder, size, color or DARK, 0, mat)
		weldToBase(p, base, c0)
		if paint then table.insert(weaponParts, {p = p, phase = phase or 0}) end
		return p
	end

	local function rebuildWeapon()
		weaponFolder:ClearAllChildren()
		table.clear(weaponParts)
		weaponTorso = nil
		lastWeaponKind = CFG.Wings and CFG.BackWeaponType or "Нет"
		if not CFG.Wings or CFG.BackWeaponType == "Нет" or CFG.BackWeaponType == "Веер клинков" or not isAlive then return end
		local char = player.Character
		local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
		if not torso then return end
		weaponTorso = torso
		local kind = CFG.BackWeaponType or "Катана"
		if kind == "Два клинка" then
			for _, side in ipairs({-1, 1}) do
				local root = CFrame.new(side * 0.28, 0.1, 0.76)
					* CFrame.Angles(math.rad(8), 0, side * math.rad(38))
				addWeapon(torso, root * CFrame.new(0, -0.62, 0), Vector3.new(0.15, 0.72, 0.15), Enum.Material.SmoothPlastic, DARK)
				addWeapon(torso, root * CFrame.new(0, -0.22, 0), Vector3.new(0.32, 0.06, 0.32), Enum.Material.SmoothPlastic, DARK)
				addWeapon(torso, root * CFrame.new(0, 1.25, 0), Vector3.new(0.1, 2.7, 0.05), Enum.Material.Neon, nil, side * 0.08, true)
			end
		elseif kind == "Кибер-меч" then
			local root = CFrame.new(-0.15, 0.15, 0.78)
				* CFrame.Angles(math.rad(14), math.rad(6), math.rad(-18))
			addWeapon(torso, root * CFrame.new(0, -0.72, 0), Vector3.new(0.18, 0.7, 0.18), Enum.Material.Metal, DARK)
			addWeapon(torso, root * CFrame.new(0, -0.3, 0), Vector3.new(0.6, 0.1, 0.22), Enum.Material.SmoothPlastic, DARK)
			addWeapon(torso, root * CFrame.new(0, 1.35, 0), Vector3.new(0.46, 3.2, 0.12), Enum.Material.Metal, DARK)
			addWeapon(torso, root * CFrame.new(0, 1.35, -0.06), Vector3.new(0.18, 3.0, 0.08), Enum.Material.Neon, nil, 0, true)
		else
			local root = CFrame.new(-0.38, -0.1, 0.72)
				* CFrame.Angles(math.rad(12), math.rad(10), math.rad(-36))
			addWeapon(torso, root * CFrame.new(0, -0.66, 0), Vector3.new(0.16, 0.72, 0.16), Enum.Material.SmoothPlastic, DARK)
			addWeapon(torso, root * CFrame.new(0, -0.26, 0), Vector3.new(0.34, 0.07, 0.34), Enum.Material.SmoothPlastic, DARK)
			addWeapon(torso, root * CFrame.new(0, 1.28, 0), Vector3.new(0.12, 2.9, 0.05), Enum.Material.Metal, DARK)
			addWeapon(torso, root * CFrame.new(0.07, 1.28, -0.02), Vector3.new(0.035, 2.86, 0.055), Enum.Material.Neon, nil, 0, true)
		end
	end

	-- 2. Веер парящих клинков: 6 заготовок, лишние скрываются.
	local FAN_MAX = 6
	for i = 1, FAN_MAX do
		local base = makeFxPart(fanFolder, Vector3.new(0.09, 1.1, 0.16), MAIN_COLOR, 1)
		base.Anchored = true
		local tip = Instance.new("WedgePart", fanFolder)
		tip.Size = Vector3.new(0.09, 0.34, 0.16)
		tip.Material = Enum.Material.Neon
		tip.Color = MAIN_COLOR
		tip.Transparency = 1
		tip.Anchored = true
		tip.CanCollide, tip.CanQuery, tip.CanTouch = false, false, false
		tip.CastShadow = false
		tip.Massless = true
		fanParts[i] = {base = base, tip = tip}
	end

	-- 3. Светящиеся глаза со шлейфом.
	local function rebuildEyes()
		eyesFolder:ClearAllChildren()
		table.clear(eyeParts)
		eyeHead = nil
		if not (CFG.Headgear and CFG.GlowEyes) or not isAlive then return end
		local char = player.Character
		local head = char and char:FindFirstChild("Head")
		if not head then return end
		eyeHead = head
		for _, side in ipairs({-1, 1}) do
			local eye = makeFxPart(eyesFolder, Vector3.new(0.15, 0.12, 0.08), MAIN_COLOR, 0.02)
			weldToBase(eye, head, CFrame.new(side * 0.17, 0.06, -0.55))
			local a0 = Instance.new("Attachment", eye)
			a0.Position = Vector3.new(0, 0.05, 0)
			local a1 = Instance.new("Attachment", eye)
			a1.Position = Vector3.new(0, -0.05, 0)
			local tr = Instance.new("Trail", eye)
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 0.25
			tr.MinLength = 0
			tr.LightEmission = 1
			tr.FaceCamera = true
			tr.Color = ColorSequence.new(MAIN_COLOR)
			tr.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 1),
			})
			tr.WidthScale = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0),
			})
			table.insert(eyeParts, {p = eye, trail = tr, phase = side * 0.06})
		end
	end

	-- 4. Кибер-маска или маска Они.
	local function addMask(base, c0, size, mat, color, paint)
		local p = makeFxPart(maskFolder, size, color or DARK, 0, mat)
		weldToBase(p, base, c0)
		if paint then table.insert(maskNeon, p) end
		return p
	end

	local function addFang(base, c0, side)
		local p = Instance.new("WedgePart", maskFolder)
		p.Size = Vector3.new(0.1, 0.26, 0.1)
		p.Material = Enum.Material.Neon
		p.Color = MAIN_COLOR
		p.Transparency = 0
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.Massless, p.CastShadow = true, false
		weldToBase(p, base, c0)
		table.insert(maskNeon, p)
		return p
	end

	local function rebuildMask()
		maskFolder:ClearAllChildren()
		table.clear(maskNeon)
		maskHead = nil
		lastMaskType = CFG.Headgear and CFG.FaceMaskType or "Нет"
		if not (CFG.Headgear and CFG.FaceMaskType ~= nil and CFG.FaceMaskType ~= "Нет") or not isAlive then return end
		local char = player.Character
		local head = char and char:FindFirstChild("Head")
		if not head then return end
		maskHead = head
		if CFG.FaceMaskType == "Они" then
			addMask(head, CFrame.new(0, -0.02, -0.5) * CFrame.Angles(math.rad(-4), 0, 0),
				Vector3.new(0.86, 0.56, 0.18), Enum.Material.SmoothPlastic, Color3.fromRGB(28, 20, 26))
			addMask(head, CFrame.new(-0.2, 0.1, -0.6) * CFrame.Angles(0, 0, math.rad(-8)),
				Vector3.new(0.3, 0.06, 0.04), Enum.Material.Neon, nil, true)
			addMask(head, CFrame.new(0.2, 0.1, -0.6) * CFrame.Angles(0, 0, math.rad(8)),
				Vector3.new(0.3, 0.06, 0.04), Enum.Material.Neon, nil, true)
			for _, side in ipairs({-1, 1}) do
				addFang(head, CFrame.new(side * 0.2, -0.3, -0.58) * CFrame.Angles(math.rad(180), 0, 0), side)
				addMask(head, CFrame.new(side * 0.3, 0.5, -0.4) * CFrame.Angles(0, 0, side * math.rad(-22)),
					Vector3.new(0.08, 0.4, 0.08), Enum.Material.SmoothPlastic, DARK)
			end
		else
			addMask(head, CFrame.new(0, -0.12, -0.5), Vector3.new(0.92, 0.44, 0.2),
				Enum.Material.SmoothPlastic, Color3.fromRGB(18, 22, 30))
			addMask(head, CFrame.new(0, 0.12, -0.52), Vector3.new(0.96, 0.05, 0.22), Enum.Material.Neon, nil, true)
			addMask(head, CFrame.new(0, -0.2, -0.52), Vector3.new(0.8, 0.04, 0.22), Enum.Material.Neon, nil, true)
			addMask(head, CFrame.new(0, 0, -0.56), Vector3.new(0.05, 0.4, 0.06), Enum.Material.Neon, nil, true)
			for _, side in ipairs({-1, 1}) do
				addMask(head, CFrame.new(side * 0.38, -0.02, -0.52) * CFrame.Angles(0, 0, side * math.rad(24)),
					Vector3.new(0.05, 0.3, 0.06), Enum.Material.Neon, nil, true)
			end
		end
	end

	-- 5. Рунические браслеты: 8 групп по 5 сегментов под R15 и R6.
	local BRACELET_LIMBS = {
		"LeftHand", "RightHand", "LeftFoot", "RightFoot",
		"Left Arm", "Right Arm", "Left Leg", "Right Leg",
	}
	for limbIdx = 1, #BRACELET_LIMBS do
		local group = {}
		for seg = 1, 5 do
			local p = makeFxPart(braceletFolder, Vector3.new(0.05, 0.07, 0.24), MAIN_COLOR, 1)
			p.Anchored = true
			group[seg] = p
		end
		braceletParts[limbIdx] = group
	end

	-- 6. Следы-трещины / ледяные следы: временные детали в moveFolder.
	local function spawnStepPrint(origin, phase)
		local hit = workspace:Raycast(origin + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), stepRay)
		if not hit then return end
		local pos = hit.Position + Vector3.new(0, 0.06, 0)
		local col = getVisualColor(phase, "StepPrintColor")
		local holder = Instance.new("Folder", moveFolder)
		if CFG.GroundFxType == "Лёд" then
			local disk = Instance.new("Part", holder)
			disk.Anchored = true
			disk.CanCollide, disk.CanQuery, disk.CanTouch = false, false, false
			disk.CastShadow = false
			disk.Material = Enum.Material.Glass
			disk.Size = Vector3.new(0.95, 0.04, 1.35)
			disk.CFrame = CFrame.new(pos) * CFrame.Angles(0, math.rad(math.random(0, 359)), 0)
			disk.Color = col:Lerp(Color3.fromRGB(220, 245, 255), 0.45)
			disk.Transparency = 0.25
			TweenService:Create(disk, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
			}):Play()
			for _ = 1, math.random(2, 3) do
				local cry = Instance.new("WedgePart", holder)
				cry.Anchored = true
				cry.CanCollide, cry.CanQuery, cry.CanTouch = false, false, false
				cry.CastShadow = false
				cry.Material = Enum.Material.Neon
				cry.Size = Vector3.new(0.14, 0.34, 0.14)
				local off = Vector3.new((math.random() - 0.5) * 0.6, 0.16, (math.random() - 0.5) * 0.8)
				cry.CFrame = CFrame.new(pos + off)
					* CFrame.Angles(math.rad(math.random(-25, 25)), math.rad(math.random(0, 359)), math.rad(math.random(-25, 25)))
				cry.Color = col
				cry.Transparency = 0.15
				TweenService:Create(cry, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = cry.CFrame * CFrame.new(0, 0.85, 0),
					Size = Vector3.new(0.03, 0.05, 0.03),
					Transparency = 1,
				}):Play()
			end
		else
			local col2 = getVisualColor(phase + 0.3, "StepPrintColor")
			for i = 1, math.random(3, 4) do
				local ray = Instance.new("Part", holder)
				ray.Anchored = true
				ray.CanCollide, ray.CanQuery, ray.CanTouch = false, false, false
				ray.CastShadow = false
				ray.Material = Enum.Material.Neon
				local ang = (i - 1) / 4 * math.pi * 2 + math.rad(math.random(-28, 28))
				local len = 0.55 + math.random() * 0.7
				ray.Size = Vector3.new(0.07, 0.03, len)
				ray.CFrame = CFrame.new(pos) * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, len * 0.5 + 0.12)
				ray.Color = (i % 2 == 0) and col2 or col
				ray.Transparency = 0.15
				TweenService:Create(ray, TweenInfo.new(1.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1,
				}):Play()
			end
		end
		Debris:AddItem(holder, 1.45)
	end

	-- 7. Ударная волна приземления: двойное кольцо и дуга осколков.
	local function spawnLandImpact(pos, fall)
		landRay.FilterDescendantsInstances = {player.Character, vFolder}
		local hit = workspace:Raycast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -9, 0), landRay)
		local center = (hit and hit.Position or (pos - Vector3.new(0, 3, 0))) + Vector3.new(0, 0.08, 0)
		local radius = math.clamp(7 + (fall - 2.5) * 0.6, 7, 26)
		local col = getVisualColor(0, "LandImpactColor")
		local col2 = getVisualColor(0.35, "LandImpactColor")
		local holder = Instance.new("Folder", moveFolder)
		for ring = 1, 2 do
			local targetR = (ring == 1) and radius or radius * 0.72
			local n = 22
			local edge = 2 * targetR * math.sin(math.pi / n) * 1.15
			for i = 1, n do
				local seg = Instance.new("Part", holder)
				seg.Anchored = true
				seg.CanCollide, seg.CanQuery, seg.CanTouch = false, false, false
				seg.CastShadow = false
				seg.Material = Enum.Material.Neon
				seg.Size = Vector3.new(0.16, 0.05, edge)
				seg.Color = (ring == 1) and col or col2
				seg.Transparency = 0.05
				local ang = (i - 1) / n * math.pi * 2
				seg.CFrame = CFrame.new(center) * CFrame.Angles(0, ang, 0) * CFrame.new(targetR * 0.2, 0, 0)
				TweenService:Create(seg, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = CFrame.new(center) * CFrame.Angles(0, ang, 0) * CFrame.new(targetR, 0, 0),
					Transparency = 1,
				}):Play()
			end
		end
		for i = 1, 8 do
			local shard = Instance.new("WedgePart", holder)
			shard.Anchored = true
			shard.CanCollide, shard.CanQuery, shard.CanTouch = false, false, false
			shard.CastShadow = false
			shard.Material = Enum.Material.Neon
			local size = 0.22 + math.random() * 0.14
			shard.Size = Vector3.new(size, size * 1.6, size)
			local ang = (i - 1) / 8 * math.pi * 2 + math.rad(math.random(-12, 12))
			local dir = Vector3.new(math.cos(ang), 0, math.sin(ang))
			shard.CFrame = CFrame.new(center + dir * 0.6)
				* CFrame.Angles(math.rad(math.random(-40, 40)), ang, math.rad(math.random(-40, 40)))
			shard.Color = (i % 2 == 0) and col2 or col
			shard.Transparency = 0.08
			local target = center + dir * (radius * 0.55) + Vector3.new(0, 0.8 + math.random() * 1.2, 0)
			TweenService:Create(shard, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(target) * CFrame.Angles(ang, ang * 2, ang),
				Transparency = 1,
			}):Play()
		end
		Debris:AddItem(holder, 0.7)
	end

	ClearSight.tick(function(dt)
		local now = os.clock()
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local head = char and char:FindFirstChild("Head")
		local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))

		-- Оружие: пересборка при респавне и смене типа, живой цвет.
		local wantWeapon = CFG.Wings and CFG.BackWeaponType ~= nil
			and CFG.BackWeaponType ~= "Нет" and CFG.BackWeaponType ~= "Веер клинков"
		local wantKind = CFG.Wings and CFG.BackWeaponType or "Нет"
		if wantKind ~= lastWeaponKind then
			lastWeaponKind = wantKind
			rebuildWeapon()
		end
		if wantWeapon and isAlive and torso then
			if torso ~= weaponTorso then rebuildWeapon() end
			for _, e in ipairs(weaponParts) do
				if e.p.Parent then e.p.Color = getVisualColor(e.phase, "BackWeaponColor") end
			end
		elseif #weaponParts > 0 then
			weaponFolder:ClearAllChildren()
			table.clear(weaponParts)
			weaponTorso = nil
		end

		-- Глаза: приварены к голове, цвет и шлейф обновляются каждый кадр.
		if CFG.Headgear and CFG.GlowEyes and isAlive and head then
			if head ~= eyeHead then rebuildEyes() end
			for _, e in ipairs(eyeParts) do
				local col = getVisualColor(e.phase, "GlowEyesColor")
				e.p.Color = col
				e.p.Transparency = 0.02
				e.trail.Color = ColorSequence.new(col)
			end
		elseif #eyeParts > 0 then
			eyesFolder:ClearAllChildren()
			table.clear(eyeParts)
			eyeHead = nil
		end

		-- Маска: пересборка при респавне и смене типа, цвет неона.
		local wantMask = CFG.Headgear and CFG.FaceMaskType ~= nil and CFG.FaceMaskType ~= "Нет"
		if wantMask and isAlive and head then
			if head ~= maskHead or lastMaskType ~= CFG.FaceMaskType then
				lastMaskType = CFG.FaceMaskType
				rebuildMask()
			end
			local col = getVisualColor(0, "FaceMaskColor")
			for _, p in ipairs(maskNeon) do
				if p.Parent then p.Color = col end
			end
		elseif #maskNeon > 0 then
			maskFolder:ClearAllChildren()
			table.clear(maskNeon)
			maskHead = nil
		end

		-- Веер клинков: волна левитации, следование за корпусом, наклон на бегу.
		if CFG.Wings and CFG.BackWeaponType == "Веер клинков" and isAlive and hrp then
			local target = hrp.CFrame * CFrame.new(0, 0.9, 0.9)
			if not fanCF or (target.Position - fanCF.Position).Magnitude > 40 then
				fanCF = target
			else
				fanCF = fanCF:Lerp(target, math.clamp(dt * 6, 0, 1))
			end
			local count = math.clamp(math.floor(tonumber(CFG.BladeFanCount) or 5), 4, 6)
			local lean = hum and math.min(hum.MoveDirection.Magnitude, 1) or 0
			for i, e in ipairs(fanParts) do
				if i <= count then
					local ang = math.rad(-52 + (i - 1) * (104 / (count - 1)))
					local wave = math.sin(now * 2.2 + i * 0.8) * 0.12
					local bcf = fanCF
						* CFrame.new(math.sin(ang) * 1.05, 0.15 + math.cos(ang) * 0.5 + wave, 0)
						* CFrame.Angles(math.rad(lean * 26), 0, -ang)
					e.base.CFrame = bcf * CFrame.new(0, 0.52, 0)
					e.tip.CFrame = bcf * CFrame.new(0, 1.24, 0) * CFrame.Angles(math.rad(180), 0, 0)
					local col = getVisualColor(i * 0.07, "BackWeaponColor")
					e.base.Color = col
					e.tip.Color = col
					e.base.Transparency = 0.04
					e.tip.Transparency = 0.04
				else
					e.base.Transparency = 1
					e.tip.Transparency = 1
				end
			end
		else
			for _, e in ipairs(fanParts) do
				e.base.Transparency = 1
				e.tip.Transparency = 1
			end
			fanCF = nil
		end

		-- Браслеты: сегменты вращаются вокруг оси запястий и щиколоток.
		if CFG.LimbFlow and (CFG.LimbFlowType == "Браслеты" or CFG.LimbFlowType == "Оба") and isAlive and char then
			for limbIdx = 1, #BRACELET_LIMBS do
				local limb = char:FindFirstChild(BRACELET_LIMBS[limbIdx])
				local group = braceletParts[limbIdx]
				if limb and limb:IsA("BasePart") and group then
					local radius = math.max(limb.Size.X, limb.Size.Z) * 0.5 + 0.06
					local offY = -limb.Size.Y * 0.28
					for seg, p in ipairs(group) do
						local ang = now * (0.9 + limbIdx * 0.08) + seg * (math.pi * 2 / #group)
						p.CFrame = limb.CFrame
							* CFrame.new(math.cos(ang) * radius, offY, math.sin(ang) * radius)
							* CFrame.Angles(0, -ang, 0)
						p.Color = getVisualColor(limbIdx * 0.04 + seg * 0.06, "BraceletsColor")
						p.Transparency = 0.06
					end
				elseif group then
					for _, p in ipairs(group) do p.Transparency = 1 end
				end
			end
		else
			for _, group in ipairs(braceletParts) do
				for _, p in ipairs(group) do p.Transparency = 1 end
			end
		end

		-- Следы: каждые ~2.4 студа по земле, чередуя ноги.
		if CFG.GroundCards and (CFG.GroundFxType == "Трещины" or CFG.GroundFxType == "Лёд") and isAlive and hum and hrp then
			if hum.FloorMaterial ~= Enum.Material.Air then
				local pos = hrp.Position
				if stepLastPos then
					local dx, dz = pos.X - stepLastPos.X, pos.Z - stepLastPos.Z
					local d = math.sqrt(dx * dx + dz * dz)
					if d < 12 then stepAccum = stepAccum + d end
				end
				stepLastPos = pos
				if stepAccum >= 2.4 then
					stepAccum = 0
					stepSide = -stepSide
					stepRay.FilterDescendantsInstances = {char, vFolder}
					local footPos = (hrp.CFrame * CFrame.new(stepSide * 0.32, -1.4, 0.05)).Position
					spawnStepPrint(footPos, stepSide * 0.07)
				end
			else
				stepLastPos = nil
			end
		else
			stepLastPos = nil
			stepAccum = 0
		end

		-- Ударная волна: переход из воздуха на землю после падения > 2.5.
		if CFG.JumpCircle and CFG.LandImpact and isAlive and hum and hrp then
			local grounded = hum.FloorMaterial ~= Enum.Material.Air
			local y = hrp.Position.Y
			if not grounded then
				if not wasGrounded then
					peakY = math.max(peakY, y)
				else
					peakY = y
				end
			else
				local fall = peakY - y
				if not wasGrounded and fall > 2.5 then
					spawnLandImpact(hrp.Position, fall)
				end
				peakY = y
			end
			wasGrounded = grounded
		else
			wasGrounded = true
			if hrp then peakY = hrp.Position.Y end
		end
	end)

	bind(player.CharacterAdded, function()
		task.wait(0.5)
		rebuildWeapon()
		rebuildEyes()
		rebuildMask()
	end)

	_G.ClearSightRebuildP12 = function()
		lastWeaponKind, lastMaskType = nil, nil
		weaponTorso, fanCF = nil, nil
		rebuildWeapon()
		rebuildEyes()
		rebuildMask()
	end

	_G.ClearSightPart12Unload = function()
		if fx.Parent then fx:Destroy() end
		table.clear(weaponParts)
		table.clear(fanParts)
		table.clear(eyeParts)
		table.clear(maskNeon)
		table.clear(braceletParts)
		weaponTorso, eyeHead, maskHead, fanCF = nil, nil, nil, nil
		lastWeaponKind, lastMaskType = nil, nil
		stepLastPos, stepAccum, stepSide = nil, 0, 1
		wasGrounded, peakY = true, 0
		_G.ClearSightRebuildP12 = nil
	end
end
ClearSightPart12Integrations()

-- Глобальная функция чистой выгрузки
-- ==========================================
-- 7. НАСТРОЙКИ ФУНКЦИЙ (ШЕСТЕРЁНКА НА КАРТОЧКЕ)
-- Все значения хранятся в CFG и переживают перезапуск.
-- ==========================================
local function ClearSightSettingsBuild()
	local panel = Instance.new("Frame", UI.contentArea)
	panel.Size = UDim2.fromScale(1, 1)
	themeBg(panel, "bgBottom")
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Active = true
	panel.ZIndex = 20
	corner(panel, 8)
	stroke(panel, THEME.stroke, 0.1, 1)
	UI.settingsPanel = panel

	-- Блокер: клики не проходят сквозь панель на карточки позади.
	local panelBlocker = Instance.new("TextButton", panel)
	panelBlocker.Size = UDim2.fromScale(1, 1)
	panelBlocker.AutoButtonColor = false
	panelBlocker.BackgroundTransparency = 1
	panelBlocker.Text = ""
	panelBlocker.ZIndex = 1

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
			local clamped = math.clamp(value, minValue, maxValue)
			local changed = CFG[field] ~= clamped
			CFG[field] = clamped
			refresh()
			-- Живой предпросмотр: cb сразу, запись на диск — только на отпускании.
			if changed and cb then cb(clamped) end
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
					-- Сначала cb(option): для звуков он переключает пресет,
					-- иначе превью играет старый звук.
					if cb then cb(option) end
					playSound(true)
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
		makeLabel(row, label, 10, 4, -110, 16)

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

		-- Сброс к акценту текущей темы.
		local resetBtn = Instance.new("TextButton", row)
		resetBtn.AnchorPoint = Vector2.new(1, 0)
		resetBtn.Position = UDim2.new(1, -10, 0, 3)
		resetBtn.Size = UDim2.fromOffset(92, 18)
		themeBg(resetBtn, "off")
		resetBtn.BorderSizePixel = 0
		resetBtn.AutoButtonColor = false
		resetBtn.Font = Enum.Font.GothamMedium
		resetBtn.TextSize = 10
		themeText(resetBtn, "sub")
		resetBtn.Text = "Сброс (тема)"
		corner(resetBtn, 4)
		resetBtn.MouseButton1Click:Connect(function()
			CFG[field] = ""
			refresh()
			playSound(true)
			if cb then cb("") end
			saveConfig()
		end)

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
		local fn = _G.ClearSightCardChange and _G.ClearSightCardChange[key]
		if fn then fn(on) end
	end

	local DEFS = {
		Aim = {
			{t = "choice", n = "Клавиша аима", f = "AimKey", opts = {"G", "R", "T", "X", "V", "Z", "H", "Y", "U", "C"}},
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
		WhOn = {
			{t = "text", n = "URL вебхука", f = "WhUrl", max = 300},
			{t = "slider", n = "Интервал отчёта (мин)", f = "WhEvery", min = 1, max = 240, step = 1},
			{t = "action", n = "Отправить отчёт прямо сейчас", b = "Тест", run = function()
				if _G.ClearSightWebhookSend then
					local ok, err = _G.ClearSightWebhookSend("test")
					showToast(ok and "Вебхук: тест отправлен" or ("Вебхук: " .. tostring(err)), ok)
				end
			end},
		},
		Bhop = {
			{t = "toggle", n = "Автоматически прыгать", f = "BhopAutoJump"},
			{t = "slider", n = "Максимальная скорость", f = "BhopMax", min = 20, max = 200, step = 1},
			{t = "slider", n = "Разгон за прыжок", f = "BhopBoost", min = 0.5, max = 20, step = 0.5},
		},
		FpvDrone = {
			{t = "slider", n = "Скорость дрона", f = "DroneSpeed", min = 30, max = 180, step = 5},
			{t = "slider", n = "Радиус взрыва", f = "DroneRadius", min = 10, max = 60, step = 2},
			{t = "slider", n = "Сила взрыва", f = "DronePower", min = 60, max = 300, step = 10},
			{t = "toggle", n = "Флинг игроков", f = "DroneFling"},
			{t = "color", n = "Цвет дрона", f = "DroneColor"},
		},
		Fly = {
			{t = "slider", n = "Скорость полёта", f = "FlySpeed", min = 10, max = 300, step = 5},
		},
		CustomModel = {
			{t = "choice", n = "Модель", f = "ModelType", opts = {"Картофель", "Бревно", "Верити"}, cb = function() callCard("CustomModel", CFG.CustomModel) end},
			{t = "toggle", n = "Флинг игроков", f = "BatFling", cb = function() callCard("CustomModel", CFG.CustomModel) end},
			{t = "toggle", n = "Удар битой", f = "BatHit", cb = function() callCard("CustomModel", CFG.CustomModel) end},
			{t = "toggle", n = "Новогодняя шапка бревну", f = "BatSantaHat", cb = function() callCard("CustomModel", CFG.CustomModel) end},
		},
		Dash = {
			{t = "choice", n = "Клавиша плавного рывка", f = "DashKey", opts = {"LeftControl", "LeftAlt", "X", "C", "V", "Z", "R", "T"}},
			{t = "choice", n = "Клавиша дальнего рывка", f = "FarDashKey", opts = {"Q", "R", "T", "X", "C", "V", "Z", "H", "Y", "U"}},
			{t = "slider", n = "Дистанция рывка", f = "DashDist", min = 8, max = 80, step = 1},
			{t = "slider", n = "Время рывка", f = "DashTime", min = 0.1, max = 1, step = 0.05},
			{t = "slider", n = "Дистанция Q-рывка", f = "SuperDashDist", min = 20, max = 200, step = 5},
			{t = "color", n = "Цвет рывка", f = "DashColor"},
		},
		ESP = {
			{t = "toggle", n = "Подсветка модели (Highlight)", f = "EspHighlight"},
			{t = "slider", n = "Прозрачность заливки", f = "EspFill", min = 0, max = 95, step = 1},
			{t = "color", n = "Цвет подсветки", f = "EspColor"},
			{t = "toggle", n = "Полоска HP над головой", f = "EspHpBar"},
			{t = "toggle", n = "2D ESP: рамка, ник, скелет", f = "BeautyESP", cb = function(on)
				if not on and _G.ClearSightBeautyEspOff then _G.ClearSightBeautyEspOff() end
				refreshTrackedModels()
			end},
			{t = "choice", n = "Стиль 2D ESP", f = "BeautyEspStyle", opts = {"Уголки", "Рамка"}},
			{t = "color", n = "Цвет 2D ESP", f = "BeautyEspColor"},
			{t = "slider", n = "Яркость 2D ESP", f = "BeautyEspAlpha", min = 0, max = 100, step = 5},
			{t = "slider", n = "Дистанция 2D ESP (студы)", f = "BeautyEspRange", min = 50, max = 2000, step = 50},
			{t = "toggle", n = "HP-бар 2D ESP", f = "BeautyEspHealth"},
			{t = "toggle", n = "Ник 2D ESP", f = "BeautyEspNames"},
			{t = "toggle", n = "HP и дистанция снизу", f = "BeautyEspDist"},
			{t = "toggle", n = "Скелет 2D ESP", f = "BeautyEspSkeleton"},
			{t = "toggle", n = "Подсветка модели в 2D ESP", f = "BeautyEspGlow"},
			{t = "toggle", n = "Target ESP: осколки и 3D-инфо", f = "TargetEspShards", cb = function() refreshTrackedModels() end},
			{t = "color", n = "Цвет Target ESP", f = "TargetEspColor"},
			{t = "toggle", n = "Маркер цели (ближайший игрок)", f = "TargetMarker"},
			{t = "toggle", n = "Детект спуфа скорости (⚠SPOOF в 2D ESP)", f = "SpoofDetect"},
			{t = "action", n = "Обновить список целей", b = "Обновить", run = function() refreshTrackedModels() end},
		},
		WorldColor = {
			{t = "color", n = "Цвет мира", f = "WorldColorHex", cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
			{t = "slider", n = "Яркость", f = "WorldBrightness", min = 0, max = 4, step = 0.1, cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
			{t = "slider", n = "Туман: начало", f = "WorldFogStart", min = 0, max = 2000, step = 25, cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
			{t = "slider", n = "Туман: конец", f = "WorldFogEnd", min = 100, max = 5000, step = 50, cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
			{t = "slider", n = "Плотность атмосферы", f = "WorldDensity", min = 0, max = 1, step = 0.05, cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
			{t = "slider", n = "Дымка", f = "WorldHaze", min = 0, max = 10, step = 0.5, cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
			{t = "toggle", n = "Облака", f = "WorldClouds", cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
			{t = "slider", n = "Плотность облаков", f = "WorldCloudCover", min = 0, max = 1, step = 0.05, cb = function() if CFG.WorldColor and type(_G.ClearSightWorldApply) == "function" then _G.ClearSightWorldApply() end end},
		},
		LightningStorm = {
			{t = "toggle", n = "На всю карту", f = "LightningFullMap"},
			{t = "slider", n = "Радиус (студы)", f = "LightningRadius", min = 40, max = 500, step = 5},
			{t = "color", n = "Цвет молний", f = "LightningColor"},
			{t = "color", n = "Цвет разрядов", f = "DischargeColor"},
		},
		WorldScanner = {
			{t = "toggle", n = "На всю карту", f = "ScannerFullMap"},
			{t = "slider", n = "Радиус (студы)", f = "ScannerRadius", min = 80, max = 600, step = 10},
			{t = "color", n = "Цвет импульса", f = "ScannerColor"},
			{t = "color", n = "Цвет столбов", f = "BeamColor"},
		},
		MagicCircle = {
			{t = "color", n = "Цвет печати", f = "MagicCircleColor"},
		},
		FloatingCubes = {
			{t = "toggle", n = "На всю карту", f = "CubesFullMap"},
			{t = "slider", n = "Радиус (студы)", f = "CubesRadius", min = 20, max = 500, step = 5},
			{t = "slider", n = "Количество кубов", f = "CubesCount", min = 8, max = 48, step = 1},
			{t = "color", n = "Цвет кубов", f = "CubesColor"},
		},
		NeonRain = {
			{t = "toggle", n = "На всю карту", f = "RainFullMap"},
			{t = "slider", n = "Радиус (студы)", f = "RainRadius", min = 40, max = 500, step = 10},
			{t = "slider", n = "Капель", f = "RainCount", min = 40, max = 180, step = 10},
			{t = "color", n = "Цвет дождя", f = "RainColor"},
		},
		CyberGridWorld = {
			{t = "toggle", n = "На всю карту", f = "GridFullMap"},
			{t = "slider", n = "Радиус (студы)", f = "GridRadius", min = 60, max = 500, step = 10},
			{t = "slider", n = "Лимит объектов", f = "GridLimit", min = 25, max = 120, step = 5},
			{t = "color", n = "Цвет сетки", f = "GridColor"},
		},
		BlackHoleSky = {
			{t = "choice", n = "Объект в небе", f = "SkyObjectType", opts = {"Чёрная дыра", "Ретровейв-солнце", "Оба"}, cb = function() callCard("BlackHoleSky", CFG.BlackHoleSky) end},
			{t = "color", n = "Цвет колец", f = "BlackHoleColor"},
			{t = "color", n = "Цвет солнца", f = "SynthSunColor"},
		},
		SpaceNight = {
			{t = "color", n = "Цвет метеоров", f = "MeteorColor"},
			{t = "color", n = "Цвет звёздной пыли", f = "StardustColor"},
		},
		SelfChams = {
			{t = "color", n = "Цвет силуэта", f = "SelfChamsColor"},
		},
		Stand = {
			{t = "color", n = "Цвет Стенда", f = "StandColor"},
		},
		Particles = {
			{t = "choice", n = "Стиль частиц", f = "ParticleStyle", opts = {"Искры", "Огонь", "Дым", "Пыль", "Снег", "Звёзды", "Снежинки", "Сакура", "Светлячки", "Руны", "Туман у земли"}, cb = function() if type(_G.ClearSightParticlesApply) == "function" then _G.ClearSightParticlesApply() end end},
			{t = "color", n = "Цвет частиц", f = "ParticleColorHex"},
			{t = "slider", n = "Количество", f = "ParticleRate", min = 1, max = 300, step = 5, cb = function() if type(_G.ClearSightParticlesApply) == "function" then _G.ClearSightParticlesApply() end end},
			{t = "slider", n = "Размер", f = "ParticleSize", min = 0.05, max = 3, step = 0.05, cb = function() if type(_G.ClearSightParticlesApply) == "function" then _G.ClearSightParticlesApply() end end},
			{t = "slider", n = "Скорость", f = "ParticleSpeed", min = 0, max = 20, step = 0.5, cb = function() if type(_G.ClearSightParticlesApply) == "function" then _G.ClearSightParticlesApply() end end},
			{t = "slider", n = "Время жизни", f = "ParticleLife", min = 0.2, max = 12, step = 0.2, cb = function() if type(_G.ClearSightParticlesApply) == "function" then _G.ClearSightParticlesApply() end end},
			{t = "slider", n = "Радиус", f = "ParticleRange", min = 20, max = 500, step = 5, cb = function() if type(_G.ClearSightParticlesApply) == "function" then _G.ClearSightParticlesApply() end end},
			{t = "toggle", n = "На всю карту", f = "ParticlesFullMap"},
			{t = "choice", n = "Центр", f = "ParticleFollow", opts = {"Персонаж", "Камера"}},
			{t = "toggle", n = "Свечение", f = "ParticleGlow", cb = function() if type(_G.ClearSightParticlesApply) == "function" then _G.ClearSightParticlesApply() end end},
			{t = "toggle", n = "Мировые искры", f = "WorldParticles"},
			{t = "toggle", n = "Искры на всю карту", f = "SparklesFullMap"},
			{t = "slider", n = "Радиус искр", f = "SparklesRadius", min = 30, max = 500, step = 10},
			{t = "color", n = "Цвет лепестков", f = "SakuraColor"},
			{t = "color", n = "Цвет светлячков", f = "FirefliesColor"},
			{t = "color", n = "Цвет рун", f = "WorldRunesColor"},
			{t = "color", n = "Цвет тумана", f = "GroundMistColor"},
			{t = "choice", n = "Текст-частицы", f = "ParticleText", opts = {"Нет", "Доллар ($)", "Код V1", "Код V2"}},
			{t = "toggle", n = "Созвездия", f = "Constellations"},
			{t = "color", n = "Цвет сияния", f = "ShineColor"},
		},
		Tracers = {
			{t = "slider", n = "Толщина линии", f = "TracerThick", min = 1, max = 8, step = 0.5},
			{t = "color", n = "Цвет линий", f = "TracerColor"},
			{t = "choice", n = "Начало линии", f = "TracerOrigin", opts = {"Низ экрана", "Верх экрана", "Центр", "Прицел"}},
		},
		HyperFOV = {
			{t = "slider", n = "Угол обзора", f = "FovValue", min = 70, max = 140, step = 1},
			{t = "toggle", n = "Наклон камеры", f = "CameraTilt", cb = function() if _G.ClearSightSetCameraTilt then _G.ClearSightSetCameraTilt(CFG.HyperFOV and CFG.CameraTilt) end end},
			{t = "slider", n = "Угол наклона (°)", f = "CameraTiltAngle", min = 1, max = 8, step = 0.5},
		},
		ThirdPerson = {
			{t = "slider", n = "Дистанция камеры", f = "TpZoom", min = 10, max = 200, step = 5},
		},
		CustomCrosshair = {
			{t = "color", n = "Цвет визора", f = "VisorColor"},
		},
		Aura = {
			{t = "choice", n = "Тип ауры", f = "AuraType", opts = {"Flame Aura", "Ореон", "Кристаллы", "Энергосфера", "Орбы", "Saiyan", "Last Stand", "Cold Era", "Щит"}, cb = function() callCard("Aura", CFG.Aura) end},
			{t = "slider", n = "Скорость", f = "AuraSpeed", min = 20, max = 300, step = 5},
			{t = "slider", n = "Размер", f = "AuraScale", min = 50, max = 200, step = 5},
			{t = "slider", n = "Кристаллов", f = "CrystalCount", min = 3, max = 8, step = 1},
			{t = "slider", n = "Радиус орбиты", f = "CrystalRadius", min = 1, max = 6, step = 0.25},
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет ауры", f = "AuraColor"},
			{t = "color", n = "Цвет орбит", f = "OrbitColor"},
		},
		LimbFlow = {
			{t = "choice", n = "Тип эффекта", f = "LimbFlowType", opts = {"Линии", "Браслеты", "Оба"}, cb = function()
				if _G.ClearSightRebuildP3FX then _G.ClearSightRebuildP3FX() end
				if _G.ClearSightRebuildP12 then _G.ClearSightRebuildP12() end
			end},
			{t = "color", n = "Цвет лент", f = "RibbonColor"},
			{t = "color", n = "Цвет браслетов", f = "BraceletsColor"},
		},
		Wings = {
			{t = "choice", n = "Тип крыльев", f = "WingType", opts = {"Нет", "Ангел", "Тьма", "Свет", "Демон", "Плащ света"}, cb = function() callCard("Wings", CFG.Wings) end},
			{t = "slider", n = "Скорость волны", f = "HaloSpeed", min = 20, max = 300, step = 5},
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет крыльев", f = "WingsColor"},
			{t = "choice", n = "Оружие за спиной", f = "BackWeaponType", opts = {"Нет", "Катана", "Два клинка", "Кибер-меч", "Веер клинков"}, cb = function()
				if _G.ClearSightRebuildP12 then _G.ClearSightRebuildP12() end
			end},
			{t = "slider", n = "Клинков в веере", f = "BladeFanCount", min = 4, max = 6, step = 1},
			{t = "color", n = "Цвет оружия", f = "BackWeaponColor"},
		},
		Headgear = {
			{t = "choice", n = "Тип головного", f = "HeadType", opts = {"Нет", "Нимб", "Шляпа", "Корона", "Рога", "Ореол", "Новогодняя шапка"}, cb = function() callCard("Headgear", CFG.Headgear) end},
			{t = "slider", n = "Скорость ореола", f = "HaloSpeed", min = 20, max = 300, step = 5},
			{t = "slider", n = "Высота над головой", f = "HaloHeight", min = 0.4, max = 4, step = 0.1},
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет головного", f = "HeadgearColor"},
			{t = "toggle", n = "Светящиеся глаза", f = "GlowEyes", cb = function()
				if _G.ClearSightRebuildP12 then _G.ClearSightRebuildP12() end
			end},
			{t = "color", n = "Цвет глаз", f = "GlowEyesColor"},
			{t = "choice", n = "Маска", f = "FaceMaskType", opts = {"Нет", "Кибер", "Они"}, cb = function()
				if _G.ClearSightRebuildP12 then _G.ClearSightRebuildP12() end
			end},
			{t = "color", n = "Цвет маски", f = "FaceMaskColor"},
		},
		BottomCircle = {
			{t = "choice", n = "Тип эффекта", f = "BottomType", opts = {"Кольцо", "Пульс земли", "Снежинка", "Ambient", "Воронка пустоты"}},
			{t = "slider", n = "Размер эффектов (%)", f = "VfxScale", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет под ногами", f = "BottomColor"},
			{t = "color", n = "Цвет волны приземления", f = "LandingWaveColor"},
		},
		Pets = {
			{t = "choice", n = "Тип питомца", f = "PetType", opts = {"Смайлик", "Заяц", "Верити", "Дрон"}, cb = function() callCard("Pets", CFG.Pets) end},
			{t = "color", n = "Цвет питомца", f = "PetsColor"},
		},
		Trail = {
			{t = "choice", n = "Тип шлейфа", f = "TrailType", opts = {"Неон", "Силуэт", "Дым", "Кристаллы", "Глитч"}, cb = function() callCard("Trail", CFG.Trail) end},
			{t = "slider", n = "Длина шлейфа", f = "TrailLife", min = 0.1, max = 3, step = 0.05, cb = function() callCard("Trail", CFG.Trail) end},
			{t = "color", n = "Цвет шлейфа", f = "TrailColor"},
			{t = "color", n = "Цвет следов", f = "TraceColor"},
		},
		JumpCircle = {
			{t = "choice", n = "Тип кругов", f = "JumpCircleType", opts = {"Двойные", "Гексагон", "Снежинка"}},
			{t = "slider", n = "Размер колец (%)", f = "JumpCircleSize", min = 50, max = 200, step = 5},
			{t = "color", n = "Цвет кругов", f = "JumpCircleColor"},
			{t = "toggle", n = "Ударная волна приземления", f = "LandImpact"},
			{t = "color", n = "Цвет волны", f = "LandImpactColor"},
		},
		GroundCards = {
			{t = "choice", n = "Тип следа", f = "GroundFxType", opts = {"Карточки", "Трещины", "Лёд"}},
			{t = "color", n = "Цвет следов", f = "StepPrintColor"},
		},
		Hitboxes = {
			{t = "slider", n = "Прозрачность (%)", f = "HitboxTrans", min = 0, max = 95, step = 1},
		},
		HitEffectMyHits = {
			{t = "color", n = "Цвет эффекта", f = "HitEffectColor"},
			{t = "color", n = "Цвет цифр урона", f = "DamageTextColor"},
			{t = "choice", n = "Эффект убийства", f = "KillEffectType", opts = {"Нет", "Столб света", "Молния", "Осколки"}},
			{t = "color", n = "Цвет эффекта убийства", f = "KillEffectColor"},
			{t = "toggle", n = "Хитмаркер", f = "Hitmarker"},
			{t = "choice", n = "Звук попадания", f = "HitmarkerSound", opts = {"Колокольчик", "Щелчок", "Звон"}},
			{t = "color", n = "Цвет хитмаркера", f = "HitmarkerColor"},
			{t = "toggle", n = "Лучи выстрелов", f = "ShotTracers"},
			{t = "color", n = "Цвет лучей", f = "ShotTracerColor"},
		},
		Emotes = {
			{t = "choice", n = "Эмоция", f = "EmotePreset", opts = {"Floss", "Dolphin", "Shrug", "Tilt", "Salute", "Spin"}, cb = function()
				if CFG.Emotes and _G.ClearSightEmotePlay then _G.ClearSightEmotePlay() end
			end},
			{t = "action", n = "Остановить проигрывание", b = "Стоп", run = function()
				if _G.ClearSightEmoteStop then _G.ClearSightEmoteStop() end
				CFG.Emotes = false
				refreshAllCards()
				saveConfig()
			end},
		},
		SpawnCar = {
			{t = "slider", n = "Скорость машины", f = "CarSpeed", min = 20, max = 450, step = 5, cb = function(v)
				if _G.ClearSightSetCarSpeed then _G.ClearSightSetCarSpeed(v) end
			end},
		},
		ScreenStretch = {
			{t = "slider", n = "Пропорция экрана", f = "StretchRatio", min = 0.4, max = 1.5, step = 0.05, cb = function(v)
				if _G.ClearSightSetStretch then _G.ClearSightSetStretch(v) end
			end},
		},
		GraffitiMode = {
			{t = "text", n = "Путь / ID стикера", f = "GraffitiId", max = 400, cb = function(v)
				if _G.ClearSightSetGraffitiId then _G.ClearSightSetGraffitiId(v) end
			end},
		},
		CustomSkybox = {
			{t = "text", n = "Путь / ID неба", f = "SkyboxId", max = 400, cb = function(v)
				if _G.ClearSightSetSkyboxId then _G.ClearSightSetSkyboxId(v) end
			end},
			{t = "color", n = "Цвет купола", f = "DomeColor"},
		},
		PngArt = {
			{t = "text", n = "Путь / ID", f = "PngArtId", max = 400, cb = function(v)
				if _G.ClearSightSetPngArtId then _G.ClearSightSetPngArtId(v) end
			end},
			{t = "slider", n = "Размер (px)", f = "ArtSize", min = 40, max = 600, step = 5, cb = function(v)
				if _G.ClearSightSetArtSize then _G.ClearSightSetArtSize(v) end
			end},
			{t = "text", n = "Кадры GIF (через запятую)", f = "ArtGifFrames", max = 2000},
			{t = "toggle", n = "Спрайт-лист (анимация)", f = "ArtSprite"},
			{t = "slider", n = "Столбцов кадров", f = "ArtCols", min = 1, max = 16, step = 1},
			{t = "slider", n = "Строк кадров", f = "ArtRows", min = 1, max = 16, step = 1},
			{t = "slider", n = "FPS спрайта", f = "ArtFps", min = 1, max = 60, step = 1},
			{t = "slider", n = "Ширина текстуры (px)", f = "ArtTexW", min = 16, max = 4096, step = 16},
			{t = "slider", n = "Высота текстуры (px)", f = "ArtTexH", min = 16, max = 4096, step = 16},
		},
		ACBypass = {
			{t = "action", n = "Полный скан вкладок и CoreGui", b = "Скан", run = function()
				if _G.ClearSightACScan then _G.ClearSightACScan(true) end
			end},
			{t = "action", n = "Статус в консоль", b = "Статус", run = function()
				if _G.ClearSightACStatus then _G.ClearSightACStatus() end
			end},
			{t = "slider", n = "Порог скорости", f = "ACSafeSpeed", min = 16, max = 100, step = 1},
		},
		ACSafeMove = {
			{t = "slider", n = "Порог скорости", f = "ACSafeSpeed", min = 16, max = 100, step = 1},
		},
		ACBlockReports = {
			{t = "action", n = "Сбросить счётчик блокировок", b = "Сброс", run = function()
				if _G.ClearSightAC then _G.ClearSightAC.blocked = 0 end
			end},
		},
		Optimize = {
			{t = "toggle", n = "Тени", f = "OptShadows", cb = function() if type(_G.ClearSightOptReapply) == "function" then _G.ClearSightOptReapply() end end},
			{t = "toggle", n = "Чужие частицы и постэффекты", f = "OptFx", cb = function() if type(_G.ClearSightOptReapply) == "function" then _G.ClearSightOptReapply() end end},
			{t = "toggle", n = "Текстуры мира (кроме лиц)", f = "OptTex", cb = function() if type(_G.ClearSightOptReapply) == "function" then _G.ClearSightOptReapply() end end},
			{t = "toggle", n = "Волны воды", f = "OptWater", cb = function() if type(_G.ClearSightOptReapply) == "function" then _G.ClearSightOptReapply() end end},
		},
		AntiAfk = {
			{t = "action", n = "Быстрый перезаход на этот же сервер", b = "Перезаход", run = function()
				pcall(function()
					game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
				end)
			end},
		},
		PlayerTeleport = {
			{t = "slider", n = "Скорость (античит)", f = "PlayerTpSpeed", min = 16, max = 100, step = 1},
			{t = "action", n = "Остановить телепорт", b = "Стоп", run = function() if _G.ClearSightTeleportStop then _G.ClearSightTeleportStop() end end},
			{t = "players", n = "Телепорт к игроку", b = "Телепорт", run = function(plr)
				if _G.ClearSightTeleportTo then _G.ClearSightTeleportTo(plr) end
			end},
		},
		Spectate = {
			{t = "action", n = "Следующий игрок", b = "Далее", run = function() if _G.ClearSightSpectateNext then _G.ClearSightSpectateNext() end end},
			{t = "action", n = "Вернуть камеру к себе", b = "К себе", run = function() if _G.ClearSightSpectateStop then _G.ClearSightSpectateStop() end end},
			{t = "players", n = "Смотреть игрока", b = "Смотреть", run = function(plr)
				if _G.ClearSightSpectateTo then _G.ClearSightSpectateTo(plr) end
			end},
		},
		StealSkinBtn = {
			{t = "action", n = "Вернуть свой скин", b = "Вернуть", run = function()
				if _G.ClearSightRestoreSkin then _G.ClearSightRestoreSkin() end
			end},
			{t = "action", n = "Украсть у случайного", b = "Украсть", run = function()
				if _G.ClearSightStealSkinFrom then _G.ClearSightStealSkinFrom(nil) end
			end},
			{t = "players", n = "Украсть скин игрока", b = "Украсть", run = function(plr)
				if _G.ClearSightStealSkinFrom then _G.ClearSightStealSkinFrom(plr) end
			end},
		},
		SpinChar = {
			{t = "slider", n = "Скорость (град/с)", f = "SpinSpeed", min = 15, max = 3600, step = 15},
			{t = "choice", n = "Персонаж смотрит", f = "SpinCam", opts = {"Вперёд", "Вверх", "Вниз"}},
		},
		MenuScale = {
			{t = "slider", n = "Масштаб окна (%)", f = "UIScale", min = 0.6, max = 1.2, step = 0.05, cb = function()
				if UI.applyMenuScale then UI.applyMenuScale() end
			end},
		},
		MenuSounds = {
			{t = "choice", n = "Пресет клика", f = "MenuSoundPreset", opts = {"Мяу", "Клик", "Щелчок", "Пузырёк", "Мягкий", "Свой звук"}, cb = function()
				if ClearSight.applyMenuSound then ClearSight.applyMenuSound() end
			end},
			{t = "slider", n = "Громкость (%)", f = "MenuSoundVol", min = 0, max = 100, step = 1, cb = function()
				if ClearSight.applyMenuSound then ClearSight.applyMenuSound() end
			end},
			{t = "text", n = "Свой звук (ID / путь)", f = "MenuSoundCustom", max = 400, cb = function(v)
				if ClearSight.applyMenuSound then ClearSight.applyMenuSound() end
				if v and v ~= "" then playSound(true) end
			end},
		},
		MenuMusic = {
			{t = "toggle", n = "Песня меню", f = "MenuMusic", cb = function()
				if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm() end
			end},
			{t = "slider", n = "Громкость (%)", f = "MenuMusicVol", min = 0, max = 100, step = 1, cb = function()
				if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm() end
			end},
			{t = "text", n = "Трек (ID / путь)", f = "MenuMusicId", max = 400, cb = function()
				if ClearSight.applyMenuBgm then ClearSight.applyMenuBgm(true) end
			end},
		},
		WinterMenu = {
			{t = "toggle", n = "Новогодняя шапка на углу", f = "WinterMenuHat", cb = function()
				if ClearSight.applyWinterMenu then ClearSight.applyWinterMenu() end
			end},
			{t = "toggle", n = "Снегопад на фоне меню", f = "WinterMenuBgSnow", cb = function()
				if ClearSight.applyWinterMenu then ClearSight.applyWinterMenu() end
			end},
			{t = "toggle", n = "Снег снова наметает в покое", f = "WinterSnowRegrow", cb = function()
				if ClearSight.applyWinterMenu then ClearSight.applyWinterMenu() end
			end},
		},
		WingsHD = {
			{t = "choice", n = "Стиль крыльев", f = "WingsHDStyle", opts = {"Ледяной серафим", "Золотой ангел", "Тёмный феникс", "Кибер-неон"}, cb = function()
				if ClearSight.rebuildWingsKagune then ClearSight.rebuildWingsKagune() end
			end},
			{t = "slider", n = "Размер (%)", f = "WingsHDScale", min = 60, max = 160, step = 5},
			{t = "color", n = "Свой цвет основы", f = "WingsHDColor"},
			{t = "toggle", n = "Шлейфы и искры", f = "WingsHDTrails", cb = function()
				if ClearSight.rebuildWingsKagune then ClearSight.rebuildWingsKagune() end
			end},
		},
		Kagune = {
			{t = "choice", n = "Число щупалец", f = "KaguneCount", opts = {"4 (Классика)", "6 (Ярость)"}, cb = function()
				if ClearSight.rebuildWingsKagune then ClearSight.rebuildWingsKagune() end
			end},
			{t = "choice", n = "Стиль Ринкаку", f = "KaguneStyle", opts = {"Ринкаку (Классика)", "Чёрный жнец", "Кровавый неон"}, cb = function()
				if ClearSight.rebuildWingsKagune then ClearSight.rebuildWingsKagune() end
			end},
			{t = "slider", n = "Размер (%)", f = "KaguneScale", min = 60, max = 160, step = 5},
			{t = "toggle", n = "Аура RC-клеток и шлейфы", f = "KaguneFX", cb = function()
				if ClearSight.rebuildWingsKagune then ClearSight.rebuildWingsKagune() end
			end},
		},
		Music = {
			{t = "text", n = "Треки (ID/путь, через запятую)", f = "MusicId", max = 900, cb = function()
				ClearSight.musicIdx = 1
				ClearSight.musicRaw = nil
				if ClearSight.applyMusic then ClearSight.applyMusic() end
			end},
			{t = "slider", n = "Громкость (%)", f = "MusicVol", min = 0, max = 100, step = 1, cb = function()
				if ClearSight.applyMusic then ClearSight.applyMusic() end
			end},
			{t = "toggle", n = "Текст на экране", f = "MusicLyrics"},
			{t = "text", n = "Строки текста (через |)", f = "MusicLyricsText", max = 1200},
			{t = "slider", n = "Интервал строк (сек)", f = "MusicLyricsStep", min = 1, max = 10, step = 0.2},
		},
		UiVisuals = {
			{t = "toggle", n = "Аватарка", f = "WmAvatar", cb = function() applyWatermark() end},
			{t = "toggle", n = "Название", f = "WmName"},
			{t = "toggle", n = "Пинг", f = "WmPing"},
			{t = "toggle", n = "Здоровье", f = "WmHealth"},
			{t = "toggle", n = "Название игры", f = "WmPlace"},
			{t = "toggle", n = "Скорость движений", f = "WmSpeed"},
			{t = "slider", n = "Высота (px)", f = "WmY", min = 40, max = 260, step = 1, cb = function() applyWatermark() end},
			{t = "toggle", n = "Клавиши (Keystrokes)", f = "Keystrokes"},
			{t = "choice", n = "Виньетка", f = "VignetteMode", opts = {"Нет", "Виньетка", "Кино-полосы", "Оба"}},
			{t = "toggle", n = "Красная пульсация при низком HP", f = "VignetteLowHp"},
			{t = "color", n = "Цвет виньетки", f = "VignetteColor"},
		},
	}

	local function openSettings(card)
		local key = card:GetAttribute("ClearSightCfgKey")
		if not key then return end
		currentCard = card
		clearRows()

		local titleObj = card:FindFirstChildOfClass("TextLabel")
		local title = titleObj and titleObj.Text or key
		headLbl.Text = title
		subLbl.Text = (_G.ClearSightCardDesc and _G.ClearSightCardDesc[key]) or ""
		panel.Visible = true
		-- Пока настройки открыты, страница вкладки и поиск скрыты — клики не уходят назад.
		if tabs[currentTab] then tabs[currentTab].page.Visible = false end
		if UI.searchResults then UI.searchResults.Visible = false end

		local toggler = _G.ClearSightCardToggles and _G.ClearSightCardToggles[key]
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
				elseif d.t == "players" then
					-- Список игроков сервера: кнопка рядом с каждым ником.
					local any = false
					for _, plr in ipairs(Players:GetPlayers()) do
						if plr ~= player then
							any = true
							rAction(plr.DisplayName .. "  @" .. plr.Name, d.b or "Смотреть", function()
								if d.run then d.run(plr) end
							end)
						end
					end
					if not any then rNote("На сервере больше нет игроков.") end
				end
			end
		else
			rNote("У этой функции нет отдельных параметров.")
		end

		if key == "Aim" and _G.ClearSightIgnorePanel then
			_G.ClearSightIgnorePanel()
		end

		local binds = _G.ClearSightKeybinds or {}
		local bindName = binds[title]
		rAction("Клавиша: " .. (bindName and ("[" .. bindName .. "]") or "не задана"), "Назначить", function()
			if _G.ClearSightBeginBind then _G.ClearSightBeginBind(currentCard) end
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

	_G.ClearSightIgnorePanel = function()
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
		-- Из поиска возврат идёт в выдачу, а не на страницу вкладки.
		if UI.searchActive and UI.searchResults then
			UI.searchResults.Visible = true
		elseif tabs[currentTab] then
			tabs[currentTab].page.Visible = true
		end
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

	_G.ClearSightOpenSettings = openSettings
end
ClearSightSettingsBuild()

-- ==========================================
-- 12.1 ВКЛАДКА «КОНФИГИ»: СОХРАНЕНИЕ В ФАЙЛ
-- Слоты лежат в ClearSight/configs/<имя>.json
-- ==========================================
local function ClearSightConfigsBuild()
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
		local changes = _G.ClearSightCardChange
		if not changes then return end
		for _, key in ipairs({
			"Optimize", "ClientSync",
			"Aim", "ESP", "Tracers", "BeautyESP", "Hitboxes", "TargetEspShards",
			"HitEffectMyHits", "WorldColor", "CustomSkybox", "SpaceNight",
			"ArrayList", "PngArt", "Fly", "Bhop", "Particles", "Headgear",
			"Wings", "Trail", "Pets", "Aura", "SelfChams", "HeadlessKorblox",
			"CustomModel", "HpCounter", "Antifling", "Dash",
			"BlackHoleSky", "CyberGridWorld", "LightningStorm", "WorldScanner",
			"FloatingCubes", "NeonRain", "MagicCircle", "HyperFOV", "Stand",
			"BottomCircle", "JumpCircle", "GroundCards", "LimbFlow", "UiVisuals",
			"AntiAfk", "Spectate", "PlayerTeleport", "MenuScale", "Emotes",
			"ScreenStretch", "MenuSounds", "MenuMusic", "WinterMenu", "WingsHD", "Kagune", "Music", "FpvDrone",
		}) do
			local fn = changes[key]
			if type(fn) == "function" then
				pcall(fn, CFG[key])
			end
		end
		-- Локальные апвелью живут вне CFG: подтягиваем из нового конфига.
		if _G.ClearSightSetStretch then pcall(_G.ClearSightSetStretch, CFG.StretchRatio or 0.72) end
		if _G.ClearSightSetCarSpeed then pcall(_G.ClearSightSetCarSpeed, CFG.CarSpeed or 95) end
		if _G.ClearSightSetGraffitiId and CFG.GraffitiId then pcall(_G.ClearSightSetGraffitiId, CFG.GraffitiId) end
		if _G.ClearSightSetPngArtId and CFG.PngArtId then pcall(_G.ClearSightSetPngArtId, CFG.PngArtId, true) end
		if _G.ClearSightSetSkyboxId and CFG.SkyboxId then pcall(_G.ClearSightSetSkyboxId, CFG.SkyboxId) end
		-- Слоты без собственных карточек: размер картинки, спрайт-лист, звук меню.
		if _G.ClearSightSetArtSize then pcall(_G.ClearSightSetArtSize, CFG.ArtSize or 145) end
		if ClearSight.applyMenuSound then pcall(ClearSight.applyMenuSound) end
		if ClearSight.applyMusic then pcall(ClearSight.applyMusic) end
		if ClearSight.applyWinterMenu then pcall(ClearSight.applyWinterMenu) end
		if ClearSight.rebuildWingsKagune then pcall(ClearSight.rebuildWingsKagune) end
		-- Под-галочки оптимизации: мастер мог уже быть включён.
		if CFG.Optimize and type(_G.ClearSightOptReapply) == "function" then
			pcall(_G.ClearSightOptReapply)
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
		if _G.ClearSightParticlesApply and CFG.Particles then _G.ClearSightParticlesApply() end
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
		desc = "Список слотов в ClearSight/configs, загрузка и удаление.",
		key = "ConfigsLoad",
	}

	if not fileIOReady() then
		saveBtn.Active = false
		saveBtn.BackgroundTransparency = 0.6
		openCfgBtn.Active = false
	end
	renderList()
end
ClearSightConfigsBuild()

-- ==========================================
-- 12.2 АНТИЧИТ: ГЛУШЕНИЕ ДЕТЕКТА
-- Хуки через executor API, всё в pcall: без них модуль просто молчит.
-- ==========================================
local function ClearSightAntiCheat()
	CFG.ACBypass = CFG.ACBypass or false
	CFG.ACAutoScan = (CFG.ACAutoScan == nil) and true or CFG.ACAutoScan
	CFG.ACBlockReports = (CFG.ACBlockReports == nil) and true or CFG.ACBlockReports
	CFG.ACKickGuard = (CFG.ACKickGuard == nil) and true or CFG.ACKickGuard
	CFG.ACSafeMove = CFG.ACSafeMove or false
	CFG.ACSafeSpeed = CFG.ACSafeSpeed or 32

	local AC = _G.ClearSightAC or { removed = 0, blocked = 0, scans = 0, hooks = 0, last = "—" }
	_G.ClearSightAC = AC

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
	-- Причина кика похожа на бан или детект — такой кик пропускаем как есть.
	local function kickIsBan(reason)
		local r = string.lower(reason)
		return r:find("ban", 1, true) ~= nil
			or r:find("cheat", 1, true) ~= nil
			or r:find("exploit", 1, true) ~= nil
			or r:find("violation", 1, true) ~= nil
			or r:find("third", 1, true) ~= nil
			or r:find("admin", 1, true) ~= nil
	end

	-- Блокировка кика из двух хуков не дублирует тост чаще раза в 2 секунды.
	local function kickBlocked(reason)
		AC.blocked += 1
		if os.clock() - (AC.kickToast or -10) > 2 then
			AC.kickToast = os.clock()
			showToast("Фильтр кика: " .. tostring(reason):sub(1, 90), true)
		end
		return nil
	end

	local function hookKick()
		if AC.kickHooked then return true end
		if type(hookfunction) ~= "function" then return false end
		local orig
		local ok = pcall(function()
			orig = hookfunction(player.Kick, function(self, ...)
				if CFG.KickFilter and not kickIsBan(tostring((...))) then
					return kickBlocked((...))
				end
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
				if method == "Kick" and CFG.KickFilter and not kickIsBan(tostring((...))) then
					return kickBlocked((...))
				end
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
	_G.ClearSightAntiCheatUnload = function()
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
		print(string.format("[ClearSight] античит: выключено %d скриптов, хуки: kick=%s namecall=%s",
			hitScripts, tostring(kick), tostring(name)))
		showToast(string.format("Защита: скриптов %d, хуки %d/2", hitScripts, AC.hooks), true)
		return hitScripts, kick, name
	end

	_G.ClearSightACScan = function(deep)
		if not CFG.ACBypass then return 0 end
		local hits = acScan(deep ~= false)
		hookKick()
		hookNamecall()
		return hits
	end

	_G.ClearSightACStatus = function()
		print(string.format("[ClearSight] античит: активно=%s, сканов=%d, скриптов выкл=%d, вызовов блок=%d, хуки=%d, последний=%s",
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

	addCard(tabAC, "Фильтр кика", "Кик с причиной бан/детекта пропускает как есть, остальные блокирует и показывает причину в тосте. Работает и без обхода античита.", "KickFilter", function(on)
		if on then
			local k, n = hookKick(), hookNamecall()
			showToast(string.format("Фильтр кика: хуки kick=%s namecall=%s", tostring(k), tostring(n)), true)
		end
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
		_G.ClearSightACStatus()
		CFG.ACStatusBtn = false
		refreshAllCards()
		showToast(string.format("Сканов %d, скриптов %d, блок %d", AC.scans, AC.removed, AC.blocked), true)
	end)

	-- ---------- Тихий мувмент ----------
	local moveTimer = 0
	ClearSight.tick(function(dt)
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
	if type(_G.ClearSightAttachBindToCard) == "function" then
		for _, ch in ipairs(page:GetChildren()) do
			_G.ClearSightAttachBindToCard(ch)
		end
		bind(page.ChildAdded, function(ch)
			task.defer(_G.ClearSightAttachBindToCard, ch)
		end)
	end
end
ClearSightAntiCheat()


-- ==========================================
-- Заставка запуска удалена: меню открывается сразу по центру
-- и проигрывает стандартную анимацию раскрытия из осколков.
-- Сохранённый масштаб меню применяем здесь.
-- ==========================================
UI.applyMenuScale()
pcall(UI.shatterPlay, true)

_G.ClearSightClientUnload = function()
	isAlive = false
	-- Единый реестр выгрузчиков частей: новые части просто добавляют имя в список.
	for _, name in ipairs(ClearSight.unloadNames) do
		local fn = _G[name]
		if type(fn) == "function" then pcall(fn) end
	end
	table.clear(ClearSight.tickers)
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
		if hum then
			hum.WalkSpeed = BASE_SPEED
			hum.AutoRotate = true
		end
	end
	for p, t in pairs(savedTrans) do
		if p and p.Parent then p.Transparency = t end
	end
	table.clear(savedTrans)

	-- Маркер цели: якорь в камере и билборды убираем
	pcall(markerDestroy)

	-- Восстановление камеры, мыши и освещения
	if _G.ClearSightSpectating then
		_G.ClearSightSpectating = false
		local myHum = char and char:FindFirstChildOfClass("Humanoid")
		if camera and myHum then camera.CameraSubject = myHum end
	end
	-- Третье лицо: CameraMode и зум возвращаем к значениям до включения.
	if type(ClearSight.restoreThirdPerson) == "function" then pcall(ClearSight.restoreThirdPerson) end
	if ClearSight.afkConn then
		pcall(function() ClearSight.afkConn:Disconnect() end)
		ClearSight.afkConn = nil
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
	musicSound:Stop()
	if ClearSight.menuBgmTween then
		pcall(function() ClearSight.menuBgmTween:Cancel() end)
		ClearSight.menuBgmTween = nil
	end
	if ClearSight.menuBgm then
		pcall(function() ClearSight.menuBgm:Stop() end)
		if ClearSight.menuBgm.Parent then ClearSight.menuBgm:Destroy() end
		ClearSight.menuBgm = nil
	end
	if customSky and customSky.Parent then customSky:Destroy() end

	if type(_G.ClearSightOptimizeRestore) == "function" then pcall(_G.ClearSightOptimizeRestore) end
	if type(_G.ClearSightWorldRestore) == "function" then pcall(_G.ClearSightWorldRestore) end
	if UI.beautyEspLayer and UI.beautyEspLayer.Parent then UI.beautyEspLayer:Destroy() end
	if type(UI.shatterClear) == "function" then pcall(UI.shatterClear) end
	if vFolder and vFolder.Parent then vFolder:Destroy() end
	if gui and gui.Parent then gui:Destroy() end
end

-- Первый сбор вкладки «Избранное»: копии карточек со звёздочками.
if ClearSight.fav then ClearSight.fav.rebuild() end

