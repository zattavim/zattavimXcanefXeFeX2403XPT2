-- ÖRNEK MİMARİ (ServerScriptService - Yalnızca kendi test/admin yerinizde)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:FindFirstChild("AdminCycleTest") or Instance.new("RemoteEvent")
remote.Name = "AdminCycleTest"
remote.Parent = ReplicatedStorage

local activeCycles: {[number]: boolean} = {}

local function runTestCycle(targetPlayer: Player, count: number)
	if activeCycles[targetPlayer.UserId] then return end
	activeCycles[targetPlayer.UserId] = true

	local completed = 0
	local conn: RBXScriptConnection

	local function hookCharacter(char: Model)
		local humanoid = char:WaitForChild("Humanoid", 5) :: Humanoid?
		if not humanoid then return end

		if conn then conn:Disconnect() end
		conn = humanoid.Died:Connect(function()
			completed += 1
			if completed >= count or not activeCycles[targetPlayer.UserId] then
				activeCycles[targetPlayer.UserId] = nil
				if conn then conn:Disconnect() end
				return
			end
			-- Respawn sonrası bir sonraki tur CharacterAdded ile otomatik devam eder
		end)
	end

	if targetPlayer.Character then
		hookCharacter(targetPlayer.Character)
	end
	targetPlayer.CharacterAdded:Connect(hookCharacter)
end

remote.OnServerEvent:Connect(function(caller: Player, targetUserId: number, count: number)
	-- Burada mutlaka kendi admin/yetki kontrolünü ekle
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target then return end
	local safeCount = math.clamp(tonumber(count) or 1, 1, 10)
	runTestCycle(target, safeCount)
end)
