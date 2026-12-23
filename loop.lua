if not game:IsLoaded() then
    game.Loaded:Wait()
end

local Services = {}
local Config = {}
local State = {}
local Connections = {}
local RuntimeCache = {}
local Constants = {}
local Helpers = {}
local Core = {}
local UI = {}
local SessionToken = {}

do
    local envTable = nil
    if typeof(getgenv) == "function" then
        local okEnv, resEnv = pcall(getgenv)
        if okEnv and type(resEnv) == "table" then
            envTable = resEnv
        end
    end
    RuntimeCache.Env = envTable or {}

    -- Roblox Servisleri
    Services.Players = game:GetService("Players")
    while not Services.Players.LocalPlayer do
        Services.Players.PlayerAdded:Wait()
    end
    Services.LocalPlayer = Services.Players.LocalPlayer

    if typeof(RuntimeCache.Env.GuardCleanup) == "function" then
        pcall(RuntimeCache.Env.GuardCleanup)
    end

    State.SessionToken = SessionToken
    State.IsDisposed = false

    local function earlyCleanup()
        if type(Core.Cleanup) == "function" then
            Core.Cleanup()
        else
            State.IsDisposed = true
            State.SessionToken = nil
            RuntimeCache.Env._AIOrchestratorToken = nil
            if RuntimeCache.Env.GuardCleanup == earlyCleanup then
                RuntimeCache.Env.GuardCleanup = nil
            end
            RuntimeCache.EarlyCleanupFn = nil
        end
    end
    RuntimeCache.EarlyCleanupFn = earlyCleanup
    RuntimeCache.Env.GuardCleanup = earlyCleanup

    -- Diğer Roblox Servisleri
    Services.Workspace = game:GetService("Workspace")
    Services.TweenService = game:GetService("TweenService")
    Services.RunService = game:GetService("RunService")
    Services.UserInputService = game:GetService("UserInputService")
    Services.StarterGui = game:GetService("StarterGui")

    -- Çalışma Zamanı Önbellekleri
    RuntimeCache.PromptCache = {}
    RuntimeCache.OvenEffectCache = {}
    RuntimeCache.CharacterParts = {}
    RuntimeCache.NoclipSaved = {}
    RuntimeCache.PlayerIndicators = {}
    RuntimeCache.NormalizedCache = setmetatable({}, { __mode = "k" })

    -- Başlangıç Görev Bayrakları (Executor Env Uyumluluğu)
    RuntimeCache.Env.AutoGuardExecute = false
    RuntimeCache.Env.AutoGuardClean = false
    RuntimeCache.Env.AutoGuardBurn = false
    RuntimeCache.Env.AutoKitchen = false



local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
local StarterPlayerScripts = StarterPlayer:WaitForChild("StarterPlayerScripts")

-- Eski kopyalar varsa temizle
local oldServer = ServerScriptService:FindFirstChild("LoopKillServer")
if oldServer then oldServer:Destroy() end
local oldClient = StarterPlayerScripts:FindFirstChild("LoopKillClient")
if oldClient then oldClient:Destroy() end

