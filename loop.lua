--!strict
-- Bu scripti ServerScriptService içine normal bir Script olarak ekleyin.
-- RemoteEvent, GUI ve LocalScript bileşenlerini oyun başladığında otomatik oluşturur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

--------------------------------------------------------------------
-- 1. YAPILANDIRMA VE REMOTE EVENT KURULUMU
--------------------------------------------------------------------
-- Eğer sadece belirli kişilerin (Admin) kullanmasını istiyorsanız
-- aşağıdaki tabloya UserId ekleyin. Boş bırakılırsa herkes kullanabilir.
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

--------------------------------------------------------------------
-- 2. SUNUCU TARAFLI DÖNGÜ (LOOP KILL) YÖNETİMİ
--------------------------------------------------------------------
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

	if requester and requester.Parent == Players then
		remoteEvent:FireClient(requester, "Status", reason or "Döngü sonlandırıldı.")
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

	-- Önce tam eşleşme (Name veya DisplayName)
	for _, p in ipairs(Players:GetPlayers()) do
		if string.lower(p.Name) == cleaned or string.lower(p.DisplayName) == cleaned then
			return p
		end
	end

	-- Bulunamazsa kısmi eşleşme (başlangıç/içerik)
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
		remoteEvent:FireClient(requester, "Status", "Bu işlem için yetkiniz yok.")
		return
	end

	local target = findTargetPlayer(targetQuery)
	if not target then
		remoteEvent:FireClient(requester, "Status", "Oyuncu bulunamadı: " .. targetQuery)
		return
	end

	local clampedCount = math.clamp(math.floor(count), 1, 99)
	local targetUserId = target.UserId

	-- Varsa önceki döngüyü temizle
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
			stopLoopForTarget(targetUserId, "Döngü tamamlandı (" .. currentData.total .. "/" .. currentData.total .. ").")
			return
		end

		-- Karakterin Humanoid bileşeninin yüklenmesini bekle
		local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
		if not humanoid or not activeLoops[targetUserId] then
			return
		end

		task.wait(0.25) -- Spawn korumasını ve yüklenme gecikmesini aşmak için kısa bekleme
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
				string.format("%s (%d/%d) öldürüldü.", target.Name, doneCount, currentData.total)
			)
		end

		if currentData.remaining <= 0 then
			stopLoopForTarget(
				targetUserId,
				string.format("%s için döngü tamamlandı (%d/%d).", target.Name, currentData.total, currentData.total)
			)
		end
	end

	-- Her respawn olduğunda çalışacak bağlantı
	loopData.charConn = target.CharacterAdded:Connect(function(newCharacter)
		executeDeathStep(newCharacter)
	end)

	-- İlk ölümü hemen uygula
	if target.Character then
		task.spawn(executeDeathStep, target.Character)
	else
		remoteEvent:FireClient(requester, "Status", target.Name .. " doğduğunda döngü başlayacak...")
	end
end

-- İstemciden gelen komutları dinle
remoteEvent.OnServerEvent:Connect(function(player: Player, action: any, arg1: any, arg2: any)
	if action == "StartLoop" and typeof(arg1) == "string" and typeof(arg2) == "number" then
		startLoop(player, arg1, arg2)
	elseif action == "StopLoop" and typeof(arg1) == "string" then
		local target = findTargetPlayer(arg1)
		if target then
			stopLoopForTarget(target.UserId, target.Name .. " için döngü durduruldu.")
		else
			remoteEvent:FireClient(player, "Status", "Durdurulacak aktif hedef bulunamadı.")
		end
	end
end)

-- Oyuncu oyundan çıktığında döngüyü otomatik sonlandır
Players.PlayerRemoving:Connect(function(player: Player)
	if activeLoops[player.UserId] then
		stopLoopForTarget(player.UserId, player.Name .. " oyundan ayrıldığı için döngü sonlandırıldı.")
	end
end)

