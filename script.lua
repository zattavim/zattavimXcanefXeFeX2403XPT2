-- ==========================================
-- ROBLOX SQUID GAME X - KORUMA (GUARD) V38
-- (Daraltılmış Coffin Room Radarı + %100 İsabet)
-- ==========================================
if not game:IsLoaded() then game.Loaded:Wait() end
task.wait(1)

local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if typeof(genv.GuardCleanup) == "function" then pcall(genv.GuardCleanup) end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Camera = Workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

pcall(function()
    StarterGui:SetCore("SendNotification", {
        Title = "Guard V38 Aktif",
        Text = "Coffin Room sınırları daraltıldı ve Yükseklik(Kat) kontrolü eklendi.",
        Duration = 5
    })
end)

-- ==========================================
-- AYARLAR VE ÇAPRAZ FİLTRELEME
-- ==========================================
genv.AutoGuardExecute = false
genv.AutoGuardClean = false
genv.AutoGuardBurn = false
genv.AutoKitchen = false

local CONFIG = {
    WeaponNames = {
        "mps-5", "vector-9", "golden mps-5", "beatblaster", "skull spray", 
        "ar-47", "m4", "aux-9", "raptor-12", "revolver", "gun", "pistol", "weapon", "silah", "rifle", "shotgun"
    },
    BodyKeywords = {"clean", "temizle", "body", "corpse", "ceset"},
    CoffinKeywords = {"coffin", "tabut", "box", "pick up", "grab", "take"},
    BurnKeywords = {"burn", "incinerator", "fire", "yak", "fırın", "interact", "furnace"},
    KitchenBeefKeywords = {"beef", "meat", "et"},
    KitchenPotatoKeywords = {"potato", "patates"},
    KitchenCookKeywords = {"cook", "pişir", "stove", "oven"},
    KitchenStoreKeywords = {"store", "depo", "fridge", "tray", "drop"},
    KitchenReadyKeywords = {"cooked", "take food", "pick up food", "hazır"},
    
    BodyBlacklist = {"coffin", "tabut", "beef", "potato", "kitchen", "cook", "store", "food"},
    CoffinBlacklist = {"beef", "potato", "kitchen", "cook", "store", "food", "clean", "temizle", "door", "room", "equip", "outfit", "buy", "shop", "exit"},
    KitchenBlacklist = {
        "coffin", "tabut", "body", "corpse", "ceset", "burn", "incinerator", "clean", 
        "sith", "skin", "guard", "equip", "buy", "outfit", "room", "door", "exit"
    },

    MovementMode = "Tween",
    TweenSpeed = 95,
    NoclipOnMove = true,
    MaxCleanDistance = 250
}

local CoffinData = { State = "PICKUP" }
local KitchenData = {
    State = "CHECK_KITCHEN", -- CHECK_KITCHEN | PICKUP_BEEF | PICKUP_POTATO | COOK_FOOD | TAKE_FOOD | STORE_FOOD
    HoldingCooked = false,
    EmptyCrateCooldowns = {}
}
local Connections = {}
local MainLoopRunning = false
local ActiveTween = nil
local IsMoving = false 

-- ==========================================
-- ARAYÜZ (GUI)
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SGX_Guard_V38_" .. tostring(math.random(100, 999))
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 9999

local function mountGui(gui)
    local success = pcall(function()
        if typeof(gethui) == "function" then gui.Parent = gethui() else gui.Parent = game:GetService("CoreGui") end
    end)
    if not success then
        local pGui = LocalPlayer:WaitForChild("PlayerGui", 5)
        if pGui then gui.Parent = pGui end
    end
end
mountGui(ScreenGui)

local FloatingBtn = Instance.new("TextButton")
FloatingBtn.Size = UDim2.new(0, 50, 0, 50)
FloatingBtn.Position = UDim2.new(1, -60, 0.5, -25)
FloatingBtn.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
FloatingBtn.Text = "GRD-38"
FloatingBtn.TextColor3 = Color3.fromRGB(0, 255, 100)
FloatingBtn.Font = Enum.Font.GothamBold
FloatingBtn.TextSize = 12
FloatingBtn.Parent = ScreenGui
Instance.new("UICorner", FloatingBtn).CornerRadius = UDim.new(1, 0)
local FloatStroke = Instance.new("UIStroke")
FloatStroke.Color = Color3.fromRGB(0, 255, 100)
FloatStroke.Thickness = 2
FloatStroke.Parent = FloatingBtn

local dragFloatToggle, dragFloatInput, dragFloatStart, floatStartPos
table.insert(Connections, FloatingBtn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragFloatToggle = true; dragFloatStart = input.Position; floatStartPos = FloatingBtn.Position
        input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragFloatToggle = false end end)
    end
end))
table.insert(Connections, FloatingBtn.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragFloatInput = input end
end))
table.insert(Connections, UserInputService.InputChanged:Connect(function(input)
    if input == dragFloatInput and dragFloatToggle then
        local delta = input.Position - dragFloatStart
        FloatingBtn.Position = UDim2.new(floatStartPos.X.Scale, floatStartPos.X.Offset + delta.X, floatStartPos.Y.Scale, floatStartPos.Y.Offset + delta.Y)
    end
end))

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 340, 0, 360)
MainFrame.Position = UDim2.new(0.5, -170, 0.5, -180)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Visible = true 
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 10)

local TopBar = Instance.new("Frame")
TopBar.Size = UDim2.new(1, 0, 0, 36)
TopBar.BackgroundColor3 = Color3.fromRGB(0, 180, 80)
TopBar.Parent = MainFrame
Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 10)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -75, 1, 0)
TitleLabel.Position = UDim2.new(0, 12, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Text = "SQUID GAME X | Koruma V38"
TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLabel.Font = Enum.Font.GothamBold
TitleLabel.TextSize = 12
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.Parent = TopBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -31, 0, 5)
CloseBtn.BackgroundColor3 = Color3.fromRGB(150, 30, 50)
CloseBtn.Text = "X"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.Parent = TopBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(0, 6)

local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, -24, 0, 30)
StatusLabel.Position = UDim2.new(0, 12, 0, 46)
StatusLabel.BackgroundColor3 = Color3.fromRGB(28, 31, 40)
StatusLabel.Text = " Durum: V38 Bekliyor..."
StatusLabel.TextColor3 = Color3.fromRGB(255, 205, 85)
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.TextSize = 11
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = MainFrame
Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 8)

local function updateUIStatus(text)
    if StatusLabel then StatusLabel.Text = " Durum: " .. text end
end

