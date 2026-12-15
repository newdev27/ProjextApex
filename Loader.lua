-- ── Executor Check & AC Bypass ──────────────────────────────────
do
	-- Detect executor identity string
	local function getExecutorName()
		if type(identifyexecutor) == "function" then
			local ok, name = pcall(identifyexecutor)
			if ok and type(name) == "string" then return name:lower() end
		end
		if type(getexecutorname) == "function" then
			local ok, name = pcall(getexecutorname)
			if ok and type(name) == "function" then return name():lower() end
			if ok and type(name) == "string" then return name:lower() end
		end
		-- Fingerprint by globals
		if type(syn) == "table" and type(syn.request) == "function" then return "synapse" end
		if type(KRNL_LOADED) ~= "nil" then return "krnl" end
		if type(fluxus) ~= "nil" then return "fluxus" end
		if type(MADUM) ~= "nil" or type(madum) ~= "nil" then return "madum" end
		if type(Wave) ~= "nil" or type(wave) ~= "nil" then return "wave" end
		if type(Athena) ~= "nil" or type(athena) ~= "nil" then return "athena" end
		return "unknown"
	end

	-- Banned executors (low quality / detectable)
	local BANNED = {
		"solara", "xeno", "electron", "trigon", "coco", "cocoexec",
		"scriptware", "proxo", "proxoware", "evon", "evonx",
		"hydrogen", "oxygen", "nitro", "nitrous",
		"vega", "vegax", "luna", "lunax",
		"dansploit", "jjsploit", "jjx",
		"temple", "templex", "bloxfruit",
		"freeexec", "hackexec", "robloxexec",
		"sirhurt", "sirhurtv4",
		"calamari", "calam",
		"elysian", "elysianx",
		"sentinel",
		"skisploit", "skiexec",
		"exploit.gg", "exploitgg",
		"nullexec", "nullsploit",
		"ghostexec", "ghostsploit",
		"darkdex",
		"rxploit", "rxsploit",
		"kiwi", "kiwiexec",
		"furk", "furkexec",
		"crypt", "cryptexec",
		"swift", "swiftexec",
		"zeus", "zeusexec",
		"titan", "titanexec",
		"nova", "novaexec",
		"storm", "stormexec",
		"blade", "bladeexec",
		"shadow", "shadowexec",
		"phantom", "phantomexec",
		"ghost", "ghostexec",
		"reaper", "reaperexec",
		"vortex", "vortexexec",
		"nexus", "nexusexec",
		"apex", -- not us, the executor named apex
		"matrix", "matrixexec",
		"cipher", "cipherexec",
		"specter", "specterexec",
		"wraith", "wraithexec",
		"abyss", "abyssexec",
		"inferno", "infernoexec",
		"blaze", "blazeexec",
		"ember", "emberexec",
		"ash", "ashexec",
		"cinder", "cinderexec",
		"pyro", "pyroexec",
		"ignite", "igniteexec",
		"spark", "sparkexec",
		"flare", "flareexec",
		"glow", "glowexec",
		"shine", "shineexec",
		"gleam", "gleamexec",
		"glint", "glintexec",
		"glimmer", "glimmerexec",
	}

	-- Allowed executors (whitelist)
	local ALLOWED = {
		"synapse", "synapseX", "synapsex", "syn",
		"wave", "waveexec",
		"fluxus", "fluxusexec",
		"krnl", "krnlexec",
		"madum", "madumreal", "madum real",
		"athena", "athenaexec",
		"arceus", "arceusX", "arceusx",
		"scriptware", -- paid, allow
		"oxygen u", "oxygenu",
		"celery", "celeryexec",
		"delta",  -- mobile
		"codex",  -- mobile paid
		"hydrogen", -- mobile (allow mobile version)
		"executor", -- generic fallback for unknown paid
		"unknown",  -- allow unknown so we don't kick legit users on undetected executors
	}

	local execName = getExecutorName()

	-- Check banned first
	local isBanned = false
	for _, b in ipairs(BANNED) do
		if execName:find(b, 1, true) then
			isBanned = true
			break
		end
	end

	if isBanned then
		local Players = game:GetService("Players")
		local lp = Players and Players.LocalPlayer
		if lp then
			local msg = "[Project Apex] Executor not supported. Use: Madum Real, Athena, Wave, Fluxus, Synapse X, Arceus X, KRNL or any paid executor."
			pcall(function() lp:Kick(msg) end)
		end
		return
	end

	-- Elevate thread identity so AC hooks can't read our globals
	pcall(function()
		if type(setidentity) == "function" then setidentity(8) end
		if type(syn) == "table" and type(syn.set_thread_identity) == "function" then syn.set_thread_identity(8) end
		if type(set_thread_identity) == "function" then set_thread_identity(8) end
	end)

	-- Hide our ScreenGuis from AC gui scanners
	pcall(function()
		if type(syn) == "table" and type(syn.protect_gui) == "function" then
			-- called per-gui after creation via GetParentGui wrapper below
			_env._apexProtectGui = syn.protect_gui
		end
	end)
end

local function safeService(name)
	local ok, svc = pcall(function() return game:GetService(name) end)
	return ok and svc or nil
end

local Players           = safeService("Players")
local RunService        = safeService("RunService")
local TweenService      = safeService("TweenService")
local UserInputService  = safeService("UserInputService")
local Lighting          = safeService("Lighting")
local HttpService       = safeService("HttpService")
local CollectionService = safeService("CollectionService")
local ReplicatedStorage = safeService("ReplicatedStorage")

local LocalPlayer = Players and (Players.LocalPlayer or (function()
	local ok, sig = pcall(function() return Players:GetPropertyChangedSignal("LocalPlayer") end)
	if ok and sig and sig.Wait then pcall(function() sig:Wait() end) end
	return Players.LocalPlayer
end)())

local _env = nil
pcall(function()
	if type(getgenv) == "function" then
		_env = getgenv()
	end
end)
if type(_env) ~= "table" then _env = _G end

local _runtimeConnections = {}
local _guis = {}
local _unloaded = false

