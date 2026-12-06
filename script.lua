-- ==========================================
-- ROBLOX SQUID GAME X - KORUMA (GUARD) V40
-- (Hibrit Mutfak AI + Delta Envanter Algılama + Attachment Radarı)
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
        Title = "Guard V40 Hibrit AI",
        Text = "Mutfak tekli/çoklu taşıma AI ve Attachment radarı aktif edildi.",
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
    KitchenBeefKeywords = {"beef", "meat", "et", "steak", "raw beef"},
    KitchenPotatoKeywords = {"potato", "patates", "raw potato"},
    KitchenCookKeywords = {"cook", "pişir", "stove", "oven", "grill", "pot", "pan", "add"},
    KitchenStoreKeywords = {"store", "depo", "fridge", "tray", "drop", "serve", "deliver", "shelf"},
    KitchenReadyKeywords = {"cooked", "take food", "pick up food", "hazır", "meal", "dish", "plate"},
    
    BodyBlacklist = {"coffin", "tabut", "beef", "potato", "kitchen", "cook", "store", "food"},
    CoffinBlacklist = {"beef", "potato", "kitchen", "cook", "store", "food", "clean", "temizle", "door", "equip", "outfit", "buy", "shop", "exit"},
    KitchenBlacklist = {
        "coffin", "tabut", "body", "corpse", "ceset", "burn", "incinerator", "clean", 
        "sith", "skin", "equip", "buy", "outfit", "exit"
    },

    MovementMode = "Tween",
    TweenSpeed = 95,
    NoclipOnMove = true,
    MaxCleanDistance = 250,
    MaxFloorYDiff = 22
}

-- Standart R6/R15 uzuv isimleri (Delta envanter taramasında hariç tutulur)
local STANDARD_LIMBS = {
    Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
    LeftArm = true, RightArm = true, LeftLeg = true, RightLeg = true,
    LeftUpperArm = true, RightUpperArm = true, LeftLowerArm = true, RightLowerArm = true,
    LeftHand = true, RightHand = true, LeftUpperLeg = true, RightUpperLeg = true,
    LeftLowerLeg = true, RightLowerLeg = true, LeftFoot = true, RightFoot = true,
    HumanoidRootPart = true, Humanoid = true, Animate = true
}

local AI_State = {
    CoffinPhase = "PICKUP",
    CoffinLastChange = os.clock(),
    KitchenLastAction = os.clock(),
    LastPickedIngredient = nil, -- "BEEF" veya "POTATO"
    CarriedIngredients = { BEEF = false, POTATO = false },
    PromptCooldowns = {}
}

local Connections = {}
local MainLoopRunning = false
local ActiveTween = nil
local IsMoving = false 

-- ==========================================
-- ARAYÜZ (GUI)
-- ==========================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "SGX_Guard_V40_" .. tostring(math.random(100, 999))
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
FloatingBtn.Text = "GRD-40"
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
TitleLabel.Text = "SQUID GAME X | Koruma V40 AI"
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
StatusLabel.Text = " AI: V40 Bekliyor..."
StatusLabel.TextColor3 = Color3.fromRGB(255, 205, 85)
StatusLabel.Font = Enum.Font.GothamBold
StatusLabel.TextSize = 11
StatusLabel.TextXAlignment = Enum.TextXAlignment.Left
StatusLabel.Parent = MainFrame
Instance.new("UICorner", StatusLabel).CornerRadius = UDim.new(0, 8)

local function updateUIStatus(text)
    if StatusLabel then StatusLabel.Text = " AI: " .. text end
end

local ExecBtn = Instance.new("TextButton")
ExecBtn.Size = UDim2.new(1, -24, 0, 36)
ExecBtn.Position = UDim2.new(0, 12, 0, 86)
ExecBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
ExecBtn.Text = "1. OTO-İNFAZ (AKILLI HEDEF AI): KAPALI"
ExecBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
ExecBtn.Font = Enum.Font.GothamBold
ExecBtn.TextSize = 11
ExecBtn.Parent = MainFrame
Instance.new("UICorner", ExecBtn).CornerRadius = UDim.new(0, 8)

local CleanBtn = Instance.new("TextButton")
CleanBtn.Size = UDim2.new(1, -24, 0, 36)
CleanBtn.Position = UDim2.new(0, 12, 0, 128)
CleanBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
CleanBtn.Text = "2. BÖLGESEL TEMİZLİK (ROTA AI): KAPALI"
CleanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CleanBtn.Font = Enum.Font.GothamBold
CleanBtn.TextSize = 11
CleanBtn.Parent = MainFrame
Instance.new("UICorner", CleanBtn).CornerRadius = UDim.new(0, 8)