local ExecBtn = Instance.new("TextButton")
ExecBtn.Size = UDim2.new(1, -24, 0, 36)
ExecBtn.Position = UDim2.new(0, 12, 0, 86)
ExecBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
ExecBtn.Text = "1. OTO-İNFAZ (100% İSABET): KAPALI"
ExecBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ExecBtn.Font = Enum.Font.GothamBold
ExecBtn.TextSize = 11
ExecBtn.Parent = MainFrame
Instance.new("UICorner", ExecBtn).CornerRadius = UDim.new(0, 8)

local CleanBtn = Instance.new("TextButton")
CleanBtn.Size = UDim2.new(1, -24, 0, 36)
CleanBtn.Position = UDim2.new(0, 12, 0, 128)
CleanBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
CleanBtn.Text = "2. BÖLGESEL BEDEN TEMİZLİĞİ: KAPALI"
CleanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CleanBtn.Font = Enum.Font.GothamBold
CleanBtn.TextSize = 12
CleanBtn.Parent = MainFrame
Instance.new("UICorner", CleanBtn).CornerRadius = UDim.new(0, 8)

local BurnBtn = Instance.new("TextButton")
BurnBtn.Size = UDim2.new(1, -24, 0, 36)
BurnBtn.Position = UDim2.new(0, 12, 0, 170)
BurnBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
BurnBtn.Text = "3. OTO TABUT (V38 SIRALI DÖNGÜ): KAPALI"
BurnBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
BurnBtn.Font = Enum.Font.GothamBold
BurnBtn.TextSize = 11
BurnBtn.Parent = MainFrame
Instance.new("UICorner", BurnBtn).CornerRadius = UDim.new(0, 8)

local KitchenBtn = Instance.new("TextButton")
KitchenBtn.Size = UDim2.new(1, -24, 0, 36)
KitchenBtn.Position = UDim2.new(0, 12, 0, 212)
KitchenBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
KitchenBtn.Text = "4. KITCHEN OTO-FARM (ZEKİ YAPAY ZEKA): KAPALI"
KitchenBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
KitchenBtn.Font = Enum.Font.GothamBold
KitchenBtn.TextSize = 10
KitchenBtn.Parent = MainFrame
Instance.new("UICorner", KitchenBtn).CornerRadius = UDim.new(0, 8)

local ModeBtn = Instance.new("TextButton")
ModeBtn.Size = UDim2.new(1, -24, 0, 32)
ModeBtn.Position = UDim2.new(0, 12, 0, 258)
ModeBtn.BackgroundColor3 = Color3.fromRGB(45, 50, 64)
ModeBtn.Text = "Hareket: Tween (Akıcı)"
ModeBtn.TextColor3 = Color3.fromRGB(230, 235, 245)
ModeBtn.Font = Enum.Font.GothamBold
ModeBtn.TextSize = 11
ModeBtn.Parent = MainFrame
Instance.new("UICorner", ModeBtn).CornerRadius = UDim.new(0, 8)

-- ==========================================
-- GÜVENLİ POZİSYON KONTROLÜ
-- ==========================================
local function isSafePos(pos, myRootPos)
    if not pos or typeof(pos) ~= "Vector3" then return false end
    if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then return false end
    if myRootPos and pos.Y < (myRootPos.Y - 55) then return false end
    return true
end

-- ==========================================
-- AKILLI KELİME ARAMA & PROMPT GETİRİCİ
-- ==========================================
local function getPromptPos(desc)
    if not desc or not desc.Parent then return nil end
    if desc.Parent:IsA("Attachment") then return desc.Parent.WorldPosition end
    if desc.Parent:IsA("BasePart") then return desc.Parent.Position end
    if desc.Parent:IsA("Model") then 
        if desc.Parent.PrimaryPart then return desc.Parent.PrimaryPart.Position end
        return desc.Parent:GetPivot().Position
    end
    return nil
end

local function getPrompt(includeKws, excludeKws, ignoreEnabled)
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Parent then
            if ignoreEnabled or desc.Enabled then
                local isValidParent = desc.Parent:IsA("BasePart") or desc.Parent:IsA("Model") or desc.Parent:IsA("Attachment")
                if isValidParent then
                    local fullText = string.lower((desc.ActionText or "").." "..(desc.ObjectText or "").." "..desc.Name.." "..desc.Parent.Name)
                    if desc.Parent.Parent then fullText = fullText .. " " .. string.lower(desc.Parent.Parent.Name) end

                    local blacklisted = false
                    if excludeKws then
                        for _, ex in ipairs(excludeKws) do
                            if string.find(fullText, ex, 1, true) then blacklisted = true; break end
                        end
                    end

                    if not blacklisted and includeKws then
                        for _, inc in ipairs(includeKws) do
                            if string.find(fullText, inc, 1, true) then return desc end
                        end
                    end
                end
            end
        end
    end
    return nil
end

local function getOvenPrompt()
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") then
            if desc.Enabled then
                local act = string.lower(desc.ActionText or "")
                local pName = desc.Parent and string.lower(desc.Parent.Name) or ""
                if act == "interact" or string.find(act, "burn") or string.find(pName, "burn") or string.find(pName, "incin") or string.find(pName, "oven") then
                    if not string.find(pName, "door") and not string.find(pName, "exit") and not string.find(pName, "room") then
                        return desc
                    end
                end
            end
        end
    end
    return nil
end

-- ==========================================
-- COFFIN ROOM KONTROLÜ (V38 KUSURSUS RADAR)
-- ==========================================
local function isInCoffinRoom(rootPart)
    if not rootPart then return false end
    
    local maxDistance = 75
    local maxYDiff = 20
    
    local ovenPrompt = getOvenPrompt()
    if ovenPrompt then
        local ovenPos = getPromptPos(ovenPrompt)
        if ovenPos then
            local dist = (rootPart.Position - ovenPos).Magnitude
            local yDiff = math.abs(rootPart.Position.Y - ovenPos.Y)
            if dist <= maxDistance and yDiff <= maxYDiff then
                return true
            end
        end
    end
    
    local coffinPrompt = getPrompt(CONFIG.CoffinKeywords, CONFIG.CoffinBlacklist, false)
    if coffinPrompt then
        local coffinPos = getPromptPos(coffinPrompt)
        if coffinPos then
            local dist = (rootPart.Position - coffinPos).Magnitude
            local yDiff = math.abs(rootPart.Position.Y - coffinPos.Y)
            if dist <= maxDistance and yDiff <= maxYDiff then
                return true
            end
        end
    end
    
    return false
end