--------------------------------------------------------------------
-- 1. SUNUCU SCRIPTI
--------------------------------------------------------------------
local serverScript = Instance.new("Script")
serverScript.Name = "LoopKillServer"
serverScript.Source = [==[
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Sadece belirli kişilerin kullanmasını isterseniz UserId ekleyin.
-- Boş bırakırsanız oyundaki herkes kullanabilir.
local ADMIN_USER_IDS: { [number]: boolean } = {
	-- [12345678] = true,
}

local function isAuthorized(player: Player): boolean
	if next(ADMIN_USER_IDS) == nil then
		return true
	end
	return ADMIN_USER_IDS[player.UserId] == true
end

local REMOTE_NAME = "LoopKillSystemEvent"
local remoteEvent = ReplicatedStorage:FindFirstChild(REMOTE_NAME) :: RemoteEvent?
if not remoteEvent then
	remoteEvent = Instance.new("RemoteEvent")
	remoteEvent.Name = REMOTE_NAME
	remoteEvent.Parent = ReplicatedStorage
end

type LoopData = {
	remaining: number,
	total: number,
	requester: Player,
	charConn: RBXScriptConnection?,
}

local activeLoops: { [number]: LoopData } = {}

local function stopLoopForTarget(targetUserId: number, reason: string?)
	local data = activeLoops[targetUserId]
	if not data then
		return
	end

	if data.charConn then
		data.charConn:Disconnect()
		data.charConn = nil
	end

	local requester = data.requester
	activeLoops[targetUserId] = nil

	if reason and requester and requester.Parent == Players then
		remoteEvent:FireClient(requester, "Status", reason)
	end
end

local function killCharacter(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = 0
	end
end

local function findTargetPlayer(query: string): Player?
	local cleaned = string.lower(string.gsub(query, "^%s*(.-)%s*$", "%1"))
	if cleaned == "" then
		return nil
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if string.lower(p.Name) == cleaned or string.lower(p.DisplayName) == cleaned then
			return p
		end
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if string.find(string.lower(p.Name), cleaned, 1, true)
			or string.find(string.lower(p.DisplayName), cleaned, 1, true)
		then
			return p
		end
	end

	return nil
end

local function startLoop(requester: Player, targetQuery: string, count: number)
	if not isAuthorized(requester) then
		remoteEvent:FireClient(requester, "Status", "Yetkiniz yok.")
		return
	end

	local target = findTargetPlayer(targetQuery)
	if not target then
		remoteEvent:FireClient(requester, "Status", "Oyuncu bulunamadı: " .. targetQuery)
		return
	end

	local clampedCount = math.clamp(math.floor(count), 1, 99)
	local targetUserId = target.UserId

	stopLoopForTarget(targetUserId, nil)

	local loopData: LoopData = {
		remaining = clampedCount,
		total = clampedCount,
		requester = requester,
		charConn = nil,
	}
	activeLoops[targetUserId] = loopData

	local function executeDeathStep(character: Model)
		local currentData = activeLoops[targetUserId]
		if not currentData then
			return
		end

		if currentData.remaining <= 0 then
			stopLoopForTarget(targetUserId, string.format("%s döngüsü bitti (%d/%d).", target.Name, currentData.total, currentData.total))
			return
		end

		local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
		if not humanoid or not activeLoops[targetUserId] then
			return
		end

		task.wait(0.25)
		if not activeLoops[targetUserId] then
			return
		end

		currentData.remaining -= 1
		local doneCount = currentData.total - currentData.remaining
		killCharacter(character)

		if requester and requester.Parent == Players then
			remoteEvent:FireClient(
				requester,
				"Status",
				string.format("%s öldürüldü (%d/%d).", target.Name, doneCount, currentData.total)
			)
		end

		if currentData.remaining <= 0 then
			stopLoopForTarget(
				targetUserId,
				string.format("%s döngüsü tamamlandı (%d/%d).", target.Name, currentData.total, currentData.total)
			)
		end
	end

	loopData.charConn = target.CharacterAdded:Connect(function(newCharacter)
		executeDeathStep(newCharacter)
	end)

	if target.Character then
		task.spawn(executeDeathStep, target.Character)
	else
		remoteEvent:FireClient(requester, "Status", target.Name .. " doğduğunda başlayacak...")
	end
end

remoteEvent.OnServerEvent:Connect(function(player: Player, action: any, arg1: any, arg2: any)
	if action == "StartLoop" and typeof(arg1) == "string" and typeof(arg2) == "number" then
		startLoop(player, arg1, arg2)
	elseif action == "StopLoop" and typeof(arg1) == "string" then
		local target = findTargetPlayer(arg1)
		if target then
			stopLoopForTarget(target.UserId, target.Name .. " için döngü durduruldu.")
		else
			remoteEvent:FireClient(player, "Status", "Durdurulacak aktif hedef yok.")
		end
	end
end)

Players.PlayerRemoving:Connect(function(player: Player)
	if activeLoops[player.UserId] then
		stopLoopForTarget(player.UserId, player.Name .. " oyundan ayrıldı, döngü bitti.")
	end
end)
]==]
serverScript.Parent = ServerScriptService

--------------------------------------------------------------------
-- 2. MOBİL UYUMLU GRİ ARAYÜZ & VIEW İSTEMCİ SCRIPTI
--------------------------------------------------------------------
local clientScript = Instance.new("LocalScript")
clientScript.Name = "LoopKillClient"
clientScript.Source = [==[
--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
local remoteEvent = ReplicatedStorage:WaitForChild("LoopKillSystemEvent") :: RemoteEvent

local existingGui = playerGui:FindFirstChild("TargetLoopGui")
if existingGui then
	existingGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TargetLoopGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.fromOffset(250, 248)
mainFrame.Position = UDim2.new(0.5, -125, 0.08, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(48, 50, 54)
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = mainFrame

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(92, 96, 104)
mainStroke.Thickness = 1.5
mainStroke.Parent = mainFrame

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 34)
header.BackgroundColor3 = Color3.fromRGB(36, 38, 42)
header.BorderSizePixel = 0
header.Parent = mainFrame

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 10)
headerCorner.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -44, 1, 0)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = "Hedef Kontrol"
title.TextColor3 = Color3.fromRGB(230, 232, 236)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "ToggleButton"
toggleBtn.Size = UDim2.fromOffset(28, 24)
toggleBtn.Position = UDim2.new(1, -34, 0.5, -12)
toggleBtn.BackgroundColor3 = Color3.fromRGB(68, 71, 78)
toggleBtn.TextColor3 = Color3.fromRGB(235, 237, 240)
toggleBtn.Text = "—"
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 14
toggleBtn.Parent = header

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 6)
toggleCorner.Parent = toggleBtn