local BurnBtn = Instance.new("TextButton")
BurnBtn.Size = UDim2.new(1, -24, 0, 36)
BurnBtn.Position = UDim2.new(0, 12, 0, 170)
BurnBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
BurnBtn.Text = "3. OTO TABUT (ANTI-STUCK AI): KAPALI"
BurnBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
BurnBtn.Font = Enum.Font.GothamBold
BurnBtn.TextSize = 11
BurnBtn.Parent = MainFrame
Instance.new("UICorner", BurnBtn).CornerRadius = UDim.new(0, 8)

local KitchenBtn = Instance.new("TextButton")
KitchenBtn.Size = UDim2.new(1, -24, 0, 36)
KitchenBtn.Position = UDim2.new(0, 12, 0, 212)
KitchenBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
KitchenBtn.Text = "4. KITCHEN OTO-FARM (HİBRİT AI): KAPALI"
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
-- YARDIMCI FONKSİYONLAR & DELTA ENVANTER AI
-- ==========================================
local function getCharacterParts()
    local character = LocalPlayer.Character
    if not character then return nil, nil, nil end
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if rootPart and humanoid and humanoid.Health > 0 then return character, rootPart, humanoid end
    return nil, nil, nil
end

local function isSafePos(pos, myRootPos)
    if not pos or typeof(pos) ~= "Vector3" then return false end
    if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then return false end
    if myRootPos and pos.Y < (myRootPos.Y - 55) then return false end
    return true
end

local function matchesKeywords(str, keywords)
    local lower = string.lower(str or "")
    for _, kw in ipairs(keywords) do
        if string.find(lower, kw, 1, true) then return true end
    end
    return false
end

-- Karakter ve çantadaki tüm nesnelerin anlık haritasını çıkarır (Delta algılama için)
local function takeCarrySnapshot()
    local snap = {}
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            snap[item] = true
        end
    end
    if LocalPlayer.Character then
        for _, item in ipairs(LocalPlayer.Character:GetChildren()) do
            if not STANDARD_LIMBS[item.Name] and not item:IsA("Script") and not item:IsA("LocalScript") then
                snap[item] = true
            end
        end
    end
    return snap
end

-- Etkileşim sonrası karaktere veya çantaya yeni bir nesne eklenip eklenmediğini kontrol eder
local function hasNewCarriedObject(prevSnap)
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if not prevSnap[item] then return true, item end
        end
    end
    if LocalPlayer.Character then
        for _, item in ipairs(LocalPlayer.Character:GetChildren()) do
            if not prevSnap[item] and not STANDARD_LIMBS[item.Name] and not item:IsA("Script") and not item:IsA("LocalScript") then
                return true, item
            end
        end
    end
    return false, nil
end

-- Karakterin çantası, gövdesi (MeshPart/Part/Tool/Model) ve Attribute değerlerinde eşya arar
local function findInventoryItem(keywords, blacklist)
    local containers = {}
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then table.insert(containers, backpack) end
    if LocalPlayer.Character then table.insert(containers, LocalPlayer.Character) end

    for _, container in ipairs(containers) do
        for _, item in ipairs(container:GetChildren()) do
            if not STANDARD_LIMBS[item.Name] and not item:IsA("Script") and not item:IsA("LocalScript") then
                local name = string.lower(item.Name)
                local blocked = blacklist and matchesKeywords(name, blacklist)
                if not blocked and matchesKeywords(name, keywords) then
                    return item
                end
            end
        end
    end

    -- Karakter veya Oyuncu Attribute kontrolü (Örn: Carrying = "Beef")
    local targets = {LocalPlayer.Character, LocalPlayer}
    for _, obj in ipairs(targets) do
        if obj then
            local ok, attrs = pcall(function() return obj:GetAttributes() end)
            if ok and type(attrs) == "table" then
                for k, v in pairs(attrs) do
                    local combined = string.lower(tostring(k) .. " " .. tostring(v))
                    if matchesKeywords(combined, keywords) and (v == true or (type(v) == "string" and v ~= "") or (type(v) == "number" and v > 0)) then
                        return obj
                    end
                end
            end
        end
    end

    return nil
end

-- Karakterin elinde silah dışında herhangi bir mutfak nesnesi/aracı var mı kontrol eder
local function getAnyCarriedFoodObject()
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") and not matchesKeywords(item.Name, CONFIG.WeaponNames) then
                return item
            end
        end
    end
    if LocalPlayer.Character then
        for _, item in ipairs(LocalPlayer.Character:GetChildren()) do
            if item:IsA("Tool") and not matchesKeywords(item.Name, CONFIG.WeaponNames) then
                return item
            end
            if (item:IsA("Model") or item:IsA("BasePart")) and not STANDARD_LIMBS[item.Name] then
                if matchesKeywords(item.Name, {"beef", "potato", "meat", "food", "plate", "dish", "ingredient", "steak", "meal"}) then
                    return item
                end
            end
        end
    end
    return nil