-- ==========================================
-- YARDIMCI FONKSİYONLAR & HAREKET MOTORU
-- ==========================================
local function getCharacterParts()
    local character = LocalPlayer.Character
    if not character then return nil, nil, nil end
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if rootPart and humanoid and humanoid.Health > 0 then return character, rootPart, humanoid end
    return nil, nil, nil
end

table.insert(Connections, RunService.Stepped:Connect(function()
    if IsMoving and CONFIG.NoclipOnMove and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
        end
    end
end))

local function moveToPosition(targetPos, speedMultiplier)
    local _, rootPart, humanoid = getCharacterParts()
    if not rootPart or not humanoid then return false end
    if not isSafePos(targetPos, rootPart.Position) then return false end

    local multiplier = speedMultiplier or 1
    local safeOffset = Vector3.new(1.0, 2.5, 1.0) 
    local dest = targetPos + safeOffset

    IsMoving = true 

    if CONFIG.MovementMode == "Teleport" then
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.CFrame = CFrame.new(dest)
        task.wait(0.25)
        IsMoving = false
        return true
    else
        local distance = (rootPart.Position - dest).Magnitude
        local activeSpeed = CONFIG.TweenSpeed * multiplier
        local duration = math.clamp(distance / activeSpeed, 0.1, 12.0)
        local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear)
        
        local originalAnchored = rootPart.Anchored
        rootPart.Anchored = true
        rootPart.AssemblyLinearVelocity = Vector3.zero
        
        ActiveTween = TweenService:Create(rootPart, tweenInfo, {CFrame = CFrame.new(dest)})
        ActiveTween:Play()

        local completed = false
        local tweenConn
        tweenConn = ActiveTween.Completed:Connect(function() completed = true end)
        
        while not completed do
            if not (genv.AutoGuardExecute or genv.AutoGuardClean or genv.AutoGuardBurn or genv.AutoKitchen) then 
                ActiveTween:Cancel(); break 
            end
            task.wait(0.05)
        end
        
        if tweenConn then tweenConn:Disconnect() end 
        IsMoving = false 
        rootPart.AssemblyLinearVelocity = Vector3.zero
        task.wait(0.05) 
        rootPart.Anchored = originalAnchored 
        task.wait(0.05)
        
        return completed
    end
end

local function firePrompt(prompt, rootPart, targetPos, fastMode)
    if not prompt or not prompt.Parent or not targetPos then return false end
    
    local distance = (rootPart.Position - targetPos).Magnitude
    if distance > 30 then return false end 
    
    if not fastMode then
        local lookPos = Vector3.new(targetPos.X, rootPart.Position.Y, targetPos.Z)
        pcall(function() rootPart.CFrame = CFrame.lookAt(rootPart.Position, lookPos) end)
        task.wait(0.1)
    end
    
    if prompt and prompt.Parent and prompt:IsDescendantOf(Workspace) then
        local origHold = prompt.HoldDuration or 0
        local origLoS = prompt.RequiresLineOfSight
        pcall(function() prompt.RequiresLineOfSight = false end)
        
        if typeof(fireproximityprompt) == "function" then
            pcall(function() fireproximityprompt(prompt, 1, true) end)
        else
            pcall(function() prompt:InputHoldBegin() end)
            task.wait(origHold > 0 and origHold or 0.1)
            pcall(function() prompt:InputHoldEnd() end)
        end
        
        pcall(function() prompt.RequiresLineOfSight = origLoS end)
        return true
    end
    return false
end

-- ==========================================
-- GÖREV 1:
-- ==========================================
local function equipWeapon()
    local _, _, humanoid = getCharacterParts()
    local function checkTool(tool)
        if not tool:IsA("Tool") then return false end
        local lowerName = string.lower(tool.Name)
        for _, w in ipairs(CONFIG.WeaponNames) do if string.find(lowerName, w, 1, true) then return true end end
        return false
    end
    
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and humanoid then
        for _, tool in ipairs(backpack:GetChildren()) do
            if checkTool(tool) then pcall(function() humanoid:EquipTool(tool) end) return tool end
        end
    end
    if LocalPlayer.Character then
        for _, tool in ipairs(LocalPlayer.Character:GetChildren()) do if checkTool(tool) then return tool end end
    end
    return nil
end

local function checkAndExecuteTargets()
    if not genv.AutoGuardExecute then return false end
    local targetChar = nil
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
            local isEliminated = false
            for _, desc in ipairs(plr.Character:GetDescendants()) do
                if (desc:IsA("Highlight") and desc.FillColor.R > 0.5 and desc.FillColor.G < 0.5) or (desc:IsA("TextLabel") and string.find(string.lower(desc.Text), "eliminated")) then
                    isEliminated = true; break
                end
            end
            if isEliminated then targetChar = plr.Character; break end
        end
    end
    
    if targetChar then
        local weapon = equipWeapon()
        if not weapon then updateUIStatus("Silah Aranıyor..."); return false end
        task.wait(0.2) 
        
        local _, rootPart, humanoid = getCharacterParts()
        if rootPart then
            updateUIStatus("İnfaz Ediliyor: " .. targetChar.Name)
            local execStartTime = os.clock()
            local executed = false
            
            if humanoid then humanoid.AutoRotate = false end
            local tRoot = targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Head")
            if not tRoot then return false end

            local origSize = tRoot.Size
            local origTrans = tRoot.Transparency
            local origCamType = Camera and Camera.CameraType or Enum.CameraType.Custom
            local origMouseBehavior = UserInputService.MouseBehavior

            pcall(function()
                tRoot.Size = Vector3.new(4, 4, 4)
                tRoot.Transparency = 1
                if Camera then Camera.CameraType = Enum.CameraType.Scriptable end
                UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
            end)
            
            local aimConn
            aimConn = RunService.RenderStepped:Connect(function()
                if targetChar and tRoot and rootPart and targetChar:FindFirstChild("Humanoid") and targetChar.Humanoid.Health > 0 then
                    local velocity = tRoot.AssemblyLinearVelocity
                    local aimPos = tRoot.Position + (velocity * 0.08) 
                    
                    local forwardDir = tRoot.CFrame.LookVector
                    local distance = 8
                    
                    local standPos = aimPos + (forwardDir * distance)
                    standPos = Vector3.new(standPos.X, aimPos.Y, standPos.Z)
                    
                    pcall(function()
                        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

                        local lookCFrame = CFrame.lookAt(standPos, aimPos)
                        rootPart.CFrame = lookCFrame
                        
                        if Camera then
                            local camOffset = lookCFrame * CFrame.new(0, 1.5, 4)
                            Camera.CFrame = CFrame.lookAt(camOffset.Position, aimPos)
                        end
                    end)
                end
            end)

            RunService.RenderStepped:Wait()
            pcall(function() weapon:Activate() end)
            
            while targetChar and targetChar:FindFirstChild("Humanoid") and targetChar.Humanoid.Health > 0 and genv.AutoGuardExecute do
                if os.clock() - execStartTime > 5 then break end 
                IsMoving = true
                pcall(function() weapon:Activate() end)
                task.wait(0.05) 
                executed = true
            end
            
            if aimConn then aimConn:Disconnect() end
            if humanoid then humanoid.AutoRotate = true end
            
            pcall(function()
                if Camera then Camera.CameraType = origCamType end
                UserInputService.MouseBehavior = origMouseBehavior
                if tRoot then
                    tRoot.Size = origSize
                    tRoot.Transparency = origTrans
                end
            end)

            IsMoving = false
            pcall(function() weapon:Deactivate() end)
            
            return executed
        end
    end
    return false