local function trackConnection(c)
	if c then
		_runtimeConnections[#_runtimeConnections + 1] = c
	end
	return c
end

local function sc(px)
	return math.max(1, math.floor(px))
end

local function GetParentGui()
	local ok, hui = pcall(function() return type(gethui) == "function" and gethui() or nil end)
	if ok and hui then return hui end
	local cg = safeService("CoreGui")
	if cg then
		local test = pcall(function()
			local f = Instance.new("Folder")
			f.Name = "_ProjectApexProbe"
			f.Parent = cg
			f:Destroy()
		end)
		if test then return cg end
	end
	if LocalPlayer then
		local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if pg then return pg end
		local okPg, waited = pcall(function() return LocalPlayer:WaitForChild("PlayerGui", 10) end)
		if okPg and waited then return waited end
	end
	return cg or _G
end

-- Cleanup old instances from prior runs
do
	local oldNames = {
		"ProjectApexLoader", "ProjectApexKey", "ProjectApexUI", "ProjectApexKeybinds",
		"ProjectApexNotices", "ProjectApexWM",
		"ApexEngineKey", "ApexEngineUI", "ApexKeybinds", "ApexNotices", "ApexWatermark",
		"ApexMobileUI", "ApexMobileKey", "ApexMobileLoader", "ApexMobileWM",
	}
	local parentGui = GetParentGui()
	for _, n in ipairs(oldNames) do
		pcall(function()
			local old = parentGui:FindFirstChild(n)
			if old then old:Destroy() end
		end)
	end
	pcall(function()
		local oldBlur = Lighting:FindFirstChild("ProjectApexBlur") or Lighting:FindFirstChild("ApexEngineBlur")
		if oldBlur then oldBlur:Destroy() end
	end)
	if type(_env.ProjectApexUnload) == "function" then
		pcall(_env.ProjectApexUnload)
	end
	if type(_env.ApexMobileUnload) == "function" then
		pcall(_env.ApexMobileUnload)
	end
	_unloaded = false
end

_env.project_apex_loaded = true
_env.apexengine_loaded = true
_env.apexengine_mobile_loaded = true

-- ── Game Identity ─────────────────────────────────────────
local GAME_IDS = {}
local GAME_NAME = GAME_IDS[tostring(game.PlaceId)] or "Universal"

-- ── Valuable Materials Theme Presets ──────────────────────
local MATERIAL_ORDER = { "Coal", "Copper", "Iron", "Gold", "Diamond", "Ruby", "Emerald" }

local MATERIAL_THEMES = {
	Coal = {
		Bg      = Color3.fromRGB(10, 10, 12),
		Panel   = Color3.fromRGB(18, 18, 22),
		Card    = Color3.fromRGB(18, 18, 22),
		Border  = Color3.fromRGB(42, 42, 48),
		Accent  = Color3.fromRGB(115, 118, 128),
		Neon    = Color3.fromRGB(145, 148, 160),
		Glow    = Color3.fromRGB(175, 178, 190),
		Text    = Color3.fromRGB(238, 238, 242),
		Dim     = Color3.fromRGB(122, 125, 136),
		On      = Color3.fromRGB(115, 118, 128),
		Off     = Color3.fromRGB(28, 28, 34),
		Success = Color3.fromRGB(80, 220, 120),
		Error   = Color3.fromRGB(235, 75, 85),
	},
	Copper = {
		Bg      = Color3.fromRGB(15, 10, 8),
		Panel   = Color3.fromRGB(26, 17, 13),
		Card    = Color3.fromRGB(26, 17, 13),
		Border  = Color3.fromRGB(68, 42, 30),
		Accent  = Color3.fromRGB(214, 118, 68),
		Neon    = Color3.fromRGB(238, 132, 76),
		Glow    = Color3.fromRGB(255, 158, 104),
		Text    = Color3.fromRGB(248, 241, 236),
		Dim     = Color3.fromRGB(156, 126, 110),
		On      = Color3.fromRGB(214, 118, 68),
		Off     = Color3.fromRGB(42, 27, 20),
		Success = Color3.fromRGB(80, 220, 120),
		Error   = Color3.fromRGB(240, 75, 80),
	},
	Iron = {
		Bg      = Color3.fromRGB(11, 13, 16),
		Panel   = Color3.fromRGB(20, 23, 28),
		Card    = Color3.fromRGB(20, 23, 28),
		Border  = Color3.fromRGB(52, 58, 68),
		Accent  = Color3.fromRGB(168, 180, 196),
		Neon    = Color3.fromRGB(196, 208, 224),
		Glow    = Color3.fromRGB(224, 234, 246),
		Text    = Color3.fromRGB(244, 247, 250),
		Dim     = Color3.fromRGB(130, 138, 150),
		On      = Color3.fromRGB(168, 180, 196),
		Off     = Color3.fromRGB(32, 37, 45),
		Success = Color3.fromRGB(80, 220, 120),
		Error   = Color3.fromRGB(235, 75, 85),
	},
	Gold = {
		Bg      = Color3.fromRGB(16, 13, 7),
		Panel   = Color3.fromRGB(28, 23, 12),
		Card    = Color3.fromRGB(28, 23, 12),
		Border  = Color3.fromRGB(76, 60, 24),
		Accent  = Color3.fromRGB(245, 196, 48),
		Neon    = Color3.fromRGB(255, 210, 56),
		Glow    = Color3.fromRGB(255, 228, 115),
		Text    = Color3.fromRGB(252, 248, 232),
		Dim     = Color3.fromRGB(162, 144, 96),
		On      = Color3.fromRGB(245, 196, 48),
		Off     = Color3.fromRGB(44, 36, 18),
		Success = Color3.fromRGB(80, 220, 120),
		Error   = Color3.fromRGB(240, 75, 80),
	},
	Diamond = {
		Bg      = Color3.fromRGB(8, 14, 18),
		Panel   = Color3.fromRGB(14, 25, 32),
		Card    = Color3.fromRGB(14, 25, 32),
		Border  = Color3.fromRGB(36, 72, 92),
		Accent  = Color3.fromRGB(86, 224, 255),
		Neon    = Color3.fromRGB(110, 234, 255),
		Glow    = Color3.fromRGB(168, 246, 255),
		Text    = Color3.fromRGB(242, 252, 255),
		Dim     = Color3.fromRGB(124, 168, 186),
		On      = Color3.fromRGB(86, 224, 255),
		Off     = Color3.fromRGB(22, 38, 48),
		Success = Color3.fromRGB(80, 220, 120),
		Error   = Color3.fromRGB(240, 75, 80),
	},
	Ruby = {
		Bg      = Color3.fromRGB(14, 8, 10),
		Panel   = Color3.fromRGB(24, 14, 18),
		Card    = Color3.fromRGB(24, 14, 18),
		Border  = Color3.fromRGB(64, 28, 38),
		Accent  = Color3.fromRGB(230, 46, 74),
		Neon    = Color3.fromRGB(255, 42, 76),
		Glow    = Color3.fromRGB(255, 96, 120),
		Text    = Color3.fromRGB(250, 240, 243),
		Dim     = Color3.fromRGB(154, 118, 128),
		On      = Color3.fromRGB(230, 46, 74),
		Off     = Color3.fromRGB(40, 20, 26),
		Success = Color3.fromRGB(80, 220, 120),
		Error   = Color3.fromRGB(255, 65, 80),
	},
	Emerald = {
		Bg      = Color3.fromRGB(8, 15, 11),
		Panel   = Color3.fromRGB(14, 26, 19),
		Card    = Color3.fromRGB(14, 26, 19),
		Border  = Color3.fromRGB(32, 68, 48),
		Accent  = Color3.fromRGB(42, 214, 124),
		Neon    = Color3.fromRGB(52, 242, 142),
		Glow    = Color3.fromRGB(115, 255, 178),
		Text    = Color3.fromRGB(240, 252, 245),
		Dim     = Color3.fromRGB(118, 162, 138),
		On      = Color3.fromRGB(42, 214, 124),
		Off     = Color3.fromRGB(20, 40, 29),
		Success = Color3.fromRGB(52, 242, 142),
		Error   = Color3.fromRGB(240, 75, 80),
	},
}

local T = {}
for k, v in pairs(MATERIAL_THEMES.Ruby) do
	T[k] = v
end

local _themeBindings = {}
local _themeListeners = {}
local CurrentMaterialTheme = "Ruby"

local function bindTheme(inst, prop, token)
	if not inst then return inst end
	_themeBindings[#_themeBindings + 1] = { inst = inst, prop = prop, token = token }
	pcall(function() inst[prop] = T[token] end)
	return inst
end

local function onThemeChanged(fn)
	_themeListeners[#_themeListeners + 1] = fn
end

-- ── UI Helpers ────────────────────────────────────────────
local Mono = Enum.Font.RobotoMono
local MonoBold = Enum.Font.RobotoMono

local function New(cls, props, kids)
	local okInst, o = pcall(Instance.new, cls)
	if not okInst or not o then return nil end
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			pcall(function() o[k] = v end)
		end
	end
	for _, c in ipairs(kids or {}) do
		if c then pcall(function() c.Parent = o end) end
	end
	if props and props.Parent then
		pcall(function() o.Parent = props.Parent end)
	end
	if cls == "ScreenGui" then
		_guis[#_guis + 1] = o
		pcall(function()
			if type(_env._apexProtectGui) == "function" then
				_env._apexProtectGui(o)
			end
		end)
	end
	return o
end

local function Corner(r, p)
	local c = New("UICorner", { CornerRadius = UDim.new(0, r) })
	if c and p then pcall(function() c.Parent = p end) end
	return c
end

local function Tween(o, t, props)
	if not o or not o.Parent then return end
	if t == 0 then
		for k, v in pairs(props) do
			pcall(function() o[k] = v end)
		end
		return
	end
	if TweenService then
		pcall(function()
			TweenService:Create(o, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
		end)
	end
end

-- ── Flags & Widget Registry ───────────────────────────────
local ProjectApex = {
	Flags = {
		ui_theme = "Ruby",
		hide_key = Enum.KeyCode.RightShift,
		m_watermark = true,
		m_keybind_list = true,
		cfg_sel = "default",
		cfg_autoload = false,
		-- ESP
		esp_enabled = false,
		esp_box = true,
		esp_box_col = Color3.new(1, 1, 1),
		esp_name = true,
		esp_name_col = Color3.new(1, 1, 1),
		esp_health = true,
		esp_health_col = Color3.fromRGB(80, 255, 120),
		esp_dist = true,
		esp_tracer = false,
		esp_tracer_col = Color3.fromRGB(0, 180, 255),
		esp_tracer_origin = "Bottom",
		esp_chams = false,
		esp_fill_col = Color3.fromRGB(255, 60, 90),
		esp_outline_col = Color3.new(1, 1, 1),
		esp_fill_opacity = 50,
		esp_maxdist = 1500,
		esp_players = true,
		esp_npcs = true,
		-- Crosshair
		crosshair_enabled = false,
		crosshair_col = Color3.new(1, 1, 1),
		crosshair_gap = 4,
		crosshair_size = 8,
		crosshair_thick = 1,
		-- Silent Aim
		sa_enabled = false,
		sa_wallcheck = true,
		sa_prediction = true,
		sa_hitpart = "Head",
		sa_fov = 600,
		sa_drawfov = false,
		sa_players = true,
		sa_npcs = true,
		-- Aimbot
		ab_enabled = false,
		ab_fov = 150,
		ab_hitpart = "Head",
		ab_wallcheck = false,
	},
	ToggleKey = Enum.KeyCode.RightShift,
}

local Flags = ProjectApex.Flags
local _widgetRegistry = {}

local function setFlag(flagKey, val)
	if not flagKey then return end
	local w = _widgetRegistry[flagKey]
	if w and w.Set then
		w.Set(val)
	else
		Flags[flagKey] = val
	end
end

local function applyMaterialTheme(name)
	local preset = MATERIAL_THEMES[name]
	if not preset then return end
	CurrentMaterialTheme = name
	Flags.ui_theme = name
	for k, v in pairs(preset) do
		T[k] = v
	end
	for i = #_themeBindings, 1, -1 do
		local b = _themeBindings[i]
		if b.inst and b.inst.Parent then
			pcall(function() b.inst[b.prop] = T[b.token] end)
		else
			table.remove(_themeBindings, i)
		end
	end
	for _, fn in ipairs(_themeListeners) do
		pcall(fn, name, T)
	end
end

ProjectApex.ApplyTheme = applyMaterialTheme

-- ── File & Key Helpers ────────────────────────────────────
local KEY_FILE         = "ProjectApex/key.dat"
local HWID_FILE        = "ProjectApex/hwid.dat"
local LEGACY_KEY_FILE  = "ApexEngine/key.dat"
local LEGACY_HWID_FILE = "ApexEngine/hwid.dat"
local KEYS_URL         = "https://raw.githubusercontent.com/newdev27/ApexEngine/main/Apex%20Engine/keys.json"
local SALT             = "AX_br27_$3cr3t_2k25"
local CHARS            = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
local DISCORD_INVITE   = "discord.gg/Uu5rUyfjS"

local TIER_LABELS = {
	MN = "30 Minutes",
	HR = "1 Hour",
	DY = "1 Day",
	FR = "Trial",
	WK = "7 Days",
	MO = "1 Month",
	YR = "1 Year",
	LT = "Lifetime",
}

local ActiveKeyInfo = {
	key = "APEX-DEMO-KEY",
	tier = "LT",
	tierLabel = "Lifetime",
	expiresAt = nil,
}

local function getHWID()
	local ok, id = pcall(function() return tostring(game:GetService("RbxAnalyticsService"):GetClientId()) end)
	local uid = (LocalPlayer and LocalPlayer.UserId) or 0
	return (ok and id or "unknown") .. "_" .. tostring(uid)
end

local function ensureFolderTree(filePath)
	if type(makefolder) ~= "function" then return end
	local clean = tostring(filePath):gsub("\\", "/")
	local parts = {}
	for part in clean:gmatch("[^/]+") do
		parts[#parts + 1] = part
	end
	local cur = ""
	for i = 1, #parts - 1 do
		cur = (cur == "") and parts[i] or (cur .. "/" .. parts[i])
		local exists = false
		if type(isfolder) == "function" then
			local okF, isF = pcall(isfolder, cur)
			exists = okF and isF == true
		end
		if not exists then
			pcall(makefolder, cur)
		end
	end
end

local function readFile(p)
	if type(readfile) ~= "function" then return nil end
	local exists = true
	if type(isfile) == "function" then
		local okEx, ex = pcall(isfile, p)
		exists = okEx and ex == true
	end
	if not exists then return nil end
	local ok, d = pcall(readfile, p)
	return (ok and type(d) == "string") and d or nil
end

local function writeFile(p, d)
	if type(writefile) ~= "function" then return false end
	ensureFolderTree(p)
	local ok = pcall(writefile, p, d)
	return ok == true
end

local function validFormat(k)
	return k ~= nil and type(k) == "string"
		and k:match("^APEX%-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]%-[A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9][A-Z0-9]%-[A-Z0-9][A-Z0-9]$") ~= nil
end

local function verifyChecksum(k)
	local body = k:sub(1, -4)
	local exp = k:sub(-2)
	local hash = 5381
	local str = body .. SALT
	for i = 1, #str do
		hash = ((hash * 33) + string.byte(str, i)) % 1048576
	end
	local c1 = CHARS:sub((hash % #CHARS) + 1, (hash % #CHARS) + 1)
	local c2 = CHARS:sub((math.floor(hash / #CHARS) % #CHARS) + 1, (math.floor(hash / #CHARS) % #CHARS) + 1)
	return (c1 .. c2) == exp
end

local function fetchKeys()
	local url = KEYS_URL .. "?t=" .. tostring(os.time())
	local raw = nil
	local hasHttpGet, httpGetFn = pcall(function() return game.HttpGet end)
	if hasHttpGet and type(httpGetFn) == "function" then
		local ok, out = pcall(function() return game:HttpGet(url) end)
		if ok and type(out) == "string" then raw = out end
	elseif type(request) == "function" then
		local ok, resp = pcall(function() return request({ Url = url, Method = "GET" }) end)
		if ok and type(resp) == "table" and type(resp.Body) == "string" then raw = resp.Body end
	elseif type(http_request) == "function" then
		local ok, resp = pcall(function() return http_request({ Url = url, Method = "GET" }) end)
		if ok and type(resp) == "table" and type(resp.Body) == "string" then raw = resp.Body end
	end
	if not raw or raw == "" then return nil end
	local ok, res = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(res) == "table" and type(res.keys) == "table" then
		return res.keys
	end
	return nil
end

local function isExpired(entry)
	if entry.expires_at == nil or entry.expires_at == false then return false end
	return os.time() > entry.expires_at
end

local function resolveTierLabel(k, entry)
	if entry and type(entry.tier) == "string" and entry.tier ~= "" then
		return TIER_LABELS[entry.tier:upper()] or entry.tier
	end
	local code = tostring(k or ""):sub(6, 7):upper()
	return TIER_LABELS[code] or "Standard"
end

local function JoinDiscord()
	local code = DISCORD_INVITE:match("discord%.gg/([%w]+)") or DISCORD_INVITE
	local copy = setclipboard or toclipboard
	if copy then pcall(copy, "https://discord.gg/" .. code) end
	local req = request or (syn and syn.request) or (http and http.request)
	if req then
		pcall(req, {
			Url = "http://127.0.0.1:6463/rpc?v=1",
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json", ["Origin"] = "https://discord.com" },
			Body = HttpService:JSONEncode({ cmd = "INVITE_BROWSER", args = { code = code }, nonce = HttpService:GenerateGUID(false) }),
			Timeout = 2,
		})
	end
end

local function validateKey(inputKey)
	inputKey = tostring(inputKey or ""):upper():gsub("%s+", "")
	if inputKey == "" then
		return false, "Enter a key first."
	end
	if not validFormat(inputKey) then
		return false, "Invalid format (APEX-XXXXXX-XXXXXX-XX)."
	end
	local code = inputKey:sub(6, 7)
	if not TIER_LABELS[code] then
		return false, "Unknown key duration code."
	end
	if not verifyChecksum(inputKey) then
		return false, "Invalid key checksum."
	end

	local keys = fetchKeys()
	if not keys then
		return false, "Could not reach key server."
	end

	local entry = keys[inputKey]
	if not entry then
		return false, "Key not found."
	end
	if entry.blocked then
		return false, "This key has been revoked."
	end
	if isExpired(entry) then
		return false, "Key expired. Renew at " .. DISCORD_INVITE
	end

	local hwid = getHWID()
	if entry.hwid ~= nil and entry.hwid ~= "" and entry.hwid ~= hwid then
		return false, "HWID mismatch (locked to another device)."
	end

	writeFile(KEY_FILE, inputKey)
	writeFile(HWID_FILE, hwid)
	return true, "OK", {
		key = inputKey,
		tier = (entry.tier or code):upper(),
		tierLabel = resolveTierLabel(inputKey, entry),
		expiresAt = entry.expires_at,
	}
end

-- ══════════════════════════════════════════════════════════
-- 1. LOADING SCREEN (Fast & Non-Blocking)
-- ══════════════════════════════════════════════════════════
do
	local loadGui = New("ScreenGui", {
		Name = "ProjectApexLoader",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 1000,
		ZIndexBehavior = Enum.ZIndexBehavior.Global,
		Parent = GetParentGui(),
	})

	local backdrop = New("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = loadGui,
	})

	local loadBox = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(sc(320), sc(172)),
		BackgroundColor3 = T.Bg,
		BorderSizePixel = 0,
		ZIndex = 2,
		Parent = loadGui,
	})
	Corner(sc(4), loadBox)
	New("UIStroke", {
		Color = T.Border,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = loadBox,
	})

	local titleRow = New("Frame", {
		Size = UDim2.new(1, -sc(24), 0, sc(22)),
		Position = UDim2.fromOffset(sc(12), sc(12)),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = loadBox,
	})
	local lApex = New("TextLabel", {
		Text = "Project Apex",
		BackgroundTransparency = 1,
		Font = MonoBold,
		TextSize = sc(13),
		TextColor3 = T.Neon,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromOffset(0, 0),
		Size = UDim2.new(0, 0, 1, 0),
		ZIndex = 3,
		Parent = titleRow,
	})
	local lSub = New("TextLabel", {
		Text = " | Loader",
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(11),
		TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		AutomaticSize = Enum.AutomaticSize.X,
		Position = UDim2.fromOffset(sc(96), 0),
		Size = UDim2.new(0, 0, 1, 0),
		ZIndex = 3,
		Parent = titleRow,
	})
	task.defer(function()
		if lApex and lSub then
			lSub.Position = UDim2.fromOffset(lApex.TextBounds.X, 0)
		end
	end)

	New("Frame", {
		Size = UDim2.new(1, -sc(24), 0, 1),
		Position = UDim2.fromOffset(sc(12), sc(38)),
		BackgroundColor3 = T.Border,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = loadBox,
	})

	local initLabel = New("TextLabel", {
		Text = "Initializing",
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(11),
		TextColor3 = T.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(sc(12), sc(48)),
		Size = UDim2.new(1, -sc(64), 0, sc(16)),
		ZIndex = 3,
		Parent = loadBox,
	})

	local pctLabel = New("TextLabel", {
		Text = "0%",
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(11),
		TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -sc(52), 0, sc(48)),
		Size = UDim2.fromOffset(sc(40), sc(16)),
		ZIndex = 3,
		Parent = loadBox,
	})

	local barBg = New("Frame", {
		Position = UDim2.fromOffset(sc(12), sc(70)),
		Size = UDim2.new(1, -sc(24), 0, sc(10)),
		BackgroundColor3 = T.Panel,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = loadBox,
	})
	Corner(sc(3), barBg)
	New("UIStroke", {
		Color = T.Border,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = barBg,
	})

	local barFill = New("Frame", {
		Size = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = T.Neon,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = barBg,
	})
	Corner(sc(3), barFill)

	local detailLabel = New("TextLabel", {
		Text = "Preparing Project Apex UI framework...",
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(sc(12), sc(90)),
		Size = UDim2.new(1, -sc(24), 0, sc(24)),
		ZIndex = 3,
		Parent = loadBox,
	})

	local steps = {
		{ p = 0.35, txt = "Initializing", sub = "Checking environment..." },
		{ p = 0.70, txt = "Initializing", sub = "Loading UI framework..." },
		{ p = 1.00, txt = "Complete",     sub = "Ready." },
	}

	for _, st in ipairs(steps) do
		initLabel.Text = st.txt
		detailLabel.Text = st.sub
		pctLabel.Text = tostring(math.floor(st.p * 100)) .. "%"
		Tween(barFill, 0.12, { Size = UDim2.new(st.p, 0, 1, 0) })
		task.wait(0.12)
	end

	Tween(backdrop, 0.12, { BackgroundTransparency = 1 })
	task.wait(0.12)
	loadGui:Destroy()
end

-- ══════════════════════════════════════════════════════════
-- 2. KEY SYSTEM & VALIDATION UI
-- ══════════════════════════════════════════════════════════
do
	local authed = false
	local savedKey = readFile(KEY_FILE) or readFile(LEGACY_KEY_FILE)
	local savedHwid = readFile(HWID_FILE) or readFile(LEGACY_HWID_FILE)
	if savedKey and savedKey ~= "" and savedHwid == getHWID() then
		local ok, _, info = validateKey(savedKey)
		if ok and info then
			ActiveKeyInfo = info
			authed = true
		end
	end

	-- If we have a saved key but authed failed (server hiccup), auto-retry with countdown UI
	if not authed and savedKey and savedKey ~= "" then
		local done = false
		local kg = New("ScreenGui", {
			Name = "ProjectApexKey",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 999,
			ZIndexBehavior = Enum.ZIndexBehavior.Global,
			Parent = GetParentGui(),
		})
		New("Frame", { Size=UDim2.fromScale(1,1), BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.45, BorderSizePixel=0, ZIndex=1, Parent=kg })
		local win = New("Frame", {
			AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5),
			Size=UDim2.fromOffset(sc(320),sc(100)),
			BackgroundColor3=T.Bg, BorderSizePixel=0, ZIndex=2, Parent=kg,
		})
		Corner(sc(4), win)
		New("UIStroke", { Color=T.Border, Thickness=1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=win })
		New("TextLabel", {
			Text="Project Apex  |  Key Validation",
			BackgroundTransparency=1, Font=MonoBold, TextSize=sc(12), TextColor3=T.Neon,
			TextXAlignment=Enum.TextXAlignment.Left,
			Position=UDim2.fromOffset(sc(12),sc(10)), Size=UDim2.new(1,-sc(24),0,sc(20)),
			ZIndex=3, Parent=win,
		})
		New("Frame", { Size=UDim2.new(1,-sc(24),0,1), Position=UDim2.fromOffset(sc(12),sc(33)), BackgroundColor3=T.Border, BorderSizePixel=0, ZIndex=3, Parent=win })
		local statusLbl = New("TextLabel", {
			Text="Saved key found. Signing in...",
			BackgroundTransparency=1, Font=Mono, TextSize=sc(10), TextColor3=T.Dim,
			TextXAlignment=Enum.TextXAlignment.Left,
			Position=UDim2.fromOffset(sc(12),sc(42)), Size=UDim2.new(1,-sc(24),0,sc(16)),
			ZIndex=3, Parent=win,
		})
		local skipBtn = New("TextButton", {
			Text="Enter Key Manually",
			BackgroundColor3=T.Panel, AutoButtonColor=false, Font=Mono, TextSize=sc(10), TextColor3=T.Dim,
			Size=UDim2.new(1,-sc(24),0,sc(26)), Position=UDim2.fromOffset(sc(12),sc(64)),
			ZIndex=3, Parent=win,
		})
		Corner(sc(3), skipBtn)
		New("UIStroke", { Color=T.Border, Thickness=1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border, Parent=skipBtn })

		local skipped = false
		skipBtn.Activated:Connect(function() skipped = true end)

		-- 3-second countdown then auto-verify
		for i = 3, 1, -1 do
			if skipped then break end
			statusLbl.Text = "Saved key found. Signing in... (" .. i .. ")"
			task.wait(1)
		end

		if not skipped then
			statusLbl.Text = "Validating key..."
			statusLbl.TextColor3 = T.Dim
			local ok, _, info = validateKey(savedKey)
			if ok and info then
				ActiveKeyInfo = info
				statusLbl.Text = "Authenticated (" .. tostring(info.tierLabel) .. ")"
				statusLbl.TextColor3 = T.Success
				task.wait(0.3)
				kg:Destroy()
				authed = true
				done = true
			else
				statusLbl.Text = "Auto-sign-in failed. Enter key manually."
				statusLbl.TextColor3 = T.Error
				skipped = true  -- fall through to manual UI
			end
		end

		if not done then
			kg:Destroy()
		end
	end

	if not authed then
		local done = false
		local kg = New("ScreenGui", {
			Name = "ProjectApexKey",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,
			DisplayOrder = 999,
			ZIndexBehavior = Enum.ZIndexBehavior.Global,
			Parent = GetParentGui(),
		})

		New("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = kg,
		})

		local win = New("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(sc(320), sc(186)),
			BackgroundColor3 = T.Bg,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = kg,
		})
		Corner(sc(4), win)
		New("UIStroke", {
			Color = T.Border,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = win,
		})

		local kHeader = New("Frame", {
			Size = UDim2.new(1, 0, 0, sc(33)),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = win,
		})

		local kApex = New("TextLabel", {
			Text = "Project Apex",
			BackgroundTransparency = 1,
			Font = MonoBold,
			TextSize = sc(13),
			TextColor3 = T.Neon,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.fromOffset(sc(12), sc(10)),
			Size = UDim2.new(0, 0, 0, sc(20)),
			ZIndex = 3,
			Parent = kHeader,
		})

		local kMob = New("TextLabel", {
			Text = " | Key Validation",
			BackgroundTransparency = 1,
			Font = Mono,
			TextSize = sc(11),
			TextColor3 = T.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.X,
			Position = UDim2.fromOffset(sc(104), sc(10)),
			Size = UDim2.new(0, 0, 0, sc(20)),
			ZIndex = 3,
			Parent = kHeader,
		})

		task.defer(function()
			if kApex and kMob then
				kMob.Position = UDim2.fromOffset(sc(12) + kApex.TextBounds.X, sc(10))
			end
		end)

		do
			local dragging, dragStart, winStart
			kHeader.InputBegan:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
					dragging = true
					dragStart = i.Position
					winStart = win.Position
				end
			end)
			local c1 = UserInputService.InputChanged:Connect(function(i)
				if not dragging then return end
				if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
					local d = i.Position - dragStart
					win.Position = UDim2.new(winStart.X.Scale, winStart.X.Offset + d.X, winStart.Y.Scale, winStart.Y.Offset + d.Y)
				end
			end)
			local c2 = UserInputService.InputEnded:Connect(function(i)
				if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
					dragging = false
				end
			end)
			kg.Destroying:Connect(function()
				c1:Disconnect()
				c2:Disconnect()
			end)
		end

		New("Frame", {
			Size = UDim2.new(1, -sc(24), 0, 1),
			Position = UDim2.fromOffset(sc(12), sc(33)),
			BackgroundColor3 = T.Border,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = win,
		})

		local box = New("TextBox", {
			BackgroundColor3 = T.Panel,
			BorderSizePixel = 0,
			ClearTextOnFocus = false,
			Font = Mono,
			TextSize = sc(11),
			PlaceholderText = "APEX-XXXXXX-XXXXXX-XX",
			PlaceholderColor3 = T.Dim,
			Text = (savedKey and savedKey ~= "") and savedKey or "",
			TextColor3 = T.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Size = UDim2.new(1, -sc(24), 0, sc(34)),
			Position = UDim2.fromOffset(sc(12), sc(44)),
			ZIndex = 3,
			Parent = win,
		})
		Corner(sc(3), box)
		local boxStroke = New("UIStroke", {
			Color = T.Border,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = box,
		})
		New("UIPadding", { PaddingLeft = UDim.new(0, sc(8)), PaddingRight = UDim.new(0, sc(8)), Parent = box })

		box.Focused:Connect(function()
			Tween(boxStroke, 0.12, { Color = T.Accent })
		end)
		box.FocusLost:Connect(function()
			Tween(boxStroke, 0.12, { Color = T.Border })
		end)

		local statusLbl = New("TextLabel", {
			BackgroundTransparency = 1,
			Font = Mono,
			TextSize = sc(10),
			TextColor3 = T.Dim,
			Text = "Enter your access key to continue.",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, -sc(24), 0, sc(16)),
			Position = UDim2.fromOffset(sc(12), sc(84)),
			ZIndex = 3,
			Parent = win,
		})

		local submitBtn = New("TextButton", {
			BackgroundColor3 = T.Accent,
			AutoButtonColor = false,
			Text = "Verify Key",
			Font = MonoBold,
			TextSize = sc(11),
			TextColor3 = T.Text,
			Size = UDim2.new(0.46, -sc(10), 0, sc(32)),
			Position = UDim2.fromOffset(sc(12), sc(110)),
			ZIndex = 3,
			Parent = win,
		})
		Corner(sc(3), submitBtn)

		local getKeyBtn = New("TextButton", {
			BackgroundColor3 = T.Panel,
			AutoButtonColor = false,
			Text = "Get Key",
			Font = Mono,
			TextSize = sc(11),
			TextColor3 = T.Text,
			Size = UDim2.new(0.28, -sc(6), 0, sc(32)),
			Position = UDim2.new(0.46, sc(6), 0, sc(110)),
			ZIndex = 3,
			Parent = win,
		})
		Corner(sc(3), getKeyBtn)
		New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = getKeyBtn })

		local clearBtn = New("TextButton", {
			BackgroundColor3 = T.Panel,
			AutoButtonColor = false,
			Text = "Clear",
			Font = Mono,
			TextSize = sc(11),
			TextColor3 = T.Dim,
			Size = UDim2.new(0.26, -sc(10), 0, sc(32)),
			Position = UDim2.new(0.74, sc(4), 0, sc(110)),
			ZIndex = 3,
			Parent = win,
		})
		Corner(sc(3), clearBtn)
		New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = clearBtn })

		local discordFooter = New("TextButton", {
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Text = DISCORD_INVITE .. "  (Click to copy)",
			Font = Mono,
			TextSize = sc(9),
			TextColor3 = T.Dim,
			Size = UDim2.new(1, -sc(24), 0, sc(16)),
			Position = UDim2.fromOffset(sc(12), sc(152)),
			ZIndex = 3,
			Parent = win,
		})
		discordFooter.Activated:Connect(function()
			task.spawn(JoinDiscord)
			discordFooter.Text = "Discord invite copied to clipboard!"
			discordFooter.TextColor3 = T.Accent
			task.delay(2, function()
				if discordFooter and discordFooter.Parent then
					discordFooter.Text = DISCORD_INVITE .. "  (Click to copy)"
					discordFooter.TextColor3 = T.Dim
				end
			end)
		end)

		local function completeAuth(info)
			ActiveKeyInfo = info
			statusLbl.Text = "Authenticated (" .. tostring(info.tierLabel) .. ")"
			statusLbl.TextColor3 = T.Success
			task.delay(0.2, function()
				kg:Destroy()
				done = true
			end)
		end

		local submitting = false
		local function doVerify()
			if submitting then return end
			local rawKey = box.Text:match("^%s*(.-)%s*$")
			submitting = true
			statusLbl.Text = "Validating key..."
			statusLbl.TextColor3 = T.Dim
			task.spawn(function()
				local ok, msg, info = validateKey(rawKey)
				if ok and info then
					completeAuth(info)
				else
					statusLbl.Text = msg or "Invalid key."
					statusLbl.TextColor3 = T.Error
					local orig = win.Position
					for _, ox in ipairs({ -5, 5, -3, 3, 0 }) do
						win.Position = UDim2.new(orig.X.Scale, orig.X.Offset + ox, orig.Y.Scale, orig.Y.Offset)
						task.wait(0.03)
					end
					submitting = false
				end
			end)
		end

		submitBtn.Activated:Connect(doVerify)
		box.FocusLost:Connect(function(enter)
			if enter then doVerify() end
		end)
		getKeyBtn.Activated:Connect(function()
			task.spawn(JoinDiscord)
			statusLbl.Text = "Discord link copied! Get your key there."
			statusLbl.TextColor3 = T.Accent
		end)
		clearBtn.Activated:Connect(function()
			box.Text = ""
			statusLbl.Text = "Cleared."
			statusLbl.TextColor3 = T.Dim
		end)

		repeat task.wait(0.05) until done
	end