end

local function equipSpecificItem(keywords, blacklist)
    local _, _, humanoid = getCharacterParts()
    local item = findInventoryItem(keywords, blacklist)
    if item and item:IsA("Tool") and humanoid then
        if item.Parent ~= LocalPlayer.Character then
            pcall(function() humanoid:EquipTool(item) end)
            task.wait(0.1)
        end
        return item
    end
    -- Eğer özel isimle bulunamadıysa elde tutulan yemek aracını kuşandır
    local anyFood = getAnyCarriedFoodObject()
    if anyFood and anyFood:IsA("Tool") and humanoid then
        if anyFood.Parent ~= LocalPlayer.Character then
            pcall(function() humanoid:EquipTool(anyFood) end)
            task.wait(0.1)
        end
        return anyFood
    end
    return nil
end

-- ==========================================
-- UZAMSAL AI: ATTACHMENT DESTEKLİ PROMPT SEÇİCİ
-- ==========================================
local function getPromptPos(desc)
    if not desc or not desc.Parent then return nil end
    local parent = desc.Parent
    if parent:IsA("Attachment") then
        return parent.WorldPosition
    elseif parent:IsA("BasePart") then
        return parent.Position
    elseif parent:IsA("Model") then
        if parent.PrimaryPart then return parent.PrimaryPart.Position end
        return parent:GetPivot().Position
    else
        local ancestorPart = parent:FindFirstAncestorWhichIsA("BasePart")
        if ancestorPart then return ancestorPart.Position end
        local ancestorModel = parent:FindFirstAncestorWhichIsA("Model")
        if ancestorModel then return ancestorModel:GetPivot().Position end
    end
    return nil
end

local function isPromptOnCooldown(prompt)
    local expiry = AI_State.PromptCooldowns[prompt]
    if expiry and os.clock() < expiry then return true end
    AI_State.PromptCooldowns[prompt] = nil
    return false
end

local function markPromptCooldown(prompt, seconds)
    if prompt then
        AI_State.PromptCooldowns[prompt] = os.clock() + (seconds or 2.0)
    end
end

local function getSmartPrompt(includeKws, excludeKws, ignoreEnabled, maxDistLimit)
    local _, myRoot, _ = getCharacterParts()
    local bestPrompt = nil
    local bestDist = maxDistLimit or math.huge

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Parent then
            if (ignoreEnabled or desc.Enabled) and not isPromptOnCooldown(desc) then
                local pos = getPromptPos(desc)
                if pos then
                    -- Kendi metni, nesne metni ve doğrudan ebeveyni kontrol edilir (Üst oda isimleri yanlış elemeyi önlemek için hariç)
                    local directText = string.lower((desc.ActionText or "") .. " " .. (desc.ObjectText or "") .. " " .. desc.Name .. " " .. desc.Parent.Name)
                    local searchText = directText
                    if desc.Parent:IsA("Attachment") and desc.Parent.Parent then
                        searchText = searchText .. " " .. string.lower(desc.Parent.Parent.Name)
                    end

                    local blacklisted = false
                    if excludeKws then
                        for _, ex in ipairs(excludeKws) do
                            if string.find(directText, ex, 1, true) then blacklisted = true; break end
                        end
                    end

                    if not blacklisted and includeKws then
                        local matched = false
                        for _, inc in ipairs(includeKws) do
                            if string.find(searchText, inc, 1, true) then matched = true; break end
                        end

                        if matched then
                            if myRoot then
                                local yDiff = math.abs(myRoot.Position.Y - pos.Y)
                                local dist = (myRoot.Position - pos).Magnitude
                                if yDiff <= CONFIG.MaxFloorYDiff and dist < bestDist then
                                    bestDist = dist
                                    bestPrompt = desc
                                end
                            else
                                return desc
                            end
                        end
                    end
                end
            end
        end
    end
    return bestPrompt
end

local function getOvenPrompt()
    local _, myRoot, _ = getCharacterParts()
    local bestPrompt = nil
    local bestDist = math.huge

    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") and desc.Enabled and not isPromptOnCooldown(desc) then
            local act = string.lower(desc.ActionText or "")
            local pName = desc.Parent and string.lower(desc.Parent.Name) or ""
            if act == "interact" or string.find(act, "burn") or string.find(pName, "burn") or string.find(pName, "incin") or string.find(pName, "oven") then
                if not string.find(pName, "door") and not string.find(pName, "exit") and not string.find(pName, "room") then
                    local pos = getPromptPos(desc)
                    if pos and myRoot then
                        local yDiff = math.abs(myRoot.Position.Y - pos.Y)
                        local dist = (myRoot.Position - pos).Magnitude
                        if yDiff <= CONFIG.MaxFloorYDiff and dist < bestDist then
                            bestDist = dist
                            bestPrompt = desc
                        end
                    elseif pos then
                        return desc
                    end
                end
            end
        end
    end
    return bestPrompt
