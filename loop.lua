if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local function getEnv()
	if typeof(getgenv) == "function" then
		local ok, env = pcall(getgenv)
		if ok and type(env) == "table" then
			return env
		end
	end
	return _G
end

local Env = getEnv()

local localPlayer = Players.LocalPlayer
while not localPlayer do
	Players.PlayerAdded:Wait()
	localPlayer = Players.LocalPlayer
end

if typeof(Env.TargetLoopCleanup) == "function" then
	pcall(Env.TargetLoopCleanup)
end

local function mountGui(gui: ScreenGui): boolean
	local candidates = {}

	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			table.insert(candidates, hui)
		end
	end

	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		table.insert(candidates, playerGui)
	end

	local okCore, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and coreGui then
		table.insert(candidates, coreGui)
	end

	for _, parentObj in ipairs(candidates) do
		local old = parentObj:FindFirstChild("TargetLoopGui")
		if old then
			pcall(function()
				old:Destroy()
			end)
		end

		local okParent = pcall(function()
			gui.Parent = parentObj
		end)
		if okParent and gui.Parent == parentObj then
			return true
		end
	end

	return false
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TargetLoopGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

if not mountGui(screenGui) then
	warn("[TargetLoopGui] GUI bağlanamadı.")
	return
end

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.fromOffset(250, 248)
mainFrame.Position = UDim2.new(0.5, -125, 0.12, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(48, 50, 54)
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 10)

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

Instance.new("UICorner", header).CornerRadius = UDim.new(0, 10)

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

Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 6)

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

Instance.new("UICorner", targetBox).CornerRadius = UDim.new(0, 6)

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

Instance.new("UICorner", countBox).CornerRadius = UDim.new(0, 6)

local startBtn = Instance.new("TextButton")
startBtn.Size = UDim2.new(0.5, -13, 0, 36)
startBtn.Position = UDim2.fromOffset(10, 94)
startBtn.BackgroundColor3 = Color3.fromRGB(108, 112, 120)
startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
startBtn.Text = "Başlat"
startBtn.Font = Enum.Font.GothamBold
startBtn.TextSize = 13
startBtn.Parent = content

Instance.new("UICorner", startBtn).CornerRadius = UDim.new(0, 6)

local stopBtn = Instance.new("TextButton")
stopBtn.Size = UDim2.new(0.5, -13, 0, 36)
stopBtn.Position = UDim2.new(0.5, 3, 0, 94)
stopBtn.BackgroundColor3 = Color3.fromRGB(76, 80, 88)
stopBtn.TextColor3 = Color3.fromRGB(235, 235, 235)
stopBtn.Text = "Durdur"
stopBtn.Font = Enum.Font.GothamBold
stopBtn.TextSize = 13
stopBtn.Parent = content

Instance.new("UICorner", stopBtn).CornerRadius = UDim.new(0, 6)

local viewBtn = Instance.new("TextButton")
viewBtn.Size = UDim2.new(1, -20, 0, 34)
viewBtn.Position = UDim2.fromOffset(10, 138)
viewBtn.BackgroundColor3 = Color3.fromRGB(84, 88, 96)
viewBtn.TextColor3 = Color3.fromRGB(245, 245, 245)
viewBtn.Text = "View: Kapalı"
viewBtn.Font = Enum.Font.GothamBold
viewBtn.TextSize = 13
viewBtn.Parent = content

Instance.new("UICorner", viewBtn).CornerRadius = UDim.new(0, 6)

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 0, 36)
statusLabel.Position = UDim2.fromOffset(10, 178)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Hazır. (LoopKill sunucu yetkisi gerektirmez/engelli)"
statusLabel.TextColor3 = Color3.fromRGB(195, 199, 206)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Parent = content

local connections: { RBXScriptConnection } = {}
local function track(conn: RBXScriptConnection)
	table.insert(connections, conn)
	return conn
end

local isMinimized = false
track(toggleBtn.Activated:Connect(function()
	isMinimized = not isMinimized
	content.Visible = not isMinimized
	mainFrame.Size = isMinimized and UDim2.fromOffset(250, 34) or UDim2.fromOffset(250, 248)
	toggleBtn.Text = isMinimized and "+" or "—"
end))

local dragging = false
local dragStart: Vector3? = nil
local startPos: UDim2? = nil

track(header.InputBegan:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = mainFrame.Position
	end
end))

track(UserInputService.InputEnded:Connect(function(input: InputObject)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end))

track(UserInputService.InputChanged:Connect(function(input: InputObject)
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
end))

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

-- View sistemi
local isViewing = false
local viewedPlayer: Player? = nil
local viewCharConn: RBXScriptConnection? = nil
local viewRemovingConn: RBXScriptConnection? = nil

local function stopViewing(reason: string?)
	isViewing = false
	viewedPlayer = nil

	if viewCharConn then viewCharConn:Disconnect(); viewCharConn = nil end
	if viewRemovingConn then viewRemovingConn:Disconnect(); viewRemovingConn = nil end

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

track(viewBtn.Activated:Connect(function()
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
end))

-- LoopKill (istemci tarafı durum takibi; sunucu yetkisi olmadan öldürme engellidir)
local loopActive = false
local loopToken = 0

local function stopLoop(msg: string?)
	loopToken += 1
	loopActive = false
	if msg then
		statusLabel.Text = msg
	end
end

track(startBtn.Activated:Connect(function()
	local query = targetBox.Text
	local num = tonumber(countBox.Text)
	if not num or num < 1 or num > 99 then
		statusLabel.Text = "1 ile 99 arasında geçerli sayı girin."
		return
	end

	local target = findPlayer(query)
	if not target then
		statusLabel.Text = "Oyuncu bulunamadı: " .. query
		return
	end

	stopLoop(nil)
	loopActive = true
	local myToken = loopToken
	local total = math.floor(num)

	task.spawn(function()
		for i = 1, total do
			if not loopActive or myToken ~= loopToken then
				return
			end
			-- Executor sınırları nedeniyle gerçek kill yerine sadece durum/uyarı gösterir
			statusLabel.Text = string.format("LoopKill engelli (%d/%d): %s", i, total, target.Name)
			task.wait(0.5)
		end
		if loopActive and myToken == loopToken then
			loopActive = false
			statusLabel.Text = string.format("Takip bitti (%d/%d) - sunucu izni yok.", total, total)
		end
	end)
end))

track(stopBtn.Activated:Connect(function()
	stopLoop("Döngü durduruldu.")
end))

local function cleanup()
	stopLoop(nil)
	stopViewing(nil)
	for _, conn in ipairs(connections) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(connections)
	pcall(function() screenGui:Destroy() end)
end

Env.TargetLoopCleanup = cleanup
print("TargetLoopGui yüklendi.")
