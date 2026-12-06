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
                local isValidParent = desc.Parent:IsA("BasePart") or desc.Parent:IsA("Model")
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
    
    -- 300'den 75'e düşürüldü. Ayrıca aynı katta(Y ekseni) olup olmadığı kontrolü eklendi.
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

            -- 1. Hitbox'ı aşırı büyütme (7 birim mesafede içine girmemek için max 4-5 yap)
            
           local origSize = tRoot.Size
            local origTrans = tRoot.Transparency
            local origCamType = Camera and Camera.CameraType or Enum.CameraType.Custom
            local origMouseBehavior = UserInputService.MouseBehavior

            pcall(function()
                tRoot.Size = Vector3.new(4, 4, 4)
                tRoot.Transparency = 1
                -- Oyunun kamerasını devre dışı bırak ve fareyi ekranın tam ortasına kilitle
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
                        -- Fareyi her karede ortada tut (oyun sıfırlarsa diye)
                        UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

                        local lookCFrame = CFrame.lookAt(standPos, aimPos)
                        rootPart.CFrame = lookCFrame
                        
                        if Camera then
                            -- Kamerayı karakterin hemen arkasına/üstüne koy ve tam hedefe baktır
                            local camOffset = lookCFrame * CFrame.new(0, 1.5, 4)
                            Camera.CFrame = CFrame.lookAt(camOffset.Position, aimPos)
                        end
                    end)
                end
            end)

            -- Karakterin ve kameranın hedefe oturması için 1 kare bekle, sonra ateş et
            RunService.RenderStepped:Wait()
            pcall(function() weapon:Activate() end)
            
            while targetChar and targetChar:FindFirstChild("Humanoid") and targetChar.Humanoid.Health > 0 and genv.AutoGuardExecute do
                if os.clock() - execStartTime > 5 then break end 
                IsMoving = true
                -- Yarı otomatik silahlarda tek sefer Activate yetmeyebilir, döngüde tetikle
                pcall(function() weapon:Activate() end)
                task.wait(0.05) 
                executed = true
            end
            
            if aimConn then aimConn:Disconnect() end
            if humanoid then humanoid.AutoRotate = true end
            
            -- Her şeyi eski haline döndür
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
-- GÖREV 4: GELİŞMİŞ AKILLI KITCHEN (AI v3 - ANTI-DESYNC)
-- ==========================================
local Players = game:GetService("Players")

local KitchenAI = {
    HasReadyFood = false,
    HasBeef = false,
    HasPotato = false,

    -- Otomatik öğrenilen gerçek envanter isimleri (Tool / Attribute / Value)
    UsesClientInventory = false,
    LearnedNames = {
        Beef = nil,
        Potato = nil,
        ReadyFood = nil,
    },

    LastActionTime = 0,
    LastChar = nil,
    LastStatusTime = 0,
    CooldownUntil = 0,
    ConsecutiveFails = 0,
    StoreFailCount = 0,
    FlipOrder = false,

    -- Ayarlar
    StateTimeout = 25,      -- Sanal hafıza zaman aşımı (sn)
    MaxRetries = 2,         -- Başarısız etkileşimde tekrar deneme
    InteractDist = 1.6,     -- Sıkı etkileşim mesafesi (sunucu reddini önler)
}

-- Eylem fiillerini ayıklayıp gerçek nesne adını eşleştiren kelime filtresi
local IGNORE_WORDS = {
    take = true, grab = true, get = true, pick = true, up = true,
    put = true, place = true, use = true, cook = true, store = true,
    collect = true, hold = true, interact = true,
    al = true, koy = true, pisir = true, depola = true, topla = true,
}

local function normalizeText(str)
    return string.lower(tostring(str or ""))
end

local function matchesKeywords(itemName, keywords, blacklist)
    local lowerName = normalizeText(itemName)
    if lowerName == "" then return false end

    -- Kara liste kontrolü
    if type(blacklist) == "table" then
        for _, bad in ipairs(blacklist) do
            local b = normalizeText(bad)
            if b ~= "" and string.find(lowerName, b, 1, true) then
                return false
            end
        end
    end

    if type(keywords) == "string" then
        keywords = { keywords }
    end
    if type(keywords) ~= "table" then return false end

    for _, rawKw in ipairs(keywords) do
        local kw = normalizeText(rawKw)
        if kw ~= "" then
            -- 1. Doğrudan eşleşme
            if string.find(lowerName, kw, 1, true) or string.find(kw, lowerName, 1, true) then
                return true
            end
            -- 2. Fiil ayıklamalı çekirdek isim eşleşmesi (Örn: "Take Potato" -> "potato")
            for word in string.gmatch(kw, "%a+") do
                if #word >= 3 and not IGNORE_WORDS[word] then
                    if string.find(lowerName, word, 1, true) then
                        return true
                    end
                end
            end
        end
    end

    return false