end

-- ==========================================
-- COFFIN ROOM KONTROLÜ (V40 RADAR)
-- ==========================================
local function isInCoffinRoom(rootPart)
    if not rootPart then return false end
    local maxDistance = 75
    local maxYDiff = 20
    
    local ovenPrompt = getOvenPrompt()
    if ovenPrompt then
        local ovenPos = getPromptPos(ovenPrompt)
        if ovenPos and (rootPart.Position - ovenPos).Magnitude <= maxDistance and math.abs(rootPart.Position.Y - ovenPos.Y) <= maxYDiff then
            return true
        end
    end
    
    local coffinPrompt = getSmartPrompt(CONFIG.CoffinKeywords, CONFIG.CoffinBlacklist, false, maxDistance)
    if coffinPrompt then
        local coffinPos = getPromptPos(coffinPrompt)
        if coffinPos and (rootPart.Position - coffinPos).Magnitude <= maxDistance and math.abs(rootPart.Position.Y - coffinPos.Y) <= maxYDiff then
            return true
        end
    end
    return false
end

-- ==========================================
-- HAREKET MOTORU & ÇİFT KATMANLI PROMPT TETİKLEYİCİ
-- ==========================================
table.insert(Connections, RunService.Stepped:Connect(function()
    if IsMoving and CONFIG.NoclipOnMove and LocalPlayer.Character then
        for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
        end
    end
end))

local function moveToPosition(targetPos, speedMultiplier, customOffset)
    local _, rootPart, humanoid = getCharacterParts()
    if not rootPart or not humanoid then return false end
    if not isSafePos(targetPos, rootPart.Position) then return false end

    local multiplier = speedMultiplier or 1
    local safeOffset = customOffset or Vector3.new(0.6, 2.0, 0.6)
    local dest = targetPos + safeOffset

    if (rootPart.Position - dest).Magnitude <= 3.2 then
        return true
    end

    IsMoving = true 

    if CONFIG.MovementMode == "Teleport" then
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.CFrame = CFrame.new(dest)
        task.wait(0.2)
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
        task.wait(0.04) 
        rootPart.Anchored = originalAnchored 
        task.wait(0.04)
        
        return completed
    end
end

local function firePrompt(prompt, rootPart, targetPos, fastMode)
    if not prompt or not prompt.Parent or not targetPos then return false end
    
    local maxActDist = math.max((prompt.MaxActivationDistance or 10) + 12, 26)
    local distance = (rootPart.Position - targetPos).Magnitude
    if distance > maxActDist then return false end 
    
    if not fastMode then
        local lookPos = Vector3.new(targetPos.X, rootPart.Position.Y, targetPos.Z)
        pcall(function() rootPart.CFrame = CFrame.lookAt(rootPart.Position, lookPos) end)
        task.wait(0.08)
    end
    
    if prompt and prompt.Parent and prompt:IsDescendantOf(Workspace) then
        local origHold = prompt.HoldDuration or 0
        local origLoS = prompt.RequiresLineOfSight
        pcall(function() prompt.RequiresLineOfSight = false end)
        
        if typeof(fireproximityprompt) == "function" then
            pcall(function() fireproximityprompt(prompt, 1, true) end)
            if origHold > 0 then
                task.wait(math.min(origHold + 0.05, 0.6))
                pcall(function() fireproximityprompt(prompt, 1, true) end)
            end
        else
            pcall(function() prompt:InputHoldBegin() end)
            task.wait(origHold > 0 and (origHold + 0.05) or 0.12)
            pcall(function() prompt:InputHoldEnd() end)
        end
        
        pcall(function() prompt.RequiresLineOfSight = origLoS end)
        return true
    end
    return false
end

-- ==========================================
-- GÖREV 1: OTO-İNFAZ (AKILLI HEDEF SKORLAMA AI)
-- ==========================================
local function equipWeapon()
    local _, _, humanoid = getCharacterParts()
    local function checkTool(tool)
        if not tool:IsA("Tool") then return false end
        local lowerName = string.lower(tool.Name)
        for _, w in ipairs(CONFIG.WeaponNames) do if string.find(lowerName, w, 1, true) then return true end end
        return false
    end
    
    if LocalPlayer.Character then
        for _, tool in ipairs(LocalPlayer.Character:GetChildren()) do if checkTool(tool) then return tool end end
    end
    local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
    if backpack and humanoid then
        for _, tool in ipairs(backpack:GetChildren()) do
            if checkTool(tool) then pcall(function() humanoid:EquipTool(tool) end) return tool end
        end
    end
    return nil
end

