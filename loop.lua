-- ServerScriptService -> DeathLoopMachine (Script)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Sunucu-İstemci iletişimi için RemoteEvent oluşturma
local remote = ReplicatedStorage:FindFirstChild("DeathLoopEvent")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "DeathLoopEvent"
	remote.Parent = ReplicatedStorage
end

-- Aktif ölüm döngülerini tutan tablo: [UserId] = kalanOlumSayisi
local activeLoops = {}

-- Bir oyuncuyu öldüren yardımcı fonksiyon
local function killCharacter(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = 0
	end
end

-- Yeni oyuncu girdiğinde ve her respawn olduğunda çalışır
local function setupPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		local remaining = activeLoops[player.UserId]
		if remaining and remaining > 0 then
			-- Karakterin tam yüklenmesi için kısa bir bekleme
			task.wait(0.35)
			
			-- Hala oyundaysa ve döngü bitmediyse öldür
			if player.Parent and activeLoops[player.UserId] and activeLoops[player.UserId] > 0 then
				activeLoops[player.UserId] -= 1
				killCharacter(character)
				
				-- Döngü bittiyse tablodan temizle
				if activeLoops[player.UserId] <= 0 then
					activeLoops[player.UserId] = nil
				end
			end
		end
	end)
end

-- Oyuncuya özel arayüzü (GUI) oluşturma
local function createGuiForPlayer(player: Player)
	local playerGui = player:WaitForChild("PlayerGui")
	if playerGui:FindFirstChild("DeathLoopGui") then return end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "DeathLoopGui"
	screenGui.ResetOnSpawn = false
	screenGui.Parent = playerGui

	-- Ana Çerçeve
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(0, 260, 0, 175)
	frame.Position = UDim2.new(0.5, -130, 0.5, -87)
	frame.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Draggable = true
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	-- Başlık
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 35)
	title.BackgroundTransparency = 1
	title.Text = "Ölüm Makinesi"
	title.TextColor3 = Color3.fromRGB(255, 80, 80)
	title.Font = Enum.Font.GothamBold
	title.TextSize = 16
	title.Parent = frame

	-- Kullanıcı Adı Girişi
	local userBox = Instance.new("TextBox")
	userBox.Size = UDim2.new(1, -24, 0, 32)
	userBox.Position = UDim2.new(0, 12, 0, 42)
	userBox.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	userBox.PlaceholderText = "Hedef Username..."
	userBox.Text = ""
	userBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	userBox.Font = Enum.Font.Gotham
	userBox.TextSize = 14
	userBox.ClearTextOnFocus = false
	userBox.Parent = frame

	local uCorner = Instance.new("UICorner")
	uCorner.CornerRadius = UDim.new(0, 6)
	uCorner.Parent = userBox

	-- Ölüm Sayısı Girişi
	local countBox = Instance.new("TextBox")
	countBox.Size = UDim2.new(1, -24, 0, 32)
	countBox.Position = UDim2.new(0, 12, 0, 82)
	countBox.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	countBox.PlaceholderText = "Ölüm Sayısı (Örn: 5)"
	countBox.Text = ""
	countBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	countBox.Font = Enum.Font.Gotham
	countBox.TextSize = 14
	countBox.ClearTextOnFocus = false
	countBox.Parent = frame

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 6)
	cCorner.Parent = countBox

	-- Başlat Butonu
	local startBtn = Instance.new("TextButton")
	startBtn.Size = UDim2.new(1, -24, 0, 36)
	startBtn.Position = UDim2.new(0, 12, 0, 124)
	startBtn.BackgroundColor3 = Color3.fromRGB(200, 45, 45)
	startBtn.Text = "Döngüyü Başlat"
	startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	startBtn.Font = Enum.Font.GothamBold
	startBtn.TextSize = 14
	startBtn.Parent = frame

	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 6)
	bCorner.Parent = startBtn

	-- İstemci (Client) tıklama mantığı
	local localScript = Instance.new("LocalScript")
	localScript.Parent = screenGui

	-- Buton tıklamasını sunucuya bağlama (LocalScript yerine sunucudan GUI event'i)
	-- Not: Güvenli ve tek script yapısı için aşağıda LocalScript yerine doğrudan bağlanamayan
	-- client inputlarını ReplicatedStorage'daki RemoteEvent ile yönetiyoruz.
end

-- İstemci tarafı için StarterPlayerScripts'e ufak bir dinleyici ekleme
local clientHandler = Instance.new("LocalScript")
clientHandler.Name = "DeathLoopClient"
clientHandler.Source = [[
	local Players = game:GetService("Players")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local player = Players.LocalPlayer
	local remote = ReplicatedStorage:WaitForChild("DeathLoopEvent")

	local gui = player:WaitForChild("PlayerGui"):WaitForChild("DeathLoopGui")
	local frame = gui:WaitForChild("Frame")
	local startBtn = frame:WaitForChild("TextButton")
	local textBoxes = {}
	for _, child in ipairs(frame:GetChildren()) do
		if child:IsA("TextBox") then
			table.insert(textBoxes, child)
		end
	end
	local userBox = textBoxes[1]
	local countBox = textBoxes[2]

	startBtn.MouseButton1Click:Connect(function()
		local username = userBox.Text
		local count = tonumber(countBox.Text)
		if username ~= "" and count and count > 0 then
			remote:FireServer(username, math.floor(count))
			userBox.Text = ""
			countBox.Text = ""
		end
	end)
]]
clientHandler.Parent = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

-- Sunucu tarafında butondan gelen isteği işleme
remote.OnServerEvent:Connect(function(sender: Player, targetUsername: string, deathCount: number)
	-- Temel doğrulama
	if type(targetUsername) ~= "string" or type(deathCount) ~= "number" then return end
	local count = math.clamp(math.floor(deathCount), 1, 100) -- Tek seferde maks 100 sınır (isteğe bağlı artırılabilir)

	-- Büyük/küçük harf duyarsız oyuncu bulma
	local targetPlayer = nil
	local lowerTarget = string.lower(targetUsername)
	for _, plr in ipairs(Players:GetPlayers()) do
		if string.lower(plr.Name) == lowerTarget then
			targetPlayer = plr
			break
		end
	end

	if not targetPlayer then return end

	-- Mevcut döngüsü varsa üstüne ekler, yoksa yeni başlatır
	local currentRemaining = activeLoops[targetPlayer.UserId] or 0
	activeLoops[targetPlayer.UserId] = currentRemaining + count

	-- İlk ölümü hemen başlat
	if targetPlayer.Character then
		activeLoops[targetPlayer.UserId] -= 1
		killCharacter(targetPlayer.Character)
		if activeLoops[targetPlayer.UserId] <= 0 then
			activeLoops[targetPlayer.UserId] = nil
		end
	end
end)

-- Oyundan çıkanların verisini temizle
Players.PlayerRemoving:Connect(function(player)
	activeLoops[player.UserId] = nil
end)

-- Mevcut ve yeni gelecek oyuncuları bağla
for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
	createGuiForPlayer(player)
end

Players.PlayerAdded:Connect(function(player)
	setupPlayer(player)
	createGuiForPlayer(player)
end)