local content = Instance.new("Frame")
content.Name = "Content"
content.Size = UDim2.new(1, 0, 1, -34)
content.Position = UDim2.fromOffset(0, 34)
content.BackgroundTransparency = 1
content.Parent = mainFrame

local targetBox = Instance.new("TextBox")
targetBox.Size = UDim2.new(1, -20, 0, 34)
targetBox.Position = UDim2.fromOffset(10, 10)
targetBox.BackgroundColor3 = Color3.fromRGB(66, 69, 75)
targetBox.TextColor3 = Color3.fromRGB(245, 245, 245)
targetBox.PlaceholderText = "Username veya DisplayName"
targetBox.PlaceholderColor3 = Color3.fromRGB(165, 169, 176)
targetBox.Text = ""
targetBox.ClearTextOnFocus = false
targetBox.Font = Enum.Font.Gotham
targetBox.TextSize = 13
targetBox.Parent = content

local tbCorner = Instance.new("UICorner")
tbCorner.CornerRadius = UDim.new(0, 6)
tbCorner.Parent = targetBox

local countBox = Instance.new("TextBox")
countBox.Size = UDim2.new(1, -20, 0, 34)
countBox.Position = UDim2.fromOffset(10, 52)
countBox.BackgroundColor3 = Color3.fromRGB(66, 69, 75)
countBox.TextColor3 = Color3.fromRGB(245, 245, 245)
countBox.PlaceholderText = "Döngü sayısı (1 - 99)"
countBox.PlaceholderColor3 = Color3.fromRGB(165, 169, 176)
countBox.Text = "5"
countBox.ClearTextOnFocus = false
countBox.Font = Enum.Font.Gotham
countBox.TextSize = 13
countBox.Parent = content

local cbCorner = Instance.new("UICorner")
cbCorner.CornerRadius = UDim.new(0, 6)
cbCorner.Parent = countBox

local startBtn = Instance.new("TextButton")
startBtn.Size = UDim2.new(0.5, -13, 0, 36)
startBtn.Position = UDim2.fromOffset(10, 94)
startBtn.BackgroundColor3 = Color3.fromRGB(108, 112, 120)
startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
startBtn.Text = "Başlat"
startBtn.Font = Enum.Font.GothamBold
startBtn.TextSize = 13
startBtn.Parent = content

local sbCorner = Instance.new("UICorner")
sbCorner.CornerRadius = UDim.new(0, 6)
sbCorner.Parent = startBtn

local stopBtn = Instance.new("TextButton")
stopBtn.Size = UDim2.new(0.5, -13, 0, 36)
stopBtn.Position = UDim2.new(0.5, 3, 0, 94)
stopBtn.BackgroundColor3 = Color3.fromRGB(76, 80, 88)
stopBtn.TextColor3 = Color3.fromRGB(235, 235, 235)
stopBtn.Text = "Durdur"
stopBtn.Font = Enum.Font.GothamBold
stopBtn.TextSize = 13
stopBtn.Parent = content

local stCorner = Instance.new("UICorner")
stCorner.CornerRadius = UDim.new(0, 6)
stCorner.Parent = stopBtn

local viewBtn = Instance.new("TextButton")
viewBtn.Size = UDim2.new(1, -20, 0, 34)
viewBtn.Position = UDim2.fromOffset(10, 138)
viewBtn.BackgroundColor3 = Color3.fromRGB(84, 88, 96)
viewBtn.TextColor3 = Color3.fromRGB(245, 245, 245)
viewBtn.Text = "View: Kapalı"
viewBtn.Font = Enum.Font.GothamBold
viewBtn.TextSize = 13
viewBtn.Parent = content