end

-- ==========================================
-- GÖREV 2: BÖLGESEL BEDEN TEMİZLİĞİ
-- ==========================================
local function checkAndCleanBodies()
    if not genv.AutoGuardClean then return false end
    local _, myRoot, _ = getCharacterParts()
    if not myRoot then return false end

    local bodyPrompt = getPrompt(CONFIG.BodyKeywords, CONFIG.BodyBlacklist, false)
    if bodyPrompt then
        local targetPos = getPromptPos(bodyPrompt)
        if isSafePos(targetPos, myRoot.Position) and (myRoot.Position - targetPos).Magnitude <= CONFIG.MaxCleanDistance then
            updateUIStatus("Hızlı Beden Temizliği...")
            if moveToPosition(targetPos, 1.6) then
                local _, rPart, _ = getCharacterParts()
                if rPart then 
                    firePrompt(bodyPrompt, rPart, targetPos, true)
                    task.wait(0.1) 
                    return true 
                end
            end
        end
    end
    return false
end

-- ==========================================
-- GÖREV 3: OTO TABUT (Kati Coffin Room Kontrollü)
-- ==========================================
local function checkAndBurnCoffins()
    if not genv.AutoGuardBurn then return false end
    local _, myRoot, _ = getCharacterParts()
    if not myRoot then return false end
    
    if not isInCoffinRoom(myRoot) then
        updateUIStatus("Uyarı: Coffin Room'da olmalısınız!")
        task.wait(1.5)
        return false 
    end
    
    if CoffinData.State == "PICKUP" then
        local coffinPrompt = getPrompt(CONFIG.CoffinKeywords, CONFIG.CoffinBlacklist, false)
        if coffinPrompt then
            local targetPos = getPromptPos(coffinPrompt)
            if targetPos then
                updateUIStatus("1. Adım: Tabut Alınıyor")
                if moveToPosition(targetPos, 0.8) then 
                    local _, rPart, _ = getCharacterParts()
                    if rPart then 
                        firePrompt(coffinPrompt, rPart, targetPos, false)
                        task.wait(0.8) 
                        CoffinData.State = "WALK_TO_OVEN"
                        return true
                    end
                end
            end
        else
            updateUIStatus("Tabut: Bekleniyor/Aranıyor...")
        end

    elseif CoffinData.State == "WALK_TO_OVEN" then
        updateUIStatus("2. Adım: Fırına Yürünüyor")
        local ovenPos
        local ovenP = getOvenPrompt()
        if ovenP then ovenPos = getPromptPos(ovenP) end
        
        if not ovenPos then
            for _, desc in ipairs(Workspace:GetDescendants()) do
                if desc:IsA("ParticleEmitter") or desc:IsA("Fire") then
                    local pN = string.lower(desc.Parent.Name)
                    if string.find(pN, "burn") or string.find(pN, "oven") or string.find(pN, "fire") or string.find(pN, "part") then
                        ovenPos = desc.Parent.Position
                        break
                    end
                end
            end
        end
        
        if ovenPos then
            if moveToPosition(ovenPos, 0.8) then
                task.wait(0.3) 
                CoffinData.State = "BURN"
                return true
            end
        else
            updateUIStatus("Tabut: Fırın Bulunamadı!")
            task.wait(1)
            CoffinData.State = "PICKUP"
        end

    elseif CoffinData.State == "BURN" then
        updateUIStatus("3. Adım: Fırına Atılıyor")
        local burnPrompt = getOvenPrompt()
        if burnPrompt then
            local targetPos = getPromptPos(burnPrompt)
            if targetPos then
                local _, rPart, _ = getCharacterParts()
                if rPart then 
                    firePrompt(burnPrompt, rPart, targetPos, false)
                    task.wait(1.5) 
                    CoffinData.State = "PICKUP"
                    return true
                end
            end
        else
            CoffinData.State = "PICKUP"
        end
    end
    
    return false
end

-- ==========================================
-- GÖREV 4: AKILLI KITCHEN AI (SIFIRDAN YAZILMIŞ TAM SİSTEM)
-- (1. Kitchen Odası -> 2. PickUp Beef -> 3. PickUp Potatoes -> 4. Cook Food -> 5. Take Food -> 6. Store Food)
-- ==========================================
local function stopKitchenTask(reasonText)
    genv.AutoKitchen = false
    KitchenData.State = "CHECK_KITCHEN"
    KitchenData.HoldingCooked = false
    if KitchenBtn then
        KitchenBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
        KitchenBtn.Text = "4. KITCHEN OTO-FARM (ZEKİ YAPAY ZEKA): KAPALI"
    end
    updateUIStatus(reasonText)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "Kitchen Görevi Tamamlandı",
            Text = reasonText,
            Duration = 5
        })
    end)
end

