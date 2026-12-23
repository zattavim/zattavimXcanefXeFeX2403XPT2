if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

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

if typeof(Env.TargetViewCleanup) == "function" then
	pcall(Env.TargetViewCleanup)
end

local function getGuiParent(): Instance
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and typeof(hui) == "Instance" then
			return hui
		end
	end

	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		return playerGui
	end

	local okCore, resCore = pcall(function()
		return CoreGui
	end)
	if okCore and resCore then
		return resCore
	end

	return localPlayer:WaitForChild("PlayerGui")
end

local guiParent = getGuiParent()
local existingGui = guiParent:FindFirstChild("TargetViewGui")
if existingGui then
	existingGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TargetViewGui"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = guiParent

local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.fromOffset(250, 196)
mainFrame.Position = UDim2.new(0.5, -125, 0.08, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(48, 50, 54)
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim2.new(0, 10)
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
headerCorner.CornerRadius = UDim2.new(0, 10)
headerCorner.Parent = header

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -44, 1, 0)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = "Hedef İzleme"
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
toggleCorner.CornerRadius = UDim2.new(0, 6)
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
tbCorner.CornerRadius = UDim2.new(0, 6)
tbCorner.Parent = targetBox

local viewBtn = Instance.new("TextButton")
viewBtn.Size = UDim2.new(1, -20, 0, 36)
viewBtn.Position = UDim2.fromOffset(10, 54)
viewBtn.BackgroundColor3 = Color3.fromRGB(84, 88, 96)
viewBtn.TextColor3 = Color3.fromRGB(245, 245, 245)
viewBtn.Text = "View: Kapalı"
viewBtn.Font = Enum.Font.GothamBold
viewBtn.TextSize = 13
viewBtn.Parent = content

local vbCorner = Instance.new("UICorner")
vbCorner.CornerRadius = UDim2.new(0, 6)
vbCorner.Parent = viewBtn

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -20, 0, 56)
statusLabel.Position = UDim2.fromOffset(10, 98)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Hazır. (LoopKill sunucu yetkisi gerektirir)"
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
	mainFrame.Size = isMinimized and UDim2.fromOffset(250, 34) or UDim2.fromOffset(250, 196)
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

local dragConn = UserInputService.InputChanged:Connect(function(input: InputObject)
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

local function cleanup()
	stopViewing(nil)
	if dragConn then
		dragConn:Disconnect()
		dragConn = nil
	end
	if screenGui then
		screenGui:Destroy()
	end
end

Env.TargetViewCleanup = cleanup
print("TargetViewGui yüklendi.")