end

-- ══════════════════════════════════════════════════════════
-- 3. MAIN PORTRAIT UI
-- ══════════════════════════════════════════════════════════
local rootGui = New("ScreenGui", {
	Name = "ProjectApexUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Global,
	Parent = GetParentGui(),
})

local PANEL_W, PANEL_H = 380, 540
local panel = New("Frame", {
	Name = "ProjectApexPanel",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(PANEL_W, PANEL_H),
	BackgroundColor3 = T.Bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 10,
	Visible = true,
	Parent = rootGui,
})
bindTheme(panel, "BackgroundColor3", "Bg")
Corner(sc(4), panel)
local panelStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = panel })
bindTheme(panelStroke, "Color", "Border")

local panelScale = New("UIScale", { Parent = panel })
do
	local function updateScale()
		local cam = workspace.CurrentCamera
		if not cam then return end
		local v = cam.ViewportSize
		local s = math.min((v.X - 20) / PANEL_W, (v.Y - 20) / PANEL_H, 1.15)
		panelScale.Scale = math.max(0.55, s)
	end
	updateScale()
	local cam = workspace.CurrentCamera
	if cam then
		trackConnection(cam:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
	end
end

-- PC Toggle Keybind (RightShift default, customizable in Config tab)
trackConnection(UserInputService.InputBegan:Connect(function(input, gp)
	if _unloaded then return end
	if gp or UserInputService:GetFocusedTextBox() then return end
	if input.KeyCode == ProjectApex.ToggleKey then
		panel.Visible = not panel.Visible
	end
end))

-- Top Bar
local TOP = sc(28)
local topBar = New("Frame", {
	Size = UDim2.new(1, 0, 0, TOP),
	BackgroundColor3 = T.Bg,
	BorderSizePixel = 0,
	ZIndex = 11,
	Parent = panel,
})
bindTheme(topBar, "BackgroundColor3", "Bg")

local topLine = New("Frame", {
	Size = UDim2.new(1, 0, 0, 1),
	Position = UDim2.new(0, 0, 1, -1),
	BackgroundColor3 = T.Border,
	BorderSizePixel = 0,
	ZIndex = 12,
	Parent = topBar,
})
bindTheme(topLine, "BackgroundColor3", "Border")

local titleApex = New("TextLabel", {
	Text = "Project Apex",
	BackgroundTransparency = 1,
	Font = MonoBold,
	TextSize = sc(12),
	TextColor3 = T.Neon,
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.new(0, 0, 0, TOP),
	Position = UDim2.fromOffset(sc(10), 0),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Center,
	ZIndex = 12,
	Parent = topBar,
})
bindTheme(titleApex, "TextColor3", "Neon")

local titleSub = New("TextLabel", {
	Text = " | UI Framework",
	BackgroundTransparency = 1,
	Font = Mono,
	TextSize = sc(10),
	TextColor3 = T.Dim,
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.new(0, 0, 0, TOP),
	Position = UDim2.fromOffset(sc(98), 0),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Center,
	ZIndex = 12,
	Parent = topBar,
})
bindTheme(titleSub, "TextColor3", "Dim")

local themeBadge = New("TextLabel", {
	Text = "[" .. CurrentMaterialTheme:upper() .. "]",
	BackgroundTransparency = 1,
	Font = MonoBold,
	TextSize = sc(9),
	TextColor3 = T.Accent,
	AutomaticSize = Enum.AutomaticSize.X,
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.new(1, -sc(10), 0.5, 0),
	Size = UDim2.new(0, 0, 0, sc(16)),
	TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 12,
	Parent = topBar,
})
bindTheme(themeBadge, "TextColor3", "Accent")
onThemeChanged(function(name)
	if themeBadge and themeBadge.Parent then
		themeBadge.Text = "[" .. tostring(name):upper() .. "]"
	end
end)

task.defer(function()
	if titleApex and titleSub then
		titleSub.Position = UDim2.fromOffset(sc(10) + titleApex.TextBounds.X, 0)
	end
end)

trackConnection(titleApex:GetPropertyChangedSignal("TextBounds"):Connect(function()
	if titleSub then
		titleSub.Position = UDim2.fromOffset(sc(10) + titleApex.TextBounds.X, 0)
	end
end))

-- Drag Portrait Window
do
	local dragging, dragStart, panStart
	topBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = i.Position
			panStart = panel.Position
		end
	end)
	trackConnection(UserInputService.InputChanged:Connect(function(i)
		if not dragging then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			local d = i.Position - dragStart
			panel.Position = UDim2.new(panStart.X.Scale, panStart.X.Offset + d.X, panStart.Y.Scale, panStart.Y.Offset + d.Y)
		end
	end))
	trackConnection(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
end

-- Navigation Tabs
local TAB_NAMES = { "Stats", "Combat", "Visual", "World", "Player", "Config" }
local TAB_H = sc(24)
local tabBar = New("Frame", {
	Size = UDim2.new(1, 0, 0, TAB_H),
	Position = UDim2.fromOffset(0, TOP),
	BackgroundColor3 = T.Bg,
	BorderSizePixel = 0,
	ZIndex = 11,
	Parent = panel,
})
bindTheme(tabBar, "BackgroundColor3", "Bg")

local tabBottomLine = New("Frame", {
	Size = UDim2.new(1, 0, 0, 1),
	Position = UDim2.new(0, 0, 1, -1),
	BackgroundColor3 = T.Border,
	BorderSizePixel = 0,
	ZIndex = 12,
	Parent = tabBar,
})
bindTheme(tabBottomLine, "BackgroundColor3", "Border")

local tabScroll = New("ScrollingFrame", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 0,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.X,
	ScrollingDirection = Enum.ScrollingDirection.X,
	Parent = tabBar,
})
New("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 0),
	Parent = tabScroll,
})