local vbCorner = Instance.new("UICorner")
vbCorner.CornerRadius = UDim.new(0, 6)
vbCorner.Parent = viewBtn

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 0, 34)
statusLabel.Position = UDim2.fromOffset(10, 178)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Hazır."
statusLabel.TextColor3 = Color3.fromRGB(195, 199, 206)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Parent = content

local isMinimized = false
toggleBtn.Activated:Connect(function()
	isMinimized = not isMinimized
	content.Visible = not isMinimized
	mainFrame.Size = isMinimized and UDim2.fromOffset(250, 34) or UDim2.fromOffset(250, 248)
	toggleBtn.Text = isMinimized and "+" or "—"
end)

local dragging = false
local dragStart: Vector3? = nil
local startPos: UDim2? = nil

header.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position

		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject)
	if not dragging or not dragStart or not startPos then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + delta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + delta.Y
		)
	end
end)

local isViewing = false
local viewedPlayer: Player? = nil
local viewCharConn: RBXScriptConnection? = nil
local viewRemovingConn: RBXScriptConnection? = nil

local function findPlayer(query: string): Player?
	local cleaned = string.lower(string.gsub(query, "^%s*(.-)%s*$", "%1"))
	if cleaned == "" then
		return nil
	end

	for _, p in ipairs(Players:GetPlayers()) do
		if string.lower(p.Name) == cleaned or string.lower(p.DisplayName) == cleaned then
			return p
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if string.find(string.lower(p.Name), cleaned, 1, true)
			or string.find(string.lower(p.DisplayName), cleaned, 1, true)
		then
			return p
		end
	end
	return nil
end

local function stopViewing(reason: string?)
	isViewing = false
	viewedPlayer = nil

	if viewCharConn then
		viewCharConn:Disconnect()
		viewCharConn = nil
	end
	if viewRemovingConn then
		viewRemovingConn:Disconnect()
		viewRemovingConn = nil
	end

	local camera = workspace.CurrentCamera
	local myChar = localPlayer.Character
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if camera and myHum then
		camera.CameraSubject = myHum
	end

	viewBtn.Text = "View: Kapalı"
	viewBtn.BackgroundColor3 = Color3.fromRGB(84, 88, 96)
	if reason then
		statusLabel.Text = reason
	end
end

local function startViewing(target: Player)
	stopViewing(nil)
	isViewing = true
	viewedPlayer = target

	local function attachCamera(char: Model)
		local hum = char:WaitForChild("Humanoid", 5) :: Humanoid?
		local camera = workspace.CurrentCamera
		if hum and camera and isViewing and viewedPlayer == target then
			camera.CameraSubject = hum
		end
	end

	if target.Character then
		task.spawn(attachCamera, target.Character)
	end

	viewCharConn = target.CharacterAdded:Connect(attachCamera)
	viewRemovingConn = Players.PlayerRemoving:Connect(function(p)
		if p == target then
			stopViewing(target.Name .. " ayrıldı, izleme kapatıldı.")
		end
	end)

	viewBtn.Text = "View: Açık (" .. target.Name .. ")"
	viewBtn.BackgroundColor3 = Color3.fromRGB(132, 138, 148)
	statusLabel.Text = target.Name .. " izleniyor..."
end

startBtn.Activated:Connect(function()
	local query = targetBox.Text
	local num = tonumber(countBox.Text)

	if not num or num < 1 or num > 99 then
		statusLabel.Text = "1 ile 99 arasında geçerli bir sayı girin."
		return
	end

	if query == "" then
		statusLabel.Text = "Hedef oyuncunun adını girin."
		return
	end

	remoteEvent:FireServer("StartLoop", query, math.floor(num))
end)

stopBtn.Activated:Connect(function()
	if targetBox.Text ~= "" then
		remoteEvent:FireServer("StopLoop", targetBox.Text)
	end
end)

viewBtn.Activated:Connect(function()
	if isViewing then
		stopViewing("İzleme kapatıldı.")
	else
		local target = findPlayer(targetBox.Text)
		if target then
			startViewing(target)
		else
			statusLabel.Text = "İzlenecek oyuncu bulunamadı."
		end
	end
end)

remoteEvent.OnClientEvent:Connect(function(action: any, message: any)
	if action == "Status" and typeof(message) == "string" then
		statusLabel.Text = message
	end
end)
]==]
clientScript.Parent = StarterPlayerScripts

print("Kurulum tamamlandı: LoopKillServer ve LoopKillClient eklendi.")