-- Altın Kural 5: Eldeki "Plate" nesnesini, üzerindeki sarı renkli patatesi ve çiğ bifteği algılar
local function inspectHeldPlate()
    local char = LocalPlayer.Character
    if not char then
        return { hasPlate = false, hasBeef = false, hasPotato = false, foodParts = 0, plateObj = nil }
    end

    local plateObj = nil
    -- 1. Karakterin doğrudan altında "Plate" veya taşınan mutfak nesnesi ara
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("Tool") or child:IsA("Model") or child:IsA("BasePart") then
            local lowerName = string.lower(child.Name)
            local isWeapon = false
            for _, w in ipairs(CONFIG.WeaponNames) do
                if string.find(lowerName, w, 1, true) then isWeapon = true; break end
            end
            if not isWeapon and (string.find(lowerName, "plate", 1, true) or string.find(lowerName, "dish", 1, true) or string.find(lowerName, "food", 1, true) or string.find(lowerName, "beef", 1, true) or string.find(lowerName, "potato", 1, true)) then
                plateObj = child
                break
            end
        end
    end

    -- 2. Eğer el uzuvlarının (RightHand / LeftHand / Arm) içine eklendiyse orada ara
    if not plateObj then
        for _, limbName in ipairs({"RightHand", "LeftHand", "Right Arm", "Left Arm"}) do
            local limb = char:FindFirstChild(limbName)
            if limb then
                for _, child in ipairs(limb:GetChildren()) do
                    if child:IsA("Tool") or child:IsA("Model") or child:IsA("BasePart") then
                        local lowerName = string.lower(child.Name)
                        if string.find(lowerName, "plate", 1, true) or string.find(lowerName, "dish", 1, true) or string.find(lowerName, "food", 1, true) or string.find(lowerName, "beef", 1, true) or string.find(lowerName, "potato", 1, true) then
                            plateObj = child
                            break
                        end
                    end
                end
            end
            if plateObj then break end
        end
    end

    if not plateObj then
        KitchenData.HoldingCooked = false
        return { hasPlate = false, hasBeef = false, hasPotato = false, foodParts = 0, plateObj = nil }
    end

    -- Plate üzerindeki parçaları isim VE renk (sarı patates / çiğ et) olarak tara
    local hasBeef = false
    local hasPotato = false
    local foodParts = 0

    local objectsToScan = { plateObj }
    for _, desc in ipairs(plateObj:GetDescendants()) do
        table.insert(objectsToScan, desc)
    end

    for _, obj in ipairs(objectsToScan) do
        if obj:IsA("BasePart") and obj.Transparency < 0.92 then
            local pName = string.lower(obj.Name)
            local isPlateBase = (pName == "plate" or pName == "handle" or pName == "base" or pName == "tabak")

            if not isPlateBase then
                foodParts = foodParts + 1
                local c = obj.Color

                -- İsim kontrolü
                if string.find(pName, "potato", 1, true) or string.find(pName, "patates", 1, true) or string.find(pName, "fries", 1, true) then
                    hasPotato = true
                elseif string.find(pName, "beef", 1, true) or string.find(pName, "meat", 1, true) or string.find(pName, "steak", 1, true) or string.find(pName, "et", 1, true) then
                    hasBeef = true
                else
                    -- Renk kontrolü (Altın Kural 5: Sarı renkli patates / Kırmızımsı-kahverengi çiğ et)
                    local isWhiteOrGrey = (math.abs(c.R - c.G) < 0.10 and math.abs(c.G - c.B) < 0.10)
                    if not isWhiteOrGrey then
                        if c.R > 0.52 and c.G > 0.42 and (c.G - c.B) > 0.20 then
                            hasPotato = true
                        elseif c.R > 0.32 and (c.R - c.G) > 0.08 and (c.R - c.B) > 0.12 then
                            hasBeef = true
                        end
                    end
                end
            end
        end
    end

    return {
        hasPlate = true,
        hasBeef = hasBeef,
        hasPotato = hasPotato,
        foodParts = foodParts,
        plateObj = plateObj
    }
end

-- Kutunun üzerindeki yazıyı (Beef / Potatoes) ve prompt durumunu okur
local function getCrateLabelText(prompt)
    local text = string.lower((prompt.ActionText or "") .. " " .. (prompt.ObjectText or "") .. " " .. prompt.Name)
    local container = prompt.Parent
    if container and container:IsA("Attachment") then container = container.Parent end
    if container then
        text = text .. " " .. string.lower(container.Name)
        local modelParent = (container:IsA("Model") and container) or container:FindFirstAncestorWhichIsA("Model")
        if modelParent and modelParent ~= Workspace and not modelParent:FindFirstChildOfClass("Humanoid") then
            text = text .. " " .. string.lower(modelParent.Name)
            for _, desc in ipairs(modelParent:GetDescendants()) do
                if desc:IsA("TextLabel") and desc.Visible and desc.Text ~= "" then
                    text = text .. " " .. string.lower(desc.Text)
                end
            end
        else
            for _, desc in ipairs(container:GetDescendants()) do
                if desc:IsA("TextLabel") and desc.Visible and desc.Text ~= "" then
                    text = text .. " " .. string.lower(desc.Text)
                end
            end
        end
    end
    return text
end

-- 6 Beef veya 6 Potatoes kutusundan aktif ve en yakın olanını bulur + kalan aktif kutu sayısını döndürür
local function scanKitchenCrates(includeKws)
    local _, myRoot, _ = getCharacterParts()
    local bestPrompt = nil
    local bestDist = math.huge
    local availableCount = 0

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Parent and desc.Enabled then
            local pos = getPromptPos(desc)
            if pos and (not myRoot or math.abs(myRoot.Position.Y - pos.Y) <= 22) then
                local label = getCrateLabelText(desc)

                local blacklisted = false
                for _, ex in ipairs(CONFIG.KitchenBlacklist) do
                    if string.find(label, ex, 1, true) then blacklisted = true; break end
                end

                if not blacklisted then
                    local matched = false
                    for _, inc in ipairs(includeKws) do
                        if string.find(label, inc, 1, true) then matched = true; break end
                    end

                    if matched and not string.find(label, "empty", 1, true) and not string.find(label, "boş", 1, true) then
                        local cd = KitchenData.EmptyCrateCooldowns[desc]
                        if not cd or os.clock() >= cd then
                            KitchenData.EmptyCrateCooldowns[desc] = nil
                            availableCount = availableCount + 1
                            local dist = myRoot and (myRoot.Position - pos).Magnitude or 0
                            if dist < bestDist then
                                bestDist = dist
                                bestPrompt = desc
                            end
                        end
                    end
                end
            end
        end
    end

    return bestPrompt, availableCount
end

-- 6 farklı ocak pişirme alanını tarar: boş ocakları ve pişmekte olan ocakları sayar
local function scanKitchenStoves()
    local _, myRoot, _ = getCharacterParts()
    local bestEmptyStove = nil
    local bestDist = math.huge
    local emptyCount = 0
    local busyCount = 0

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Parent then
            local pos = getPromptPos(desc)
            if pos and (not myRoot or math.abs(myRoot.Position.Y - pos.Y) <= 22) then
                local label = string.lower((desc.ActionText or "") .. " " .. (desc.ObjectText or "") .. " " .. desc.Name .. " " .. desc.Parent.Name)
                local isCookPrompt = false
                for _, inc in ipairs(CONFIG.KitchenCookKeywords) do
                    if string.find(label, inc, 1, true) then isCookPrompt = true; break end
                end

                local isDoorOrExit = string.find(label, "door", 1, true) or string.find(label, "exit", 1, true) or string.find(label, "room", 1, true)
                if isCookPrompt and not isDoorOrExit then
                    if desc.Enabled then
                        emptyCount = emptyCount + 1
                        local dist = myRoot and (myRoot.Position - pos).Magnitude or 0
                        if dist < bestDist then
                            bestDist = dist
                            bestEmptyStove = desc
                        end
                    else
                        busyCount = busyCount + 1
                    end
                end
            end
        end
    end

    return bestEmptyStove, emptyCount, busyCount