-- Portrait Single-Column Scroll Container
local FOOTER_H = sc(26)
local BODY_TOP = TOP + TAB_H + sc(6)
local BODY_PAD = sc(6)

local portraitScroll = New("ScrollingFrame", {
	Size = UDim2.new(1, -BODY_PAD * 2, 1, -BODY_TOP - FOOTER_H - sc(4)),
	Position = UDim2.fromOffset(BODY_PAD, BODY_TOP),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = sc(2),
	ScrollBarImageColor3 = T.Accent,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollingDirection = Enum.ScrollingDirection.Y,
	ZIndex = 11,
	Parent = panel,
})
bindTheme(portraitScroll, "ScrollBarImageColor3", "Accent")
New("UIListLayout", { Padding = UDim.new(0, sc(6)), SortOrder = Enum.SortOrder.LayoutOrder, Parent = portraitScroll })
New("UIPadding", { PaddingBottom = UDim.new(0, sc(8)), PaddingRight = UDim.new(0, sc(3)), Parent = portraitScroll })

-- Portrait Bottom User & License Footer
local footerBar = New("Frame", {
	Size = UDim2.new(1, 0, 0, FOOTER_H),
	Position = UDim2.new(0, 0, 1, -FOOTER_H),
	BackgroundColor3 = T.Panel,
	BorderSizePixel = 0,
	ZIndex = 11,
	Parent = panel,
})
bindTheme(footerBar, "BackgroundColor3", "Panel")
local footerTopLine = New("Frame", {
	Size = UDim2.new(1, 0, 0, 1),
	Position = UDim2.fromOffset(0, 0),
	BackgroundColor3 = T.Border,
	BorderSizePixel = 0,
	ZIndex = 12,
	Parent = footerBar,
})
bindTheme(footerTopLine, "BackgroundColor3", "Border")

local footerUser = New("TextLabel", {
	Text = (LocalPlayer and LocalPlayer.DisplayName or "User") .. "  |  " .. GAME_NAME,
	BackgroundTransparency = 1,
	Font = Mono,
	TextSize = sc(9),
	TextColor3 = T.Dim,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Position = UDim2.fromOffset(sc(8), 0),
	Size = UDim2.new(0.62, -sc(8), 1, 0),
	ZIndex = 12,
	Parent = footerBar,
})
bindTheme(footerUser, "TextColor3", "Dim")

local footerLic = New("TextLabel", {
	Text = "License: " .. tostring(ActiveKeyInfo.tierLabel or "Lifetime"),
	BackgroundTransparency = 1,
	Font = MonoBold,
	TextSize = sc(9),
	TextColor3 = T.Accent,
	TextXAlignment = Enum.TextXAlignment.Right,
	TextTruncate = Enum.TextTruncate.AtEnd,
	Position = UDim2.new(0.62, 0, 0, 0),
	Size = UDim2.new(0.38, -sc(8), 1, 0),
	ZIndex = 12,
	Parent = footerBar,
})
bindTheme(footerLic, "TextColor3", "Accent")

-- Live license countdown updater (1s interval)
do
	local function updateLicFooter()
		local expiresAt = ActiveKeyInfo.expiresAt
		local tier = (ActiveKeyInfo.tier or "LT"):upper()
		if tier == "LT" then
			footerLic.Text = "License: Lifetime"
		elseif tier == "FR" then
			footerLic.Text = "License: Trial"
		elseif expiresAt and type(expiresAt) == "number" then
			local left = math.max(0, expiresAt - os.time())
			if left == 0 then
				footerLic.Text = "License: Expired"
				footerLic.TextColor3 = T.Error
				return
			end
			local d = math.floor(left / 86400)
			local h = math.floor((left % 86400) / 3600)
			local m = math.floor((left % 3600) / 60)
			local s = left % 60
			if d > 0 then footerLic.Text = string.format("Lic: %dd %dh", d, h)
			elseif h > 0 then footerLic.Text = string.format("Lic: %dh %dm", h, m)
			else footerLic.Text = string.format("Lic: %dm %ds", m, s) end
		else
			footerLic.Text = "License: " .. tostring(ActiveKeyInfo.tierLabel or tier)
		end
	end
	updateLicFooter()
	local _licTick = 0
	trackConnection(RunService.Heartbeat:Connect(function(dt)
		if _unloaded then return end
		_licTick += dt
		if _licTick < 1 then return end
		_licTick = 0
		updateLicFooter()
	end))
end

-- ── Portrait Component Builders ───────────────────────────
local tabCards = {}
local tabBtns = {}
local tabUnderline = {}
local activeTabName = "Stats"
local recTab, recSection
local _order = 0
local function nO() _order += 1; return _order end

local _dynamicRefreshers = {}
local function registerDynamicRefresh(fn)
	_dynamicRefreshers[#_dynamicRefreshers + 1] = fn
end
onThemeChanged(function()
	for _, fn in ipairs(_dynamicRefreshers) do
		pcall(fn)
	end
end)

local function showTab(name)
	activeTabName = name
	portraitScroll.CanvasPosition = Vector2.new(0, 0)
	for tname, cards in pairs(tabCards) do
		local vis = (tname == name)
		for _, c in ipairs(cards) do
			c.Visible = vis
		end
	end
	for n, b in pairs(tabBtns) do
		local on = (n == name)
		b.TextColor3 = on and T.Accent or T.Dim
		tabUnderline[n].Visible = on
	end
end

onThemeChanged(function()
	for n, b in pairs(tabBtns) do
		local on = (n == activeTabName)
		b.TextColor3 = on and T.Accent or T.Dim
		tabUnderline[n].BackgroundColor3 = T.Accent
	end
end)

local function makeSection(title)
	local card = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = T.Panel,
		BorderSizePixel = 0,
		LayoutOrder = nO(),
		ZIndex = 12,
		Parent = portraitScroll,
	})
	bindTheme(card, "BackgroundColor3", "Panel")
	Corner(sc(3), card)
	local st = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
	bindTheme(st, "Color", "Border")
	New("UIPadding", {
		PaddingTop = UDim.new(0, sc(7)),
		PaddingBottom = UDim.new(0, sc(7)),
		PaddingLeft = UDim.new(0, sc(9)),
		PaddingRight = UDim.new(0, sc(9)),
		Parent = card,
	})
	New("UIListLayout", { Padding = UDim.new(0, sc(5)), SortOrder = Enum.SortOrder.LayoutOrder, Parent = card })

	local head = New("Frame", {
		Size = UDim2.new(1, 0, 0, sc(15)),
		BackgroundTransparency = 1,
		LayoutOrder = 0,
		ZIndex = 13,
		Parent = card,
	})
	local headLbl = New("TextLabel", {
		Text = (title or ""):upper(),
		BackgroundTransparency = 1,
		Font = MonoBold,
		TextSize = sc(9),
		TextColor3 = T.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromScale(1, 1),
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = head,
	})
	bindTheme(headLbl, "TextColor3", "Accent")

	local headLine = New("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = T.Border,
		BorderSizePixel = 0,
		Parent = head,
	})
	bindTheme(headLine, "BackgroundColor3", "Border")

	recSection = card
	if recTab then
		tabCards[recTab][#tabCards[recTab] + 1] = card
	end
	return card
end

local function makeRow(h)
	return New("Frame", {
		Size = UDim2.new(1, 0, 0, h or sc(20)),
		BackgroundTransparency = 1,
		LayoutOrder = nO(),
		ZIndex = 13,
		Parent = recSection,
	})
end

local function makeSep()
	local r = makeRow(sc(4))
	local line = New("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = T.Border,
		BorderSizePixel = 0,
		Parent = r,
	})
	bindTheme(line, "BackgroundColor3", "Border")
	return r
end

local function makeInfoLabel(text)
	local r = makeRow(sc(16))
	local l = New("TextLabel", {
		Text = tostring(text or ""),
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(9),
		TextColor3 = T.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 14,
		Parent = r,
	})
	bindTheme(l, "TextColor3", "Dim")
	return l
end

