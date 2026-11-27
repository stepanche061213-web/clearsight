-- Opus Recon: снимок игры для скинченджера.
-- Запусти в Xeno в лобби и в бою, потом пришли файл OpusRecon/dump.txt
-- Ничего не меняет, только читает.

local OUT_DIR = "OpusRecon"
local OUT_PATH = OUT_DIR .. "/dump.txt"
local buf = {}
local MAX_LINES = 6000

local function add(line)
	if #buf >= MAX_LINES then return end
	if type(line) ~= "string" then line = tostring(line) end
	buf[#buf + 1] = line
end

local function className(inst)
	local ok, cls = pcall(function() return inst.ClassName end)
	return ok and cls or "?"
end

local function safeName(inst)
	local ok, name = pcall(function() return inst.Name end)
	return ok and name or "?"
end

local KEY_HINTS = {
	"skin", "skins", "knife", "glove", "gloves", "awp", "case", "invent",
	"loadout", "equip", "cosmetic", "paint", "float", "wear", "stattrak",
	"pattern", "seed", "premium", "rare", "item", "store", "shop",
}

local function looksRelevant(text)
	local low = string.lower(text)
	for _, hint in ipairs(KEY_HINTS) do
		if string.find(low, hint, 1, true) then return true end
	end
	return false
end

local function meta(inst)
	local bits = {}
	local ok, attrs = pcall(function() return inst:GetAttributes() end)
	if ok and type(attrs) == "table" then
		for key, value in pairs(attrs) do
			local t = type(value)
			if t == "string" or t == "number" or t == "boolean" then
				bits[#bits + 1] = string.format("[%s=%s]", tostring(key), tostring(value))
			end
		end
	end
	local ok2, kids = pcall(function() return inst:GetChildren() end)
	if ok2 and type(kids) == "table" then
		for _, child in ipairs(kids) do
			local cls = className(child)
			if cls == "StringValue" or cls == "NumberValue" or cls == "BoolValue" or cls == "IntValue" then
				local ok3, v = pcall(function() return child.Value end)
				if ok3 then
					bits[#bits + 1] = string.format("%s=%s", safeName(child), tostring(v))
				end
			end
		end
	end
	if #bits > 0 then return " " .. table.concat(bits, " ") end
	return ""
end

local function dumpTree(root, label, maxDepth, onlyRelevant)
	add("")
	add(string.rep("=", 60))
	add("TREE: " .. label)
	add(string.rep("=", 60))
	local seen = 0
	local function walk(inst, depth)
		if seen > 4000 then return end
		local line = string.rep("  ", depth) .. safeName(inst) .. " :: " .. className(inst) .. meta(inst)
		if not onlyRelevant or looksRelevant(safeName(inst)) or looksRelevant(line) or depth <= 1 then
			add(line)
			seen += 1
		end
		if depth >= maxDepth then return end
		local ok, kids = pcall(function() return inst:GetChildren() end)
		if not ok or type(kids) ~= "table" then return end
		for _, child in ipairs(kids) do
			walk(child, depth + 1)
		end
	end
	walk(root, 0)
end

-- 1. Шапка
add("placeId=" .. tostring(game.PlaceId))
add("gameId=" .. tostring(game.GameId))
add("jobId=" .. tostring(game.JobId))
local ok, placeName = pcall(function() return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name end)
add("placeName=" .. tostring(ok and placeName or "?"))
add("executor=" .. tostring(identifyexecutor and identifyexecutor() or "?"))

-- 2. Основные сервисы
local services = {
	"ReplicatedStorage", "ReplicatedFirst", "Workspace", "StarterPack",
	"StarterGui", "Players", "ServerStorage", "ServerScriptService",
}
for _, name in ipairs(services) do
	local s = game:FindFirstChild(name)
	add(name .. "=" .. (s and "есть" or "нет"))
end

-- 3. RStorage целиком (глубина 3)
local rs = game:GetService("ReplicatedStorage")
if rs then
	dumpTree(rs, "ReplicatedStorage (глубина 3)", 3, false)
end

-- 4. Ремоуты
add("")
add(string.rep("=", 60))
add("REMOTES")
add(string.rep("=", 60))
for _, root in ipairs({ rs, game:GetService("ServerStorage") }) do
	if root then
		local ok2, descs = pcall(function() return root:GetDescendants() end)
		if ok2 and type(descs) == "table" then
			for _, d in ipairs(descs) do
				local cls = className(d)
				if cls == "RemoteEvent" or cls == "RemoteFunction" or cls == "UnreliableRemoteEvent" then
					local parent = d.Parent and safeName(d.Parent) or "?"
					add(parent .. "/" .. safeName(d) .. " :: " .. cls)
				end
			end
		end
	end
end

-- 5. Оружие и предметы вокруг игрока
local plr = game:GetService("Players").LocalPlayer
add("")
add(string.rep("=", 60))
add("PLAYER: " .. safeName(plr))
add(string.rep("=", 60))
local backpack = plr:FindFirstChildOfClass("Backpack")
if backpack then
	dumpTree(backpack, "Backpack", 3, false)
end
local char = plr.Character
if char then
	dumpTree(char, "Character", 2, true)
end

-- 6. Всё, что похоже на скины, по всей игре
add("")
add(string.rep("=", 60))
add("SKIN-LIKE INSTANCES")
add(string.rep("=", 60))
local roots = { rs, workspace, plr, plr:FindFirstChild("PlayerGui"), game:GetService("StarterPack") }
for _, root in ipairs(roots) do
	if root then
		local ok2, descs = pcall(function() return root:GetDescendants() end)
		if ok2 and type(descs) == "table" then
			local hits = 0
			for _, d in ipairs(descs) do
				if hits > 400 then break end
				local line = safeName(d) .. " :: " .. className(d) .. meta(d)
				if looksRelevant(line) then
					local parent = d.Parent and safeName(d.Parent) or "?"
					add(parent .. " > " .. line)
					hits += 1
				end
			end
		end
	end
end

-- 7. Скрипты клиента (имена, без кода)
add("")
add(string.rep("=", 60))
add("LOCAL SCRIPTS")
add(string.rep("=", 60))
for _, root in ipairs({ game:GetService("ReplicatedFirst"), plr:FindFirstChild("PlayerScripts"), plr:FindFirstChild("PlayerGui") }) do
	if root then
		local ok2, descs = pcall(function() return root:GetDescendants() end)
		if ok2 and type(descs) == "table" then
			for _, d in ipairs(descs) do
				if className(d) == "LocalScript" or className(d) == "ModuleScript" then
					local parent = d.Parent and safeName(d.Parent) or "?"
					add(parent .. " > " .. safeName(d) .. " :: " .. className(d))
				end
			end
		end
	end
end

-- 8. Снимок текущего оружия в руке
_G.OpusSnapshot = function()
	local c = plr.Character
	if not c then return print("[OpusRecon] персонажа нет") end
	local lines = { "", "=== SNAPSHOT " .. os.date("%H:%M:%S") .. " ===" }
	local function walk(inst, depth)
		local bits = { string.rep("  ", depth) .. safeName(inst) .. " :: " .. className(inst) .. meta(inst) }
		local ok2, kids = pcall(function() return inst:GetChildren() end)
		if ok2 and type(kids) == "table" then
			for _, child in ipairs(kids) do
				if depth < 4 then walk(child, depth + 1) else bits[#bits + 1] = string.rep("  ", depth + 1) .. safeName(child) .. " :: " .. className(child) end
			end
		end
		table.sort(bits)
		for _, b in ipairs(bits) do lines[#lines + 1] = b end
	end
	walk(c, 0)
	local text = table.concat(lines, "\n")
	print(text)
	if type(appendfile) == "function" then
		pcall(appendfile, OUT_PATH, "\n" .. text .. "\n")
	end
end

-- 9. Запись
local text = table.concat(buf, "\n")
print("[OpusRecon] строк: " .. tostring(#buf))

local wrote = false
if type(isfolder) == "function" and type(makefolder) == "function" then
	pcall(function()
		if not isfolder(OUT_DIR) then makefolder(OUT_DIR) end
	end)
end
if type(writefile) == "function" then
	wrote = pcall(writefile, OUT_PATH, text)
end

if wrote then
	print("[OpusRecon] файл: " .. OUT_PATH)
	print("[OpusRecon] экипируй скин и вызови _G.OpusSnapshot(), потом пришли тот же файл")
else
	print("[OpusRecon] файлы недоступны, вывод ниже:")
	print(text)
end

-- Дубль в буфер обмена: вставь сюда, если файла нет.
if type(setclipboard) == "function" then
	local okClip = pcall(setclipboard, text)
	print("[OpusRecon] clipboard=" .. tostring(okClip) .. ", строк=" .. tostring(#buf))
end