local function findBestEliminatedTarget(myRoot)
    local bestChar = nil
    local bestDist = math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character and plr.Character:FindFirstChild("Humanoid") and plr.Character.Humanoid.Health > 0 then
            local tRoot = plr.Character:FindFirstChild("HumanoidRootPart")
            if tRoot then
                local isEliminated = false
                for _, desc in ipairs(plr.Character:GetDescendants()) do
                    if (desc:IsA("Highlight") and desc.FillColor.R > 0.5 and desc.FillColor.G < 0.5)
                        or (desc:IsA("TextLabel") and string.find(string.lower(desc.Text), "eliminated")) then
                        isEliminated = true
                        break
                    end
                end
                if isEliminated then
                    local dist = (myRoot.Position - tRoot.Position).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        bestChar = plr.Character
                    end
                end
            end
        end
    end
    return bestChar
end

local function checkAndExecuteTargets()
    if not genv.AutoGuardExecute then return false end
    local _, rootPart, humanoid = getCharacterParts()
    if not rootPart then return false end

    local targetChar = findBestEliminatedTarget(rootPart)
    if not targetChar then return false end

    local weapon = equipWeapon()
    if not weapon then updateUIStatus("İnfaz AI: Silah Aranıyor..."); return false end
    task.wait(0.15)
    
    updateUIStatus("İnfaz AI: " .. targetChar.Name)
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
            local standPos = aimPos + (forwardDir * 8)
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

-- ==========================================
-- GÖREV 2: BÖLGESEL BEDEN TEMİZLİĞİ (ROTA AI)
-- ==========================================
local function checkAndCleanBodies()
    if not genv.AutoGuardClean then return false end
    local _, myRoot, _ = getCharacterParts()
    if not myRoot then return false end

    local bodyPrompt = getSmartPrompt(CONFIG.BodyKeywords, CONFIG.BodyBlacklist, false, CONFIG.MaxCleanDistance)
    if bodyPrompt then
        local targetPos = getPromptPos(bodyPrompt)
        if isSafePos(targetPos, myRoot.Position) then
            updateUIStatus("Temizlik AI: En Yakın Hedef...")
            if moveToPosition(targetPos, 1.6) then
                local _, rPart, _ = getCharacterParts()
                if rPart then 
                    firePrompt(bodyPrompt, rPart, targetPos, true)
                    task.wait(0.12)
                    if bodyPrompt and bodyPrompt.Parent and bodyPrompt.Enabled then
                        firePrompt(bodyPrompt, rPart, targetPos, true)
                        markPromptCooldown(bodyPrompt, 1.5)
                    end
                    return true 
                end
            end
        end
    end
    return false
end

-- ==========================================
-- GÖREV 3: OTO TABUT (ANTI-STUCK DURUM MAKİNESİ)
-- ==========================================
local function setCoffinPhase(newPhase)
    AI_State.CoffinPhase = newPhase
    AI_State.CoffinLastChange = os.clock()
end

local function checkAndBurnCoffins()
    if not genv.AutoGuardBurn then return false end
    local _, myRoot, _ = getCharacterParts()
    if not myRoot then return false end
    
    if not isInCoffinRoom(myRoot) then
        updateUIStatus("Tabut AI: Coffin Room bekleniyor!")
        task.wait(1.2)
        return false 
    end

    if os.clock() - AI_State.CoffinLastChange > 10 then
        setCoffinPhase("PICKUP")
    end
    
    if AI_State.CoffinPhase == "PICKUP" then
        local coffinPrompt = getSmartPrompt(CONFIG.CoffinKeywords, CONFIG.CoffinBlacklist, false, 80)
        if coffinPrompt then
            local targetPos = getPromptPos(coffinPrompt)
            if targetPos then
                updateUIStatus("Tabut AI [1/3]: Alınıyor")
                if moveToPosition(targetPos, 0.85) then 
                    local _, rPart, _ = getCharacterParts()
                    if rPart then 
                        firePrompt(coffinPrompt, rPart, targetPos, false)
                        task.wait(0.45)
                        if coffinPrompt and coffinPrompt.Parent and coffinPrompt.Enabled then
                            firePrompt(coffinPrompt, rPart, targetPos, true)
                            task.wait(0.35)
                        end
                        setCoffinPhase("WALK_TO_OVEN")
                        return true
                    end
                end
            end
        else
            updateUIStatus("Tabut AI: Yeni tabut bekleniyor...")
        end

    elseif AI_State.CoffinPhase == "WALK_TO_OVEN" then
        updateUIStatus("Tabut AI [2/3]: Fırına Gidiliyor")
        local ovenPos
        local ovenP = getOvenPrompt()
        if ovenP then ovenPos = getPromptPos(ovenP) end
        
        if not ovenPos then
            for _, desc in ipairs(Workspace:GetDescendants()) do
                if desc:IsA("ParticleEmitter") or desc:IsA("Fire") then
                    local pN = desc.Parent and string.lower(desc.Parent.Name) or ""
                    if string.find(pN, "burn") or string.find(pN, "oven") or string.find(pN, "fire") then
                        ovenPos = desc.Parent.Position
                        break
                    end
                end
            end
        end
        
        if ovenPos then
            if moveToPosition(ovenPos, 0.85) then
                task.wait(0.2) 
                setCoffinPhase("BURN")
                return true
            end
        else
            updateUIStatus("Tabut AI: Fırın bulunamadı, sıfırlanıyor")
            setCoffinPhase("PICKUP")
        end

    elseif AI_State.CoffinPhase == "BURN" then
        updateUIStatus("Tabut AI [3/3]: Yakılıyor")
        local burnPrompt = getOvenPrompt()
        if burnPrompt then
            local targetPos = getPromptPos(burnPrompt)
            if targetPos then
                local _, rPart, _ = getCharacterParts()
                if rPart then 
                    firePrompt(burnPrompt, rPart, targetPos, false)
                    task.wait(1.1) 
                    setCoffinPhase("PICKUP")
                    return true
                end
            end
        else
            setCoffinPhase("PICKUP")
        end
    end
    
    return false