local function makeStatLabel(prefix, initial)
	local row = makeRow(sc(18))
	local pLbl = New("TextLabel", {
		Text = (prefix or "") .. ":",
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Dim,
		TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.fromOffset(sc(110), sc(18)),
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(pLbl, "TextColor3", "Dim")

	local val = New("TextLabel", {
		Text = tostring(initial or ""),
		BackgroundTransparency = 1,
		Font = MonoBold,
		TextSize = sc(10),
		TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Right,
		Size = UDim2.new(1, -sc(112), 0, sc(18)),
		Position = UDim2.fromOffset(sc(112), 0),
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(val, "TextColor3", "Text")
	return {
		Set = function(s) if val and val.Parent then val.Text = tostring(s) end end,
		Get = function() return val.Text end,
	}
end

local function makeToggle(label, flagKey, onChanged)
	local state = (Flags[flagKey] == true)
	local row = makeRow(sc(20))
	local lbl = New("TextLabel", {
		Text = label,
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = state and T.Text or T.Dim,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -sc(22), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 14,
		Parent = row,
	})
	local box = New("Frame", {
		Size = UDim2.fromOffset(sc(13), sc(13)),
		Position = UDim2.new(1, -sc(13), 0.5, -sc(6.5)),
		BackgroundColor3 = state and T.Accent or T.Bg,
		BorderSizePixel = 0,
		ZIndex = 14,
		Parent = row,
	})
	Corner(sc(2), box)
	local boxStroke = New("UIStroke", {
		Color = state and T.Accent or T.Border,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = box,
	})
	local mark = New("TextLabel", {
		Text = state and "✓" or "",
		BackgroundTransparency = 1,
		Font = MonoBold,
		TextSize = sc(9),
		TextColor3 = T.Bg,
		Size = UDim2.fromScale(1, 1),
		TextYAlignment = Enum.TextYAlignment.Center,
		Parent = box,
	})
	local hit = New("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 20,
		Parent = row,
	})

	local function refreshVisual()
		lbl.TextColor3 = state and T.Text or T.Dim
		box.BackgroundColor3 = state and T.Accent or T.Bg
		boxStroke.Color = state and T.Accent or T.Border
		mark.TextColor3 = (CurrentMaterialTheme == "Gold" or CurrentMaterialTheme == "Diamond" or CurrentMaterialTheme == "Iron" or CurrentMaterialTheme == "Emerald")
			and Color3.fromRGB(10, 10, 12) or T.Text
	end
	registerDynamicRefresh(refreshVisual)

	local function set(v)
		state = (v == true)
		if flagKey then Flags[flagKey] = state end
		mark.Text = state and "✓" or ""
		refreshVisual()
		if onChanged then task.spawn(onChanged, state) end
	end
	hit.Activated:Connect(function() set(not state) end)
	if flagKey then Flags[flagKey] = state end
	refreshVisual()
	local api = { Set = set, Get = function() return state end }
	if flagKey then _widgetRegistry[flagKey] = api end
	return api
end

local function makeSlider(label, flagKey, minVal, maxVal, decimals, suffix, onChanged)
	decimals = decimals or 0
	suffix = suffix or ""
	local curVal = math.clamp(tonumber(flagKey and Flags[flagKey]) or minVal, minVal, maxVal)
	if flagKey then Flags[flagKey] = curVal end

	local row = makeRow(sc(30))
	local titleLbl = New("TextLabel", {
		Text = label,
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Text,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -sc(64), 0, sc(14)),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(titleLbl, "TextColor3", "Text")

	local function fmt(v)
		if decimals > 0 then
			return string.format("%." .. decimals .. "f%s", v, suffix)
		end
		return tostring(math.floor(v + 0.5)) .. suffix
	end

	local valLbl = New("TextLabel", {
		Text = fmt(curVal),
		BackgroundTransparency = 1,
		Font = MonoBold,
		TextSize = sc(10),
		TextColor3 = T.Accent,
		Size = UDim2.fromOffset(sc(62), sc(14)),
		Position = UDim2.new(1, -sc(62), 0, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(valLbl, "TextColor3", "Accent")

	local trackBg = New("Frame", {
		Size = UDim2.new(1, 0, 0, sc(6)),
		Position = UDim2.fromOffset(0, sc(19)),
		BackgroundColor3 = T.Bg,
		BorderSizePixel = 0,
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(trackBg, "BackgroundColor3", "Bg")
	Corner(sc(3), trackBg)
	local trkStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = trackBg })
	bindTheme(trkStroke, "Color", "Border")

	local initPct = (maxVal > minVal) and ((curVal - minVal) / (maxVal - minVal)) or 0
	local fill = New("Frame", {
		Size = UDim2.new(initPct, 0, 1, 0),
		BackgroundColor3 = T.Accent,
		BorderSizePixel = 0,
		ZIndex = 15,
		Parent = trackBg,
	})
	bindTheme(fill, "BackgroundColor3", "Accent")
	Corner(sc(3), fill)

	local knob = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(sc(10), sc(10)),
		Position = UDim2.new(initPct, 0, 0.5, 0),
		BackgroundColor3 = T.Text,
		BorderSizePixel = 0,
		ZIndex = 16,
		Parent = trackBg,
	})
	bindTheme(knob, "BackgroundColor3", "Text")
	Corner(sc(5), knob)

	local hit = New("TextButton", {
		Size = UDim2.new(1, sc(6), 0, sc(18)),
		Position = UDim2.fromOffset(-sc(3), sc(13)),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 20,
		Parent = row,
	})

	local function set(v)
		local clamped = math.clamp(tonumber(v) or minVal, minVal, maxVal)
		local mult = 10 ^ decimals
		clamped = math.floor(clamped * mult + 0.5) / mult
		curVal = clamped
		if flagKey then Flags[flagKey] = clamped end
		local pct = (maxVal > minVal) and ((clamped - minVal) / (maxVal - minVal)) or 0
		fill.Size = UDim2.new(pct, 0, 1, 0)
		knob.Position = UDim2.new(pct, 0, 0.5, 0)
		valLbl.Text = fmt(clamped)
		if onChanged then task.spawn(onChanged, clamped) end
	end

	local sliding = false
	local function updateFromInput(posX)
		local absX = trackBg.AbsolutePosition.X
		local absW = math.max(trackBg.AbsoluteSize.X, 1)
		local pct = math.clamp((posX - absX) / absW, 0, 1)
		set(minVal + (maxVal - minVal) * pct)
	end

	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			sliding = true
			updateFromInput(i.Position.X)
		end
	end)
	trackConnection(UserInputService.InputChanged:Connect(function(i)
		if not sliding then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			updateFromInput(i.Position.X)
		end
	end))
	trackConnection(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			sliding = false
		end
	end))

	local api = { Set = set, Get = function() return curVal end }
	if flagKey then _widgetRegistry[flagKey] = api end
	return api
end

local function makeDropdown(label, flagKey, items, onChanged)
	items = items or {}
	local sel = (flagKey and Flags[flagKey]) or items[1] or ""
	if flagKey then Flags[flagKey] = sel end
	local isOpen = false

	local row = makeRow(sc(22))
	local lbl = New("TextLabel", {
		Text = label,
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Dim,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(0.46, 0, 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(lbl, "TextColor3", "Dim")

	local btn = New("TextButton", {
		Text = tostring(sel) .. " ▾",
		Size = UDim2.new(0.54, 0, 1, 0),
		Position = UDim2.new(0.46, 0, 0, 0),
		BackgroundColor3 = T.Bg,
		AutoButtonColor = false,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 15,
		Parent = row,
	})
	bindTheme(btn, "BackgroundColor3", "Bg")
	bindTheme(btn, "TextColor3", "Text")
	Corner(sc(2), btn)
	local btnStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = btn })
	bindTheme(btnStroke, "Color", "Border")
	New("UIPadding", { PaddingLeft = UDim.new(0, sc(6)), PaddingRight = UDim.new(0, sc(6)), Parent = btn })

	local listFrame = New("Frame", {
		Size = UDim2.new(1, 0, 0, sc(96)),
		BackgroundColor3 = T.Bg,
		BorderSizePixel = 0,
		Visible = false,
		LayoutOrder = nO(),
		ZIndex = 25,
		Parent = recSection,
	})
	bindTheme(listFrame, "BackgroundColor3", "Bg")
	Corner(sc(2), listFrame)
	local lfStroke = New("UIStroke", { Color = T.Accent, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = listFrame })
	bindTheme(lfStroke, "Color", "Accent")

	local listScroll = New("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = sc(2),
		ScrollBarImageColor3 = T.Accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 26,
		Parent = listFrame,
	})
	bindTheme(listScroll, "ScrollBarImageColor3", "Accent")
	New("UIListLayout", { Padding = UDim.new(0, sc(2)), SortOrder = Enum.SortOrder.LayoutOrder, Parent = listScroll })
	New("UIPadding", {
		PaddingTop = UDim.new(0, sc(3)),
		PaddingBottom = UDim.new(0, sc(3)),
		PaddingLeft = UDim.new(0, sc(4)),
		PaddingRight = UDim.new(0, sc(4)),
		Parent = listScroll,
	})

	local rebuild
	local function set(v)
		sel = v
		if flagKey then Flags[flagKey] = v end
		btn.Text = tostring(sel) .. (isOpen and " ▴" or " ▾")
		if isOpen then rebuild() end
		if onChanged then task.spawn(onChanged, v) end
	end

	rebuild = function()
		for _, c in ipairs(listScroll:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		listFrame.Size = UDim2.new(1, 0, 0, sc(math.min(math.max(#items, 1), 5) * 21 + 6))
		for idx, it in ipairs(items) do
			local active = (it == sel)
			local opt = New("TextButton", {
				Text = tostring(it),
				Size = UDim2.new(1, 0, 0, sc(19)),
				BackgroundColor3 = active and T.Accent or T.Panel,
				AutoButtonColor = false,
				Font = Mono,
				TextSize = sc(10),
				TextColor3 = active and ((CurrentMaterialTheme == "Gold" or CurrentMaterialTheme == "Diamond" or CurrentMaterialTheme == "Iron" or CurrentMaterialTheme == "Emerald") and Color3.fromRGB(10, 10, 12) or T.Text) or T.Dim,
				TextXAlignment = Enum.TextXAlignment.Left,
				LayoutOrder = idx,
				ZIndex = 27,
				Parent = listScroll,
			})
			Corner(sc(2), opt)
			New("UIPadding", { PaddingLeft = UDim.new(0, sc(6)), PaddingRight = UDim.new(0, sc(6)), Parent = opt })
			opt.Activated:Connect(function()
				isOpen = false
				listFrame.Visible = false
				set(it)
			end)
		end
	end

	registerDynamicRefresh(function()
		if isOpen then rebuild() end
	end)

	btn.Activated:Connect(function()
		isOpen = not isOpen
		listFrame.Visible = isOpen
		btn.Text = tostring(sel) .. (isOpen and " ▴" or " ▾")
		if isOpen then rebuild() end
	end)

	local api = {
		Set = set,
		Get = function() return sel end,
		Refresh = function(_, newItems)
			items = newItems or {}
			if isOpen then rebuild() end
		end,
	}
	if flagKey then _widgetRegistry[flagKey] = api end
	return api
end

-- PC Keybind Assignment Widget (Single Global Listener for O(1) Input Handling)
local function keyDisplayName(k)
	if not k then return "None" end
	if k == Enum.UserInputType.MouseButton2 then return "RMB" end
	if k == Enum.UserInputType.MouseButton1 then return "LMB" end
	if k == Enum.UserInputType.MouseButton3 then return "MMB" end
	if typeof(k) == "EnumItem" then return k.Name end
	return tostring(k)
end

local _activeKeybindListener = nil
local _keybindEntries = {}

trackConnection(UserInputService.InputBegan:Connect(function(i, gp)
	if _unloaded then return end

	if _activeKeybindListener then
		if i.UserInputType == Enum.UserInputType.Keyboard then
			local newKey = (i.KeyCode ~= Enum.KeyCode.Escape and i.KeyCode ~= Enum.KeyCode.Backspace) and i.KeyCode or nil
			_activeKeybindListener(newKey)
			_activeKeybindListener = nil
		elseif i.UserInputType == Enum.UserInputType.MouseButton2 or i.UserInputType == Enum.UserInputType.MouseButton3 then
			_activeKeybindListener(i.UserInputType)
			_activeKeybindListener = nil
		end
		return
	end

	if gp or UserInputService:GetFocusedTextBox() then return end

	for _, entry in ipairs(_keybindEntries) do
		local key = entry.getKey()
		if key then
			local matched = false
			if typeof(key) == "EnumItem" then
				if key.EnumType == Enum.KeyCode and i.KeyCode == key then
					matched = true
				elseif key.EnumType == Enum.UserInputType and i.UserInputType == key then
					matched = true
				end
			end
			if matched and entry.onPressed then
				task.spawn(entry.onPressed, key)
			end
		end
	end
end))

local function makeKeybind(label, flagKey, onPressed)
	local key = flagKey and Flags[flagKey] or nil
	local row = makeRow(sc(20))
	local lbl = New("TextLabel", {
		Text = label,
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Dim,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -sc(78), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(lbl, "TextColor3", "Dim")

	local btn = New("TextButton", {
		Text = keyDisplayName(key),
		Size = UDim2.fromOffset(sc(74), sc(18)),
		Position = UDim2.new(1, -sc(74), 0.5, -sc(9)),
		BackgroundColor3 = T.Bg,
		AutoButtonColor = false,
		Font = MonoBold,
		TextSize = sc(9),
		TextColor3 = T.Accent,
		ZIndex = 15,
		Parent = row,
	})
	bindTheme(btn, "BackgroundColor3", "Bg")
	bindTheme(btn, "TextColor3", "Accent")
	Corner(sc(2), btn)
	local bStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = btn })
	bindTheme(bStroke, "Color", "Border")

	local function applyNewKey(newKey)
		key = newKey
		if flagKey then Flags[flagKey] = newKey end
		btn.Text = keyDisplayName(newKey)
		bStroke.Color = T.Border
	end

	btn.Activated:Connect(function()
		btn.Text = "[ ... ]"
		bStroke.Color = T.Accent
		_activeKeybindListener = function(newKey)
			applyNewKey(newKey)
			if flagKey == "hide_key" and newKey then
				ProjectApex.ToggleKey = newKey
			end
		end
	end)

	_keybindEntries[#_keybindEntries + 1] = {
		getKey = function() return key end,
		onPressed = onPressed,
	}

	local api = {
		Set = function(newKey)
			applyNewKey(newKey)
			if flagKey == "hide_key" and newKey then
				ProjectApex.ToggleKey = newKey
			end
		end,
		Get = function() return key end,
	}
	if flagKey then _widgetRegistry[flagKey] = api end
	return api
end

local function makeColorPicker(label, flagKey, onChanged)
	local curCol = (flagKey and Flags[flagKey]) or Color3.new(1, 1, 1)
	local h, s, v = curCol:ToHSV()
	local row = makeRow(sc(20))

	local lbl = New("TextLabel", {
		Text = label,
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Dim,
		TextTruncate = Enum.TextTruncate.AtEnd,
		Size = UDim2.new(1, -sc(26), 1, 0),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(lbl, "TextColor3", "Dim")

	local prev = New("TextButton", {
		Size = UDim2.fromOffset(sc(20), sc(14)),
		Position = UDim2.new(1, -sc(20), 0.5, -sc(7)),
		BackgroundColor3 = curCol,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 15,
		Parent = row,
	})
	Corner(sc(2), prev)
	local pStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = prev })
	bindTheme(pStroke, "Color", "Border")

	local pickerBox = New("Frame", {
		Size = UDim2.new(1, 0, 0, sc(52)),
		BackgroundColor3 = T.Bg,
		BorderSizePixel = 0,
		Visible = false,
		LayoutOrder = nO(),
		ZIndex = 16,
		Parent = recSection,
	})
	bindTheme(pickerBox, "BackgroundColor3", "Bg")
	Corner(sc(2), pickerBox)
	local pkStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = pickerBox })
	bindTheme(pkStroke, "Color", "Border")

	local hueBar = New("TextButton", {
		Size = UDim2.new(1, -sc(12), 0, sc(10)),
		Position = UDim2.fromOffset(sc(6), sc(8)),
		BackgroundColor3 = Color3.new(1, 1, 1),
		AutoButtonColor = false,
		Text = "",
		ZIndex = 17,
		Parent = pickerBox,
	})
	Corner(sc(2), hueBar)
	New("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
			ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
			ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
			ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
			ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
			ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
		}),
		Parent = hueBar,
	})

	local valBar = New("TextButton", {
		Size = UDim2.new(1, -sc(12), 0, sc(10)),
		Position = UDim2.fromOffset(sc(6), sc(24)),
		BackgroundColor3 = Color3.fromHSV(h, 1, 1),
		AutoButtonColor = false,
		Text = "",
		ZIndex = 17,
		Parent = pickerBox,
	})
	Corner(sc(2), valBar)
	New("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(h, 1, 1)),
		Parent = valBar,
	})

	local hexLbl = New("TextLabel", {
		Text = string.format("#%02X%02X%02X", math.floor(curCol.R * 255), math.floor(curCol.G * 255), math.floor(curCol.B * 255)),
		BackgroundTransparency = 1,
		Font = Mono,
		TextSize = sc(9),
		TextColor3 = T.Dim,
		Position = UDim2.fromOffset(sc(6), sc(36)),
		Size = UDim2.new(1, -sc(12), 0, sc(14)),
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 17,
		Parent = pickerBox,
	})

	local function updateColor()
		local c = Color3.fromHSV(h, s, v)
		curCol = c
		if flagKey then Flags[flagKey] = c end
		prev.BackgroundColor3 = c
		valBar.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
		hexLbl.Text = string.format("#%02X%02X%02X", math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255))
		if onChanged then task.spawn(onChanged, c) end
	end

	local dragMode = nil
	hueBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragMode = "h"
			h = math.clamp((i.Position.X - hueBar.AbsolutePosition.X) / math.max(hueBar.AbsoluteSize.X, 1), 0, 0.999)
			updateColor()
		end
	end)
	valBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragMode = "s"
			s = math.clamp((i.Position.X - valBar.AbsolutePosition.X) / math.max(valBar.AbsoluteSize.X, 1), 0, 1)
			v = 1
			updateColor()
		end
	end)
	trackConnection(UserInputService.InputChanged:Connect(function(i)
		if not dragMode then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			if dragMode == "h" then
				h = math.clamp((i.Position.X - hueBar.AbsolutePosition.X) / math.max(hueBar.AbsoluteSize.X, 1), 0, 0.999)
			elseif dragMode == "s" then
				s = math.clamp((i.Position.X - valBar.AbsolutePosition.X) / math.max(valBar.AbsoluteSize.X, 1), 0, 1)
			end
			updateColor()
		end
	end))
	trackConnection(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragMode = nil
		end
	end))

	prev.Activated:Connect(function()
		pickerBox.Visible = not pickerBox.Visible
	end)

	local api = {
		Set = function(c)
			if typeof(c) == "Color3" then
				h, s, v = c:ToHSV()
				updateColor()
			end
		end,
		Get = function() return curCol end,
	}
	if flagKey then _widgetRegistry[flagKey] = api end
	return api
end

local function makeButton(label, cb)
	local row = makeRow(sc(22))
	local btn = New("TextButton", {
		Text = label or "",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = T.Bg,
		AutoButtonColor = false,
		Font = MonoBold,
		TextSize = sc(10),
		TextColor3 = T.Accent,
		ZIndex = 14,
		Parent = row,
	})
	bindTheme(btn, "BackgroundColor3", "Bg")
	bindTheme(btn, "TextColor3", "Accent")
	Corner(sc(2), btn)
	local st = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = btn })
	bindTheme(st, "Color", "Border")
	btn.Activated:Connect(function()
		Tween(btn, 0.08, { BackgroundColor3 = T.Accent, TextColor3 = T.Bg })
		task.delay(0.12, function()
			Tween(btn, 0.16, { BackgroundColor3 = T.Bg, TextColor3 = T.Accent })
		end)
		if cb then task.spawn(cb) end
	end)
	return btn
end

-- Build Tab Strip
for i, name in ipairs(TAB_NAMES) do
	tabCards[name] = {}
	local wrap = New("Frame", {
		Size = UDim2.fromOffset(sc(63), TAB_H),
		BackgroundTransparency = 1,
		LayoutOrder = i,
		ZIndex = 12,
		Parent = tabScroll,
	})
	local btn = New("TextButton", {
		Text = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Font = MonoBold,
		TextSize = sc(10),
		TextColor3 = T.Dim,
		TextYAlignment = Enum.TextYAlignment.Center,
		ZIndex = 13,
		Parent = wrap,
	})
	local underline = New("Frame", {
		Size = UDim2.new(1, 0, 0, 2),
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		BackgroundColor3 = T.Accent,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 14,
		Parent = wrap,
	})
	tabBtns[name] = btn
	tabUnderline[name] = underline
	btn.Activated:Connect(function()
		showTab(name)
	end)
end

-- ══════════════════════════════════════════════════════════
-- POPULATE PORTRAIT TABS
-- ══════════════════════════════════════════════════════════

-- 1. STATS TAB
recTab = "Stats"
makeSection("Session Telemetry")
local stTime = makeStatLabel("Session Time", "0:00")
local stFps  = makeStatLabel("Framerate", "0 FPS")
local stPl   = makeStatLabel("Players", "0")
local stPing = makeStatLabel("Network Ping", "0 ms")

makeSection("Build & Profile")
makeStatLabel("Client", "Project Apex")
makeStatLabel("Layout", "Portrait (PC)")
makeStatLabel("Experience", GAME_NAME)
makeStatLabel("Account", (LocalPlayer and LocalPlayer.Name) or "Unknown")
makeStatLabel("Key Tier", ActiveKeyInfo.tierLabel or "Lifetime")
local stThemeStat = makeStatLabel("Current Theme", CurrentMaterialTheme)
onThemeChanged(function(tName)
	if stThemeStat then stThemeStat.Set(tName) end
end)

