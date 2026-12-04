-- Loli internal  M.lua 3.5.1
-- Библиотека меню уже внутри. Файл maclib.txt в папке не обязателен.
-- Точки, тема и фон читаются из config.json в той же папке.
-- isfile часто врёт false, поэтому скрипт сразу пробует readfile.

local VERSION = "3.5.1"
print("[Loli internal " .. VERSION .. "] старт")
local PLACE_ID = 109715918987082

local G = _G
if typeof(getgenv) == "function" then
	G = getgenv()
end
if type(G.ASCC_STOP) == "function" then
	pcall(G.ASCC_STOP)
	task.wait(0.05)
end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")
local StarterGui = game:GetService("StarterGui")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local bootGui = Instance.new("ScreenGui")
bootGui.Name = "ASCCBoot"
bootGui.ResetOnSpawn = false
bootGui.IgnoreGuiInset = true
bootGui.DisplayOrder = 200000
bootGui.Parent = PlayerGui
local bootCard = Instance.new("TextLabel")
bootCard.Name = "Card"
bootCard.Size = UDim2.fromOffset(300, 84)
bootCard.Position = UDim2.new(0.5, -150, 0.12, 0)
bootCard.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
bootCard.BackgroundTransparency = 0.08
bootCard.TextColor3 = Color3.fromRGB(255, 255, 255)
bootCard.Font = Enum.Font.GothamBold
bootCard.TextSize = 15
bootCard.TextWrapped = true
bootCard.Text = "Loli internal " .. VERSION .. "\nстарт"
bootCard.Parent = bootGui
local bootCorner = Instance.new("UICorner")
bootCorner.CornerRadius = UDim.new(0, 14)
bootCorner.Parent = bootCard
local function boot(text)
	local line = tostring(text)
	if bootCard and bootCard.Parent then
		bootCard.Text = "Loli internal " .. VERSION .. "\n" .. line
	end
	print("[Loli internal] " .. line)
end

local alive = true
local Window
local MacLib

local Config = {
	AutoMoney = false,
	AutoTokens = false,
	SSOnly = false,
	ReturnHome = true,
	TokenInterval = 1,
	Track = "GradeToken",
	AutoReroll = false,
	TpMethod = "glide",
	ModelQuery = "",
	AutoBuy = false,
	BuyNames = "",
	BuyVariants = "",
	BuyMax = 0,
	BuySkipEmpty = true,
	BuyPlace = false,
	BuyOpen = false,
	BuyPause = 0.2,
	HomeCF = nil,
	WalkOn = false,
	WalkSpeed = 28,
	AntiAFK = true,
	BlockPrompts = true,
	BlockRobuxGuis = true,
	BossJoin = false,
	BossAttack = false,
	BossRevive = false,
	Fly = false,
	FlySpeed = 70,
	God = false,
	PointName = "",
	InBoss = false,
	HookState = "…",
	Hidden = 0,
}

local points = {}
local look = {
	theme = "glass",
	background = "",
	snow = true,
	garland = true,
}

local function notify(text)
	if Window then
		pcall(function()
			Window:Notify({
				Title = "Loli internal",
				Description = tostring(text),
				Lifetime = 4,
			})
		end)
	end
	print("[ASCC] " .. tostring(text))
end

local function tryRead(path)
	if typeof(readfile) ~= "function" or type(path) ~= "string" or path == "" then
		return nil
	end
	local ok, data = pcall(readfile, path)
	if ok and type(data) == "string" and #data > 8 then
		return data
	end
	return nil
end

local function listDir(dir)
	if typeof(listfiles) ~= "function" then
		return {}
	end
	if type(dir) ~= "string" or dir == "" or string.find(dir, "..", 1, true) or string.sub(dir, 1, 1) == "/" then
		return {}
	end
	local ok, list = pcall(listfiles, dir)
	if ok and type(list) == "table" then
		return list
	end
	return {}
end

local function discover(needles)
	local found = {}
	local seen = {}
	local dirs = {
		".",
		"Download",
		"phons",
		"ASCC",
		"Delta/Workspace",
	}
	local function push(path)
		if type(path) == "string" and path ~= "" and not seen[path] then
			seen[path] = true
			table.insert(found, path)
		end
	end
	for _, dir in ipairs(dirs) do
		for _, entry in ipairs(listDir(dir)) do
			if type(entry) == "string" then
				local lower = string.lower(entry)
				for _, needle in ipairs(needles) do
					if string.find(lower, needle, 1, true) then
						push(entry)
						local tail = string.match(entry, "([^/\\]+)$")
						if tail then
							push(tail)
							if dir ~= "" and dir ~= "." then
								push(dir .. "/" .. tail)
							end
						end
						break
					end
				end
			end
		end
	end
	return found
end

local function readAny(paths)
	if typeof(readfile) ~= "function" then
		return nil, nil
	end
	local tried = {}
	for _, path in ipairs(paths) do
		if type(path) == "string" and path ~= "" and not tried[path] then
			tried[path] = true
			local data = tryRead(path)
			if data then
				return data, path
			end
		end
	end
	return nil, nil
end

local function goodAsset(id)
	return type(id) == "string" and id ~= "" and id ~= "rbxassetid://0"
end

local function decodeConfig(raw)
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(decoded) ~= "table" then
		return false
	end
	if type(decoded.points) == "table" then
		points = decoded.points
		if type(decoded.theme) == "string" and decoded.theme ~= "" then
			look.theme = decoded.theme
		end
		if type(decoded.background) == "string" then
			look.background = decoded.background
		end
		if type(decoded.snow) == "boolean" then
			look.snow = decoded.snow
		end
		if type(decoded.garland) == "boolean" then
			look.garland = decoded.garland
		end
		if type(decoded.track) == "string" and decoded.track ~= "" then
			Config.Track = decoded.track
		end
		if decoded.tp == "instant" or decoded.tp == "hold" or decoded.tp == "glide" then
			Config.TpMethod = decoded.tp
		end
		if type(decoded.modelQuery) == "string" then
			Config.ModelQuery = decoded.modelQuery
		end
		if type(decoded.autoBuy) == "boolean" then
			Config.AutoBuy = decoded.autoBuy
		end
		if type(decoded.buyNames) == "string" then
			Config.BuyNames = decoded.buyNames
		end
		if type(decoded.buyVariants) == "string" then
			Config.BuyVariants = decoded.buyVariants
		end
		if type(decoded.buyMax) == "number" then
			Config.BuyMax = decoded.buyMax
		end
		if type(decoded.buySkipEmpty) == "boolean" then
			Config.BuySkipEmpty = decoded.buySkipEmpty
		end
		if type(decoded.buyPlace) == "boolean" then
			Config.BuyPlace = decoded.buyPlace
		end
		if type(decoded.buyOpen) == "boolean" then
			Config.BuyOpen = decoded.buyOpen
		end
		if type(decoded.buyPause) == "number" then
			Config.BuyPause = decoded.buyPause
		end
		return true
	end
	if type(decoded[1]) == "table" and decoded[1].x then
		points = decoded
		return true
	end
	return false
end

local function loadConfig()
	local raw = readAny({
		"config.json",
		"ASCC/config.json",
		"/storage/emulated/0/Delta/Workspace/config.json",
		"/storage/emulated/0/Delta/Workspace/ASCC/config.json",
	})
	if raw and decodeConfig(raw) then
		return true
	end
	local old = readAny({
		"ASCC/points.json",
		"points.json",
		"/storage/emulated/0/Delta/Workspace/ASCC/points.json",
	})
	if old and decodeConfig(old) then
		return true
	end
	return false
end

local function saveConfig()
	if typeof(writefile) ~= "function" then
		return false
	end
	if typeof(makefolder) == "function" then
		pcall(makefolder, "ASCC")
	end
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode({
			points = points,
			theme = look.theme,
			background = look.background,
			snow = look.snow,
			garland = look.garland,
			track = Config.Track,
			tp = Config.TpMethod,
			modelQuery = Config.ModelQuery,
			autoBuy = Config.AutoBuy,
			buyNames = Config.BuyNames,
			buyVariants = Config.BuyVariants,
			buyMax = Config.BuyMax,
			buySkipEmpty = Config.BuySkipEmpty,
			buyPlace = Config.BuyPlace,
			buyOpen = Config.BuyOpen,
			buyPause = Config.BuyPause,
		})
	end)
	if not ok or type(encoded) ~= "string" then
		return false
	end
	local wrote = false
	for _, path in ipairs({ "config.json", "ASCC/config.json" }) do
		if pcall(writefile, path, encoded) then
			wrote = true
		end
	end
	return wrote
end

local function cacheAsset(paths, fileName)
	local data, from = readAny(paths)
	if not data then
		return nil, nil, "unread"
	end
	if typeof(writefile) == "function" and typeof(getcustomasset) == "function" then
		if typeof(makefolder) == "function" then
			pcall(makefolder, "ASCC")
		end
		local clean = string.gsub(fileName, "[^%w%._%-]", "_")
		for _, rel in ipairs({ clean, "ASCC/" .. clean }) do
			if pcall(writefile, rel, data) then
				local okId, id = pcall(getcustomasset, rel)
				if okId and goodAsset(id) then
					return id, from, "ok"
				end
			end
		end
	end
	if typeof(getcustomasset) == "function" then
		for _, path in ipairs(paths) do
			if type(path) == "string" and not string.find(path, "%.%.", 1, true) and not string.find(path, "/storage/", 1, true) then
				local okId, id = pcall(getcustomasset, path)
				if okId and goodAsset(id) then
					return id, path, "ok"
				end
			end
		end
	end
	return nil, from, "asset"
end

local MAC_PATHS = {
	"maclib.txt",
	"MacLib.txt",
	"ASCC/maclib.txt",
	"../Autoexecute/maclib.txt",
	"../../maclib.txt",
	"../maclib.txt",
	"../../Download/maclib.txt",
	"Download/maclib.txt",
	"Delta/Workspace/maclib.txt",
	"/storage/emulated/0/Delta/Workspace/maclib.txt",
	"/storage/emulated/0/Delta/Autoexecute/maclib.txt",
	"/storage/emulated/0/maclib.txt",
	"/storage/emulated/0/Download/maclib.txt",
}
for _, extra in ipairs(discover({ "maclib.txt", "maclib.lua" })) do
	table.insert(MAC_PATHS, extra)
end
local BG_PATHS = {
	"04.png",
	"04.jpg",
	"04.jpeg",
	"04.webp",
	"/storage/emulated/0/Delta/Workspace/04.png",
	"/storage/emulated/0/Delta/Workspace/04.jpg",
	"/storage/emulated/0/Delta/Workspace/04.jpeg",
	"/storage/emulated/0/Delta/Workspace/04.webp",
	"phons/04.png",
	"phons/04.jpg",
	"phons/04.webp",
	"../../Download/04.webp",
	"/storage/emulated/0/Download/04.webp",
}
for _, extra in ipairs(discover({ "04.webp", "bg.webp" })) do
	table.insert(BG_PATHS, extra)
end
local ICON_PATHS = {
	"/storage/emulated/0/Delta/Internals/Assets/WarningRed.png",
	"../Internals/Assets/WarningRed.png",
	"Internals/Assets/WarningRed.png",
	"Delta/Internals/Assets/WarningRed.png",
	"WarningRed.png",
	"ASCC/orb.png",
}
for _, extra in ipairs(discover({ "warningred.png" })) do
	table.insert(ICON_PATHS, extra)
end

local function failGui(message)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ASCCMissing"
	gui.ResetOnSpawn = false
	gui.Parent = PlayerGui
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(340, 230)
	frame.Position = UDim2.new(0.5, -170, 0.32, 0)
	frame.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	frame.BackgroundTransparency = 0.15
	frame.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 255, 255)
	stroke.Transparency = 0.55
	stroke.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 18)
	corner.Parent = frame
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, -24, 1, -24)
	label.Position = UDim2.fromOffset(12, 12)
	label.Font = Enum.Font.Gotham
	label.TextSize = 15
	label.TextWrapped = true
	label.TextColor3 = Color3.fromRGB(244, 244, 248)
	label.Text = message
	label.Parent = frame
end

local function loadEmbeddedMacLib()
-- ASCC MacLib liquid glass. Клади в Delta/Workspace, не в корень телефона.
local MacLib = { 
	Options = {}, 
	Folder = "Maclib", 
	GetService = function(service)
		return cloneref and cloneref(game:GetService(service)) or game:GetService(service)
	end
}

--// Services
local TweenService = MacLib.GetService("TweenService")
local RunService = MacLib.GetService("RunService")
local HttpService = MacLib.GetService("HttpService")
local ContentProvider = MacLib.GetService("ContentProvider")
local UserInputService = MacLib.GetService("UserInputService")
local Lighting = MacLib.GetService("Lighting")
local Players = MacLib.GetService("Players")

--// Variables
local isStudio = RunService:IsStudio()
local LocalPlayer = Players.LocalPlayer

-- Определение executor'а (Delta Executor API Level 7-8)
local executor = (identifyexecutor and identifyexecutor()) or "Unknown"
local isDelta = executor == "Delta"

-- Диагностика executor'а (можно закомментировать для production)
if isDelta then
	print("[MacLib] Delta Executor detected")
end

local windowState
local acrylicBlur
local hasGlobalSetting

local tabs = {}
local currentTabInstance = nil
local tabIndex = 0
local unloaded = false

local assets = {
	interFont = "rbxassetid://12187365364",
	userInfoBlurred = "rbxassetid://18824089198",
	toggleBackground = "rbxassetid://18772190202",
	togglerHead = "rbxassetid://18772309008",
	buttonImage = "rbxassetid://10709791437",
	searchIcon = "rbxassetid://86737463322606",
	colorWheel = "rbxassetid://2849458409",
	colorTarget = "rbxassetid://73265255323268",
	grid = "rbxassetid://121484455191370",
	globe = "rbxassetid://108952102602834",
	transform = "rbxassetid://90336395745819",
	dropdown = "rbxassetid://18865373378",
	sliderbar = "rbxassetid://18772615246",
	sliderhead = "rbxassetid://18772834246",
}

--// Functions
local function GetGui()
	local newGui = Instance.new("ScreenGui")
	newGui.ScreenInsets = Enum.ScreenInsets.None
	newGui.ResetOnSpawn = false
	newGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	newGui.DisplayOrder = 2147483647

	-- Delta Executor API Level 7-8: используем gethui() для получения CoreGui
	local parent = RunService:IsStudio() 
		and LocalPlayer:FindFirstChild("PlayerGui")
		or (gethui and gethui())  -- Delta Executor: gethui() возвращает CoreGui
		or (getguis and getguis() and getguis()[1])  -- Альтернативный способ для Delta
		or (cloneref and cloneref(MacLib.GetService("CoreGui")) or MacLib.GetService("CoreGui"))

	newGui.Parent = parent
	return newGui
end

local function Tween(instance, tweeninfo, propertytable)
	return TweenService:Create(instance, tweeninfo, propertytable)
end

--// Library Functions
function MacLib:ISA(instance, className)
	return typeof(instance) == "Instance" and instance:IsA(className)
end

function MacLib:Window(Settings)
	local WindowFunctions = {Settings = Settings}
	if Settings.AcrylicBlur ~= nil then
		acrylicBlur = Settings.AcrylicBlur
	else
		acrylicBlur = true
	end

	local macLib = GetGui()

	local notifications = Instance.new("Frame")
	notifications.Name = "Notifications"
	notifications.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	notifications.BackgroundTransparency = 1
	notifications.BorderColor3 = Color3.fromRGB(0, 0, 0)
	notifications.BorderSizePixel = 0
	notifications.Size = UDim2.fromScale(1, 1)
	notifications.Parent = macLib
	notifications.ZIndex = 2

	local notificationsUIListLayout = Instance.new("UIListLayout")
	notificationsUIListLayout.Name = "NotificationsUIListLayout"
	notificationsUIListLayout.Padding = UDim.new(0, 10)
	notificationsUIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	notificationsUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	notificationsUIListLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	notificationsUIListLayout.Parent = notifications

	local notificationsUIPadding = Instance.new("UIPadding")
	notificationsUIPadding.Name = "NotificationsUIPadding"
	notificationsUIPadding.PaddingBottom = UDim.new(0, 10)
	notificationsUIPadding.PaddingLeft = UDim.new(0, 10)
	notificationsUIPadding.PaddingRight = UDim.new(0, 10)
	notificationsUIPadding.PaddingTop = UDim.new(0, 10)
	notificationsUIPadding.Parent = notifications

	local base = Instance.new("Frame")
	base.Name = "Base"
	base.AnchorPoint = Vector2.new(0.5, 0.5)
	base.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
	base.BackgroundTransparency = Settings.AcrylicBlur and 0.55 or 0.08
	base.BorderColor3 = Color3.fromRGB(0, 0, 0)
	base.BorderSizePixel = 0
	base.Position = UDim2.fromScale(0.5, 0.5)
	base.Size = Settings.Size or UDim2.fromOffset(868, 650)

	local baseUIScale = Instance.new("UIScale")
	baseUIScale.Name = "BaseUIScale"
	baseUIScale.Parent = base

	local baseUICorner = Instance.new("UICorner")
	baseUICorner.Name = "BaseUICorner"
	baseUICorner.CornerRadius = UDim.new(0, 16)
	baseUICorner.Parent = base
	base.ClipsDescendants = true

	local baseUIStroke = Instance.new("UIStroke")
	baseUIStroke.Name = "BaseUIStroke"
	baseUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	baseUIStroke.Color = Color3.fromRGB(236, 240, 248)
	baseUIStroke.Transparency = 0.1
	baseUIStroke.Thickness = 1
	baseUIStroke.Parent = base

	local sidebar = Instance.new("Frame")
	sidebar.Name = "Sidebar"
	sidebar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	sidebar.BackgroundTransparency = 1
	sidebar.BorderColor3 = Color3.fromRGB(0, 0, 0)
	sidebar.BorderSizePixel = 0
	sidebar.Position = UDim2.fromScale(-3.52e-08, 4.69e-08)
	sidebar.Size = UDim2.fromScale(0.36, 1)

	local divider = Instance.new("Frame")
	divider.Name = "Divider"
	divider.AnchorPoint = Vector2.new(1, 0)
	divider.BackgroundColor3 = Color3.fromRGB(236, 240, 248)
	divider.BackgroundTransparency = 0.5
	divider.BorderColor3 = Color3.fromRGB(0, 0, 0)
	divider.BorderSizePixel = 0
	divider.Position = UDim2.fromScale(1, 0)
	divider.Size = UDim2.new(0, 1, 1, 0)
	divider.Parent = sidebar

	local dividerInteract = Instance.new("TextButton")
	dividerInteract.Name = "DividerInteract"
	dividerInteract.AnchorPoint = Vector2.new(0.5, 0)
	dividerInteract.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	dividerInteract.BackgroundTransparency = 1
	dividerInteract.BorderColor3 = Color3.fromRGB(0, 0, 0)
	dividerInteract.BorderSizePixel = 0
	dividerInteract.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
	dividerInteract.Position = UDim2.fromScale(0.5, 0)
	dividerInteract.Size = UDim2.new(1, 6, 1, 0)
	dividerInteract.Text = ""
	dividerInteract.TextColor3 = Color3.fromRGB(244, 247, 252)
	dividerInteract.TextSize = 14
	dividerInteract.Parent = divider

	local windowControls = Instance.new("Frame")
	windowControls.Name = "WindowControls"
	windowControls.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	windowControls.BackgroundTransparency = 1
	windowControls.BorderColor3 = Color3.fromRGB(0, 0, 0)
	windowControls.BorderSizePixel = 0
	windowControls.Size = UDim2.new(1, 0, 0, 31)

	local controls = Instance.new("Frame")
	controls.Name = "Controls"
	controls.BackgroundColor3 = Color3.fromRGB(186, 196, 214)
	controls.BackgroundTransparency = 1
	controls.BorderColor3 = Color3.fromRGB(0, 0, 0)
	controls.BorderSizePixel = 0
	controls.Size = UDim2.fromScale(1, 1)

	local uIListLayout = Instance.new("UIListLayout")
	uIListLayout.Name = "UIListLayout"
	uIListLayout.Padding = UDim.new(0, 5)
	uIListLayout.FillDirection = Enum.FillDirection.Horizontal
	uIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	uIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	uIListLayout.Parent = controls

	local uIPadding = Instance.new("UIPadding")
	uIPadding.Name = "UIPadding"
	uIPadding.PaddingLeft = UDim.new(0, 11)
	uIPadding.Parent = controls

	local windowControlSettings = {
		sizes = { enabled = UDim2.fromOffset(8, 8), disabled = UDim2.fromOffset(7, 7) },
		transparencies = { enabled = 0, disabled = 1 },
		strokeTransparency = 0.9,
	}

	local stroke = Instance.new("UIStroke")
	stroke.Name = "BaseUIStroke"
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = Color3.fromRGB(236, 240, 248)
	stroke.Transparency = 0.1
	stroke.Thickness = 2

	local exit = Instance.new("TextButton")
	exit.Name = "Exit"
	exit.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
	exit.Text = ""
	exit.TextColor3 = Color3.fromRGB(255, 255, 255)
	exit.TextSize = 14
	exit.AutoButtonColor = false
	exit.BackgroundColor3 = Color3.fromRGB(236, 240, 248)
	exit.BorderColor3 = Color3.fromRGB(0, 0, 0)
	exit.BorderSizePixel = 0

	local uICorner = Instance.new("UICorner")
	uICorner.Name = "UICorner"
	uICorner.CornerRadius = UDim.new(1, 0)
	uICorner.Parent = exit

	exit.Parent = controls

	local minimize = Instance.new("TextButton")
	minimize.Name = "Minimize"
	minimize.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
	minimize.Text = ""
	minimize.TextColor3 = Color3.fromRGB(255, 255, 255)
	minimize.TextSize = 14
	minimize.AutoButtonColor = false
	minimize.BackgroundColor3 = Color3.fromRGB(186, 196, 214)
	minimize.BorderColor3 = Color3.fromRGB(0, 0, 0)
	minimize.BorderSizePixel = 0
	minimize.LayoutOrder = 1

	local uICorner1 = Instance.new("UICorner")
	uICorner1.Name = "UICorner"
	uICorner1.CornerRadius = UDim.new(1, 0)
	uICorner1.Parent = minimize

	minimize.Parent = controls

	local maximize = Instance.new("TextButton")
	maximize.Name = "Maximize"
	maximize.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
	maximize.Text = ""
	maximize.TextColor3 = Color3.fromRGB(255, 255, 255)
	maximize.TextSize = 14
	maximize.AutoButtonColor = false
	maximize.BackgroundColor3 = Color3.fromRGB(186, 196, 214)
	maximize.BorderColor3 = Color3.fromRGB(0, 0, 0)
	maximize.BorderSizePixel = 0
	maximize.LayoutOrder = 1

	local uICorner2 = Instance.new("UICorner")
	uICorner2.Name = "UICorner"
	uICorner2.CornerRadius = UDim.new(1, 0)
	uICorner2.Parent = maximize

	maximize.Parent = controls

	local function applyState(button, enabled)
		local size = enabled and windowControlSettings.sizes.enabled or windowControlSettings.sizes.disabled
		local transparency = enabled and windowControlSettings.transparencies.enabled or windowControlSettings.transparencies.disabled

		button.Size = size
		button.BackgroundTransparency = transparency
		button.Active = enabled
		button.Interactable = enabled

		for _, child in ipairs(button:GetChildren()) do
			if child:IsA("UIStroke") then
				child.Transparency = transparency
			end
		end
		if not enabled then
			stroke:Clone().Parent = button
		end
	end

	applyState(maximize, false)

	local controlsList = {exit, minimize}
	for _, button in pairs(controlsList) do
		local buttonName = button.Name
		local isEnabled = true

		if Settings.DisabledWindowControls and table.find(Settings.DisabledWindowControls, buttonName) then
			isEnabled = false
		end

		applyState(button, isEnabled)
	end

	controls.Parent = windowControls

	local divider1 = Instance.new("Frame")
	divider1.Name = "Divider"
	divider1.AnchorPoint = Vector2.new(0, 1)
	divider1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	divider1.BackgroundTransparency = 0.9
	divider1.BorderColor3 = Color3.fromRGB(0, 0, 0)
	divider1.BorderSizePixel = 0
	divider1.Position = UDim2.fromScale(0, 1)
	divider1.Size = UDim2.new(1, 0, 0, 1)
	divider1.Parent = windowControls

	windowControls.Parent = sidebar

	local information = Instance.new("Frame")
	information.Name = "Information"
	information.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	information.BackgroundTransparency = 1
	information.BorderColor3 = Color3.fromRGB(0, 0, 0)
	information.BorderSizePixel = 0
	information.Position = UDim2.fromOffset(0, 31)
	information.Size = UDim2.new(1, 0, 0, 46)
	information.ClipsDescendants = true

	local divider2 = Instance.new("Frame")
	divider2.Name = "Divider"
	divider2.AnchorPoint = Vector2.new(0, 1)
	divider2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	divider2.BackgroundTransparency = 0.9
	divider2.BorderColor3 = Color3.fromRGB(0, 0, 0)
	divider2.BorderSizePixel = 0
	divider2.Position = UDim2.fromScale(0, 1)
	divider2.Size = UDim2.new(1, 0, 0, 1)
	divider2.Parent = information

	local informationHolder = Instance.new("Frame")
	informationHolder.Name = "InformationHolder"
	informationHolder.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	informationHolder.BackgroundTransparency = 1
	informationHolder.BorderColor3 = Color3.fromRGB(0, 0, 0)
	informationHolder.BorderSizePixel = 0
	informationHolder.Size = UDim2.fromScale(1, 1)

	local informationHolderUIPadding = Instance.new("UIPadding")
	informationHolderUIPadding.Name = "InformationHolderUIPadding"
	informationHolderUIPadding.PaddingBottom = UDim.new(0, 4)
	informationHolderUIPadding.PaddingLeft = UDim.new(0, 8)
	informationHolderUIPadding.PaddingRight = UDim.new(0, 8)
	informationHolderUIPadding.PaddingTop = UDim.new(0, 4)
	informationHolderUIPadding.Parent = informationHolder

	local globalSettingsButton = Instance.new("ImageButton")
	globalSettingsButton.Name = "GlobalSettingsButton"
	globalSettingsButton.Image = assets.globe
	globalSettingsButton.ImageTransparency = 0.5
	globalSettingsButton.AnchorPoint = Vector2.new(1, 0.5)
	globalSettingsButton.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	globalSettingsButton.BackgroundTransparency = 1
	globalSettingsButton.BorderColor3 = Color3.fromRGB(0, 0, 0)
	globalSettingsButton.BorderSizePixel = 0
	globalSettingsButton.Position = UDim2.fromScale(1, 0.5)
	globalSettingsButton.Size = UDim2.fromOffset(16,16)
	globalSettingsButton.Parent = informationHolder

	local function ChangeGlobalSettingsButtonState(State)
		if State == "Default" then
			Tween(globalSettingsButton, TweenInfo.new(0.2, Enum.EasingStyle.Sine), {
				ImageTransparency = 0.5
			}):Play()
		elseif State == "Hover" then
			Tween(globalSettingsButton, TweenInfo.new(0.2, Enum.EasingStyle.Sine), {
				ImageTransparency = 0.3
			}):Play()
		end
	end

	globalSettingsButton.MouseEnter:Connect(function()
		ChangeGlobalSettingsButtonState("Hover")
	end)
	globalSettingsButton.MouseLeave:Connect(function()
		ChangeGlobalSettingsButtonState("Default")
	end)

	local titleFrame = Instance.new("Frame")
	titleFrame.Name = "TitleFrame"
	titleFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	titleFrame.BackgroundTransparency = 1
	titleFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	titleFrame.BorderSizePixel = 0
	titleFrame.Size = UDim2.fromScale(1, 1)

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.FontFace = Font.new(
		assets.interFont,
		Enum.FontWeight.SemiBold,
		Enum.FontStyle.Normal
	)
	title.Text = Settings.Title
	title.TextColor3 = Color3.fromRGB(244, 247, 252)
	title.RichText = true
	title.TextSize = 13
	title.TextTransparency = 0.1
	title.TextTruncate = Enum.TextTruncate.AtEnd
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextYAlignment = Enum.TextYAlignment.Top
	title.AutomaticSize = Enum.AutomaticSize.Y
	title.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	title.BackgroundTransparency = 1
	title.BorderColor3 = Color3.fromRGB(0, 0, 0)
	title.BorderSizePixel = 0
	title.Size = UDim2.new(1, -20, 0, 0)
	title.Parent = titleFrame

	local subtitle = Instance.new("TextLabel")
	subtitle.Name = "Subtitle"
	subtitle.FontFace = Font.new(
		assets.interFont,
		Enum.FontWeight.Medium,
		Enum.FontStyle.Normal
	)
	subtitle.RichText = true
	subtitle.Text = Settings.Subtitle
	subtitle.RichText = true
	subtitle.TextColor3 = Color3.fromRGB(196, 204, 218)
	subtitle.TextSize = 11
	subtitle.TextTransparency = 0.2
	subtitle.TextTruncate = Enum.TextTruncate.SplitWord
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.TextYAlignment = Enum.TextYAlignment.Top
	subtitle.AutomaticSize = Enum.AutomaticSize.Y
	subtitle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	subtitle.BackgroundTransparency = 1
	subtitle.BorderColor3 = Color3.fromRGB(0, 0, 0)
	subtitle.BorderSizePixel = 0
	subtitle.LayoutOrder = 1
	subtitle.Size = UDim2.new(1, -20, 0, 0)
	subtitle.Parent = titleFrame

	local titleFrameUIListLayout = Instance.new("UIListLayout")
	titleFrameUIListLayout.Name = "TitleFrameUIListLayout"
	titleFrameUIListLayout.Padding = UDim.new(0, 3)
	titleFrameUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	titleFrameUIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	titleFrameUIListLayout.Parent = titleFrame

	titleFrame.Parent = informationHolder

	informationHolder.Parent = information

	information.Parent = sidebar

	local sidebarGroup = Instance.new("Frame")
	sidebarGroup.Name = "SidebarGroup"
	sidebarGroup.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	sidebarGroup.BackgroundTransparency = 1
	sidebarGroup.BorderColor3 = Color3.fromRGB(0, 0, 0)
	sidebarGroup.BorderSizePixel = 0
	sidebarGroup.Position = UDim2.fromOffset(0, 78)
	sidebarGroup.Size = UDim2.new(1, 0, 1, -78)

	local userInfo = Instance.new("Frame")
	userInfo.Name = "UserInfo"
	userInfo.AnchorPoint = Vector2.new(0, 1)
	userInfo.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	userInfo.BackgroundTransparency = 1
	userInfo.BorderColor3 = Color3.fromRGB(0, 0, 0)
	userInfo.BorderSizePixel = 0
	userInfo.Position = UDim2.fromScale(0, 1)
	userInfo.Size = UDim2.new(1, 0, 0, 107)

	local informationGroup = Instance.new("Frame")
	informationGroup.Name = "InformationGroup"
	informationGroup.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	informationGroup.BackgroundTransparency = 1
	informationGroup.BorderColor3 = Color3.fromRGB(0, 0, 0)
	informationGroup.BorderSizePixel = 0
	informationGroup.Size = UDim2.fromScale(1, 1)

	local informationGroupUIPadding = Instance.new("UIPadding")
	informationGroupUIPadding.Name = "InformationGroupUIPadding"
	informationGroupUIPadding.PaddingBottom = UDim.new(0, 17)
	informationGroupUIPadding.PaddingLeft = UDim.new(0, 25)
	informationGroupUIPadding.Parent = informationGroup

	local informationGroupUIListLayout = Instance.new("UIListLayout")
	informationGroupUIListLayout.Name = "InformationGroupUIListLayout"
	informationGroupUIListLayout.FillDirection = Enum.FillDirection.Horizontal
	informationGroupUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	informationGroupUIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	informationGroupUIListLayout.Parent = informationGroup

	local userId = LocalPlayer.UserId
	local thumbType = Enum.ThumbnailType.AvatarBust
	local thumbSize = Enum.ThumbnailSize.Size48x48
	local headshotImage, isReady = Players:GetUserThumbnailAsync(userId, thumbType, thumbSize)

	local headshot = Instance.new("ImageLabel")
	headshot.Name = "Headshot"
	headshot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	headshot.BackgroundTransparency = 1
	headshot.BorderColor3 = Color3.fromRGB(0, 0, 0)
	headshot.BorderSizePixel = 0
	headshot.Size = UDim2.fromOffset(32, 32)
	headshot.Image = (isReady and headshotImage) or "rbxassetid://0"

	local uICorner3 = Instance.new("UICorner")
	uICorner3.Name = "UICorner"
	uICorner3.CornerRadius = UDim.new(1, 0)
	uICorner3.Parent = headshot

	local baseUIStroke2 = Instance.new("UIStroke")
	baseUIStroke2.Name = "BaseUIStroke"
	baseUIStroke2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	baseUIStroke2.Color = Color3.fromRGB(236, 240, 248)
	baseUIStroke2.Transparency = 0.9
	baseUIStroke2.Parent = headshot

	headshot.Parent = informationGroup

	local userAndDisplayFrame = Instance.new("Frame")
	userAndDisplayFrame.Name = "UserAndDisplayFrame"
	userAndDisplayFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	userAndDisplayFrame.BackgroundTransparency = 1
	userAndDisplayFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	userAndDisplayFrame.BorderSizePixel = 0
	userAndDisplayFrame.LayoutOrder = 1
	userAndDisplayFrame.Size = UDim2.new(1, -42, 0, 32)

	local displayName = Instance.new("TextLabel")
	displayName.Name = "DisplayName"
	displayName.FontFace = Font.new(
		assets.interFont,
		Enum.FontWeight.SemiBold,
		Enum.FontStyle.Normal
	)
	displayName.Text = LocalPlayer.DisplayName
	displayName.TextColor3 = Color3.fromRGB(255, 255, 255)
	displayName.TextSize = 13
	displayName.TextTransparency = 0.1
	displayName.TextTruncate = Enum.TextTruncate.SplitWord
	displayName.TextXAlignment = Enum.TextXAlignment.Left
	displayName.TextYAlignment = Enum.TextYAlignment.Top
	displayName.AutomaticSize = Enum.AutomaticSize.XY
	displayName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	displayName.BackgroundTransparency = 1
	displayName.BorderColor3 = Color3.fromRGB(0, 0, 0)
	displayName.BorderSizePixel = 0
	displayName.Parent = userAndDisplayFrame
	displayName.Size = UDim2.fromScale(1,0)

	local userAndDisplayFrameUIPadding = Instance.new("UIPadding")
	userAndDisplayFrameUIPadding.Name = "UserAndDisplayFrameUIPadding"
	userAndDisplayFrameUIPadding.PaddingLeft = UDim.new(0, 8)
	userAndDisplayFrameUIPadding.PaddingTop = UDim.new(0, 3)
	userAndDisplayFrameUIPadding.Parent = userAndDisplayFrame

	local userAndDisplayFrameUIListLayout = Instance.new("UIListLayout")
	userAndDisplayFrameUIListLayout.Name = "UserAndDisplayFrameUIListLayout"
	userAndDisplayFrameUIListLayout.Padding = UDim.new(0, 1)
	userAndDisplayFrameUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	userAndDisplayFrameUIListLayout.Parent = userAndDisplayFrame

	local username = Instance.new("TextLabel")
	username.Name = "Username"
	username.FontFace = Font.new(
		assets.interFont,
		Enum.FontWeight.SemiBold,
		Enum.FontStyle.Normal
	)
	username.Text = "@" .. LocalPlayer.Name
	username.TextColor3 = Color3.fromRGB(255, 255, 255)
	username.TextSize = 12
	username.TextTransparency = 0.2
	username.TextTruncate = Enum.TextTruncate.SplitWord
	username.TextXAlignment = Enum.TextXAlignment.Left
	username.TextYAlignment = Enum.TextYAlignment.Top
	username.AutomaticSize = Enum.AutomaticSize.XY
	username.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	username.BackgroundTransparency = 1
	username.BorderColor3 = Color3.fromRGB(0, 0, 0)
	username.BorderSizePixel = 0
	username.LayoutOrder = 1
	username.Parent = userAndDisplayFrame
	username.Size = UDim2.fromScale(1,0)

	userAndDisplayFrame.Parent = informationGroup

	informationGroup.Parent = userInfo

	local userInfoUIPadding = Instance.new("UIPadding")
	userInfoUIPadding.Name = "UserInfoUIPadding"
	userInfoUIPadding.PaddingLeft = UDim.new(0, 10)
	userInfoUIPadding.PaddingRight = UDim.new(0, 10)
	userInfoUIPadding.Parent = userInfo

	userInfo.Parent = sidebarGroup

	local sidebarGroupUIPadding = Instance.new("UIPadding")
	sidebarGroupUIPadding.Name = "SidebarGroupUIPadding"
	sidebarGroupUIPadding.PaddingLeft = UDim.new(0, 10)
	sidebarGroupUIPadding.PaddingRight = UDim.new(0, 10)
	sidebarGroupUIPadding.PaddingTop = UDim.new(0, 6)
	sidebarGroupUIPadding.Parent = sidebarGroup

	local tabSwitchers = Instance.new("Frame")
	tabSwitchers.Name = "TabSwitchers"
	tabSwitchers.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	tabSwitchers.BackgroundTransparency = 1
	tabSwitchers.BorderColor3 = Color3.fromRGB(0, 0, 0)
	tabSwitchers.BorderSizePixel = 0
	tabSwitchers.Size = UDim2.new(1, 0, 1, -107)

	local tabSwitchersScrollingFrame = Instance.new("ScrollingFrame")
	tabSwitchersScrollingFrame.Name = "TabSwitchersScrollingFrame"
	tabSwitchersScrollingFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tabSwitchersScrollingFrame.BottomImage = ""
	tabSwitchersScrollingFrame.CanvasSize = UDim2.new()
	tabSwitchersScrollingFrame.ScrollBarImageTransparency = 0.8
	tabSwitchersScrollingFrame.ScrollBarThickness = 1
	tabSwitchersScrollingFrame.TopImage = ""
	tabSwitchersScrollingFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	tabSwitchersScrollingFrame.BackgroundTransparency = 1
	tabSwitchersScrollingFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
	tabSwitchersScrollingFrame.BorderSizePixel = 0
	tabSwitchersScrollingFrame.Size = UDim2.fromScale(1, 1)

	local tabSwitchersScrollingFrameUIListLayout = Instance.new("UIListLayout")
	tabSwitchersScrollingFrameUIListLayout.Name = "TabSwitchersScrollingFrameUIListLayout"
	tabSwitchersScrollingFrameUIListLayout.Padding = UDim.new(0, 3)
	tabSwitchersScrollingFrameUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabSwitchersScrollingFrameUIListLayout.Parent = tabSwitchersScrollingFrame

	local tabSwitchersScrollingFrameUIPadding = Instance.new("UIPadding")
	tabSwitchersScrollingFrameUIPadding.Name = "TabSwitchersScrollingFrameUIPadding"
	tabSwitchersScrollingFrameUIPadding.PaddingTop = UDim.new(0, 2)
	tabSwitchersScrollingFrameUIPadding.Parent = tabSwitchersScrollingFrame

	tabSwitchersScrollingFrame.Parent = tabSwitchers

	tabSwitchers.Parent = sidebarGroup

	sidebarGroup.Parent = sidebar

	sidebar.Parent = base

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.AnchorPoint = Vector2.new(1, 0)
	content.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	content.BackgroundTransparency = 1
	content.BorderColor3 = Color3.fromRGB(0, 0, 0)
	content.BorderSizePixel = 0
	content.Position = UDim2.fromScale(1, 4.69e-08)
	content.Size = UDim2.new(0.64, 0, 1, 0)

	local resizingContent = false
	local defaultSidebarWidth = sidebar.AbsoluteSize.X
	local initialMouseX, initialSidebarWidth
	local snapRange = 20
	local minSidebarWidth = 72
	local maxSidebarWidth = base.AbsoluteSize.X - minSidebarWidth

	local TweenSettings = {
		DefaultTransparency = 0.9,
		HoverTransparency = 0.85,

		EasingStyle = Enum.EasingStyle.Sine
	}

	local function ChangeState(State)
		Tween(divider, TweenInfo.new(0.2, TweenSettings.EasingStyle), {
			BackgroundTransparency = State == "Idle" and TweenSettings.DefaultTransparency or TweenSettings.HoverTransparency
		}):Play()  
	end

	dividerInteract.MouseEnter:Connect(function()
		ChangeState("Hover")
	end)
	dividerInteract.MouseLeave:Connect(function()
		ChangeState("Idle")
	end)

	dividerInteract.MouseButton1Down:Connect(function()
		resizingContent = true
		initialMouseX = UserInputService:GetMouseLocation().X
		initialSidebarWidth = sidebar.AbsoluteSize.X
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			resizingContent = false
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if resizingContent and input.UserInputType == Enum.UserInputType.MouseMovement then
			local deltaX = UserInputService:GetMouseLocation().X - initialMouseX
			local newSidebarWidth = initialSidebarWidth + deltaX

			if math.abs(newSidebarWidth - defaultSidebarWidth) < snapRange then
				newSidebarWidth = defaultSidebarWidth
			else
				newSidebarWidth = math.clamp(newSidebarWidth, minSidebarWidth, maxSidebarWidth)
			end

			sidebar.Size = UDim2.new(0, newSidebarWidth, 1, 0)
			content.Size = UDim2.new(0, base.AbsoluteSize.X - newSidebarWidth, 1, 0)
		end
	end)

	local topbar = Instance.new("Frame")
	topbar.Name = "Topbar"
	topbar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	topbar.BackgroundTransparency = 1
	topbar.BorderColor3 = Color3.fromRGB(0, 0, 0)
	topbar.BorderSizePixel = 0
	topbar.Size = UDim2.new(1, 0, 0, 34)

	local divider4 = Instance.new("Frame")
	divider4.Name = "Divider"
	divider4.AnchorPoint = Vector2.new(0, 1)
	divider4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	divider4.BackgroundTransparency = 0.9
	divider4.BorderColor3 = Color3.fromRGB(0, 0, 0)
	divider4.BorderSizePixel = 0
	divider4.Position = UDim2.fromScale(0, 1)
	divider4.Size = UDim2.new(1, 0, 0, 1)
	divider4.Parent = topbar

	local elements = Instance.new("Frame")
	elements.Name = "Elements"
	elements.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	elements.BackgroundTransparency = 1
	elements.BorderColor3 = Color3.fromRGB(0, 0, 0)
	elements.BorderSizePixel = 0
	elements.Size = UDim2.fromScale(1, 1)

	local uIPadding2 = Instance.new("UIPadding")
	uIPadding2.Name = "UIPadding"
	uIPadding2.PaddingLeft = UDim.new(0, 20)
	uIPadding2.PaddingRight = UDim.new(0, 20)
	uIPadding2.Parent = elements

	local moveIcon = Instance.new("ImageButton")
	moveIcon.Name = "MoveIcon"
	moveIcon.Image = assets.transform
	moveIcon.ImageTransparency = 0.7
	moveIcon.AnchorPoint = Vector2.new(1, 0.5)
	moveIcon.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	moveIcon.BackgroundTransparency = 1
	moveIcon.BorderColor3 = Color3.fromRGB(0, 0, 0)
	moveIcon.BorderSizePixel = 0
	moveIcon.Position = UDim2.fromScale(1, 0.5)
	moveIcon.Size = UDim2.fromOffset(15, 15)
	moveIcon.Parent = elements
	moveIcon.Visible = not Settings.DragStyle or Settings.DragStyle == 1

	local interact = Instance.new("TextButton")
	interact.Name = "Interact"
	interact.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
	interact.Text = ""
	interact.TextColor3 = Color3.fromRGB(0, 0, 0)
	interact.TextSize = 14
	interact.AnchorPoint = Vector2.new(0.5, 0.5)
	interact.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	interact.BackgroundTransparency = 1
	interact.BorderColor3 = Color3.fromRGB(0, 0, 0)
	interact.BorderSizePixel = 0
	interact.Position = UDim2.fromScale(0.5, 0.5)
	interact.Size = UDim2.fromOffset(40, 40)
	interact.Parent = moveIcon

	local function ChangemoveIconState(State)
		if State == "Default" then
			Tween(moveIcon, TweenInfo.new(0.2, Enum.EasingStyle.Sine), {
				ImageTransparency = 0.7
			}):Play()
		elseif State == "Hover" then
			Tween(moveIcon, TweenInfo.new(0.2, Enum.EasingStyle.Sine), {
				ImageTransparency = 0.4
			}):Play()
		end
	end

	interact.MouseEnter:Connect(function()
		ChangemoveIconState("Hover")
	end)
	interact.MouseLeave:Connect(function()
		ChangemoveIconState("Default")
	end)

	local dragging_ = false
	local dragInput
	local dragStart
	local startPos

	local function update(input)
		local delta = input.Position - dragStart
		base.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end

	local function onDragStart(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging_ = true
			dragStart = input.Position
			startPos = base.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging_ = false
				end
			end)
		end
	end

	local function onDragUpdate(input)
		if dragging_ and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			dragInput = input
		end
	end

	if not Settings.DragStyle or Settings.DragStyle == 1 then
		interact.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				onDragStart(input)
			end
		end)

		interact.InputChanged:Connect(onDragUpdate)

		UserInputService.InputChanged:Connect(function(input)
			if input == dragInput and dragging_ then
				update(input)
			end
		end)

		interact.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging_ = false
			end
		end)
	elseif Settings.DragStyle == 2 then
		base.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				onDragStart(input)
			end
		end)

		base.InputChanged:Connect(onDragUpdate)

		UserInputService.InputChanged:Connect(function(input)
			if input == dragInput and dragging_ then
				update(input)
			end
		end)

		base.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging_ = false
			end
		end)
	end

	local currentTab = Instance.new("TextLabel")
	currentTab.Name = "CurrentTab"
	currentTab.FontFace = Font.new(assets.interFont)
	currentTab.RichText = true
	currentTab.Text = ""
	currentTab.RichText = true
	currentTab.TextColor3 = Color3.fromRGB(255, 255, 255)
	currentTab.TextSize = 13
	currentTab.TextTransparency = 0.1
	currentTab.TextTruncate = Enum.TextTruncate.SplitWord
	currentTab.TextXAlignment = Enum.TextXAlignment.Left
	currentTab.TextYAlignment = Enum.TextYAlignment.Top
	currentTab.AnchorPoint = Vector2.new(0, 0.5)
	currentTab.AutomaticSize = Enum.AutomaticSize.Y
	currentTab.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	currentTab.BackgroundTransparency = 1
	currentTab.BorderColor3 = Color3.fromRGB(0, 0, 0)
	currentTab.BorderSizePixel = 0
	currentTab.Position = UDim2.fromScale(0, 0.5)
	currentTab.Size = UDim2.fromScale(0.9, 0)
	currentTab.Parent = elements

	elements.Parent = topbar

	topbar.Parent = content

	content.Parent = base

	local globalSettings = Instance.new("Frame")
	globalSettings.Name = "GlobalSettings"
	globalSettings.AutomaticSize = Enum.AutomaticSize.XY
	globalSettings.BackgroundColor3 = Color3.fromRGB(14, 16, 24)
	globalSettings.BorderColor3 = Color3.fromRGB(0, 0, 0)
	globalSettings.BorderSizePixel = 0
	globalSettings.Position = UDim2.fromScale(0.298, 0.104)

	local globalSettingsUIStroke = Instance.new("UIStroke")
	globalSettingsUIStroke.Name = "GlobalSettingsUIStroke"
	globalSettingsUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	globalSettingsUIStroke.Color = Color3.fromRGB(236, 240, 248)
	globalSettingsUIStroke.Transparency = 0.9
	globalSettingsUIStroke.Parent = globalSettings

	local globalSettingsUICorner = Instance.new("UICorner")
	globalSettingsUICorner.Name = "GlobalSettingsUICorner"
	globalSettingsUICorner.CornerRadius = UDim.new(0, 10)
	globalSettingsUICorner.Parent = globalSettings

	local globalSettingsUIPadding = Instance.new("UIPadding")
	globalSettingsUIPadding.Name = "GlobalSettingsUIPadding"
	globalSettingsUIPadding.PaddingBottom = UDim.new(0, 10)
	globalSettingsUIPadding.PaddingTop = UDim.new(0, 10)
	globalSettingsUIPadding.Parent = globalSettings

	local globalSettingsUIListLayout = Instance.new("UIListLayout")
	globalSettingsUIListLayout.Name = "GlobalSettingsUIListLayout"
	globalSettingsUIListLayout.Padding = UDim.new(0, 5)
	globalSettingsUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	globalSettingsUIListLayout.Parent = globalSettings

	local globalSettingsUIScale = Instance.new("UIScale")
	globalSettingsUIScale.Name = "GlobalSettingsUIScale"
	globalSettingsUIScale.Scale = 1e-07
	globalSettingsUIScale.Parent = globalSettings
	globalSettings.Parent = base

	-- Добавляем пользовательское фоновое изображение
	local backgroundImage = Instance.new("ImageLabel")
	backgroundImage.Name = "CustomBackgroundImage"
	backgroundImage.Size = UDim2.new(1, 0, 1, 0)
	backgroundImage.Position = UDim2.new(0, 0, 0, 0)
	backgroundImage.BackgroundTransparency = 1
	backgroundImage.BorderSizePixel = 0
	backgroundImage.ZIndex = 0
	backgroundImage.ScaleType = Enum.ScaleType.Crop
	backgroundImage.ImageTransparency = 0.1  -- Немного прозрачное для лучшего вида

	-- Проверяем наличие пользовательского фона в настройках
	if Settings.CustomBackground then
		backgroundImage.Image = Settings.CustomBackground
	end

	backgroundImage.Parent = base

	base.Parent = macLib

	function WindowFunctions:UpdateTitle(NewTitle)
		title.Text = NewTitle
	end

	function WindowFunctions:UpdateSubtitle(NewSubtitle)
		subtitle.Text = NewSubtitle
	end

	local hovering
	local toggled = globalSettingsUIScale.Scale == 1 and true or false
	local function toggle()
		if not toggled then
			local intween = Tween(globalSettingsUIScale, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Scale = 1
			})
			intween:Play()
			intween.Completed:Wait()
			toggled = true
		elseif toggled then
			local outtween = Tween(globalSettingsUIScale, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Scale = 0
			})
			outtween:Play()
			outtween.Completed:Wait()
			toggled = false
		end
	end
	globalSettingsButton.MouseButton1Click:Connect(function()
		if not hasGlobalSetting then return end
		toggle()
	end)
	globalSettings.MouseEnter:Connect(function()
		hovering = true
	end)
	globalSettings.MouseLeave:Connect(function()
		hovering = false
	end)
	UserInputService.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1 and toggled and not hovering then
			toggle()
		end
	end)

	local BlurTarget = base

	local HS = HttpService
	local camera = workspace.CurrentCamera
	local MTREL = "Glass"
	local binds = {}
	local wedgeguid = HS:GenerateGUID(true)

	local DepthOfField

	for _,v in pairs(Lighting:GetChildren()) do
		if not v:IsA("DepthOfFieldEffect") and v:HasTag(".") then
			DepthOfField = Instance.new('DepthOfFieldEffect')
			DepthOfField.FarIntensity = 0
			DepthOfField.FocusDistance = 51.6
			DepthOfField.InFocusRadius = 50
			DepthOfField.NearIntensity = 1
			DepthOfField.Name = HS:GenerateGUID(true)
			DepthOfField:AddTag(".")
		elseif v:IsA("DepthOfFieldEffect") and v:HasTag(".") then
			DepthOfField = v
		end
	end

	if not DepthOfField then
		DepthOfField = Instance.new('DepthOfFieldEffect')
		DepthOfField.FarIntensity = 0
		DepthOfField.FocusDistance = 51.6
		DepthOfField.InFocusRadius = 50
		DepthOfField.NearIntensity = 1
		DepthOfField.Name = HS:GenerateGUID(true)
		DepthOfField:AddTag(".")
	end

	local frame = Instance.new('Frame')
	frame.Parent = BlurTarget
	frame.Size = UDim2.new(0.97, 0, 0.97, 0)
	frame.Position = UDim2.new(0.5, 0, 0.5, 0)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.BackgroundTransparency = 1
	frame.Name = HS:GenerateGUID(true)

	do
		local function IsNotNaN(x)
			return x == x
		end
		local continue = IsNotNaN(camera:ScreenPointToRay(0,0).Origin.x)
		while not continue do
			RunService.RenderStepped:Wait()
			continue = IsNotNaN(camera:ScreenPointToRay(0,0).Origin.x)
		end
	end

	local DrawQuad; do
		local acos, max, pi, sqrt = math.acos, math.max, math.pi, math.sqrt
		local sz = 0.2

		local function DrawTriangle(v1, v2, v3, p0, p1)
			local s1 = (v1 - v2).magnitude
			local s2 = (v2 - v3).magnitude
			local s3 = (v3 - v1).magnitude
			local smax = max(s1, s2, s3)
			local A, B, C
			if s1 == smax then
				A, B, C = v1, v2, v3
			elseif s2 == smax then
				A, B, C = v2, v3, v1
			elseif s3 == smax then
				A, B, C = v3, v1, v2
			end

			local para = ( (B-A).x*(C-A).x + (B-A).y*(C-A).y + (B-A).z*(C-A).z ) / (A-B).magnitude
			local perp = sqrt((C-A).magnitude^2 - para*para)
			local dif_para = (A - B).magnitude - para

			local st = CFrame.new(B, A)
			local za = CFrame.Angles(pi/2,0,0)

			local cf0 = st

			local Top_Look = (cf0 * za).lookVector
			local Mid_Point = A + CFrame.new(A, B).lookVector * para
			local Needed_Look = CFrame.new(Mid_Point, C).lookVector
			local dot = Top_Look.x*Needed_Look.x + Top_Look.y*Needed_Look.y + Top_Look.z*Needed_Look.z

			local ac = CFrame.Angles(0, 0, acos(dot))

			cf0 = cf0 * ac
			if ((cf0 * za).lookVector - Needed_Look).magnitude > 0.01 then
				cf0 = cf0 * CFrame.Angles(0, 0, -2*acos(dot))
			end
			cf0 = cf0 * CFrame.new(0, perp/2, -(dif_para + para/2))

			local cf1 = st * ac * CFrame.Angles(0, pi, 0)
			if ((cf1 * za).lookVector - Needed_Look).magnitude > 0.01 then
				cf1 = cf1 * CFrame.Angles(0, 0, 2*acos(dot))
			end
			cf1 = cf1 * CFrame.new(0, perp/2, dif_para/2)

			if not p0 then
				p0 = Instance.new('Part')
				p0.FormFactor = 'Custom'
				p0.TopSurface = 0
				p0.BottomSurface = 0
				p0.Anchored = true
				p0.CanCollide = false
				p0.CastShadow = false
				p0.Material = MTREL
				p0.Size = Vector3.new(sz, sz, sz)
				p0.Name = HS:GenerateGUID(true)
				local mesh = Instance.new('SpecialMesh', p0)
				mesh.MeshType = 2
				mesh.Name = wedgeguid
			end
			p0[wedgeguid].Scale = Vector3.new(0, perp/sz, para/sz)
			p0.CFrame = cf0

			if not p1 then
				p1 = p0:clone()
			end
			p1[wedgeguid].Scale = Vector3.new(0, perp/sz, dif_para/sz)
			p1.CFrame = cf1

			return p0, p1
		end

		function DrawQuad(v1, v2, v3, v4, parts)
			parts[1], parts[2] = DrawTriangle(v1, v2, v3, parts[1], parts[2])
			parts[3], parts[4] = DrawTriangle(v3, v2, v4, parts[3], parts[4])
		end
	end

	if binds[frame] then
		return binds[frame].parts
	end

	local parts = {}

	local parents = {}
	do
		local function add(child)
			if child:IsA'GuiObject' then
				parents[#parents + 1] = child
				add(child.Parent)
			end
		end
		add(frame)
	end

	local function IsVisible(instance)
		while instance do
			if instance:IsA("GuiObject") then
				if not instance.Visible then
					return false
				end
			elseif instance:IsA("ScreenGui") then
				if not instance.Enabled then
					return false
				end
				break
			end
			instance = instance.Parent
		end
		return true
	end

	local function UpdateOrientation(fetchProps)
		if not IsVisible(frame) or not acrylicBlur or unloaded then
			for _, pt in pairs(parts) do
				pt.Parent = nil
				DepthOfField.Enabled = false
				DepthOfField.Parent = nil
			end
			return
		end
		if not DepthOfField.Parent then
			DepthOfField.Parent = Lighting
		end
		DepthOfField.Enabled = true
		local properties = {
			Transparency = 0.98;
			BrickColor = BrickColor.new('Institutional white');
		}
		local zIndex = 1 - 0.05*frame.ZIndex

		local tl, br = frame.AbsolutePosition, frame.AbsolutePosition + frame.AbsoluteSize
		local tr, bl = Vector2.new(br.x, tl.y), Vector2.new(tl.x, br.y)
		do
			local rot = 0;
			for _, v in ipairs(parents) do
				rot = rot + v.Rotation
			end
			if rot ~= 0 and rot%180 ~= 0 then
				local mid = tl:lerp(br, 0.5)
				local s, c = math.sin(math.rad(rot)), math.cos(math.rad(rot))
				local vec = tl
				tl = Vector2.new(c*(tl.x - mid.x) - s*(tl.y - mid.y), s*(tl.x - mid.x) + c*(tl.y - mid.y)) + mid
				tr = Vector2.new(c*(tr.x - mid.x) - s*(tr.y - mid.y), s*(tr.x - mid.x) + c*(tr.y - mid.y)) + mid
				bl = Vector2.new(c*(bl.x - mid.x) - s*(bl.y - mid.y), s*(bl.x - mid.x) + c*(bl.y - mid.y)) + mid
				br = Vector2.new(c*(br.x - mid.x) - s*(br.y - mid.y), s*(br.x - mid.x) + c*(br.y - mid.y)) + mid
			end
		end
		DrawQuad(
			camera:ScreenPointToRay(tl.x, tl.y, zIndex).Origin, 
			camera:ScreenPointToRay(tr.x, tr.y, zIndex).Origin, 
			camera:ScreenPointToRay(bl.x, bl.y, zIndex).Origin, 
			camera:ScreenPointToRay(br.x, br.y, zIndex).Origin, 
			parts
		)
		if fetchProps then
			for _, pt in pairs(parts) do
				pt.Parent = camera
			end
			for propName, propValue in pairs(properties) do
				for _, pt in pairs(parts) do
					pt[propName] = propValue
				end
			end
		end
	end

	UpdateOrientation(true)

	RunService.RenderStepped:Connect(UpdateOrientation)

	function WindowFunctions:GlobalSetting(Settings)
		hasGlobalSetting = true
		local GlobalSettingFunctions = {}
		local globalSetting = Instance.new("TextButton")
		globalSetting.Name = "GlobalSetting"
		globalSetting.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
		globalSetting.Text = ""
		globalSetting.TextColor3 = Color3.fromRGB(244, 247, 252)
		globalSetting.TextSize = 14
		globalSetting.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		globalSetting.BackgroundTransparency = 1
		globalSetting.BorderColor3 = Color3.fromRGB(0, 0, 0)
		globalSetting.BorderSizePixel = 0
		globalSetting.Size = UDim2.fromOffset(200, 30)

		local globalSettingToggleUIPadding = Instance.new("UIPadding")
		globalSettingToggleUIPadding.Name = "GlobalSettingToggleUIPadding"
		globalSettingToggleUIPadding.PaddingLeft = UDim.new(0, 15)
		globalSettingToggleUIPadding.Parent = globalSetting

		local settingName = Instance.new("TextLabel")
		settingName.Name = "SettingName"
		settingName.FontFace = Font.new(assets.interFont)
		settingName.Text = Settings.Name
		settingName.RichText = true
		settingName.TextColor3 = Color3.fromRGB(255, 255, 255)
		settingName.TextSize = 13
		settingName.TextTransparency = 0.1
		settingName.TextTruncate = Enum.TextTruncate.SplitWord
		settingName.TextXAlignment = Enum.TextXAlignment.Left
		settingName.TextYAlignment = Enum.TextYAlignment.Top
		settingName.AnchorPoint = Vector2.new(0, 0.5)
		settingName.AutomaticSize = Enum.AutomaticSize.Y
		settingName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		settingName.BackgroundTransparency = 1
		settingName.BorderColor3 = Color3.fromRGB(0, 0, 0)
		settingName.BorderSizePixel = 0
		settingName.Position = UDim2.fromScale(1.3e-07, 0.5)
		settingName.Size = UDim2.new(1,-40,0,0)
		settingName.Parent = globalSetting

		local globalSettingToggleUIListLayout = Instance.new("UIListLayout")
		globalSettingToggleUIListLayout.Name = "GlobalSettingToggleUIListLayout"
		globalSettingToggleUIListLayout.Padding = UDim.new(0, 10)
		globalSettingToggleUIListLayout.FillDirection = Enum.FillDirection.Horizontal
		globalSettingToggleUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		globalSettingToggleUIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		globalSettingToggleUIListLayout.Parent = globalSetting

		local checkmark = Instance.new("TextLabel")
		checkmark.Name = "Checkmark"
		checkmark.FontFace = Font.new(
			assets.interFont,
			Enum.FontWeight.Medium,
			Enum.FontStyle.Normal
		)
		checkmark.Text = "✓"
		checkmark.TextColor3 = Color3.fromRGB(255, 255, 255)
		checkmark.TextSize = 13
		checkmark.TextTransparency = 1
		checkmark.TextXAlignment = Enum.TextXAlignment.Left
		checkmark.TextYAlignment = Enum.TextYAlignment.Top
		checkmark.AnchorPoint = Vector2.new(0, 0.5)
		checkmark.AutomaticSize = Enum.AutomaticSize.Y
		checkmark.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		checkmark.BackgroundTransparency = 1
		checkmark.BorderColor3 = Color3.fromRGB(0, 0, 0)
		checkmark.BorderSizePixel = 0
		checkmark.LayoutOrder = -1
		checkmark.Position = UDim2.fromScale(1.3e-07, 0.5)
		checkmark.Size = UDim2.fromOffset(-10, 0)
		checkmark.Parent = globalSetting

		globalSetting.Parent = globalSettings

		local tweensettings = {
			duration = 0.2,
			easingStyle = Enum.EasingStyle.Quint,
			transparencyIn = 0.2,
			transparencyOut = 0.5,
			checkSizeIncrease = 12,
			checkSizeDecrease = -globalSettingToggleUIListLayout.Padding.Offset,
			waitTime = 1
		}

		local tweens = {
			checkIn = Tween(checkmark, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
				Size = UDim2.new(checkmark.Size.X.Scale, tweensettings.checkSizeIncrease, checkmark.Size.Y.Scale, checkmark.Size.Y.Offset)
			}),
			checkOut = Tween(checkmark, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle),{
				Size = UDim2.new(checkmark.Size.X.Scale, tweensettings.checkSizeDecrease, checkmark.Size.Y.Scale, checkmark.Size.Y.Offset)
			}),
			nameIn = Tween(settingName, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle),{
				TextTransparency = tweensettings.transparencyIn
			}),
			nameOut = Tween(settingName, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle),{
				TextTransparency = tweensettings.transparencyOut
			})
		}

		local function Toggle(State)
			if not State then
				tweens.checkOut:Play()
				tweens.nameOut:Play()
				checkmark:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					if checkmark.AbsoluteSize.X <= 0 then
						checkmark.TextTransparency = 1
					end
				end)
			else
				tweens.checkIn:Play()
				tweens.nameIn:Play()
				checkmark:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
					if checkmark.AbsoluteSize.X > 0 then
						checkmark.TextTransparency = 0
					end
				end)
			end
		end

		local toggled = Settings.Default
		Toggle(toggled)

		globalSetting.MouseButton1Click:Connect(function()
			toggled = not toggled
			Toggle(toggled)

			task.spawn(function()
				if Settings.Callback then
					Settings.Callback(toggled)
				end
			end)
		end)

		function GlobalSettingFunctions:UpdateName(NewName)
			settingName.Text = NewName
		end

		function GlobalSettingFunctions:UpdateState(NewState)
			Toggle(NewState)
			toggled = NewState
		end

		return GlobalSettingFunctions
	end

	function WindowFunctions:TabGroup()
		local SectionFunctions = {}

		local tabGroup = Instance.new("Frame")
		tabGroup.Name = "Section"
		tabGroup.AutomaticSize = Enum.AutomaticSize.Y
		tabGroup.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		tabGroup.BackgroundTransparency = 1
		tabGroup.BorderColor3 = Color3.fromRGB(0, 0, 0)
		tabGroup.BorderSizePixel = 0
		tabGroup.Size = UDim2.fromScale(1, 0)

		local divider3 = Instance.new("Frame")
		divider3.Name = "Divider"
		divider3.AnchorPoint = Vector2.new(0.5, 1)
		divider3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		divider3.BackgroundTransparency = 0.9
		divider3.BorderColor3 = Color3.fromRGB(0, 0, 0)
		divider3.BorderSizePixel = 0
		divider3.Position = UDim2.fromScale(0.5, 1)
		divider3.Size = UDim2.new(1, -21, 0, 1)
		divider3.Parent = tabGroup

		local sectionTabSwitchers = Instance.new("Frame")
		sectionTabSwitchers.Name = "SectionTabSwitchers"
		sectionTabSwitchers.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		sectionTabSwitchers.BackgroundTransparency = 1
		sectionTabSwitchers.BorderColor3 = Color3.fromRGB(0, 0, 0)
		sectionTabSwitchers.BorderSizePixel = 0
		sectionTabSwitchers.Size = UDim2.fromScale(1, 1)

		local uIListLayout1 = Instance.new("UIListLayout")
		uIListLayout1.Name = "UIListLayout"
		uIListLayout1.Padding = UDim.new(0, 3)
		uIListLayout1.HorizontalAlignment = Enum.HorizontalAlignment.Center
		uIListLayout1.SortOrder = Enum.SortOrder.LayoutOrder
		uIListLayout1.Parent = sectionTabSwitchers

		local uIPadding1 = Instance.new("UIPadding")
		uIPadding1.Name = "UIPadding"
		uIPadding1.PaddingBottom = UDim.new(0, 15)
		uIPadding1.Parent = sectionTabSwitchers

		sectionTabSwitchers.Parent = tabGroup
		tabGroup.Parent = tabSwitchersScrollingFrame

		function SectionFunctions:Tab(Settings)
			local TabFunctions = {Settings = Settings}
			local tabSwitcher = Instance.new("TextButton")
			tabSwitcher.Name = "TabSwitcher"
			tabSwitcher.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
			tabSwitcher.Text = ""
			tabSwitcher.TextColor3 = Color3.fromRGB(244, 247, 252)
			tabSwitcher.TextSize = 14
			tabSwitcher.AutoButtonColor = false
			tabSwitcher.AnchorPoint = Vector2.new(0.5, 0)
			tabSwitcher.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			tabSwitcher.BackgroundTransparency = 1
			tabSwitcher.BorderColor3 = Color3.fromRGB(0, 0, 0)
			tabSwitcher.BorderSizePixel = 0
			tabSwitcher.Position = UDim2.fromScale(0.5, 0)
			tabSwitcher.Size = UDim2.new(1, -8, 0, 24)

			tabIndex += 1
			tabSwitcher.LayoutOrder = tabIndex

			local tabSwitcherUICorner = Instance.new("UICorner")
			tabSwitcherUICorner.Name = "TabSwitcherUICorner"
			tabSwitcherUICorner.Parent = tabSwitcher

			local tabSwitcherUIStroke = Instance.new("UIStroke")
			tabSwitcherUIStroke.Name = "TabSwitcherUIStroke"
			tabSwitcherUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			tabSwitcherUIStroke.Color = Color3.fromRGB(236, 240, 248)
			tabSwitcherUIStroke.Transparency = 1
			tabSwitcherUIStroke.Parent = tabSwitcher

			local tabSwitcherUIListLayout = Instance.new("UIListLayout")
			tabSwitcherUIListLayout.Name = "TabSwitcherUIListLayout"
			tabSwitcherUIListLayout.Padding = UDim.new(0, 9)
			tabSwitcherUIListLayout.FillDirection = Enum.FillDirection.Horizontal
			tabSwitcherUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
			tabSwitcherUIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
			tabSwitcherUIListLayout.Parent = tabSwitcher

			local tabImage

			if Settings.Image then
				tabImage = Instance.new("ImageLabel")
				tabImage.Name = "TabImage"
				tabImage.Image = Settings.Image
				tabImage.ImageTransparency = 0.1
				tabImage.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				tabImage.BackgroundTransparency = 1
				tabImage.BorderColor3 = Color3.fromRGB(0, 0, 0)
				tabImage.BorderSizePixel = 0
				tabImage.Size = UDim2.fromOffset(12, 12)
				tabImage.Parent = tabSwitcher
			end

			local tabSwitcherName = Instance.new("TextLabel")
			tabSwitcherName.Name = "TabSwitcherName"
			tabSwitcherName.FontFace = Font.new(
				assets.interFont,
				Enum.FontWeight.Medium,
				Enum.FontStyle.Normal
			)
			tabSwitcherName.Text = Settings.Name
			tabSwitcherName.RichText = true
			tabSwitcherName.TextColor3 = Color3.fromRGB(255, 255, 255)
			tabSwitcherName.TextSize = 12
			tabSwitcherName.TextTransparency = 0.1
			tabSwitcherName.TextTruncate = Enum.TextTruncate.SplitWord
			tabSwitcherName.TextXAlignment = Enum.TextXAlignment.Left
			tabSwitcherName.TextYAlignment = Enum.TextYAlignment.Top
			tabSwitcherName.AutomaticSize = Enum.AutomaticSize.Y
			tabSwitcherName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			tabSwitcherName.BackgroundTransparency = 1
			tabSwitcherName.BorderColor3 = Color3.fromRGB(0, 0, 0)
			tabSwitcherName.BorderSizePixel = 0
			tabSwitcherName.Size = UDim2.fromScale(1, 0)
			tabSwitcherName.Parent = tabSwitcher
			tabSwitcherName.LayoutOrder = 1

			local tabSwitcherUIPadding = Instance.new("UIPadding")
			tabSwitcherUIPadding.Name = "TabSwitcherUIPadding"
			tabSwitcherUIPadding.PaddingLeft = UDim.new(0, 4)
			tabSwitcherUIPadding.PaddingRight = UDim.new(0, 4)
			tabSwitcherUIPadding.PaddingTop = UDim.new(0, 1)
			tabSwitcherUIPadding.Parent = tabSwitcher

			tabSwitcher.Parent = sectionTabSwitchers

			local elements1 = Instance.new("Frame")
			elements1.Name = "Elements"
			elements1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			elements1.BackgroundTransparency = 1
			elements1.BorderColor3 = Color3.fromRGB(0, 0, 0)
			elements1.BorderSizePixel = 0
			elements1.Position = UDim2.fromOffset(0, 34)
			elements1.Size = UDim2.new(1, 0, 1, -34)
			elements1.ClipsDescendants = true

			local elementsUIPadding = Instance.new("UIPadding")
			elementsUIPadding.Name = "ElementsUIPadding"
			elementsUIPadding.PaddingRight = UDim.new(0, 5)
			elementsUIPadding.PaddingTop = UDim.new(0, 10)
			elementsUIPadding.PaddingBottom = UDim.new(0, 10)
			elementsUIPadding.Parent = elements1

			local elementsScrolling = Instance.new("ScrollingFrame")
			elementsScrolling.Name = "ElementsScrolling"
			elementsScrolling.AutomaticCanvasSize = Enum.AutomaticSize.Y
			elementsScrolling.BottomImage = ""
			elementsScrolling.CanvasSize = UDim2.new()
			elementsScrolling.ScrollBarImageTransparency = 0.3
			elementsScrolling.ScrollBarThickness = 1
			elementsScrolling.TopImage = ""
			elementsScrolling.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			elementsScrolling.BackgroundTransparency = 1
			elementsScrolling.BorderColor3 = Color3.fromRGB(0, 0, 0)
			elementsScrolling.BorderSizePixel = 0
			elementsScrolling.Size = UDim2.fromScale(1, 1)
			elementsScrolling.ClipsDescendants = false

			local elementsScrollingUIPadding = Instance.new("UIPadding")
			elementsScrollingUIPadding.Name = "ElementsScrollingUIPadding"
			elementsScrollingUIPadding.PaddingBottom = UDim.new(0, 5)
			elementsScrollingUIPadding.PaddingLeft = UDim.new(0, 11)
			elementsScrollingUIPadding.PaddingRight = UDim.new(0, 3)
			elementsScrollingUIPadding.PaddingTop = UDim.new(0, 5)
			elementsScrollingUIPadding.Parent = elementsScrolling

			local elementsScrollingUIListLayout = Instance.new("UIListLayout")
			elementsScrollingUIListLayout.Name = "ElementsScrollingUIListLayout"
			elementsScrollingUIListLayout.Padding = UDim.new(0, 4)
			elementsScrollingUIListLayout.FillDirection = Enum.FillDirection.Horizontal
			elementsScrollingUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
			elementsScrollingUIListLayout.Parent = elementsScrolling

			local left = Instance.new("Frame")
			left.Name = "Left"
			left.AutomaticSize = Enum.AutomaticSize.Y
			left.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			left.BackgroundTransparency = 1
			left.BorderColor3 = Color3.fromRGB(0, 0, 0)
			left.BorderSizePixel = 0
			left.Position = UDim2.fromScale(0, 0)
			left.Size = UDim2.new(0.5, -8, 0, 0)

			local leftUIListLayout = Instance.new("UIListLayout")
			leftUIListLayout.Name = "LeftUIListLayout"
			leftUIListLayout.Padding = UDim.new(0, 4)
			leftUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
			leftUIListLayout.Parent = left

			left.Parent = elementsScrolling

			local right = Instance.new("Frame")
			right.Name = "Right"
			right.AutomaticSize = Enum.AutomaticSize.Y
			right.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			right.BackgroundTransparency = 1
			right.BorderColor3 = Color3.fromRGB(0, 0, 0)
			right.BorderSizePixel = 0
			right.LayoutOrder = 1
			right.Position = UDim2.new(0.5, 4, 0, 0)
			right.Size = UDim2.new(0.5, -8, 0, 0)

			local rightUIListLayout = Instance.new("UIListLayout")
			rightUIListLayout.Name = "RightUIListLayout"
			rightUIListLayout.Padding = UDim.new(0, 4)
			rightUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
			rightUIListLayout.Parent = right

			right.Parent = elementsScrolling

			elementsScrolling.Parent = elements1

			function TabFunctions:Section(Settings)
				local SectionFunctions = {}
				local section = Instance.new("Frame")
				section.Name = "Section"
				section.AutomaticSize = Enum.AutomaticSize.Y
				section.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				section.BackgroundTransparency = 0.98
				section.BorderColor3 = Color3.fromRGB(0, 0, 0)
				section.BorderSizePixel = 0
				section.Position = UDim2.fromScale(0, 6.78e-08)
				section.Size = UDim2.fromScale(1, 0)
				section.ClipsDescendants = true
				section.Parent = Settings.Side == "Left" and left or right

				local sectionUICorner = Instance.new("UICorner")
				sectionUICorner.Name = "SectionUICorner"
				sectionUICorner.Parent = section

				local sectionUIStroke = Instance.new("UIStroke")
				sectionUIStroke.Name = "SectionUIStroke"
				sectionUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
				sectionUIStroke.Color = Color3.fromRGB(236, 240, 248)
				sectionUIStroke.Transparency = 0.3
				sectionUIStroke.Thickness = 1.5
				sectionUIStroke.Parent = section

				local sectionUIListLayout = Instance.new("UIListLayout")
				sectionUIListLayout.Name = "SectionUIListLayout"
				sectionUIListLayout.Padding = UDim.new(0, 3)
				sectionUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
				sectionUIListLayout.Parent = section

				local sectionUIPadding = Instance.new("UIPadding")
				sectionUIPadding.Name = "SectionUIPadding"
				sectionUIPadding.PaddingBottom = UDim.new(0, 6)
				sectionUIPadding.PaddingLeft = UDim.new(0, 8)
				sectionUIPadding.PaddingRight = UDim.new(0, 6)
				sectionUIPadding.PaddingTop = UDim.new(0, 6)
				sectionUIPadding.Parent = section

				function SectionFunctions:Button(Settings, Flag)
					local ButtonFunctions = {Settings = Settings}
					local button = Instance.new("Frame")
					button.Name = "Button"
					button.AutomaticSize = Enum.AutomaticSize.Y
					button.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					button.BackgroundTransparency = 1
					button.BorderColor3 = Color3.fromRGB(0, 0, 0)
					button.BorderSizePixel = 0
					button.Size = UDim2.new(1, 0, 0, 20)
					button.Parent = section

					local buttonInteract = Instance.new("TextButton")
					buttonInteract.Name = "ButtonInteract"
					buttonInteract.FontFace = Font.new(assets.interFont)
					buttonInteract.RichText = true
					buttonInteract.TextColor3 = Color3.fromRGB(255, 255, 255)
					buttonInteract.TextSize = 11
					buttonInteract.TextTransparency = 0.1
					buttonInteract.TextTruncate = Enum.TextTruncate.AtEnd
					buttonInteract.TextXAlignment = Enum.TextXAlignment.Left
					buttonInteract.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					buttonInteract.BackgroundTransparency = 1
					buttonInteract.BorderColor3 = Color3.fromRGB(0, 0, 0)
					buttonInteract.BorderSizePixel = 0
					buttonInteract.Size = UDim2.fromScale(1, 1)
					buttonInteract.Parent = button
					buttonInteract.Text = ButtonFunctions.Settings.Name

					local buttonImage = Instance.new("ImageLabel")
					buttonImage.Name = "ButtonImage"
					buttonImage.Image = assets.buttonImage
					buttonImage.ImageTransparency = 0.1
					buttonImage.AnchorPoint = Vector2.new(1, 0.5)
					buttonImage.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					buttonImage.BackgroundTransparency = 1
					buttonImage.BorderColor3 = Color3.fromRGB(0, 0, 0)
					buttonImage.BorderSizePixel = 0
					buttonImage.Position = UDim2.fromScale(1, 0.5)
					buttonImage.Size = UDim2.fromOffset(15, 15)
					buttonImage.Parent = button

					local TweenSettings = {
						DefaultTransparency = 0.1,
						HoverTransparency = 0,

						EasingStyle = Enum.EasingStyle.Sine
					}

					local function ChangeState(State)
						if State == "Idle" then
							Tween(buttonInteract, TweenInfo.new(0.2, TweenSettings.EasingStyle), {
								TextTransparency = TweenSettings.DefaultTransparency
							}):Play()
							Tween(buttonImage, TweenInfo.new(0.2, TweenSettings.EasingStyle), {
								ImageTransparency = TweenSettings.DefaultTransparency
							}):Play()
						elseif State == "Hover" then
							Tween(buttonInteract, TweenInfo.new(0.2, TweenSettings.EasingStyle), {
								TextTransparency = TweenSettings.HoverTransparency
							}):Play()
							Tween(buttonImage, TweenInfo.new(0.2, TweenSettings.EasingStyle), {
								ImageTransparency = TweenSettings.HoverTransparency
							}):Play()
						end
					end

					local function Callback()
						if ButtonFunctions.Settings.Callback then
							ButtonFunctions.Settings.Callback()
						end
					end

					buttonInteract.MouseEnter:Connect(function()
						ChangeState("Hover")
					end)
					buttonInteract.MouseLeave:Connect(function()
						ChangeState("Idle")
					end)

					buttonInteract.MouseButton1Click:Connect(Callback)
					function ButtonFunctions:UpdateName(Name)
						buttonInteract.Text = Name
					end
					function ButtonFunctions:SetVisibility(State)
						button.Visible = State
					end

					if Flag then
						MacLib.Options[Flag] = ButtonFunctions
					end
					return ButtonFunctions
				end

				function SectionFunctions:Toggle(Settings, Flag)
					local ToggleFunctions = { Settings = Settings, IgnoreConfig = false, Class = "Toggle" }
					local toggle = Instance.new("Frame")
					toggle.Name = "Toggle"
					toggle.AutomaticSize = Enum.AutomaticSize.Y
					toggle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					toggle.BackgroundTransparency = 1
					toggle.BorderColor3 = Color3.fromRGB(0, 0, 0)
					toggle.BorderSizePixel = 0
					toggle.Size = UDim2.new(1, 0, 0, 20)
					toggle.Parent = section

					local toggleName = Instance.new("TextLabel")
					toggleName.Name = "ToggleName"
					toggleName.FontFace = Font.new(assets.interFont)
					toggleName.Text = ToggleFunctions.Settings.Name
					toggleName.RichText = true
					toggleName.TextColor3 = Color3.fromRGB(255, 255, 255)
					toggleName.TextSize = 11
					toggleName.TextTransparency = 0.1
					toggleName.TextTruncate = Enum.TextTruncate.AtEnd
					toggleName.TextXAlignment = Enum.TextXAlignment.Left
					toggleName.TextYAlignment = Enum.TextYAlignment.Top
					toggleName.AnchorPoint = Vector2.new(0, 0.5)
					toggleName.AutomaticSize = Enum.AutomaticSize.Y
					toggleName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					toggleName.BackgroundTransparency = 1
					toggleName.BorderColor3 = Color3.fromRGB(0, 0, 0)
					toggleName.BorderSizePixel = 0
					toggleName.Position = UDim2.fromScale(0, 0.5)
					toggleName.Size = UDim2.new(1, -50, 0, 0)
					toggleName.Parent = toggle

					local toggle1 = Instance.new("ImageButton")
					toggle1.Name = "Toggle"
					toggle1.Image = assets.toggleBackground
					toggle1.ImageColor3 = Color3.fromRGB(87, 86, 86)
					toggle1.AutoButtonColor = false
					toggle1.AnchorPoint = Vector2.new(1, 0.5)
					toggle1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					toggle1.BackgroundTransparency = 1
					toggle1.BorderColor3 = Color3.fromRGB(0, 0, 0)
					toggle1.BorderSizePixel = 0
					toggle1.Position = UDim2.fromScale(1, 0.5)
					toggle1.Size = UDim2.fromOffset(28, 14)
					toggle1.ImageTransparency = 0.2

					local toggleUIPadding = Instance.new("UIPadding")
					toggleUIPadding.Name = "ToggleUIPadding"
					toggleUIPadding.PaddingBottom = UDim.new(0, 1)
					toggleUIPadding.PaddingLeft = UDim.new(0, -2)
					toggleUIPadding.PaddingRight = UDim.new(0, 3)
					toggleUIPadding.PaddingTop = UDim.new(0, 1)
					toggleUIPadding.Parent = toggle1

					local togglerHead = Instance.new("ImageLabel")
					togglerHead.Name = "TogglerHead"
					togglerHead.Image = assets.togglerHead
					togglerHead.ImageColor3 = Color3.fromRGB(255, 255, 255)
					togglerHead.AnchorPoint = Vector2.new(1, 0.5)
					togglerHead.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					togglerHead.BackgroundTransparency = 1
					togglerHead.BorderColor3 = Color3.fromRGB(0, 0, 0)
					togglerHead.BorderSizePixel = 0
					togglerHead.Position = UDim2.fromScale(0.5, 0.5)
					togglerHead.Size = UDim2.fromOffset(10, 10)
					togglerHead.ZIndex = 2
					togglerHead.Parent = toggle1
					togglerHead.ImageTransparency = 0.1

					toggle1.Parent = toggle

					local toggle1Transparency = {Enabled = 0, Disabled = 0.3}
					local togglerHeadTransparency = {Enabled = 0, Disabled = 0.5}

					local TweenSettings = {
						Info = TweenInfo.new(0.15, Enum.EasingStyle.Quad),

						EnabledPosition = UDim2.new(1, 0, 0.5, 0),
						DisabledPosition = UDim2.new(0.5, 0, 0.5, 0),
					}

					local togglebool = ToggleFunctions.Settings.Default

					local function NewState(State, callback)
						local transparencyValues = State and {toggle1Transparency.Enabled, togglerHeadTransparency.Enabled}
							or {toggle1Transparency.Disabled, togglerHeadTransparency.Disabled}
						local position = State and TweenSettings.EnabledPosition or TweenSettings.DisabledPosition

						Tween(toggle1, TweenSettings.Info, {
							ImageTransparency = transparencyValues[1]
						}):Play()

						Tween(togglerHead, TweenSettings.Info, {
							ImageTransparency = transparencyValues[2]
						}):Play()

						Tween(togglerHead, TweenSettings.Info, {
							Position = position
						}):Play()

						ToggleFunctions.State = State
						if callback then
							callback(togglebool)
						end
					end

					NewState(togglebool)

					local function Toggle()
						togglebool = not togglebool
						NewState(togglebool, ToggleFunctions.Settings.Callback)
					end

					toggle1.MouseButton1Click:Connect(Toggle)

					function ToggleFunctions:Toggle()
						Toggle()
					end
					function ToggleFunctions:UpdateState(State)
						togglebool = State
						NewState(togglebool, ToggleFunctions.Settings.Callback)
					end
					function ToggleFunctions:GetState()
						return togglebool
					end
					function ToggleFunctions:UpdateName(Name)
						toggleName.Text = Name
					end
					function ToggleFunctions:SetVisibility(State)
						toggle.Visible = State
					end

					if Flag then
						MacLib.Options[Flag] = ToggleFunctions
					end
					return ToggleFunctions
				end

				function SectionFunctions:Slider(Settings, Flag)
					local SliderFunctions = { Settings = Settings, IgnoreConfig = false, Class = "Slider" }
					local slider = Instance.new("Frame")
					slider.Name = "Slider"
					slider.AutomaticSize = Enum.AutomaticSize.Y
					slider.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					slider.BackgroundTransparency = 1
					slider.BorderColor3 = Color3.fromRGB(0, 0, 0)
					slider.BorderSizePixel = 0
					slider.Size = UDim2.new(1, 0, 0, 20)
					slider.Parent = section

					local sliderName = Instance.new("TextLabel")
					sliderName.Name = "SliderName"
					sliderName.FontFace = Font.new(assets.interFont)
					sliderName.Text = SliderFunctions.Settings.Name
					sliderName.RichText = true
					sliderName.TextColor3 = Color3.fromRGB(255, 255, 255)
					sliderName.TextSize = 11
					sliderName.TextTransparency = 0.1
					sliderName.TextTruncate = Enum.TextTruncate.AtEnd
					sliderName.TextXAlignment = Enum.TextXAlignment.Left
					sliderName.TextYAlignment = Enum.TextYAlignment.Top
					sliderName.AnchorPoint = Vector2.new(0, 0.5)
					sliderName.AutomaticSize = Enum.AutomaticSize.XY
					sliderName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					sliderName.BackgroundTransparency = 1
					sliderName.BorderColor3 = Color3.fromRGB(0, 0, 0)
					sliderName.BorderSizePixel = 0
					sliderName.Position = UDim2.fromScale(1.3e-07, 0.5)
					sliderName.Parent = slider

					local sliderElements = Instance.new("Frame")
					sliderElements.Name = "SliderElements"
					sliderElements.AnchorPoint = Vector2.new(1, 0)
					sliderElements.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					sliderElements.BackgroundTransparency = 1
					sliderElements.BorderColor3 = Color3.fromRGB(0, 0, 0)
					sliderElements.BorderSizePixel = 0
					sliderElements.Position = UDim2.fromScale(1, 0)
					sliderElements.Size = UDim2.fromScale(1, 1)

					local sliderValue = Instance.new("TextBox")
					sliderValue.Name = "SliderValue"
					sliderValue.FontFace = Font.new(assets.interFont)
					sliderValue.TextColor3 = Color3.fromRGB(255, 255, 255)
					sliderValue.TextSize = 12
					sliderValue.TextTransparency = 0.1
					--sliderValue.TextTruncate = Enum.TextTruncate.AtEnd
					sliderValue.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					sliderValue.BackgroundTransparency = 0.95
					sliderValue.BorderColor3 = Color3.fromRGB(0, 0, 0)
					sliderValue.BorderSizePixel = 0
					sliderValue.LayoutOrder = 1
					sliderValue.Position = UDim2.fromScale(-0.0789, 0.171)
					sliderValue.Size = UDim2.fromOffset(41, 21)
					sliderValue.ClipsDescendants = true

					local sliderValueUICorner = Instance.new("UICorner")
					sliderValueUICorner.Name = "SliderValueUICorner"
					sliderValueUICorner.CornerRadius = UDim.new(0, 4)
					sliderValueUICorner.Parent = sliderValue

					local sliderValueUIStroke = Instance.new("UIStroke")
					sliderValueUIStroke.Name = "SliderValueUIStroke"
					sliderValueUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					sliderValueUIStroke.Color = Color3.fromRGB(236, 240, 248)
					sliderValueUIStroke.Transparency = 0.3
					sliderValueUIStroke.Thickness = 1.5
					sliderValueUIStroke.Parent = sliderValue

					local sliderValueUIPadding = Instance.new("UIPadding")
					sliderValueUIPadding.Name = "SliderValueUIPadding"
					sliderValueUIPadding.PaddingLeft = UDim.new(0, 2)
					sliderValueUIPadding.PaddingRight = UDim.new(0, 2)
					sliderValueUIPadding.Parent = sliderValue

					sliderValue.Parent = sliderElements

					local sliderElementsUIListLayout = Instance.new("UIListLayout")
					sliderElementsUIListLayout.Name = "SliderElementsUIListLayout"
					sliderElementsUIListLayout.Padding = UDim.new(0, 20)
					sliderElementsUIListLayout.FillDirection = Enum.FillDirection.Horizontal
					sliderElementsUIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
					sliderElementsUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
					sliderElementsUIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
					sliderElementsUIListLayout.Parent = sliderElements

					local sliderBar = Instance.new("ImageLabel")
					sliderBar.Name = "SliderBar"
					sliderBar.Image = assets.sliderbar
					sliderBar.ImageColor3 = Color3.fromRGB(87, 86, 86)
					sliderBar.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					sliderBar.BackgroundTransparency = 1
					sliderBar.BorderColor3 = Color3.fromRGB(0, 0, 0)
					sliderBar.BorderSizePixel = 0
					sliderBar.Position = UDim2.fromScale(0.219, 0.457)
					sliderBar.Size = UDim2.fromOffset(123, 3)

					local sliderHead = Instance.new("ImageButton")
					sliderHead.Name = "SliderHead"
					sliderHead.Image = assets.sliderhead
					sliderHead.AnchorPoint = Vector2.new(0.5, 0.5)
					sliderHead.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					sliderHead.BackgroundTransparency = 1
					sliderHead.BorderColor3 = Color3.fromRGB(0, 0, 0)
					sliderHead.BorderSizePixel = 0
					sliderHead.Position = UDim2.fromScale(1, 0.5)
					sliderHead.Size = UDim2.fromOffset(12, 12)
					sliderHead.Parent = sliderBar

					sliderBar.Parent = sliderElements

					local sliderElementsUIPadding = Instance.new("UIPadding")
					sliderElementsUIPadding.Name = "SliderElementsUIPadding"
					sliderElementsUIPadding.PaddingTop = UDim.new(0, 3)
					sliderElementsUIPadding.Parent = sliderElements

					sliderElements.Parent = slider

					local dragging = false

					local DisplayMethods = {
						Hundredths = function(sliderValue) -- Deprecated use Settings.Precision
							return string.format("%.2f", sliderValue)
						end,
						Tenths = function(sliderValue) -- Deprecated use Settings.Precision
							return string.format("%.1f", sliderValue)
						end,
						Round = function(sliderValue, precision)
							if precision then
								return string.format("%." .. precision .. "f", sliderValue)
							else
								return tostring(math.round(sliderValue))
							end
						end,
						Degrees = function(sliderValue, precision)
							local formattedValue = precision and string.format("%." .. precision .. "f", sliderValue) or tostring(sliderValue)
							return formattedValue .. "°"
						end,
						Percent = function(sliderValue, precision)
							local percentage = (sliderValue - SliderFunctions.Settings.Minimum) / (SliderFunctions.Settings.Maximum - SliderFunctions.Settings.Minimum) * 100
							return precision and string.format("%." .. precision .. "f", percentage) .. "%" or tostring(math.round(percentage)) .. "%"
						end,
						Value = function(sliderValue, precision)
							return precision and string.format("%." .. precision .. "f", sliderValue) or tostring(sliderValue)
						end
					}

					local ValueDisplayMethod = DisplayMethods[SliderFunctions.Settings.DisplayMethod] or DisplayMethods.Value
					local finalValue

					local function SetValue(val, ignorecallback)
						local posXScale

						if typeof(val) == "Instance" then
							local input = val
							posXScale = math.clamp((input.Position.X - sliderBar.AbsolutePosition.X) / sliderBar.AbsoluteSize.X, 0, 1)
						else
							local value = val
							posXScale = (value - SliderFunctions.Settings.Minimum) / (SliderFunctions.Settings.Maximum - Settings.Minimum)
						end

						local pos = UDim2.new(posXScale, 0, 0.5, 0)
						sliderHead.Position = pos

						finalValue = posXScale * (SliderFunctions.Settings.Maximum - SliderFunctions.Settings.Minimum) + Settings.Minimum

						sliderValue.Text = (Settings.Prefix or "") .. ValueDisplayMethod(finalValue, SliderFunctions.Settings.Precision) .. (Settings.Suffix or "")

						if not ignorecallback then
							task.spawn(function()
								if SliderFunctions.Settings.Callback then
									SliderFunctions.Settings.Callback(finalValue)
								end
							end)
						end

						SliderFunctions.Value = finalValue
					end

					SetValue(SliderFunctions.Settings.Default, true)

					sliderHead.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							dragging = true
							SetValue(input)
						end
					end)

					sliderHead.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							dragging = false
							if SliderFunctions.Settings.onInputComplete then
								SliderFunctions.Settings.onInputComplete(finalValue)
							end
						end
					end)

					sliderValue.FocusLost:Connect(function(enterPressed)
						local inputText = sliderValue.Text
						local value, isPercent = inputText:match("^(%-?%d+%.?%d*)(%%?)$")

						if value then
							value = tonumber(value)
							isPercent = isPercent == "%"

							if isPercent then
								value = SliderFunctions.Settings.Minimum + (value / 100) * (SliderFunctions.Settings.Maximum - SliderFunctions.Settings.Minimum)
							end

							local newValue = math.clamp(value, SliderFunctions.Settings.Minimum, SliderFunctions.Settings.Maximum)
							SetValue(newValue)
						else
							sliderValue.Text = ValueDisplayMethod(sliderValue)
						end

						if SliderFunctions.Settings.onInputComplete then
							SliderFunctions.Settings.onInputComplete(finalValue)
						end
					end)

					UserInputService.InputChanged:Connect(function(input)
						if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
							SetValue(input)
						end
					end)

					local function updateSliderBarSize()
						local padding = sliderElementsUIListLayout.Padding.Offset
						local sliderValueWidth = sliderValue.AbsoluteSize.X
						local sliderNameWidth = sliderName.AbsoluteSize.X
						local totalWidth = sliderElements.AbsoluteSize.X

						local newBarWidth = (totalWidth - (padding + sliderValueWidth + sliderNameWidth + 20)) / baseUIScale.Scale
						sliderBar.Size = UDim2.new(sliderBar.Size.X.Scale, newBarWidth, sliderBar.Size.Y.Scale, sliderBar.Size.Y.Offset)
					end

					updateSliderBarSize()

					sliderName:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSliderBarSize)
					section:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateSliderBarSize)

					function SliderFunctions:UpdateName(Name)
						sliderName = Name
					end
					function SliderFunctions:SetVisibility(State)
						slider.Visible = State
					end
					function SliderFunctions:UpdateValue(Value)
						SetValue(tonumber(Value), true)
					end
					function SliderFunctions:GetValue()
						return finalValue
					end

					if Flag then
						MacLib.Options[Flag] = SliderFunctions
					end
					return SliderFunctions
				end

				function SectionFunctions:Input(Settings, Flag)
					local InputFunctions = { Settings = Settings, IgnoreConfig = false, Class = "Input" }
					local input = Instance.new("Frame")
					input.Name = "Input"
					input.AutomaticSize = Enum.AutomaticSize.Y
					input.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					input.BackgroundTransparency = 1
					input.BorderColor3 = Color3.fromRGB(0, 0, 0)
					input.BorderSizePixel = 0
					input.Size = UDim2.new(1, 0, 0, 20)
					input.Parent = section

					local inputName = Instance.new("TextLabel")
					inputName.Name = "InputName"
					inputName.FontFace = Font.new(assets.interFont)
					inputName.Text = InputFunctions.Settings.Name
					inputName.RichText = true
					inputName.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputName.TextSize = 11
					inputName.TextTransparency = 0.5
					inputName.TextTruncate = Enum.TextTruncate.AtEnd
					inputName.TextXAlignment = Enum.TextXAlignment.Left
					inputName.TextYAlignment = Enum.TextYAlignment.Top
					inputName.AnchorPoint = Vector2.new(0, 0.5)
					inputName.AutomaticSize = Enum.AutomaticSize.XY
					inputName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputName.BackgroundTransparency = 1
					inputName.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputName.BorderSizePixel = 0
					inputName.Position = UDim2.fromScale(0, 0.5)
					inputName.Parent = input

					local inputBox = Instance.new("TextBox")
					inputBox.Name = "InputBox"
					inputBox.FontFace = Font.new(assets.interFont)
					inputBox.Text = "Hello world!"
					inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputBox.TextSize = 12
					inputBox.TextTransparency = 0.1
					inputBox.AnchorPoint = Vector2.new(1, 0.5)
					inputBox.AutomaticSize = Enum.AutomaticSize.X
					inputBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputBox.BackgroundTransparency = 0.95
					inputBox.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputBox.BorderSizePixel = 0
					inputBox.ClipsDescendants = true
					inputBox.LayoutOrder = 1
					inputBox.Position = UDim2.fromScale(1, 0.5)
					inputBox.Size = UDim2.fromOffset(21, 21)
					inputBox.TextXAlignment = Enum.TextXAlignment.Right

					local inputBoxUICorner = Instance.new("UICorner")
					inputBoxUICorner.Name = "InputBoxUICorner"
					inputBoxUICorner.CornerRadius = UDim.new(0, 4)
					inputBoxUICorner.Parent = inputBox

					local inputBoxUIStroke = Instance.new("UIStroke")
					inputBoxUIStroke.Name = "InputBoxUIStroke"
					inputBoxUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					inputBoxUIStroke.Color = Color3.fromRGB(236, 240, 248)
					inputBoxUIStroke.Transparency = 0.9
					inputBoxUIStroke.Parent = inputBox

					local inputBoxUIPadding = Instance.new("UIPadding")
					inputBoxUIPadding.Name = "InputBoxUIPadding"
					inputBoxUIPadding.PaddingLeft = UDim.new(0, 5)
					inputBoxUIPadding.PaddingRight = UDim.new(0, 5)
					inputBoxUIPadding.Parent = inputBox

					local inputBoxUISizeConstraint = Instance.new("UISizeConstraint")
					inputBoxUISizeConstraint.Name = "InputBoxUISizeConstraint"
					inputBoxUISizeConstraint.Parent = inputBox

					inputBox.Parent = input

					local Input = input
					local InputBox = inputBox
					local InputName = inputName
					local Constraint = inputBoxUISizeConstraint

					local function applyCharacterLimit(value)
						if InputFunctions.Settings.CharacterLimit then
							return value:sub(1, InputFunctions.Settings.CharacterLimit)
						end
						return value
					end

					local CharacterSubs = {
						All = function(value)
							return applyCharacterLimit(value)
						end,
						Numeric = function(value)
							local result = value:match("^%-?%d*$") and value or value:gsub("[^%d-]", ""):gsub("(%-)", function(match, pos)
								return pos == 1 and match or ""
							end)
							return applyCharacterLimit(result)
						end,
						Alphabetic = function(value)
							return applyCharacterLimit(value:gsub("[^a-zA-Z ]", ""))
						end,
						AlphaNumeric = function(value)
							return applyCharacterLimit(value:gsub("[^a-zA-Z0-9]", ""))
						end,
					}

					local AcceptedCharacters

					if type(InputFunctions.Settings.AcceptedCharacters) == "function" then
						AcceptedCharacters = InputFunctions.Settings.AcceptedCharacters
					else
						AcceptedCharacters = CharacterSubs[InputFunctions.Settings.AcceptedCharacters] or CharacterSubs.All
					end

					InputBox.AutomaticSize = Enum.AutomaticSize.X

					local function checkSize()
						local nameWidth = InputName.AbsoluteSize.X
						local totalWidth = Input.AbsoluteSize.X

						local maxWidth = (totalWidth - nameWidth - 20) / baseUIScale.Scale
						Constraint.MaxSize = Vector2.new(maxWidth, 9e9)
					end

					checkSize()
					InputName:GetPropertyChangedSignal("AbsoluteSize"):Connect(checkSize)

					InputBox.FocusLost:Connect(function()
						local inputText = InputBox.Text
						local filteredText = AcceptedCharacters(inputText)
						InputBox.Text = filteredText
						task.spawn(function()
							if InputFunctions.Settings.Callback then
								InputFunctions.Settings.Callback(filteredText)
							end
						end)
					end)
					InputBox.Text = InputFunctions.Settings.Default or ""
					InputBox.PlaceholderText = InputFunctions.Settings.Placeholder or ""

					InputBox:GetPropertyChangedSignal("Text"):Connect(function()
						InputBox.Text = AcceptedCharacters(InputBox.Text)
						if InputFunctions.Settings.onChanged then
							InputFunctions.Settings.onChanged(InputBox.Text)
						end
						InputFunctions.Text = InputBox.Text
					end)

					function InputFunctions:UpdateName(Name)
						inputName.Text = Name
					end
					function InputFunctions:SetVisibility(State)
						input.Visible = State
					end
					function InputFunctions:GetInput()
						return InputBox.Text
					end
					function InputFunctions:UpdatePlaceholder(Placeholder)
						inputBox.PlaceholderText = Placeholder
					end
					function InputFunctions:UpdateText(Text)
						local filteredText = AcceptedCharacters(Text)
						InputBox.Text = filteredText
						InputFunctions.Text = filteredText
						task.spawn(function()
							if InputFunctions.Settings.Callback then
								InputFunctions.Settings.Callback(filteredText)
							end
						end)
					end

					if Flag then
						MacLib.Options[Flag] = InputFunctions
					end
					return InputFunctions
				end

				function SectionFunctions:Keybind(Settings, Flag)
					local KeybindFunctions = { Settings = Settings, IgnoreConfig = false, Class = "Keybind" }
					local keybind = Instance.new("Frame")
					keybind.Name = "Keybind"
					keybind.AutomaticSize = Enum.AutomaticSize.Y
					keybind.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					keybind.BackgroundTransparency = 1
					keybind.BorderColor3 = Color3.fromRGB(0, 0, 0)
					keybind.BorderSizePixel = 0
					keybind.Size = UDim2.new(1, 0, 0, 20)
					keybind.Parent = section

					local keybindName = Instance.new("TextLabel")
					keybindName.Name = "KeybindName"
					keybindName.FontFace = Font.new(assets.interFont)
					keybindName.Text = KeybindFunctions.Settings.Name
					keybindName.RichText = true
					keybindName.TextColor3 = Color3.fromRGB(255, 255, 255)
					keybindName.TextSize = 11
					keybindName.TextTransparency = 0.5
					keybindName.TextTruncate = Enum.TextTruncate.AtEnd
					keybindName.TextXAlignment = Enum.TextXAlignment.Left
					keybindName.TextYAlignment = Enum.TextYAlignment.Top
					keybindName.AnchorPoint = Vector2.new(0, 0.5)
					keybindName.AutomaticSize = Enum.AutomaticSize.XY
					keybindName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					keybindName.BackgroundTransparency = 1
					keybindName.BorderColor3 = Color3.fromRGB(0, 0, 0)
					keybindName.BorderSizePixel = 0
					keybindName.Position = UDim2.fromScale(0, 0.5)
					keybindName.Parent = keybind

					local binderBox = Instance.new("TextBox")
					binderBox.Name = "BinderBox"
					binderBox.CursorPosition = -1
					binderBox.FontFace = Font.new(assets.interFont)
					binderBox.PlaceholderText = "..."
					binderBox.Text = ""
					binderBox.TextColor3 = Color3.fromRGB(255, 255, 255)
					binderBox.TextSize = 12
					binderBox.TextTransparency = 0.1
					binderBox.AnchorPoint = Vector2.new(1, 0.5)
					binderBox.AutomaticSize = Enum.AutomaticSize.X
					binderBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					binderBox.BackgroundTransparency = 0.95
					binderBox.BorderColor3 = Color3.fromRGB(0, 0, 0)
					binderBox.BorderSizePixel = 0
					binderBox.ClipsDescendants = true
					binderBox.LayoutOrder = 1
					binderBox.Position = UDim2.fromScale(1, 0.5)
					binderBox.Size = UDim2.fromOffset(21, 21)

					local binderBoxUICorner = Instance.new("UICorner")
					binderBoxUICorner.Name = "BinderBoxUICorner"
					binderBoxUICorner.CornerRadius = UDim.new(0, 4)
					binderBoxUICorner.Parent = binderBox

					local binderBoxUIStroke = Instance.new("UIStroke")
					binderBoxUIStroke.Name = "BinderBoxUIStroke"
					binderBoxUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					binderBoxUIStroke.Color = Color3.fromRGB(236, 240, 248)
					binderBoxUIStroke.Transparency = 0.9
					binderBoxUIStroke.Parent = binderBox

					local binderBoxUIPadding = Instance.new("UIPadding")
					binderBoxUIPadding.Name = "BinderBoxUIPadding"
					binderBoxUIPadding.PaddingLeft = UDim.new(0, 5)
					binderBoxUIPadding.PaddingRight = UDim.new(0, 5)
					binderBoxUIPadding.Parent = binderBox

					local binderBoxUISizeConstraint = Instance.new("UISizeConstraint")
					binderBoxUISizeConstraint.Name = "BinderBoxUISizeConstraint"
					binderBoxUISizeConstraint.Parent = binderBox

					binderBox.Parent = keybind

					local focused
					local isBinding = false
					local reset = false
					local binded = KeybindFunctions.Settings.Default

					local function resetFocusState()
						focused = false
						isBinding = false
						binderBox:ReleaseFocus()
					end

					if binded then
						binderBox.Text = binded.Name
					end

					binderBox.Focused:Connect(function()
						focused = true
					end)

					binderBox.FocusLost:Connect(function()
						focused = false
					end)

					UserInputService.InputBegan:Connect(function(inp)
						if focused and not isBinding then
							isBinding = true

							local Event
							Event = UserInputService.InputBegan:Connect(function(input)
								if KeybindFunctions.Settings.Blacklist and (table.find(KeybindFunctions.KeybindFunctions.Settings.Blacklist, input.KeyCode) or table.find(KeybindFunctions.Settings.Blacklist, input.UserInputType)) then
									binderBox:ReleaseFocus()
									resetFocusState()
									Event:Disconnect()
									return
								end

								if input.UserInputType == Enum.UserInputType.Keyboard then
									binded = input.KeyCode
									binderBox.Text = input.KeyCode.Name
								elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
									binded = input.UserInputType
									binderBox.Text = input.UserInputType.Name
								end

								if KeybindFunctions.Settings.onBinded then
									KeybindFunctions.Settings.onBinded(binded)
								end
								reset = true
								resetFocusState()
								Event:Disconnect()
							end)
						else
							if not reset and (inp.KeyCode == binded or inp.UserInputType == binded) then
								if KeybindFunctions.Settings.Callback then
									KeybindFunctions.Settings.Callback(binded)
								end
								if KeybindFunctions.Settings.onBindHeld then
									KeybindFunctions.Settings.onBindHeld(true, binded)
								end
							else
								reset = false
							end
						end
					end)

					UserInputService.InputEnded:Connect(function(inp)
						if not focused and not isBinding then
							if inp.KeyCode == binded or inp.UserInputType == binded then
								if Settings.onBindHeld then
									Settings.onBindHeld(false, binded)
								end
							end
						end
					end)

					function KeybindFunctions:Bind(Key)
						binded = Key
						binderBox.Text = Key.Name
					end

					function KeybindFunctions:Unbind()
						binded = nil
						binderBox.Text = ""
					end

					function KeybindFunctions:GetBind()
						return binded
					end

					function KeybindFunctions:UpdateName(Name)
						keybindName = Name
					end

					function KeybindFunctions:SetVisibility(State)
						keybind.Visible = State
					end

					if Flag then
						MacLib.Options[Flag] = KeybindFunctions
					end

					return KeybindFunctions
				end

				function SectionFunctions:Dropdown(Settings, Flag)
					local DropdownFunctions = { Settings = Settings, IgnoreConfig = false, Class = "Dropdown" }
					local Selected = {}
					local OptionObjs = {}

					local dropdown = Instance.new("Frame")
					dropdown.Name = "Dropdown"
					dropdown.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					dropdown.BackgroundTransparency = 0.985
					dropdown.BorderColor3 = Color3.fromRGB(0, 0, 0)
					dropdown.BorderSizePixel = 0
					dropdown.Size = UDim2.new(1, 0, 0, 20)
					dropdown.Parent = section
					dropdown.ClipsDescendants = true

					local dropdownUIPadding = Instance.new("UIPadding")
					dropdownUIPadding.Name = "DropdownUIPadding"
					dropdownUIPadding.PaddingLeft = UDim.new(0, 15)
					dropdownUIPadding.PaddingRight = UDim.new(0, 15)
					dropdownUIPadding.Parent = dropdown

					local interact = Instance.new("TextButton")
					interact.Name = "Interact"
					interact.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
					interact.Text = ""
					interact.TextColor3 = Color3.fromRGB(244, 247, 252)
					interact.TextSize = 14
					interact.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					interact.BackgroundTransparency = 1
					interact.BorderColor3 = Color3.fromRGB(0, 0, 0)
					interact.BorderSizePixel = 0
					interact.Size = UDim2.new(1, 0, 0, 20)
					interact.Parent = dropdown

					local dropdownName = Instance.new("TextLabel")
					dropdownName.Name = "DropdownName"
					dropdownName.FontFace = Font.new(assets.interFont)
					dropdownName.Text = Settings.Default and (DropdownFunctions.Settings.Name .. " • " .. table.concat(Selected, ", ")) or (DropdownFunctions.Settings.Name .. "...")
					dropdownName.RichText = true
					dropdownName.TextColor3 = Color3.fromRGB(255, 255, 255)
					dropdownName.TextSize = 11
					dropdownName.TextTransparency = 0.1
					dropdownName.TextTruncate = Enum.TextTruncate.SplitWord
					dropdownName.TextXAlignment = Enum.TextXAlignment.Left
					dropdownName.AutomaticSize = Enum.AutomaticSize.Y
					dropdownName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					dropdownName.BackgroundTransparency = 1
					dropdownName.BorderColor3 = Color3.fromRGB(0, 0, 0)
					dropdownName.BorderSizePixel = 0
					dropdownName.Size = UDim2.new(1, -20, 0, 20)
					dropdownName.Parent = dropdown

					local dropdownUIStroke = Instance.new("UIStroke")
					dropdownUIStroke.Name = "DropdownUIStroke"
					dropdownUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					dropdownUIStroke.Color = Color3.fromRGB(236, 240, 248)
					dropdownUIStroke.Transparency = 0.95
					dropdownUIStroke.Parent = dropdown

					local dropdownUICorner = Instance.new("UICorner")
					dropdownUICorner.Name = "DropdownUICorner"
					dropdownUICorner.CornerRadius = UDim.new(0, 6)
					dropdownUICorner.Parent = dropdown

					local dropdownImage = Instance.new("ImageLabel")
					dropdownImage.Name = "DropdownImage"
					dropdownImage.Image = assets.dropdown
					dropdownImage.ImageTransparency = 0.5
					dropdownImage.AnchorPoint = Vector2.new(1, 0)
					dropdownImage.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					dropdownImage.BackgroundTransparency = 1
					dropdownImage.BorderColor3 = Color3.fromRGB(0, 0, 0)
					dropdownImage.BorderSizePixel = 0
					dropdownImage.Position = UDim2.new(1, 0, 0, 12)
					dropdownImage.Size = UDim2.fromOffset(14, 14)
					dropdownImage.Parent = dropdown

					local dropdownFrame = Instance.new("Frame")
					dropdownFrame.Name = "DropdownFrame"
					dropdownFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					dropdownFrame.BackgroundTransparency = 1
					dropdownFrame.BorderColor3 = Color3.fromRGB(0, 0, 0)
					dropdownFrame.BorderSizePixel = 0
					dropdownFrame.ClipsDescendants = true
					dropdownFrame.Size = UDim2.fromScale(1, 1)
					dropdownFrame.Visible = false
					dropdownFrame.AutomaticSize = Enum.AutomaticSize.Y

					local dropdownFrameUIPadding = Instance.new("UIPadding")
					dropdownFrameUIPadding.Name = "DropdownFrameUIPadding"
					dropdownFrameUIPadding.PaddingTop = UDim.new(0, 22)
					dropdownFrameUIPadding.PaddingBottom = UDim.new(0, 10)
					dropdownFrameUIPadding.Parent = dropdownFrame

					local dropdownFrameUIListLayout = Instance.new("UIListLayout")
					dropdownFrameUIListLayout.Name = "DropdownFrameUIListLayout"
					dropdownFrameUIListLayout.Padding = UDim.new(0, 5)
					dropdownFrameUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
					dropdownFrameUIListLayout.Parent = dropdownFrame

					local search = Instance.new("Frame")
					search.Name = "Search"
					search.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					search.BackgroundTransparency = 0.95
					search.BorderColor3 = Color3.fromRGB(0, 0, 0)
					search.BorderSizePixel = 0
					search.LayoutOrder = -1
					search.Size = UDim2.new(1, 0, 0, 30)
					search.Parent = dropdownFrame
					search.Visible = DropdownFunctions.Settings.Search

					local sectionUICorner = Instance.new("UICorner")
					sectionUICorner.Name = "SectionUICorner"
					sectionUICorner.Parent = search

					local searchIcon = Instance.new("ImageLabel")
					searchIcon.Name = "SearchIcon"
					searchIcon.Image = assets.searchIcon
					searchIcon.ImageColor3 = Color3.fromRGB(180, 180, 180)
					searchIcon.AnchorPoint = Vector2.new(0, 0.5)
					searchIcon.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					searchIcon.BackgroundTransparency = 1
					searchIcon.BorderColor3 = Color3.fromRGB(0, 0, 0)
					searchIcon.BorderSizePixel = 0
					searchIcon.Position = UDim2.fromScale(0, 0.5)
					searchIcon.Size = UDim2.fromOffset(12, 12)
					searchIcon.Parent = search

					local uIPadding = Instance.new("UIPadding")
					uIPadding.Name = "UIPadding"
					uIPadding.PaddingLeft = UDim.new(0, 15)
					uIPadding.Parent = search

					local searchBox = Instance.new("TextBox")
					searchBox.Name = "SearchBox"
					searchBox.CursorPosition = -1
					searchBox.FontFace = Font.new(
						assets.interFont,
						Enum.FontWeight.Medium,
						Enum.FontStyle.Normal
					)
					searchBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 150)
					searchBox.PlaceholderText = "Search..."
					searchBox.Text = ""
					searchBox.TextColor3 = Color3.fromRGB(200, 200, 200)
					searchBox.TextSize = 14
					searchBox.TextXAlignment = Enum.TextXAlignment.Left
					searchBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					searchBox.BackgroundTransparency = 1
					searchBox.BorderColor3 = Color3.fromRGB(0, 0, 0)
					searchBox.BorderSizePixel = 0
					searchBox.Size = UDim2.fromScale(1, 1)

					local function CalculateDropdownSize()
						local totalHeight = 0
						local visibleChildrenCount = 0
						local padding = dropdownFrameUIPadding.PaddingTop.Offset + dropdownFrameUIPadding.PaddingBottom.Offset

						for _, v in pairs(dropdownFrame:GetChildren()) do
							if not v:IsA("UIComponent") and v.Visible then
								totalHeight += v.AbsoluteSize.Y
								visibleChildrenCount += 1
							end
						end

						local spacing = dropdownFrameUIListLayout.Padding.Offset * (visibleChildrenCount - 1)

						return totalHeight + spacing + padding
					end

					local function findOption()
						local searchTerm = searchBox.Text:lower()

						for _, v in pairs(OptionObjs) do
							local optionText = v.NameLabel.Text:lower()
							local isVisible = string.find(optionText, searchTerm) ~= nil

							if v.Button.Visible ~= isVisible then
								v.Button.Visible = isVisible
							end
						end

						dropdown.Size = UDim2.new(1, 0, 0, CalculateDropdownSize())
					end

					searchBox:GetPropertyChangedSignal("Text"):Connect(findOption)

					local uIPadding1 = Instance.new("UIPadding")
					uIPadding1.Name = "UIPadding"
					uIPadding1.PaddingLeft = UDim.new(0, 23)
					uIPadding1.Parent = searchBox

					searchBox.Parent = search

					local tweensettings = {
						duration = 0.2,
						easingStyle = Enum.EasingStyle.Quint,
						transparencyIn = 0.2,
						transparencyOut = 0.5,
						checkSizeIncrease = 12,
						checkSizeDecrease = -13,
						waitTime = 1
					}

					local function Toggle(optionName, State)
						local option = OptionObjs[optionName]

						if not option then return end

						local checkmark = option.Checkmark
						local optionNameLabel = option.NameLabel

						if State then
							if DropdownFunctions.Settings.Multi then
								if not table.find(Selected, optionName) then
									table.insert(Selected, optionName)
									DropdownFunctions.Value = Selected
								end
							else
								for name, opt in pairs(OptionObjs) do
									if name ~= optionName then
										Tween(opt.Checkmark, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
											Size = UDim2.new(opt.Checkmark.Size.X.Scale, tweensettings.checkSizeDecrease, opt.Checkmark.Size.Y.Scale, opt.Checkmark.Size.Y.Offset)
										}):Play()
										Tween(opt.NameLabel, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
											TextTransparency = tweensettings.transparencyOut
										}):Play()
										opt.Checkmark.TextTransparency = 1
									end
								end
								Selected = {optionName}
								DropdownFunctions.Value = Selected[1]
							end
							Tween(checkmark, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
								Size = UDim2.new(checkmark.Size.X.Scale, tweensettings.checkSizeIncrease, checkmark.Size.Y.Scale, checkmark.Size.Y.Offset)
							}):Play()
							Tween(optionNameLabel, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
								TextTransparency = tweensettings.transparencyIn
							}):Play()
							checkmark.TextTransparency = 0
						else
							if DropdownFunctions.Settings.Multi then
								local idx = table.find(Selected, optionName)
								if idx then
									table.remove(Selected, idx)
								end
							else
								Selected = {}
							end
							Tween(checkmark, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
								Size = UDim2.new(checkmark.Size.X.Scale, tweensettings.checkSizeDecrease, checkmark.Size.Y.Scale, checkmark.Size.Y.Offset)
							}):Play()
							Tween(optionNameLabel, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
								TextTransparency = tweensettings.transparencyOut
							}):Play()
							checkmark.TextTransparency = 1
						end

						if Settings.Required and #Selected == 0 and not State then
							return
						end

						if #Selected > 0 then
							dropdownName.Text = DropdownFunctions.Settings.Name .. " • " .. table.concat(Selected, ", ")
						else
							dropdownName.Text = DropdownFunctions.Settings.Name .. "..."
						end
					end

					local dropped = false
					local db = false

					local function ToggleDropdown()
						if db then return end
						db = true
						local defaultDropdownSize = 38
						local isDropdownOpen = not dropped
						local targetSize = isDropdownOpen and UDim2.new(1, 0, 0, CalculateDropdownSize()) or UDim2.new(1, 0, 0, defaultDropdownSize)

						local dropTween = Tween(dropdown, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
							Size = targetSize
						})
						local iconTween = Tween(dropdownImage, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
							Rotation = isDropdownOpen and -90 or 0
						})

						dropTween:Play()
						iconTween:Play()

						if isDropdownOpen then
							dropdownFrame.Visible = true
							dropTween.Completed:Connect(function()
								db = false
							end)
						else
							dropTween.Completed:Connect(function()
								dropdownFrame.Visible = false
								db = false
							end)
						end

						dropped = isDropdownOpen
					end

					interact.MouseButton1Click:Connect(ToggleDropdown)

					local function addOption(i, v)
						local option = Instance.new("TextButton")
						option.Name = "Option"
						option.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
						option.Text = ""
						option.TextColor3 = Color3.fromRGB(244, 247, 252)
						option.TextSize = 14
						option.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
						option.BackgroundTransparency = 1
						option.BorderColor3 = Color3.fromRGB(0, 0, 0)
						option.BorderSizePixel = 0
						option.Size = UDim2.new(1, 0, 0, 30)

						local optionUIPadding = Instance.new("UIPadding")
						optionUIPadding.Name = "OptionUIPadding"
						optionUIPadding.PaddingLeft = UDim.new(0, 15)
						optionUIPadding.Parent = option

						local optionName = Instance.new("TextLabel")
						optionName.Name = "OptionName"
						optionName.FontFace = Font.new(assets.interFont)
						optionName.Text = v
						optionName.RichText = true
						optionName.TextColor3 = Color3.fromRGB(255, 255, 255)
						optionName.TextSize = 13
						optionName.TextTransparency = 0.5
						optionName.TextTruncate = Enum.TextTruncate.AtEnd
						optionName.TextXAlignment = Enum.TextXAlignment.Left
						optionName.TextYAlignment = Enum.TextYAlignment.Top
						optionName.AnchorPoint = Vector2.new(0, 0.5)
						optionName.AutomaticSize = Enum.AutomaticSize.XY
						optionName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
						optionName.BackgroundTransparency = 1
						optionName.BorderColor3 = Color3.fromRGB(0, 0, 0)
						optionName.BorderSizePixel = 0
						optionName.Position = UDim2.fromScale(1.3e-07, 0.5)
						optionName.Parent = option

						local optionUIListLayout = Instance.new("UIListLayout")
						optionUIListLayout.Name = "OptionUIListLayout"
						optionUIListLayout.Padding = UDim.new(0, 10)
						optionUIListLayout.FillDirection = Enum.FillDirection.Horizontal
						optionUIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
						optionUIListLayout.VerticalAlignment = Enum.VerticalAlignment.Center
						optionUIListLayout.Parent = option

						local checkmark = Instance.new("TextLabel")
						checkmark.Name = "Checkmark"
						checkmark.FontFace = Font.new(assets.interFont)
						checkmark.Text = "✓"
						checkmark.TextColor3 = Color3.fromRGB(255, 255, 255)
						checkmark.TextSize = 13
						checkmark.TextTransparency = 1
						checkmark.TextXAlignment = Enum.TextXAlignment.Left
						checkmark.TextYAlignment = Enum.TextYAlignment.Top
						checkmark.AnchorPoint = Vector2.new(0, 0.5)
						checkmark.AutomaticSize = Enum.AutomaticSize.Y
						checkmark.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
						checkmark.BackgroundTransparency = 1
						checkmark.BorderColor3 = Color3.fromRGB(0, 0, 0)
						checkmark.BorderSizePixel = 0
						checkmark.LayoutOrder = -1
						checkmark.Position = UDim2.fromScale(1.3e-07, 0.5)
						checkmark.Size = UDim2.fromOffset(-10, 0)
						checkmark.Parent = option

						option.Parent = dropdownFrame

						dropdownFrame.Parent = dropdown
						OptionObjs[v] = {
							Index = i,
							Button = option,
							NameLabel = optionName,
							Checkmark = checkmark
						}

						local tweensettings = {
							duration = 0.2,
							easingStyle = Enum.EasingStyle.Quint,
							transparencyIn = 0.2,
							transparencyOut = 0.5,
							checkSizeIncrease = 12,
							checkSizeDecrease = -optionUIListLayout.Padding.Offset,
							waitTime = 1
						}
						local tweens = {
							checkIn = Tween(checkmark, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle), {
								Size = UDim2.new(checkmark.Size.X.Scale, tweensettings.checkSizeIncrease, checkmark.Size.Y.Scale, checkmark.Size.Y.Offset)
							}),
							checkOut = Tween(checkmark, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle),{
								Size = UDim2.new(checkmark.Size.X.Scale, tweensettings.checkSizeDecrease, checkmark.Size.Y.Scale, checkmark.Size.Y.Offset)
							}),
							nameIn = Tween(optionName, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle),{
								TextTransparency = tweensettings.transparencyIn
							}),
							nameOut = Tween(optionName, TweenInfo.new(tweensettings.duration, tweensettings.easingStyle),{
								TextTransparency = tweensettings.transparencyOut
							})
						}

						local isSelected = false
						if DropdownFunctions.Settings.Default then
							if DropdownFunctions.Settings.Multi then
								isSelected = table.find(DropdownFunctions.Settings.Default, v) and true or false
							else
								isSelected = (DropdownFunctions.Settings.Default == i) and true or false
							end
						end
						Toggle(v, isSelected)

						local option = OptionObjs[v].Button

						option.MouseButton1Click:Connect(function()
							local isSelected = table.find(Selected, v) and true or false
							local newSelected = not isSelected

							if DropdownFunctions.Settings.Required and not newSelected and #Selected <= 1 then
								return
							end

							Toggle(v, newSelected)

							task.spawn(function()
								if DropdownFunctions.Settings.Multi then
									local Return = {}
									for _, opt in ipairs(Selected) do
										Return[opt] = true
									end
									if DropdownFunctions.Settings.Callback then
										DropdownFunctions.Settings.Callback(Return)
									end

								else
									if newSelected and DropdownFunctions.Settings.Callback then
										DropdownFunctions.Settings.Callback(Selected[1] or nil)
									end
								end
							end)
						end)

						if dropped then
							dropdown.Size = UDim2.new(1, 0, 0, CalculateDropdownSize())
						end
					end

					if DropdownFunctions.Settings.Options then
						for i, v in pairs(DropdownFunctions.Settings.Options) do
							addOption(i, v)
						end
					end

					function DropdownFunctions:UpdateName(New)
						dropdownName.Text = New
					end
					function DropdownFunctions:SetVisibility(State)
						dropdown.Visible = State
					end
					function DropdownFunctions:UpdateSelection(newSelection)
						if not newSelection then return end

						for option, _ in pairs(OptionObjs) do
							Toggle(option, false)
						end

						local selectedOptions = {}
						if type(newSelection) == "number" then
							for option, data in pairs(OptionObjs) do
								local isSelected = data.Index == newSelection
								Toggle(option, isSelected)
								if isSelected then
									table.insert(selectedOptions, option)
								end
							end
						elseif type(newSelection) == "string" then
							for option, data in pairs(OptionObjs) do
								local isSelected = option == newSelection
								Toggle(option, isSelected)
								if isSelected then
									table.insert(selectedOptions, option)
								end
							end
						elseif type(newSelection) == "table" then
							for option, _ in pairs(OptionObjs) do
								local isSelected = table.find(newSelection, option) ~= nil
								Toggle(option, isSelected)
								if isSelected then
									table.insert(selectedOptions, option)
								end
							end
						end

						if DropdownFunctions.Settings.Callback then
							if DropdownFunctions.Settings.Multi then
								local Return = {}
								for _, opt in ipairs(selectedOptions) do
									Return[opt] = true
								end
								DropdownFunctions.Settings.Callback(Return)
							else
								DropdownFunctions.Settings.Callback(selectedOptions[1] or nil)
							end
						end
					end
					function DropdownFunctions:InsertOptions(newOptions)
						if not newOptions then return end
						DropdownFunctions.Settings.Options = newOptions
						for i, v in pairs(newOptions) do
							addOption(i, v)
						end
					end
					function DropdownFunctions:ClearOptions()
						for _, optionData in pairs(OptionObjs) do
							optionData.Button:Destroy()
						end
						OptionObjs = {}
						Selected = {}

						if dropped then
							dropdown.Size = UDim2.new(1, 0, 0, CalculateDropdownSize())
						end
					end
					function DropdownFunctions:GetOptions()
						local optionsStatus = {}

						for option, data in pairs(OptionObjs) do
							local isSelected = table.find(Selected, option) and true or false
							optionsStatus[option] = isSelected
						end

						return optionsStatus
					end

					function DropdownFunctions:RemoveOptions(remove)
						if not remove then return end
						for _, optionName in ipairs(remove) do
							local optionData = OptionObjs[optionName]

							if optionData then
								for i = #Selected, 1, -1 do
									if Selected[i] == optionName then
										table.remove(Selected, i)
									end
								end

								optionData.Button:Destroy()

								OptionObjs[optionName] = nil
							end
						end

						if dropped then
							dropdown.Size = UDim2.new(1, 0, 0, CalculateDropdownSize())
						end
					end
					function DropdownFunctions:IsOption(optionName)
						if not optionName then return end
						return OptionObjs[optionName] ~= nil
					end

					if Flag then
						MacLib.Options[Flag] = DropdownFunctions
					end

					return DropdownFunctions
				end

				function SectionFunctions:Colorpicker(Settings, Flag)
					local ColorpickerFunctions = { Settings = Settings, IgnoreConfig = false, Class = "Colorpicker" }

					local isAlpha = ColorpickerFunctions.Settings.Alpha and true or false
					ColorpickerFunctions.Color = ColorpickerFunctions.Settings.Default
					ColorpickerFunctions.Alpha = isAlpha and ColorpickerFunctions.Settings.Alpha

					local colorpicker = Instance.new("Frame")
					colorpicker.Name = "Colorpicker"
					colorpicker.AutomaticSize = Enum.AutomaticSize.Y
					colorpicker.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					colorpicker.BackgroundTransparency = 1
					colorpicker.BorderColor3 = Color3.fromRGB(0, 0, 0)
					colorpicker.BorderSizePixel = 0
					colorpicker.Size = UDim2.new(1, 0, 0, 20)
					colorpicker.Parent = section

					local colorpickerName = Instance.new("TextLabel")
					colorpickerName.Name = "KeybindName"
					colorpickerName.FontFace = Font.new(assets.interFont)
					colorpickerName.Text = Settings.Name
					colorpickerName.TextColor3 = Color3.fromRGB(255, 255, 255)
					colorpickerName.TextSize = 13
					colorpickerName.TextTransparency = 0.5
					colorpickerName.RichText = true
					colorpickerName.TextTruncate = Enum.TextTruncate.AtEnd
					colorpickerName.TextXAlignment = Enum.TextXAlignment.Left
					colorpickerName.TextYAlignment = Enum.TextYAlignment.Top
					colorpickerName.AnchorPoint = Vector2.new(0, 0.5)
					colorpickerName.AutomaticSize = Enum.AutomaticSize.XY
					colorpickerName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					colorpickerName.BackgroundTransparency = 1
					colorpickerName.BorderColor3 = Color3.fromRGB(0, 0, 0)
					colorpickerName.BorderSizePixel = 0
					colorpickerName.Position = UDim2.fromScale(0, 0.5)
					colorpickerName.Parent = colorpicker

					local colorCbg = Instance.new("ImageLabel")
					colorCbg.Name = "NewColor"
					colorCbg.Image = assets.grid
					colorCbg.ScaleType = Enum.ScaleType.Tile
					colorCbg.TileSize = UDim2.fromOffset(500, 500)
					colorCbg.AnchorPoint = Vector2.new(1, 0.5)
					colorCbg.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					colorCbg.BackgroundTransparency = 1
					colorCbg.BorderColor3 = Color3.fromRGB(0, 0, 0)
					colorCbg.BorderSizePixel = 0
					colorCbg.Position = UDim2.fromScale(1, 0.5)
					colorCbg.Size = UDim2.fromOffset(21, 21)

					local colorC = Instance.new("Frame")
					colorC.Name = "Color"
					colorC.AnchorPoint = Vector2.new(0.5, 0.5)
					colorC.BackgroundColor3 = ColorpickerFunctions.Color
					colorC.BorderSizePixel = 0
					colorC.Position = UDim2.fromScale(0.5, 0.5)
					colorC.Size = UDim2.fromScale(1, 1)
					colorC.BackgroundTransparency = ColorpickerFunctions.Alpha or 0

					local uICorner = Instance.new("UICorner")
					uICorner.Name = "UICorner"
					uICorner.CornerRadius = UDim.new(0, 6)
					uICorner.Parent = colorC

					local interact = Instance.new("TextButton")
					interact.Name = "Interact"
					interact.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
					interact.Text = ""
					interact.TextColor3 = Color3.fromRGB(244, 247, 252)
					interact.TextSize = 14
					interact.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					interact.BackgroundTransparency = 1
					interact.BorderColor3 = Color3.fromRGB(0, 0, 0)
					interact.BorderSizePixel = 0
					interact.Size = UDim2.fromScale(1, 1)
					interact.Parent = colorC

					colorC.Parent = colorCbg

					local uICorner1 = Instance.new("UICorner")
					uICorner1.Name = "UICorner"
					uICorner1.CornerRadius = UDim.new(0, 8)
					uICorner1.Parent = colorCbg

					colorCbg.Parent = colorpicker

					local colorPicker = Instance.new("Frame")
					colorPicker.Name = "ColorPicker"
					colorPicker.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					colorPicker.BackgroundTransparency = 0.5
					colorPicker.BorderColor3 = Color3.fromRGB(0, 0, 0)
					colorPicker.BorderSizePixel = 0
					colorPicker.Size = UDim2.fromScale(1, 1)
					colorPicker.Visible = false

					local baseUICorner = Instance.new("UICorner")
					baseUICorner.Name = "BaseUICorner"
					baseUICorner.CornerRadius = UDim.new(0, 16)
					baseUICorner.Parent = colorPicker

					local prompt = Instance.new("Frame")
					prompt.Name = "Prompt"
					prompt.AnchorPoint = Vector2.new(0.5, 0.5)
					prompt.AutomaticSize = Enum.AutomaticSize.Y
					prompt.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
					prompt.BorderColor3 = Color3.fromRGB(0, 0, 0)
					prompt.BorderSizePixel = 0
					prompt.Position = UDim2.fromScale(0.5, 0.5)
					prompt.Size = UDim2.fromOffset(420, 0)

					local promptUIScale = Instance.new("UIScale")
					promptUIScale.Name = "BaseUIScale"
					promptUIScale.Parent = prompt
					promptUIScale.Scale = 0.95

					local globalSettingsUIStroke = Instance.new("UIStroke")
					globalSettingsUIStroke.Name = "GlobalSettingsUIStroke"
					globalSettingsUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					globalSettingsUIStroke.Color = Color3.fromRGB(236, 240, 248)
					globalSettingsUIStroke.Transparency = 0.9
					globalSettingsUIStroke.Parent = prompt

					local globalSettingsUICorner = Instance.new("UICorner")
					globalSettingsUICorner.Name = "GlobalSettingsUICorner"
					globalSettingsUICorner.CornerRadius = UDim.new(0, 10)
					globalSettingsUICorner.Parent = prompt

					local uIListLayout = Instance.new("UIListLayout")
					uIListLayout.Name = "UIListLayout"
					uIListLayout.Padding = UDim.new(0, 10)
					uIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
					uIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout.Parent = prompt

					local colorOptions = Instance.new("Frame")
					colorOptions.Name = "ColorOptions"
					colorOptions.AutomaticSize = Enum.AutomaticSize.XY
					colorOptions.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					colorOptions.BackgroundTransparency = 1
					colorOptions.BorderColor3 = Color3.fromRGB(0, 0, 0)
					colorOptions.BorderSizePixel = 0
					colorOptions.LayoutOrder = 1
					colorOptions.Size = UDim2.fromScale(1, 0)

					local value = Instance.new("TextButton")
					value.Name = "Value"
					value.FontFace = Font.new("rbxasset://fonts/families/SourceSansPro.json")
					value.Text = ""
					value.TextColor3 = Color3.fromRGB(244, 247, 252)
					value.TextSize = 14
					value.AutoButtonColor = false
					value.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					value.BorderColor3 = Color3.fromRGB(0, 0, 0)
					value.BorderSizePixel = 0
					value.LayoutOrder = 1
					value.Position = UDim2.fromScale(0.092, 0.886)
					value.Size = UDim2.new(1, 0, 0, 15)

					local uIGradient = Instance.new("UIGradient")
					uIGradient.Name = "UIGradient"
					uIGradient.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
					})
					uIGradient.Parent = value

					local slide = Instance.new("Frame")
					slide.Name = "Slide"
					slide.AnchorPoint = Vector2.new(0, 0.5)
					slide.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					slide.BorderColor3 = Color3.fromRGB(27, 42, 53)
					slide.BorderSizePixel = 0
					slide.Position = UDim2.fromScale(0, 0.5)
					slide.Size = UDim2.new(0, 13, 1, 8)

					local uICorner = Instance.new("UICorner")
					uICorner.Name = "UICorner"
					uICorner.CornerRadius = UDim.new(1, 0)
					uICorner.Parent = slide

					local uIStroke = Instance.new("UIStroke")
					uIStroke.Name = "UIStroke"
					uIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					uIStroke.Transparency = 0.5
					uIStroke.Parent = slide

					slide.Parent = value

					local uICorner1 = Instance.new("UICorner")
					uICorner1.Name = "UICorner"
					uICorner1.CornerRadius = UDim.new(0, 6)
					uICorner1.Parent = value

					local uIStroke1 = Instance.new("UIStroke")
					uIStroke1.Name = "UIStroke"
					uIStroke1.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					uIStroke1.Color = Color3.fromRGB(255, 255, 255)
					uIStroke1.Transparency = 0.9

					local uIGradient1 = Instance.new("UIGradient")
					uIGradient1.Name = "UIGradient"
					uIGradient1.Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0)),
					})
					uIGradient1.Rotation = 180
					uIGradient1.Parent = uIStroke1

					uIStroke1.Parent = value

					value.Parent = colorOptions

					local uIListLayout1 = Instance.new("UIListLayout")
					uIListLayout1.Name = "UIListLayout"
					uIListLayout1.Padding = UDim.new(0, 25)
					uIListLayout1.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout1.Parent = colorOptions

					local wheel = Instance.new("Frame")
					wheel.Name = "Wheel"
					wheel.AutomaticSize = Enum.AutomaticSize.Y
					wheel.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					wheel.BackgroundTransparency = 1
					wheel.BorderColor3 = Color3.fromRGB(0, 0, 0)
					wheel.BorderSizePixel = 0
					wheel.Size = UDim2.new(1, 0, 0, 100)

					local wheel1 = Instance.new("ImageButton")
					wheel1.Name = "Wheel"
					wheel1.Image = assets.colorWheel
					wheel1.AutoButtonColor = false
					wheel1.Active = false
					wheel1.BackgroundColor3 = Color3.fromRGB(248, 248, 248)
					wheel1.BackgroundTransparency = 1
					wheel1.BorderColor3 = Color3.fromRGB(27, 42, 53)
					wheel1.Selectable = false
					wheel1.Size = UDim2.fromOffset(220, 220)
					wheel1.SizeConstraint = Enum.SizeConstraint.RelativeYY

					local target = Instance.new("ImageLabel")
					target.Name = "Target"
					target.Image = assets.colorTarget
					target.ImageColor3 = Color3.fromRGB(0, 0, 0)
					target.AnchorPoint = Vector2.new(0.5, 0.5)
					target.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					target.BackgroundTransparency = 1
					target.BorderColor3 = Color3.fromRGB(27, 42, 53)
					target.Position = UDim2.fromScale(0.5, 0.5)
					target.Size = UDim2.fromOffset(22, 22)
					target.SizeConstraint = Enum.SizeConstraint.RelativeYY
					target.Parent = wheel1

					wheel1.Parent = wheel

					local inputs = Instance.new("Frame")
					inputs.Name = "Inputs"
					inputs.AnchorPoint = Vector2.new(1, 0.5)
					inputs.AutomaticSize = Enum.AutomaticSize.XY
					inputs.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputs.BackgroundTransparency = 1
					inputs.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputs.BorderSizePixel = 0
					inputs.LayoutOrder = 1
					inputs.Position = UDim2.fromScale(1, 0.5)

					local uIListLayout2 = Instance.new("UIListLayout")
					uIListLayout2.Name = "UIListLayout"
					uIListLayout2.Padding = UDim.new(0, 5)
					uIListLayout2.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout2.Parent = inputs

					local red = Instance.new("Frame")
					red.Name = "Red"
					red.AutomaticSize = Enum.AutomaticSize.XY
					red.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					red.BackgroundTransparency = 1
					red.BorderColor3 = Color3.fromRGB(0, 0, 0)
					red.BorderSizePixel = 0
					red.LayoutOrder = 1
					red.Size = UDim2.fromOffset(0, 38)

					local inputName = Instance.new("TextLabel")
					inputName.Name = "InputName"
					inputName.FontFace = Font.new(assets.interFont)
					inputName.Text = "Red"
					inputName.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputName.TextSize = 11
					inputName.TextTransparency = 0.5
					inputName.TextTruncate = Enum.TextTruncate.AtEnd
					inputName.TextXAlignment = Enum.TextXAlignment.Left
					inputName.TextYAlignment = Enum.TextYAlignment.Top
					inputName.AnchorPoint = Vector2.new(0, 0.5)
					inputName.AutomaticSize = Enum.AutomaticSize.XY
					inputName.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputName.BackgroundTransparency = 1
					inputName.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputName.BorderSizePixel = 0
					inputName.LayoutOrder = 2
					inputName.Position = UDim2.fromScale(0, 0.5)
					inputName.Parent = red

					local uIListLayout3 = Instance.new("UIListLayout")
					uIListLayout3.Name = "UIListLayout"
					uIListLayout3.Padding = UDim.new(0, 15)
					uIListLayout3.FillDirection = Enum.FillDirection.Horizontal
					uIListLayout3.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout3.VerticalAlignment = Enum.VerticalAlignment.Center
					uIListLayout3.Parent = red

					local inputBox = Instance.new("TextBox")
					inputBox.Name = "InputBox"
					inputBox.ClearTextOnFocus = false
					inputBox.CursorPosition = -1
					inputBox.FontFace = Font.new(assets.interFont)
					inputBox.Text = "255"
					inputBox.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputBox.TextSize = 12
					inputBox.TextTransparency = 0.1
					inputBox.TextXAlignment = Enum.TextXAlignment.Left
					inputBox.AnchorPoint = Vector2.new(1, 0.5)
					inputBox.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputBox.BackgroundTransparency = 0.95
					inputBox.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputBox.BorderSizePixel = 0
					inputBox.ClipsDescendants = true
					inputBox.LayoutOrder = 1
					inputBox.Position = UDim2.fromScale(1, 0.5)
					inputBox.Size = UDim2.fromOffset(75, 25)

					local inputBoxUICorner = Instance.new("UICorner")
					inputBoxUICorner.Name = "InputBoxUICorner"
					inputBoxUICorner.CornerRadius = UDim.new(0, 4)
					inputBoxUICorner.Parent = inputBox

					local inputBoxUIStroke = Instance.new("UIStroke")
					inputBoxUIStroke.Name = "InputBoxUIStroke"
					inputBoxUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					inputBoxUIStroke.Color = Color3.fromRGB(236, 240, 248)
					inputBoxUIStroke.Transparency = 0.9
					inputBoxUIStroke.Parent = inputBox

					local inputBoxUISizeConstraint = Instance.new("UISizeConstraint")
					inputBoxUISizeConstraint.Name = "InputBoxUISizeConstraint"
					inputBoxUISizeConstraint.Parent = inputBox

					local inputBoxUIPadding = Instance.new("UIPadding")
					inputBoxUIPadding.Name = "InputBoxUIPadding"
					inputBoxUIPadding.PaddingLeft = UDim.new(0, 8)
					inputBoxUIPadding.PaddingRight = UDim.new(0, 10)
					inputBoxUIPadding.Parent = inputBox

					inputBox.Parent = red

					red.Parent = inputs

					local green = Instance.new("Frame")
					green.Name = "Green"
					green.AutomaticSize = Enum.AutomaticSize.XY
					green.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					green.BackgroundTransparency = 1
					green.BorderColor3 = Color3.fromRGB(0, 0, 0)
					green.BorderSizePixel = 0
					green.LayoutOrder = 2
					green.Size = UDim2.fromOffset(0, 38)

					local inputName1 = Instance.new("TextLabel")
					inputName1.Name = "InputName"
					inputName1.FontFace = Font.new(assets.interFont)
					inputName1.Text = "Green"
					inputName1.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputName1.TextSize = 13
					inputName1.TextTransparency = 0.5
					inputName1.TextTruncate = Enum.TextTruncate.AtEnd
					inputName1.TextXAlignment = Enum.TextXAlignment.Left
					inputName1.TextYAlignment = Enum.TextYAlignment.Top
					inputName1.AnchorPoint = Vector2.new(0, 0.5)
					inputName1.AutomaticSize = Enum.AutomaticSize.XY
					inputName1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputName1.BackgroundTransparency = 1
					inputName1.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputName1.BorderSizePixel = 0
					inputName1.LayoutOrder = 2
					inputName1.Position = UDim2.fromScale(0, 0.5)
					inputName1.Parent = green

					local uIListLayout4 = Instance.new("UIListLayout")
					uIListLayout4.Name = "UIListLayout"
					uIListLayout4.Padding = UDim.new(0, 15)
					uIListLayout4.FillDirection = Enum.FillDirection.Horizontal
					uIListLayout4.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout4.VerticalAlignment = Enum.VerticalAlignment.Center
					uIListLayout4.Parent = green

					local inputBox1 = Instance.new("TextBox")
					inputBox1.Name = "InputBox"
					inputBox1.ClearTextOnFocus = false
					inputBox1.FontFace = Font.new(assets.interFont)
					inputBox1.Text = "255"
					inputBox1.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputBox1.TextSize = 12
					inputBox1.TextTransparency = 0.1
					inputBox1.TextXAlignment = Enum.TextXAlignment.Left
					inputBox1.AnchorPoint = Vector2.new(1, 0.5)
					inputBox1.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputBox1.BackgroundTransparency = 0.95
					inputBox1.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputBox1.BorderSizePixel = 0
					inputBox1.ClipsDescendants = true
					inputBox1.LayoutOrder = 1
					inputBox1.Position = UDim2.fromScale(1, 0.5)
					inputBox1.Size = UDim2.fromOffset(75, 25)

					local inputBoxUICorner1 = Instance.new("UICorner")
					inputBoxUICorner1.Name = "InputBoxUICorner"
					inputBoxUICorner1.CornerRadius = UDim.new(0, 4)
					inputBoxUICorner1.Parent = inputBox1

					local inputBoxUIStroke1 = Instance.new("UIStroke")
					inputBoxUIStroke1.Name = "InputBoxUIStroke"
					inputBoxUIStroke1.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					inputBoxUIStroke1.Color = Color3.fromRGB(255, 255, 255)
					inputBoxUIStroke1.Transparency = 0.9
					inputBoxUIStroke1.Parent = inputBox1

					local inputBoxUISizeConstraint1 = Instance.new("UISizeConstraint")
					inputBoxUISizeConstraint1.Name = "InputBoxUISizeConstraint"
					inputBoxUISizeConstraint1.Parent = inputBox1

					local inputBoxUIPadding1 = Instance.new("UIPadding")
					inputBoxUIPadding1.Name = "InputBoxUIPadding"
					inputBoxUIPadding1.PaddingLeft = UDim.new(0, 8)
					inputBoxUIPadding1.PaddingRight = UDim.new(0, 10)
					inputBoxUIPadding1.Parent = inputBox1

					inputBox1.Parent = green

					green.Parent = inputs

					local blue = Instance.new("Frame")
					blue.Name = "Blue"
					blue.AutomaticSize = Enum.AutomaticSize.XY
					blue.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					blue.BackgroundTransparency = 1
					blue.BorderColor3 = Color3.fromRGB(0, 0, 0)
					blue.BorderSizePixel = 0
					blue.LayoutOrder = 3
					blue.Size = UDim2.fromOffset(0, 38)

					local inputName2 = Instance.new("TextLabel")
					inputName2.Name = "InputName"
					inputName2.FontFace = Font.new(assets.interFont)
					inputName2.Text = "Blue"
					inputName2.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputName2.TextSize = 13
					inputName2.TextTransparency = 0.5
					inputName2.TextTruncate = Enum.TextTruncate.AtEnd
					inputName2.TextXAlignment = Enum.TextXAlignment.Left
					inputName2.TextYAlignment = Enum.TextYAlignment.Top
					inputName2.AnchorPoint = Vector2.new(0, 0.5)
					inputName2.AutomaticSize = Enum.AutomaticSize.XY
					inputName2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputName2.BackgroundTransparency = 1
					inputName2.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputName2.BorderSizePixel = 0
					inputName2.LayoutOrder = 2
					inputName2.Position = UDim2.fromScale(0, 0.5)
					inputName2.Parent = blue

					local uIListLayout5 = Instance.new("UIListLayout")
					uIListLayout5.Name = "UIListLayout"
					uIListLayout5.Padding = UDim.new(0, 15)
					uIListLayout5.FillDirection = Enum.FillDirection.Horizontal
					uIListLayout5.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout5.VerticalAlignment = Enum.VerticalAlignment.Center
					uIListLayout5.Parent = blue

					local inputBox2 = Instance.new("TextBox")
					inputBox2.Name = "InputBox"
					inputBox2.ClearTextOnFocus = false
					inputBox2.FontFace = Font.new(assets.interFont)
					inputBox2.Text = "255"
					inputBox2.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputBox2.TextSize = 12
					inputBox2.TextTransparency = 0.1
					inputBox2.TextXAlignment = Enum.TextXAlignment.Left
					inputBox2.AnchorPoint = Vector2.new(1, 0.5)
					inputBox2.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputBox2.BackgroundTransparency = 0.95
					inputBox2.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputBox2.BorderSizePixel = 0
					inputBox2.ClipsDescendants = true
					inputBox2.LayoutOrder = 1
					inputBox2.Position = UDim2.fromScale(1, 0.5)
					inputBox2.Size = UDim2.fromOffset(75, 25)

					local inputBoxUICorner2 = Instance.new("UICorner")
					inputBoxUICorner2.Name = "InputBoxUICorner"
					inputBoxUICorner2.CornerRadius = UDim.new(0, 4)
					inputBoxUICorner2.Parent = inputBox2

					local inputBoxUIStroke2 = Instance.new("UIStroke")
					inputBoxUIStroke2.Name = "InputBoxUIStroke"
					inputBoxUIStroke2.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					inputBoxUIStroke2.Color = Color3.fromRGB(255, 255, 255)
					inputBoxUIStroke2.Transparency = 0.9
					inputBoxUIStroke2.Parent = inputBox2

					local inputBoxUISizeConstraint2 = Instance.new("UISizeConstraint")
					inputBoxUISizeConstraint2.Name = "InputBoxUISizeConstraint"
					inputBoxUISizeConstraint2.Parent = inputBox2

					local inputBoxUIPadding2 = Instance.new("UIPadding")
					inputBoxUIPadding2.Name = "InputBoxUIPadding"
					inputBoxUIPadding2.PaddingLeft = UDim.new(0, 8)
					inputBoxUIPadding2.PaddingRight = UDim.new(0, 10)
					inputBoxUIPadding2.Parent = inputBox2

					inputBox2.Parent = blue

					blue.Parent = inputs

					local alpha = Instance.new("Frame")
					alpha.Name = "Alpha"
					alpha.AutomaticSize = Enum.AutomaticSize.XY
					alpha.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					alpha.BackgroundTransparency = 1
					alpha.BorderColor3 = Color3.fromRGB(0, 0, 0)
					alpha.BorderSizePixel = 0
					alpha.LayoutOrder = 4
					alpha.Size = UDim2.fromOffset(0, 38)
					alpha.Visible = isAlpha

					local inputName3 = Instance.new("TextLabel")
					inputName3.Name = "InputName"
					inputName3.FontFace = Font.new(assets.interFont)
					inputName3.Text = "Alpha"
					inputName3.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputName3.TextSize = 13
					inputName3.TextTransparency = 0.5
					inputName3.TextTruncate = Enum.TextTruncate.AtEnd
					inputName3.TextXAlignment = Enum.TextXAlignment.Left
					inputName3.TextYAlignment = Enum.TextYAlignment.Top
					inputName3.AnchorPoint = Vector2.new(0, 0.5)
					inputName3.AutomaticSize = Enum.AutomaticSize.XY
					inputName3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputName3.BackgroundTransparency = 1
					inputName3.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputName3.BorderSizePixel = 0
					inputName3.LayoutOrder = 2
					inputName3.Position = UDim2.fromScale(0, 0.5)
					inputName3.Parent = alpha

					local uIListLayout6 = Instance.new("UIListLayout")
					uIListLayout6.Name = "UIListLayout"
					uIListLayout6.Padding = UDim.new(0, 15)
					uIListLayout6.FillDirection = Enum.FillDirection.Horizontal
					uIListLayout6.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout6.VerticalAlignment = Enum.VerticalAlignment.Center
					uIListLayout6.Parent = alpha

					local inputBox3 = Instance.new("TextBox")
					inputBox3.Name = "InputBox"
					inputBox3.ClearTextOnFocus = false
					inputBox3.FontFace = Font.new(assets.interFont)
					inputBox3.Text = "0"
					inputBox3.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputBox3.TextSize = 12
					inputBox3.TextTransparency = 0.1
					inputBox3.TextXAlignment = Enum.TextXAlignment.Left
					inputBox3.AnchorPoint = Vector2.new(1, 0.5)
					inputBox3.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputBox3.BackgroundTransparency = 0.95
					inputBox3.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputBox3.BorderSizePixel = 0
					inputBox3.ClipsDescendants = true
					inputBox3.LayoutOrder = 1
					inputBox3.Position = UDim2.fromScale(1, 0.5)
					inputBox3.Size = UDim2.fromOffset(75, 25)

					local inputBoxUICorner3 = Instance.new("UICorner")
					inputBoxUICorner3.Name = "InputBoxUICorner"
					inputBoxUICorner3.CornerRadius = UDim.new(0, 4)
					inputBoxUICorner3.Parent = inputBox3

					local inputBoxUIStroke3 = Instance.new("UIStroke")
					inputBoxUIStroke3.Name = "InputBoxUIStroke"
					inputBoxUIStroke3.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					inputBoxUIStroke3.Color = Color3.fromRGB(255, 255, 255)
					inputBoxUIStroke3.Transparency = 0.9
					inputBoxUIStroke3.Parent = inputBox3

					local inputBoxUISizeConstraint3 = Instance.new("UISizeConstraint")
					inputBoxUISizeConstraint3.Name = "InputBoxUISizeConstraint"
					inputBoxUISizeConstraint3.Parent = inputBox3

					local inputBoxUIPadding3 = Instance.new("UIPadding")
					inputBoxUIPadding3.Name = "InputBoxUIPadding"
					inputBoxUIPadding3.PaddingLeft = UDim.new(0, 8)
					inputBoxUIPadding3.PaddingRight = UDim.new(0, 10)
					inputBoxUIPadding3.Parent = inputBox3

					inputBox3.Parent = alpha

					alpha.Parent = inputs

					local hex = Instance.new("Frame")
					hex.Name = "Hex"
					hex.AutomaticSize = Enum.AutomaticSize.XY
					hex.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					hex.BackgroundTransparency = 1
					hex.BorderColor3 = Color3.fromRGB(0, 0, 0)
					hex.BorderSizePixel = 0
					hex.Size = UDim2.fromOffset(0, 38)

					local inputName4 = Instance.new("TextLabel")
					inputName4.Name = "InputName"
					inputName4.FontFace = Font.new(assets.interFont)
					inputName4.Text = "Hex"
					inputName4.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputName4.TextSize = 13
					inputName4.TextTransparency = 0.5
					inputName4.TextTruncate = Enum.TextTruncate.AtEnd
					inputName4.TextXAlignment = Enum.TextXAlignment.Left
					inputName4.TextYAlignment = Enum.TextYAlignment.Top
					inputName4.AnchorPoint = Vector2.new(0, 0.5)
					inputName4.AutomaticSize = Enum.AutomaticSize.XY
					inputName4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputName4.BackgroundTransparency = 1
					inputName4.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputName4.BorderSizePixel = 0
					inputName4.LayoutOrder = 2
					inputName4.Position = UDim2.fromScale(0, 0.5)
					inputName4.Parent = hex

					local uIListLayout7 = Instance.new("UIListLayout")
					uIListLayout7.Name = "UIListLayout"
					uIListLayout7.Padding = UDim.new(0, 15)
					uIListLayout7.FillDirection = Enum.FillDirection.Horizontal
					uIListLayout7.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout7.VerticalAlignment = Enum.VerticalAlignment.Center
					uIListLayout7.Parent = hex

					local inputBox4 = Instance.new("TextBox")
					inputBox4.Name = "InputBox"
					inputBox4.ClearTextOnFocus = false
					inputBox4.CursorPosition = -1
					inputBox4.FontFace = Font.new(assets.interFont)
					inputBox4.Text = "255"
					inputBox4.TextColor3 = Color3.fromRGB(255, 255, 255)
					inputBox4.TextSize = 12
					inputBox4.TextTransparency = 0.1
					inputBox4.TextXAlignment = Enum.TextXAlignment.Left
					inputBox4.AnchorPoint = Vector2.new(1, 0.5)
					inputBox4.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					inputBox4.BackgroundTransparency = 0.95
					inputBox4.BorderColor3 = Color3.fromRGB(0, 0, 0)
					inputBox4.BorderSizePixel = 0
					inputBox4.ClipsDescendants = true
					inputBox4.LayoutOrder = 1
					inputBox4.Position = UDim2.fromScale(1, 0.5)
					inputBox4.Size = UDim2.fromOffset(75, 25)

					local inputBoxUICorner4 = Instance.new("UICorner")
					inputBoxUICorner4.Name = "InputBoxUICorner"
					inputBoxUICorner4.CornerRadius = UDim.new(0, 4)
					inputBoxUICorner4.Parent = inputBox4

					local inputBoxUIStroke4 = Instance.new("UIStroke")
					inputBoxUIStroke4.Name = "InputBoxUIStroke"
					inputBoxUIStroke4.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
					inputBoxUIStroke4.Color = Color3.fromRGB(255, 255, 255)
					inputBoxUIStroke4.Transparency = 0.9
					inputBoxUIStroke4.Parent = inputBox4

					local inputBoxUISizeConstraint4 = Instance.new("UISizeConstraint")
					inputBoxUISizeConstraint4.Name = "InputBoxUISizeConstraint"
					inputBoxUISizeConstraint4.Parent = inputBox4

					local inputBoxUIPadding4 = Instance.new("UIPadding")
					inputBoxUIPadding4.Name = "InputBoxUIPadding"
					inputBoxUIPadding4.PaddingLeft = UDim.new(0, 8)
					inputBoxUIPadding4.PaddingRight = UDim.new(0, 10)
					inputBoxUIPadding4.Parent = inputBox4

					inputBox4.Parent = hex

					hex.Parent = inputs

					inputs.Parent = wheel

					local uIPadding = Instance.new("UIPadding")
					uIPadding.Name = "UIPadding"
					uIPadding.PaddingRight = UDim.new(0, 5)
					uIPadding.Parent = wheel

					wheel.Parent = colorOptions

					local colorWells = Instance.new("Frame")
					colorWells.Name = "ColorWells"
					colorWells.AutomaticSize = Enum.AutomaticSize.Y
					colorWells.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					colorWells.BackgroundTransparency = 1
					colorWells.BorderColor3 = Color3.fromRGB(0, 0, 0)
					colorWells.BorderSizePixel = 0
					colorWells.LayoutOrder = 2
					colorWells.Size = UDim2.fromScale(1, 0)

					local uIGridLayout = Instance.new("UIGridLayout")
					uIGridLayout.Name = "UIGridLayout"
					uIGridLayout.CellPadding = UDim2.fromOffset(10, 0)
					uIGridLayout.CellSize = UDim2.new(0.5, -5, 0, 30)
					uIGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
					uIGridLayout.Parent = colorWells

					local newColor = Instance.new("ImageLabel")
					newColor.Name = "NewColor"
					newColor.Image = assets.grid
					newColor.ScaleType = Enum.ScaleType.Tile
					newColor.TileSize = UDim2.fromOffset(500, 500)
					newColor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					newColor.BackgroundTransparency = 1
					newColor.BorderColor3 = Color3.fromRGB(0, 0, 0)
					newColor.BorderSizePixel = 0
					newColor.Size = UDim2.fromOffset(100, 100)

					local uICorner2 = Instance.new("UICorner")
					uICorner2.Name = "UICorner"
					uICorner2.Parent = newColor

					local color = Instance.new("Frame")
					color.Name = "Color"
					color.AnchorPoint = Vector2.new(0.5, 0.5)
					color.BorderColor3 = Color3.fromRGB(27, 42, 53)
					color.BorderSizePixel = 0
					color.Position = UDim2.fromScale(0.5, 0.5)
					color.Size = UDim2.new(1, 1, 1, 1)

					local uICorner3 = Instance.new("UICorner")
					uICorner3.Name = "UICorner"
					uICorner3.Parent = color

					color.Parent = newColor

					newColor.Parent = colorWells

					local oldColor = Instance.new("ImageLabel")
					oldColor.Name = "OldColor"
					oldColor.Image = assets.grid
					oldColor.ScaleType = Enum.ScaleType.Tile
					oldColor.TileSize = UDim2.fromOffset(500, 500)
					oldColor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					oldColor.BackgroundTransparency = 1
					oldColor.BorderColor3 = Color3.fromRGB(0, 0, 0)
					oldColor.BorderSizePixel = 0
					oldColor.LayoutOrder = 1
					oldColor.Size = UDim2.fromOffset(100, 100)

					local uICorner4 = Instance.new("UICorner")
					uICorner4.Name = "UICorner"
					uICorner4.Parent = oldColor

					local color1 = Instance.new("Frame")
					color1.Name = "Color"
					color1.AnchorPoint = Vector2.new(0.5, 0.5)
					color1.BorderColor3 = Color3.fromRGB(27, 42, 53)
					color1.BorderSizePixel = 0
					color1.Position = UDim2.fromScale(0.5, 0.5)
					color1.Size = UDim2.new(1, 1, 1, 1)

					local uICorner5 = Instance.new("UICorner")
					uICorner5.Name = "UICorner"
					uICorner5.Parent = color1

					color1.Parent = oldColor

					oldColor.Parent = colorWells

					colorWells.Parent = colorOptions

					colorOptions.Parent = prompt

					local interactions = Instance.new("Frame")
					interactions.Name = "Interactions"
					interactions.AutomaticSize = Enum.AutomaticSize.Y
					interactions.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					interactions.BackgroundTransparency = 1
					interactions.BorderColor3 = Color3.fromRGB(0, 0, 0)
					interactions.BorderSizePixel = 0
					interactions.LayoutOrder = 2
					interactions.Size = UDim2.fromScale(1, 0)

					local uIListLayout8 = Instance.new("UIListLayout")
					uIListLayout8.Name = "UIListLayout"
					uIListLayout8.Padding = UDim.new(0, 10)
					uIListLayout8.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout8.Parent = interactions

					local confirm = Instance.new("TextButton")
					confirm.Name = "Confirm"
					confirm.FontFace = Font.new(
						"rbxassetid://12187365364",
						Enum.FontWeight.Medium,
						Enum.FontStyle.Normal
					)
					confirm.Text = "Confirm"
					confirm.TextColor3 = Color3.fromRGB(255, 255, 255)
					confirm.TextSize = 15
					confirm.TextTransparency = 0.5
					confirm.TextTruncate = Enum.TextTruncate.AtEnd
					confirm.AutoButtonColor = false
					confirm.AutomaticSize = Enum.AutomaticSize.Y
					confirm.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
					confirm.BorderColor3 = Color3.fromRGB(0, 0, 0)
					confirm.BorderSizePixel = 0
					confirm.Size = UDim2.fromScale(1, 0)

					local uIPadding1 = Instance.new("UIPadding")
					uIPadding1.Name = "UIPadding"
					uIPadding1.PaddingBottom = UDim.new(0, 9)
					uIPadding1.PaddingLeft = UDim.new(0, 10)
					uIPadding1.PaddingRight = UDim.new(0, 10)
					uIPadding1.PaddingTop = UDim.new(0, 9)
					uIPadding1.Parent = confirm

					local baseUICorner = Instance.new("UICorner")
					baseUICorner.Name = "BaseUICorner"
					baseUICorner.CornerRadius = UDim.new(0, 16)
					baseUICorner.Parent = confirm

					confirm.Parent = interactions

					local cancel = Instance.new("TextButton")
					cancel.Name = "Cancel"
					cancel.FontFace = Font.new(
						"rbxassetid://12187365364",
						Enum.FontWeight.Medium,
						Enum.FontStyle.Normal
					)
					cancel.Text = "Cancel"
					cancel.TextColor3 = Color3.fromRGB(255, 255, 255)
					cancel.TextSize = 15
					cancel.TextTransparency = 0.5
					cancel.TextTruncate = Enum.TextTruncate.AtEnd
					cancel.AutoButtonColor = false
					cancel.AutomaticSize = Enum.AutomaticSize.Y
					cancel.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
					cancel.BorderColor3 = Color3.fromRGB(0, 0, 0)
					cancel.BorderSizePixel = 0
					cancel.Size = UDim2.fromScale(1, 0)

					local baseUICorner1 = Instance.new("UICorner")
					baseUICorner1.Name = "BaseUICorner"
					baseUICorner1.CornerRadius = UDim.new(0, 10)
					baseUICorner1.Parent = cancel

					local uIPadding2 = Instance.new("UIPadding")
					uIPadding2.Name = "UIPadding"
					uIPadding2.PaddingBottom = UDim.new(0, 9)
					uIPadding2.PaddingLeft = UDim.new(0, 10)
					uIPadding2.PaddingRight = UDim.new(0, 10)
					uIPadding2.PaddingTop = UDim.new(0, 9)
					uIPadding2.Parent = cancel

					cancel.Parent = interactions

					local uIPadding3 = Instance.new("UIPadding")
					uIPadding3.Name = "UIPadding"
					uIPadding3.PaddingTop = UDim.new(0, 10)
					uIPadding3.Parent = interactions

					interactions.Parent = prompt

					local globalSettingsUIPadding = Instance.new("UIPadding")
					globalSettingsUIPadding.Name = "GlobalSettingsUIPadding"
					globalSettingsUIPadding.PaddingBottom = UDim.new(0, 20)
					globalSettingsUIPadding.PaddingLeft = UDim.new(0, 20)
					globalSettingsUIPadding.PaddingRight = UDim.new(0, 20)
					globalSettingsUIPadding.PaddingTop = UDim.new(0, 20)
					globalSettingsUIPadding.Parent = prompt

					local paragraph = Instance.new("Frame")
					paragraph.Name = "Paragraph"
					paragraph.AutomaticSize = Enum.AutomaticSize.Y
					paragraph.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					paragraph.BackgroundTransparency = 1
					paragraph.BorderColor3 = Color3.fromRGB(0, 0, 0)
					paragraph.BorderSizePixel = 0
					paragraph.Size = UDim2.fromScale(1, 0)

					local paragraphHeader = Instance.new("TextLabel")
					paragraphHeader.Name = "ParagraphHeader"
					paragraphHeader.FontFace = Font.new(
						"rbxassetid://12187365364",
						Enum.FontWeight.SemiBold,
						Enum.FontStyle.Normal
					)
					paragraphHeader.RichText = true
					paragraphHeader.Text = ColorpickerFunctions.Settings.Name
					paragraphHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
					paragraphHeader.TextSize = 18
					paragraphHeader.TextTransparency = 0.4
					paragraphHeader.TextWrapped = true
					paragraphHeader.TextYAlignment = Enum.TextYAlignment.Top
					paragraphHeader.AutomaticSize = Enum.AutomaticSize.XY
					paragraphHeader.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					paragraphHeader.BackgroundTransparency = 1
					paragraphHeader.BorderColor3 = Color3.fromRGB(0, 0, 0)
					paragraphHeader.BorderSizePixel = 0
					paragraphHeader.Size = UDim2.fromScale(1, 0)
					paragraphHeader.Parent = paragraph

					local uIListLayout9 = Instance.new("UIListLayout")
					uIListLayout9.Name = "UIListLayout"
					uIListLayout9.Padding = UDim.new(0, 15)
					uIListLayout9.HorizontalAlignment = Enum.HorizontalAlignment.Center
					uIListLayout9.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout9.Parent = paragraph

					local uIPadding4 = Instance.new("UIPadding")
					uIPadding4.Name = "UIPadding"
					uIPadding4.PaddingBottom = UDim.new(0, 15)
					uIPadding4.Parent = paragraph

					local line = Instance.new("Frame")
					line.Name = "Line"
					line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					line.BackgroundTransparency = 0.9
					line.BorderColor3 = Color3.fromRGB(0, 0, 0)
					line.BorderSizePixel = 0
					line.LayoutOrder = 1
					line.Size = UDim2.new(1, 0, 0, 1)
					line.Parent = paragraph

					paragraph.Parent = prompt

					prompt.Parent = colorPicker

					colorPicker.Parent = base

					local fromHSV, fromRGB, v2, udim2 = Color3.fromHSV, Color3.fromRGB, Vector2.new, UDim2.new

					local wheel = wheel1
					local ring = target
					local slider = value
					local colour = color

					local modifierInputs = {
						Hex = hex.InputBox,
						Red = red.InputBox,
						Green = green.InputBox,
						Blue = blue.InputBox,
						Alpha = alpha.InputBox
					}

					local Mouse = LocalPlayer:GetMouse()

					local WheelDown, SlideDown = false, false
					local hue, saturation, value = 0, 0, 1

					local function toPolar(v)
						return math.atan2(v.y, v.x), v.magnitude
					end

					local function radToDeg(x)
						return ((x + math.pi) / (2 * math.pi)) * 360
					end

					local function degToRad(degrees)
						return degrees * (math.pi / 180)
					end

					local function hexToRGB(hex)
						hex = hex:gsub("#","")
						if #hex ~= 6 then return 0, 0, 0 end
						local r = tonumber(hex:sub(1, 2), 16) or 0
						local g = tonumber(hex:sub(3, 4), 16) or 0
						local b = tonumber(hex:sub(5, 6), 16) or 0
						return r, g, b
					end

					local function clampInput(value, min, max)
						local num = tonumber(value)
						if num then
							return math.clamp(num, min, max)
						end
						return min
					end

					local function update()
						local c = fromHSV(hue, saturation, value)
						colour.BackgroundColor3 = c
						colour.BackgroundTransparency = clampInput(modifierInputs.Alpha.Text, 0, 1)

						modifierInputs.Red.Text = tostring(math.floor(c.r * 255 + 0.5))
						modifierInputs.Green.Text = tostring(math.floor(c.g * 255 + 0.5))
						modifierInputs.Blue.Text = tostring(math.floor(c.b * 255 + 0.5))
						modifierInputs.Alpha.Text = clampInput(modifierInputs.Alpha.Text, 0, 1)

						local hexColor = string.format("#%02X%02X%02X", 
							math.floor(c.r * 255 + 0.5),
							math.floor(c.g * 255 + 0.5),
							math.floor(c.b * 255 + 0.5))
						modifierInputs.Hex.Text = hexColor
					end

					local function UpdateSlide(iX)
						local rY = iX - slider.AbsolutePosition.X
						local cY = math.clamp(rY, 0, slider.AbsoluteSize.X - slide.AbsoluteSize.X)
						slide.Position = udim2(0, cY, 0.5, 0)
						value = 1 - (cY / (slider.AbsoluteSize.X - slide.AbsoluteSize.X))
						update()
					end

					local function UpdateRing(iX, iY)
						local r = wheel.AbsoluteSize.x / 2
						local d = v2(iX, iY) - wheel.AbsolutePosition - wheel.AbsoluteSize / 2

						if d:Dot(d) > r * r then
							d = d.unit * r
						end

						ring.Position = udim2(0.5, d.x, 0.5, d.y)
						local phi, len = toPolar(d * v2(1, -1))
						hue, saturation = radToDeg(phi) / 360, math.clamp(len / r, 0, 1)
						slider.BackgroundColor3 = fromHSV(hue, saturation, 1)
						update()
					end

					local function UpdateSlideFromValue(value)
						local cY = (1 - value) * (slider.AbsoluteSize.X - slide.AbsoluteSize.X)
						slide.Position = UDim2.new(0, cY, 0.5, 0)
					end

					local function UpdateRingFromHSV(hue, saturation)
						local r = wheel.AbsoluteSize.X / 2
						local phi = degToRad(hue * 360)
						local len = saturation * r
						local x = len * math.cos(phi)
						local y = len * math.sin(phi)

						ring.Position = UDim2.new(0.5, -x, 0.5, y)
						slider.BackgroundColor3 = fromHSV(hue, saturation, 1)
					end

					local function updateFromRGB()
						local r = clampInput(modifierInputs.Red.Text, 0, 255)
						local g = clampInput(modifierInputs.Green.Text, 0, 255)
						local b = clampInput(modifierInputs.Blue.Text, 0, 255)
						modifierInputs.Red.Text = r
						modifierInputs.Green.Text = g
						modifierInputs.Blue.Text = b

						hue, saturation, value = Color3.fromRGB(r, g, b):ToHSV()

						UpdateSlideFromValue(value)
						UpdateRingFromHSV(hue, saturation)
						update()
					end

					local function updateFromHex()
						local hex = modifierInputs.Hex.Text
						local r, g, b = hexToRGB(hex)

						r = clampInput(r, 0, 255)
						g = clampInput(g, 0, 255)
						b = clampInput(b, 0, 255)

						modifierInputs.Red.Text = r
						modifierInputs.Green.Text = g
						modifierInputs.Blue.Text = b

						hue, saturation, value = Color3.fromRGB(r, g, b):ToHSV()
						UpdateSlideFromValue(value)
						UpdateRingFromHSV(hue, saturation)
						update()
					end

					local function updateFromSettings()
						local r = math.floor(ColorpickerFunctions.Color.R * 255 + 0.5)
						local g = math.floor(ColorpickerFunctions.Color.G * 255 + 0.5)
						local b = math.floor(ColorpickerFunctions.Color.B * 255 + 0.5)
						modifierInputs.Red.Text = r
						modifierInputs.Green.Text = g
						modifierInputs.Blue.Text = b
						modifierInputs.Alpha.Text = isAlpha and ColorpickerFunctions.Alpha or 0

						local hexColor = string.format("#%02X%02X%02X", r,g,b)
						modifierInputs.Hex.Text = hexColor

						hue, saturation, value = Color3.fromRGB(r, g, b):ToHSV()

						color1.BackgroundColor3 = ColorpickerFunctions.Color
						color1.BackgroundTransparency = isAlpha and ColorpickerFunctions.Alpha or 0

						colour.BackgroundColor3 = Color3.fromRGB(r,g,b)
						colour.BackgroundTransparency = isAlpha and ColorpickerFunctions.Alpha or 0

						UpdateSlideFromValue(value)
						UpdateRingFromHSV(hue, saturation)
					end

					wheel.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							WheelDown = true
							UpdateRing(Mouse.X, Mouse.Y)
						end
					end)

					slider.InputBegan:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							SlideDown = true
							UpdateSlide(Mouse.X)
						end
					end)

					slider.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							SlideDown = false
						end
					end)

					wheel.InputEnded:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
							WheelDown = false
						end
					end)

					UserInputService.InputChanged:Connect(function(input)
						if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
							if SlideDown then
								UpdateSlide(Mouse.X)
							elseif WheelDown then
								UpdateRing(Mouse.X, Mouse.Y)
							end
						end
					end)

					local function onFocusEnter(instance)
						local placeholder = instance.Text
						instance.Text = ""
						instance.PlaceholderText = placeholder
					end

					modifierInputs.Hex.FocusLost:Connect(updateFromHex)
					modifierInputs.Red.FocusLost:Connect(updateFromRGB)
					modifierInputs.Green.FocusLost:Connect(updateFromRGB)
					modifierInputs.Blue.FocusLost:Connect(updateFromRGB)
					modifierInputs.Alpha.FocusLost:Connect(update)

					modifierInputs.Hex.Focused:Connect(function()
						onFocusEnter(modifierInputs.Hex)
					end)
					modifierInputs.Red.Focused:Connect(function()
						onFocusEnter(modifierInputs.Red)
					end)
					modifierInputs.Green.Focused:Connect(function()
						onFocusEnter(modifierInputs.Green)
					end)
					modifierInputs.Blue.Focused:Connect(function()
						onFocusEnter(modifierInputs.Blue)
					end)
					modifierInputs.Alpha.Focused:Connect(function()
						onFocusEnter(modifierInputs.Alpha)
					end)

					local function makeCanvas()
						local ColorPickerCanvas = Instance.new("CanvasGroup")
						ColorPickerCanvas.Name = "ColorPickerCanvas"
						ColorPickerCanvas.BackgroundTransparency = 1
						ColorPickerCanvas.BorderSizePixel = 0
						ColorPickerCanvas.Size = UDim2.fromScale(1, 1)
						ColorPickerCanvas.ZIndex = 5
						ColorPickerCanvas.GroupTransparency = 1
						ColorPickerCanvas.Parent = base
						ColorPickerCanvas.Visible = false
						return ColorPickerCanvas
					end

					local function transition(isIn)
						local canvas = makeCanvas()
						local tweenTransparency = isIn and 0 or 1
						local tweenScale = isIn and 1 or 0.95
						local stateTransparency = isIn and 1 or 0
						local tweenInfo = TweenInfo.new(0.1, Enum.EasingStyle.Sine)
						local canvasTween = Tween(canvas, tweenInfo, { GroupTransparency = tweenTransparency })
						local scaleTween = Tween(promptUIScale, tweenInfo, { Scale = tweenScale })

						colorPicker.Visible = true
						colorPicker.Parent = canvas
						canvas.Visible = true
						canvas.GroupTransparency = stateTransparency
						canvasTween:Play()
						scaleTween:Play()
						canvasTween.Completed:Wait()

						if not isIn then
							colorPicker.Visible = false
							canvas.Visible = false
						end

						colorPicker.Parent = base
						canvas:Destroy()
					end

					local function colorpickerIn()
						transition(true)
					end

					local function colorpickerOut()
						transition(false)
					end

					interact.MouseButton1Click:Connect(colorpickerIn)

					cancel.MouseButton1Click:Connect(colorpickerOut)
					confirm.MouseButton1Click:Connect(function()
						colorpickerOut()
						local c = fromHSV(hue, saturation, value)
						ColorpickerFunctions.Color = Color3.fromRGB(c.r * 255, c.g * 255, c.b * 255)
						ColorpickerFunctions.Alpha = isAlpha and clampInput(modifierInputs.Alpha.Text, 0, 1)

						color1.BackgroundColor3 = ColorpickerFunctions.Color
						color1.BackgroundTransparency = isAlpha and ColorpickerFunctions.Alpha or 0

						colorC.BackgroundColor3 = ColorpickerFunctions.Color
						colorC.BackgroundTransparency = isAlpha and ColorpickerFunctions.Alpha or 0

						if ColorpickerFunctions.Settings.Callback then
							task.spawn(function()
								ColorpickerFunctions.Settings.Callback(ColorpickerFunctions.Color, isAlpha and ColorpickerFunctions.Alpha)
							end)
						end
					end)

					updateFromSettings()

					function ColorpickerFunctions:UpdateName(New)
						colorpickerName.Text = New
					end
					function ColorpickerFunctions:SetVisibility(State)
						colorpicker.Visible = State
					end

					function ColorpickerFunctions:SetColor(color3)
						ColorpickerFunctions.Color = color3
						colorC.BackgroundColor3 = color3

						local r = math.floor(ColorpickerFunctions.Color.R * 255 + 0.5)
						local g = math.floor(ColorpickerFunctions.Color.G * 255 + 0.5)
						local b = math.floor(ColorpickerFunctions.Color.B * 255 + 0.5)
						modifierInputs.Red.Text = r
						modifierInputs.Green.Text = g
						modifierInputs.Blue.Text = b

						local hexColor = string.format("#%02X%02X%02X", r,g,b)
						modifierInputs.Hex.Text = hexColor

						hue, saturation, value = Color3.fromRGB(r, g, b):ToHSV()

						color1.BackgroundColor3 = ColorpickerFunctions.Color
						colour.BackgroundColor3 = Color3.fromRGB(r,g,b)

						UpdateSlideFromValue(value)
						UpdateRingFromHSV(hue, saturation)

						if ColorpickerFunctions.Settings.Callback then
							task.spawn(function()
								ColorpickerFunctions.Settings.Callback(ColorpickerFunctions.Color, isAlpha and ColorpickerFunctions.Alpha)
							end)
						end
					end

					function ColorpickerFunctions:SetAlpha(alpha)
						ColorpickerFunctions.Alpha = alpha
						colorC.Transparency = alpha
						updateFromSettings()
					end

					if Flag then
						MacLib.Options[Flag] = ColorpickerFunctions
					end
					return ColorpickerFunctions
				end

				function SectionFunctions:Header(Settings, Flag)
					local HeaderFunctions = {Settings = Settings}

					local header = Instance.new("Frame")
					header.Name = "Header"
					header.AutomaticSize = Enum.AutomaticSize.Y
					header.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					header.BackgroundTransparency = 1
					header.BorderColor3 = Color3.fromRGB(0, 0, 0)
					header.BorderSizePixel = 0
					header.LayoutOrder = 0
					header.Size = UDim2.fromScale(1, 0)
					header.Parent = section

					local uIPadding = Instance.new("UIPadding")
					uIPadding.Name = "UIPadding"
					uIPadding.PaddingBottom = UDim.new(0, 5)
					uIPadding.Parent = header

					local headerText = Instance.new("TextLabel")
					headerText.Name = "HeaderText"
					headerText.FontFace = Font.new(
						assets.interFont,
						Enum.FontWeight.Medium,
						Enum.FontStyle.Normal
					)
					headerText.RichText = true
					headerText.Text = HeaderFunctions.Settings.Text or HeaderFunctions.Settings.Name
					headerText.TextColor3 = Color3.fromRGB(255, 255, 255)
					headerText.TextSize = 12
					headerText.TextTransparency = 0.3
					headerText.TextWrapped = true
					headerText.TextXAlignment = Enum.TextXAlignment.Left
					headerText.AutomaticSize = Enum.AutomaticSize.Y
					headerText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					headerText.BackgroundTransparency = 1
					headerText.BorderColor3 = Color3.fromRGB(0, 0, 0)
					headerText.BorderSizePixel = 0
					headerText.Size = UDim2.fromScale(1, 0)
					headerText.Parent = header

					function HeaderFunctions:UpdateName(New)
						headerText.Text = New
					end
					function HeaderFunctions:SetVisibility(State)
						header.Visible = State
					end

					if Flag then
						MacLib.Options[Flag] = HeaderFunctions
					end
					return HeaderFunctions
				end

				function SectionFunctions:Label(Settings, Flag)
					local LabelFunctions = {Settings = Settings}

					local label = Instance.new("Frame")
					label.Name = "Label"
					label.AutomaticSize = Enum.AutomaticSize.Y
					label.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					label.BackgroundTransparency = 1
					label.BorderColor3 = Color3.fromRGB(0, 0, 0)
					label.BorderSizePixel = 0
					label.Size = UDim2.new(1, 0, 0, 18)
					label.Parent = section

					local labelText = Instance.new("TextLabel")
					labelText.Name = "LabelText"
					labelText.FontFace = Font.new(assets.interFont)
					labelText.RichText = true
					labelText.Text = LabelFunctions.Settings.Text or LabelFunctions.Settings.Name -- Settings.Name Deprecated use Settings.Text
					labelText.TextColor3 = Color3.fromRGB(255, 255, 255)
					labelText.TextSize = 11
					labelText.TextTransparency = 0.5
					labelText.TextWrapped = true
					labelText.TextXAlignment = Enum.TextXAlignment.Left
					labelText.AutomaticSize = Enum.AutomaticSize.Y
					labelText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					labelText.BackgroundTransparency = 1
					labelText.BorderColor3 = Color3.fromRGB(0, 0, 0)
					labelText.BorderSizePixel = 0
					labelText.Size = UDim2.fromScale(1, 1)
					labelText.Parent = label

					function LabelFunctions:UpdateName(New)
						labelText.Text = New
					end
					function LabelFunctions:SetVisibility(State)
						label.Visible = State
					end

					if Flag then
						MacLib.Options[Flag] = LabelFunctions
					end
					return LabelFunctions
				end

				function SectionFunctions:SubLabel(Settings, Flag)
					local SubLabelFunctions = {Settings = Settings}

					local subLabel = Instance.new("Frame")
					subLabel.Name = "SubLabel"
					subLabel.AutomaticSize = Enum.AutomaticSize.Y
					subLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					subLabel.BackgroundTransparency = 1
					subLabel.BorderColor3 = Color3.fromRGB(0, 0, 0)
					subLabel.BorderSizePixel = 0
					subLabel.Size = UDim2.new(1, 0, 0, 0)
					subLabel.Parent = section

					local subLabelText = Instance.new("TextLabel")
					subLabelText.Name = "SubLabelText"
					subLabelText.FontFace = Font.new(assets.interFont)
					subLabelText.RichText = true
					subLabelText.Text = SubLabelFunctions.Settings.Text or SubLabelFunctions.Settings.Name -- Settings.Name Deprecated use Settings.Text
					subLabelText.TextColor3 = Color3.fromRGB(255, 255, 255)
					subLabelText.TextSize = 12
					subLabelText.TextTransparency = 0.7
					subLabelText.TextWrapped = true
					subLabelText.TextXAlignment = Enum.TextXAlignment.Left
					subLabelText.AutomaticSize = Enum.AutomaticSize.Y
					subLabelText.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					subLabelText.BackgroundTransparency = 1
					subLabelText.BorderColor3 = Color3.fromRGB(0, 0, 0)
					subLabelText.BorderSizePixel = 0
					subLabelText.Size = UDim2.fromScale(1, 1)
					subLabelText.Parent = subLabel

					function SubLabelFunctions:UpdateName(New)
						subLabelText.Text = New
					end
					function SubLabelFunctions:SetVisibility(State)
						subLabel.Visible = State
					end

					if Flag then
						MacLib.Options[Flag] = SubLabelFunctions
					end
					return SubLabelFunctions
				end

				function SectionFunctions:Paragraph(Settings, Flag)
					local ParagraphFunctions = {Settings = Settings}

					local paragraph = Instance.new("Frame")
					paragraph.Name = "Paragraph"
					paragraph.AutomaticSize = Enum.AutomaticSize.Y
					paragraph.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
					paragraph.BackgroundTransparency = 1
					paragraph.BorderColor3 = Color3.fromRGB(0, 0, 0)
					paragraph.BorderSizePixel = 0
					paragraph.Size = UDim2.new(1, 0, 0, 38)
					paragraph.Parent = section

					local paragraphHeader = Instance.new("TextLabel")
					paragraphHeader.Name = "ParagraphHeader"
					paragraphHeader.FontFace = Font.new(
						assets.interFont,
						Enum.FontWeight.Medium,
						Enum.FontStyle.Normal
					)
					paragraphHeader.RichText = true
					paragraphHeader.Text = ParagraphFunctions.Settings.Header
					paragraphHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
					paragraphHeader.TextSize = 12
					paragraphHeader.TextTransparency = 0.4
					paragraphHeader.TextWrapped = true
					paragraphHeader.TextXAlignment = Enum.TextXAlignment.Left
					paragraphHeader.AutomaticSize = Enum.AutomaticSize.Y
					paragraphHeader.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					paragraphHeader.BackgroundTransparency = 1
					paragraphHeader.BorderColor3 = Color3.fromRGB(0, 0, 0)
					paragraphHeader.BorderSizePixel = 0
					paragraphHeader.Size = UDim2.fromScale(1, 0)
					paragraphHeader.Parent = paragraph

					local uIListLayout = Instance.new("UIListLayout")
					uIListLayout.Name = "UIListLayout"
					uIListLayout.Padding = UDim.new(0, 5)
					uIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout.Parent = paragraph

					local paragraphBody = Instance.new("TextLabel")
					paragraphBody.Name = "ParagraphBody"
					paragraphBody.FontFace = Font.new(assets.interFont)
					paragraphBody.RichText = true
					paragraphBody.Text = ParagraphFunctions.Settings.Body
					paragraphBody.TextColor3 = Color3.fromRGB(255, 255, 255)
					paragraphBody.TextSize = 11
					paragraphBody.TextTransparency = 0.5
					paragraphBody.TextWrapped = true
					paragraphBody.TextXAlignment = Enum.TextXAlignment.Left
					paragraphBody.AutomaticSize = Enum.AutomaticSize.Y
					paragraphBody.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					paragraphBody.BackgroundTransparency = 1
					paragraphBody.BorderColor3 = Color3.fromRGB(0, 0, 0)
					paragraphBody.BorderSizePixel = 0
					paragraphBody.LayoutOrder = 1
					paragraphBody.Size = UDim2.fromScale(1, 0)
					paragraphBody.Parent = paragraph

					function ParagraphFunctions:UpdateHeader(New)
						paragraphHeader.Text = New
					end
					function ParagraphFunctions:UpdateBody(New)
						paragraphBody.Text = New
					end
					function ParagraphFunctions:SetVisibility(State)
						paragraph.Visible = State
					end

					if Flag then
						MacLib.Options[Flag] = ParagraphFunctions
					end
					return ParagraphFunctions
				end

				function SectionFunctions:Divider()
					local DividerFunctions = {}

					local divider = Instance.new("Frame")
					divider.Name = "Divider"
					divider.AnchorPoint = Vector2.new(0, 1)
					divider.AutomaticSize = Enum.AutomaticSize.Y
					divider.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					divider.BackgroundTransparency = 1
					divider.BorderColor3 = Color3.fromRGB(0, 0, 0)
					divider.BorderSizePixel = 0
					divider.Position = UDim2.fromScale(0, 1)
					divider.Size = UDim2.new(1, 0, 0, 1)
					divider.Parent = section

					local uIPadding = Instance.new("UIPadding")
					uIPadding.Name = "UIPadding"
					uIPadding.PaddingBottom = UDim.new(0, 8)
					uIPadding.PaddingTop = UDim.new(0, 8)
					uIPadding.Parent = divider

					local uIListLayout = Instance.new("UIListLayout")
					uIListLayout.Name = "UIListLayout"
					uIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
					uIListLayout.Parent = divider

					local line = Instance.new("Frame")
					line.Name = "Line"
					line.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					line.BackgroundTransparency = 0.9
					line.BorderColor3 = Color3.fromRGB(0, 0, 0)
					line.BorderSizePixel = 0
					line.Size = UDim2.new(1, 0, 0, 1)
					line.Parent = divider

					function DividerFunctions:Remove()
						divider:Destroy()
					end
					function DividerFunctions:SetVisibility(State)
						divider.Visible = State
					end

					return DividerFunctions
				end

				function SectionFunctions:Spacer()
					local SpacerFunctions = {}

					local spacer = Instance.new("Frame")
					spacer.Name = "Spacer"
					spacer.AnchorPoint = Vector2.new(0, 1)
					spacer.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
					spacer.BackgroundTransparency = 1
					spacer.BorderColor3 = Color3.fromRGB(0, 0, 0)
					spacer.BorderSizePixel = 0
					spacer.Position = UDim2.fromScale(0, 1)
					spacer.Parent = section

					function SpacerFunctions:Remove()
						spacer:Destroy()
					end
					function SpacerFunctions:SetVisibility(State)
						spacer.Visible = State
					end

					return SpacerFunctions
				end

				return SectionFunctions
			end

			local function SelectCurrentTab()
				local easetime = 0.15

				if currentTabInstance then
					currentTabInstance.Parent = nil
				end

				for i, tabInfo in pairs(tabs) do
					Tween(i, TweenInfo.new(easetime, Enum.EasingStyle.Sine), {
						BackgroundTransparency = (i == tabSwitcher and 0.98 or 1)
					}):Play()

					if tabInfo.tabStroke then
						Tween(tabInfo.tabStroke, TweenInfo.new(easetime, Enum.EasingStyle.Sine), {
							Transparency = (i == tabSwitcher and 0.95 or 1)
						}):Play()
					end
					if tabInfo.switcherImage then
						Tween(tabInfo.switcherImage, TweenInfo.new(easetime, Enum.EasingStyle.Sine), {
							ImageTransparency = (i == tabSwitcher and 0.1 or 0.5)
						}):Play()
					end
					if tabInfo.switcherName then
						Tween(tabInfo.switcherName, TweenInfo.new(easetime, Enum.EasingStyle.Sine), {
							TextTransparency = (i == tabSwitcher and 0.1 or 0.5)
						}):Play()
					end
				end

				tabs[tabSwitcher].tabContent.Parent = content
				currentTabInstance = tabs[tabSwitcher].tabContent
				currentTab.Text = Settings.Name
			end

			tabSwitcher.MouseButton1Click:Connect(function()
				SelectCurrentTab()
			end)

			function TabFunctions:Select()
				SelectCurrentTab()
			end

			function TabFunctions:InsertConfigSection(Side)
				local configSection = TabFunctions:Section({ Side = "Left" })

				if isStudio then
					configSection:Label({Text = "Config system unavailable. (Environment isStudio)"})
					return "Config system unavailable." 
				end

				local inputPath = nil
				local selectedConfig = nil

				configSection:Input({
					Name = "Config Name",
					Placeholder = "Name",
					AcceptedCharacters = "All",
					Callback = function(input)
						inputPath = input
					end,
				})

				local configSelection = configSection:Dropdown({
					Name = "Select Config",
					Multi = false,
					Required = false,
					Options = MacLib:RefreshConfigList(),
					Callback = function(Value)
						selectedConfig = Value
					end,
				})

				configSection:Button({
					Name = "Create Config",
					Callback = function()
						if not inputPath or string.gsub(inputPath, " ", "") == "" then
							WindowFunctions:Notify({
								Title = "Interface",
								Description = "Config name cannot be empty."
							})
							return
						end

						local success, returned = MacLib:SaveConfig(inputPath)
						if not success then
							WindowFunctions:Notify({
								Title = "Interface",
								Description = "Unable to save config, return error: " .. returned
							})
						end

						WindowFunctions:Notify({
							Title = "Interface",
							Description = string.format("Created config %q", inputPath),
						})

						configSelection:ClearOptions()
						configSelection:InsertOptions(MacLib:RefreshConfigList())
					end,
				})

				configSection:Button({
					Name = "Load Config",
					Callback = function()
						local success, returned = MacLib:LoadConfig(configSelection.Value)
						if not success then
							WindowFunctions:Notify({
								Title = "Interface",
								Description = "Unable to load config, return error: " .. returned
							})
							return
						end

						WindowFunctions:Notify({
							Title = "Interface",
							Description = string.format("Loaded config %q", configSelection.Value),
						})
					end,
				})

				configSection:Button({
					Name = "Overwrite Config",
					Callback = function()
						local success, returned = MacLib:SaveConfig(configSelection.Value)
						if not success then
							WindowFunctions:Notify({
								Title = "Interface",
								Description = "Unable to overwrite config, return error: " .. returned
							})
							return
						end

						WindowFunctions:Notify({
							Title = "Interface",
							Description = string.format("Overwrote config %q", configSelection.Value),
						})
					end,
				})

				configSection:Button({
					Name = "Refresh Config List",
					Callback = function()
						configSelection:ClearOptions()
						configSelection:InsertOptions(MacLib:RefreshConfigList())
					end,
				})

				local autoloadLabel

				configSection:Button({
					Name = "Set as autoload",
					Callback = function()
						local name = configSelection.Value
						writefile(MacLib.Folder .. "/settings/autoload.txt", name)
						autoloadLabel:UpdateName("Autoload config: " .. name)
						WindowFunctions:Notify({
							Title = "Interface",
							Description = string.format("Set %q as autoload", name),
						})
					end,
				})

				autoloadLabel = configSection:Label({Text = "Autoload config: None"})

				if isfile(MacLib.Folder .. "/settings/autoload.txt") then
					local name = readfile(MacLib.Folder .. "/settings/autoload.txt")
					autoloadLabel:UpdateName("Autoload config: " .. name)
				end
			end

			tabs[tabSwitcher] = {
				tabContent = elements1,
				tabStroke = tabSwitcherUIStroke,
				switcherImage = tabImage,
				switcherName = tabSwitcherName,
			}

			return TabFunctions
		end

		return SectionFunctions
	end

	function WindowFunctions:Notify(Settings)
		local NotificationFunctions = {}

		local notification = Instance.new("Frame")
		notification.Name = "Notification"
		notification.AnchorPoint = Vector2.new(0.5, 0.5)
		notification.AutomaticSize = Enum.AutomaticSize.Y
		notification.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
		notification.BorderColor3 = Color3.fromRGB(0, 0, 0)
		notification.BorderSizePixel = 0
		notification.Position = UDim2.fromScale(0.5, 0.5)
		notification.Size = UDim2.fromOffset(Settings.SizeX or 250, 0)

		notification.Parent = notifications

		local notificationUIStroke = Instance.new("UIStroke")
		notificationUIStroke.Name = "NotificationUIStroke"
		notificationUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		notificationUIStroke.Color = Color3.fromRGB(255, 255, 255)
		notificationUIStroke.Transparency = 0.9
		notificationUIStroke.Parent = notification

		local notificationUICorner = Instance.new("UICorner")
		notificationUICorner.Name = "NotificationUICorner"
		notificationUICorner.CornerRadius = UDim.new(0, 10)
		notificationUICorner.Parent = notification

		local notificationUIScale = Instance.new("UIScale")
		notificationUIScale.Name = "NotificationUIScale"
		notificationUIScale.Parent = notification
		notificationUIScale.Scale = 0

		local notificationInformation = Instance.new("Frame")
		notificationInformation.Name = "NotificationInformation"
		notificationInformation.AutomaticSize = Enum.AutomaticSize.Y
		notificationInformation.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		notificationInformation.BackgroundTransparency = 1
		notificationInformation.BorderColor3 = Color3.fromRGB(0, 0, 0)
		notificationInformation.BorderSizePixel = 0
		notificationInformation.Size = UDim2.fromScale(1, 1)

		local notificationTitle = Instance.new("TextLabel")
		notificationTitle.Name = "NotificationTitle"
		notificationTitle.FontFace = Font.new(
			assets.interFont,
			Enum.FontWeight.SemiBold,
			Enum.FontStyle.Normal
		)
		notificationTitle.RichText = true
		notificationTitle.Text = Settings.Title
		notificationTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
		notificationTitle.TextSize = 13
		notificationTitle.TextTransparency = 0.2
		notificationTitle.TextTruncate = Enum.TextTruncate.SplitWord
		notificationTitle.TextXAlignment = Enum.TextXAlignment.Left
		notificationTitle.TextYAlignment = Enum.TextYAlignment.Top
		notificationTitle.AutomaticSize = Enum.AutomaticSize.XY
		notificationTitle.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		notificationTitle.BackgroundTransparency = 1
		notificationTitle.BorderColor3 = Color3.fromRGB(0, 0, 0)
		notificationTitle.BorderSizePixel = 0
		notificationTitle.Size = UDim2.new(1, -12, 0, 0)

		local notificationTitleUIPadding = Instance.new("UIPadding")
		notificationTitleUIPadding.Name = "NotificationTitleUIPadding"
		notificationTitleUIPadding.PaddingRight = UDim.new(0, 25)
		notificationTitleUIPadding.Parent = notificationTitle

		notificationTitle.Parent = notificationInformation

		local notificationDescription = Instance.new("TextLabel")
		notificationDescription.Name = "NotificationDescription"
		notificationDescription.FontFace = Font.new(
			assets.interFont,
			Enum.FontWeight.Medium,
			Enum.FontStyle.Normal
		)
		notificationDescription.Text = Settings.Description
		notificationDescription.TextColor3 = Color3.fromRGB(255, 255, 255)
		notificationDescription.TextSize = 11
		notificationDescription.TextTransparency = 0.5
		notificationDescription.TextWrapped = true
		notificationDescription.RichText = true
		notificationDescription.TextXAlignment = Enum.TextXAlignment.Left
		notificationDescription.TextYAlignment = Enum.TextYAlignment.Top
		notificationDescription.AutomaticSize = Enum.AutomaticSize.XY
		notificationDescription.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		notificationDescription.BackgroundTransparency = 1
		notificationDescription.BorderColor3 = Color3.fromRGB(0, 0, 0)
		notificationDescription.BorderSizePixel = 0
		notificationDescription.Size = UDim2.new(1, -12, 0, 0)

		local notificationDescriptionUIPadding = Instance.new("UIPadding")
		notificationDescriptionUIPadding.Name = "NotificationDescriptionUIPadding"
		notificationDescriptionUIPadding.PaddingRight = UDim.new(0, 25)
		notificationDescriptionUIPadding.PaddingTop = UDim.new(0, 17)
		notificationDescriptionUIPadding.Parent = notificationDescription

		notificationDescription.Parent = notificationInformation

		local notificationUIPadding = Instance.new("UIPadding")
		notificationUIPadding.Name = "NotificationUIPadding"
		notificationUIPadding.PaddingBottom = UDim.new(0, 12)
		notificationUIPadding.PaddingLeft = UDim.new(0, 10)
		notificationUIPadding.PaddingRight = UDim.new(0, 10)
		notificationUIPadding.PaddingTop = UDim.new(0, 10)
		notificationUIPadding.Parent = notificationInformation

		notificationInformation.Parent = notification

		local notificationControls = Instance.new("Frame")
		notificationControls.Name = "NotificationControls"
		notificationControls.AutomaticSize = Enum.AutomaticSize.Y
		notificationControls.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		notificationControls.BackgroundTransparency = 1
		notificationControls.BorderColor3 = Color3.fromRGB(0, 0, 0)
		notificationControls.BorderSizePixel = 0
		notificationControls.Size = UDim2.fromScale(1, 1)

		local interactable = Instance.new("TextButton")
		interactable.Name = "Interactable"
		interactable.FontFace = Font.new(assets.interFont)
		interactable.Text = "✓"
		interactable.TextColor3 = Color3.fromRGB(255, 255, 255)
		interactable.TextSize = 17
		interactable.TextTransparency = 0.2
		interactable.AnchorPoint = Vector2.new(1, 0.5)
		interactable.AutomaticSize = Enum.AutomaticSize.XY
		interactable.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		interactable.BackgroundTransparency = 1
		interactable.BorderColor3 = Color3.fromRGB(0, 0, 0)
		interactable.BorderSizePixel = 0
		interactable.LayoutOrder = 1
		interactable.Position = UDim2.fromScale(1, 0.5)
		interactable.Parent = notificationControls

		local uIPadding = Instance.new("UIPadding")
		uIPadding.Name = "UIPadding"
		uIPadding.PaddingBottom = UDim.new(0, 6)
		uIPadding.PaddingRight = UDim.new(0, 13)
		uIPadding.PaddingTop = UDim.new(0, 6)
		uIPadding.Parent = notificationControls

		notificationControls.Parent = notification

		local tweens = {
			In = Tween(notificationUIScale, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Scale = Settings.Scale or 1
			}),
			Out = Tween(notificationUIScale, TweenInfo.new(0.2, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out), {
				Scale = 0
			}),
		}

		local styles = {
			None = function() interactable:Destroy() end,
			Confirm = function() interactable.Text = "✓" end,
			Cancel = function() interactable.Text = "✗" end
		}

		local style = styles[Settings.Style] or function() interactable:Destroy() end
		style()

		if interactable then
			interactable.MouseButton1Click:Connect(function()
				NotificationFunctions:Cancel()
				if Settings.Callback then
					task.spawn(Settings.Callback)
				end
			end)
		end

		local AnimateNotification = task.spawn(function()
			tweens.In:Play()

			Settings.Lifetime = Settings.Lifetime or 3

			if Settings.Lifetime ~= 0 then
				task.wait(Settings.Lifetime)

				local out = tweens.Out
				out:Play()
				out.Completed:Wait()
				notification:Destroy()
			end
		end)

		function NotificationFunctions:UpdateTitle(New)
			notificationTitle.Text = New
		end

		function NotificationFunctions:UpdateDescription(New)
			notificationDescription.Text = New
		end

		function NotificationFunctions:Resize(X)
			local targ = X or 250
			notification.Size = UDim2.fromOffset(targ, 0)
		end

		function NotificationFunctions:Cancel()
			task.cancel(AnimateNotification)

			local out = tweens.Out
			out:Play()
			out.Completed:Wait()
			notification:Destroy()
		end

		return NotificationFunctions
	end

	function WindowFunctions:Dialog(Settings)
		local DialogFunctions = {}

		local dialogCanvas = Instance.new("CanvasGroup")
		dialogCanvas.Name = "DialogCanvas"
		dialogCanvas.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		dialogCanvas.BackgroundTransparency = 1
		dialogCanvas.BorderColor3 = Color3.fromRGB(0, 0, 0)
		dialogCanvas.BorderSizePixel = 0
		dialogCanvas.Size = UDim2.fromScale(1, 1)
		dialogCanvas.GroupTransparency = 1
		dialogCanvas.Parent = base

		local dialog = Instance.new("Frame")
		dialog.Name = "Dialog"
		dialog.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		dialog.BackgroundTransparency = 0.5
		dialog.BorderColor3 = Color3.fromRGB(0, 0, 0)
		dialog.BorderSizePixel = 0
		dialog.Size = UDim2.fromScale(1, 1)

		local dialogUICorner = Instance.new("UICorner")
		dialogUICorner.Name = "BaseUICorner"
		dialogUICorner.CornerRadius = UDim.new(0, 10)
		dialogUICorner.Parent = dialog

		local prompt = Instance.new("Frame")
		prompt.Name = "Prompt"
		prompt.AnchorPoint = Vector2.new(0.5, 0.5)
		prompt.AutomaticSize = Enum.AutomaticSize.Y
		prompt.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
		prompt.BorderColor3 = Color3.fromRGB(0, 0, 0)
		prompt.BorderSizePixel = 0
		prompt.Position = UDim2.fromScale(0.5, 0.5)
		prompt.Size = UDim2.fromOffset(280, 0)

		local promptUIScale = Instance.new("UIScale")
		promptUIScale.Name = "BaseUIScale"
		promptUIScale.Parent = prompt
		promptUIScale.Scale = 0.95

		local globalSettingsUIStroke = Instance.new("UIStroke")
		globalSettingsUIStroke.Name = "GlobalSettingsUIStroke"
		globalSettingsUIStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		globalSettingsUIStroke.Color = Color3.fromRGB(236, 240, 248)
		globalSettingsUIStroke.Transparency = 0.9
		globalSettingsUIStroke.Parent = prompt

		local globalSettingsUICorner = Instance.new("UICorner")
		globalSettingsUICorner.Name = "GlobalSettingsUICorner"
		globalSettingsUICorner.CornerRadius = UDim.new(0, 10)
		globalSettingsUICorner.Parent = prompt

		local globalSettingsUIPadding = Instance.new("UIPadding")
		globalSettingsUIPadding.Name = "GlobalSettingsUIPadding"
		globalSettingsUIPadding.PaddingBottom = UDim.new(0, 20)
		globalSettingsUIPadding.PaddingLeft = UDim.new(0, 20)
		globalSettingsUIPadding.PaddingRight = UDim.new(0, 20)
		globalSettingsUIPadding.PaddingTop = UDim.new(0, 20)
		globalSettingsUIPadding.Parent = prompt

		local paragraph = Instance.new("Frame")
		paragraph.Name = "Paragraph"
		paragraph.AutomaticSize = Enum.AutomaticSize.Y
		paragraph.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		paragraph.BackgroundTransparency = 1
		paragraph.BorderColor3 = Color3.fromRGB(0, 0, 0)
		paragraph.BorderSizePixel = 0
		paragraph.Size = UDim2.new(1, 0, 0, 38)

		local paragraphHeader = Instance.new("TextLabel")
		paragraphHeader.Name = "ParagraphHeader"
		paragraphHeader.FontFace = Font.new(
			assets.interFont,
			Enum.FontWeight.Medium,
			Enum.FontStyle.Normal
		)
		paragraphHeader.RichText = true
		paragraphHeader.Text = Settings.Title
		paragraphHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
		paragraphHeader.TextSize = 18
		paragraphHeader.TextTransparency = 0.4
		paragraphHeader.TextWrapped = true
		paragraphHeader.AutomaticSize = Enum.AutomaticSize.Y
		paragraphHeader.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		paragraphHeader.BackgroundTransparency = 1
		paragraphHeader.BorderColor3 = Color3.fromRGB(0, 0, 0)
		paragraphHeader.BorderSizePixel = 0
		paragraphHeader.Size = UDim2.fromScale(1, 0)
		paragraphHeader.Parent = paragraph

		local uIListLayout = Instance.new("UIListLayout")
		uIListLayout.Name = "UIListLayout"
		uIListLayout.Padding = UDim.new(0, 15)
		uIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
		uIListLayout.Parent = paragraph

		local paragraphBody = Instance.new("TextLabel")
		paragraphBody.Name = "ParagraphBody"
		paragraphBody.FontFace = Font.new(assets.interFont)
		paragraphBody.RichText = true
		paragraphBody.Text = Settings.Description
		paragraphBody.TextColor3 = Color3.fromRGB(255, 255, 255)
		paragraphBody.TextSize = 14
		paragraphBody.TextTransparency = 0.5
		paragraphBody.TextWrapped = true
		paragraphBody.AutomaticSize = Enum.AutomaticSize.Y
		paragraphBody.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		paragraphBody.BackgroundTransparency = 1
		paragraphBody.BorderColor3 = Color3.fromRGB(0, 0, 0)
		paragraphBody.BorderSizePixel = 0
		paragraphBody.LayoutOrder = 1
		paragraphBody.Size = UDim2.fromScale(1, 0)
		paragraphBody.Parent = paragraph

		paragraph.Parent = prompt

		local interactions = Instance.new("Frame")
		interactions.Name = "Interactions"
		interactions.AutomaticSize = Enum.AutomaticSize.Y
		interactions.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		interactions.BackgroundTransparency = 1
		interactions.BorderColor3 = Color3.fromRGB(0, 0, 0)
		interactions.BorderSizePixel = 0
		interactions.LayoutOrder = 1
		interactions.Size = UDim2.fromScale(1, 0)

		local uIListLayout1 = Instance.new("UIListLayout")
		uIListLayout1.Name = "UIListLayout"
		uIListLayout1.Padding = UDim.new(0, 10)
		uIListLayout1.SortOrder = Enum.SortOrder.LayoutOrder
		uIListLayout1.Parent = interactions

		local uIPadding = Instance.new("UIPadding")
		uIPadding.Name = "UIPadding"
		uIPadding.PaddingTop = UDim.new(0, 20)
		uIPadding.Parent = interactions

		interactions.Parent = prompt

		local uIListLayout2 = Instance.new("UIListLayout")
		uIListLayout2.Name = "UIListLayout"
		uIListLayout2.SortOrder = Enum.SortOrder.LayoutOrder
		uIListLayout2.Parent = prompt

		prompt.Parent = dialog

		dialog.Parent = dialogCanvas

		local canvasIn = Tween(dialogCanvas, TweenInfo.new(0.1, Enum.EasingStyle.Sine), { GroupTransparency = 0 })
		local canvasOut = Tween(dialogCanvas, TweenInfo.new(0.1, Enum.EasingStyle.Sine), { GroupTransparency = 1 })

		local scaleIn = Tween(promptUIScale, TweenInfo.new(0.1, Enum.EasingStyle.Sine), { Scale = 1 })
		local scaleOut = Tween(promptUIScale, TweenInfo.new(0.1, Enum.EasingStyle.Sine), { Scale = 0.95 })

		local function dialogIn()
			canvasIn:Play()
			scaleIn:Play()
			canvasIn.Completed:Wait()
			dialog.Parent = base
		end

		local function dialogOut()
			if not dialog.Parent then return end
			dialog.Parent = dialogCanvas
			canvasOut:Play()
			scaleOut:Play()
			canvasOut.Completed:Wait()
			dialogCanvas:Destroy()
		end

		for _, v in pairs(Settings.Buttons) do
			local button = Instance.new("TextButton")
			button.Name = "Button"
			button.FontFace = Font.new(assets.interFont)
			button.Text = v.Name
			button.TextColor3 = Color3.fromRGB(255, 255, 255)
			button.TextSize = 15
			button.TextTransparency = 0.5
			button.TextTruncate = Enum.TextTruncate.AtEnd
			button.AutoButtonColor = false
			button.AutomaticSize = Enum.AutomaticSize.Y
			button.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
			button.BorderColor3 = Color3.fromRGB(0, 0, 0)
			button.BorderSizePixel = 0
			button.Size = UDim2.fromScale(1, 0)

			local uIPadding1 = Instance.new("UIPadding")
			uIPadding1.Name = "UIPadding"
			uIPadding1.PaddingBottom = UDim.new(0, 9)
			uIPadding1.PaddingLeft = UDim.new(0, 10)
			uIPadding1.PaddingRight = UDim.new(0, 10)
			uIPadding1.PaddingTop = UDim.new(0, 9)
			uIPadding1.Parent = button

			local baseUICorner1 = Instance.new("UICorner")
			baseUICorner1.Name = "BaseUICorner"
			baseUICorner1.CornerRadius = UDim.new(0, 10)
			baseUICorner1.Parent = button

			button.Parent = interactions

			local TweenSettings = {
				DefaultTransparency = 0,
				DefaultTransparency2 = 0.5,
				HoverTransparency = 0.3,
				HoverTransparency2 = 0.6,

				EasingStyle = Enum.EasingStyle.Sine
			}

			local function ChangeState(State)
				if State == "Idle" then
					Tween(button, TweenInfo.new(0.2, TweenSettings.EasingStyle), {
						BackgroundTransparency = TweenSettings.DefaultTransparency,
						TextTransparency = TweenSettings.DefaultTransparency2
					}):Play()
				elseif State == "Hover" then
					Tween(button, TweenInfo.new(0.2, TweenSettings.EasingStyle), {
						BackgroundTransparency = TweenSettings.HoverTransparency,
						TextTransparency = TweenSettings.HoverTransparency2
					}):Play()
				end
			end

			button.MouseButton1Click:Connect(function()
				if dialogCanvas.GroupTransparency ~= 0 then return end
				if v.Callback then
					v.Callback()
				end

				dialogOut()
			end)

			button.MouseEnter:Connect(function()
				ChangeState("Hover")
			end)
			button.MouseLeave:Connect(function()
				ChangeState("Idle")
			end)
		end

		dialogIn()

		function DialogFunctions:UpdateTitle(New)
			paragraphHeader.Text = New
		end
		function DialogFunctions:UpdateDescription(New)
			paragraphBody.Text = New
		end

		function DialogFunctions:Cancel()
			dialogOut()
		end

		return DialogFunctions
	end

	function WindowFunctions:SetNotificationsState(State)
		notifications.Visible = State
	end

	function WindowFunctions:GetNotificationsState(State)
		return notifications.Visible
	end

	function WindowFunctions:SetState(State)
		windowState = State
		base.Visible = State
	end

	function WindowFunctions:GetState()
		return windowState
	end

	local onUnloadCallback

	function WindowFunctions:Unload()
		if onUnloadCallback then
			onUnloadCallback()  
		end
		macLib:Destroy()
		unloaded = true
	end

	function WindowFunctions.onUnloaded(callback)
		onUnloadCallback = callback
	end

	local MenuKeybind = Settings.Keybind or Enum.KeyCode.RightControl

	local function ToggleMenu()
		local state = not WindowFunctions:GetState()
		WindowFunctions:SetState(state)
		WindowFunctions:Notify({
			Title = Settings.Title,
			Description = (state and "Maximized " or "Minimized ") .. "the menu. Use " .. tostring(MenuKeybind.Name) .. " to toggle it.",
			Lifetime = 5
		})
	end

	UserInputService.InputEnded:Connect(function(inp, gpe)
		if gpe then return end
		if inp.KeyCode == MenuKeybind then
			ToggleMenu()
		end
	end)

	minimize.MouseButton1Click:Connect(ToggleMenu)
	exit.MouseButton1Click:Connect(function()
		WindowFunctions:Dialog({
			Title = Settings.Title,
			Description = "Are you sure you want to exit the menu? You will lose any unsaved configurations.",
			Buttons = {
				{
					Name = "Confirm",
					Callback = function()
						WindowFunctions:Unload()
					end,
				},
				{
					Name = "Cancel"
				}
			}
		})
	end)

	function WindowFunctions:SetKeybind(Keycode)
		MenuKeybind = Keycode
	end

	function WindowFunctions:SetAcrylicBlurState(State)
		acrylicBlur = State
		base.BackgroundTransparency = State and 0.55 or 0.08
	end

	function WindowFunctions:GetAcrylicBlurState()
		return acrylicBlur
	end

	local function _SetUserInfoState(State)
		if State then
			headshot.Image = (isReady and headshotImage) or "rbxassetid://0"
			username.Text = "@" .. LocalPlayer.Name
			displayName.Text = LocalPlayer.DisplayName
		else
			headshot.Image = assets.userInfoBlurred
			local nameLength = #LocalPlayer.Name
			local displayNameLength = #LocalPlayer.DisplayName
			username.Text = "@" .. string.rep(".", nameLength)
			displayName.Text = string.rep(".", displayNameLength)
		end
	end

	local showUserInfo
	if Settings.ShowUserInfo ~= nil then
		showUserInfo = Settings.ShowUserInfo
	else
		showUserInfo = true
	end

	_SetUserInfoState(showUserInfo)

	if showUserInfo == false then
		userInfo.Visible = false
		userInfo.Size = UDim2.new(1, 0, 0, 0)
		tabSwitchers.Size = UDim2.fromScale(1, 1)
		sidebarGroupUIPadding.PaddingTop = UDim.new(0, 4)
	end

	function WindowFunctions:SetUserInfoState(State)
		_SetUserInfoState(State)
	end
	function WindowFunctions:GetUserInfoState(State)
		return showUserInfo
	end

	function WindowFunctions:SetSize(Size)
		base.Size = Size
	end
	function WindowFunctions:GetSize(Size)
		return base.Size
	end

	function WindowFunctions:SetScale(Scale)
		baseUIScale.Scale = Scale
	end
	function WindowFunctions:GetScale()
		return baseUIScale.Scale
	end

	local ClassParser = {
		["Toggle"] = {
			Save = function(Flag, data)
				return {
					type = "Toggle", 
					flag = Flag, 
					state = data.State or false
				}
			end,
			Load = function(Flag, data)
				if MacLib.Options[Flag] and data.state then
					MacLib.Options[Flag]:UpdateState(data.state)
				end
			end
		},
		["Slider"] = {
			Save = function(Flag, data)
				return {
					type = "Slider", 
					flag = Flag, 
					value = (data.Value and tostring(data.Value)) or false
				}
			end,
			Load = function(Flag, data)
				if MacLib.Options[Flag] and data.value then
					MacLib.Options[Flag]:UpdateValue(data.value)
				end
			end
		},
		["Input"] = {
			Save = function(Flag, data)
				return {
					type = "Input", 
					flag = Flag, 
					text = data.Text
				}
			end,
			Load = function(Flag, data)
				if MacLib.Options[Flag] and data.text and type(data.text) == "string" then
					MacLib.Options[Flag]:UpdateText(data.text)
				end
			end
		},
		["Keybind"] = {
			Save = function(Flag, data)
				return {
					type = "Keybind", 
					flag = Flag, 
					bind = (typeof(data.Bind) == "EnumItem" and data.Bind.Name) or nil
				}
			end,
			Load = function(Flag, data)
				if MacLib.Options[Flag] and data.bind then
					MacLib.Options[Flag]:Bind(Enum.KeyCode[data.bind])
				end
			end
		},
		["Dropdown"] = {
			Save = function(Flag, data)
				return {
					type = "Dropdown", 
					flag = Flag, 
					value = data.Value
				}
			end,
			Load = function(Flag, data)
				if MacLib.Options[Flag] and data.value then
					MacLib.Options[Flag]:UpdateSelection(data.value)
				end
			end
		},
		["Colorpicker"] = {
			Save = function(Flag, data)
				local function Color3ToHex(color)
					return string.format("#%02X%02X%02X", math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255))
				end

				return {
					type = "Colorpicker", 
					flag = Flag, 
					color = Color3ToHex(data.Color) or nil,
					alpha = data.Alpha
				}
			end,
			Load = function(Flag, data)
				local function HexToColor3(hex)
					local r = tonumber(hex:sub(2, 3), 16) / 255
					local g = tonumber(hex:sub(4, 5), 16) / 255
					local b = tonumber(hex:sub(6, 7), 16) / 255
					return Color3.new(r, g, b)
				end

				if MacLib.Options[Flag] and data.color then
					MacLib.Options[Flag]:SetColor(HexToColor3(data.color)) 
					if data.alpha then
						MacLib.Options[Flag]:SetAlpha(data.alpha)
					end
				end
			end
		}
	}

	local function BuildFolderTree()
		if isStudio or not (isfolder and makefolder) then return "Config system unavailable." end

		local paths = {
			MacLib.Folder,
			MacLib.Folder .. "/settings"
		}

		for i = 1, #paths do
			local str = paths[i]
			if not isfolder(str) then
				makefolder(str)
			end
		end
	end

	function MacLib:LoadAutoLoadConfig()
		if isStudio or not (isfile and readfile) then return "Config system unavailable." end

		if isfile(MacLib.Folder .. "/settings/autoload.txt") then
			local name = readfile(MacLib.Folder .. "/settings/autoload.txt")

			local suc, err = MacLib:LoadConfig(name)
			if not suc then
				WindowFunctions:Notify({
					Title = "Interface",
					Description = "Error loading autoload config: " .. err
				})
			end

			WindowFunctions:Notify({
				Title = "Interface",
				Description = string.format("Autoloaded config: %q", name),
			})
		end
	end

	function MacLib:SetFolder(Folder)
		if isStudio then return "Config system unavailable." end

		MacLib.Folder = Folder;
		BuildFolderTree()
	end

	function MacLib:SaveConfig(Path)
		if isStudio or not writefile then return "Config system unavailable." end

		if (not Path) then
			return false, "Please select a config file."
		end

		local fullPath = MacLib.Folder .. "/settings/" .. Path .. ".json"

		local data = {
			objects = {}
		}

		for flag, option in next, MacLib.Options do
			if not ClassParser[option.Class] then continue end
			if option.IgnoreConfig then continue end

			table.insert(data.objects, ClassParser[option.Class].Save(flag, option))
		end	

		local success, encoded = pcall(HttpService.JSONEncode, HttpService, data)
		if not success then
			return false, "Unable to encode into JSON data"
		end

		writefile(fullPath, encoded)
		return true
	end

	function MacLib:LoadConfig(Path)
		if isStudio or not (isfile and readfile) then return "Config system unavailable." end

		if (not Path) then
			return false, "Please select a config file."
		end

		local file = MacLib.Folder .. "/settings/" .. Path .. ".json"
		if not isfile(file) then return false, "Invalid file" end

		local success, decoded = pcall(HttpService.JSONDecode, HttpService, readfile(file))
		if not success then return false, "Unable to decode JSON data." end

		for _, option in next, decoded.objects do
			if ClassParser[option.type] then
				task.spawn(function() 
					ClassParser[option.type].Load(option.flag, option) 
				end)
			end
		end

		return true
	end

	function MacLib:RefreshConfigList()
		if isStudio or not (isfolder and listfiles) then return "Config system unavailable." end

		local list = (isfolder(MacLib.Folder) and isfolder(MacLib.Folder .. "/settings")) and listfiles(MacLib.Folder .. "/settings") or {}

		local out = {}
		for i = 1, #list do
			local file = list[i]
			if file:sub(-5) == ".json" then
				local pos = file:find(".json", 1, true)
				local start = pos

				local char = file:sub(pos, pos)
				while char ~= "/" and char ~= "\\" and char ~= "" do
					pos = pos - 1
					char = file:sub(pos, pos)
				end

				if char == "/" or char == "\\" then
					local name = file:sub(pos + 1, start - 1)
					if name ~= "options" then
						table.insert(out, name)
					end
				end
			end
		end

		return out
	end

	macLib.Enabled = true
	windowState = true

	return WindowFunctions
end

function MacLib:Demo()
	local Window = MacLib:Window({
		Title = "Maclib Demo",
		Subtitle = "This is a subtitle.",
		Size = UDim2.fromOffset(868, 650),
		DragStyle = 1,
		DisabledWindowControls = {},
		ShowUserInfo = true,
		Keybind = Enum.KeyCode.RightControl,
		AcrylicBlur = true,
	})

	local globalSettings = {
		UIBlurToggle = Window:GlobalSetting({
			Name = "UI Blur",
			Default = Window:GetAcrylicBlurState(),
			Callback = function(bool)
				Window:SetAcrylicBlurState(bool)
				Window:Notify({
					Title = Window.Settings.Title,
					Description = (bool and "Enabled" or "Disabled") .. " UI Blur",
					Lifetime = 5
				})
			end,
		}),
		NotificationToggler = Window:GlobalSetting({
			Name = "Notifications",
			Default = Window:GetNotificationsState(),
			Callback = function(bool)
				Window:SetNotificationsState(bool)
				Window:Notify({
					Title = Window.Settings.Title,
					Description = (bool and "Enabled" or "Disabled") .. " Notifications",
					Lifetime = 5
				})
			end,
		}),
		ShowUserInfo = Window:GlobalSetting({
			Name = "Show User Info",
			Default = Window:GetUserInfoState(),
			Callback = function(bool)
				Window:SetUserInfoState(bool)
				Window:Notify({
					Title = Window.Settings.Title,
					Description = (bool and "Showing" or "Redacted") .. " User Info",
					Lifetime = 5
				})
			end,
		})
	}

	local tabGroups = {
		TabGroup1 = Window:TabGroup()
	}

	local tabs = {
		Main = tabGroups.TabGroup1:Tab({ Name = "Demo", Image = "rbxassetid://18821914323" }),
		Settings = tabGroups.TabGroup1:Tab({ Name = "Settings", Image = "rbxassetid://10734950309" })
	}

	local sections = {
		MainSection1 = tabs.Main:Section({ Side = "Left" }),
	}

	sections.MainSection1:Header({
		Name = "Header #1"
	})

	sections.MainSection1:Button({
		Name = "Button",
		Callback = function()
			Window:Dialog({
				Title = Window.Settings.Title,
				Description = "Lorem ipsum odor amet, consectetuer adipiscing elit. Eros vestibulum aliquet mattis, ex platea nunc.",
				Buttons = {
					{
						Name = "Confirm",
						Callback = function()
							print("Confirmed!")
						end,
					},
					{
						Name = "Cancel"
					}
				}
			})
		end,
	})

	sections.MainSection1:Input({
		Name = "Input",
		Placeholder = "Input",
		AcceptedCharacters = "All",
		Callback = function(input)
			Window:Notify({
				Title = Window.Settings.Title,
				Description = "Successfully set input to " .. input
			})
		end,
		onChanged = function(input)
			print("Input is now " .. input)
		end,
	}, "Input")

	sections.MainSection1:Slider({
		Name = "Slider",
		Default = 50,
		Minimum = 0,
		Maximum = 100,
		DisplayMethod = "Percent",
		Precision = 0,
		Callback = function(Value)
			print("Changed to ".. Value)
		end
	}, "Slider")

	sections.MainSection1:Toggle({
		Name = "Toggle",
		Default = false,
		Callback = function(value)
			Window:Notify({
				Title = Window.Settings.Title,
				Description = (value and "Enabled " or "Disabled ") .. "Toggle"
			})
		end,
	}, "Toggle")

	sections.MainSection1:Keybind({
		Name = "Keybind",
		Blacklist = false,
		Callback = function(binded)
			Window:Notify({
				Title = "Demo Window",
				Description = "Pressed keybind - "..tostring(binded.Name),
				Lifetime = 3
			})
		end,
		onBinded = function(bind)
			Window:Notify({
				Title = "Demo Window",
				Description = "Successfully Binded Keybind to - "..tostring(bind.Name),
				Lifetime = 3
			})
		end,
	}, "Keybind")

	sections.MainSection1:Colorpicker({
		Name = "Colorpicker",
		Default = Color3.fromRGB(0, 255, 255),
		Callback = function(color)
			print("Color: ", color)
		end,
	}, "Colorpicker")

	local alphaColorPicker = sections.MainSection1:Colorpicker({
		Name = "Transparency Colorpicker",
		Default = Color3.fromRGB(255,0,0),
		Alpha = 0,
		Callback = function(color, alpha)
			print("Color: ", color, " Alpha: ", alpha)
		end,
	}, "TransparencyColorpicker")

	local rainbowActive
	local rainbowConnection
	local hue = 0

	sections.MainSection1:Toggle({
		Name = "Rainbow",
		Default = false,
		Callback = function(value)
			rainbowActive = value

			if rainbowActive then
				rainbowConnection = game:GetService("RunService").RenderStepped:Connect(function(deltaTime)
					hue = (hue + deltaTime * 0.1) % 1
					alphaColorPicker:SetColor(Color3.fromHSV(hue, 1, 1))
				end)
			elseif rainbowConnection then
				rainbowConnection:Disconnect()
				rainbowConnection = nil
			end
		end,
	}, "RainbowToggle")

	local optionTable = {
		"Apple",
		"Banana",
		"Orange",
		"Grapes",
		"Pineapple",
		"Mango",
		"Strawberry",
		"Blueberry",
		"Watermelon",
		"Peach"
	}

	local Dropdown = sections.MainSection1:Dropdown({
		Name = "Dropdown",
		Multi = false,
		Required = true,
		Options = optionTable,
		Default = 1,
		Callback = function(Value)
			print("Dropdown changed: ".. Value)
		end,
	}, "Dropdown")

	local MultiDropdown = sections.MainSection1:Dropdown({
		Name = "Multi Dropdown",
		Search = true,
		Multi = true,
		Required = false,
		Options = optionTable,
		Default = {"Apple", "Orange"},
		Callback = function(Value)
			local Values = {}
			for Value, State in next, Value do
				table.insert(Values, Value)
			end
			print("Mutlidropdown changed:", table.concat(Values, ", "))
		end,
	}, "MultiDropdown")

	sections.MainSection1:Button({
		Name = "Update Selection",
		Callback = function()
			Dropdown:UpdateSelection("Grapes")
			MultiDropdown:UpdateSelection({"Banana", "Pineapple"})
		end,
	})

	sections.MainSection1:Divider()

	sections.MainSection1:Header({
		Text = "Header #2"
	})

	sections.MainSection1:Paragraph({
		Header = "Paragraph",
		Body = "Paragraph body. Lorem ipsum odor amet, consectetuer adipiscing elit. Morbi tempus netus aliquet per velit est gravida."
	})

	sections.MainSection1:Label({
		Text = "Label. Lorem ipsum odor amet, consectetuer adipiscing elit."
	})

	sections.MainSection1:SubLabel({
		Text = "Sub-Label. Lorem ipsum odor amet, consectetuer adipiscing elit."
	})

	MacLib:SetFolder("Maclib")
	tabs.Settings:InsertConfigSection("Left")

	Window.onUnloaded(function()
		print("Unloaded!")
	end)

	tabs.Main:Select()
	MacLib:LoadAutoLoadConfig()
end

return MacLib
end

local okMac, loaded = pcall(loadEmbeddedMacLib)
if not okMac or type(loaded) ~= "table" or type(loaded.Window) ~= "function" then
	warn("[Loli internal] меню не собралось: " .. tostring(loaded))
	boot("меню не собралось: " .. tostring(loaded))
	failGui("Меню не собралось.\n" .. tostring(loaded))
	return
end
MacLib = loaded
boot("библиотека на месте")
loadConfig()
if look.background ~= "" then
	table.insert(BG_PATHS, 1, look.background)
end

local bgImage, bgFrom, bgStatus = cacheAsset(BG_PATHS, "menu-bg")
local iconImage, iconFrom, iconStatus = cacheAsset(ICON_PATHS, "orb.png")
if not iconImage and bit32 and typeof(writefile) == "function" and typeof(getcustomasset) == "function" then
	local ICON_B64 = "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAAmUlEQVR42u3ayw2AMAwE0ZREJfRfAl1ABSiBfOzdjCXu825gUwpjNNdx3i2PZHQ6TG94GGR0+FLI7PhpiFXhUyBR8UMQ0fHdCGlAlvhfiGzxnxHSgKzxzQhpQPb4KgJAJEAl/hUBAAAAAAAASAN4FwKwyTeB/yclWwl2Q4bbuX2Xu/LrdYsDh8WJyebIZ3FmtTl02/xqwHTOA1jUS6vBCmrwAAAAAElFTkSuQmCC"
	local function decodeB64(data)
		local chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
		local map = {}
		for i = 1, #chars do
			map[string.sub(chars, i, i)] = i - 1
		end
		data = string.gsub(data, "[^%w%+%/%=]", "")
		local out = {}
		local n = 0
		for i = 1, #data, 4 do
			local a = map[string.sub(data, i, i)] or 0
			local b = map[string.sub(data, i + 1, i + 1)] or 0
			local c = map[string.sub(data, i + 2, i + 2)]
			local d = map[string.sub(data, i + 3, i + 3)]
			n = n + 1
			out[n] = string.char(bit32.bor(bit32.lshift(a, 2), bit32.rshift(b, 4)))
			if c then
				n = n + 1
				out[n] = string.char(bit32.band(bit32.bor(bit32.lshift(b, 4), bit32.rshift(c, 2)), 255))
			end
			if d then
				n = n + 1
				out[n] = string.char(bit32.band(bit32.bor(bit32.lshift(c, 6), d), 255))
			end
		end
		return table.concat(out)
	end
	local bytes = decodeB64(ICON_B64)
	if type(bytes) == "string" and #bytes > 32 then
		if typeof(makefolder) == "function" then
			pcall(makefolder, "ASCC")
		end
		for _, rel in ipairs({ "orb.png", "ASCC/orb.png" }) do
			if pcall(writefile, rel, bytes) then
				local ok, id = pcall(getcustomasset, rel)
				if ok and goodAsset(id) then
					iconImage = id
					iconFrom = "builtin"
					iconStatus = "ok"
					break
				end
			end
		end
	end
end

local camera = workspace.CurrentCamera
local viewport = camera and camera.ViewportSize or Vector2.new(390, 800)
if viewport.X < 80 or viewport.Y < 80 then
	viewport = Vector2.new(390, 800)
end
local winW, winH = 480, 400
if UIS.TouchEnabled or viewport.X < 1100 then
	local maxW = math.max(280, viewport.X - 10)
	winW = math.clamp(math.floor(viewport.X * 0.92), math.min(360, maxW), math.min(700, maxW))
	local maxH = math.max(320, math.floor(viewport.Y * 0.78))
	winH = math.clamp(math.floor(viewport.Y * 0.62), math.min(420, maxH), math.min(640, maxH))
else
	winW, winH = 760, 520
end

local windowOk, windowErr = pcall(function()
	boot("собираю окно")
	Window = MacLib:Window({
		Title = "Loli internal",
		Subtitle = "v" .. VERSION .. "  ·  liquid glass",
		Size = UDim2.fromOffset(winW, winH),
		DragStyle = 2,
		DisabledWindowControls = { "Exit" },
		ShowUserInfo = false,
		Keybind = Enum.KeyCode.LeftControl,
		AcrylicBlur = true,
	})
end)
if not windowOk or not Window then
	warn("[Loli internal] окно не открылось: " .. tostring(windowErr))
	boot("окно не открылось: " .. tostring(windowErr))
	failGui("Окно не открылось.\n" .. tostring(windowErr))
	return
end
boot("меню открыто")
task.wait()

pcall(function()
	Window:SetAcrylicBlurState(true)
end)
pcall(function()
	Window:SetUserInfoState(false)
end)
pcall(function()
	Window:SetScale(1)
end)
pcall(function()
	Window:SetSize(UDim2.fromOffset(winW, winH))
end)

local function findMacGui()
	local roots = { CoreGui, PlayerGui }
	if typeof(gethui) == "function" then
		local ok, hidden = pcall(gethui)
		if ok and hidden then
			table.insert(roots, hidden)
		end
	end
	for _, root in ipairs(roots) do
		local ok, list = pcall(function()
			return root:GetDescendants()
		end)
		if ok and list then
			for _, inst in ipairs(list) do
				if inst:IsA("TextLabel") and inst.Text == "Loli internal" then
					local base = inst:FindFirstAncestor("Base") or inst:FindFirstAncestorWhichIsA("Frame")
					return inst:FindFirstAncestorWhichIsA("ScreenGui"), base
				end
			end
		end
	end
	return nil, nil
end

local function glassify(root)
	if not root then
		return
	end
	local ok, list = pcall(function()
		return root:GetDescendants()
	end)
	if not ok or not list then
		return
	end
	for _, inst in ipairs(list) do
		if string.sub(inst.Name, 1, 4) == "ASCC" then
			continue
		end
		if inst:IsA("UIStroke") then
			inst.Color = Color3.fromRGB(255, 255, 255)
			inst.Transparency = 0.55
			inst.Thickness = 1
		elseif inst:IsA("Frame") then
			local sum = inst.BackgroundColor3.R + inst.BackgroundColor3.G + inst.BackgroundColor3.B
			if inst.BackgroundTransparency < 0.25 and sum < 1.35 then
				inst.BackgroundColor3 = Color3.fromRGB(22, 24, 32)
				inst.BackgroundTransparency = 0.5
			end
		elseif inst:IsA("TextLabel") or inst:IsA("TextButton") then
			local sum = inst.TextColor3.R + inst.TextColor3.G + inst.TextColor3.B
			if inst.TextColor3.R > 0.75 and inst.TextColor3.B > 0.45 and inst.TextColor3.G < 0.85 and sum < 2.4 then
				inst.TextColor3 = Color3.fromRGB(245, 247, 252)
			end
		end
	end
end

local THEMES = {
	glass = {
		color = Color3.fromRGB(14, 16, 24),
		trans = 0.42,
		stroke = Color3.fromRGB(255, 255, 255),
		strokeT = 0.2,
		tint = Color3.fromRGB(255, 255, 255),
	},
	night = {
		color = Color3.fromRGB(8, 10, 22),
		trans = 0.28,
		stroke = Color3.fromRGB(150, 186, 255),
		strokeT = 0.05,
		tint = Color3.fromRGB(168, 196, 255),
	},
	sakura = {
		color = Color3.fromRGB(62, 16, 36),
		trans = 0.3,
		stroke = Color3.fromRGB(255, 150, 186),
		strokeT = 0.02,
		tint = Color3.fromRGB(255, 170, 198),
	},
	snow = {
		color = Color3.fromRGB(18, 40, 58),
		trans = 0.26,
		stroke = Color3.fromRGB(230, 246, 255),
		strokeT = 0.02,
		tint = Color3.fromRGB(198, 230, 255),
	},
}

local macGui, macBase
local menuOpen = true
local animGen = 0
local flakes = {}
local bulbs = {}
local garlandWire
local snowLayer
local phonGui

local function ensureBg()
	if not macBase then
		return nil
	end
	local bg = macBase:FindFirstChild("ASCCGlassBG")
	if bg then
		return bg
	end
	bg = Instance.new("ImageLabel")
	bg.Name = "ASCCGlassBG"
	bg.BackgroundTransparency = 1
	bg.Size = UDim2.fromScale(1, 1)
	bg.ImageTransparency = 0.12
	bg.ScaleType = Enum.ScaleType.Crop
	bg.ZIndex = 0
	bg.Active = false
	bg.Parent = macBase
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = bg
	return bg
end

local function applyTheme(name)
	local theme = THEMES[name] or THEMES.glass
	look.theme = THEMES[name] and name or "glass"
	if not macBase or not macBase.Parent then
		macGui, macBase = findMacGui()
	end
	if not macBase then
		return
	end
	macBase.BackgroundColor3 = theme.color
	macBase.BackgroundTransparency = theme.trans
	macBase:SetAttribute("ASCCTrans", theme.trans)
	local stroke = macBase:FindFirstChild("BaseUIStroke")
	if stroke and stroke:IsA("UIStroke") then
		stroke.Color = theme.stroke
		stroke.Transparency = theme.strokeT
		stroke.Thickness = 1.6
	end
	local bg = macBase:FindFirstChild("ASCCGlassBG")
	if bg and bg:IsA("ImageLabel") then
		bg.ImageColor3 = theme.tint
		bg.ImageTransparency = name == "glass" and 0.12 or 0.28
	end
	local fx = macBase:FindFirstChild("ASCCFX")
	for _, inst in ipairs(macBase:GetDescendants()) do
		if fx and inst:IsDescendantOf(fx) then
			continue
		end
		if inst:IsA("UIStroke") and inst ~= stroke then
			inst.Color = theme.stroke
			if inst.Transparency > 0.85 then
				inst.Transparency = 0.45
			end
		elseif inst:IsA("Frame") and inst ~= macBase then
			local sum = inst.BackgroundColor3.R + inst.BackgroundColor3.G + inst.BackgroundColor3.B
			if inst.BackgroundTransparency < 0.85 and sum < 1.8 and inst.BackgroundTransparency > 0.05 then
				inst.BackgroundColor3 = theme.color
			end
		end
	end
end

local function setBgImage(id)
	local bg = ensureBg()
	if bg and id then
		bg.Image = id
		bg.ImageTransparency = 0.12
		bg.Visible = true
	end
end

local function noteAsset(kind, status, from)
	local lower = string.lower(tostring(from or ""))
	local webp = string.sub(lower, -5) == ".webp"
	if kind == "bg" then
		if status == "ok" and webp then
			return "Фон прочитан, но webp часто не рисуется. Положи png или jpg в Workspace или в папку phons."
		end
		if status == "ok" then
			return "Фон подхватился."
		end
		if status == "asset" then
			return "Файл фона прочитан, но картинка не собралась. Нужен png или jpg."
		end
		return "Фон не прочитался. Положи 04.webp, 04.png или 04.jpg в папку Workspace внутри Delta."
	end
	if status == "ok" then
		return "Иконка чита подхватилась."
	end
	return "Иконка не прочиталась из Internals. На кнопке останется AS. Можно положить WarningRed.png в Workspace."
end

local function playMenu(on)
	animGen = animGen + 1
	local gen = animGen
	local base = macBase
	if not base then
		return
	end
	local scaler = base:FindFirstChild("BaseUIScale")
	local target = tonumber(base:GetAttribute("ASCCTrans")) or 0.55
	local info = TweenInfo.new(on and 0.28 or 0.22, Enum.EasingStyle.Quint, on and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	if on then
		base.Visible = true
		if scaler then
			scaler.Scale = 0.94
			TweenService:Create(scaler, info, { Scale = 1 }):Play()
		end
		base.BackgroundTransparency = 1
		TweenService:Create(base, info, { BackgroundTransparency = target }):Play()
	else
		base.Visible = true
		TweenService:Create(base, info, { BackgroundTransparency = 1 }):Play()
		if scaler then
			TweenService:Create(scaler, info, { Scale = 0.96 }):Play()
		end
		task.delay(0.24, function()
			if gen == animGen and not menuOpen and base.Parent then
				base.Visible = false
			end
		end)
	end
end

local nativeSetState = Window.SetState
Window.SetState = function(self, state)
	menuOpen = state and true or false
	pcall(nativeSetState, self, state)
	playMenu(menuOpen)
end

local function setMenu(on)
	pcall(function()
		Window:SetState(on)
	end)
end

local GARLAND = {
	Color3.fromRGB(255, 74, 98),
	Color3.fromRGB(255, 206, 84),
	Color3.fromRGB(86, 214, 150),
	Color3.fromRGB(96, 168, 255),
	Color3.fromRGB(206, 126, 255),
}

local function mountDecor()
	if not macBase or macBase:FindFirstChild("ASCCFX") then
		return
	end
	macBase.ClipsDescendants = true
	local fx = Instance.new("Frame")
	fx.Name = "ASCCFX"
	fx.BackgroundTransparency = 1
	fx.Size = UDim2.fromScale(1, 1)
	fx.ZIndex = 0
	fx.Active = false
	fx.Parent = macBase
	snowLayer = Instance.new("Frame")
	snowLayer.Name = "ASCCSnow"
	snowLayer.BackgroundTransparency = 1
	snowLayer.Size = UDim2.fromScale(1, 1)
	snowLayer.ZIndex = 1
	snowLayer.Active = false
	snowLayer.Parent = fx
	for i = 1, 18 do
		local flake = Instance.new("Frame")
		flake.Name = "Flake"
		flake.AnchorPoint = Vector2.new(0.5, 0.5)
		flake.Size = UDim2.fromOffset(3 + (i % 4), 3 + (i % 3))
		flake.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		flake.BackgroundTransparency = 0.12
		flake.BorderSizePixel = 0
		flake.ZIndex = 1
		flake.Active = false
		flake.Parent = snowLayer
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = flake
		flakes[i] = {
			gui = flake,
			x = math.random(),
			y = math.random(),
			speed = 0.05 + (i % 5) * 0.018,
			drift = ((i % 2 == 0) and 0.015 or -0.012),
		}
		flake.Position = UDim2.fromScale(flakes[i].x, flakes[i].y)
	end
	local wire = Instance.new("Frame")
	wire.Name = "ASCCGarland"
	wire.BackgroundTransparency = 1
	wire.Size = UDim2.new(1, -20, 1, -20)
	wire.Position = UDim2.fromOffset(10, 10)
	wire.ZIndex = 30
	wire.Active = false
	wire.Parent = fx
	garlandWire = wire
	local function cord(size, pos)
		local line = Instance.new("Frame")
		line.Name = "Cord"
		line.BackgroundColor3 = Color3.fromRGB(42, 28, 24)
		line.BorderSizePixel = 0
		line.ZIndex = 30
		line.Active = false
		line.Size = size
		line.Position = pos
		line.Parent = wire
		local shade = Instance.new("Frame")
		shade.BackgroundColor3 = Color3.fromRGB(90, 62, 48)
		shade.BorderSizePixel = 0
		shade.ZIndex = 30
		shade.Active = false
		shade.Size = UDim2.new(1, 0, 0, 1)
		shade.Parent = line
	end
	cord(UDim2.new(1, 0, 0, 2), UDim2.fromOffset(0, 0))
	cord(UDim2.new(1, 0, 0, 2), UDim2.new(0, 0, 1, -2))
	cord(UDim2.new(0, 2, 1, 0), UDim2.fromOffset(0, 0))
	cord(UDim2.new(0, 2, 1, 0), UDim2.new(1, -2, 0, 0))
	local bulbCount = 28
	for i = 1, bulbCount do
		local bulb = Instance.new("Frame")
		bulb.Name = "Bulb"
		bulb.Size = UDim2.fromOffset(9, 12)
		bulb.AnchorPoint = Vector2.new(0.5, 0.5)
		bulb.BackgroundColor3 = GARLAND[((i - 1) % #GARLAND) + 1]
		bulb.BorderSizePixel = 0
		bulb.ZIndex = 32
		bulb.Active = false
		bulb.Parent = wire
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = bulb
		local glow = Instance.new("Frame")
		glow.Name = "Glow"
		glow.AnchorPoint = Vector2.new(0.5, 0.5)
		glow.Position = UDim2.fromScale(0.5, 0.45)
		glow.Size = UDim2.fromOffset(18, 18)
		glow.BackgroundColor3 = bulb.BackgroundColor3
		glow.BackgroundTransparency = 0.62
		glow.BorderSizePixel = 0
		glow.ZIndex = 31
		glow.Active = false
		glow.Parent = bulb
		local glowCorner = Instance.new("UICorner")
		glowCorner.CornerRadius = UDim.new(1, 0)
		glowCorner.Parent = glow
		local cap = Instance.new("Frame")
		cap.Name = "Cap"
		cap.AnchorPoint = Vector2.new(0.5, 0)
		cap.Position = UDim2.new(0.5, 0, 0, -3)
		cap.Size = UDim2.fromOffset(5, 3)
		cap.BackgroundColor3 = Color3.fromRGB(70, 58, 48)
		cap.BorderSizePixel = 0
		cap.ZIndex = 33
		cap.Active = false
		cap.Parent = bulb
		bulbs[i] = bulb
	end
	local function layoutGarland()
		local w = wire.AbsoluteSize.X
		local h = wire.AbsoluteSize.Y
		if w < 40 or h < 40 then
			return
		end
		local perimeter = (w + h) * 2
		local step = perimeter / bulbCount
		for i = 1, bulbCount do
			local d = ((i - 1) * step + step * 0.5) % perimeter
			local x, y
			if d <= w then
				x, y = d, 0
			elseif d <= w + h then
				x, y = w, d - w
			elseif d <= w + h + w then
				x, y = w - (d - w - h), h
			else
				x, y = 0, h - (d - w - h - w)
			end
			bulbs[i].Position = UDim2.fromOffset(x, y)
		end
	end
	wire:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutGarland)
	task.defer(layoutGarland)
end

local function refreshFx()
	if snowLayer then
		snowLayer.Visible = look.snow and menuOpen
	end
	if garlandWire then
		garlandWire.Visible = look.garland and menuOpen
	end
	for _, bulb in ipairs(bulbs) do
		bulb.Visible = look.garland and menuOpen
	end
end

local phonBusy = false
local function isImageName(name)
	local n = string.lower(name or "")
	return string.sub(n, -4) == ".png"
		or string.sub(n, -4) == ".jpg"
		or string.sub(n, -5) == ".jpeg"
		or string.sub(n, -5) == ".webp"
end

local function collectWallpapers()
	local list = {}
	local seen = {}
	local function push(path)
		if type(path) ~= "string" or path == "" or not isImageName(path) then
			return
		end
		if not tryRead(path) then
			return
		end
		local tail = string.lower(string.match(path, "([^/\\]+)$") or path)
		if seen[tail] then
			return
		end
		seen[tail] = true
		table.insert(list, path)
	end
	for _, path in ipairs({ "04.png", "04.jpg", "04.jpeg", "04.webp" }) do
		push(path)
	end
	if look.background ~= "" then
		push(look.background)
	end
	for _, dir in ipairs({
		"phons",
		"Phons",
	}) do
		for _, entry in ipairs(listDir(dir)) do
			if type(entry) == "string" then
				push(entry)
				local tail = string.match(entry, "([^/\\]+)$")
				if tail and not string.find(entry, "/", 1, true) and not string.find(entry, "\\", 1, true) then
					push(dir .. "/" .. tail)
				end
			end
		end
	end
	return list
end

local function closePhons()
	if phonGui then
		phonGui:Destroy()
		phonGui = nil
	end
	if macGui then
		macGui.Enabled = true
	end
end

local function useWallpaper(path)
	local tail = string.match(path, "([^/\\]+)$") or "bg"
	local id, from, status = cacheAsset({ path }, "pick-" .. tail)
	if not id then
		notify(noteAsset("bg", status, from or path))
		return
	end
	setBgImage(id)
	look.background = from or path
	if not saveConfig() then
		notify("Фон встал, но config.json не записался.")
	end
	notify(noteAsset("bg", "ok", look.background))
	closePhons()
end

local function openPhons()
	if phonBusy then
		return
	end
	phonBusy = true
	closePhons()
	if not macGui then
		macGui = findMacGui()
	end
	if macGui then
		macGui.Enabled = false
	end
	local files = collectWallpapers()
	local host = PlayerGui
	if typeof(gethui) == "function" then
		local okHost, hidden = pcall(gethui)
		if okHost and typeof(hidden) == "Instance" then
			host = hidden
		end
	elseif CoreGui then
		host = CoreGui
	end
	phonGui = Instance.new("ScreenGui")
	phonGui.Name = "ASCCPhons"
	phonGui.ResetOnSpawn = false
	phonGui.IgnoreGuiInset = true
	phonGui.DisplayOrder = 100000
	phonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local parented = pcall(function()
		phonGui.Parent = host
	end)
	if not parented then
		phonGui.Parent = PlayerGui
	end
	local dim = Instance.new("TextButton")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
	dim.BackgroundTransparency = 0.35
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.Parent = phonGui
	dim.MouseButton1Click:Connect(closePhons)
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or viewport
	local cardW = math.clamp(math.floor(vp.X - 28), 260, 420)
	local cardH = math.clamp(math.floor(vp.Y * 0.62), 280, 520)
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(cardW, cardH)
	card.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
	card.BackgroundTransparency = 0.08
	card.Parent = phonGui
	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 18)
	cardCorner.Parent = card
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(14, 10)
	title.Size = UDim2.new(1, -28, 0, 22)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Text = "Фоны из папки phons"
	title.Parent = card
	local scroll = Instance.new("ScrollingFrame")
	scroll.Position = UDim2.fromOffset(12, 40)
	scroll.Size = UDim2.new(1, -24, 1, -52)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = card
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(84, 84)
	grid.CellPadding = UDim2.fromOffset(8, 8)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll
	if #files == 0 then
		local empty = Instance.new("TextLabel")
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, 0, 0, 80)
		empty.Font = Enum.Font.Gotham
		empty.TextSize = 13
		empty.TextWrapped = true
		empty.TextColor3 = Color3.fromRGB(220, 224, 232)
		empty.Text = "В папке phons пусто. Положи туда png или jpg."
		empty.Parent = scroll
	end
	task.spawn(function()
		local buildOk, buildErr = pcall(function()
			for index, path in ipairs(files) do
				if not phonGui or index > 40 then
					break
				end
				local tail = string.match(path, "([^/\\]+)$") or path
				local id = cacheAsset({ path }, "tile-" .. tostring(index) .. "-" .. tail)
				local tile = Instance.new("ImageButton")
				tile.Name = "Tile"
				tile.LayoutOrder = index
				tile.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
				tile.BackgroundTransparency = 0.88
				tile.Image = id or ""
				tile.ScaleType = Enum.ScaleType.Crop
				tile.AutoButtonColor = false
				tile.Parent = scroll
				local corner = Instance.new("UICorner")
				corner.CornerRadius = UDim.new(0, 12)
				corner.Parent = tile
				local caption = Instance.new("TextLabel")
				caption.BackgroundTransparency = 0.35
				caption.BackgroundColor3 = Color3.fromRGB(10, 12, 18)
				caption.Size = UDim2.new(1, 0, 0, 18)
				caption.Position = UDim2.new(0, 0, 1, -18)
				caption.Font = Enum.Font.Gotham
				caption.TextSize = 10
				caption.TextColor3 = Color3.fromRGB(255, 255, 255)
				caption.Text = string.sub(tail, 1, 14)
				caption.Parent = tile
				tile.MouseButton1Click:Connect(function()
					useWallpaper(path)
				end)
				if index % 3 == 0 then
					task.wait()
				end
			end
		end)
		phonBusy = false
		if not buildOk then
			notify("Плитки фонов: " .. tostring(buildErr))
		end
	end)
end

local function bindWindow()
	macGui, macBase = findMacGui()
	if not macBase then
		return false
	end
	local sidebar = macBase:FindFirstChild("Sidebar")
	local content = macBase:FindFirstChild("Content")
	local width = macBase.AbsoluteSize.X
	if sidebar and content and width > 80 then
		local side = math.clamp(math.floor(width * 0.38), 132, 240)
		sidebar.Size = UDim2.new(0, side, 1, 0)
		content.Size = UDim2.new(0, math.max(140, width - side), 1, 0)
	end
	glassify(macGui)
	applyTheme(look.theme)
	if bgImage then
		setBgImage(bgImage)
	end
	mountDecor()
	refreshFx()
	playMenu(true)
	return true
end

local function pickOrbImage()
	local walls = collectWallpapers()
	local preferred = {}
	for _, path in ipairs(walls) do
		local n = string.lower(path)
		if string.sub(n, -4) == ".png" or string.sub(n, -4) == ".jpg" or string.sub(n, -5) == ".jpeg" then
			table.insert(preferred, path)
		end
	end
	local pool = #preferred > 0 and preferred or walls
	if #pool == 0 then
		return
	end
	local path = pool[math.random(1, #pool)]
	local id, from, status = cacheAsset({ path }, "orb-random")
	if id then
		iconImage, iconFrom, iconStatus = id, from, status
	end
end

if not bindWindow() then
	task.delay(0.4, bindWindow)
end

local orbGui = Instance.new("ScreenGui")
orbGui.Name = "ASCCOrb"
orbGui.ResetOnSpawn = false
orbGui.IgnoreGuiInset = true
orbGui.DisplayOrder = 900
orbGui.Parent = PlayerGui

local orb = Instance.new("ImageButton")
orb.Name = "Orb"
orb.Size = UDim2.fromOffset(48, 48)
orb.Position = UDim2.new(1, -62, 0.42, 0)
orb.BackgroundColor3 = Color3.fromRGB(28, 16, 18)
orb.BackgroundTransparency = iconImage and 1 or 0.25
orb.AutoButtonColor = false
orb.Image = iconImage or ""
orb.ScaleType = Enum.ScaleType.Fit
orb.Parent = orbGui
local orbCorner = Instance.new("UICorner")
orbCorner.CornerRadius = UDim.new(1, 0)
orbCorner.Parent = orb
local orbStroke = Instance.new("UIStroke")
orbStroke.Color = Color3.fromRGB(255, 255, 255)
orbStroke.Transparency = 0.45
orbStroke.Parent = orb
if not iconImage then
	local glyph = Instance.new("TextLabel")
	glyph.Name = "Mark"
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.Font = Enum.Font.GothamBold
	glyph.TextSize = 16
	glyph.TextColor3 = Color3.fromRGB(255, 230, 230)
	glyph.Text = "LI"
	glyph.Parent = orb
end

local orbDrag = false
local orbMoved = false
local orbStart, orbPos
orb.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		orbDrag = true
		orbMoved = false
		orbStart = input.Position
		orbPos = orb.Position
	end
end)
UIS.InputChanged:Connect(function(input)
	if not orbDrag or not orbStart or not orbPos then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local delta = input.Position - orbStart
	if math.abs(delta.X) + math.abs(delta.Y) > 8 then
		orbMoved = true
	end
	orb.Position = UDim2.new(orbPos.X.Scale, orbPos.X.Offset + delta.X, orbPos.Y.Scale, orbPos.Y.Offset + delta.Y)
end)
UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		local shouldSnap = orbDrag and orbMoved
		orbDrag = false
		if shouldSnap then
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or viewport
			local pos = orb.AbsolutePosition
			local size = orb.AbsoluteSize
			local centerX = pos.X + size.X * 0.5
			local margin = 8
			local targetX = centerX < vp.X * 0.5 and margin or math.max(margin, vp.X - size.X - margin)
			local targetY = math.clamp(pos.Y, margin, math.max(margin, vp.Y - size.Y - margin))
			TweenService:Create(orb, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				Position = UDim2.fromOffset(targetX, targetY),
			}):Play()
		end
	end
end)
orb.MouseButton1Click:Connect(function()
	if orbMoved then
		orbMoved = false
		return
	end
	setMenu(not menuOpen)
end)
UIS.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.RightShift then
		setMenu(not menuOpen)
	end
end)

local tabs = Window:TabGroup()
boot("вкладки")
task.wait()
local tabMain = tabs:Tab({ Name = "Фарм", Image = "rbxassetid://10723407389" })
local tabPacks = tabs:Tab({ Name = "Паки", Image = "rbxassetid://10709791437" })
local tabPoints = tabs:Tab({ Name = "Точки", Image = "rbxassetid://10734950309" })
local tabBoss = tabs:Tab({ Name = "Босс", Image = "rbxassetid://10747373176" })
local tabBlock = tabs:Tab({ Name = "Блок", Image = "rbxassetid://10747373426" })
local tabInfo = tabs:Tab({ Name = "Инфо", Image = "rbxassetid://10723415903" })
local tabLook = tabs:Tab({ Name = "Вид", Image = "rbxassetid://10723415903" })

local farmL = tabMain:Section({ Side = "Left" })
local farmR = tabMain:Section({ Side = "Right" })
local packL = tabPacks:Section({ Side = "Left" })
local packR = tabPacks:Section({ Side = "Right" })
local pointL = tabPoints:Section({ Side = "Left" })
local pointR = tabPoints:Section({ Side = "Right" })
local bossL = tabBoss:Section({ Side = "Left" })
local bossR = tabBoss:Section({ Side = "Right" })
local blockL = tabBlock:Section({ Side = "Left" })
local infoL = tabInfo:Section({ Side = "Left" })
local infoR = tabInfo:Section({ Side = "Right" })
local lookL = tabLook:Section({ Side = "Left" })
local lookR = tabLook:Section({ Side = "Right" })

lookL:Header({ Name = "Тема" })
local function pickTheme(name, label)
	lookL:Button({
		Name = label,
		Callback = function()
			applyTheme(name)
			if saveConfig() then
				notify(label)
			else
				notify("Тема встала, но config.json не записался.")
			end
		end,
	})
end
pickTheme("glass", "Стекло")
pickTheme("night", "Ночь")
pickTheme("sakura", "Сакура")
pickTheme("snow", "Снег")
lookL:Toggle({
	Name = "Снежинки",
	Default = look.snow,
	Callback = function(state)
		look.snow = state
		refreshFx()
		saveConfig()
	end,
}, "Snow")
lookL:Toggle({
	Name = "Гирлянда",
	Default = look.garland,
	Callback = function(state)
		look.garland = state
		refreshFx()
		saveConfig()
	end,
}, "Garland")
lookR:Header({ Name = "Фон" })
lookR:Button({
	Name = "Сменить фон",
	Callback = function()
		openPhons()
	end,
})
lookR:Paragraph({
	Header = "Откуда картинки",
	Body = "Плитки берутся из папки phons внутри Workspace и из 04.png, 04.jpg или 04.webp рядом со скриптом. Нажал плитку — фон меню сменился и записался в config.json. png и jpg рисуются надёжнее, чем webp.",
})

local function getHumanoid()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function getHRP()
	local char = LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local savedSpeed
local function applySpeed()
	local hum = getHumanoid()
	if not hum then
		return
	end
	if Config.WalkOn then
		if not savedSpeed then
			savedSpeed = hum.WalkSpeed
		end
		if hum.WalkSpeed ~= Config.WalkSpeed then
			hum.WalkSpeed = Config.WalkSpeed
		end
	elseif savedSpeed then
		hum.WalkSpeed = savedSpeed
		savedSpeed = nil
	end
end

local function releaseBody()
	if Config.Fly then
		return
	end
	local hrp = getHRP()
	local hum = getHumanoid()
	if hrp and hrp.Anchored then
		hrp.Anchored = false
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end
	if hum and hum.PlatformStand then
		hum.PlatformStand = false
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end)
	end
end

local holdCount = 0
local moveLock = false
local moveCF = nil
local function applyMove()
	if not moveLock or not moveCF then
		return
	end
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and not Config.Fly then
		hum.PlatformStand = true
	end
	if root then
		root.Anchored = true
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = moveCF
	end
	if char and char:IsA("Model") then
		pcall(function()
			char:PivotTo(moveCF)
		end)
	end
end
pcall(function()
	RunService:BindToRenderStep("ASCCMove", Enum.RenderPriority.Last.Value, applyMove)
end)
local function endHold()
	holdCount = math.max(0, holdCount - 1)
	if holdCount > 0 then
		return
	end
	moveLock = false
	moveCF = nil
	if Config.Fly then
		local root = getHRP()
		if root then
			root.Anchored = false
		end
		return
	end
	releaseBody()
end
local function lockRoot(cf, duration)
	holdCount = holdCount + 1
	moveLock = true
	moveCF = cf
	local t0 = os.clock()
	while alive and os.clock() - t0 < duration do
		moveCF = cf
		RunService.Heartbeat:Wait()
	end
	endHold()
end

local function partOf(inst)
	if typeof(inst) ~= "Instance" then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst
	end
	if inst:IsA("Model") or inst:IsA("Tool") or inst:IsA("Folder") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function goToCFrame(cf, holdFor)
	local method = Config.TpMethod or "glide"
	local hrp = getHRP()
	local char = LocalPlayer.Character
	if method == "instant" then
		moveLock = false
		moveCF = nil
		if char and char:IsA("Model") then
			pcall(function()
				char:PivotTo(cf)
			end)
		end
		if hrp then
			hrp.Anchored = false
			hrp.AssemblyLinearVelocity = Vector3.zero
			hrp.AssemblyAngularVelocity = Vector3.zero
			hrp.CFrame = cf
		end
		return true
	end
	if method == "hold" then
		lockRoot(cf, holdFor or 0.55)
		return true
	end
	if not hrp then
		return false
	end
	holdCount = holdCount + 1
	moveLock = true
	local cursor = hrp.Position
	local goal = cf.Position
	for _ = 1, 72 do
		if not alive then
			break
		end
		local delta = goal - cursor
		if delta.Magnitude <= 2.5 then
			moveCF = cf
			break
		end
		local step = math.min(36, math.max(8, delta.Magnitude * 0.42))
		cursor = cursor + delta.Unit * step
		moveCF = CFrame.new(cursor, goal)
		RunService.Heartbeat:Wait()
	end
	moveCF = cf
	RunService.Heartbeat:Wait()
	endHold()
	return true
end

local function findNamed(query)
	local q = string.lower(string.match(tostring(query or ""), "^%s*(.-)%s*$") or "")
	if #q < 2 then
		return nil, "короткое имя"
	end
	local exactPart, exactWhere
	local partialPart, partialWhere
	local seen = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		seen = seen + 1
		if seen > 20000 then
			break
		end
		if inst:IsA("Model") or inst:IsA("BasePart") then
			local character = inst:IsA("Model") and inst or inst:FindFirstAncestorOfClass("Model")
			if character and Players:GetPlayerFromCharacter(character) then
				continue
			end
			local name = string.lower(inst.Name)
			local part = partOf(inst)
			if part then
				if name == q then
					exactPart = part
					exactWhere = inst:GetFullName()
					break
				elseif not partialPart and string.find(name, q, 1, true) then
					partialPart = part
					partialWhere = inst:GetFullName()
				end
			end
		end
	end
	if exactPart then
		return exactPart, exactWhere
	end
	return partialPart, partialWhere
end

farmL:Header({ Name = "Йены" })
farmL:Toggle({
	Name = "Автосбор йен",
	Default = false,
	Callback = function(state)
		Config.AutoMoney = state
		notify(state and "Йены включены" or "Йены выключены")
	end,
}, "AutoMoney")
farmL:Button({
	Name = "Собрать йены сейчас",
	Callback = function()
		local folder = ReplicatedStorage:FindFirstChild("Remotes")
		local cash = folder and folder:FindFirstChild("CollectAllCardCash")
		if cash then
			pcall(function()
				cash:FireServer()
			end)
			notify("CollectAllCardCash")
		else
			notify("Нет CollectAllCardCash")
		end
	end,
})
farmL:Paragraph({
	Header = "Свой плот",
	Body = "Промпты Collect жмутся только на твоём плоте. Чужие магазины не трогаю. Паки — отдельная вкладка.",
})
farmL:Toggle({
	Name = "Auto PackReroll",
	Default = false,
	Callback = function(state)
		Config.AutoReroll = state
		notify(state and "Реролл без паузы, только свой плот" or "Реролл выключен")
	end,
}, "AutoReroll")

farmR:Header({ Name = "Жетоны" })
farmR:Toggle({
	Name = "Автосбор жетонов",
	Default = false,
	Callback = function(state)
		Config.AutoTokens = state
		if state and not Config.HomeCF then
			local hrp = getHRP()
			if hrp then
				Config.HomeCF = hrp.CFrame
			end
		end
		notify(state and "Жетоны: шаг за шагом, потом удержание внутри" or "Жетоны выключены")
	end,
}, "AutoTokens")
farmR:Toggle({
	Name = "Только SS",
	Default = false,
	Callback = function(state)
		Config.SSOnly = state
	end,
}, "SSOnly")
farmR:Toggle({
	Name = "Возврат на точку",
	Default = true,
	Callback = function(state)
		Config.ReturnHome = state
	end,
}, "ReturnHome")
farmR:Slider({
	Name = "Пауза между жетонами",
	Default = 1,
	Minimum = 1,
	Maximum = 5,
	DisplayMethod = "Tenths",
	Callback = function(value)
		Config.TokenInterval = math.max(1, tonumber(value) or 1)
	end,
}, "TokenInterval")
local TRACK_OPTIONS = { "GradeToken", "Только SS", "Обби", "Админ" }
local function trackIndex()
	for i, name in ipairs(TRACK_OPTIONS) do
		if name == Config.Track then
			return i
		end
	end
	Config.Track = "GradeToken"
	return 1
end
farmR:Dropdown({
	Name = "Что ловить",
	Options = TRACK_OPTIONS,
	Default = trackIndex(),
	Required = true,
	Callback = function(value)
		if type(value) == "string" and value ~= "" then
			Config.Track = value
			saveConfig()
			notify("Ловлю: " .. value)
		end
	end,
}, "Track")
farmR:Button({
	Name = "Запомнить, где стою",
	Callback = function()
		local hrp = getHRP()
		if not hrp then
			notify("Нет персонажа")
			return
		end
		Config.HomeCF = hrp.CFrame
		notify("Точка возврата сохранена")
	end,
})
farmR:Paragraph({
	Header = "Как идёт к жетону",
	Body = "Один проход без отпускания: сначала рядом, потом внутрь, позиция держится каждый кадр. Между целями пауза не меньше секунды. Список «Что ловить» выбирает GradeToken, SS, обби или админ-жетоны.",
})

infoR:Header({ Name = "Персонаж" })
infoR:Toggle({
	Name = "Скорость",
	Default = false,
	Callback = function(state)
		Config.WalkOn = state
		applySpeed()
		notify(state and ("Скорость " .. tostring(Config.WalkSpeed)) or "Скорость сброшена")
	end,
}, "WalkOn")
infoR:Slider({
	Name = "WalkSpeed",
	Default = 28,
	Minimum = 16,
	Maximum = 120,
	DisplayMethod = "Tenths",
	Callback = function(value)
		Config.WalkSpeed = math.floor(tonumber(value) or 28)
		applySpeed()
	end,
}, "WalkSpeed")
infoR:Toggle({
	Name = "Анти-AFK",
	Default = true,
	Callback = function(state)
		Config.AntiAFK = state
	end,
}, "AntiAFK")

local flyVelocity
local flyGyro
local function clearFlyMovers()
	if flyVelocity then
		flyVelocity:Destroy()
		flyVelocity = nil
	end
	if flyGyro then
		flyGyro:Destroy()
		flyGyro = nil
	end
end
local function setFly(on)
	Config.Fly = on
	clearFlyMovers()
	local hum = getHumanoid()
	local hrp = getHRP()
	if not on then
		if hum then
			hum.PlatformStand = false
			pcall(function()
				hum:ChangeState(Enum.HumanoidStateType.Running)
			end)
		end
		if hrp then
			hrp.Anchored = false
		end
		notify("Полёт выключен")
		return
	end
	if not hum or not hrp then
		notify("Нет персонажа")
		return
	end
	hum.PlatformStand = true
	flyVelocity = Instance.new("BodyVelocity")
	flyVelocity.Name = "ASCCFly"
	flyVelocity.MaxForce = Vector3.new(1e6, 1e6, 1e6)
	flyVelocity.Velocity = Vector3.zero
	flyVelocity.Parent = hrp
	flyGyro = Instance.new("BodyGyro")
	flyGyro.Name = "ASCCFlyGyro"
	flyGyro.MaxTorque = Vector3.new(1e6, 1e6, 1e6)
	flyGyro.P = 20000
	flyGyro.CFrame = hrp.CFrame
	flyGyro.Parent = hrp
	notify("Полёт. Стик двигает, прыжок — вверх.")
end
local function flyTick()
	if not Config.Fly or holdCount > 0 or moveLock then
		return
	end
	local hum = getHumanoid()
	local hrp = getHRP()
	local cam = workspace.CurrentCamera
	if not hum or not hrp or not cam or not flyVelocity then
		return
	end
	hum.PlatformStand = true
	local speed = tonumber(Config.FlySpeed) or 70
	local wish = hum.MoveDirection * speed
	if hum.Jump then
		wish = wish + Vector3.new(0, speed, 0)
	end
	flyVelocity.Velocity = wish
	flyGyro.CFrame = cam.CFrame
end
local function setGod(on)
	Config.God = on
	local hum = getHumanoid()
	if hum then
		pcall(function()
			hum.BreakJointsOnDeath = not on
		end)
		for _, state in ipairs({
			Enum.HumanoidStateType.Dead,
			Enum.HumanoidStateType.Ragdoll,
			Enum.HumanoidStateType.FallingDown,
		}) do
			pcall(function()
				hum:SetStateEnabled(state, not on)
			end)
		end
		if on then
			pcall(function()
				hum.MaxHealth = 1e9
				hum.Health = hum.MaxHealth
			end)
		end
	end
	notify(on and "Бессмертие включено. Серверный урон оно может не остановить." or "Бессмертие выключено")
end
infoR:Toggle({
	Name = "Полёт",
	Default = false,
	Callback = function(state)
		setFly(state)
	end,
}, "Fly")
infoR:Slider({
	Name = "Скорость полёта",
	Default = 70,
	Minimum = 20,
	Maximum = 220,
	DisplayMethod = "Tenths",
	Callback = function(value)
		Config.FlySpeed = math.floor(tonumber(value) or 70)
	end,
}, "FlySpeed")
infoR:Toggle({
	Name = "Бессмертие",
	Default = false,
	Callback = function(state)
		setGod(state)
	end,
}, "God")

blockL:Header({ Name = "Окно покупки" })
blockL:Toggle({
	Name = "Глушить системное окно",
	Default = true,
	Callback = function(state)
		Config.BlockPrompts = state
		notify(state and "Окно покупки глушится каждый кадр" or "Окно покупки снова можно показать")
	end,
}, "BlockPrompts")
blockL:Toggle({
	Name = "Прятать чужие окна покупки",
	Default = true,
	Callback = function(state)
		Config.BlockRobuxGuis = state
	end,
}, "BlockRobux")
blockL:Paragraph({
	Header = "Что это за окно",
	Body = "Окно платформы с ценой в R$ и строкой про подписку. Магазин игры не прячу. Если экзекутор закрыл CoreGui, остаётся только хук вызова с клиента.",
})

bossL:Header({ Name = "Мировой босс" })
bossL:Toggle({
	Name = "Авто join",
	Default = false,
	Callback = function(state)
		Config.BossJoin = state
		notify(state and "Сам захожу к боссу" or "Авто join выключен")
	end,
}, "BossJoin")
bossL:Toggle({
	Name = "Авто атака",
	Default = false,
	Callback = function(state)
		Config.BossAttack = state
		notify(state and "Бью WorldBossAttack и ClickCheck" or "Авто атака выключена")
	end,
}, "BossAttack")
bossL:Toggle({
	Name = "Авто ревайв",
	Default = false,
	Callback = function(state)
		Config.BossRevive = state
		notify(state and "Ревайв включён. Если он платный — выключи." or "Ревайв выключен")
	end,
}, "BossRevive")
bossL:Button({
	Name = "Телепорт к боссу",
	Callback = function()
		local goal
		local arena = workspace:FindFirstChild("WorldBossArena")
		if arena then
			local hub = arena:FindFirstChild("HubReturn")
			if hub and hub:IsA("BasePart") then
				goal = hub
			else
				goal = arena:FindFirstChildWhichIsA("BasePart", true)
			end
		end
		if not goal then
			for _, child in ipairs(workspace:GetChildren()) do
				local n = string.lower(child.Name)
				if string.find(n, "worldboss", 1, true) then
					if child:IsA("BasePart") then
						goal = child
					else
						goal = child:FindFirstChildWhichIsA("BasePart", true)
					end
					if goal then
						break
					end
				end
			end
		end
		local hrp = getHRP()
		if hrp and goal then
			local cf = goal.CFrame + Vector3.new(0, 6, 0)
			lockRoot(cf, 0.4)
			releaseBody()
			notify("Стою у " .. goal.Name)
		else
			notify("Арену босса не нашёл. Жми авто join.")
		end
	end,
})
bossL:Button({
	Name = "Выйти с босса",
	Callback = function()
		local folder = ReplicatedStorage:FindFirstChild("Remotes")
		local leave = folder and folder:FindFirstChild("WorldBossLeave")
		if leave then
			pcall(function()
				leave:FireServer()
			end)
		end
		Config.InBoss = false
		notify("WorldBossLeave")
	end,
})
bossR:Header({ Name = "Как бьёт" })
local bossStatus = bossR:Label({ Text = "Статус: не в бою" })
bossR:Paragraph({
	Header = "Ремоуты из дампа",
	Body = "Join примерно раз в полторы секунды. Attack и ClickCheck — часто, пока тумблер включён. Hit, Me, Stunned и Result только слушаю. WorldBossDouble не жму: похоже на платную кнопку. Ревайв тоже может быть платным, поэтому он выключен.",
})

pointL:Header({ Name = "Новая точка" })
boot("точки")
task.wait()
pointL:Input({
	Name = "Имя точки",
	Placeholder = "Плот",
	AcceptedCharacters = "All",
	Callback = function(text)
		Config.PointName = text
	end,
	onChanged = function(text)
		Config.PointName = text
	end,
}, "PointName")
pointL:Paragraph({
	Header = "Как пользоваться",
	Body = "Координаты берутся там, где ты стоишь. Тап по точке телепортирует выбранным методом. Зажми точку — откроется переименование, обновление координат и удаление.",
})
local TP_OPTIONS = { "Мгновенный", "Удержание", "Скольжение" }
local function tpIndex()
	if Config.TpMethod == "instant" then
		return 1
	end
	if Config.TpMethod == "hold" then
		return 2
	end
	Config.TpMethod = "glide"
	return 3
end
pointL:Dropdown({
	Name = "Метод телепорта",
	Options = TP_OPTIONS,
	Default = tpIndex(),
	Required = true,
	Callback = function(value)
		if value == "Мгновенный" then
			Config.TpMethod = "instant"
		elseif value == "Удержание" then
			Config.TpMethod = "hold"
		else
			Config.TpMethod = "glide"
		end
		saveConfig()
		notify("Телепорт: " .. tostring(value))
	end,
}, "TpMethod")
pointL:Input({
	Name = "Поиск по модели",
	Placeholder = "GradeToken",
	Default = Config.ModelQuery,
	AcceptedCharacters = "All",
	Callback = function(text)
		Config.ModelQuery = tostring(text or "")
	end,
	onChanged = function(text)
		Config.ModelQuery = tostring(text or "")
	end,
}, "ModelQuery")
pointL:Button({
	Name = "Найти и телепорт",
	Callback = function()
		local part, where = findNamed(Config.ModelQuery)
		if not part then
			notify("Не нашёл модель: " .. tostring(Config.ModelQuery))
			return
		end
		local cf = CFrame.new(part.Position + Vector3.new(0, 4, 0), part.Position)
		goToCFrame(cf, 0.45)
		notify("Модель: " .. tostring(where))
	end,
})
pointR:Header({ Name = "Список" })
pointR:Label({ Text = "POINTS_ANCHOR" })

local pointList
local editGui

local function savePoints()
	if not saveConfig() then
		notify("config.json не записался. Точки пропадут после перезахода.")
		return false
	end
	return true
end

local function loadPoints()
	loadConfig()
end

local function teleportTo(point)
	local hrp = getHRP()
	if not hrp or not point then
		return
	end
	local pos = Vector3.new(point.x or 0, point.y or 0, point.z or 0)
	goToCFrame(CFrame.new(pos), 0.45)
	notify("Телепорт: " .. tostring(point.name))
end

local function closeEdit()
	if editGui then
		editGui:Destroy()
		editGui = nil
	end
end

local openEdit
local function rebuildPoints()
	if not pointList then
		return
	end
	for _, child in ipairs(pointList:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end
	if #points == 0 then
		local empty = Instance.new("TextLabel")
		empty.Name = "Empty"
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, 0, 0, 36)
		empty.Font = Enum.Font.Gotham
		empty.TextSize = 13
		empty.TextXAlignment = Enum.TextXAlignment.Left
		empty.TextColor3 = Color3.fromRGB(210, 214, 224)
		empty.Text = "Пока пусто. Встань и нажми «Добавить»."
		empty.Parent = pointList
		return
	end
	for index, point in ipairs(points) do
		local row = Instance.new("TextButton")
		row.Name = "Point"
		row.LayoutOrder = index
		row.Size = UDim2.new(1, 0, 0, 42)
		row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		row.BackgroundTransparency = 0.86
		row.AutoButtonColor = false
		row.Font = Enum.Font.Gotham
		row.TextSize = 14
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.TextColor3 = Color3.fromRGB(248, 248, 252)
		row.Text = "  " .. tostring(point.name or "Точка")
		row.Parent = pointList
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 12)
		corner.Parent = row
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Transparency = 0.7
		stroke.Parent = row
		local holding = false
		local held = false
		row.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			holding = true
			held = false
			task.delay(0.48, function()
				if holding then
					held = true
					holding = false
					openEdit(index)
				end
			end)
		end)
		row.InputEnded:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			local wasHold = held
			holding = false
			if not wasHold then
				teleportTo(points[index])
			end
		end)
	end
end

openEdit = function(index)
	closeEdit()
	local point = points[index]
	if not point then
		return
	end
	editGui = Instance.new("ScreenGui")
	editGui.Name = "ASCCPointEdit"
	editGui.ResetOnSpawn = false
	editGui.IgnoreGuiInset = true
	editGui.DisplayOrder = 1200
	editGui.Parent = PlayerGui

	local dim = Instance.new("TextButton")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.fromRGB(8, 10, 16)
	dim.BackgroundTransparency = 0.35
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.Parent = editGui
	dim.MouseButton1Click:Connect(closeEdit)

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(300, 250)
	card.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
	card.BackgroundTransparency = 0.18
	card.Parent = editGui
	local cardCorner = Instance.new("UICorner")
	cardCorner.CornerRadius = UDim.new(0, 18)
	cardCorner.Parent = card
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Color = Color3.fromRGB(255, 255, 255)
	cardStroke.Transparency = 0.5
	cardStroke.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(16, 12)
	title.Size = UDim2.new(1, -32, 0, 22)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 16
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.Text = "Точка"
	title.Parent = card

	local box = Instance.new("TextBox")
	box.Position = UDim2.fromOffset(16, 44)
	box.Size = UDim2.new(1, -32, 0, 36)
	box.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	box.BackgroundTransparency = 0.88
	box.TextColor3 = Color3.fromRGB(255, 255, 255)
	box.Font = Enum.Font.Gotham
	box.TextSize = 14
	box.ClearTextOnFocus = false
	box.Text = tostring(point.name or "")
	box.Parent = card
	local boxCorner = Instance.new("UICorner")
	boxCorner.CornerRadius = UDim.new(0, 10)
	boxCorner.Parent = box

	local function makeBtn(text, y, fn)
		local button = Instance.new("TextButton")
		button.Position = UDim2.fromOffset(16, y)
		button.Size = UDim2.new(1, -32, 0, 36)
		button.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		button.BackgroundTransparency = 0.82
		button.Font = Enum.Font.Gotham
		button.TextSize = 14
		button.TextColor3 = Color3.fromRGB(255, 255, 255)
		button.Text = text
		button.AutoButtonColor = false
		button.Parent = card
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 10)
		c.Parent = button
		button.MouseButton1Click:Connect(fn)
	end

	makeBtn("Сохранить имя", 92, function()
		local name = box.Text
		if name == "" then
			name = "Точка"
		end
		point.name = name
		savePoints()
		rebuildPoints()
		closeEdit()
	end)
	makeBtn("Координаты = где стою", 136, function()
		local hrp = getHRP()
		if not hrp then
			return
		end
		point.x = hrp.Position.X
		point.y = hrp.Position.Y
		point.z = hrp.Position.Z
		savePoints()
		notify("Координаты обновлены")
		closeEdit()
	end)
	makeBtn("Удалить", 180, function()
		table.remove(points, index)
		savePoints()
		rebuildPoints()
		closeEdit()
	end)
end

pointL:Button({
	Name = "Добавить точку здесь",
	Callback = function()
		local hrp = getHRP()
		if not hrp then
			notify("Нет персонажа")
			return
		end
		local name = Config.PointName
		if type(name) ~= "string" or name == "" then
			name = "Точка " .. tostring(#points + 1)
		end
		table.insert(points, {
			name = name,
			x = hrp.Position.X,
			y = hrp.Position.Y,
			z = hrp.Position.Z,
		})
		savePoints()
		rebuildPoints()
		notify("Сохранил «" .. name .. "»")
	end,
})

local function mountAnchorList(marker, height)
	local root = macGui or findMacGui()
	if not root then
		return nil
	end
	local anchor
	for _, inst in ipairs(root:GetDescendants()) do
		if inst:IsA("TextLabel") and inst.Text == marker then
			anchor = inst.Parent
			break
		end
	end
	if not anchor or not anchor:IsA("GuiObject") then
		return nil
	end
	local text = anchor:FindFirstChildWhichIsA("TextLabel")
	if text then
		text.Text = ""
		text.Visible = false
	end
	anchor.Visible = true
	anchor.AutomaticSize = Enum.AutomaticSize.None
	anchor.Size = UDim2.new(1, 0, 0, height)
	anchor.BackgroundTransparency = 1
	anchor.ClipsDescendants = true
	local section = anchor.Parent
	if section and section:IsA("GuiObject") then
		section.ClipsDescendants = false
	end
	local list = Instance.new("ScrollingFrame")
	list.Name = marker
	list.Size = UDim2.fromScale(1, 1)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 3
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = anchor
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	return list
end

task.defer(function()
	for _ = 1, 8 do
		pointList = mountAnchorList("POINTS_ANCHOR", 210)
		if pointList then
			loadPoints()
			rebuildPoints()
			break
		end
		task.wait(0.25)
	end
end)

local function remote(name)
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	return folder and folder:FindFirstChild(name)
end

local function findOwnPlot()
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("PlotModels")
	if not plots then
		return nil
	end
	local lname = string.lower(LocalPlayer.Name)
	local display = string.lower(LocalPlayer.DisplayName)
	local best, score = nil, 0
	for _, plot in ipairs(plots:GetChildren()) do
		local n = string.lower(plot.Name)
		local function consider(needle)
			if needle ~= "" and (string.find(n, needle, 1, true) or string.find(needle, n, 1, true)) then
				if #needle > score then
					best = plot
					score = #needle
				end
			end
		end
		consider(lname)
		consider(display)
	end
	return best
end

local function collectMoney()
	local cash = remote("CollectAllCardCash")
	if cash and cash:IsA("RemoteEvent") then
		pcall(function()
			cash:FireServer()
		end)
	end
	local plot = findOwnPlot()
	if not plot or typeof(fireproximityprompt) ~= "function" then
		return
	end
	for _, inst in ipairs(plot:GetDescendants()) do
		if inst:IsA("ProximityPrompt") and string.lower(inst.ActionText or "") == "collect" then
			local full = string.lower(inst:GetFullName())
			if string.find(full, "placedpacks", 1, true) or string.find(full, "activepackstation.station", 1, true) then
				inst.HoldDuration = 0
				pcall(fireproximityprompt, inst)
			end
		end
	end
end

local packList
local packRows = {}

local function ownPacks()
	local plot = findOwnPlot()
	local list = {}
	local seen = {}
	local function push(inst)
		if typeof(inst) ~= "Instance" or seen[inst] then
			return
		end
		seen[inst] = true
		table.insert(list, inst)
	end
	if not plot then
		return list
	end
	local systems = plot:FindFirstChild("Systems")
	if not systems then
		return list
	end
	local placed = systems:FindFirstChild("PlacedPacks")
	if placed then
		for _, child in ipairs(placed:GetChildren()) do
			push(child)
		end
	end
	local station = systems:FindFirstChild("ActivePackStation")
	if station then
		for _, slot in ipairs(station:GetChildren()) do
			if slot.Name == "PackStationButtonModel" then
				continue
			end
			local nested = false
			for _, child in ipairs(slot:GetChildren()) do
				if string.sub(child.Name, 1, 4) == "Pack" or child:FindFirstChildWhichIsA("ProximityPrompt", true) then
					push(child)
					nested = true
				end
			end
			if not nested then
				push(slot)
			end
		end
		for _, desc in ipairs(station:GetDescendants()) do
			if desc:IsA("Model") and string.sub(desc.Name, 1, 4) == "Pack" then
				push(desc)
			end
		end
	end
	return list
end

local function packTitle(inst)
	local label
	for _, child in ipairs(inst:GetDescendants()) do
		if child:IsA("TextLabel") and child.Name == "NameLabel" then
			local text = child.Text
			if type(text) == "string" and text ~= "" and text ~= "NameLabel" and #text < 48 then
				label = text
				break
			end
		end
	end
	local short = string.sub(inst.Name, 1, 8)
	if label then
		return label .. "  ·  " .. short
	end
	return short
end

local function timerOf(inst)
	local raw = ""
	for _, child in ipairs(inst:GetDescendants()) do
		if child:IsA("TextLabel") then
			local name = string.lower(child.Name)
			if name == "timerlabel" or string.find(name, "timer", 1, true) then
				local text = child.Text
				if type(text) == "string" and text ~= "" and text ~= "TimerLabel" then
					raw = text
					break
				end
			end
		end
	end
	local lower = string.lower(raw)
	local had = false
	local days = tonumber(string.match(lower, "(%d+)%s*d"))
	local hours = tonumber(string.match(lower, "(%d+)%s*h"))
	local mins = tonumber(string.match(lower, "(%d+)%s*m"))
	local secs = tonumber(string.match(lower, "(%d+)%s*s"))
	if days or hours or mins or secs then
		had = true
	end
	days = days or 0
	hours = hours or 0
	mins = mins or 0
	secs = secs or 0
	local h, m, s = string.match(lower, "(%d+):(%d+):(%d+)")
	if h then
		had = true
		hours = tonumber(h) or hours
		mins = tonumber(m) or mins
		secs = tonumber(s) or secs
	else
		local mm, ss = string.match(lower, "(%d+):(%d+)")
		if mm then
			had = true
			mins = tonumber(mm) or mins
			secs = tonumber(ss) or secs
		end
	end
	if not had then
		local ok, attrs = pcall(function()
			return inst:GetAttributes()
		end)
		if ok and type(attrs) == "table" then
			for key, value in pairs(attrs) do
				local k = string.lower(tostring(key))
				if type(value) == "number" and (string.find(k, "time", 1, true) or string.find(k, "ready", 1, true)) then
					had = true
					local left = value
					if value > 1000000000 then
						left = value - os.time()
					end
					secs = math.max(0, math.floor(left))
					break
				end
			end
		end
	end
	if not had then
		return "нет таймера", false
	end
	if secs >= 30 then
		mins = mins + 1
	end
	hours = hours + math.floor(mins / 60)
	mins = mins % 60
	days = days + math.floor(hours / 24)
	hours = hours % 24
	local ready = days == 0 and hours == 0 and mins == 0 and secs < 30
	if string.find(lower, "ready", 1, true) or string.find(lower, "готово", 1, true) then
		ready = true
	end
	return string.format("До открытия: %02d:%02d:%02d", days, hours, mins), ready
end

local function fireCollect(inst)
	local n = 0
	if typeof(fireproximityprompt) ~= "function" then
		return 0
	end
	local prompts = {}
	if inst:IsA("ProximityPrompt") and string.lower(inst.ActionText or "") == "collect" then
		table.insert(prompts, inst)
	end
	for _, child in ipairs(inst:GetDescendants()) do
		if child:IsA("ProximityPrompt") and string.lower(child.ActionText or "") == "collect" then
			table.insert(prompts, child)
		end
	end
	for _, prompt in ipairs(prompts) do
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 999
		pcall(fireproximityprompt, prompt)
		n = n + 1
	end
	return n
end

local function openPacks(onlyReady, quiet)
	local n = 0
	for _, inst in ipairs(ownPacks()) do
		local _, ready = timerOf(inst)
		if onlyReady and not ready then
			continue
		end
		n = n + fireCollect(inst)
	end
	if not quiet then
		notify((onlyReady and "Доступные: " or "Все паки: ") .. tostring(n))
	end
	return n
end

local function rerollPacks()
	local plot = findOwnPlot()
	if plot and typeof(fireproximityprompt) == "function" then
		local station = plot:FindFirstChild("Systems")
		station = station and station:FindFirstChild("ActivePackStation")
		local neon = station and station:FindFirstChild("PackStationButtonModel")
		neon = neon and neon:FindFirstChild("Neon", true)
		local prompt = neon and neon:FindFirstChildOfClass("ProximityPrompt")
		if not prompt then
			for _, inst in ipairs(plot:GetDescendants()) do
				if inst:IsA("ProximityPrompt") and string.lower(inst.ActionText or "") == "reroll packs" then
					prompt = inst
					break
				end
			end
		end
		if prompt then
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 999
			pcall(fireproximityprompt, prompt)
		end
	end
	local ev = remote("PackReroll")
	if ev and ev:IsA("RemoteEvent") then
		pcall(function()
			ev:FireServer()
		end)
	end
end

local PRICE_SUFFIX = {
	k = 1e3,
	m = 1e6,
	b = 1e9,
	t = 1e12,
	qd = 1e15,
	qn = 1e18,
	qa = 1e15,
	qi = 1e18,
	sx = 1e21,
	sp = 1e24,
	oc = 1e27,
	no = 1e30,
	dc = 1e33,
}

local function parsePrice(text)
	local cleaned = string.lower(string.gsub(tostring(text or ""), "[$,%s]", ""))
	local num, suf = string.match(cleaned, "([%d%.]+)(%a*)")
	local n = tonumber(num)
	if not n then
		return nil
	end
	if suf and suf ~= "" then
		local mul = PRICE_SUFFIX[suf] or PRICE_SUFFIX[string.sub(suf, 1, 2)]
		if mul then
			n = n * mul
		end
	end
	return n
end

local function splitNeedles(text)
	local list = {}
	for piece in string.gmatch(string.lower(tostring(text or "")), "[^,]+") do
		local item = string.match(piece, "^%s*(.-)%s*$")
		if item and item ~= "" then
			table.insert(list, item)
		end
	end
	return list
end

local function matchesAny(text, needles)
	if #needles == 0 then
		return true
	end
	local hay = string.lower(tostring(text or ""))
	for _, needle in ipairs(needles) do
		if string.find(hay, needle, 1, true) then
			return true
		end
	end
	return false
end

local function labelText(root, name)
	for _, child in ipairs(root:GetDescendants()) do
		if child:IsA("TextLabel") and child.Name == name then
			local text = child.Text
			if type(text) == "string" and text ~= "" and text ~= name then
				return text
			end
		end
	end
	return ""
end

local function clickCash(button)
	local fired = false
	if typeof(getconnections) == "function" then
		for _, signal in ipairs({ button.MouseButton1Click, button.Activated }) do
			local ok, conns = pcall(getconnections, signal)
			if ok and type(conns) == "table" then
				for _, conn in ipairs(conns) do
					if type(conn.Function) == "function" then
						fired = true
						pcall(conn.Function)
					elseif type(conn.Fire) == "function" then
						fired = true
						pcall(function()
							conn:Fire()
						end)
					end
				end
			end
		end
	end
	if not fired and typeof(firesignal) == "function" then
		local okClick = pcall(firesignal, button.MouseButton1Click)
		local okAct = pcall(firesignal, button.Activated)
		fired = okClick or okAct
	end
	return fired
end

local function buyCashPacks()
	local gui = PlayerGui:FindFirstChild("PackRotationShopGui")
	if not gui then
		return 0
	end
	local names = splitNeedles(Config.BuyNames)
	local variants = splitNeedles(Config.BuyVariants)
	local maxPrice = tonumber(Config.BuyMax) or 0
	local bought = 0
	local ev = remote("PackRotationShopPurchaseCash")
	for _, button in ipairs(gui:GetDescendants()) do
		if button:IsA("TextButton") and button.Name == "CashButton" then
			local card = button.Parent
			if card and (not card:IsA("GuiObject") or card.Visible) then
				local title = labelText(card, "TitleLabelUp")
				if title == "" then
					title = labelText(card, "TitleLabelDown")
				end
				local variant = labelText(card, "VariantLabel")
				local priceLabel = button:FindFirstChild("Title")
				local priceText = priceLabel and priceLabel:IsA("TextLabel") and priceLabel.Text or ""
				local price = parsePrice(priceText)
				local stock = tonumber(string.match(string.lower(labelText(card, "StockLabel")), "(%d+)"))
				local skip = false
				if not matchesAny(title .. " " .. card.Name, names) then
					skip = true
				end
				if not matchesAny(variant, variants) then
					skip = true
				end
				if maxPrice > 0 and (not price or price > maxPrice) then
					skip = true
				end
				if Config.BuySkipEmpty and stock == 0 then
					skip = true
				end
				if title == "" and card.Name == "Default" then
					skip = true
				end
				if not skip then
					local hooked = clickCash(button)
					if not hooked and ev and ev:IsA("RemoteEvent") then
						local id = title
						if id == "" then
							id = card.Name
						end
						pcall(function()
							ev:FireServer(id)
						end)
					end
					bought = bought + 1
				end
			end
		end
	end
	if Config.BuyPlace then
		local equip = remote("EquipHeldPack")
		if equip and equip:IsA("RemoteEvent") then
			pcall(function()
				equip:FireServer()
			end)
		end
	end
	return bought
end

local function rebuildPacks()
	if not packList then
		return
	end
	local seen = {}
	for index, inst in ipairs(ownPacks()) do
		local key = inst:GetFullName()
		seen[key] = true
		local row = packRows[key]
		if not row or not row.Parent then
			row = Instance.new("Frame")
			row.Name = "PackRow"
			row.Size = UDim2.new(1, 0, 0, 36)
			row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			row.BackgroundTransparency = 0.92
			row.BorderSizePixel = 0
			row.Parent = packList
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 6)
			corner.Parent = row
			local title = Instance.new("TextLabel")
			title.Name = "Title"
			title.BackgroundTransparency = 1
			title.Size = UDim2.new(1, -8, 0, 16)
			title.Position = UDim2.fromOffset(6, 2)
			title.Font = Enum.Font.Gotham
			title.TextSize = 12
			title.TextXAlignment = Enum.TextXAlignment.Left
			title.TextColor3 = Color3.fromRGB(244, 239, 232)
			title.TextTruncate = Enum.TextTruncate.AtEnd
			title.Parent = row
			local sub = Instance.new("TextLabel")
			sub.Name = "Time"
			sub.BackgroundTransparency = 1
			sub.Size = UDim2.new(1, -8, 0, 14)
			sub.Position = UDim2.fromOffset(6, 18)
			sub.Font = Enum.Font.Gotham
			sub.TextSize = 11
			sub.TextXAlignment = Enum.TextXAlignment.Left
			sub.TextColor3 = Color3.fromRGB(255, 210, 140)
			sub.Parent = row
			packRows[key] = row
		end
		row.LayoutOrder = index
		local shown, ready = timerOf(inst)
		local title = row:FindFirstChild("Title")
		local sub = row:FindFirstChild("Time")
		if title then
			title.Text = packTitle(inst)
		end
		if sub then
			sub.Text = shown
			sub.TextColor3 = ready and Color3.fromRGB(140, 230, 170) or Color3.fromRGB(255, 210, 140)
		end
	end
	for key, row in pairs(packRows) do
		if not seen[key] then
			row:Destroy()
			packRows[key] = nil
		end
	end
	if not next(seen) then
		local empty = packList:FindFirstChild("EmptyPacks")
		if not empty then
			empty = Instance.new("TextLabel")
			empty.Name = "EmptyPacks"
			empty.BackgroundTransparency = 1
			empty.Size = UDim2.new(1, 0, 0, 32)
			empty.Font = Enum.Font.Gotham
			empty.TextSize = 12
			empty.TextXAlignment = Enum.TextXAlignment.Left
			empty.TextColor3 = Color3.fromRGB(200, 192, 208)
			empty.Text = "На спавне паков не видно"
			empty.Parent = packList
		end
	else
		local empty = packList:FindFirstChild("EmptyPacks")
		if empty then
			empty:Destroy()
		end
	end
end

packL:Header({ Name = "Открытие" })
boot("паки")
task.wait()
packL:Button({
	Name = "Открыть доступные",
	Callback = function()
		openPacks(true)
	end,
})
packL:Button({
	Name = "Открыть все",
	Callback = function()
		openPacks(false)
	end,
})
packL:Paragraph({
	Header = "Только свой спавн",
	Body = "Справа паки плота и все слоты станции, не только первый. Пустой таймер больше не считается готовым: строка будет «нет таймера». Готово только когда время уже нули.",
})
packL:Header({ Name = "Автопокупка" })
packL:Toggle({
	Name = "Автопокупка за кэш",
	Default = Config.AutoBuy,
	Callback = function(state)
		Config.AutoBuy = state
		saveConfig()
		notify(state and "Покупаю кэш-паки рынка" or "Автопокупка выключена")
	end,
}, "AutoBuy")
packL:Input({
	Name = "Имена через запятую",
	Placeholder = "пусто = все",
	Default = Config.BuyNames,
	AcceptedCharacters = "All",
	Callback = function(text)
		Config.BuyNames = tostring(text or "")
		saveConfig()
	end,
	onChanged = function(text)
		Config.BuyNames = tostring(text or "")
	end,
}, "BuyNames")
packL:Input({
	Name = "Варианты через запятую",
	Placeholder = "Emerald, Gold",
	Default = Config.BuyVariants,
	AcceptedCharacters = "All",
	Callback = function(text)
		Config.BuyVariants = tostring(text or "")
		saveConfig()
	end,
	onChanged = function(text)
		Config.BuyVariants = tostring(text or "")
	end,
}, "BuyVariants")
packL:Input({
	Name = "Макс. цена, 0 = нет",
	Placeholder = "0",
	Default = tostring(Config.BuyMax or 0),
	AcceptedCharacters = "All",
	Callback = function(text)
		Config.BuyMax = tonumber(text) or 0
		saveConfig()
	end,
	onChanged = function(text)
		Config.BuyMax = tonumber(text) or 0
	end,
}, "BuyMax")
packL:Toggle({
	Name = "Пропускать нулевой сток",
	Default = Config.BuySkipEmpty,
	Callback = function(state)
		Config.BuySkipEmpty = state
		saveConfig()
	end,
}, "BuySkipEmpty")
packL:Toggle({
	Name = "Брать купленное в руки",
	Default = Config.BuyPlace,
	Callback = function(state)
		Config.BuyPlace = state
		saveConfig()
	end,
}, "BuyPlace")
packL:Toggle({
	Name = "Открывать готовые",
	Default = Config.BuyOpen,
	Callback = function(state)
		Config.BuyOpen = state
		saveConfig()
	end,
}, "BuyOpen")
packL:Slider({
	Name = "Пауза покупки",
	Default = Config.BuyPause,
	Minimum = 0,
	Maximum = 5,
	DisplayMethod = "Tenths",
	Callback = function(value)
		Config.BuyPause = math.max(0, tonumber(value) or 0)
		saveConfig()
	end,
}, "BuyPause")
packL:Button({
	Name = "Купить подходящие сейчас",
	Callback = function()
		local n = buyCashPacks()
		notify("Кэш-карточек: " .. tostring(n) .. ". Робукс не трогаю.")
	end,
})
packL:Paragraph({
	Header = "Только кэш рынка",
	Body = "Беру CashButton в PackRotationShop. Имена и варианты — куски текста через запятую, пусто значит любой кэш-пак. Робукс-кнопку и PackRotationShopPurchaseRobux не жму.",
})
packR:Header({ Name = "На спавне" })
packR:Label({ Text = "PACKS_ANCHOR" })

task.defer(function()
	for _ = 1, 8 do
		packList = mountAnchorList("PACKS_ANCHOR", 220)
		if packList then
			rebuildPacks()
			break
		end
		task.wait(0.25)
	end
end)

local spawned = {}
local banned = {}
local fails = {}
local parked = false

local function nameMatch(text)
	local n = string.lower(text or "")
	return n ~= "" and (string.find(n, "token", 1, true) or string.find(n, "grade", 1, true))
end

local function trackKind()
	local name = Config.Track or "GradeToken"
	if name == "Только SS" then
		return "ss"
	end
	if name == "Обби" then
		return "obby"
	end
	if name == "Админ" then
		return "admin"
	end
	return "grade"
end

local function isSS(inst)
	if typeof(inst) ~= "Instance" then
		return false
	end
	local function hit(text)
		local n = string.lower(text or "")
		return n == "ss"
			or string.find(n, "grade ss", 1, true)
			or string.find(n, "ss token", 1, true)
			or string.find(n, "sstoken", 1, true)
	end
	if hit(inst.Name) then
		return true
	end
	local ok, list = pcall(function()
		return inst:GetDescendants()
	end)
	if not ok or not list then
		return false
	end
	for _, child in ipairs(list) do
		if (child:IsA("TextLabel") or child:IsA("TextButton")) and hit(child.Text) then
			return true
		end
	end
	return false
end

local function badPath(inst)
	local full = string.lower(inst:GetFullName())
	return string.find(full, "placedpacks", 1, true)
		or string.find(full, "activepackstation", 1, true)
		or string.find(full, "playermarket", 1, true)
		or string.find(full, "leaderboard", 1, true)
		or string.find(full, "coinspawn", 1, true)
		or string.find(full, "tokenrain", 1, true)
		or string.find(full, "adminabuse", 1, true)
		or string.find(full, "gradeobby", 1, true)
end

local function asPart(inst)
	if typeof(inst) ~= "Instance" then
		return nil
	end
	if inst:IsA("BasePart") then
		return inst
	end
	if inst:IsA("Model") or inst:IsA("Folder") or inst:IsA("Tool") then
		return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function pokeToken(part)
	if typeof(part) ~= "Instance" then
		return
	end
	local collect = remote("CollectServerToken")
	local grade = remote("PickUpGradeToken")
	local hosts = { part }
	if part.Parent and part.Parent ~= workspace then
		table.insert(hosts, part.Parent)
	end
	for _, host in ipairs(hosts) do
		if collect and collect:IsA("RemoteEvent") then
			pcall(function()
				collect:FireServer(host)
			end)
		end
		if grade and grade:IsA("RemoteEvent") then
			pcall(function()
				grade:FireServer(host)
			end)
		end
		if typeof(fireproximityprompt) == "function" then
			local prompts = {}
			if host:IsA("ProximityPrompt") then
				table.insert(prompts, host)
			end
			for _, child in ipairs(host:GetChildren()) do
				if child:IsA("ProximityPrompt") then
					table.insert(prompts, child)
				end
			end
			for _, prompt in ipairs(prompts) do
				local action = string.lower(prompt.ActionText or "")
				if action == "" or string.find(action, "token", 1, true) or string.find(action, "pick", 1, true) or string.find(action, "collect", 1, true) then
					prompt.HoldDuration = 0
					pcall(fireproximityprompt, prompt)
				end
			end
		end
	end
end

local function glide(part, offset, mustFarm)
	local hrp = getHRP()
	if not hrp or typeof(part) ~= "Instance" or not part.Parent then
		return false
	end
	local cursor = hrp.Position
	for _ = 1, 72 do
		if not alive or not part.Parent then
			return false
		end
		if mustFarm and not Config.AutoTokens then
			return false
		end
		local goal = part.Position + offset
		local delta = goal - cursor
		if delta.Magnitude <= 2.5 then
			for _ = 1, 4 do
				if not part.Parent then
					break
				end
				moveCF = CFrame.new(part.Position + offset, part.Position)
				pokeToken(part)
				RunService.Heartbeat:Wait()
			end
			return true
		end
		local step = math.min(32, math.max(7, delta.Magnitude * 0.38))
		cursor = cursor + delta.Unit * step
		moveCF = CFrame.new(cursor, part.Position)
		if delta.Magnitude < 18 then
			pokeToken(part)
		end
		RunService.Heartbeat:Wait()
	end
	if part.Parent then
		local left = (part.Position + offset - cursor).Magnitude
		return left <= 8
	end
	return false
end

local function tpPart(part, label)
	local hrp = getHRP()
	if not hrp or not part then
		notify("Не нашёл: " .. tostring(label))
		return
	end
	local cf = CFrame.new(part.Position + Vector3.new(0, 3, 0), part.Position)
	goToCFrame(cf, 0.45)
	if part.Parent then
		pokeToken(part)
	end
	notify(tostring(label))
end

local function findNode(path)
	local function walk(root)
		local node = root
		for _, name in ipairs(path) do
			node = node and node:FindFirstChild(name)
		end
		return node
	end
	local systems = workspace:FindFirstChild("Systems")
	return walk(workspace) or walk(systems) or (systems and walk(systems) )
end

local function gradeFolders()
	local list = {}
	local systems = workspace:FindFirstChild("Systems")
	local nested = systems and systems:FindFirstChild("GradeTokens")
	if nested then
		table.insert(list, nested)
	end
	local root = workspace:FindFirstChild("GradeTokens")
	if root and root ~= nested then
		table.insert(list, root)
	end
	return list
end

local function liveTokenPart(inst)
	if typeof(inst) ~= "Instance" then
		return nil
	end
	if string.find(string.lower(inst.Name), "coinspawn", 1, true) then
		return nil
	end
	local inner = inst:FindFirstChild("GradeTokenPart")
	if inner and inner:IsA("BasePart") then
		return inner
	end
	if inst:IsA("BasePart") and string.lower(inst.Name) == "gradetokenpart" then
		return inst
	end
	if inst:IsA("BasePart") and string.lower(inst.Name) == "gradetoken" then
		return inst
	end
	return asPart(inst)
end

pointL:Header({ Name = "Жетоны из дампа" })
pointL:Button({
	Name = "Ближайший GradeToken",
	Callback = function()
		local hrp = getHRP()
		if not hrp then
			notify("Нет персонажа")
			return
		end
		local best, dist
		for _, folder in ipairs(gradeFolders()) do
			for _, child in ipairs(folder:GetChildren()) do
				if string.lower(child.Name) == "gradetoken" then
					local part = liveTokenPart(child)
					if part then
						local d = (part.Position - hrp.Position).Magnitude
						if not dist or d < dist then
							best = part
							dist = d
						end
					end
				end
			end
		end
		tpPart(best, "GradeToken")
	end,
})
local mapSpots = {
	{ "Обби Easy 1", { "GradeObbyTokens", "Easy", "Easy1" } },
	{ "Обби Medium 1", { "GradeObbyTokens", "Medium", "Medium1" } },
	{ "Обби Medium 2", { "GradeObbyTokens", "Medium", "Medium2" } },
	{ "Обби Hard 1", { "GradeObbyTokens", "Hard", "Hard1" } },
	{ "Обби Hard 2", { "GradeObbyTokens", "Hard", "Hard2" } },
	{ "Обби Hard 3", { "GradeObbyTokens", "Hard", "Hard3" } },
	{ "Обби Hard 4", { "GradeObbyTokens", "Hard", "Hard4" } },
	{ "Админ-жетон 1", { "Systems", "AdminAbuseCoins", "AdminAbuseCoin1" } },
	{ "Админ-жетон 2", { "Systems", "AdminAbuseCoins", "AdminAbuseCoin2" } },
	{ "Админ-жетон 3", { "Systems", "AdminAbuseCoins", "AdminAbuseCoin3" } },
	{ "Админ-жетон 4", { "Systems", "AdminAbuseCoins", "AdminAbuseCoin4" } },
	{ "Админ-жетон 5", { "Systems", "AdminAbuseCoins", "AdminAbuseCoin5" } },
	{ "Админ-жетон 6", { "Systems", "AdminAbuseCoins", "AdminAbuseCoin6" } },
}
for _, spot in ipairs(mapSpots) do
	local label = spot[1]
	local path = spot[2]
	pointL:Button({
		Name = label,
		Callback = function()
			tpPart(asPart(findNode(path)), label)
		end,
	})
end
pointL:Paragraph({
	Header = "Что не жетон",
	Body = "CoinSpawn — площадка, не жетон. Обби и админ-жетоны автосбор берёт только если они выбраны в списке «Что ловить».",
})

local function remember(inst, force)
	if typeof(inst) ~= "Instance" then
		return
	end
	local full = string.lower(inst:GetFullName())
	if string.find(full, "coinspawn", 1, true) or string.find(full, "tokenrain", 1, true) or string.find(full, "adminabuse", 1, true) then
		return
	end
	local part = liveTokenPart(inst) or asPart(inst)
	if not part or badPath(part) or banned[part] then
		return
	end
	if force or string.lower(part.Name) == "gradetoken" or string.lower(part.Name) == "gradetokenpart" then
		local kind = trackKind()
		if kind == "obby" or kind == "admin" then
			return
		end
		if (kind == "ss" or Config.SSOnly) and not isSS(inst) and not isSS(part) then
			return
		end
		spawned[part] = true
	end
end

local function hookTokenRemotes()
	for _, name in ipairs({ "SpawnServerToken", "GradeTokenSpawned" }) do
		local ev = remote(name)
		if ev and ev:IsA("RemoteEvent") then
			ev.OnClientEvent:Connect(function(...)
				for _, item in ipairs({ ... }) do
					if typeof(item) == "Instance" then
						remember(item, true)
					elseif typeof(item) == "table" then
						for _, inner in pairs(item) do
							if typeof(inner) == "Instance" then
								remember(inner, true)
							end
						end
					end
				end
			end)
		end
	end
	local despawnEv = remote("DespawnServerToken")
	if despawnEv and despawnEv:IsA("RemoteEvent") then
		despawnEv.OnClientEvent:Connect(function(...)
			for _, item in ipairs({ ... }) do
				if typeof(item) == "Instance" then
					local part = asPart(item)
					if part then
						spawned[part] = nil
					end
				end
			end
		end)
	end
end

local noclipConn
local noclipSaved = {}
local function setNoclip(on)
	if on then
		if noclipConn then
			return
		end
		noclipConn = RunService.Stepped:Connect(function()
			local char = LocalPlayer.Character
			if not char then
				return
			end
			for _, part in ipairs(char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					noclipSaved[part] = true
					part.CanCollide = false
				end
			end
		end)
	elseif noclipConn then
		noclipConn:Disconnect()
		noclipConn = nil
		for part in pairs(noclipSaved) do
			if part.Parent then
				part.CanCollide = true
			end
		end
		table.clear(noclipSaved)
	end
end

local function creepTo(goal)
	local hrp = getHRP()
	if not hrp then
		return false
	end
	holdCount = holdCount + 1
	moveLock = true
	local cursor = hrp.Position
	local reached = false
	for _ = 1, 48 do
		if not alive then
			break
		end
		local delta = goal - cursor
		if delta.Magnitude <= 3 then
			moveCF = CFrame.new(goal)
			reached = true
			break
		end
		cursor = cursor + delta.Unit * math.min(32, math.max(8, delta.Magnitude * 0.4))
		moveCF = CFrame.new(cursor)
		RunService.Heartbeat:Wait()
	end
	for _ = 1, 3 do
		moveCF = CFrame.new(goal)
		RunService.Heartbeat:Wait()
	end
	endHold()
	return reached
end

local function nearestToken()
	local hrp = getHRP()
	if not hrp then
		return nil
	end
	local best, bestDist
	for part in pairs(spawned) do
		if part.Parent and not banned[part] then
			local dist = (part.Position - hrp.Position).Magnitude
			if not bestDist or dist < bestDist then
				best = part
				bestDist = dist
			end
		else
			spawned[part] = nil
		end
	end
	return best
end

local lastScan = 0
local seenTrack = ""
local function harvestKnown()
	local kind = trackKind()
	if seenTrack ~= kind then
		seenTrack = kind
		table.clear(spawned)
	end
	if kind == "grade" or kind == "ss" then
		for _, folder in ipairs(gradeFolders()) do
			for _, child in ipairs(folder:GetChildren()) do
				if string.lower(child.Name) == "gradetoken" then
					if (kind == "ss" or Config.SSOnly) and not isSS(child) then
						continue
					end
					local part = liveTokenPart(child)
					if part and not banned[part] then
						spawned[part] = true
					end
				end
			end
		end
		return
	end
	local systems = workspace:FindFirstChild("Systems")
	local folder = systems and systems:FindFirstChild(kind == "obby" and "GradeObbyTokens" or "AdminAbuseCoins")
	if not folder then
		return
	end
	for _, child in ipairs(folder:GetDescendants()) do
		if child:IsA("BasePart") and not string.find(string.lower(child.Name), "coinspawn", 1, true) then
			spawned[child] = true
		end
	end
end
local function scanTokens()
	if os.clock() - lastScan < 0.8 then
		return
	end
	lastScan = os.clock()
	harvestKnown()
end

local function enterToken(part)
	if not part or not part.Parent then
		return false
	end
	local method = Config.TpMethod or "glide"
	setNoclip(true)
	local inside = false
	if method == "instant" then
		goToCFrame(CFrame.new(part.Position + Vector3.new(4, 2, 0), part.Position), 0)
		pokeToken(part)
		if part.Parent then
			goToCFrame(CFrame.new(part.Position + Vector3.new(0, 1.2, 0)), 0)
			pokeToken(part)
			inside = true
		end
	elseif method == "hold" then
		lockRoot(CFrame.new(part.Position + Vector3.new(4, 2, 0), part.Position), 0.22)
		pokeToken(part)
		if part.Parent and alive and Config.AutoTokens then
			lockRoot(CFrame.new(part.Position + Vector3.new(0, 1.2, 0)), 0.35)
			pokeToken(part)
			inside = true
		end
	else
		holdCount = holdCount + 1
		moveLock = true
		local beside = glide(part, Vector3.new(4, 1.2, 0), true)
		if beside and part.Parent and alive and Config.AutoTokens then
			inside = glide(part, Vector3.new(0, 0.15, 0), true)
			local t0 = os.clock()
			while alive and Config.AutoTokens and part.Parent and os.clock() - t0 < 0.75 do
				moveCF = CFrame.new(part.Position)
				pokeToken(part)
				RunService.Heartbeat:Wait()
			end
		end
		endHold()
	end
	setNoclip(false)
	task.delay(0.65, function()
		if part.Parent then
			fails[part] = (fails[part] or 0) + 1
			if fails[part] >= 3 then
				banned[part] = true
				spawned[part] = nil
			end
		else
			fails[part] = nil
			spawned[part] = nil
		end
	end)
	return inside == true
end

local function oneToken()
	if not nearestToken() then
		scanTokens()
	end
	local part = nearestToken()
	if not part then
		if Config.ReturnHome and Config.HomeCF and not parked then
			lockRoot(Config.HomeCF, 0.25)
			releaseBody()
			parked = true
		end
		return false
	end
	parked = false
	local ok, result = pcall(enterToken, part)
	releaseBody()
	setNoclip(false)
	if not ok then
		warn("[ASCC] token " .. tostring(result))
		return false
	end
	return result == true
end

local nextJoin = 0
local nextAttack = 0
local function bossTick()
	local now = os.clock()
	if Config.BossJoin and now >= nextJoin then
		nextJoin = now + 1.5
		local join = remote("WorldBossJoin")
		if join and join:IsA("RemoteEvent") then
			pcall(function()
				join:FireServer()
			end)
		end
	end
	if Config.BossAttack and now >= nextAttack then
		nextAttack = now + 0.05
		local attack = remote("WorldBossAttack")
		local hit = remote("WorldBossHit")
		local click = remote("WorldBossClickCheck")
		for _, ev in ipairs({ attack, hit, click }) do
			if ev and ev:IsA("RemoteEvent") then
				pcall(function()
					ev:FireServer()
				end)
			end
		end
		if typeof(firesignal) == "function" or typeof(getconnections) == "function" then
			local roots = {}
			local gui = PlayerGui:FindFirstChild("WorldBossGui")
			if gui then
				table.insert(roots, gui)
			end
			local bosses = workspace:FindFirstChild("WorldBosses")
			if bosses then
				table.insert(roots, bosses)
			end
			for _, root in ipairs(roots) do
				local ok, list = pcall(function()
					return root:GetDescendants()
				end)
				if ok and list then
					for _, inst in ipairs(list) do
						if inst:IsA("GuiButton") then
							local blob = string.lower(inst.Name .. " " .. (inst:IsA("TextButton") and inst.Text or ""))
							if not string.find(blob, "2x", 1, true) and not string.find(blob, "double", 1, true) then
								if string.find(blob, "hit", 1, true) or string.find(blob, "here", 1, true) or string.find(blob, "jump", 1, true) then
									if typeof(firesignal) == "function" then
										pcall(firesignal, inst.MouseButton1Click)
										pcall(firesignal, inst.Activated)
									elseif typeof(getconnections) == "function" then
										pcall(function()
											for _, conn in ipairs(getconnections(inst.MouseButton1Click)) do
												conn:Fire()
											end
										end)
									end
								end
							end
						end
					end
				end
			end
		end
	end
end

local function hookBoss()
	local function listen(name, text, inside)
		local ev = remote(name)
		if ev and ev:IsA("RemoteEvent") then
			ev.OnClientEvent:Connect(function()
				Config.InBoss = inside
				pcall(function()
					bossStatus:UpdateName(text)
				end)
				if name == "WorldBossStunned" and Config.BossRevive then
					local revive = remote("WorldBossRevive")
					if revive then
						pcall(function()
							revive:FireServer()
						end)
					end
				end
			end)
		end
	end
	listen("WorldBossMe", "Босс: ты в бою", true)
	listen("WorldBossResult", "Босс закончился", false)
	listen("WorldBossStunned", "Босс оглушил", true)
end

local Commerce
pcall(function()
	Commerce = game:GetService("CommerceService")
end)

local function shouldBlockMethod(method)
	if not Config.BlockPrompts or not alive or type(method) ~= "string" then
		return false
	end
	if string.find(method, "Finished", 1, true) or string.find(method, "Requested", 1, true) then
		return false
	end
	return string.sub(method, 1, 6) == "Prompt" or string.sub(method, 1, 7) == "Perform"
end

local function purchaseSelf(self)
	return rawequal(self, MarketplaceService) or (Commerce ~= nil and rawequal(self, Commerce))
end

local function installHooks()
	local hooked = false
	local function wrap(fn)
		if typeof(newcclosure) == "function" then
			return newcclosure(fn)
		end
		return fn
	end
	if typeof(hookmetamethod) == "function" and typeof(getnamecallmethod) == "function" then
		local ok = pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				local method = getnamecallmethod()
				if purchaseSelf(self) and shouldBlockMethod(method) then
					return nil
				end
				return old(self, ...)
			end))
		end)
		hooked = ok
	end
	if not hooked and getrawmetatable and getnamecallmethod and setreadonly then
		pcall(function()
			local mt = getrawmetatable(game)
			local old = mt.__namecall
			if type(old) ~= "function" then
				return
			end
			setreadonly(mt, false)
			mt.__namecall = wrap(function(self, ...)
				local method = getnamecallmethod()
				if purchaseSelf(self) and shouldBlockMethod(method) then
					return nil
				end
				return old(self, ...)
			end)
			setreadonly(mt, true)
			hooked = true
		end)
	end
	Config.HookState = hooked and "хук стоит" or "только прятки окна"
end

local BUY = { "buy item", "roblox plus", "get 10% off", "купить предмет", "роблокс плюс" }
local function isBuyText(text)
	local lower = string.lower(text or "")
	if #lower < 6 or #lower > 120 then
		return false
	end
	for _, needle in ipairs(BUY) do
		if string.find(lower, needle, 1, true) then
			return true
		end
	end
	return false
end

local function isPromptName(name)
	local n = string.lower(name or "")
	return string.find(n, "purchaseprompt", 1, true) or string.find(n, "productpurchase", 1, true) or n == "promptoverlay"
end

local pinned = {}
local pinKind = {}
local function forceHide(inst)
	pcall(function()
		if inst:IsA("ScreenGui") then
			inst.Enabled = false
		elseif inst:IsA("GuiObject") then
			inst.Visible = false
		end
	end)
end

local function pin(inst)
	if not inst or pinned[inst] or inst == orbGui or inst == editGui then
		return
	end
	if macGui and (inst == macGui or inst:IsDescendantOf(macGui)) then
		return
	end
	if string.lower(inst.Name) == "robloxgui" or inst == CoreGui or inst == PlayerGui then
		return
	end
	pinned[inst] = true
	if inst:IsA("ScreenGui") then
		pinKind[inst] = "enabled"
	else
		pinKind[inst] = "visible"
	end
	Config.Hidden += 1
	forceHide(inst)
end

local function hideBuyHost(label)
	if not label or label:IsDescendantOf(orbGui) then
		return
	end
	if macGui and label:IsDescendantOf(macGui) then
		return
	end
	local node = label
	local card
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
	for _ = 1, 16 do
		if not node or not node.Parent then
			break
		end
		if node == PlayerGui or node == CoreGui or string.lower(node.Name) == "robloxgui" then
			break
		end
		if node:IsA("ScreenGui") then
			pin(node)
			return
		end
		if node:IsA("GuiObject") then
			if isPromptName(node.Name) then
				pin(node)
				return
			end
			local size = node.AbsoluteSize
			local full = size.X > vp.X * 0.92 and size.Y > vp.Y * 0.92
			if not full and size.X >= 140 and size.Y >= 80 then
				card = node
			end
		end
		node = node.Parent
	end
	if card then
		pin(card)
	end
end

local function blockStep()
	if not Config.BlockPrompts then
		for inst, kind in pairs(pinKind) do
			pcall(function()
				if kind == "enabled" then
					inst.Enabled = true
				else
					inst.Visible = true
				end
			end)
		end
		table.clear(pinned)
		table.clear(pinKind)
		return
	end
	for inst in pairs(pinned) do
		if inst.Parent then
			forceHide(inst)
		else
			pinned[inst] = nil
		end
	end
	pcall(function()
		for _, child in ipairs(CoreGui:GetChildren()) do
			if isPromptName(child.Name) then
				pin(child)
			end
			if child.Name == "RobloxGui" or child.Name == "RobloxPromptGui" then
				for _, sub in ipairs(child:GetChildren()) do
					if isPromptName(sub.Name) then
						pin(sub)
					end
				end
			end
		end
	end)
end

local knownNames = {
	"PurchasePrompt",
	"PurchasePromptApp",
	"RobloxPurchasePrompt",
	"ProductPurchase",
	"ProductPurchaseApp",
	"PromptOverlay",
}
local function robuxGuiName(name)
	local n = string.lower(name or "")
	return string.find(n, "purchase", 1, true)
		or string.find(n, "upsell", 1, true)
		or string.find(n, "devproduct", 1, true)
		or string.find(n, "productprompt", 1, true)
		or string.find(n, "buyprompt", 1, true)
end

local function deepBuy()
	local roots = { CoreGui }
	if typeof(gethui) == "function" then
		local ok, hidden = pcall(gethui)
		if ok and hidden then
			table.insert(roots, hidden)
		end
	end
	for _, root in ipairs(roots) do
		pcall(function()
			for _, name in ipairs(knownNames) do
				local inst = root:FindFirstChild(name, true)
				if inst then
					pin(inst)
				end
			end
			for _, inst in ipairs(root:GetDescendants()) do
				if (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox")) and isBuyText(inst.Text) then
					hideBuyHost(inst)
				end
			end
		end)
	end
	if Config.BlockRobuxGuis then
		pcall(function()
			for _, gui in ipairs(PlayerGui:GetChildren()) do
				if robuxGuiName(gui.Name) then
					pin(gui)
				end
			end
		end)
	end
end

infoL:Header({ Name = "Дамп" })
infoL:Paragraph({
	Header = "Полный снимок",
	Body = "Пишет все ремоуты, дерево ReplicatedStorage, мир до разумной глубины, промпты и PlayerGui. Кладёт ASCC/dump.txt и в буфер.",
})
infoL:Paragraph({
	Header = "Файлы на телефоне",
	Body = "Delta читает только свою папку Workspace и часто отвечает isfile = false даже на живой файл. Скачай maclib.txt с сайта и положи в Workspace (иконка папки в Delta), не в корень телефона. 04.webp туда же. Иконка ищется в Internals/Assets.",
})

local SKIP_CLASS = {
	UIPadding = true,
	UIListLayout = true,
	UICorner = true,
	UIStroke = true,
	UIGradient = true,
	UIAspectRatioConstraint = true,
	UITextSizeConstraint = true,
	UIGridLayout = true,
	Weld = true,
	WeldConstraint = true,
	Motor6D = true,
	Attachment = true,
	ParticleEmitter = true,
	Beam = true,
	Trail = true,
	Decal = true,
	Texture = true,
	Sound = true,
	Animation = true,
	Animator = true,
	Bone = true,
}

local function copyDump()
	local lines = {}
	local omitted = 0
	local function add(text)
		if #lines >= 14000 then
			omitted += 1
			return
		end
		lines[#lines + 1] = text
	end
	add("ASCC DUMP " .. VERSION)
	add("PlaceId: " .. tostring(game.PlaceId))
	add("PlaceVersion: " .. tostring(game.PlaceVersion))
	add("JobId: " .. tostring(game.JobId))
	local exec = "unknown"
	if typeof(identifyexecutor) == "function" then
		pcall(function()
			exec = identifyexecutor()
		end)
	end
	add("Executor: " .. tostring(exec))
	add("MacLib: " .. tostring(macPath))
	add("")
	add("-- Remotes --")
	local remoteCount = 0
	for _, inst in ipairs(ReplicatedStorage:GetDescendants()) do
		if inst:IsA("RemoteEvent") or inst:IsA("RemoteFunction") or inst:IsA("UnreliableRemoteEvent") then
			remoteCount += 1
			add(inst.ClassName .. " | " .. inst:GetFullName())
		end
	end
	add("remote total: " .. tostring(remoteCount))
	add("")
	add("-- ReplicatedStorage tree --")
	local function walk(node, depth, prefix)
		if depth > 7 then
			return
		end
		for _, child in ipairs(node:GetChildren()) do
			if not SKIP_CLASS[child.ClassName] then
				add(prefix .. child.ClassName .. " | " .. child.Name)
				if #child:GetChildren() > 0 and not child:IsA("BasePart") then
					walk(child, depth + 1, prefix .. "  ")
				end
			end
		end
	end
	walk(ReplicatedStorage, 0, "")
	add("")
	add("-- Workspace --")
	local function walkWorld(node, depth)
		if depth > 6 then
			return
		end
		for _, child in ipairs(node:GetChildren()) do
			local n = string.lower(child.Name)
			if n == "terrain" or n == "camera" then
				continue
			end
			if SKIP_CLASS[child.ClassName] then
				continue
			end
			if child:IsA("Model") and child:FindFirstChildOfClass("Humanoid") then
				add(string.rep("  ", depth) .. "Model | " .. child.Name .. " | character skipped")
				continue
			end
			if n == "characters" then
				add(string.rep("  ", depth) .. child.ClassName .. " | " .. child.Name .. " | skipped")
				continue
			end
			if child:IsA("BasePart") and depth > 3 and not nameMatch(child.Name) and not string.find(n, "boss", 1, true) and not string.find(n, "token", 1, true) then
				continue
			end
			add(string.rep("  ", depth) .. child.ClassName .. " | " .. child:GetFullName())
			if not child:IsA("BasePart") and not child:IsA("Accessory") then
				walkWorld(child, depth + 1)
			end
		end
	end
	for _, child in ipairs(workspace:GetChildren()) do
		if child.Name ~= "Terrain" and child.Name ~= "Camera" then
			add(child.ClassName .. " | " .. child.Name)
			if not child:IsA("Terrain") then
				walkWorld(child, 1)
			end
		end
	end
	add("")
	add("-- ProximityPrompts --")
	local promptCount = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("ProximityPrompt") then
			promptCount += 1
			add(inst:GetFullName() .. " | " .. tostring(inst.ActionText) .. " | " .. tostring(inst.ObjectText))
		end
	end
	add("prompt total: " .. tostring(promptCount))
	add("")
	add("-- token / boss / coin / grade --")
	local named = 0
	for _, inst in ipairs(workspace:GetDescendants()) do
		if SKIP_CLASS[inst.ClassName] then
			continue
		end
		local n = string.lower(inst.Name)
		if string.find(n, "token", 1, true) or string.find(n, "worldboss", 1, true) or string.find(n, "coin", 1, true) or string.find(n, "grade", 1, true) then
			named += 1
			if named <= 800 then
				add(inst.ClassName .. " | " .. inst:GetFullName())
			end
		end
	end
	add("named hits: " .. tostring(named))
	add("")
	add("-- CollectionService --")
	pcall(function()
		local cs = game:GetService("CollectionService")
		for _, tag in ipairs(cs:GetTags()) do
			local tagged = cs:GetTagged(tag)
			add("tag " .. tostring(tag) .. " | " .. tostring(#tagged))
			for i = 1, math.min(12, #tagged) do
				add("  " .. tagged[i].ClassName .. " | " .. tagged[i]:GetFullName())
			end
		end
	end)
	add("")
	add("-- PlayerGui --")
	local function walkGui(node, depth)
		if depth > 6 then
			return
		end
		for _, child in ipairs(node:GetChildren()) do
			if not SKIP_CLASS[child.ClassName] then
				local extra = ""
				if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
					local text = tostring(child.Text or "")
					if #text > 80 then
						text = string.sub(text, 1, 80)
					end
					if text ~= "" then
						extra = " | " .. text
					end
				end
				add(string.rep("  ", depth) .. child.ClassName .. " | " .. child.Name .. extra)
				walkGui(child, depth + 1)
			end
		end
	end
	for _, gui in ipairs(PlayerGui:GetChildren()) do
		add(gui.ClassName .. " | " .. gui.Name)
		walkGui(gui, 1)
	end
	if omitted > 0 then
		add("")
		add("truncated lines: " .. tostring(omitted))
	end
	local text = table.concat(lines, "\n")
	if typeof(writefile) == "function" then
		pcall(writefile, "ASCC/dump.txt", text)
	end
	local copied = false
	if typeof(setclipboard) == "function" then
		copied = pcall(setclipboard, text)
	end
	print(text)
	notify((copied and "Дамп в буфере. " or "Дамп в консоли. ") .. tostring(#lines) .. " строк, ремоутов " .. tostring(remoteCount))
end

infoL:Button({
	Name = "Снять большой дамп",
	Callback = function()
		task.spawn(copyDump)
	end,
})
infoL:Button({
	Name = "Выгрузить скрипт",
	Callback = function()
		if G.ASCC_STOP then
			G.ASCC_STOP()
		end
	end,
})
infoL:Label({ Text = "Place " .. tostring(PLACE_ID) })

local stopping = false
local function shutdown()
	if stopping then
		return
	end
	stopping = true
	alive = false
	Config.AutoTokens = false
	Config.AutoMoney = false
	Config.BlockPrompts = false
	Config.BossAttack = false
	Config.BossJoin = false
	Config.Fly = false
	Config.God = false
	Config.AutoReroll = false
	Config.AutoBuy = false
	Config.BuyOpen = false
	moveLock = false
	moveCF = nil
	clearFlyMovers()
	releaseBody()
	setNoclip(false)
	pcall(function()
		RunService:UnbindFromRenderStep("ASCCBuyBlock")
	end)
	pcall(function()
		RunService:UnbindFromRenderStep("ASCCMove")
	end)
	if editGui then
		editGui:Destroy()
	end
	if phonGui then
		phonGui:Destroy()
	end
	if bootGui then
		bootGui:Destroy()
		bootGui = nil
	end
	if orbGui then
		orbGui:Destroy()
	end
	pcall(function()
		Window:Unload()
	end)
end
G.ASCC_STOP = shutdown
pcall(function()
	Window.onUnloaded(shutdown)
end)

boot("хуки")
local hooksOk, hooksErr = pcall(installHooks)
if not hooksOk then
	warn("[Loli internal] хуки: " .. tostring(hooksErr))
	boot("хуки: " .. tostring(hooksErr))
end
hookTokenRemotes()
hookBoss()
pcall(function()
	local ready = remote("GradeTokenClientReady")
	if ready and ready:IsA("RemoteEvent") then
		ready:FireServer()
	end
end)
pcall(function()
	CoreGui.DescendantAdded:Connect(function(inst)
		if not alive or not Config.BlockPrompts then
			return
		end
		if isPromptName(inst.Name) then
			pin(inst)
		end
		if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
			if isBuyText(inst.Text) then
				hideBuyHost(inst)
			end
			inst:GetPropertyChangedSignal("Text"):Connect(function()
				if alive and Config.BlockPrompts and isBuyText(inst.Text) then
					hideBuyHost(inst)
				end
			end)
		end
	end)
end)

pcall(function()
	RunService:BindToRenderStep("ASCCBuyBlock", Enum.RenderPriority.Last.Value, blockStep)
end)

LocalPlayer.Idled:Connect(function()
	if not Config.AntiAFK or not alive then
		return
	end
	pcall(function()
		VirtualUser:Button2Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
		task.wait(1)
		VirtualUser:Button2Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
	end)
end)

LocalPlayer.CharacterAdded:Connect(function()
	moveLock = false
	moveCF = nil
	holdCount = 0
	setNoclip(false)
	clearFlyMovers()
	task.wait(0.4)
	applySpeed()
	if Config.Fly then
		setFly(true)
	end
	if Config.God then
		setGod(true)
	end
end)

RunService.Heartbeat:Connect(function()
	if not alive then
		return
	end
	if Config.WalkOn then
		applySpeed()
	end
	if Config.God then
		local hum = getHumanoid()
		if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
			pcall(function()
				hum.Health = hum.MaxHealth
			end)
		end
	end
	if Config.Fly then
		flyTick()
	elseif not moveLock and holdCount <= 0 then
		local hrp = getHRP()
		local hum = getHumanoid()
		if hrp and hrp.Anchored then
			hrp.Anchored = false
		end
		if hum and hum.PlatformStand then
			hum.PlatformStand = false
			pcall(function()
				hum:ChangeState(Enum.HumanoidStateType.Running)
			end)
		end
	end
end)

task.spawn(function()
	while alive do
		if Config.AutoReroll then
			pcall(rerollPacks)
			RunService.Heartbeat:Wait()
		else
			task.wait(0.4)
		end
	end
end)

task.spawn(function()
	while alive do
		if packList then
			pcall(rebuildPacks)
		end
		task.wait(1)
	end
end)

task.spawn(function()
	while alive do
		if Config.AutoBuy then
			pcall(buyCashPacks)
		end
		if Config.BuyOpen then
			pcall(openPacks, true, true)
		end
		local pause = tonumber(Config.BuyPause) or 0
		if Config.AutoBuy or Config.BuyOpen then
			if pause <= 0 then
				RunService.Heartbeat:Wait()
			else
				task.wait(pause)
			end
		else
			task.wait(0.35)
		end
	end
end)

task.spawn(function()
	while alive do
		if Config.AutoMoney then
			pcall(collectMoney)
			task.wait(1)
		else
			task.wait(0.25)
		end
	end
end)

task.spawn(function()
	while alive do
		if Config.AutoTokens then
			local grabbed = false
			pcall(function()
				grabbed = oneToken()
			end)
			if grabbed then
				task.wait(math.max(1, tonumber(Config.TokenInterval) or 1))
			else
				task.wait(0.35)
			end
		else
			task.wait(0.25)
		end
	end
end)

task.spawn(function()
	while alive do
		if Config.BossAttack then
			pcall(bossTick)
			task.wait(0.05)
		elseif Config.BossJoin then
			pcall(bossTick)
			task.wait(0.2)
		else
			task.wait(0.3)
		end
	end
end)

task.spawn(function()
	while alive do
		if Config.BlockPrompts then
			pcall(deepBuy)
		end
		task.wait(0.12)
	end
end)

task.spawn(function()
	local blink = 0
	while alive do
		local dt = task.wait(0.03)
		if snowLayer then
			snowLayer.Visible = look.snow and menuOpen
			if look.snow and menuOpen then
				for _, flake in ipairs(flakes) do
					flake.y = flake.y + flake.speed * dt
					flake.x = flake.x + flake.drift * dt
					if flake.y > 1.08 then
						flake.y = -0.06
						flake.x = math.random()
					end
					if flake.x < -0.05 then
						flake.x = 1
					elseif flake.x > 1.05 then
						flake.x = 0
					end
					flake.gui.Position = UDim2.fromScale(flake.x, flake.y)
				end
			end
		end
		blink = blink + dt
		local phase = math.floor(os.clock() * 1.4)
		if garlandWire then
			garlandWire.Visible = look.garland and menuOpen
		end
		for index, bulb in ipairs(bulbs) do
			bulb.Visible = look.garland and menuOpen
			if look.garland and blink > 0.35 then
				local color = GARLAND[((index + phase) % #GARLAND) + 1]
				bulb.BackgroundColor3 = color
				bulb.BackgroundTransparency = 0
				local glow = bulb:FindFirstChild("Glow")
				if glow then
					glow.BackgroundColor3 = color
					glow.BackgroundTransparency = ((index + phase) % 3 == 0) and 0.45 or 0.72
				end
			end
		end
		if blink > 0.4 then
			blink = 0
		end
	end
end)

task.defer(function()
	if not macBase or not macBase.Parent then
		bindWindow()
	end
	applyTheme(look.theme)
	pcall(function()
		pickOrbImage()
		if iconImage and orb then
			orb.Image = iconImage
			orb.BackgroundTransparency = 1
			local mark = orb:FindFirstChild("Mark")
			if mark then
				mark:Destroy()
			end
		end
	end)
	notify(noteAsset("bg", bgStatus, bgFrom))
	if iconStatus ~= "ok" then
		notify(noteAsset("icon", iconStatus, iconFrom))
	end
	if #points > 0 then
		notify("Точки из config.json: " .. tostring(#points))
	end
end)

if game.PlaceId ~= PLACE_ID then
	notify("Другой PlaceId. Сними дамп во вкладке Инфо.")
else
	notify("Loli internal " .. VERSION .. " · " .. Config.HookState)
end


pcall(function()
	tabMain:Select()
end)

print("[Loli internal " .. VERSION .. "] loaded")
if hooksOk then
	boot("готово")
	task.delay(2.5, function()
		if bootGui then
			bootGui:Destroy()
			bootGui = nil
		end
	end)
end