end

-- ==========================================
-- GÖREV 4: HİBRİT AKILLI KITCHEN AI
-- (Tekli ve Çoklu Taşıma + Delta Doğrulama)
-- ==========================================
-- Malzemeyi 2 hızlı deneme ile almaya çalışır; isim veya Delta nesne değişimiyle doğrular
local function tryGrabIngredient(tag, label, keywords)
    local prompt = getSmartPrompt(keywords, CONFIG.KitchenBlacklist, false, 150)
    if not prompt then return false end

    local pos = getPromptPos(prompt)
    if not pos then return false end

    for attempt = 1, 2 do
        if not genv.AutoKitchen then return false end
        if findInventoryItem(keywords, CONFIG.KitchenBlacklist) then
            AI_State.CarriedIngredients[tag] = true
            AI_State.LastPickedIngredient = tag
            return true
        end

        updateUIStatus(string.format("Mutfak AI: %s Alınıyor (%d/2)", label, attempt))
        if moveToPosition(pos, 0.8, Vector3.new(0.4, 1.8, 0.4)) then
            local _, rPart, _ = getCharacterParts()
            if rPart then
                local snapBefore = takeCarrySnapshot()
                firePrompt(prompt, rPart, pos, attempt > 1)

                local waitStart = os.clock()
                while os.clock() - waitStart < 0.45 do
                    local byName = findInventoryItem(keywords, CONFIG.KitchenBlacklist)
                    local byDelta = hasNewCarriedObject(snapBefore)
                    if byName or byDelta then
                        AI_State.CarriedIngredients[tag] = true
                        AI_State.LastPickedIngredient = tag
                        return true
                    end
                    task.wait(0.08)
                end
            end
        end
    end

    -- Eğer 2 denemede de alınamadıysa (ör. eller doluysa veya kutu boşsa) kısa bekleme listesine al
    markPromptCooldown(prompt, 1.5)
    return false
end

local function depositOrCookAtStove(stovePrompt)
    local stovePos = getPromptPos(stovePrompt)
    if not stovePos then return false end

    updateUIStatus("Mutfak AI: Ocağa Götürülüyor / Pişiriliyor...")
    if moveToPosition(stovePos, 0.8, Vector3.new(0.4, 1.8, 0.4)) then
        local _, rPart, _ = getCharacterParts()
        if rPart then
            -- 1) Doğrudan ocağı tetikle
            firePrompt(stovePrompt, rPart, stovePos, false)
            task.wait(0.3)

            -- 2) Elde hâlâ biftek varsa kuşandırıp ocağı tekrar tetikle
            if findInventoryItem(CONFIG.KitchenBeefKeywords, CONFIG.KitchenBlacklist) then
                equipSpecificItem(CONFIG.KitchenBeefKeywords, CONFIG.KitchenBlacklist)
                firePrompt(stovePrompt, rPart, stovePos, true)
                task.wait(0.25)
            end

            -- 3) Elde hâlâ patates veya başka gıda varsa kuşandırıp ocağı tetikle
            if findInventoryItem(CONFIG.KitchenPotatoKeywords, CONFIG.KitchenBlacklist) or getAnyCarriedFoodObject() then
                equipSpecificItem(CONFIG.KitchenPotatoKeywords, CONFIG.KitchenBlacklist)
                firePrompt(stovePrompt, rPart, stovePos, true)
                task.wait(0.25)
            end

            AI_State.CarriedIngredients.BEEF = false
            AI_State.CarriedIngredients.POTATO = false
            AI_State.LastPickedIngredient = nil
            return true
        end
    end
    return false
end