-- 2. COMBAT TAB
recTab = "Combat"
makeSection("Silent Aim")
makeToggle("Silent Aim", "sa_enabled")
makeToggle("Wall Check", "sa_wallcheck")
makeToggle("Prediction", "sa_prediction")
makeDropdown("Hit Part", "sa_hitpart", { "Head", "HumanoidRootPart" })
makeSlider("FOV Radius", "sa_fov", 10, 800, 0, "px")
makeToggle("Show FOV Circle", "sa_drawfov")
makeToggle("Target Players", "sa_players")
makeToggle("Target NPCs", "sa_npcs")

makeSection("Aimbot")
makeToggle("Aimbot (Camera Lock)", "ab_enabled")
makeSlider("Aimbot FOV", "ab_fov", 10, 600, 0, "px")
makeDropdown("Aimbot Part", "ab_hitpart", { "Head", "HumanoidRootPart" })
makeToggle("Aimbot Wall Check", "ab_wallcheck")

-- 3. VISUAL TAB
recTab = "Visual"
makeSection("ESP")
makeToggle("Enable ESP", "esp_enabled")
makeToggle("Box", "esp_box")
makeColorPicker("Box Color", "esp_box_col")
makeToggle("Name", "esp_name")
makeColorPicker("Name Color", "esp_name_col")
makeToggle("Health Bar", "esp_health")
makeColorPicker("Health Color", "esp_health_col")
makeToggle("Distance", "esp_dist")
makeToggle("Tracers", "esp_tracer")
makeColorPicker("Tracer Color", "esp_tracer_col")
makeDropdown("Tracer Origin", "esp_tracer_origin", { "Bottom", "Center", "Mouse" })
makeToggle("Chams (Highlight)", "esp_chams")
makeColorPicker("Chams Fill", "esp_fill_col")
makeColorPicker("Chams Outline", "esp_outline_col")
makeSlider("Chams Fill Opacity", "esp_fill_opacity", 0, 100, 0, "%")
makeSlider("Max Distance", "esp_maxdist", 100, 3000, 0, "m")
makeToggle("ESP Players", "esp_players")
makeToggle("ESP NPCs", "esp_npcs")

makeSection("Crosshair")
makeToggle("Enable Crosshair", "crosshair_enabled")
makeColorPicker("Crosshair Color", "crosshair_col")
makeSlider("Gap", "crosshair_gap", 0, 20, 0, "px")
makeSlider("Size", "crosshair_size", 2, 30, 0, "px")
makeSlider("Thickness", "crosshair_thick", 1, 5, 0, "px")

-- 4. WORLD TAB (Empty Framework Shell)
recTab = "World"
makeSection("World")
makeInfoLabel("Add world widgets here.")

-- 5. PLAYER TAB (Empty Framework Shell)
recTab = "Player"
makeSection("Player")
makeInfoLabel("Add player widgets here.")

-- 6. CONFIG & VALUABLE MATERIAL THEMES TAB
recTab = "Config"
makeSection("Valuable Materials Theme")
makeDropdown("Material Theme", "ui_theme", MATERIAL_ORDER, function(selected)
	applyMaterialTheme(selected)
end)

makeSection("Interface & Keybinds")
makeKeybind("Toggle UI Key", "hide_key", function(key)
	ProjectApex.ToggleKey = key
end)
makeToggle("Watermark HUD", "m_watermark")
makeToggle("Active Keybind List HUD", "m_keybind_list")
makeToggle("Auto Load Config", "cfg_autoload")

makeSection("Config Manager")
do
	local CFG_FOLDER = "ProjectApex/configs"
	local CFG_META   = "ProjectApex/autoload.dat"
	ensureFolderTree(CFG_FOLDER .. "/init.txt")

	local function hasFileIO()
		return type(writefile) == "function" and type(readfile) == "function"
	end

	local function listConfigs()
		local list = {}
		local seen = {}
		if type(listfiles) == "function" then
			pcall(function()
				for _, f in ipairs(listfiles(CFG_FOLDER)) do
					local n = tostring(f):gsub("\\", "/"):match("([^/]+)%.json$")
					if n and not seen[n] then
						seen[n] = true
						list[#list + 1] = n
					end
				end
			end)
		end
		if not seen["default"] then
			list[#list + 1] = "default"
		end
		table.sort(list)
		return list
	end

	local function saveConfig(name)
		name = tostring(name or ""):gsub("[^%w_%-]", "_")
		if name == "" then name = "default" end
		if not hasFileIO() then
			return false, "Executor lacks file IO (writefile)"
		end
		local data = {}
		for k, v in pairs(Flags) do
			if k == "cfg_sel" then continue end
			local t = type(v)
			if t == "boolean" or t == "number" or t == "string" then
				data[k] = v
			elseif t == "userdata" then
				if typeof(v) == "Color3" then
					data[k] = { __type = "Color3", r = v.R, g = v.G, b = v.B }
				elseif typeof(v) == "EnumItem" then
					local enumName = tostring(v.EnumType):gsub("^Enum%.", "")
					data[k] = { __type = "EnumItem", enum = enumName, value = v.Name }
				end
			end
		end
		local okEnc, encoded = pcall(function() return HttpService:JSONEncode(data) end)
		if not okEnc or not encoded then
			return false, "Failed to encode JSON"
		end
		local okWrite = writeFile(CFG_FOLDER .. "/" .. name .. ".json", encoded)
		if not okWrite then
			return false, "Failed writing file"
		end
		return true, name
	end

	local function loadConfig(name)
		name = tostring(name or ""):gsub("[^%w_%-]", "_")
		if name == "" then name = "default" end
		if not hasFileIO() then
			return false, "Executor lacks file IO (readfile)"
		end
		local raw = readFile(CFG_FOLDER .. "/" .. name .. ".json")
		if not raw or raw == "" then
			return false, "Config '" .. name .. "' not found"
		end
		local ok, data = pcall(function() return HttpService:JSONDecode(raw) end)
		if not ok or type(data) ~= "table" then
			return false, "Corrupted config JSON"
		end
		for k, v in pairs(data) do
			if k ~= "cfg_sel" then
				if type(v) == "table" then
					if v.__type == "Color3" then
						Flags[k] = Color3.new(v.r, v.g, v.b)
					elseif v.__type == "EnumItem" then
						local ok2, enumVal = pcall(function() return Enum[v.enum][v.value] end)
						if ok2 and enumVal then Flags[k] = enumVal end
					end
				else
					Flags[k] = v
				end
			end
		end
		for k, obj in pairs(_widgetRegistry) do
			if k ~= "cfg_sel" then
				local v = Flags[k]
				if v ~= nil and type(v) ~= "table" and obj.Set then
					pcall(function() obj.Set(v) end)
				end
			end
		end
		if Flags.ui_theme and MATERIAL_THEMES[Flags.ui_theme] then
			applyMaterialTheme(Flags.ui_theme)
		end
		if Flags.hide_key then
			ProjectApex.ToggleKey = Flags.hide_key
		end
		return true, name
	end

	local nameRow = makeRow(sc(22))
	local cfgNameBox = New("TextBox", {
		Text = "",
		PlaceholderText = "New config name...",
		PlaceholderColor3 = T.Dim,
		ClearTextOnFocus = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = T.Bg,
		BorderSizePixel = 0,
		Font = Mono,
		TextSize = sc(10),
		TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 14,
		Parent = nameRow,
	})
	bindTheme(cfgNameBox, "BackgroundColor3", "Bg")
	bindTheme(cfgNameBox, "TextColor3", "Text")
	Corner(sc(2), cfgNameBox)
	local nbStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = cfgNameBox })
	bindTheme(nbStroke, "Color", "Border")
	New("UIPadding", { PaddingLeft = UDim.new(0, sc(6)), PaddingRight = UDim.new(0, sc(6)), Parent = cfgNameBox })

	local initialConfigs = listConfigs()
	Flags.cfg_sel = Flags.cfg_sel or initialConfigs[1] or "default"
	local cfgDrop = makeDropdown("Selected Config", "cfg_sel", initialConfigs)
	local cfgStatus = makeInfoLabel("Status: Ready")

	makeButton("Save / Overwrite Config", function()
		local typed = (cfgNameBox.Text or ""):gsub("[^%w_%-]", "_")
		local target = (typed ~= "" and typed) or Flags.cfg_sel or "default"
		cfgNameBox.Text = ""
		local ok, res = saveConfig(target)
		if ok then
			cfgDrop:Refresh(listConfigs())
			cfgDrop:Set(res)
			writeFile(CFG_META, res)
			cfgStatus.Text = "Status: Saved '" .. res .. "'"
			cfgStatus.TextColor3 = T.Success
		else
			cfgStatus.Text = "Error: " .. tostring(res)
			cfgStatus.TextColor3 = T.Error
		end
	end)

	makeButton("Load Selected Config", function()
		local target = tostring(Flags.cfg_sel or "default")
		local ok, res = loadConfig(target)
		if ok then
			writeFile(CFG_META, res)
			cfgStatus.Text = "Status: Loaded '" .. res .. "'"
			cfgStatus.TextColor3 = T.Success
		else
			cfgStatus.Text = "Error: " .. tostring(res)
			cfgStatus.TextColor3 = T.Error
		end
	end)

	makeButton("Delete Selected Config", function()
		local target = tostring(Flags.cfg_sel or "")
		if target == "" then return end
		if type(delfile) == "function" then
			pcall(function() delfile(CFG_FOLDER .. "/" .. target .. ".json") end)
		end
		local updated = listConfigs()
		cfgDrop:Refresh(updated)
		cfgDrop:Set(updated[1] or "default")
		cfgStatus.Text = "Status: Deleted '" .. target .. "'"
		cfgStatus.TextColor3 = T.Dim
	end)

	-- Auto-load saved config on startup if enabled
	task.defer(function()
		local savedAuto = readFile(CFG_META)
		local target = (savedAuto and savedAuto ~= "") and savedAuto or tostring(Flags.cfg_sel or "default")
		local ok, res = loadConfig(target)
		if ok and Flags.cfg_autoload then
			cfgDrop:Set(res)
			cfgStatus.Text = "Status: Auto-loaded '" .. res .. "'"
			cfgStatus.TextColor3 = T.Success
		end
	end)
end

makeSection("Session Control")
makeButton("Unload Project Apex", function()
	if _env.ProjectApexUnload then
		_env.ProjectApexUnload()
	end
end)

recTab = nil
recSection = nil
showTab("Stats")

-- ══════════════════════════════════════════════════════════
-- 4. ACTIVE KEYBIND LIST HUD
-- ══════════════════════════════════════════════════════════
local kbFrame, kbStroke, _kbRows, keyShort
local KB_ENTRIES = {}
local NOTICE_FLAGS = {}

do
	local kbGui = New("ScreenGui", {
		Name = "ProjectApexKeybinds",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Global,
		IgnoreGuiInset = true,
		Parent = GetParentGui(),
	})

	kbFrame = New("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, sc(8), 0.55, 0),
		Size = UDim2.fromOffset(sc(176), sc(22)),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = T.Bg,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Parent = kbGui,
	})
	bindTheme(kbFrame, "BackgroundColor3", "Bg")
	Corner(sc(3), kbFrame)
	kbStroke = New("UIStroke", {
		Color = T.Border,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = kbFrame,
	})
	bindTheme(kbStroke, "Color", "Border")

	local kbHeader = New("Frame", {
		Size = UDim2.new(1, 0, 0, sc(20)),
		BackgroundColor3 = T.Panel,
		BorderSizePixel = 0,
		Parent = kbFrame,
	})
	bindTheme(kbHeader, "BackgroundColor3", "Panel")
	Corner(sc(3), kbHeader)

	local kbHeaderAccent = New("Frame", {
		Size = UDim2.new(0, sc(2), 1, -sc(6)),
		Position = UDim2.fromOffset(sc(5), sc(3)),
		BackgroundColor3 = T.Neon,
		BorderSizePixel = 0,
		Parent = kbHeader,
	})
	bindTheme(kbHeaderAccent, "BackgroundColor3", "Neon")

	local kbTitleLbl = New("TextLabel", {
		Text = "KEYBINDS",
		BackgroundTransparency = 1,
		Font = MonoBold,
		TextSize = sc(9),
		TextColor3 = T.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(sc(11), 0),
		Size = UDim2.new(1, -sc(14), 1, 0),
		Parent = kbHeader,
	})
	bindTheme(kbTitleLbl, "TextColor3", "Accent")

	local kbSep = New("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = T.Border,
		BorderSizePixel = 0,
		Parent = kbHeader,
	})
	bindTheme(kbSep, "BackgroundColor3", "Border")

	local kbList = New("Frame", {
		Position = UDim2.fromOffset(0, sc(20)),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = kbFrame,
	})
	New("UIListLayout", { Padding = UDim.new(0, sc(2)), SortOrder = Enum.SortOrder.LayoutOrder, Parent = kbList })
	New("UIPadding", {
		PaddingTop = UDim.new(0, sc(4)),
		PaddingBottom = UDim.new(0, sc(5)),
		PaddingLeft = UDim.new(0, sc(7)),
		PaddingRight = UDim.new(0, sc(7)),
		Parent = kbList,
	})

	do
		local dragging, dragStart, posStart
		kbHeader.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = i.Position
				posStart = kbFrame.Position
			end
		end)
		trackConnection(UserInputService.InputChanged:Connect(function(i)
			if not dragging then return end
			if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
				local d = i.Position - dragStart
				kbFrame.Position = UDim2.new(posStart.X.Scale, posStart.X.Offset + d.X, posStart.Y.Scale, posStart.Y.Offset + d.Y)
			end
		end))
		trackConnection(UserInputService.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
	end

	_kbRows = {}
	for i, entry in ipairs(KB_ENTRIES) do
		local row = New("Frame", {
			Size = UDim2.new(1, 0, 0, sc(15)),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = i,
			Parent = kbList,
		})
		local dot = New("Frame", {
			Size = UDim2.fromOffset(sc(4), sc(4)),
			Position = UDim2.fromOffset(0, sc(5.5)),
			BackgroundColor3 = T.Dim,
			BorderSizePixel = 0,
			Parent = row,
		})
		Corner(sc(2), dot)

		local nameLbl = New("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(sc(9), 0),
			Size = UDim2.new(1, -sc(56), 1, 0),
			Font = Mono,
			TextSize = sc(9),
			TextColor3 = T.Dim,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = entry.label,
			Parent = row,
		})

		local keyBadge = New("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Size = UDim2.fromOffset(sc(46), sc(14)),
			Font = MonoBold,
			TextSize = sc(9),
			TextColor3 = T.Dim,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = "",
			Parent = row,
		})

		_kbRows[i] = { row = row, dot = dot, nameLbl = nameLbl, keyBadge = keyBadge, entry = entry }
	end

	keyShort = function(k)
		if not k then return "" end
		if k == Enum.UserInputType.MouseButton2 then return "[RMB]" end
		if k == Enum.UserInputType.MouseButton1 then return "[LMB]" end
		if k == Enum.UserInputType.MouseButton3 then return "[MMB]" end
		local n = k.Name
		if n == "LeftAlt" then return "[LAlt]" end
		if n == "RightAlt" then return "[RAlt]" end
		if n == "CapsLock" then return "[Caps]" end
		if n == "RightShift" then return "[RShf]" end
		if #n > 5 then return "[" .. n:sub(1, 5) .. "]" end
		return "[" .. n .. "]"
	end
