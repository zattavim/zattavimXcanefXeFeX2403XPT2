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

llocal CONFIG = {
    WeaponNames = {
        "mps-5", "vector-9", "golden mps-5", "beatblaster", "skull spray",
        "ar-47", "m4", "aux-9", "raptor-12", "revolver", "gun", "pistol", "weapon", "silah", "rifle", "shotgun"
    },
    BodyKeywords = {"clean", "temizle", "body", "corpse", "ceset"},
    CoffinKeywords = {"coffin", "tabut", "box", "pick up", "grab", "take"},
    BurnKeywords = {"burn", "incinerator", "fire", "yak", "fırın", "furnace", "cremat"},
    KitchenBeefKeywords = {"beef", "meat", "et"},
    KitchenPotatoKeywords = {"potato", "patates"},
    KitchenCookKeywords = {"cook", "pişir", "stove", "oven"},
    KitchenStoreKeywords = {"store", "depo", "fridge", "tray", "drop"},
    KitchenReadyKeywords = {"cooked", "take food", "pick up food", "hazır"},

    BodyBlacklist = {"coffin", "tabut", "beef", "potato", "kitchen", "cook", "store", "food", "door", "exit"},
    CoffinBlacklist = {
        "beef", "meat", "potato", "patates", "kitchen", "cook", "stove", "store", "fridge", "tray", "food",
        "clean", "temizle", "door", "room", "equip", "outfit", "buy", "shop", "exit"
    },
    KitchenBlacklist = {
        "coffin", "tabut", "body", "corpse", "ceset", "burn", "incinerator", "furnace", "clean",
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
-- ÇEKİRDEK MOTOR V2: PROMPT ÖNBELLEĞİ, RADAR VE HAREKET
-- (isSafePos -> firePrompt arasındaki tüm bloğun yerine yapıştırın)
-- ==========================================
local isSafePos, getPromptPos, getPrompt, getOvenPrompt, isInCoffinRoom, getCharacterParts, moveToPosition, firePrompt
do
    -- ------------------------------------------
    -- 1. OLAY TABANLI PROMPT ÖNBELLEĞİ (Workspace:GetDescendants() yerine 200x hızlı)
    -- ------------------------------------------
    local PromptCache = {}
    local NoclipSaved = {}

    local function registerPrompt(inst)
        if inst and inst:IsA("ProximityPrompt") then
            PromptCache[inst] = true
        end
    end

    local function unregisterPrompt(inst)
        if PromptCache[inst] then
            PromptCache[inst] = nil
        end
    end

    -- Başlangıçta yalnızca 1 kez tara, sonrasında olaylarla canlı takip et
    for _, desc in ipairs(Workspace:GetDescendants()) do
        if desc:IsA("ProximityPrompt") then
            PromptCache[desc] = true
        end
    end
    table.insert(Connections, Workspace.DescendantAdded:Connect(registerPrompt))
    table.insert(Connections, Workspace.DescendantRemoving:Connect(unregisterPrompt))

    -- ------------------------------------------
    -- 2. GÜVENLİ POZİSYON VE KARAKTER YARDIMCILARI
    -- ------------------------------------------
    isSafePos = function(pos, myRootPos)
        if not pos or typeof(pos) ~= "Vector3" then return false end
        if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then return false end
        if myRootPos and pos.Y < (myRootPos.Y - 55) then return false end
        return true
    end

    getCharacterParts = function()
        local character = LocalPlayer.Character
        if not character then return nil, nil, nil end
        local rootPart = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if rootPart and humanoid and humanoid.Health > 0 then
            return character, rootPart, humanoid
        end
        return nil, nil, nil
    end

    -- BasePart, Model ve Attachment destekli konum okuyucu
    getPromptPos = function(desc)
        if not desc or not desc.Parent then return nil end
        local parent = desc.Parent
        if parent:IsA("BasePart") then
            return parent.Position
        elseif parent:IsA("Attachment") then
            return parent.WorldPosition
        elseif parent:IsA("Model") then
            if parent.PrimaryPart then
                return parent.PrimaryPart.Position
            end
            local ok, cf = pcall(function() return parent:GetPivot() end)
            if ok and cf then return cf.Position end
        end
        return nil
    end

    -- ------------------------------------------
    -- 3. KELİME-SINIRI VE ÇAPRAZ FİLTRELİ PROMPT ARAMA
    -- ------------------------------------------
    local function getPromptSearchText(desc)
        local parent = desc.Parent
        local pName = parent and parent.Name or ""
        local gpName = (parent and parent.Parent) and parent.Parent.Name or ""
        local ggpName = (parent and parent.Parent and parent.Parent.Parent) and parent.Parent.Parent.Name or ""
        local raw = (desc.ActionText or "") .. " " .. (desc.ObjectText or "") .. " " .. desc.Name .. " " .. pName .. " " .. gpName .. " " .. ggpName
        return string.lower(raw)
    end

    -- Kısa kelimeler ("et", "yak", "box") için tam kelime sınırı: "get potato" asla "et" ile eşleşmez!
    local function matchesIncludeKeyword(fullText, paddedText, kw)
        local k = string.lower(kw)
        if #k <= 3 then
            return string.find(paddedText, " " .. k .. " ", 1, true) ~= nil
        end
        return string.find(fullText, k, 1, true) ~= nil
    end

    -- Mutfak içi alt-görevlerin birbiriyle çakışmasını kesin engelleyen çapraz koruma
    local KITCHEN_CROSS_EXCLUDE = {
        Beef   = {"potato", "patates", "cook", "pişir", "stove", "oven", "store", "depo", "fridge", "tray", "cooked", "ready", "hazır"},
        Potato = {"beef", "meat", "cook", "pişir", "stove", "oven", "store", "depo", "fridge", "tray", "cooked", "ready", "hazır"},
        Cook   = {"beef", "meat", "potato", "patates", "store", "depo", "fridge", "tray", "cooked", "take food", "pick up food", "hazır"},
        Store  = {"beef", "meat", "potato", "patates", "cook", "pişir", "stove", "oven", "cooked", "take food", "pick up food"},
        Ready  = {"beef", "meat", "potato", "patates", "store", "depo", "fridge", "drop"},
    }

    local function getAutoCrossExclude(includeKws)
        if includeKws == CONFIG.KitchenBeefKeywords then return KITCHEN_CROSS_EXCLUDE.Beef end
        if includeKws == CONFIG.KitchenPotatoKeywords then return KITCHEN_CROSS_EXCLUDE.Potato end
        if includeKws == CONFIG.KitchenCookKeywords then return KITCHEN_CROSS_EXCLUDE.Cook end
        if includeKws == CONFIG.KitchenStoreKeywords then return KITCHEN_CROSS_EXCLUDE.Store end
        if includeKws == CONFIG.KitchenReadyKeywords then return KITCHEN_CROSS_EXCLUDE.Ready end
        return nil
    end

    local function isBlacklisted(fullText, list)
        if not list then return false end
        for _, ex in ipairs(list) do
            if string.find(fullText, string.lower(ex), 1, true) then
                return true
            end
        end
        return false
    end

    -- En yakın geçerli ve güvenli prompt'u döndürür (rastgele ilk eşleşme yerine!)
    getPrompt = function(includeKws, excludeKws, ignoreEnabled)
        local char, myRoot = getCharacterParts()
        local myPos = myRoot and myRoot.Position or nil
        local crossEx = getAutoCrossExclude(includeKws)

        local bestPrompt = nil
        local bestDist = math.huge

        for desc in pairs(PromptCache) do
            if not desc or not desc.Parent or not desc:IsDescendantOf(Workspace) then
                PromptCache[desc] = nil
            elseif (ignoreEnabled or desc.Enabled) and not (char and desc:IsDescendantOf(char)) then
                local parent = desc.Parent
                if parent:IsA("BasePart") or parent:IsA("Model") or parent:IsA("Attachment") then
                    local fullText = getPromptSearchText(desc)

                    if not isBlacklisted(fullText, excludeKws) and not isBlacklisted(fullText, crossEx) then
                        local matched = false
                        if includeKws then
                            local padded = " " .. string.gsub(fullText, "[%p%c]", " ") .. " "
                            for _, inc in ipairs(includeKws) do
                                if matchesIncludeKeyword(fullText, padded, inc) then
                                    matched = true
                                    break
                                end
                            end
                        end

                        if matched then
                            local pos = getPromptPos(desc)
                            if pos and isSafePos(pos, myPos) then
                                if not myPos then
                                    return desc
                                end
                                local dist = (myPos - pos).Magnitude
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

        return bestPrompt
    end

    -- Mutfak ocağı veya sıradan "Interact" düğmeleriyle asla karışmayan akıllı Tabut Fırını bulucu
    local OVEN_EXCLUDE = {
        "door", "exit", "room", "kitchen", "cook", "pişir", "stove",
        "beef", "meat", "potato", "patates", "food", "store", "fridge", "tray",
        "clean", "temizle", "buy", "shop", "equip", "outfit"
    }

    getOvenPrompt = function()
        local char, myRoot = getCharacterParts()
        local myPos = myRoot and myRoot.Position or nil

        local bestPrompt = nil
        local bestDist = math.huge

        for desc in pairs(PromptCache) do
            if not desc or not desc.Parent or not desc:IsDescendantOf(Workspace) then
                PromptCache[desc] = nil
            elseif desc.Enabled and not (char and desc:IsDescendantOf(char)) then
                local parent = desc.Parent
                if parent:IsA("BasePart") or parent:IsA("Model") or parent:IsA("Attachment") then
                    local fullText = getPromptSearchText(desc)
                    if not isBlacklisted(fullText, OVEN_EXCLUDE) then
                        local act = string.lower(desc.ActionText or "")
                        local padded = " " .. string.gsub(fullText, "[%p%c]", " ") .. " "

                        local hasOvenKeyword = string.find(fullText, "burn", 1, true)
                            or string.find(fullText, "incin", 1, true)
                            or string.find(fullText, "furnace", 1, true)
                            or string.find(fullText, "cremat", 1, true)
                            or string.find(fullText, "fırın", 1, true)
                            or string.find(fullText, "oven", 1, true)
                            or string.find(padded, " yak ", 1, true)

                        -- "interact" yalnızca yakıcı/tabut bağlamı taşıyorsa kabul edilir
                        local isContextInteract = (act == "interact") and (
                            hasOvenKeyword
                            or string.find(fullText, "coffin", 1, true)
                            or string.find(fullText, "fire", 1, true)
                        )

                        if hasOvenKeyword or isContextInteract then
                            local pos = getPromptPos(desc)
                            if pos and isSafePos(pos, myPos) then
                                if not myPos then
                                    return desc
                                end
                                local dist = (myPos - pos).Magnitude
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

        return bestPrompt
    end

    -- ------------------------------------------
    -- 4. COFFIN ROOM RADARI
    -- ------------------------------------------
    isInCoffinRoom = function(rootPart)
        if not rootPart or typeof(rootPart) ~= "Instance" or not rootPart.Parent then
            return false
        end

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

    -- ------------------------------------------
    -- 5. KENDİNİ ONARAN NOCLIP & HAREKET MOTORU
    -- ------------------------------------------
    local function restoreNoclip()
        for part, origCollide in pairs(NoclipSaved) do
            if part and part.Parent and part:IsA("BasePart") then
                pcall(function() part.CanCollide = origCollide end)
            end
            NoclipSaved[part] = nil
        end
    end

    table.insert(Connections, RunService.Stepped:Connect(function()
        if IsMoving and CONFIG.NoclipOnMove and LocalPlayer.Character then
            for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    if NoclipSaved[part] == nil then
                        NoclipSaved[part] = true
                    end
                    part.CanCollide = false
                end
            end
        elseif next(NoclipSaved) ~= nil then
            restoreNoclip()
        end
    end))

    moveToPosition = function(targetPos, speedMultiplier)
        local _, rootPart, humanoid = getCharacterParts()
        if not rootPart or not humanoid then return false end
        if not isSafePos(targetPos, rootPart.Position) then return false end

        local multiplier = speedMultiplier or 1
        local safeOffset = Vector3.new(1.0, 2.5, 1.0)
        local dest = targetPos + safeOffset

        -- Zaten hedef noktanın hemen dibindeysek gereksiz tween başlatma
        local initialDist = (rootPart.Position - dest).Magnitude
        if initialDist <= 1.8 then
            rootPart.AssemblyLinearVelocity = Vector3.zero
            return true
        end

        -- Önceden yarım kalmış tween varsa güvenle iptal et
        if ActiveTween then
            pcall(function() ActiveTween:Cancel() end)
            ActiveTween = nil
        end

        IsMoving = true

        if CONFIG.MovementMode == "Teleport" then
            rootPart.AssemblyLinearVelocity = Vector3.zero
            rootPart.CFrame = CFrame.new(dest)
            task.wait(0.18)
            IsMoving = false
            restoreNoclip()
            return true
        else
            local activeSpeed = math.max((CONFIG.TweenSpeed or 95) * multiplier, 15)
            local duration = math.clamp(initialDist / activeSpeed, 0.08, 12.0)
            local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear)

            local completed = false
            local tweenConn = nil

            local okMove = pcall(function()
                rootPart.Anchored = true
                rootPart.AssemblyLinearVelocity = Vector3.zero

                ActiveTween = TweenService:Create(rootPart, tweenInfo, { CFrame = CFrame.new(dest) })
                tweenConn = ActiveTween.Completed:Connect(function()
                    completed = true
                end)
                ActiveTween:Play()

                while not completed do
                    -- Görev kapatıldıysa veya karakter öldüyse tween'i anında kes
                    local anyOn = genv.AutoGuardExecute or genv.AutoGuardClean or genv.AutoGuardBurn or genv.AutoKitchen
                    if not anyOn or not rootPart.Parent or humanoid.Health <= 0 then
                        ActiveTween:Cancel()
                        break
                    end
                    task.wait(0.04)
                end
            end)

            if tweenConn then tweenConn:Disconnect() end
            ActiveTween = nil
            IsMoving = false

            -- Karakter asla havada Anchored kilitli kalmasın
            if rootPart and rootPart.Parent then
                rootPart.AssemblyLinearVelocity = Vector3.zero
                task.wait(0.04)
                rootPart.Anchored = false
                task.wait(0.04)
            end
            restoreNoclip()

            return okMove and completed
        end
    end

    -- ------------------------------------------
    -- 6. GÜVENLİ PROMPT TETİKLEYİCİ
    -- ------------------------------------------
    firePrompt = function(prompt, rootPart, targetPos, fastMode)
        if not prompt or not prompt.Parent or not targetPos then return false end
        if not rootPart or not rootPart.Parent then return false end
        if prompt:IsA("ProximityPrompt") and not prompt.Enabled then return false end

        local distance = (rootPart.Position - targetPos).Magnitude
        if distance > 30 then return false end

        if not fastMode then
            local lookPos = Vector3.new(targetPos.X, rootPart.Position.Y, targetPos.Z)
            if (lookPos - rootPart.Position).Magnitude > 0.1 then
                pcall(function() rootPart.CFrame = CFrame.lookAt(rootPart.Position, lookPos) end)
            end
            task.wait(0.08)
        end

        if prompt and prompt.Parent and prompt:IsDescendantOf(Workspace) and (not prompt:IsA("ProximityPrompt") or prompt.Enabled) then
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
-- GÖREV 2: AKILLI BÖLGESEL BEDEN TEMİZLİĞİ (AI v2 - TEK-LOCAL)
-- ==========================================
local checkAndCleanBodies
do
    local CleanAI = {
        -- Buglı veya ulaşılamayan bedenler için geçici kara liste (prompt -> bitiş zamanı)
        TempIgnore = {},
        FailCounts = {},

        LastChar = nil,
        LastPrompt = nil,
        LastStatusTime = 0,
        LastCleanupTime = 0,

        -- Ayarlar (Orijinal 1.6 hareket parametresi ve true firePrompt bayrağı korunur)
        MaxRetries = 2,             -- Aynı beden için tek turda deneme sayısı
        MaxPromptFails = 2,         -- Üst üste başarısız olursa geçici kara listeye al
        IgnoreDuration = 6.0,       -- Hatalı/ulaşılamaz bedeni yoksayma süresi (sn)
        SamePromptSkipDist = 3.5,   -- Aynı bedenin zaten dibindeysek tekrar yürümeyi atla
        RagdollDriftLimit = 4.5,    -- Beden yürürken bu kadar kaydıysa konumu tazele
        DefaultMaxDist = 50,        -- CONFIG.MaxCleanDistance tanımsızsa güvenli varsayılan
    }

    local function setCleanStatus(msg, force)
        local now = os.clock()
        if force or (now - CleanAI.LastStatusTime >= 0.35) then
            CleanAI.LastStatusTime = now
            updateUIStatus(msg)
        end
    end

    -- Geçici kara listedeki süresi dolmuş veya silinmiş bedenleri temizle (bellek koruması)
    local function pruneIgnoreTables()
        local now = os.clock()
        if (now - CleanAI.LastCleanupTime) < 5.0 then return end
        CleanAI.LastCleanupTime = now

        for prompt, untilTime in pairs(CleanAI.TempIgnore) do
            if now >= untilTime or (typeof(prompt) == "Instance" and not prompt.Parent) then
                CleanAI.TempIgnore[prompt] = nil
                CleanAI.FailCounts[prompt] = nil
            end
        end

        for prompt in pairs(CleanAI.FailCounts) do
            if typeof(prompt) == "Instance" and not prompt.Parent then
                CleanAI.FailCounts[prompt] = nil
            end
        end
    end

    local function markPromptFailed(prompt)
        if not prompt then return end
        local count = (CleanAI.FailCounts[prompt] or 0) + 1
        CleanAI.FailCounts[prompt] = count
        if count >= CleanAI.MaxPromptFails then
            CleanAI.TempIgnore[prompt] = os.clock() + CleanAI.IgnoreDuration
            CleanAI.FailCounts[prompt] = nil
            CleanAI.LastPrompt = nil
        end
    end

    local function isPromptIgnored(prompt)
        if not prompt then return true end
        local untilTime = CleanAI.TempIgnore[prompt]
        if untilTime then
            if os.clock() < untilTime then
                return true
            end
            CleanAI.TempIgnore[prompt] = nil
        end
        return false
    end

    -- Yalnızca kesin çalışan 2. dönüş değerini (root) esas al; char/hum'ı root'tan türet
    local function getAliveRoot()
        if not genv.AutoGuardClean then return nil, nil end
        local _, root, _ = getCharacterParts()
        if not root or typeof(root) ~= "Instance" or not root.Parent then
            return nil, nil
        end

        local char = root.Parent
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then
            CleanAI.LastPrompt = nil
            return nil, nil
        end

        if CleanAI.LastChar ~= char then
            CleanAI.LastChar = char
            CleanAI.LastPrompt = nil
            table.clear(CleanAI.TempIgnore)
            table.clear(CleanAI.FailCounts)
        end

        return char, root
    end

    local function isPromptValid(prompt, char)
        if not prompt then return false end
        if typeof(prompt) == "Instance" then
            if not prompt.Parent then return false end
            if char and typeof(char) == "Instance" and prompt:IsDescendantOf(char) then
                return false
            end
            if prompt:IsA("ProximityPrompt") and not prompt.Enabled then
                return false
            end
        end
        return true
    end

    -- Güvenli mesafe ve bölge doğrulaması (nil korumalı)
    local function isTargetEligible(targetPos, myPos)
        if not targetPos or not myPos then return false end
        local maxDist = CONFIG.MaxCleanDistance or CleanAI.DefaultMaxDist
        if (myPos - targetPos).Magnitude > maxDist then
            return false
        end
        local ok, safe = pcall(isSafePos, targetPos, myPos)
        return ok and safe == true
    end

    -- Akıllı beden temizliği: Ragdoll takip, HoldDuration uyumu ve erken çıkışlı doğrulama
    local function smartCleanInteract(prompt)
        local holdDuration = 0
        if typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt") then
            holdDuration = prompt.HoldDuration or 0
        end
        local waitLimit = math.max(0.28, holdDuration + 0.25)

        for attempt = 1, CleanAI.MaxRetries do
            local char, root = getAliveRoot()
            if not char or not root then return false end
            if not isPromptValid(prompt, char) then return true end

            local targetPos = getPromptPos(prompt)
            if not isTargetEligible(targetPos, root.Position) then
                return false
            end

            setCleanStatus("Temizlik Zeka: Hızlı Beden Temizliği...", attempt == 1)

            local dist = (root.Position - targetPos).Magnitude
            local mustMove = (CleanAI.LastPrompt ~= prompt) or (dist > CleanAI.SamePromptSkipDist)
            local arrived = true
            if mustMove then
                arrived = moveToPosition(targetPos, 1.6)
            end

            if arrived then
                CleanAI.LastPrompt = prompt
                local freshChar, freshRoot = getAliveRoot()
                if not freshChar or not freshRoot then return false end

                -- Yoldayken başka biri temizlediyse hemen başarılı çık
                if not isPromptValid(prompt, freshChar) then
                    CleanAI.FailCounts[prompt] = nil
                    return true
                end

                -- Ragdoll kayması kontrolü: Beden hareket ettiyse güncel konumu al ve yaklaş
                local freshPos = getPromptPos(prompt)
                if not freshPos or not isTargetEligible(freshPos, freshRoot.Position) then
                    return false
                end

                if (freshRoot.Position - freshPos).Magnitude > CleanAI.RagdollDriftLimit then
                    if not moveToPosition(freshPos, 1.6) then
                        markPromptFailed(prompt)
                        return false
                    end
                    freshChar, freshRoot = getAliveRoot()
                    freshPos = getPromptPos(prompt)
                    if not freshChar or not freshRoot or not freshPos or not isPromptValid(prompt, freshChar) then
                        return not isPromptValid(prompt, freshChar)
                    end
                end

                -- Orijinal 4. parametre (true) korunarak ateşle
                firePrompt(prompt, freshRoot, freshPos, true)

                -- Dinamik doğrulama: Beden silindiği an beklemeden sonraki göreve geç
                local waited = 0
                local step = 0.04
                while waited < waitLimit do
                    if not genv.AutoGuardClean then return false end
                    if not isPromptValid(prompt, freshChar) then
                        CleanAI.FailCounts[prompt] = nil
                        CleanAI.LastPrompt = nil
                        return true
                    end
                    task.wait(step)
                    waited = waited + step
                end
            end

            task.wait(0.06)
        end

        -- Temizlenemeyen/buglı bedeni geçici kara listeye al ki bot takılmasın
        markPromptFailed(prompt)
        return false
    end

    checkAndCleanBodies = function()
        if not genv.AutoGuardClean then return false end

        pruneIgnoreTables()

        local char, myRoot = getAliveRoot()
        if not char or not myRoot then return false end

        local bodyPrompt = getPrompt(CONFIG.BodyKeywords, CONFIG.BodyBlacklist, false)
        if not isPromptValid(bodyPrompt, char) then
            return false
        end

        -- Hatalı/ulaşılamaz olarak işaretlenen bedeni geçici olarak atla
        if isPromptIgnored(bodyPrompt) then
            return false
        end

        local targetPos = getPromptPos(bodyPrompt)
        if not isTargetEligible(targetPos, myRoot.Position) then
            return false
        end

        return smartCleanInteract(bodyPrompt)
    end
end

-- ==========================================
-- ==========================================
-- GÖREV 3: AKILLI TABUT (AI v3 - KARARLI & TEK-LOCAL)
-- ==========================================
local checkAndBurnCoffins
do
    local Players = game:GetService("Players")
    local Workspace = game:GetService("Workspace")

    local CoffinAI = {
        -- Sadece gerçek Tool veya karaktere eklenen Model için güvenli öğrenme
        LearnedCarry = nil, -- { kind = "tool"|"model", key = "..." }

        CachedOvenPos = nil,
        LastOvenScanTime = 0,
        LastChar = nil,
        LastPrompt = nil,
        LastStateChange = 0,
        LastStatusTime = 0,
        CooldownUntil = 0,
        ConsecutiveFails = 0,
        BurnRetryCount = 0,

        -- Ayarlar (Orijinal zamanlama ve mesafelerle tam uyumlu)
        StateTimeout = 20,
        OvenScanCooldown = 3.0,
        MaxRetries = 2,
        SamePromptSkipDist = 3.5, -- Yalnızca AYNI prompt için yürümeyi atla
    }

    local function setCoffinState(newState)
        if CoffinData.State ~= newState then
            CoffinData.State = newState
            CoffinAI.LastStateChange = os.clock()
            CoffinAI.LastPrompt = nil
            if newState == "PICKUP" then
                CoffinAI.BurnRetryCount = 0
            end
        end
    end

    local function setCoffinStatus(msg, force)
        local now = os.clock()
        if force or (now - CoffinAI.LastStatusTime >= 0.4) then
            CoffinAI.LastStatusTime = now
            updateUIStatus(msg)
        end
    end

    -- Yalnızca kesin çalışan 2. dönüş değerini (root) esas al; char/hum'ı root'tan güvenle türet
    local function getAliveRoot()
        if not genv.AutoGuardBurn then return nil, nil end
        local _, root, _ = getCharacterParts()
        if not root or typeof(root) ~= "Instance" or not root.Parent then
            return nil, nil
        end

        local char = root.Parent
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then
            setCoffinState("PICKUP")
            CoffinAI.CachedOvenPos = nil
            return nil, nil
        end

        if CoffinAI.LastChar ~= char then
            CoffinAI.LastChar = char
            setCoffinState("PICKUP")
            CoffinAI.BurnRetryCount = 0
            CoffinAI.ConsecutiveFails = 0
            CoffinAI.LastPrompt = nil
        end

        if not CoffinData.State then
            setCoffinState("PICKUP")
        end

        return char, root
    end

    local function isPromptValid(prompt, char)
        if not prompt then return false end
        if typeof(prompt) == "Instance" then
            if not prompt.Parent then return false end
            if char and typeof(char) == "Instance" and prompt:IsDescendantOf(char) then
                return false
            end
            if prompt:IsA("ProximityPrompt") and not prompt.Enabled then
                return false
            end
        end
        return true
    end

    -- Sadece gerçek Tool ve karaktere eklenen Model nesnelerini tara (sıfır yanlış pozitif)
    local function takeCarrySnapshot(char)
        local snap = { tools = {}, models = {} }
        local lp = Players.LocalPlayer

        if lp then
            local bp = lp:FindFirstChildOfClass("Backpack")
            if bp then
                for _, child in ipairs(bp:GetChildren()) do
                    if child:IsA("Tool") then
                        snap.tools[child.Name] = (snap.tools[child.Name] or 0) + 1
                    end
                end
            end
        end

        if char and typeof(char) == "Instance" then
            for _, child in ipairs(char:GetChildren()) do
                if child:IsA("Tool") then
                    snap.tools[child.Name] = (snap.tools[child.Name] or 0) + 1
                elseif child:IsA("Model") then
                    snap.models[child.Name] = (snap.models[child.Name] or 0) + 1
                end
            end
        end

        return snap
    end

    local function detectCarryGain(beforeSnap, afterSnap)
        for name, count in pairs(afterSnap.tools) do
            if count > (beforeSnap.tools[name] or 0) then
                CoffinAI.LearnedCarry = CoffinAI.LearnedCarry or { kind = "tool", key = name }
                return true
            end
        end
        for name, count in pairs(afterSnap.models) do
            if count > (beforeSnap.models[name] or 0) then
                CoffinAI.LearnedCarry = CoffinAI.LearnedCarry or { kind = "model", key = name }
                return true
            end
        end
        return false
    end

    local function detectCarryLoss(beforeSnap, afterSnap)
        local learned = CoffinAI.LearnedCarry
        if learned then
            if learned.kind == "tool" then
                return (afterSnap.tools[learned.key] or 0) < (beforeSnap.tools[learned.key] or 0)
            elseif learned.kind == "model" then
                return (afterSnap.models[learned.key] or 0) < (beforeSnap.models[learned.key] or 0)
            end
        end

        for name, count in pairs(beforeSnap.tools) do
            if (afterSnap.tools[name] or 0) < count then return true end
        end
        for name, count in pairs(beforeSnap.models) do
            if (afterSnap.models[name] or 0) < count then return true end
        end
        return false
    end

    -- Öğrenilmiş bir taşıma nesnesi varsa elimizde mi kontrol et (yoksa nil döner)
    local function isCarryingLearned(char)
        local learned = CoffinAI.LearnedCarry
        if not learned then return nil end

        local snap = takeCarrySnapshot(char)
        if learned.kind == "tool" then
            return (snap.tools[learned.key] or 0) > 0
        elseif learned.kind == "model" then
            return (snap.models[learned.key] or 0) > 0
        end
        return nil
    end

    -- Akıllı etkileşim: Farklı hedefe daima yürü, HoldDuration uyumlu, erken çıkışlı
    local function smartCoffinInteract(prompt, statusMsg, mode)
        local holdDuration = 0
        if typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt") then
            holdDuration = prompt.HoldDuration or 0
        end

        local baseWait = (mode == "BURN") and 1.2 or 0.75
        local waitLimit = math.max(baseWait, holdDuration + 0.35)

        for attempt = 1, CoffinAI.MaxRetries do
            local char, root = getAliveRoot()
            if not char or not root or not isInCoffinRoom(root) then return false end
            if not isPromptValid(prompt, char) then return false end

            local targetPos = getPromptPos(prompt)
            if not targetPos then return false end

            setCoffinStatus(statusMsg, attempt == 1)

            -- Farklı prompta geçerken mesafe kısayolu yapma, her zaman yürü
            local dist = (root.Position - targetPos).Magnitude
            local mustMove = (CoffinAI.LastPrompt ~= prompt) or (dist > CoffinAI.SamePromptSkipDist)
            local arrived = true
            if mustMove then
                arrived = moveToPosition(targetPos, 0.8)
            end

            if arrived then
                CoffinAI.LastPrompt = prompt
                local freshChar, freshRoot = getAliveRoot()
                local freshPos = getPromptPos(prompt)
                if not freshChar or not freshRoot or not freshPos then return false end
                if not isInCoffinRoom(freshRoot) or not isPromptValid(prompt, freshChar) then
                    return false
                end

                local beforeSnap = takeCarrySnapshot(freshChar)
                local hadOvenBefore = (mode == "PICKUP") and isPromptValid(getOvenPrompt(), freshChar) or false

                firePrompt(prompt, freshRoot, freshPos, false)

                local waited = 0
                local step = 0.05
                local confirmed = false

                while waited < waitLimit do
                    if not genv.AutoGuardBurn then return false end

                    -- 1. Prompt kapandı veya kayboldu
                    if not isPromptValid(prompt, freshChar) then
                        confirmed = true
                        break
                    end

                    -- 2. Karakterde gerçek Tool/Model değişimi yakalandı
                    local afterSnap = takeCarrySnapshot(freshChar)
                    if mode == "PICKUP" and detectCarryGain(beforeSnap, afterSnap) then
                        confirmed = true
                        break
                    elseif mode == "BURN" and detectCarryLoss(beforeSnap, afterSnap) then
                        confirmed = true
                        break
                    end

                    -- 3. Pickup sonrası fırın promptu yeni aktifleştiyse tabut alınmıştır
                    if mode == "PICKUP" and not hadOvenBefore and waited >= 0.15 then
                        local liveOven = getOvenPrompt()
                        if isPromptValid(liveOven, freshChar) and liveOven ~= prompt then
                            confirmed = true
                            break
                        end
                    end

                    task.wait(step)
                    waited = waited + step
                end

                if confirmed then
                    CoffinAI.ConsecutiveFails = 0
                    return true
                end

                -- Öğrenilmiş bir nesne varsa kesin doğrula; yoksa (sunucu taraflı taşıma) akıcı devam et
                local carryingNow = isCarryingLearned(freshChar)
                if carryingNow ~= nil then
                    if (mode == "PICKUP" and carryingNow == true) or (mode == "BURN" and carryingNow == false) then
                        CoffinAI.ConsecutiveFails = 0
                        return true
                    end
                else
                    CoffinAI.ConsecutiveFails = 0
                    return true
                end
            end

            task.wait(0.12)
        end

        CoffinAI.ConsecutiveFails = CoffinAI.ConsecutiveFails + 1
        if CoffinAI.ConsecutiveFails >= 3 then
            CoffinAI.CooldownUntil = os.clock() + 1.2
            CoffinAI.ConsecutiveFails = 0
        end
        return false
    end

    -- Önbellekli, çökme korumalı ve oda doğrulamalı fırın bulucu
    local function resolveOvenPosition(char, myRoot)
        local ovenP = getOvenPrompt()
        if isPromptValid(ovenP, char) then
            local pos = getPromptPos(ovenP)
            if pos then
                CoffinAI.CachedOvenPos = pos
                return pos
            end
        end

        if CoffinAI.CachedOvenPos and (myRoot.Position - CoffinAI.CachedOvenPos).Magnitude <= 140 then
            return CoffinAI.CachedOvenPos
        end

        local now = os.clock()
        if (now - CoffinAI.LastOvenScanTime) < CoffinAI.OvenScanCooldown then
            return nil
        end
        CoffinAI.LastOvenScanTime = now

        local bestPos = nil
        local bestScore = math.huge

        for _, desc in ipairs(Workspace:GetDescendants()) do
            if desc:IsA("ParticleEmitter") or desc:IsA("Fire") then
                local parent = desc.Parent
                if parent then
                    local pos = nil
                    local refPart = nil

                    if parent:IsA("BasePart") then
                        pos = parent.Position
                        refPart = parent
                    elseif parent:IsA("Attachment") then
                        pos = parent.WorldPosition
                        if parent.Parent and parent.Parent:IsA("BasePart") then
                            refPart = parent.Parent
                        end
                    end

                    if pos and refPart then
                        local dist = (myRoot.Position - pos).Magnitude
                        if dist <= 120 then
                            local pName = string.lower(refPart.Name)
                            local isNamedOven = string.find(pName, "oven", 1, true)
                                or string.find(pName, "burn", 1, true)
                                or string.find(pName, "furnace", 1, true)
                                or string.find(pName, "cremat", 1, true)
                                or string.find(pName, "fire", 1, true)

                            local inRoom = false
                            local okRoom, resRoom = pcall(isInCoffinRoom, refPart)
                            if okRoom and resRoom then
                                inRoom = true
                            end

                            if isNamedOven or (inRoom and string.find(pName, "part", 1, true)) then
                                local score = dist + (inRoom and 0 or 500) + (isNamedOven and 0 or 100)
                                if score < bestScore then
                                    bestScore = score
                                    bestPos = pos
                                end
                            end
                        end
                    end
                end
            end
        end

        if bestPos then
            CoffinAI.CachedOvenPos = bestPos
        end
        return bestPos
    end

    checkAndBurnCoffins = function()
        if not genv.AutoGuardBurn then return false end

        if os.clock() < CoffinAI.CooldownUntil then
            setCoffinStatus("Tabut Zeka: Kısa toparlanma bekleniyor...")
            return false
        end

        local char, myRoot = getAliveRoot()
        if not char or not myRoot then return false end

        -- Kati Coffin Room Kontrolü (Ana döngüyü kilitlemeden)
        if not isInCoffinRoom(myRoot) then
            if not genv.AutoKitchen then
                setCoffinStatus("Uyarı: Coffin Room'da olmalısınız!")
            end
            return false
        end

        -- Zaman aşımı koruması
        if CoffinData.State ~= "PICKUP" and CoffinAI.LastStateChange > 0 then
            if (os.clock() - CoffinAI.LastStateChange) > CoffinAI.StateTimeout then
                setCoffinState("PICKUP")
            end
        end

        -- Öğrenilmiş taşıma nesnesi varsa durumu anında gerçekle eşitle
        local carrying = isCarryingLearned(char)
        if carrying == true and CoffinData.State == "PICKUP" then
            setCoffinState("WALK_TO_OVEN")
        elseif carrying == false and CoffinData.State ~= "PICKUP" then
            setCoffinState("PICKUP")
        end

        -- ==========================================
        -- 1. ADIM: TABUT AL
        -- ==========================================
        if CoffinData.State == "PICKUP" then
            local coffinPrompt = getPrompt(CONFIG.CoffinKeywords, CONFIG.CoffinBlacklist, false)
            if isPromptValid(coffinPrompt, char) then
                if smartCoffinInteract(coffinPrompt, "Tabut Zeka: 1. Adım - Tabut Alınıyor...", "PICKUP") then
                    setCoffinState("WALK_TO_OVEN")
                    return true
                end
                return false
            else
                setCoffinStatus("Tabut Zeka: Yeni tabut bekleniyor/aranıyor...")
                return false
            end
        end

        -- ==========================================
        -- 2. ADIM: FIRINA YÜRÜ
        -- ==========================================
        if CoffinData.State == "WALK_TO_OVEN" then
            local ovenPos = resolveOvenPosition(char, myRoot)
            if not ovenPos then
                setCoffinStatus("Tabut Zeka: Fırın konumu aranıyor...")
                if carrying == false then
                    setCoffinState("PICKUP")
                end
                return false
            end

            local distToOven = (myRoot.Position - ovenPos).Magnitude
            local arrived = true
            if distToOven > 3.0 then
                setCoffinStatus("Tabut Zeka: 2. Adım - Fırına Yürünüyor...", true)
                arrived = moveToPosition(ovenPos, 0.8)
            end

            if arrived then
                setCoffinState("BURN")
                -- Beklemeden doğrudan 3. Adıma (BURN) kesintisiz ak
            else
                return false
            end
        end

        -- ==========================================
        -- 3. ADIM: FIRINA AT VE YAK
        -- ==========================================
        if CoffinData.State == "BURN" then
            local freshChar, freshRoot = getAliveRoot()
            if not freshChar or not freshRoot or not isInCoffinRoom(freshRoot) then
                return false
            end

            local burnPrompt = getOvenPrompt()
            if not isPromptValid(burnPrompt, freshChar) then
                local waited = 0
                while waited < 0.5 do
                    if not genv.AutoGuardBurn then return false end
                    burnPrompt = getOvenPrompt()
                    if isPromptValid(burnPrompt, freshChar) then break end
                    task.wait(0.05)
                    waited = waited + 0.05
                end
            end

            if isPromptValid(burnPrompt, freshChar) then
                local pPos = getPromptPos(burnPrompt)
                if pPos then
                    CoffinAI.CachedOvenPos = pPos
                end

                if smartCoffinInteract(burnPrompt, "Tabut Zeka: 3. Adım - Fırına Atılıyor...", "BURN") then
                    setCoffinState("PICKUP")
                    return true
                end
            end

            CoffinAI.BurnRetryCount = CoffinAI.BurnRetryCount + 1
            local stillCarrying = isCarryingLearned(freshChar)

            if stillCarrying == false or CoffinAI.BurnRetryCount >= 2 then
                if CoffinAI.BurnRetryCount >= 2 then
                    CoffinAI.CachedOvenPos = nil
                end
                setCoffinState("PICKUP")
            else
                setCoffinState("WALK_TO_OVEN")
            end

            return false
        end

        return false
    end
end

-- ==========================================
-- GÖREV 4: AKILLI KITCHEN (AI v4 - KARARLI & ANTI-LOOP)
-- ==========================================
local checkAndKitchenFarm
do
    local Players = game:GetService("Players")

    local KitchenAI = {
        HasReadyFood = false,
        HasBeef = false,
        HasPotato = false,

        -- Sadece gerçek Roblox Tool nesneleri için güvenli öğrenme (Attribute/Value taraması YOK)
        LearnedTools = {
            Beef = nil,
            Potato = nil,
            ReadyFood = nil,
        },

        LastActionTime = 0,
        LastChar = nil,
        LastPrompt = nil,
        LastStatusTime = 0,
        CooldownUntil = 0,
        ConsecutiveFails = 0,
        StoreFailCount = 0,
        FlipOrder = false,

        -- Ayarlar (Çalışan v2 ve orijinal zamanlamalarla tam uyumlu)
        StateTimeout = 20,
        MaxRetries = 2,
        SamePromptSkipDist = 3.5, -- Yalnızca AYNI prompt için tekrar yürümeyi atla
    }

    local IGNORE_WORDS = {
        take = true, grab = true, get = true, pick = true, up = true,
        put = true, place = true, use = true, cook = true, store = true,
        collect = true, hold = true, interact = true,
        al = true, koy = true, pisir = true, depola = true, topla = true,
    }

    local function resetKitchenState()
        KitchenAI.HasReadyFood = false
        KitchenAI.HasBeef = false
        KitchenAI.HasPotato = false
        KitchenAI.LastActionTime = 0
        KitchenAI.StoreFailCount = 0
        KitchenAI.LastPrompt = nil
    end

    -- Yalnızca kesin olarak çalışan 2. dönüş değerini (root) esas al; char/hum'ı root'tan güvenle türet
    local function getAliveRoot()
        if not genv.AutoKitchen then return nil, nil end
        local _, root, _ = getCharacterParts()
        if not root or typeof(root) ~= "Instance" or not root.Parent then
            return nil, nil
        end

        local char = root.Parent
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then
            resetKitchenState()
            return nil, nil
        end

        if KitchenAI.LastChar ~= char then
            KitchenAI.LastChar = char
            resetKitchenState()
        end

        if KitchenAI.LastActionTime > 0 and (os.clock() - KitchenAI.LastActionTime) > KitchenAI.StateTimeout then
            resetKitchenState()
        end

        return char, root
    end

    local function isPromptValid(prompt, char)
        if not prompt then return false end
        if typeof(prompt) == "Instance" then
            if not prompt.Parent then return false end
            if char and typeof(char) == "Instance" and prompt:IsDescendantOf(char) then
                return false
            end
            if prompt:IsA("ProximityPrompt") and not prompt.Enabled then
                return false
            end
        end
        return true
    end

    local function setKitchenStatus(msg, force)
        local now = os.clock()
        if force or (now - KitchenAI.LastStatusTime >= 0.4) then
            KitchenAI.LastStatusTime = now
            updateUIStatus(msg)
        end
    end

    local function matchesKeywords(toolName, keywords, blacklist)
        local lowerName = string.lower(tostring(toolName or ""))
        if lowerName == "" then return false end

        if type(blacklist) == "table" then
            for _, bad in ipairs(blacklist) do
                local b = string.lower(tostring(bad or ""))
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
            local kw = string.lower(tostring(rawKw or ""))
            if kw ~= "" then
                if string.find(lowerName, kw, 1, true) or string.find(kw, lowerName, 1, true) then
                    return true
                end
                for word in string.gmatch(kw, "%a+") do
                    if #word >= 3 and not IGNORE_WORDS[word] and string.find(lowerName, word, 1, true) then
                        return true
                    end
                end
            end
        end
        return false
    end

    -- Sadece gerçek Tool nesnelerini tara (sıfır yanlış pozitif)
    local function getOwnedTools(char)
        local tools = {}
        local lp = Players.LocalPlayer

        local function scan(container)
            if not container then return end
            for _, child in ipairs(container:GetChildren()) do
                if child:IsA("Tool") then
                    tools[child.Name] = (tools[child.Name] or 0) + 1
                end
            end
        end

        if lp then
            scan(lp:FindFirstChildOfClass("Backpack"))
        end
        if char and typeof(char) == "Instance" then
            scan(char)
        end
        return tools
    end

    local function hasToolForKey(tools, itemKey, keywords)
        local learned = KitchenAI.LearnedTools[itemKey]
        if learned then
            return (tools[learned] or 0) > 0
        end

        for toolName, count in pairs(tools) do
            if count > 0 and matchesKeywords(toolName, keywords, CONFIG.KitchenBlacklist) then
                KitchenAI.LearnedTools[itemKey] = toolName
                return true
            end
        end
        return false
    end

    -- Elde gerçek Tool varsa hafızayı anında eşitle (elindeki patatesi bir daha almayı önler)
    local function syncToolInventory(char)
        local tools = getOwnedTools(char)

        local hasReady = hasToolForKey(tools, "ReadyFood", CONFIG.KitchenReadyKeywords)
        local hasBeef = hasToolForKey(tools, "Beef", CONFIG.KitchenBeefKeywords)
        local hasPotato = hasToolForKey(tools, "Potato", CONFIG.KitchenPotatoKeywords)

        if KitchenAI.LearnedTools.ReadyFood then
            KitchenAI.HasReadyFood = hasReady
        elseif hasReady then
            KitchenAI.HasReadyFood = true
        end

        if KitchenAI.LearnedTools.Beef then
            KitchenAI.HasBeef = hasBeef
        elseif hasBeef then
            KitchenAI.HasBeef = true
        end

        if KitchenAI.LearnedTools.Potato then
            KitchenAI.HasPotato = hasPotato
        elseif hasPotato then
            KitchenAI.HasPotato = true
        end

        return tools
    end

    -- Akıllı etkileşim: Farklı hedefe DAİMA yürü (patatesten ete atlamayı keser)
    local function smartInteract(prompt, statusMsg, expectDisappear, maxWait, toolKey)
        local holdDuration = 0
        if typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt") then
            holdDuration = prompt.HoldDuration or 0
        end
        local waitLimit = math.max(maxWait or 0.35, holdDuration + 0.3)

        for attempt = 1, KitchenAI.MaxRetries do
            local char, root = getAliveRoot()
            if not char or not root then return false end
            if not isPromptValid(prompt, char) then return false end

            local targetPos = getPromptPos(prompt)
            if not targetPos then return false end

            setKitchenStatus(statusMsg, attempt == 1)

            -- KRİTİK DÜZELTME: Farklı bir prompta gidiyorsak mesafe ne olursa olsun moveToPosition(pos, 0.6) çalıştır!
            local dist = (root.Position - targetPos).Magnitude
            local mustMove = (KitchenAI.LastPrompt ~= prompt) or (dist > KitchenAI.SamePromptSkipDist)
            local arrived = true
            if mustMove then
                arrived = moveToPosition(targetPos, 0.6)
            end

            if arrived then
                KitchenAI.LastPrompt = prompt
                local freshChar, freshRoot = getAliveRoot()
                local freshPos = getPromptPos(prompt)
                if not freshChar or not freshRoot or not freshPos or not isPromptValid(prompt, freshChar) then
                    return false
                end

                local beforeTools = toolKey and getOwnedTools(freshChar) or nil

                firePrompt(prompt, freshRoot, freshPos, false)

                local waited = 0
                local step = 0.05
                local confirmed = false

                while waited < waitLimit do
                    if not genv.AutoKitchen then return false end

                    if expectDisappear and not isPromptValid(prompt, freshChar) then
                        confirmed = true
                        break
                    end

                    -- Yeni Tool düştüyse anında öğren ve beklemeden devam et
                    if toolKey and beforeTools then
                        local nowTools = getOwnedTools(freshChar)
                        for tName, tCount in pairs(nowTools) do
                            if tCount > (beforeTools[tName] or 0) then
                                if not KitchenAI.LearnedTools[toolKey] then
                                    KitchenAI.LearnedTools[toolKey] = tName
                                end
                                confirmed = true
                                break
                            end
                        end
                        if confirmed then break end
                    end

                    task.wait(step)
                    waited = waited + step
                end

                if confirmed then
                    KitchenAI.ConsecutiveFails = 0
                    KitchenAI.LastActionTime = os.clock()
                    return true
                end

                -- Bu eşyanın kesinlikle Tool verdiğini öğrendiysek ama envantere düşmediyse tekrar dene
                if toolKey and KitchenAI.LearnedTools[toolKey] then
                    local checkTools = getOwnedTools(freshChar)
                    if (checkTools[KitchenAI.LearnedTools[toolKey]] or 0) > 0 then
                        KitchenAI.ConsecutiveFails = 0
                        KitchenAI.LastActionTime = os.clock()
                        return true
                    end
                elseif not expectDisappear then
                    -- Tool kullanmayan (sunucu taraflı) oyunlarda v2 gibi akıcı devam et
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

    -- En kısa 3B rota (Ocak reddederse bir sonraki tur sırayı otomatik tersine çevirir)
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

    -- KRİTİK ANTI-LOOP: Boş ocak pişirmeyi reddederse orada asla takılma!
    local function handleStoveRejection(char)
        KitchenAI.HasBeef = false
        KitchenAI.HasPotato = false
        KitchenAI.LastPrompt = nil
        KitchenAI.FlipOrder = not KitchenAI.FlipOrder -- Bir sonraki turda diğer malzemeden (Et) başla
        syncToolInventory(char) -- Elde gerçek Tool varsa (örn. Patates) onu koru, sadece eksiği al
        setKitchenStatus("Zeka: Eksik malzeme algılandı, tamamlanıyor...", true)
    end

    checkAndKitchenFarm = function()
        if not genv.AutoKitchen then return false end

        if os.clock() < KitchenAI.CooldownUntil then
            setKitchenStatus("Zeka: Kısa toparlanma bekleniyor...")
            return false
        end

        local char, myRoot = getAliveRoot()
        if not char or not myRoot then return false end

        syncToolInventory(char)

        -- ==========================================
        -- 1. ÖNCELİK: HAZIR YEMEĞİ AL VE DEPOLA
        -- ==========================================
        local store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)

        if KitchenAI.HasReadyFood then
            if isPromptValid(store, char) then
                if smartInteract(store, "Zeka: Eldeki Yemek Depolanıyor...", false, 0.35, nil) then
                    KitchenAI.HasReadyFood = false
                    KitchenAI.StoreFailCount = 0
                    return true
                else
                    KitchenAI.StoreFailCount = KitchenAI.StoreFailCount + 1
                    if KitchenAI.StoreFailCount >= 2 and not KitchenAI.LearnedTools.ReadyFood then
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
                if smartInteract(readyFood, "Zeka: Hazır Yemek Alınıyor...", true, 0.4, "ReadyFood") then
                    KitchenAI.HasReadyFood = true

                    if not isPromptValid(store, char) then
                        store = getPrompt(CONFIG.KitchenStoreKeywords, CONFIG.KitchenBlacklist, false)
                    end

                    if isPromptValid(store, char) and smartInteract(store, "Zeka: Yemek Depolanıyor...", false, 0.35, nil) then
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

        if KitchenAI.HasBeef and KitchenAI.HasPotato then
            if isPromptValid(stove, char) then
                if smartInteract(stove, "Zeka: Eldeki Malzemeler Ocağa Koyuluyor...", true, 0.55, nil) then
                    KitchenAI.HasBeef = false
                    KitchenAI.HasPotato = false
                    KitchenAI.FlipOrder = false
                    return true
                elseif isPromptValid(stove, char) then
                    -- Ocak hâlâ boşsa takılı kalma, malzeme eksiğini anında tamamla
                    handleStoveRejection(char)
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

            local tasks = {}
            if not KitchenAI.HasBeef and not KitchenAI.HasPotato then
                tasks = getOptimalIngredientOrder(myRoot.Position, beef, potato, stovePos) or {}
            elseif not KitchenAI.HasBeef then
                table.insert(tasks, { prompt = beef, flag = "HasBeef", key = "Beef", label = "Zeka: Eksik Et Alınıyor..." })
            elseif not KitchenAI.HasPotato then
                table.insert(tasks, { prompt = potato, flag = "HasPotato", key = "Potato", label = "Zeka: Eksik Patates Alınıyor..." })
            end

            for _, item in ipairs(tasks) do
                syncToolInventory(char)
                if not KitchenAI[item.flag] then
                    if not smartInteract(item.prompt, item.label, false, 0.35, item.key) then
                        return false
                    end
                    KitchenAI[item.flag] = true
                end
            end

            if not isPromptValid(stove, char) then
                stove = getPrompt(CONFIG.KitchenCookKeywords, CONFIG.KitchenBlacklist, false)
            end

            if isPromptValid(stove, char) then
                if smartInteract(stove, "Zeka: Ocağa Koyuluyor...", true, 0.55, nil) then
                    KitchenAI.HasBeef = false
                    KitchenAI.HasPotato = false
                    KitchenAI.FlipOrder = false
                    return true
                elseif isPromptValid(stove, char) then
                    handleStoveRejection(char)
                end
            else
                setKitchenStatus("Zeka: Hedef ocak doldu, yeni boş ocak bekleniyor...")
            end
            return false
        end

        -- ==========================================
        -- 3. DURUM: BEKLEME RAPORLAMASI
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
-- ANA DÖNGÜ: MERKEZİ AI ORCHESTRATOR (GÖREV 1-2-3-4)
-- Eski startGuardLogicLoop ve triggerLoop yerine yapıştırın
-- ==========================================
local startGuardLogicLoop, triggerLoop
do
    local CONFIG_AI = {
        ActiveTick = 0.08,      -- İş yapıldıktan sonraki döngü aralığı (sn)
        SwitchTick = 0.04,      -- Bir görev boş dönünce diğerine geçiş hızı (sn)
        IdleTick = 0.25,        -- Tüm aktif görevler beklemedeyken FPS dostu bekleme
        DeadTick = 0.40,        -- Karakter ölü/respawn durumundayken bekleme
        ErrorQuarantine = 4.0,  -- Hata veren görevi izole etme süresi (sn)
        MaxLockDuration = 12.0, -- Tabut taşıma kilidinin maksimum süresi (sn)
        IdleStatusDelay = 2.0,  -- Uzun süre iş çıkmazsa "Bekleniyor..." yazma eşiği
    }

    local State = {
        LockedTaskId = nil,
        LockStartTime = 0,
        LastWorkTime = 0,
        LastIdleTextTime = 0,
    }

    local function hasAnyEnabled()
        return genv.AutoGuardExecute == true
            or genv.AutoGuardClean == true
            or genv.AutoGuardBurn == true
            or genv.AutoKitchen == true
    end

    -- Güvenli karakter kontrolü (yalnızca 2. dönüş değeri root esas alınır)
    local function getOrchestratorRoot()
        local _, root, _ = getCharacterParts()
        if not root or typeof(root) ~= "Instance" or not root.Parent then
            return nil, nil
        end
        local char = root.Parent
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then
            return nil, nil
        end
        return char, root
    end

    local function safeInCoffinRoom(root)
        if not root or type(isInCoffinRoom) ~= "function" then
            return false
        end
        local ok, inside = pcall(isInCoffinRoom, root)
        return ok and inside == true
    end

    local function isCoffinMidAction(root)
        if not genv.AutoGuardBurn then return false end
        if type(CoffinData) ~= "table" then return false end
        local st = CoffinData.State
        if st == "WALK_TO_OVEN" or st == "BURN" then
            return safeInCoffinRoom(root)
        end
        return false
    end

    -- Görev 1-2-3-4 Akıllı Öncelik ve Çakışma Matrisi
    local Tasks = {
        {
            id = "Execute",
            name = "Görev 1 (İnfaz)",
            basePriority = 100,     -- En yüksek öncelik (orijinal sıra korunur)
            maxStreak = 3,
            yieldDelay = 0.35,
            idleBackoff = 0.16,
            canBreakLock = true,    -- Acil hedef varsa kilitli işin önüne geçebilir
            isEnabled = function()
                return genv.AutoGuardExecute == true and type(checkAndExecuteTargets) == "function"
            end,
            isContextReady = function(_root)
                return true
            end,
            isLocked = function(_root)
                return false
            end,
            run = function()
                return checkAndExecuteTargets()
            end,
        },
        {
            id = "Clean",
            name = "Görev 2 (Temizlik)",
            basePriority = 84,
            maxStreak = 2,
            yieldDelay = 0.55,
            idleBackoff = 0.18,
            canBreakLock = false,
            isEnabled = function()
                return genv.AutoGuardClean == true and type(checkAndCleanBodies) == "function"
            end,
            isContextReady = function(_root)
                return true
            end,
            isLocked = function(_root)
                return false
            end,
            run = function()
                return checkAndCleanBodies()
            end,
        },
        {
            id = "Kitchen",
            name = "Görev 4 (Mutfak)",
            basePriority = 82,
            maxStreak = 2,
            yieldDelay = 0.45,
            idleBackoff = 0.22,
            canBreakLock = false,
            isEnabled = function()
                return genv.AutoKitchen == true and type(checkAndKitchenFarm) == "function"
            end,
            isContextReady = function(_root)
                return true
            end,
            isLocked = function(_root)
                return false
            end,
            run = function()
                return checkAndKitchenFarm()
            end,
        },
        {
            id = "Coffin",
            name = "Görev 3 (Tabut)",
            basePriority = 80,      -- Coffin Room içinde +15 bonus ile 95'e çıkar
            maxStreak = 2,
            yieldDelay = 0.50,
            idleBackoff = 0.25,
            canBreakLock = false,
            isEnabled = function()
                return genv.AutoGuardBurn == true and type(checkAndBurnCoffins) == "function"
            end,
            isContextReady = function(root)
                if safeInCoffinRoom(root) then
                    return true
                end
                -- Oda dışındayken başka görev açıksa döngüyü meşgul etme
                local otherActive = (genv.AutoGuardExecute == true)
                    or (genv.AutoGuardClean == true)
                    or (genv.AutoKitchen == true)
                return not otherActive
            end,
            isLocked = function(root)
                -- Tabut fırına taşınırken (WALK_TO_OVEN / BURN) Clean veya Kitchen araya giremez
                return isCoffinMidAction(root)
            end,
            run = function()
                return checkAndBurnCoffins()
            end,
        },
    }

    local function resetRuntimeCounters()
        local now = os.clock()
        State.LockedTaskId = nil
        State.LockStartTime = 0
        State.LastWorkTime = now
        State.LastIdleTextTime = 0
        for _, t in ipairs(Tasks) do
            t.nextAllowed = 0
            t.streak = 0
            t.lastRunTime = now
            t.errorCount = 0
            t.quarantineUntil = 0
        end
    end

    local function countEnabledTasks()
        local count = 0
        for _, t in ipairs(Tasks) do
            if t.isEnabled() then
                count = count + 1
            end
        end
        return count
    end

    local function getTaskById(id)
        for _, t in ipairs(Tasks) do
            if t.id == id then return t end
        end
        return nil
    end

    local function updateTaskLock(root, now)
        if State.LockedTaskId then
            local lockedTask = getTaskById(State.LockedTaskId)
            local expired = (now - State.LockStartTime) > CONFIG_AI.MaxLockDuration
            if not lockedTask
                or expired
                or not lockedTask.isEnabled()
                or now < lockedTask.quarantineUntil
                or not lockedTask.isLocked(root)
            then
                State.LockedTaskId = nil
                State.LockStartTime = 0
            end
        end

        if not State.LockedTaskId then
            for _, t in ipairs(Tasks) do
                if t.isEnabled() and now >= t.quarantineUntil and t.isLocked(root) then
                    State.LockedTaskId = t.id
                    State.LockStartTime = now
                    break
                end
            end
        end
    end

    local function pickBestTask(root, now)
        updateTaskLock(root, now)

        -- Kilit aktifse önce kilidi kırabilen (Görev 1 - İnfaz) hazır mı bak, değilse kilitli görevi döndür
        if State.LockedTaskId then
            for _, t in ipairs(Tasks) do
                if t.canBreakLock
                    and t.isEnabled()
                    and now >= t.quarantineUntil
                    and now >= t.nextAllowed
                    and t.isContextReady(root)
                then
                    return t
                end
            end

            local lockedTask = getTaskById(State.LockedTaskId)
            if lockedTask and lockedTask.isEnabled() and now >= lockedTask.quarantineUntil then
                return lockedTask
            end
        end

        local bestTask = nil
        local bestScore = -math.huge

        for _, t in ipairs(Tasks) do
            if t.isEnabled()
                and now >= t.quarantineUntil
                and now >= t.nextAllowed
                and t.isContextReady(root)
            then
                local score = t.basePriority

                if t.id == "Coffin" and safeInCoffinRoom(root) then
                    score = score + 15
                end

                -- Anti-Starvation: Bekleyen göreve kademeli öncelik artışı
                local waitBonus = math.min((now - t.lastRunTime) * 4, 24)
                score = score + waitBonus

                -- Seri ceza: Aynı görev üst üste çalıştıysa diğerlerine fırsat ver
                score = score - (t.streak * 12)

                if score > bestScore then
                    bestScore = score
                    bestTask = t
                end
            end
        end

        return bestTask
    end

    local function executeTask(taskObj, root)
        local ok, didWork = pcall(taskObj.run)
        local finishTime = os.clock()
        taskObj.lastRunTime = finishTime

        if not ok then
            taskObj.errorCount = taskObj.errorCount + 1
            taskObj.streak = 0
            local quarantine = math.min(CONFIG_AI.ErrorQuarantine * taskObj.errorCount, 15)
            taskObj.quarantineUntil = finishTime + quarantine
            if State.LockedTaskId == taskObj.id then
                State.LockedTaskId = nil
            end
            warn(string.format("[AI Orchestrator] %s hatası (%d): %s", taskObj.name, taskObj.errorCount, tostring(didWork)))
            return false
        end

        taskObj.errorCount = 0

        if didWork then
            State.LastWorkTime = finishTime
            for _, other in ipairs(Tasks) do
                if other ~= taskObj then
                    other.streak = 0
                end
            end

            taskObj.streak = taskObj.streak + 1

            local multiEnabled = countEnabledTasks() > 1
            if multiEnabled and not taskObj.isLocked(root) and taskObj.streak >= taskObj.maxStreak then
                taskObj.nextAllowed = finishTime + taskObj.yieldDelay
                taskObj.streak = 0
            else
                taskObj.nextAllowed = 0
            end
            return true
        else
            taskObj.streak = 0
            local backoff = taskObj.idleBackoff
            if taskObj.id == "Coffin" and not safeInCoffinRoom(root) then
                backoff = 0.85
            end
            taskObj.nextAllowed = finishTime + backoff
            return false
        end
    end

    -- Orijinal imza korunur: UI veya dış çağrılar bozulmaz
    startGuardLogicLoop = function()
        if MainLoopRunning then return end
        MainLoopRunning = true

        local myToken = {}
        genv._AIOrchestratorToken = myToken
        resetRuntimeCounters()

        while hasAnyEnabled() and genv._AIOrchestratorToken == myToken do
            local _, root = getOrchestratorRoot()
            if not root then
                State.LockedTaskId = nil
                task.wait(CONFIG_AI.DeadTick)
            else
                local now = os.clock()
                local chosen = pickBestTask(root, now)

                if chosen then
                    local didWork = executeTask(chosen, root)
                    if didWork then
                        task.wait(CONFIG_AI.ActiveTick)
                    else
                        task.wait(CONFIG_AI.SwitchTick)
                    end
                else
                    -- Görevlerin kendi bilgilendirici yazısını (örn. Mutfak/Tabut) anında ezme
                    if (now - State.LastWorkTime) >= CONFIG_AI.IdleStatusDelay
                        and (now - State.LastIdleTextTime) >= 1.5
                    then
                        State.LastIdleTextTime = now
                        if not genv.AutoKitchen and not genv.AutoGuardBurn then
                            updateUIStatus("Bekleniyor...")
                        end
                    end
                    task.wait(CONFIG_AI.IdleTick)
                end
            end
        end

        if genv._AIOrchestratorToken == myToken then
            MainLoopRunning = false
            updateUIStatus("Durduruldu")
        end
    end

    -- Orijinal triggerLoop imzası korunur: UI toggle butonları aynen çalışır
    triggerLoop = function()
        if not MainLoopRunning and hasAnyEnabled() then
            task.spawn(startGuardLogicLoop)
        end
    end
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