local function checkAndKitchenFarm()
    if not genv.AutoKitchen then return false end
    local _, myRoot, _ = getCharacterParts()
    if not myRoot then return false end

    -- 1. ADIM: Hazır/Pişmiş yemek varsa önce onu al ve depola
    local holdingCooked = findInventoryItem(CONFIG.KitchenReadyKeywords, CONFIG.KitchenBlacklist)
    local readyFoodPrompt = getSmartPrompt(CONFIG.KitchenReadyKeywords, CONFIG.KitchenBlacklist, false, 150)
    local storePrompt = getSmartPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false, 150)

    if (holdingCooked or readyFoodPrompt) and storePrompt then
        if not holdingCooked and readyFoodPrompt then
            local readyPos = getPromptPos(readyFoodPrompt)
            if readyPos then
                updateUIStatus("Mutfak AI: Pişmiş Yemek Alınıyor...")
                if moveToPosition(readyPos, 0.8) then
                    local _, rPart, _ = getCharacterParts()
                    if rPart then firePrompt(readyFoodPrompt, rPart, readyPos, false) end
                    task.wait(0.3)
                end
            end
        end

        local storePos = getPromptPos(storePrompt)
        if storePos then
            updateUIStatus("Mutfak AI: Yemek Depolanıyor...")
            if moveToPosition(storePos, 0.8) then
                local _, rPart, _ = getCharacterParts()
                if rPart then
                    equipSpecificItem(CONFIG.KitchenReadyKeywords, CONFIG.KitchenBlacklist)
                    firePrompt(storePrompt, rPart, storePos, false)
                    task.wait(0.3)
                end
            end
            AI_State.CarriedIngredients.BEEF = false
            AI_State.CarriedIngredients.POTATO = false
            AI_State.LastPickedIngredient = nil
            return true
        end
    end

    -- 2. ADIM: Envanter ve El durumunu gerçek zamanlı analiz et
    local hasBeef = (findInventoryItem(CONFIG.KitchenBeefKeywords, CONFIG.KitchenBlacklist) ~= nil) or AI_State.CarriedIngredients.BEEF
    local hasPotato = (findInventoryItem(CONFIG.KitchenPotatoKeywords, CONFIG.KitchenBlacklist) ~= nil) or AI_State.CarriedIngredients.POTATO
    local holdingAnyFood = getAnyCarriedFoodObject() ~= nil
    local stovePrompt = getSmartPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false, 150)

    -- Durum A: İki malzeme de elde -> Doğrudan ocağa git!
    if hasBeef and hasPotato then
        if stovePrompt then
            return depositOrCookAtStove(stovePrompt)
        end
        updateUIStatus("Mutfak AI: [Et:✓ Patates:✓] Ocak bekleniyor...")
        task.wait(0.5)
        return false
    end

    -- Durum B: Sadece Biftek elde -> Patatesi almayı dene; alınamıyorsa (tek eşya limiti) Bifteği ocağa bırak!
    if hasBeef and not hasPotato then
        local gotPotato = tryGrabIngredient("POTATO", "Patates", CONFIG.KitchenPotatoKeywords)
        if gotPotato and stovePrompt then
            return depositOrCookAtStove(stovePrompt)
        elseif stovePrompt then
            -- Sunucu aynı anda 2 eşya taşımaya izin vermiyorsa eldeki bifteği ocağa koy
            return depositOrCookAtStove(stovePrompt)
        end
    end

    -- Durum C: Sadece Patates elde -> Bifteği almayı dene; alınamıyorsa (tek eşya limiti) Patatesi ocağa bırak!
    if hasPotato and not hasBeef then
        local gotBeef = tryGrabIngredient("BEEF", "Biftek", CONFIG.KitchenBeefKeywords)
        if gotBeef and stovePrompt then
            return depositOrCookAtStove(stovePrompt)
        elseif stovePrompt then
            -- Sunucu aynı anda 2 eşya taşımaya izin vermiyorsa eldeki patatesi ocağa koy
            return depositOrCookAtStove(stovePrompt)
        end
    end

    -- Durum D: İsimsiz bir gıda nesnesi elde tutuluyorsa -> Diğer malzemeyi dene, olmazsa ocağa götür
    if holdingAnyFood and not hasBeef and not hasPotato then
        local gotOther = tryGrabIngredient("BEEF", "Biftek", CONFIG.KitchenBeefKeywords)
            or tryGrabIngredient("POTATO", "Patates", CONFIG.KitchenPotatoKeywords)
        if stovePrompt then
            return depositOrCookAtStove(stovePrompt)
        end
    end

    -- Durum E: Eller tamamen boş -> Sırayla Biftek ve Patates topla (biri alınamazsa diğeri engellenmez)
    local pickedBeef = tryGrabIngredient("BEEF", "Biftek", CONFIG.KitchenBeefKeywords)
    local pickedPotato = tryGrabIngredient("POTATO", "Patates", CONFIG.KitchenPotatoKeywords)

    if pickedBeef or pickedPotato then
        if stovePrompt then
            return depositOrCookAtStove(stovePrompt)
        end
        return true
    end

    -- Durum F: Malzemeler zaten ocağa konduysa ve ocakta "Cook" prompt'u aktifse pişirmeyi başlat
    if stovePrompt then
        local actText = string.lower((stovePrompt.ActionText or "") .. " " .. (stovePrompt.ObjectText or ""))
        if string.find(actText, "cook") or string.find(actText, "pişir") or string.find(actText, "start") then
            return depositOrCookAtStove(stovePrompt)
        end
    end

    updateUIStatus("Mutfak AI: Malzeme veya ocak bekleniyor...")
    task.wait(0.5)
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
            
            if not acted then
                updateUIStatus("AI Beklemede...")
                task.wait(0.35)
            else
                task.wait(0.15)
            end
        end)
        if not ok then task.wait(0.8) end
    end
    MainLoopRunning = false
    updateUIStatus("Durduruldu")