end

-- Altın Kural 2 & 3: Yeşil tik işaretini ve Take Food etkileşimini algılar
local function findCookedFoodWithGreenTick()
    local _, myRoot, _ = getCharacterParts()
    local bestPrompt = nil
    local bestScore = -math.huge

    -- 1. Yeşil tik işareti (BillboardGui / SurfaceGui / Highlight) konumlarını topla
    local greenTickPositions = {}
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("BillboardGui") or desc:IsA("SurfaceGui") then
            if desc.Enabled then
                local hasGreenTick = false
                for _, guiObj in ipairs(desc:GetDescendants()) do
                    if guiObj:IsA("ImageLabel") and guiObj.Visible then
                        local c = guiObj.ImageColor3
                        if c.G > 0.55 and c.G > (c.R * 1.25) and c.G > (c.B * 1.25) then
                            hasGreenTick = true; break
                        end
                    elseif guiObj:IsA("TextLabel") and guiObj.Visible then
                        local c = guiObj.TextColor3
                        local t = string.lower(guiObj.Text or "")
                        if (c.G > 0.55 and c.G > (c.R * 1.25)) or string.find(t, "✓", 1, true) or string.find(t, "✔", 1, true) or string.find(t, "ready", 1, true) then
                            hasGreenTick = true; break
                        end
                    end
                end
                if hasGreenTick then
                    local pos = getPromptPos(desc)
                    if pos and (not myRoot or math.abs(myRoot.Position.Y - pos.Y) <= 22) then
                        table.insert(greenTickPositions, pos)
                    end
                end
            end
        elseif desc:IsA("Highlight") and desc.Enabled then
            local c = desc.FillColor
            if c.G > 0.55 and c.G > (c.R * 1.3) and c.G > (c.B * 1.3) and desc.Parent then
                local pos = getPromptPos(desc)
                if pos and (not myRoot or math.abs(myRoot.Position.Y - pos.Y) <= 22) then
                    table.insert(greenTickPositions, pos)
                end
            end
        end
    end

    -- 2. Aktif Take Food etkileşimlerini tara ve yeşil tik yakınlığıyla eşleştir
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Parent and desc.Enabled then
            local pos = getPromptPos(desc)
            if pos and (not myRoot or math.abs(myRoot.Position.Y - pos.Y) <= 22) then
                local label = string.lower((desc.ActionText or "") .. " " .. (desc.ObjectText or "") .. " " .. desc.Name .. " " .. desc.Parent.Name)
                local blacklisted = false
                for _, ex in ipairs(CONFIG.KitchenBlacklist) do
                    if string.find(label, ex, 1, true) then blacklisted = true; break end
                end

                if not blacklisted then
                    local isTakeFood = false
                    for _, inc in ipairs(CONFIG.KitchenReadyKeywords) do
                        if string.find(label, inc, 1, true) then isTakeFood = true; break end
                    end

                    local nearGreenTick = false
                    for _, tickPos in ipairs(greenTickPositions) do
                        if (pos - tickPos).Magnitude <= 8 then
                            nearGreenTick = true
                            break
                        end
                    end

                    -- Cook Food değilse ve Take Food veya yeşil tik altındaki etkileşimse
                    local isCookOnly = string.find(label, "cook", 1, true) and not isTakeFood
                    if (isTakeFood or nearGreenTick) and not isCookOnly then
                        local dist = myRoot and (myRoot.Position - pos).Magnitude or 0
                        local tickBonus = nearGreenTick and 500 or 0
                        local score = tickBonus - dist
                        if score > bestScore then
                            bestScore = score
                            bestPrompt = desc
                        end
                    end
                end
            end
        end
    end

    return bestPrompt
end

-- Kitchen odasında olup olmadığımızı kontrol eder (Tabut odası mantığı)
local function isInKitchenRoom(rootPart)
    if not rootPart then return false end
    local _, beefCount = scanKitchenCrates(CONFIG.KitchenBeefKeywords)
    local _, potatoCount = scanKitchenCrates(CONFIG.KitchenPotatoKeywords)
    local _, emptyStoves, busyStoves = scanKitchenStoves()
    local storePrompt = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)

    if (beefCount + potatoCount + emptyStoves + busyStoves) > 0 then
        return true
    end
    if storePrompt then
        local sPos = getPromptPos(storePrompt)
        if sPos and math.abs(rootPart.Position.Y - sPos.Y) <= 22 and (rootPart.Position - sPos).Magnitude <= 160 then
            return true
        end
    end
    return false
end