end

-- Oyuncunun gerçek envanterini (Backpack + Character Tool + Attribute + ValueBase) anlık fotoğrafla
local function takeInventorySnapshot(char)
    local snap = {
        tools = {},
        values = {},
    }

    local lp = Players.LocalPlayer
    if not lp then return snap end

    local function scanContainer(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") then
                snap.tools[child.Name] = (snap.tools[child.Name] or 0) + 1
            elseif child:IsA("IntValue") or child:IsA("NumberValue") then
                snap.values["val:" .. child.Name] = child.Value
            elseif child:IsA("BoolValue") then
                snap.values["bool:" .. child.Name] = child.Value
            elseif child:IsA("StringValue") then
                snap.values["str:" .. child.Name] = child.Value
            end
        end
    end

    scanContainer(lp:FindFirstChildOfClass("Backpack"))
    scanContainer(char)

    -- Attribute taraması (bazı oyunlar malzemeyi Attribute olarak tutar)
    local function scanAttributes(inst, prefix)
        if not inst then return end
        local ok, attrs = pcall(function() return inst:GetAttributes() end)
        if ok and type(attrs) == "table" then
            for k, v in pairs(attrs) do
                if type(v) == "number" or type(v) == "boolean" or type(v) == "string" then
                    snap.values[prefix .. k] = v
                end
            end
        end
    end

    scanAttributes(lp, "pattr:")
    scanAttributes(char, "cattr:")

    return snap
end

-- İki fotoğraf arasında yeni eşya/değer artışı oldu mu kontrol et ve ismini öğren
local function detectInventoryGain(beforeSnap, afterSnap, itemKey)
    -- 1. Yeni Tool geldi mi?
    for name, count in pairs(afterSnap.tools) do
        if count > (beforeSnap.tools[name] or 0) then
            KitchenAI.UsesClientInventory = true
            if itemKey and KitchenAI.LearnedNames[itemKey] == nil then
                KitchenAI.LearnedNames[itemKey] = { kind = "tool", key = name }
            end
            return true
        end
    end

    -- 2. Sayısal/Mantıksal değer arttı mı veya true oldu mu?
    for key, val in pairs(afterSnap.values) do
        local oldVal = beforeSnap.values[key]
        local gained = false
        if type(val) == "number" and val > (type(oldVal) == "number" and oldVal or 0) then
            gained = true
        elseif type(val) == "boolean" and val == true and oldVal ~= true then
            gained = true
        elseif type(val) == "string" and val ~= "" and val ~= oldVal then
            gained = true
        end

        if gained then
            KitchenAI.UsesClientInventory = true
            if itemKey and KitchenAI.LearnedNames[itemKey] == nil then
                KitchenAI.LearnedNames[itemKey] = { kind = "value", key = key }
            end
            return true
        end
    end

    return false
end

-- Belirli bir eşya gerçek envanterde şu an mevcut mu?
local function hasRealItem(snap, itemKey, keywords)
    local learned = KitchenAI.LearnedNames[itemKey]
    if learned then
        if learned.kind == "tool" then
            return (snap.tools[learned.key] or 0) > 0
        elseif learned.kind == "value" then
            local v = snap.values[learned.key]
            if type(v) == "number" then return v > 0 end
            if type(v) == "boolean" then return v == true end
            if type(v) == "string" then return v ~= "" end
            return false
        end
    end

    -- Henüz öğrenilmediyse anahtar kelimelerle Backpack/Character Tool kontrolü yap
    for toolName, count in pairs(snap.tools) do
        if count > 0 and matchesKeywords(toolName, keywords, CONFIG.KitchenBlacklist) then
            KitchenAI.UsesClientInventory = true
            KitchenAI.LearnedNames[itemKey] = { kind = "tool", key = toolName }
            return true
        end
    end

    return false
end

-- Hafızayı sıfırla (Ölüm, zaman aşımı veya tam temizlik)
local function resetKitchenState()
    KitchenAI.HasReadyFood = false
    KitchenAI.HasBeef = false
    KitchenAI.HasPotato = false
    KitchenAI.LastActionTime = 0
    KitchenAI.StoreFailCount = 0
end

-- Gerçek envanterle bot hafızasını senkronize et
local function syncWithRealInventory(char)
    local snap = takeInventorySnapshot(char)

    local realReady = hasRealItem(snap, "ReadyFood", CONFIG.KitchenReadyKeywords)
    local realBeef = hasRealItem(snap, "Beef", CONFIG.KitchenBeefKeywords)
    local realPotato = hasRealItem(snap, "Potato", CONFIG.KitchenPotatoKeywords)

    if KitchenAI.UsesClientInventory then
        -- Gerçek envanter aktifse tek doğruluk kaynağı oyunun kendisidir
        if KitchenAI.LearnedNames.ReadyFood ~= nil or realReady then
            KitchenAI.HasReadyFood = realReady
        end
        if KitchenAI.LearnedNames.Beef ~= nil or realBeef then
            KitchenAI.HasBeef = realBeef
        end
        if KitchenAI.LearnedNames.Potato ~= nil or realPotato then
            KitchenAI.HasPotato = realPotato
        end
    end

    return snap
end

-- Karakterin hayatta ve geçerli olduğunu doğrula
local function getAliveRoot()
    if not genv.AutoKitchen then return nil, nil end
    local char, root, hum = getCharacterParts()
    if not char or not root or not root.Parent then return nil, nil end
    if hum and typeof(hum) == "Instance" and hum:IsA("Humanoid") and hum.Health <= 0 then
        resetKitchenState()
        return nil, nil
    end

    if KitchenAI.LastChar ~= char then
        KitchenAI.LastChar = char
        resetKitchenState()
    end

    if not KitchenAI.UsesClientInventory and KitchenAI.LastActionTime > 0 then
        if (os.clock() - KitchenAI.LastActionTime) > KitchenAI.StateTimeout then
            resetKitchenState()
        end
    end

    return char, root
end

-- Prompt hâlâ oyunda, aktif ve kendi karakterimizin içinde değil mi kontrol et
local function isPromptValid(prompt, char)
    if not prompt then return false end
    if typeof(prompt) == "Instance" then
        if not prompt.Parent then return false end
        if char and prompt:IsDescendantOf(char) then return false end
        if prompt:IsA("ProximityPrompt") and not prompt.Enabled then return false end
    end
    return true
end

-- Durum yazısını spam yapmadan güncelle
local function setKitchenStatus(msg, force)
    local now = os.clock()
    if force or (now - KitchenAI.LastStatusTime >= 0.35) then
        KitchenAI.LastStatusTime = now
        updateUIStatus(msg)
    end
end

-- Hareket sonrası karakterin kayma ivmesinin durmasını bekle (sunucu menzil reddini önler)
local function waitUntilSettled(root, maxSettle)
    local elapsed = 0
    while elapsed < (maxSettle or 0.2) do
        if not genv.AutoKitchen or not root or not root.Parent then return end
        local vel = root.AssemblyLinearVelocity
        local horizontalSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
        if horizontalSpeed < 2.5 then
            return
        end
        task.wait(0.04)
        elapsed = elapsed + 0.04
    end
end

-- Akıllı etkileşim: İvme kontrolü, HoldDuration uyumu, gerçek envanter doğrulaması
local function smartInteract(prompt, statusMsg, opts)
    opts = opts or {}
    local expectDisappear = opts.expectDisappear == true
    local expectGainKey = opts.expectGainKey -- "Beef", "Potato", "ReadyFood" veya nil
    local baseWait = opts.baseWait or 0.4

    -- Prompt'un kendi HoldDuration değerini hesaba kat
    local holdDuration = 0
    if typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt") then
        holdDuration = prompt.HoldDuration or 0
    end
    local maxWait = math.max(baseWait, holdDuration + 0.35)

    for attempt = 1, KitchenAI.MaxRetries do
        local char, root = getAliveRoot()
        if not char or not root then return false end
        if not isPromptValid(prompt, char) then return false end

        local targetPos = getPromptPos(prompt)
        if not targetPos then return false end

        setKitchenStatus(statusMsg, attempt == 1)

        local dist = (root.Position - targetPos).Magnitude
        local arrived = true
        if dist > KitchenAI.InteractDist then
            arrived = moveToPosition(targetPos, 0.5)
        end

        if arrived then
            local freshChar, freshRoot = getAliveRoot()
            local freshPos = getPromptPos(prompt)
            if not freshChar or not freshRoot or not freshPos or not isPromptValid(prompt, freshChar) then
                return false
            end

            -- Kayma ivmesi dursun, sunucu konumu net görsün
            waitUntilSettled(freshRoot, 0.18)

            local beforeSnap = expectGainKey and takeInventorySnapshot(freshChar) or nil

            firePrompt(prompt, freshRoot, freshPos, false)

            -- Dinamik doğrulama döngüsü
            local waited = 0
            local step = 0.05
            local confirmed = false

            while waited < maxWait do
                if not genv.AutoKitchen then return false end

                -- Doğrulama 1: Prompt kapandı veya yok oldu (Ocak / Hazır Yemek)
                if expectDisappear and not isPromptValid(prompt, freshChar) then
                    confirmed = true
                    break
                end

                -- Doğrulama 2: Envanterde gerçek eşya/değer artışı yakalandı (Et / Patates / Hazır Yemek)
                if expectGainKey and beforeSnap then
                    local currentSnap = takeInventorySnapshot(freshChar)
                    if detectInventoryGain(beforeSnap, currentSnap, expectGainKey) then
                        confirmed = true
                        break
                    end
                end

                task.wait(step)
                waited = waited + step
            end

            -- Son karar mekanizması
            if confirmed then
                KitchenAI.ConsecutiveFails = 0
                KitchenAI.LastActionTime = os.clock()
                return true
            end

            -- Eğer oyun istemci envanteri kullanıyorsa ve eşya envantere DÜŞMEDİYSE başarısız say ve tekrar dene!
            if expectGainKey and KitchenAI.UsesClientInventory then
                local checkSnap = takeInventorySnapshot(freshChar)
                local kw = (expectGainKey == "Beef" and CONFIG.KitchenBeefKeywords)
                    or (expectGainKey == "Potato" and CONFIG.KitchenPotatoKeywords)
                    or CONFIG.KitchenReadyKeywords
                if hasRealItem(checkSnap, expectGainKey, kw) then
                    KitchenAI.ConsecutiveFails = 0
                    KitchenAI.LastActionTime = os.clock()
                    return true
                end
                -- Gerçekten alınamadı, sonraki denemeye geç
            elseif not expectDisappear then
                -- Sunucu taraflı gizli envanter kullanan oyunlar için güvenli geçiş
                KitchenAI.ConsecutiveFails = 0
                KitchenAI.LastActionTime = os.clock()
                return true
            end
        end

        task.wait(0.12)
    end

    KitchenAI.ConsecutiveFails = KitchenAI.ConsecutiveFails + 1
    if KitchenAI.ConsecutiveFails >= 3 then
        KitchenAI.CooldownUntil = os.clock() + 1.2
        KitchenAI.ConsecutiveFails = 0
    end
    return false
end

-- En kısa 3B rotayı hesapla (Desync sonrası sıra değiştirme destekli)
local function getOptimalIngredientOrder(myPos, beef, potato, stovePos)
    local beefPos = getPromptPos(beef)
    local potatoPos = getPromptPos(potato)
    if not beefPos or not potatoPos or not stovePos then return nil end

    local distBeefFirst = (myPos - beefPos).Magnitude
        + (beefPos - potatoPos).Magnitude
        + (potatoPos - stovePos).Magnitude

    local distPotatoFirst = (myPos - potatoPos).Magnitude
        + (potatoPos - beefPos).Magnitude
        + (beefPos - stovePos).Magnitude

    local pickPotatoFirst = distPotatoFirst < distBeefFirst
    if KitchenAI.FlipOrder then
        pickPotatoFirst = not pickPotatoFirst
    end

    if pickPotatoFirst then
        return {
            { prompt = potato, flag = "HasPotato", key = "Potato", label = "Zeka: Patates Alınıyor..." },
            { prompt = beef,   flag = "HasBeef",   key = "Beef",   label = "Zeka: Et Alınıyor..." },
        }
    else
        return {
            { prompt = beef,   flag = "HasBeef",   key = "Beef",   label = "Zeka: Et Alınıyor..." },
            { prompt = potato, flag = "HasPotato", key = "Potato", label = "Zeka: Patates Alınıyor..." },
        }
    end
end

-- Boş ocak pişirmeyi reddettiğinde takılmayı anında kıran kurtarma fonksiyonu
local function handleStoveDesync(char)
    KitchenAI.FlipOrder = not KitchenAI.FlipOrder
    if KitchenAI.UsesClientInventory then
        -- Gerçek envanteri yeniden oku: elinde olanı koru, sadece eksiği al
        syncWithRealInventory(char)
        -- İkisi de envanterde görünmüyorsa temizle
        if KitchenAI.HasBeef and KitchenAI.HasPotato then
            -- Envanter dolu göründüğü hâlde ocak reddettiyse kısa soğuma ver
            KitchenAI.CooldownUntil = os.clock() + 0.8
        end
    else
        -- Sunucu taraflı gizli envanterde sahte bayrakları temizle ki ocakta kilitlenmesin
        KitchenAI.HasBeef = false
        KitchenAI.HasPotato = false
    end
    setKitchenStatus("Zeka: Ocak senkronizasyonu düzeltiliyor, eksik malzeme taranıyor...", true)
end

local function checkAndKitchenFarm()
    if not genv.AutoKitchen then return false end

    if os.clock() < KitchenAI.CooldownUntil then
        setKitchenStatus("Zeka: Kısa toparlanma bekleniyor...")
        return false
    end

    local char, myRoot = getAliveRoot()
    if not char or not myRoot then return false end

    -- Her döngü başında gerçek envanterle senkronize ol
    syncWithRealInventory(char)

    -- ==========================================
    -- 1. ÖNCELİK: HAZIR YEMEĞİ AL VE DEPOLA
    -- ==========================================
    local store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)

    if KitchenAI.HasReadyFood then
        if isPromptValid(store, char) then
            if smartInteract(store, "Zeka: Eldeki Yemek Depolanıyor...", { expectDisappear = false, baseWait = 0.35 }) then
                KitchenAI.HasReadyFood = false
                KitchenAI.StoreFailCount = 0
                return true
            else
                KitchenAI.StoreFailCount = KitchenAI.StoreFailCount + 1
                if KitchenAI.StoreFailCount >= 2 and not KitchenAI.UsesClientInventory then
                    KitchenAI.HasReadyFood = false
                    KitchenAI.StoreFailCount = 0
                end
            end
            return false
        else
            setKitchenStatus("Zeka: Elde yemek var ama depo dolu/bulunamadı!")
            return false
        end
    end

    local readyFood = getPrompt(CONFIG.KitchenReadyKeywords, CONFIG.KitchenBlacklist, false)
    if isPromptValid(readyFood, char) then
        if isPromptValid(store, char) then
            if smartInteract(readyFood, "Zeka: Hazır Yemek Alınıyor...", {
                expectDisappear = true,
                expectGainKey = "ReadyFood",
                baseWait = 0.45,
            }) then
                KitchenAI.HasReadyFood = true

                if not isPromptValid(store, char) then
                    store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)
                end

                if isPromptValid(store, char) and smartInteract(store, "Zeka: Yemek Depolanıyor...", {
                    expectDisappear = false,
                    baseWait = 0.35,
                }) then
                    KitchenAI.HasReadyFood = false
                    KitchenAI.StoreFailCount = 0
                    return true
                end
            end
            return false
        else
            setKitchenStatus("Zeka: Hazır yemek var fakat depo uygun değil!")
        end
    end

    -- ==========================================
    -- 2. ÖNCELİK: MALZEME TOPLA VE PİŞİR
    -- ==========================================
    local stove = getPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false)

    -- İki malzeme de doğrulanmışsa direkt boş ocağa git
    if KitchenAI.HasBeef and KitchenAI.HasPotato then
        if isPromptValid(stove, char) then
            local cooked = smartInteract(stove, "Zeka: Malzemeler Ocağa Koyuluyor...", {
                expectDisappear = true,
                baseWait = 0.55,
            })
            if cooked then
                KitchenAI.HasBeef = false
                KitchenAI.HasPotato = false
                KitchenAI.FlipOrder = false
                return true
            elseif isPromptValid(stove, char) then
                -- KRİTİK DÜZELTME: Ocak hâlâ boş ve aktifse malzeme eksikliği/desync vardır!
                handleStoveDesync(char)
            end
        else
            setKitchenStatus("Zeka: Malzemeler hazır, boş ocak bekleniyor...")
        end
        return false
    end

    local beef = getPrompt(CONFIG.KitchenBeefKeywords, CONFIG.KitchenBlacklist, false)
    local potato = getPrompt(CONFIG.KitchenPotatoKeywords, CONFIG.KitchenBlacklist, false)

    local beefReady = KitchenAI.HasBeef or isPromptValid(beef, char)
    local potatoReady = KitchenAI.HasPotato or isPromptValid(potato, char)

    if isPromptValid(stove, char) and beefReady and potatoReady then
        local stovePos = getPromptPos(stove)
        if not stovePos then return false end

        -- SADECE eksik olan malzemeleri görev listesine ekle (elinde olanı asla tekrar alma)
        local tasks = {}
        if not KitchenAI.HasBeef and not KitchenAI.HasPotato then
            tasks = getOptimalIngredientOrder(myRoot.Position, beef, potato, stovePos) or {}
        elseif not KitchenAI.HasBeef then
            table.insert(tasks, { prompt = beef, flag = "HasBeef", key = "Beef", label = "Zeka: Eksik Et Alınıyor..." })
        elseif not KitchenAI.HasPotato then
            table.insert(tasks, { prompt = potato, flag = "HasPotato", key = "Potato", label = "Zeka: Eksik Patates Alınıyor..." })
        end

        for _, item in ipairs(tasks) do
            -- Adıma başlamadan önce tekrar kontrol et (zaten alındıysa atla)
            syncWithRealInventory(char)
            if not KitchenAI[item.flag] then
                local ok = smartInteract(item.prompt, item.label, {
                    expectDisappear = false,
                    expectGainKey = item.key,
                    baseWait = 0.45,
                })
                if not ok then
                    -- Eksik malzeme alınamadıysa ocağa boş gitme, anında çık
                    return false
                end
                KitchenAI[item.flag] = true
            end
        end

        -- Ocağa gitmeden önce iki malzemenin de gerçekten elimizde olduğunu son kez doğrula
        syncWithRealInventory(char)
        if not KitchenAI.HasBeef or not KitchenAI.HasPotato then
            return false
        end

        -- Malzeme toplarken ocağı başkası kaptıysa yeni boş ocak bul
        if not isPromptValid(stove, char) then
            stove = getPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false)
        end

        if isPromptValid(stove, char) then
            local cooked = smartInteract(stove, "Zeka: Ocağa Koyuluyor...", {
                expectDisappear = true,
                baseWait = 0.55,
            })
            if cooked then
                KitchenAI.HasBeef = false
                KitchenAI.HasPotato = false
                KitchenAI.FlipOrder = false
                return true
            elseif isPromptValid(stove, char) then
                handleStoveDesync(char)
            end
        else
            setKitchenStatus("Zeka: Hedef ocak doldu, yeni boş ocak bekleniyor...")
        end
        return false
    end

    -- ==========================================
    -- 3. DURUM: AKILLI BEKLEME RAPORLAMASI
    -- ==========================================
    if not beefReady and not potatoReady then
        setKitchenStatus("Zeka: Et ve Patates kalmadı, yenilenmesi bekleniyor...")
    elseif not beefReady then
        setKitchenStatus("Zeka: Et kalmadı, bekleniyor...")
    elseif not potatoReady then
        setKitchenStatus("Zeka: Patates kalmadı, bekleniyor...")
    elseif not isPromptValid(stove, char) then
        setKitchenStatus("Zeka: Tüm ocaklar dolu, yemeklerin pişmesi bekleniyor...")
    else
        setKitchenStatus("Zeka: Yeni mutfak eylemi bekleniyor...")
    end

    return false