end

local function triggerLoop()
    if not MainLoopRunning and (genv.AutoGuardExecute or genv.AutoGuardClean or genv.AutoGuardBurn or genv.AutoKitchen) then
        task.spawn(startGuardLogicLoop)
    end
end

-- ==========================================
-- BUTON ETKİLEŞİMLERİ
-- ==========================================
FloatingBtn.Activated:Connect(function() MainFrame.Visible = not MainFrame.Visible end)
CloseBtn.Activated:Connect(function() MainFrame.Visible = false end)

ExecBtn.Activated:Connect(function()
    genv.AutoGuardExecute = not genv.AutoGuardExecute
    if genv.AutoGuardExecute then
        ExecBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95)
        ExecBtn.Text = "1. OTO-İNFAZ (AKILLI HEDEF AI): AÇIK"
        triggerLoop()
    else
        ExecBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
        ExecBtn.Text = "1. OTO-İNFAZ (AKILLI HEDEF AI): KAPALI"
    end
end)

CleanBtn.Activated:Connect(function()
    genv.AutoGuardClean = not genv.AutoGuardClean
    if genv.AutoGuardClean then
        CleanBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95)
        CleanBtn.Text = "2. BÖLGESEL TEMİZLİK (ROTA AI): AÇIK"
        triggerLoop()
    else
        CleanBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
        CleanBtn.Text = "2. BÖLGESEL TEMİZLİK (ROTA AI): KAPALI"
    end
end)

BurnBtn.Activated:Connect(function()
    genv.AutoGuardBurn = not genv.AutoGuardBurn
    if genv.AutoGuardBurn then 
        setCoffinPhase("PICKUP")
        BurnBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95)
        BurnBtn.Text = "3. OTO TABUT (ANTI-STUCK AI): AÇIK"
        triggerLoop()
    else 
        BurnBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
        BurnBtn.Text = "3. OTO TABUT (ANTI-STUCK AI): KAPALI"
    end
end)

KitchenBtn.Activated:Connect(function()
    genv.AutoKitchen = not genv.AutoKitchen
    if genv.AutoKitchen then 
        AI_State.CarriedIngredients.BEEF = false
        AI_State.CarriedIngredients.POTATO = false
        AI_State.LastPickedIngredient = nil
        table.clear(AI_State.PromptCooldowns)
        KitchenBtn.BackgroundColor3 = Color3.fromRGB(46, 170, 95)
        KitchenBtn.Text = "4. KITCHEN OTO-FARM (HİBRİT AI): AÇIK"
        triggerLoop()
    else 
        KitchenBtn.BackgroundColor3 = Color3.fromRGB(180, 50, 60)
        KitchenBtn.Text = "4. KITCHEN OTO-FARM (HİBRİT AI): KAPALI"
    end
end)

ModeBtn.Activated:Connect(function()
    if CONFIG.MovementMode == "Tween" then 
        CONFIG.MovementMode = "Teleport"
        ModeBtn.Text = "Hareket: Teleport"
    else 
        CONFIG.MovementMode = "Tween"
        ModeBtn.Text = "Hareket: Tween (Akıcı)"
    end
end)

genv.GuardCleanup = function()
    genv.AutoGuardExecute = false
    genv.AutoGuardClean = false
    genv.AutoGuardBurn = false
    genv.AutoKitchen = false
    if ActiveTween then pcall(function() ActiveTween:Cancel() end) end
    pcall(function()
        if Camera then Camera.CameraType = Enum.CameraType.Custom end
        UserInputService.MouseBehavior = Enum.MouseBehavior.Default
    end)
    for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
    table.clear(Connections)
    if ScreenGui and ScreenGui.Parent then ScreenGui:Destroy() end
end