local function checkAndKitchenFarm()
    if not genv.AutoKitchen then return false end
    local _, myRoot, _ = getCharacterParts()
    if not myRoot then return false end

    -- ADIM 1: Kitchen odası kontrolü
    if not isInKitchenRoom(myRoot) then
        updateUIStatus("1. Adım: Kitchen odasına gidiniz!")
        task.wait(1.0)
        return false
    end

    local plate = inspectHeldPlate()

    -- DURUM DEĞERLENDİRME & YÖNLENDİRME (CHECK_KITCHEN)
    if KitchenData.State == "CHECK_KITCHEN" then
        -- Elde Plate varsa ne durumda olduğuna bak:
        if plate.hasPlate then
            if KitchenData.HoldingCooked then
                KitchenData.State = "STORE_FOOD"
            elseif plate.hasBeef and plate.hasPotato then
                KitchenData.State = "COOK_FOOD"
            elseif plate.hasBeef and not plate.hasPotato then
                KitchenData.State = "PICKUP_POTATO"
            elseif plate.hasPotato and not plate.hasBeef then
                KitchenData.State = "PICKUP_BEEF"
            else
                KitchenData.State = "PICKUP_POTATO"
            end
            return true
        end

        -- Eller boşken:
        -- Altın Kural 2 & 3: Önce yeşil tikli / Take Food etkileşimi açık pişmiş yemek var mı bak!
        local readyPrompt = findCookedFoodWithGreenTick()
        if readyPrompt then
            KitchenData.State = "TAKE_FOOD"
            return true
        end

        local _, emptyStoves, busyStoves = scanKitchenStoves()
        local _, beefCount = scanKitchenCrates(CONFIG.KitchenBeefKeywords)
        local _, potatoCount = scanKitchenCrates(CONFIG.KitchenPotatoKeywords)

        -- Altın Kural 4: Beef veya Potatoes kalmadığında (ve ocakta pişmekte olan yemek kalmadığında) döngüyü sonlandır
        if beefCount == 0 or potatoCount == 0 then
            if busyStoves > 0 then
                updateUIStatus("Malzeme bitti, ocaktaki yemeklerin pişmesi bekleniyor...")
                task.wait(0.8)
                return false
            else
                stopKitchenTask("Beef ve Potatoes bitti! Mutfak görevi tamamlandı.")
                return false
            end
        end

        -- Altın Kural 1: Bütün ocaklarda yemek varken (boş yer yokken) yemekler pişene kadar bekle
        if emptyStoves == 0 then
            updateUIStatus("Tüm ocaklar dolu (6/6), yemekler pişene kadar bekleniyor...")
            task.wait(0.8)
            return false
        end

        -- Boş ocak var ve malzemeler mevcut -> 2. Adım: PickUp Beef
        KitchenData.State = "PICKUP_BEEF"
        return true

    -- ADIM 2: PICKUP BEEF (Üzerinde Beef yazan 6 kutudan birine gider ve alır)
    elseif KitchenData.State == "PICKUP_BEEF" then
        if plate.hasPlate and plate.hasBeef then
            KitchenData.State = plate.hasPotato and "COOK_FOOD" or "PICKUP_POTATO"
            return true
        end

        local beefPrompt, beefCount = scanKitchenCrates(CONFIG.KitchenBeefKeywords)
        if not beefPrompt or beefCount == 0 then
            KitchenData.State = "CHECK_KITCHEN"
            return false
        end

        local beefPos = getPromptPos(beefPrompt)
        if beefPos then
            updateUIStatus("2. Adım: Beef kutusuna gidiliyor (PickUp Beef)...")
            if moveToPosition(beefPos, 0.75) then
                local _, rPart, _ = getCharacterParts()
                if rPart then
                    local beforeParts = inspectHeldPlate().foodParts
                    firePrompt(beefPrompt, rPart, beefPos, false)

                    local gotBeef = false
                    local t0 = os.clock()
                    while os.clock() - t0 < 1.0 do
                        task.wait(0.1)
                        local nowPlate = inspectHeldPlate()
                        if nowPlate.hasBeef or (nowPlate.hasPlate and nowPlate.foodParts > beforeParts) or (not beefPrompt.Enabled) then
                            gotBeef = true
                            break
                        end
                    end

                    if gotBeef then
                        KitchenData.HoldingCooked = false
                        KitchenData.State = inspectHeldPlate().hasPotato and "COOK_FOOD" or "PICKUP_POTATO"
                    else
                        -- Kutu boşaldıysa diğer Beef kutusuna geç
                        KitchenData.EmptyCrateCooldowns[beefPrompt] = os.clock() + 12
                    end
                    return true
                end
            end
        end

    -- ADIM 3: PICKUP POTATOES (Üzerinde Potatoes yazan 6 kutudan birine gider ve alır)
    elseif KitchenData.State == "PICKUP_POTATO" then
        if plate.hasPlate and plate.hasPotato then
            KitchenData.State = plate.hasBeef and "COOK_FOOD" or "PICKUP_BEEF"
            return true
        end

        local potatoPrompt, potatoCount = scanKitchenCrates(CONFIG.KitchenPotatoKeywords)
        if not potatoPrompt or potatoCount == 0 then
            KitchenData.State = "CHECK_KITCHEN"
            return false
        end

        local potatoPos = getPromptPos(potatoPrompt)
        if potatoPos then
            updateUIStatus("3. Adım: Potatoes kutusuna gidiliyor (PickUp Potatoes)...")
            if moveToPosition(potatoPos, 0.75) then
                local _, rPart, _ = getCharacterParts()
                if rPart then
                    local beforeParts = inspectHeldPlate().foodParts
                    firePrompt(potatoPrompt, rPart, potatoPos, false)

                    local gotPotato = false
                    local t0 = os.clock()
                    while os.clock() - t0 < 1.0 do
                        task.wait(0.1)
                        local nowPlate = inspectHeldPlate()
                        if nowPlate.hasPotato or (nowPlate.hasPlate and nowPlate.foodParts > beforeParts) or (not potatoPrompt.Enabled) then
                            gotPotato = true
                            break
                        end
                    end

                    if gotPotato then
                        KitchenData.HoldingCooked = false
                        KitchenData.State = inspectHeldPlate().hasBeef and "COOK_FOOD" or "PICKUP_BEEF"
                    else
                        -- Kutu boşaldıysa diğer Potatoes kutusuna geç
                        KitchenData.EmptyCrateCooldowns[potatoPrompt] = os.clock() + 12
                    end
                    return true
                end
            end
        end

    -- ADIM 4: COOK FOOD (6 farklı ocak pişirme alanından boş olana gider ve pişirir)
    elseif KitchenData.State == "COOK_FOOD" then
        if not plate.hasPlate then
            KitchenData.State = "CHECK_KITCHEN"
            return true
        end
        if not plate.hasBeef then
            KitchenData.State = "PICKUP_BEEF"
            return true
        end
        if not plate.hasPotato then
            KitchenData.State = "PICKUP_POTATO"
            return true
        end

        local stovePrompt, emptyStoves = scanKitchenStoves()
        if not stovePrompt or emptyStoves == 0 then
            updateUIStatus("Tüm ocaklar dolu, boş yer bekleniyor...")
            task.wait(0.8)
            return false
        end

        local stovePos = getPromptPos(stovePrompt)
        if stovePos then
            updateUIStatus("4. Adım: Ocağa gidiliyor (Cook Food)...")
            if moveToPosition(stovePos, 0.75) then
                local _, rPart, _ = getCharacterParts()
                if rPart then
                    firePrompt(stovePrompt, rPart, stovePos, false)
                    local t0 = os.clock()
                    while os.clock() - t0 < 1.0 do
                        task.wait(0.1)
                        if not inspectHeldPlate().hasPlate then
                            break
                        end
                    end
                    KitchenData.State = "CHECK_KITCHEN"
                    return true
                end
            end
        end

    -- ADIM 5: TAKE FOOD (Yeşil tikli pişen yemeğe gider ve alır; Take Food etkileşimi o an gider)
    elseif KitchenData.State == "TAKE_FOOD" then
        if plate.hasPlate then
            KitchenData.HoldingCooked = true
            KitchenData.State = "STORE_FOOD"
            return true
        end

        local readyPrompt = findCookedFoodWithGreenTick()
        if not readyPrompt then
            KitchenData.State = "CHECK_KITCHEN"
            return false
        end

        local readyPos = getPromptPos(readyPrompt)
        if readyPos then
            updateUIStatus("5. Adım: Pişen yemeğe gidiliyor (Take Food)...")
            if moveToPosition(readyPos, 0.75) then
                local _, rPart, _ = getCharacterParts()
                if rPart then
                    firePrompt(readyPrompt, rPart, readyPos, false)
                    local t0 = os.clock()
                    while os.clock() - t0 < 1.0 do
                        task.wait(0.1)
                        if inspectHeldPlate().hasPlate or (not readyPrompt.Parent) or (not readyPrompt.Enabled) then
                            break
                        end
                    end
                    if inspectHeldPlate().hasPlate then
                        KitchenData.HoldingCooked = true
                        KitchenData.State = "STORE_FOOD"
                    else
                        KitchenData.State = "CHECK_KITCHEN"
                    end
                    return true
                end
            end
        end

    -- ADIM 6: STORE FOOD (Depo alanına gider ve pişen yemeği bırakır)
    elseif KitchenData.State == "STORE_FOOD" then
        if not plate.hasPlate then
            KitchenData.HoldingCooked = false
            KitchenData.State = "CHECK_KITCHEN"
            return true
        end

        local storePrompt = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)
        if not storePrompt then
            updateUIStatus("6. Adım: Store Food noktası bekleniyor...")
            task.wait(0.6)
            return false
        end

        local storePos = getPromptPos(storePrompt)
        if storePos then
            updateUIStatus("6. Adım: Depoya gidiliyor (Store Food)...")
            if moveToPosition(storePos, 0.75) then
                local _, rPart, _ = getCharacterParts()
                if rPart then
                    firePrompt(storePrompt, rPart, storePos, false)
                    local t0 = os.clock()
                    while os.clock() - t0 < 1.0 do
                        task.wait(0.1)
                        if not inspectHeldPlate().hasPlate then
                            break
                        end
                    end
                    if not inspectHeldPlate().hasPlate then
                        KitchenData.HoldingCooked = false
                        KitchenData.State = "CHECK_KITCHEN"
                    end
                    return true
                end
            end
        end
    end

    task.wait(0.35)
    return false