--------------------------------------------------------------------
-- 3. İSTEMCİ ARAYÜZÜ (GUI) VE KAMERA TAKİP (VIEW) OLUŞTURUCU
--------------------------------------------------------------------
local function buildClientGui(player: Player)
	if not isAuthorized(player) then
		return
	end

	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	if playerGui:FindFirstChild("TargetLoopGui") then
		return
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "TargetLoopGui"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Ana Panel
	local frame = Instance.new("Frame")
	frame.Name = "MainFrame"
	frame.Size = UDim2.new(0, 290, 0, 265)
	frame.Position = UDim2.new(0.02, 0, 0.35, 0)
	frame.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Draggable = true
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(65, 72, 92)
	stroke.Thickness = 1.5
	stroke.Parent = frame

	-- Başlık
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 32)
	title.Position = UDim2.new(0, 10, 0, 6)
	title.BackgroundTransparency = 1
	title.Text = "Hedef & Döngü Kontrol"
	title.TextColor3 = Color3.fromRGB(240, 244, 255)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = frame

	-- Hedef Giriş Kutusu
	local targetBox = Instance.new("TextBox")
	targetBox.Name = "TargetBox"
	targetBox.Size = UDim2.new(1, -24, 0, 34)
	targetBox.Position = UDim2.new(0, 12, 0, 44)
	targetBox.BackgroundColor3 = Color3.fromRGB(40, 44, 56)
	targetBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	targetBox.PlaceholderText = "Username veya DisplayName"
	targetBox.PlaceholderColor3 = Color3.fromRGB(150, 158, 178)
	targetBox.Text = ""
	targetBox.ClearTextOnFocus = false
	targetBox.Font = Enum.Font.Gotham
	targetBox.TextSize = 13
	targetBox.Parent = frame

	local tbCorner = Instance.new("UICorner")
	tbCorner.CornerRadius = UDim.new(0, 6)
	tbCorner.Parent = targetBox

	-- Döngü Sayısı Giriş Kutusu (1-99)
	local countBox = Instance.new("TextBox")
	countBox.Name = "CountBox"
	countBox.Size = UDim2.new(1, -24, 0, 34)
	countBox.Position = UDim2.new(0, 12, 0, 86)
	countBox.BackgroundColor3 = Color3.fromRGB(40, 44, 56)
	countBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	countBox.PlaceholderText = "Döngü sayısı (1 - 99)"
	countBox.PlaceholderColor3 = Color3.fromRGB(150, 158, 178)
	countBox.Text = "5"
	countBox.ClearTextOnFocus = false
	countBox.Font = Enum.Font.Gotham
	countBox.TextSize = 13
	countBox.Parent = frame

	local cbCorner = Instance.new("UICorner")
	cbCorner.CornerRadius = UDim.new(0, 6)
	cbCorner.Parent = countBox

	-- Başlat / Onayla Butonu
	local startBtn = Instance.new("TextButton")
	startBtn.Name = "StartButton"
	startBtn.Size = UDim2.new(0.5, -15, 0, 36)
	startBtn.Position = UDim2.new(0, 12, 0, 130)
	startBtn.BackgroundColor3 = Color3.fromRGB(220, 68, 70)
	startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	startBtn.Text = "Onayla / Başlat"
	startBtn.Font = Enum.Font.GothamBold
	startBtn.TextSize = 13
	startBtn.Parent = frame

	local sbCorner = Instance.new("UICorner")
	sbCorner.CornerRadius = UDim.new(0, 6)
	sbCorner.Parent = startBtn

	-- Durdur Butonu
	local stopBtn = Instance.new("TextButton")
	stopBtn.Name = "StopButton"
	stopBtn.Size = UDim2.new(0.5, -15, 0, 36)
	stopBtn.Position = UDim2.new(0.5, 3, 0, 130)
	stopBtn.BackgroundColor3 = Color3.fromRGB(70, 76, 94)
	stopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	stopBtn.Text = "Durdur"
	stopBtn.Font = Enum.Font.GothamBold
	stopBtn.TextSize = 13
	stopBtn.Parent = frame

	local stCorner = Instance.new("UICorner")
	stCorner.CornerRadius = UDim.new(0, 6)
	stCorner.Parent = stopBtn

	-- View (İzleme) Butonu
	local viewBtn = Instance.new("TextButton")
	viewBtn.Name = "ViewButton"
	viewBtn.Size = UDim2.new(1, -24, 0, 34)
	viewBtn.Position = UDim2.new(0, 12, 0, 174)
	viewBtn.BackgroundColor3 = Color3.fromRGB(52, 120, 246)
	viewBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	viewBtn.Text = "View: Kapalı"
	viewBtn.Font = Enum.Font.GothamBold
	viewBtn.TextSize = 13
	viewBtn.Parent = frame

	local vbCorner = Instance.new("UICorner")
	vbCorner.CornerRadius = UDim.new(0, 6)
	vbCorner.Parent = viewBtn

	-- Durum Yazısı
	local statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "StatusLabel"
	statusLabel.Size = UDim2.new(1, -24, 0, 42)
	statusLabel.Position = UDim2.new(0, 12, 0, 214)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Text = "Hazır."
	statusLabel.TextColor3 = Color3.fromRGB(185, 195, 215)
	statusLabel.Font = Enum.Font.Gotham
	statusLabel.TextSize = 12
	statusLabel.TextWrapped = true
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.TextYAlignment = Enum.TextYAlignment.Top
	statusLabel.Parent = frame

	-- İstemci Tarafı Mantığı (LocalScript olarak gömülü)
	local clientScript = Instance.new("LocalScript")
	clientScript.Name = "TargetLoopClient"
	clientScript.Source = [[
		local Players = game:GetService("Players")
		local ReplicatedStorage = game:GetService("ReplicatedStorage")

		local localPlayer = Players.LocalPlayer
		local camera = workspace.CurrentCamera
		local remoteEvent = ReplicatedStorage:WaitForChild("LoopKillSystemEvent")

		local gui = script.Parent
		local frame = gui:WaitForChild("MainFrame")
		local targetBox = frame:WaitForChild("TargetBox")
		local countBox = frame:WaitForChild("CountBox")
		local startBtn = frame:WaitForChild("StartButton")
		local stopBtn = frame:WaitForChild("StopButton")
		local viewBtn = frame:WaitForChild("ViewButton")
		local statusLabel = frame:WaitForChild("StatusLabel")

		local isViewing = false
		local viewedPlayer = nil
		local viewCharConn = nil
		local viewRemovingConn = nil

		local function findPlayer(query)
			local cleaned = string.lower(string.gsub(query or "", "^%s*(.-)%s*$", "%1"))
			if cleaned == "" then return nil end

			for _, p in ipairs(Players:GetPlayers()) do
				if string.lower(p.Name) == cleaned or string.lower(p.DisplayName) == cleaned then
					return p
				end
			end
			for _, p in ipairs(Players:GetPlayers()) do
				if string.find(string.lower(p.Name), cleaned, 1, true)
					or string.find(string.lower(p.DisplayName), cleaned, 1, true) then
					return p
				end
			end
			return nil
		end

		local function stopViewing(reason)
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

			local myChar = localPlayer.Character
			local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
			if myHum then
				camera.CameraSubject = myHum
			end

			viewBtn.Text = "View: Kapalı"
			viewBtn.BackgroundColor3 = Color3.fromRGB(52, 120, 246)
			if reason then
				statusLabel.Text = reason
			end
		end

		local function startViewing(target)
			stopViewing(nil)
			isViewing = true
			viewedPlayer = target

			local function attachCamera(char)
				local hum = char:WaitForChild("Humanoid", 5)
				if hum and isViewing and viewedPlayer == target then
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
			viewBtn.BackgroundColor3 = Color3.fromRGB(46, 184, 114)
			statusLabel.Text = target.Name .. " izleniyor..."
		end

		startBtn.MouseButton1Click:Connect(function()
			local query = targetBox.Text
			local num = tonumber(countBox.Text)

			if not num or num < 1 or num > 99 then
				statusLabel.Text = "Lütfen 1 ile 99 arasında geçerli bir sayı girin."
				return
			end

			if query == "" then
				statusLabel.Text = "Lütfen hedef oyuncunun adını girin."
				return
			end

			remoteEvent:FireServer("StartLoop", query, math.floor(num))
		end)

		stopBtn.MouseButton1Click:Connect(function()
			if targetBox.Text ~= "" then
				remoteEvent:FireServer("StopLoop", targetBox.Text)
			end
		end)

		viewBtn.MouseButton1Click:Connect(function()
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

		remoteEvent.OnClientEvent:Connect(function(action, message)
			if action == "Status" and type(message) == "string" then
				statusLabel.Text = message
			end
		end)
	]]
	clientScript.Parent = screenGui
	screenGui.Parent = playerGui
end

Players.PlayerAdded:Connect(buildClientGui)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(buildClientGui, p)
end