end


    -- ==========================================
    -- 1. ÖNCELİK: HAZIR YEMEĞİ AL VE DEPOLA
    -- ==========================================
    local store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)

    if KitchenAI.HasReadyFood then
        if isPromptValid(store, char) then
            if smartInteract(store, "Zeka: Eldeki Yemek Depolanıyor...", { expectDisappear = false, baseWait = 0.35 }) then
                KitchenAI.HasReadyFood = false
                KitchenAI.StoreFailCount = 0
                return true
            else
                KitchenAI.StoreFailCount = KitchenAI.StoreFailCount + 1
                if KitchenAI.StoreFailCount >= 2 and not KitchenAI.UsesClientInventory then
                    KitchenAI.HasReadyFood = false
                    KitchenAI.StoreFailCount = 0
                end
            end
            return false
        else
            setKitchenStatus("Zeka: Elde yemek var ama depo dolu/bulunamadı!")
            return false
        end
    end

    local readyFood = getPrompt(CONFIG.KitchenReadyKeywords, CONFIG.KitchenBlacklist, false)
    if isPromptValid(readyFood, char) then
        if isPromptValid(store, char) then
            if smartInteract(readyFood, "Zeka: Hazır Yemek Alınıyor...", {
                expectDisappear = true,
                expectGainKey = "ReadyFood",
                baseWait = 0.45,
            }) then
                KitchenAI.HasReadyFood = true

                if not isPromptValid(store, char) then
                    store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)
                end

                if isPromptValid(store, char) and smartInteract(store, "Zeka: Yemek Depolanıyor...", {
                    expectDisappear = false,
                    baseWait = 0.35,
                }) then
                    KitchenAI.HasReadyFood = false
                    KitchenAI.StoreFailCount = 0
                    return true
                end
            end
            return false
        else
            setKitchenStatus("Zeka: Hazır yemek var fakat depo uygun değil!")
        end
    end

    -- ==========================================
    -- 2. ÖNCELİK: MALZEME TOPLA VE PİŞİR
    -- ==========================================
    local stove = getPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false)

    -- İki malzeme de doğrulanmışsa direkt boş ocağa git
    if KitchenAI.HasBeef and KitchenAI.HasPotato then
        if isPromptValid(stove, char) then
            local cooked = smartInteract(stove, "Zeka: Malzemeler Ocağa Koyuluyor...", {
                expectDisappear = true,
                baseWait = 0.55,
            })
            if cooked then
                KitchenAI.HasBeef = false
                KitchenAI.HasPotato = false
                KitchenAI.FlipOrder = false
                return true
            elseif isPromptValid(stove, char) then
                -- KRİTİK DÜZELTME: Ocak hâlâ boş ve aktifse malzeme eksikliği/desync vardır!
                handleStoveDesync(char)
            end
        else
            setKitchenStatus("Zeka: Malzemeler hazır, boş ocak bekleniyor...")
        end
        return false
    end

    local beef = getPrompt(CONFIG.KitchenBeefKeywords, CONFIG.KitchenBlacklist, false)
    local potato = getPrompt(CONFIG.KitchenPotatoKeywords, CONFIG.KitchenBlacklist, false)

    local beefReady = KitchenAI.HasBeef or isPromptValid(beef, char)
    local potatoReady = KitchenAI.HasPotato or isPromptValid(potato, char)

    if isPromptValid(stove, char) and beefReady and potatoReady then
        local stovePos = getPromptPos(stove)
        if not stovePos then return false end

        -- SADECE eksik olan malzemeleri görev listesine ekle (elinde olanı asla tekrar alma)
        local tasks = {}
        if not KitchenAI.HasBeef and not KitchenAI.HasPotato then
            tasks = getOptimalIngredientOrder(myRoot.Position, beef, potato, stovePos) or {}
        elseif not KitchenAI.HasBeef then
            table.insert(tasks, { prompt = beef, flag = "HasBeef", key = "Beef", label = "Zeka: Eksik Et Alınıyor..." })
        elseif not KitchenAI.HasPotato then
            table.insert(tasks, { prompt = potato, flag = "HasPotato", key = "Potato", label = "Zeka: Eksik Patates Alınıyor..." })
        end

        for _, item in ipairs(tasks) do
            -- Adıma başlamadan önce tekrar kontrol et (zaten alındıysa atla)
            syncWithRealInventory(char)
            if not KitchenAI[item.flag] then
                local ok = smartInteract(item.prompt, item.label, {
                    expectDisappear = false,
                    expectGainKey = item.key,
                    baseWait = 0.45,
                })
                if not ok then
                    -- Eksik malzeme alınamadıysa ocağa boş gitme, anında çık
                    return false
                end
                KitchenAI[item.flag] = true
            end
        end

        -- Ocağa gitmeden önce iki malzemenin de gerçekten elimizde olduğunu son kez doğrula
        syncWithRealInventory(char)
        if not KitchenAI.HasBeef or not KitchenAI.HasPotato then
            return false
        end

        -- Malzeme toplarken ocağı başkası kaptıysa yeni boş ocak bul
        if not isPromptValid(stove, char) then
            stove = getPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false)
        end

        if isPromptValid(stove, char) then
            local cooked = smartInteract(stove, "Zeka: Ocağa Koyuluyor...", {
                expectDisappear = true,
                baseWait = 0.55,
            })
            if cooked then
                KitchenAI.HasBeef = false
                KitchenAI.HasPotato = false
                KitchenAI.FlipOrder = false
                return true
            elseif isPromptValid(stove, char) then
                handleStoveDesync(char)
            end
        else
            setKitchenStatus("Zeka: Hedef ocak doldu, yeni boş ocak bekleniyor...")
        end
        return false
    end

    -- ==========================================
    -- 3. DURUM: AKILLI BEKLEME RAPORLAMASI
    -- ==========================================
    if not beefReady and not potatoReady then
        setKitchenStatus("Zeka: Et ve Patates kalmadı, yenilenmesi bekleniyor...")
    elseif not beefReady then
        setKitchenStatus("Zeka: Et kalmadı, bekleniyor...")
    elseif not potatoReady then
        setKitchenStatus("Zeka: Patates kalmadı, bekleniyor...")
    elseif not isPromptValid(stove, char) then
        setKitchenStatus("Zeka: Tüm ocaklar dolu, yemeklerin pişmesi bekleniyor...")
    else
        setKitchenStatus("Zeka: Yeni mutfak eylemi bekleniyor...")
    end

    return false