end

-- ==========================================
-- ANA DÖNGÜ
-- ==========================================
local function startGuardLogicLoop()
    if MainLoopRunning then return end
    MainLoopRunning = true
    while genv.AutoGuardExecute or genv.AutoGuardClean or genv.AutoGuardBurn or genv.AutoKitchen do
        local ok, err = pcall(function()
            local acted = false
            if genv.AutoGuardExecute then acted = checkAndExecuteTargets() end
            if not acted and genv.AutoGuardClean then acted = checkAndCleanBodies() end
            if not acted and genv.AutoKitchen then acted = checkAndKitchenFarm() end 
            if not acted and genv.AutoGuardBurn then acted = checkAndBurnCoffins() end
            
            if not acted then updateUIStatus("Bekleniyor..."); task.wait(0.5)
            else task.wait(0.2) end
        end)
        if not ok then task.wait(1) end
    end
    MainLoopRunning = false
    updateUIStatus("Durduruldu")
end

local function triggerLoop()
    if not MainLoopRunning and (genv.AutoGuardExecute or genv.AutoGuardClean or genv.AutoGuardBurn or genv.AutoKitchen) then task.spawn(startGuardLogicLoop) end
end

-- ==========================================
-- BUTON ETKİLEŞİMLERİ
-- ==========================================
FloatingBtn.Activated:Connect(function() MainFrame.Visible = not MainFrame.Visible end)
CloseBtn.Activated:Connect(function() MainFrame.Visible = false end)

ExecBtn.Activated:Connect(function()
    genv.AutoGuardExecute = not genv.AutoGuardExecute
    if genv.AutoGuardExecute then ExecBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95); ExecBtn.Text = "1. OTO-İNFAZ (100% İSABET): AÇIK"; triggerLoop()
    else ExecBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60); ExecBtn.Text = "1. OTO-İNFAZ (100% İSABET): KAPALI" end
end)

CleanBtn.Activated:Connect(function()
    genv.AutoGuardClean = not genv.AutoGuardClean
    if genv.AutoGuardClean then CleanBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95); CleanBtn.Text = "2. BÖLGESEL BEDEN TEMİZLİĞİ: AÇIK"; triggerLoop()
    else CleanBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60); CleanBtn.Text = "2. BÖLGESEL BEDEN TEMİZLİĞİ: KAPALI" end
end)

BurnBtn.Activated:Connect(function()
    genv.AutoGuardBurn = not genv.AutoGuardBurn
    if genv.AutoGuardBurn then 
        CoffinData.State = "PICKUP"
        BurnBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95); 
        BurnBtn.Text = "3. OTO TABUT (V38 SIRALI DÖNGÜ): AÇIK"; 
        triggerLoop()
    else 
        BurnBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60); 
        BurnBtn.Text = "3. OTO TABUT (V38 SIRALI DÖNGÜ): KAPALI" 
    end
end)

KitchenBtn.Activated:Connect(function()
    genv.AutoKitchen = not genv.AutoKitchen
    if genv.AutoKitchen then 
        KitchenData.State = "CHECK_KITCHEN"
        KitchenData.HoldingCooked = false
        table.clear(KitchenData.EmptyCrateCooldowns)
        KitchenBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95)
        KitchenBtn.Text = "4. KITCHEN OTO-FARM (ZEKİ YAPAY ZEKA): AÇIK"
        triggerLoop()
    else 
        KitchenBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
        KitchenBtn.Text = "4. KITCHEN OTO-FARM (ZEKİ YAPAY ZEKA): KAPALI" 
    end
end)

ModeBtn.Activated:Connect(function()
    if CONFIG.MovementMode == "Tween" then 
        CONFIG.MovementMode = "Teleport"; ModeBtn.Text = "Hareket: Teleport"
    else 
        CONFIG.MovementMode = "Tween"; ModeBtn.Text = "Hareket: Tween" 
    end
end)

genv.GuardCleanup = function()
    genv.AutoGuardExecute = false; genv.AutoGuardClean = false; genv.AutoGuardBurn = false; genv.AutoKitchen = false
    if ActiveTween then pcall(function() ActiveTween:Cancel() end) end
    for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
    table.clear(Connections)
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
end