end

-- ══════════════════════════════════════════════════════════
-- 5. WATERMARK & TOGGLE NOTICES
-- ══════════════════════════════════════════════════════════
do
	local wmGui = New("ScreenGui", {
		Name = "ProjectApexWM",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Global,
		Parent = GetParentGui(),
	})

	local wmF = New("Frame", {
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(sc(8), sc(8)),
		Size = UDim2.fromOffset(sc(290), sc(22)),
		BackgroundColor3 = T.Bg,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Parent = wmGui,
	})
	bindTheme(wmF, "BackgroundColor3", "Bg")
	Corner(sc(3), wmF)
	local wmStroke = New("UIStroke", { Color = T.Border, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = wmF })
	bindTheme(wmStroke, "Color", "Border")

	local wmBar = New("Frame", {
		Size = UDim2.new(0, sc(3), 1, -sc(4)),
		Position = UDim2.fromOffset(sc(2), sc(2)),
		BackgroundColor3 = T.Neon,
		BorderSizePixel = 0,
		Parent = wmF,
	})
	bindTheme(wmBar, "BackgroundColor3", "Neon")

	local wmL = New("TextLabel", {
		BackgroundTransparency = 1,
		Font = MonoBold,
		TextSize = sc(10),
		TextColor3 = T.Text,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(sc(6), 0),
		Size = UDim2.new(1, -sc(8), 1, 0),
		Text = "PROJECT APEX  |  0 FPS  |  0ms  |  0:00",
		Parent = wmF,
	})
	bindTheme(wmL, "TextColor3", "Text")

	local noticeGui = New("ScreenGui", {
		Name = "ProjectApexNotices",
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Global,
		IgnoreGuiInset = true,
		Parent = GetParentGui(),
	})

	local noticeStack = New("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -sc(8), 0, sc(8)),
		Size = UDim2.fromOffset(sc(184), 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = noticeGui,
	})
	New("UIListLayout", {
		Padding = UDim.new(0, sc(4)),
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Parent = noticeStack,
	})

	local _noticePrev = {}
	local _noticeOrder = 0

	local function spawnNotice(text, isOn)
		_noticeOrder += 1
		local col = isOn and T.Accent or T.Error
		local card = New("CanvasGroup", {
			Size = UDim2.fromOffset(sc(184), sc(24)),
			BackgroundColor3 = T.Bg,
			GroupTransparency = 1,
			BorderSizePixel = 0,
			LayoutOrder = _noticeOrder,
			Parent = noticeStack,
		})
		Corner(sc(3), card)
		New("UIStroke", { Color = col, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = card })
		New("Frame", {
			Size = UDim2.new(0, sc(3), 1, -sc(4)),
			Position = UDim2.fromOffset(sc(2), sc(2)),
			BackgroundColor3 = col,
			BorderSizePixel = 0,
			Parent = card,
		})
		New("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(sc(10), 0),
			Size = UDim2.new(1, -sc(44), 1, 0),
			Font = Mono,
			TextSize = sc(10),
			TextColor3 = T.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Text = text,
			Parent = card,
		})
		New("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -sc(6), 0.5, 0),
			Size = UDim2.fromOffset(sc(28), sc(14)),
			Font = MonoBold,
			TextSize = sc(9),
			TextColor3 = col,
			TextXAlignment = Enum.TextXAlignment.Right,
			Text = isOn and "ON" or "OFF",
			Parent = card,
		})
		Tween(card, 0.16, { GroupTransparency = 0 })
		task.delay(2, function()
			Tween(card, 0.25, { GroupTransparency = 1 })
			task.delay(0.28, function() pcall(function() card:Destroy() end) end)
		end)
	end

	local _start = os.clock()
	local _smoothFps = 60
	trackConnection(RunService.RenderStepped:Connect(function(dt)
		if _unloaded then return end
		if dt > 0 then
			_smoothFps = _smoothFps * 0.9 + (1 / dt) * 0.1
		end
	end))

	local _hudTick = 0
	trackConnection(RunService.Heartbeat:Connect(function(dt)
		if _unloaded then return end
		_hudTick += dt
		if _hudTick < 0.25 then return end
		local runFullStats = (_hudTick >= 0.5)
		_hudTick = _hudTick - (runFullStats and 0.5 or 0.25)

		-- Notices
		for _, entry in ipairs(NOTICE_FLAGS) do
			local cur = (Flags[entry.flag] == true)
			local prev = _noticePrev[entry.flag]
			if prev ~= nil and cur ~= prev then
				spawnNotice(entry.label, cur)
			end
			_noticePrev[entry.flag] = cur
		end

		-- Keybind List HUD
		if kbFrame then
			kbFrame.Visible = (Flags.m_keybind_list ~= false) and (#_kbRows > 0)
			if kbFrame.Visible then
				local anyActive = false
				for _, r in ipairs(_kbRows) do
					local active = (Flags[r.entry.flag] == true)
					if active then
						anyActive = true
						r.dot.BackgroundColor3 = T.Accent
						r.nameLbl.TextColor3 = T.Text
						r.keyBadge.TextColor3 = T.Accent
					else
						r.dot.BackgroundColor3 = T.Border
						r.nameLbl.TextColor3 = T.Dim
						r.keyBadge.TextColor3 = T.Dim
					end
					if r.entry.keyFlag then
						r.keyBadge.Text = keyShort(Flags[r.entry.keyFlag])
					else
						r.keyBadge.Text = active and "[ON]" or ""
					end
				end
				kbStroke.Color = anyActive and T.Accent or T.Border
			end
		end

		-- Stats & Watermark (0.5s)
		if runFullStats then
			local now = os.clock()
			local e = math.floor(now - _start)
			local fps = math.floor(_smoothFps + 0.5)
			local pingOk, pingVal = pcall(function() return LocalPlayer:GetNetworkPing() end)
			local ms = pingOk and math.floor(pingVal * 1000) or 0

			if activeTabName == "Stats" and panel.Visible then
				stTime.Set(string.format("%d:%02d", math.floor(e / 60), e % 60))
				stFps.Set(tostring(fps) .. " FPS")
				stPl.Set(tostring(#Players:GetPlayers()))
				stPing.Set(tostring(ms) .. " ms")
			end

			wmF.Visible = (Flags.m_watermark ~= false)
			if wmF.Visible then
				wmL.Text = string.format("PROJECT APEX  |  %s  |  %d FPS  |  %dms  |  %d:%02d",
					CurrentMaterialTheme:upper(), fps, ms, math.floor(e / 60), e % 60)
			end
		end
	end))
end

-- ══════════════════════════════════════════════════════════
-- 6. PUBLIC LIBRARY API & CLEAN UNLOAD HANDLER
-- ══════════════════════════════════════════════════════════
ProjectApex.SetTab         = function(name) recTab = name end
ProjectApex.ShowTab        = showTab
ProjectApex.Section        = makeSection
ProjectApex.Separator      = makeSep
ProjectApex.InfoLabel      = makeInfoLabel
ProjectApex.StatLabel      = makeStatLabel
ProjectApex.Toggle         = makeToggle
ProjectApex.Slider         = makeSlider
ProjectApex.Dropdown       = makeDropdown
ProjectApex.Keybind        = makeKeybind
ProjectApex.ColorPicker    = makeColorPicker
ProjectApex.Button         = makeButton
ProjectApex.SetFlag        = setFlag
ProjectApex.TrackConnection = trackConnection
ProjectApex.GetParentGui   = GetParentGui

_env.ProjectApexUnload = function()
	if _unloaded then return end
	_unloaded = true
	_env.project_apex_loaded = nil
	_env.apexengine_loaded = nil
	_env.apexengine_mobile_loaded = nil

	for k, v in pairs(Flags) do
		if type(v) == "boolean" then Flags[k] = false end
	end

	for _, c in ipairs(_runtimeConnections) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(_runtimeConnections)

	for _, g in ipairs(_guis) do
		pcall(function() g:Destroy() end)
	end
	table.clear(_guis)

	print("[Project Apex] Unloaded.")
end

print("[Project Apex] UI Framework Loaded (" .. CurrentMaterialTheme .. " Theme).")

-- Throttled NPC cache (hoisted so both ESP and Silent Aim can use it)
local _npcCache = {}
local _npcCacheTick = 0
local function getNpcCache()
	local now = os.clock()
	if now - _npcCacheTick < 0.5 then return _npcCache end
	_npcCacheTick = now
	_npcCache = {}
	local aiZones = workspace:FindFirstChild("AiZones")
	if aiZones then
		for _, zone in ipairs(aiZones:GetChildren()) do
			for _, model in ipairs(zone:GetChildren()) do
				if model:IsA("Model") and model:FindFirstChild("HumanoidRootPart") then
					_npcCache[#_npcCache + 1] = model
				end
			end
		end
	end
	return _npcCache
end

-- ══════════════════════════════════════════════════════════
-- 7. ESP ENGINE (Players + NPCs)
-- ══════════════════════════════════════════════════════════
do
	local espGui = New("ScreenGui", {
		Name = "ProjectApexESP",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = GetParentGui(),
	})

	local _espData   = {}
	local _visCache  = {}
	local _visTick   = {}
	local _visParams = RaycastParams.new()
	_visParams.FilterType = Enum.RaycastFilterType.Exclude

	local function isVisible(key, char, targetPart)
		local now = os.clock()
		if not _visTick[key] or (now - _visTick[key]) >= 0.1 then
			_visTick[key] = now
			local cam = workspace.CurrentCamera
			if not cam then return false end
			_visParams.FilterDescendantsInstances = { LocalPlayer.Character, char }
			local hit = workspace:Raycast(cam.CFrame.Position, targetPart.Position - cam.CFrame.Position, _visParams)
			_visCache[key] = (hit == nil)
		end
		return _visCache[key]
	end

	local function getFastBounds(cam, root, head)
		local rootPos = root.Position
		local topWorld = head and (head.Position + Vector3.new(0, 0.75, 0)) or (rootPos + Vector3.new(0, 2.75, 0))
		local botWorld = rootPos - Vector3.new(0, 3.0, 0)
		local spTop, onTop = cam:WorldToViewportPoint(topWorld)
		local spBot, onBot = cam:WorldToViewportPoint(botWorld)
		if (not onTop and not onBot) or spTop.Z <= 0 or spBot.Z <= 0 then return nil end
		local h = math.max(12, math.abs(spBot.Y - spTop.Y))
		local w = h * 0.58
		local cx = (spTop.X + spBot.X) * 0.5
		local y1 = math.min(spTop.Y, spBot.Y)
		return cx - w * 0.5, y1, cx + w * 0.5, y1 + h
	end

	-- Read equipped weapon from game's RS path, fall back to Tool scan
	local function getWeapon(char, player)
		if player then
			local rsP = ReplicatedStorage
				and ReplicatedStorage:FindFirstChild("Players")
				and ReplicatedStorage.Players:FindFirstChild(player.Name)
			if rsP then
				local gv = rsP:FindFirstChild("Status") and rsP.Status:FindFirstChild("GameplayVariables")
				if gv then
					local et = gv:FindFirstChild("EquippedTool")
					if et and et.Value then return et.Value.Name end
				end
			end
		end
		for _, v in ipairs(char:GetChildren()) do
			if v:IsA("Tool") then return v.Name end
		end
		return "None"
	end

	local function makeESPEntry()
		local d = {}
		local bf = New("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, Parent = espGui })
		local function ml()
			return New("Frame", { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1,1,1), Parent = bf })
		end
		d.boxFrame  = bf
		d.boxTop    = ml(); d.boxBottom = ml(); d.boxLeft = ml(); d.boxRight = ml()
		d.nameLbl   = New("TextLabel", { BackgroundTransparency=1, TextStrokeTransparency=0.5, TextStrokeColor3=Color3.new(0,0,0), Font=Enum.Font.GothamBold, TextSize=12, Visible=false, Parent=espGui })
		d.weapLbl   = New("TextLabel", { BackgroundTransparency=1, TextStrokeTransparency=0.5, TextStrokeColor3=Color3.new(0,0,0), Font=Enum.Font.GothamBold, TextSize=11, TextColor3=Color3.fromRGB(255,220,80), Visible=false, Parent=espGui })
		d.healthBg  = New("Frame",  { BackgroundColor3=Color3.fromRGB(30,30,30), BorderSizePixel=0, Visible=false, Parent=espGui })
		d.healthFill= New("Frame",  { BackgroundColor3=Color3.fromRGB(80,255,120), BorderSizePixel=0, AnchorPoint=Vector2.new(0,1), Position=UDim2.new(0,0,1,0), Parent=d.healthBg })
		d.healthTxt = New("TextLabel", { BackgroundTransparency=1, TextColor3=Color3.fromRGB(80,255,120), TextStrokeTransparency=0.3, TextStrokeColor3=Color3.new(0,0,0), Font=Enum.Font.GothamBold, TextSize=11, TextXAlignment=Enum.TextXAlignment.Center, Visible=false, Parent=espGui })
		d.distLbl   = New("TextLabel", { BackgroundTransparency=1, TextStrokeTransparency=0.5, TextStrokeColor3=Color3.new(0,0,0), Font=Enum.Font.GothamBold, TextSize=11, Visible=false, Parent=espGui })
		d.tracer    = New("Frame",  { BackgroundColor3=Color3.fromRGB(0,180,255), BorderSizePixel=0, AnchorPoint=Vector2.new(0.5,0.5), Visible=false, Parent=espGui })
		d.highlight = New("Highlight", { FillTransparency=0.5, OutlineTransparency=0, DepthMode=Enum.HighlightDepthMode.AlwaysOnTop, Enabled=false, Parent=espGui })
		return d
	end

	local function removeEntry(key)
		local d = _espData[key]
		if not d then return end
		for _, k in ipairs({"boxFrame","nameLbl","weapLbl","healthBg","healthTxt","distLbl","tracer","highlight"}) do
			pcall(function() d[k]:Destroy() end)
		end
		_espData[key]  = nil
		_visCache[key] = nil
		_visTick[key]  = nil
	end

	local function hideEntry(d)
		d.boxFrame.Visible=false; d.nameLbl.Visible=false; d.weapLbl.Visible=false
		d.healthBg.Visible=false; d.healthTxt.Visible=false; d.distLbl.Visible=false
		d.tracer.Visible=false;   d.highlight.Enabled=false
	end

	local function drawBox(d, x1, y1, x2, y2, col)
		local w, h = math.max(2, x2-x1), math.max(2, y2-y1)
		d.boxFrame.Position=UDim2.fromOffset(x1,y1); d.boxFrame.Size=UDim2.fromOffset(w,h); d.boxFrame.Visible=true
		d.boxTop.Position=UDim2.fromOffset(0,0);     d.boxTop.Size=UDim2.fromOffset(w,1);   d.boxTop.BackgroundColor3=col
		d.boxBottom.Position=UDim2.fromOffset(0,h-1);d.boxBottom.Size=UDim2.fromOffset(w,1);d.boxBottom.BackgroundColor3=col
		d.boxLeft.Position=UDim2.fromOffset(0,0);    d.boxLeft.Size=UDim2.fromOffset(1,h);  d.boxLeft.BackgroundColor3=col
		d.boxRight.Position=UDim2.fromOffset(w-1,0); d.boxRight.Size=UDim2.fromOffset(1,h); d.boxRight.BackgroundColor3=col
	end

	local function drawTracer(d, vp, tx, ty, col, origin)
		local ox, oy
		if origin == "Center" then ox,oy = vp.X*0.5, vp.Y*0.5
		elseif origin == "Mouse" then local mp=UserInputService:GetMouseLocation(); ox,oy=mp.X,mp.Y
		else ox,oy = vp.X*0.5, vp.Y end
		local dx,dy = tx-ox, ty-oy
		local len = math.sqrt(dx*dx+dy*dy)
		if len < 2 then d.tracer.Visible=false; return end
		d.tracer.Position=UDim2.fromOffset((ox+tx)*0.5,(oy+ty)*0.5)
		d.tracer.Size=UDim2.fromOffset(len,1.5)
		d.tracer.Rotation=math.deg(math.atan2(dy,dx))
		d.tracer.BackgroundColor3=col
		d.tracer.Visible=true
	end

	local function drawTarget(d, cam, vp, char, root, head, label, myRoot, key, isNpc, player)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then hideEntry(d); return end

		local dist = myRoot and (root.Position - myRoot.Position).Magnitude or 0
		if dist > (Flags.esp_maxdist or 1500) then hideEntry(d); return end

		local x1,y1,x2,y2 = getFastBounds(cam, root, head)
		if not x1 then hideEntry(d); return end

		local bw, bh = x2-x1, y2-y1
		local cx = (x1+x2)*0.5
		local labelW = math.max(bw+40, 120)
		local torso = char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or root
		local vis = isVisible(key, char, torso)
		local lineH = 14

		-- Box
		if Flags.esp_box then
			local col = vis and (Flags.esp_box_col or Color3.new(1,1,1)) or Color3.fromRGB(255,60,60)
			drawBox(d, x1, y1, x2, y2, col)
		else d.boxFrame.Visible=false end

		-- Name
		if Flags.esp_name then
			d.nameLbl.Text=label; d.nameLbl.TextColor3=Flags.esp_name_col or Color3.new(1,1,1)
			d.nameLbl.TextSize=12; d.nameLbl.Size=UDim2.fromOffset(labelW,lineH)
			d.nameLbl.Position=UDim2.fromOffset(cx-labelW*0.5, y1-lineH-2)
			d.nameLbl.TextXAlignment=Enum.TextXAlignment.Center; d.nameLbl.Visible=true
		else d.nameLbl.Visible=false end

		-- Weapon
		if Flags.esp_name then
			local weapName = getWeapon(char, player)
			d.weapLbl.Text="["..weapName.."]"; d.weapLbl.TextSize=11
			d.weapLbl.Size=UDim2.fromOffset(labelW,lineH)
			d.weapLbl.Position=UDim2.fromOffset(cx-labelW*0.5, y1-lineH*2-4)
			d.weapLbl.TextXAlignment=Enum.TextXAlignment.Center; d.weapLbl.Visible=true
		else d.weapLbl.Visible=false end

		-- Health
		local bottomY = y2+2
		if Flags.esp_health then
			local hp = math.clamp(hum.Health/math.max(hum.MaxHealth,1),0,1)
			local col = Flags.esp_health_col or Color3.fromRGB(80,255,120)
			d.healthBg.Position=UDim2.fromOffset(x1-6,y1); d.healthBg.Size=UDim2.fromOffset(3,bh); d.healthBg.Visible=true
			d.healthFill.BackgroundColor3=col; d.healthFill.Size=UDim2.new(1,0,hp,0)
			d.healthTxt.Text=string.format("%d/%d",math.floor(hum.Health+0.5),math.floor(math.max(hum.MaxHealth,1)+0.5))
			d.healthTxt.TextColor3=col; d.healthTxt.TextSize=11
			d.healthTxt.Size=UDim2.fromOffset(labelW,lineH)
			d.healthTxt.Position=UDim2.fromOffset(cx-labelW*0.5,bottomY)
			d.healthTxt.TextXAlignment=Enum.TextXAlignment.Center; d.healthTxt.Visible=true
			bottomY += lineH
		else d.healthBg.Visible=false; d.healthTxt.Visible=false end

		-- Distance
		if Flags.esp_dist then
			d.distLbl.Text=math.floor(dist).."m"; d.distLbl.TextColor3=Flags.esp_name_col or Color3.new(1,1,1)
			d.distLbl.TextSize=11; d.distLbl.Size=UDim2.fromOffset(labelW,lineH)
			d.distLbl.Position=UDim2.fromOffset(cx-labelW*0.5,bottomY)
			d.distLbl.TextXAlignment=Enum.TextXAlignment.Center; d.distLbl.Visible=true
		else d.distLbl.Visible=false end

		-- Tracer
		if Flags.esp_tracer then
			drawTracer(d,vp,cx,y2,Flags.esp_tracer_col or Color3.fromRGB(0,180,255),Flags.esp_tracer_origin or "Bottom")
		else d.tracer.Visible=false end

		-- Chams
		if Flags.esp_chams then
			d.highlight.Adornee=char
			d.highlight.FillColor=Flags.esp_fill_col or Color3.fromRGB(255,60,90)
			d.highlight.FillTransparency=1-(Flags.esp_fill_opacity or 50)/100
			d.highlight.OutlineColor=Flags.esp_outline_col or Color3.new(1,1,1)
			d.highlight.Enabled=true
		else d.highlight.Enabled=false end
	end

	-- NPC key helper (stable key per NPC model)
	local function npcKey(model) return "npc_"..tostring(model) end

	trackConnection(RunService.RenderStepped:Connect(function()
		if _unloaded then return end
		local espOn = (Flags.esp_enabled == true)
		if not espOn then
			for _, d in pairs(_espData) do hideEntry(d) end
			return
		end

		local cam = workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local myChar = LocalPlayer.Character
		local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
		local myClanId = Flags.tc_enabled and LocalPlayer:GetAttribute("ClanId")

		-- Players
		if Flags.esp_players == true then
			for _, p in ipairs(Players:GetPlayers()) do
				if p == LocalPlayer then continue end
				if myClanId ~= nil and p:GetAttribute("ClanId") == myClanId then
					if _espData[p] then hideEntry(_espData[p]) end; continue
				end
				if not _espData[p] then _espData[p] = makeESPEntry() end
				local d = _espData[p]
				local char = p.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if not char or not root then hideEntry(d); continue end
				local head = char:FindFirstChild("Head")
				drawTarget(d, cam, vp, char, root, head, p.DisplayName, myRoot, p, false, p)
			end
		end

		-- NPCs
		if Flags.esp_npcs == true then
			local liveKeys = {}
			for _, model in ipairs(getNpcCache()) do
				local root = model:FindFirstChild("HumanoidRootPart")
				if not root then continue end
				local key = npcKey(model)
				liveKeys[key] = true
				if not _espData[key] then _espData[key] = makeESPEntry() end
				local head = model:FindFirstChild("Head")
				drawTarget(_espData[key], cam, vp, model, root, head, model.Name, myRoot, key, true, nil)
			end
			-- Cleanup stale NPC entries using the live set (no AiZones re-traversal)
			for key in pairs(_espData) do
				if type(key) == "string" and not liveKeys[key] then
					removeEntry(key)
				end
			end
		else
			for key in pairs(_espData) do
				if type(key) == "string" then hideEntry(_espData[key]) end
			end
		end

		-- Cleanup stale player entries
		for key in pairs(_espData) do
			if typeof(key) == "Instance" and not key.Parent then
				removeEntry(key)
			end
		end
	end))

	trackConnection(Players.PlayerRemoving:Connect(function(p)
		removeEntry(p)
	end))
end

-- ══════════════════════════════════════════════════════════
-- 8. SILENT AIM + AIMBOT
-- ══════════════════════════════════════════════════════════
do
	local _saFovGui = New("ScreenGui", {
		Name = "ProjectApexSA",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = GetParentGui(),
	})
	local _fovCircle = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = false,
		Parent = _saFovGui,
	})
	Corner(500, _fovCircle)
	New("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = _fovCircle })

	local _saParams = RaycastParams.new()
	_saParams.FilterType = Enum.RaycastFilterType.Exclude

	local function getTargets()
		local targets = {}
		if Flags.sa_players == true then
			for _, p in ipairs(Players:GetPlayers()) do
				if p == LocalPlayer then continue end
				local char = p.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				local hum  = char and char:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					targets[#targets+1] = { char=char, root=root, player=p }
				end
			end
		end
		if Flags.sa_npcs == true then
			for _, model in ipairs(getNpcCache()) do
				local root = model:FindFirstChild("HumanoidRootPart")
				local hum  = model:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 then
					targets[#targets+1] = { char=model, root=root, player=nil }
				end
			end
		end
		return targets
	end

	local function wallCheck(char, part)
		local cam = workspace.CurrentCamera
		if not cam then return false end
		_saParams.FilterDescendantsInstances = { LocalPlayer.Character, char }
		local hit = workspace:Raycast(cam.CFrame.Position, part.Position - cam.CFrame.Position, _saParams)
		return hit == nil
	end

	local function getBestTarget(fov)
		local cam = workspace.CurrentCamera
		if not cam then return nil, nil end
		local vp = cam.ViewportSize
		local cx, cy = vp.X * 0.5, vp.Y * 0.5
		local best, bestDist, bestPart = nil, fov + 1, nil
		for _, t in ipairs(getTargets()) do
			local partName = Flags.sa_hitpart or "Head"
			local part = t.char:FindFirstChild(partName) or t.root
			local sp, onScreen = cam:WorldToViewportPoint(part.Position)
			if not onScreen or sp.Z <= 0 then continue end
			local dx, dy = sp.X - cx, sp.Y - cy
			local dist = math.sqrt(dx*dx + dy*dy)
			if dist < bestDist then
				if not Flags.sa_wallcheck or wallCheck(t.char, part) then
					best = t
					bestDist = dist
					bestPart = part
				end
			end
		end
		return best, bestPart
	end

	-- Silent Aim: hook ServerProjectile:FireServer to redirect bullet direction
	local _saLastTarget = nil
	local _saLastPart   = nil

	-- Hook the shoot remote so every FireServer call gets its direction replaced
	local _saHooked = false
	local function hookSilentAim()
		if _saHooked then return end
		if type(hookfunction) ~= "function" then return end
		local remote = ReplicatedStorage
			and ReplicatedStorage:FindFirstChild("Remotes")
			and ReplicatedStorage.Remotes:FindFirstChild("ServerProjectile")
		if not remote then return end
		local origFireServer = remote.FireServer
		pcall(function()
			hookfunction(origFireServer, function(self, direction, ...)
				if Flags.sa_enabled == true and _saLastPart then
					local cam = workspace.CurrentCamera
					local targetPos = _saLastPart.Position
					if Flags.sa_prediction then
						local vel = _saLastPart.AssemblyLinearVelocity
						local dist = cam and (targetPos - cam.CFrame.Position).Magnitude or 0
						targetPos = targetPos + vel * (dist / 500)
					end
					local origin = cam and cam.CFrame.Position or Vector3.new()
					direction = (targetPos - origin).Unit
				end
				return origFireServer(self, direction, ...)
			end)
		end)
		_saHooked = true
	end
	hookSilentAim()

	trackConnection(RunService.RenderStepped:Connect(function()
		if _unloaded then return end

		-- FOV circle
		local saOn = Flags.sa_enabled == true
		local fov = Flags.sa_fov or 600
		if Flags.sa_drawfov and saOn then
			local cam = workspace.CurrentCamera
			if cam then
				local vp = cam.ViewportSize
				_fovCircle.Position = UDim2.fromOffset(vp.X*0.5, vp.Y*0.5)
				_fovCircle.Size = UDim2.fromOffset(fov*2, fov*2)
				_fovCircle.Visible = true
			end
		else
			_fovCircle.Visible = false
		end

		if not saOn then _saLastTarget = nil; _saLastPart = nil; return end

		-- Keep best target updated every frame so hook always has fresh data
		local target, part = getBestTarget(fov)
		_saLastTarget = target
		_saLastPart   = part
	end))

	-- Aimbot: smooth camera lock
	local _abLastTarget = nil
	local _abLastPart   = nil

	trackConnection(RunService.RenderStepped:Connect(function()
		if _unloaded then return end
		if not (Flags.ab_enabled == true) then _abLastTarget = nil; return end

		local cam = workspace.CurrentCamera
		if not cam then return end
		local fov = Flags.ab_fov or 150
		local vp = cam.ViewportSize
		local cx, cy = vp.X * 0.5, vp.Y * 0.5

		-- Find best target within aimbot FOV
		local best, bestDist, bestPart = nil, fov + 1, nil
		for _, t in ipairs(getTargets()) do
			local partName = Flags.ab_hitpart or "Head"
			local part = t.char:FindFirstChild(partName) or t.root
			local sp, onScreen = cam:WorldToViewportPoint(part.Position)
			if not onScreen or sp.Z <= 0 then continue end
			local dx, dy = sp.X - cx, sp.Y - cy
			local dist = math.sqrt(dx*dx + dy*dy)
			if dist < bestDist then
				if not Flags.ab_wallcheck or wallCheck(t.char, part) then
					best = t; bestDist = dist; bestPart = part
				end
			end
		end

		if not best then _abLastTarget = nil; return end
		_abLastTarget = best
		_abLastPart   = bestPart

		-- Smooth lock: lerp camera toward target
		local targetPos = bestPart.Position
		pcall(function()
			local newCF = CFrame.lookAt(cam.CFrame.Position, targetPos)
			cam.CFrame = cam.CFrame:Lerp(newCF, 0.25)
		end)
	end))
end

do
	local chGui = New("ScreenGui", {
		Name = "ProjectApexCH",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = GetParentGui(),
	})
	local function ml()
		return New("Frame", { BorderSizePixel=0, AnchorPoint=Vector2.new(0.5,0.5), Visible=false, Parent=chGui })
	end
	local chT=ml(); local chB=ml(); local chL=ml(); local chR=ml()

	trackConnection(RunService.RenderStepped:Connect(function()
		if _unloaded then return end
		if not Flags.crosshair_enabled then
			chT.Visible=false; chB.Visible=false; chL.Visible=false; chR.Visible=false
			return
		end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local cx,cy = vp.X*0.5, vp.Y*0.5
		local gap   = Flags.crosshair_gap   or 4
		local size  = Flags.crosshair_size  or 8
		local thick = Flags.crosshair_thick or 1
		local col   = Flags.crosshair_col   or Color3.new(1,1,1)
		chT.BackgroundColor3=col; chT.Size=UDim2.fromOffset(thick,size); chT.Position=UDim2.fromOffset(cx,cy-gap-size*0.5); chT.Visible=true
		chB.BackgroundColor3=col; chB.Size=UDim2.fromOffset(thick,size); chB.Position=UDim2.fromOffset(cx,cy+gap+size*0.5); chB.Visible=true
		chL.BackgroundColor3=col; chL.Size=UDim2.fromOffset(size,thick); chL.Position=UDim2.fromOffset(cx-gap-size*0.5,cy); chL.Visible=true
		chR.BackgroundColor3=col; chR.Size=UDim2.fromOffset(size,thick); chR.Position=UDim2.fromOffset(cx+gap+size*0.5,cy); chR.Visible=true
	end))
end

return ProjectApex