end


    -- ==========================================
    -- 1. ÖNCELİK: HAZIR YEMEĞİ AL VE DEPOLA
    -- ==========================================
    local store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)

    -- Önceki turda yemek alınıp elde kaldıysa doğrudan depola
    if KitchenAI.HasReadyFood then
        if isPromptValid(store) then
            if smartInteract(store, "Zeka: Eldeki Yemek Depolanıyor...", false, 0.3) then
                KitchenAI.HasReadyFood = false
                return true
            end
            return false
        else
            setKitchenStatus("Zeka: Elde yemek var ama depo dolu/bulunamadı!")
            return false
        end
    end

    local readyFood = getPrompt(CONFIG.KitchenReadyKeywords, CONFIG.KitchenBlacklist, false)
    if isPromptValid(readyFood) then
        if isPromptValid(store) then
            if smartInteract(readyFood, "Zeka: Hazır Yemek Alınıyor...", true, 0.35) then
                KitchenAI.HasReadyFood = true

                -- Depoyu taze doğrula, kaybolduysa yeniden tara
                if not isPromptValid(store) then
                    store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)
                end

                if isPromptValid(store) and smartInteract(store, "Zeka: Yemek Depolanıyor...", false, 0.3) then
                    KitchenAI.HasReadyFood = false
                    return true
                end
            end
            return false
        else
            setKitchenStatus("Zeka: Hazır yemek var fakat depo dolu/uygun değil!")
            -- Depo dolu olsa bile boş ocak varsa pişirmeye devam etmek için aşağı inebilir
        end
    end

    -- ==========================================
    -- 2. ÖNCELİK: MALZEME TOPLA VE PİŞİR
    -- ==========================================
    local stove = getPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false)

    -- İki malzeme de zaten elimizdeyse direkt boş ocağa git
    if KitchenAI.HasBeef and KitchenAI.HasPotato then
        if isPromptValid(stove) then
            if smartInteract(stove, "Zeka: Eldeki Malzemeler Ocağa Koyuluyor...", true, 0.45) then
                KitchenAI.HasBeef = false
                KitchenAI.HasPotato = false
                return true
            end
        else
            setKitchenStatus("Zeka: Malzemeler hazır, boş ocak bekleniyor...")
        end
        return false
    end

    local beef = getPrompt(CONFIG.KitchenBeefKeywords, CONFIG.KitchenBlacklist, false)
    local potato = getPrompt(CONFIG.KitchenPotatoKeywords, CONFIG.KitchenBlacklist, false)

    if isPromptValid(stove) and (KitchenAI.HasBeef or isPromptValid(beef)) and (KitchenAI.HasPotato or isPromptValid(potato)) then
        local stovePos = getPromptPos(stove)
        if not stovePos then return false end

        -- Eksik malzemeleri belirle ve en kısa rotayı çıkar
        local tasks = {}
        if not KitchenAI.HasBeef and not KitchenAI.HasPotato then
            tasks = getOptimalIngredientOrder(myRoot.Position, beef, potato, stovePos) or {}
        elseif not KitchenAI.HasBeef then
            table.insert(tasks, { prompt = beef, flag = "HasBeef", label = "Zeka: Eksik Et Alınıyor..." })
        elseif not KitchenAI.HasPotato then
            table.insert(tasks, { prompt = potato, flag = "HasPotato", label = "Zeka: Eksik Patates Alınıyor..." })
        end

        -- Malzemeleri sırayla topla; biri başarısız olursa ocağa boş gitme
        for _, item in ipairs(tasks) do
            if not smartInteract(item.prompt, item.label, false, 0.25) then
                return false
            end
            KitchenAI[item.flag] = true
        end

        -- Malzeme toplarken ocağı başka biri kaptıysa anında yeni boş ocak bul
        if not isPromptValid(stove) then
            stove = getPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false)
        end

        if isPromptValid(stove) then
            if smartInteract(stove, "Zeka: Ocağa Koyuluyor...", true, 0.45) then
                KitchenAI.HasBeef = false
                KitchenAI.HasPotato = false
                return true
            end
        else
            setKitchenStatus("Zeka: Hedef ocak doldu, yeni boş ocak bekleniyor...")
        end
        return false
    end

    -- ==========================================
    -- 3. DURUM: AKILLI BEKLEME RAPORLAMASI (BLOKLAMADAN)
    -- ==========================================
    if not isPromptValid(beef) and not isPromptValid(potato) then
        setKitchenStatus("Zeka: Et ve Patates kalmadı, yenilenmesi bekleniyor...")
    elseif not isPromptValid(beef) then
        setKitchenStatus("Zeka: Et kalmadı, bekleniyor...")
    elseif not isPromptValid(potato) then
        setKitchenStatus("Zeka: Patates kalmadı, bekleniyor...")
    elseif not isPromptValid(stove) then
        setKitchenStatus("Zeka: Tüm ocaklar dolu, yemeklerin pişmesi bekleniyor...")
    else
        setKitchenStatus("Zeka: Yeni mutfak eylemi bekleniyor...")
    end

    -- Ana döngüyü kilitlememek için uzun task.wait(1) kaldırıldı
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
