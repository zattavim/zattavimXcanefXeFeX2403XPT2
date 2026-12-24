-- ============================================================================
-- SGX Guard — Otomatik Paketlenmiş Tek Dosya Script (scripts/build.sh)
-- Kaynak Dosyalar (12 modül):
--   00_config_state.lua
--   01_helpers.lua
--   02a_engine_prompts.lua
--   02b_engine_movement.lua
--   02c_task_execute.lua
--   02d_task_clean.lua
--   02e_task_coffin.lua
--   02f_task_kitchen.lua
--   02fa_task_killloop.lua
--   02g_orchestrator.lua
--   03_ui.lua
--   04_bootstrap.lua
-- ============================================================================

-- ============================================================================
-- [MODULE: 00_config_state.lua]
-- ============================================================================
-- ============================================================================
-- ROBLOX SQUID GAME X - GUARD V3.8
-- 00_config_state.lua: Merkezi Durum, Yapılandırma, Sabitler ve Önbellekler
-- ============================================================================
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

    -- Roblox Servisleri (LocalPlayer beklemesi GuardCleanup kaydından önce tamamlanır)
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

    -- Diğer Roblox Servisleri (CurrentCamera dinamik olarak Helpers.GetCamera() ile okunur)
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
    RuntimeCache.KillLoopToolParts = setmetatable({}, { __mode = "k" })

    -- Başlangıç Görev Bayrakları (Executor Env Uyumluluğu)
    RuntimeCache.Env.AutoGuardExecute = false
    RuntimeCache.Env.AutoGuardClean = false
    RuntimeCache.Env.AutoGuardBurn = false
    RuntimeCache.Env.AutoKitchen = false
    RuntimeCache.Env.AutoKillLoop = false
    RuntimeCache.Env.AutoKillLoopHKill = false

    -- Yapılandırma (Orijinal 16 CONFIG anahtarı + Orchestrator ayarları)
    Config.WeaponNames = {
        "mps-5", "vector-9", "golden mps-5", "beatblaster", "skull spray",
        "ar-47", "m4", "aux-9", "raptor-12", "revolver", "gun", "pistol", "weapon", "silah", "rifle", "shotgun",
    }
    Config.BodyKeywords = { "clean", "temizle", "body", "corpse", "ceset" }
    Config.CoffinKeywords = { "coffin", "tabut", "box", "pick up", "grab", "take" }
    Config.BurnKeywords = { "burn", "incinerator", "fire", "yak", "fırın", "furnace", "cremat" }
    Config.KitchenBeefKeywords = { "beef", "meat", "et" }
    Config.KitchenPotatoKeywords = { "potato", "patates" }
    Config.KitchenCookKeywords = { "cook", "pişir", "stove", "oven" }
    Config.KitchenStoreKeywords = { "store", "depo", "fridge", "tray", "drop" }
    Config.KitchenReadyKeywords = { "cooked", "take food", "pick up food", "hazır" }

    Config.BodyBlacklist = { "coffin", "tabut", "beef", "potato", "kitchen", "cook", "store", "food", "door", "exit" }
    Config.CoffinBlacklist = {
        "beef", "meat", "potato", "patates", "kitchen", "cook", "stove", "store", "fridge", "tray", "food",
        "clean", "temizle", "door", "room", "equip", "outfit", "buy", "shop", "exit",
    }
    Config.KitchenBlacklist = {
        "coffin", "tabut", "body", "corpse", "ceset", "burn", "incinerator", "furnace", "clean",
        "sith", "skin", "guard", "equip", "buy", "outfit", "room", "door", "exit",
    }
    Config.HKillToolKeywords = {
        "sword", "kilic", "fork", "catal", "knife", "bicak", "dagger", "blade",
        "bat", "sopa", "fist", "punch", "yumruk", "hand", "melee", "axe",
        "balta", "hammer", "cekic", "crowbar", "pipe", "bottle", "stick",
        "pan", "tava", "katana", "spear", "mizrak", "club",
    }
    Config.HKillToolBlacklist = {
        "beef", "meat", "et", "potato", "patates", "cooked", "ready", "hazir",
        "plate", "tabak", "tray", "tepsi", "food", "coffin", "tabut", "bandage", "medkit",
    }

    Config.MovementMode = "Tween"
    Config.TweenSpeed = 95
    Config.NoclipOnMove = true
    Config.MaxCleanDistance = 250

    Config.KillLoop = {
        DefaultLoopCount = 5,
        MinLoopCount = 1,
        MaxLoopCount = 99,
        RespawnPauseSeconds = 3.0,
        MaxRespawnWaitSeconds = 30.0,
        StandardStandDistance = 8.0,
        HKillStandDistance = 2.6,
        ApproachDistance = 35.0,
    }

    Config.Orchestrator = {
        ActiveTick = 0.03,
        SwitchTick = 0.02,
        IdleTick = 0.12,
        DeadTick = 0.25,
        ErrorQuarantine = 4.0,
        MaxLockDuration = 12.0,
        IdleStatusDelay = 2.0,
    }

    -- Sabitler
    Constants.Version = "V3.8"
    Constants.GuiName = "SGX_Guard_V3_8_UI"
    Constants.TaskFlagMap = {
        Execute = "AutoGuardExecute",
        Clean = "AutoGuardClean",
        Burn = "AutoGuardBurn",
        Kitchen = "AutoKitchen",
        KillLoop = "AutoKillLoop",
    }

    Constants.TurkishCharMap = {
        ["İ"] = "i", ["ı"] = "i",
        ["Ş"] = "s", ["ş"] = "s",
        ["Ğ"] = "g", ["ğ"] = "g",
        ["Ü"] = "u", ["ü"] = "u",
        ["Ö"] = "o", ["ö"] = "o",
        ["Ç"] = "c", ["ç"] = "c",
    }

    Constants.KitchenCrossExclude = {
        Beef = { "potato", "patates", "cook", "pişir", "stove", "oven", "store", "depo", "fridge", "tray", "cooked", "ready", "hazır" },
        Potato = { "beef", "meat", "cook", "pişir", "stove", "oven", "store", "depo", "fridge", "tray", "cooked", "ready", "hazır" },
        Cook = { "beef", "meat", "potato", "patates", "store", "depo", "fridge", "tray", "cooked", "take food", "pick up food", "hazır" },
        Store = { "beef", "meat", "potato", "patates", "cook", "pişir", "stove", "oven", "cooked", "take food", "pick up food" },
        Ready = { "raw", "çiğ", "store", "depo", "fridge", "drop" },
    }

    Constants.OvenExclude = {
        "door", "exit", "kitchen", "cook", "pişir", "stove",
        "beef", "meat", "potato", "patates", "food", "store", "fridge", "tray",
        "clean", "temizle", "buy", "shop", "equip", "outfit",
    }

    Constants.OvenFullExclude = {
        "kitchen", "cook", "pişir", "stove", "food", "beef", "meat", "potato", "patates", "fridge", "tray",
        "door", "exit", "buy", "shop", "equip", "outfit", "clean", "temizle", "corpse", "body",
    }

    Constants.KitchenGenericContainers = { "plate", "tabak", "tray", "tepsi", "dish", "bowl" }

    Constants.KitchenStrictToolRules = {
        Beef = {
            include = { "beef", "meat", "et" },
            exclude = { "cooked", "ready", "hazir", "potato", "patates" },
        },
        Potato = {
            include = { "potato", "patates" },
            exclude = { "cooked", "ready", "hazir", "beef", "meat" },
        },
        ReadyFood = {
            include = { "cooked", "ready", "hazir" },
            exclude = { "raw", "cig" },
        },
    }

    Constants.CleanSettings = {
        MaxRetries = 2,
        MaxPromptFails = 2,
        IgnoreDuration = 6.0,
        SamePromptSkipDist = 3.5,
        RagdollDriftLimit = 4.5,
        DefaultMaxDist = 50,
        SpeedMultiplier = 1.6,
        StatusThrottle = 0.35,
        CleanupInterval = 5.0,
    }

    Constants.CoffinSettings = {
        RoomMaxDistance = 75,
        RoomMaxYDiff = 20,
        StateTimeout = 20,
        OvenScanCooldown = 3.0,
        MaxRetries = 2,
        SamePromptSkipDist = 3.5,
        SpeedMultiplier = 1.05,
        StatusThrottle = 0.4,
        OvenCacheMaxDist = 140,
        OvenEffectMaxDist = 120,
    }

    Constants.KitchenSettings = {
        StateTimeout = 20,
        MaxRetries = 2,
        SamePromptSkipDist = 3.5,
        SpeedMultiplier = 0.95,
        StatusThrottle = 0.4,
    }

    Constants.KillLoopSettings = {
        AttackStep = 0.03,
        HKillAttackStep = 0.06,
        RespawnPollStep = 0.08,
        RespawnSettleDelay = 0.25,
        StallTimeout = 6.0,
        EngagementTimeout = 18.0,
        EquipMaxWait = 0.45,
        StatusThrottle = 0.25,
        MaxTouchParts = 4,
        HitboxExpandSize = Vector3.new(5, 5, 5),
    }

    Constants.Timing = {
        PollFast = 0.025,
        PromptPreFaceWait = 0.03,
        PromptHoldStep = 0.03,
        MoveTweenPoll = 0.02,
        MoveTweenSettle = 0.02,
        MoveTeleportSettle = 0.035,
        UnsitMaxWait = 0.12,
        ExecuteEquipMaxWait = 0.45,
        ExecuteLoopStep = 0.03,
        ExecuteTimeout = 5.0,
        ExecuteIgnoreDuration = 6.0,
        RetryBackoffFast = 0.04,
        RetryBackoffStandard = 0.05,
    }

    -- Merkezi Durum Tablosu (SessionToken ve IsDisposed erken kayıt sonrası atanır)
    State.MainLoopRunning = false
    State.OrchestratorToken = nil
    State.ActiveTween = nil
    State.ActiveMoveRoot = nil
    State.IsMoving = false
    State.ActiveExecuteContext = nil
    State.ActiveKillLoopContext = nil
    State.Flags = {
        Execute = false,
        Clean = false,
        Burn = false,
        Kitchen = false,
        KillLoop = false,
    }
    State.CoffinData = {
        State = "PICKUP",
    }
    State.KillLoop = {
        TargetUserId = nil,
        TargetUsername = nil,
        TargetDisplayName = nil,
        LoopCount = Config.KillLoop.DefaultLoopCount,
        CompletedKills = 0,
        HKillMode = false,
        Phase = "IDLE",
        PauseDeadline = 0,
        RespawnWaitDeadline = 0,
        TargetHpPercent = 0,
        ActiveToolName = nil,
        Players = {},
    }
    State.LastStatusText = "V3.8 Pending..."
    State.UIMounted = false
    State.UIVisible = true
    State.UIActiveTab = "Tasks"

    -- Merkezi Bağlantı Kovaları
    Connections.Core = {}
    Connections.UI = {}
    Connections.Transient = {}
end

-- ============================================================================
-- [MODULE: 01_helpers.lua]
-- ============================================================================
-- ============================================================================
-- 01_helpers.lua: Ortak Yardımcılar, Oturum Doğrulama, Bağlantı & Metin Motoru
-- ============================================================================
do
    local cachedMinVoidY = -490
    local lastVoidHeightCheck = -math.huge
    local VOID_CACHE_TTL = 10.0

    local function readVoidHeight()
        return Services.Workspace.FallenPartsDestroyHeight
    end

    Helpers.IsSessionValid = function(token)
        if State.IsDisposed or State.SessionToken ~= SessionToken then
            return false
        end
        if token ~= nil and token ~= SessionToken then
            return false
        end
        return true
    end

    Helpers.GetCamera = function()
        return Services.Workspace.CurrentCamera
    end

    Helpers.GetTaskFlag = function(taskId)
        local envKey = Constants.TaskFlagMap[taskId]
        if envKey and RuntimeCache.Env[envKey] ~= nil then
            local envVal = RuntimeCache.Env[envKey] == true
            State.Flags[taskId] = envVal
            return envVal
        end
        return State.Flags[taskId] == true
    end

    Helpers.SetTaskFlag = function(taskId, enabled)
        local boolVal = enabled == true
        State.Flags[taskId] = boolVal
        local envKey = Constants.TaskFlagMap[taskId]
        if envKey then
            RuntimeCache.Env[envKey] = boolVal
        end
        return boolVal
    end

    Helpers.HasAnyTaskEnabled = function()
        return Helpers.GetTaskFlag("Execute")
            or Helpers.GetTaskFlag("Clean")
            or Helpers.GetTaskFlag("Burn")
            or Helpers.GetTaskFlag("Kitchen")
            or Helpers.GetTaskFlag("KillLoop")
    end

    Helpers.SetStatus = function(msg)
        local nextText = tostring(msg)
        if State.LastStatusText == nextText then
            return
        end
        State.LastStatusText = nextText
        if type(UI.UpdateStatus) == "function" then
            pcall(UI.UpdateStatus, State.LastStatusText)
        end
    end

    Helpers.AddConnection = function(bucketName, conn)
        if not conn then
            return nil
        end
        local bucket = Connections[bucketName]
        if type(bucket) ~= "table" then
            bucket = {}
            Connections[bucketName] = bucket
        end
        table.insert(bucket, conn)
        return conn
    end

    Helpers.SetTransientConnection = function(key, conn)
        local existing = Connections.Transient[key]
        if existing then
            Connections.Transient[key] = nil
            pcall(function()
                existing:Disconnect()
            end)
        end
        if conn ~= nil then
            Connections.Transient[key] = conn
        end
        return conn
    end

    Helpers.DisconnectBucket = function(bucketName)
        local bucket = Connections[bucketName]
        if type(bucket) ~= "table" then
            return
        end
        for k, conn in pairs(bucket) do
            if conn then
                pcall(function()
                    conn:Disconnect()
                end)
            end
            bucket[k] = nil
        end
    end

    Helpers.DisconnectAllConnections = function()
        Helpers.DisconnectBucket("Transient")
        Helpers.DisconnectBucket("Core")
        Helpers.DisconnectBucket("UI")
    end

    Helpers.IsSafePos = function(pos, myRootPos)
        if not pos or typeof(pos) ~= "Vector3" then
            return false
        end
        if pos.X ~= pos.X or pos.Y ~= pos.Y or pos.Z ~= pos.Z then
            return false
        end
        if math.abs(pos.X) >= 1e6
            or math.abs(pos.Y) >= 1e6
            or math.abs(pos.Z) >= 1e6
            or pos.Magnitude == math.huge
        then
            return false
        end

        local now = os.clock()
        if (now - lastVoidHeightCheck) >= VOID_CACHE_TTL then
            lastVoidHeightCheck = now
            local okVoid, voidHeight = pcall(readVoidHeight)
            if okVoid
                and type(voidHeight) == "number"
                and voidHeight == voidHeight
                and math.abs(voidHeight) < 1e6
            then
                cachedMinVoidY = voidHeight + 10
            else
                cachedMinVoidY = -490
            end
        end

        if pos.Y <= cachedMinVoidY then
            return false
        end

        if typeof(myRootPos) == "Vector3"
            and myRootPos.Y == myRootPos.Y
            and math.abs(myRootPos.Y) < 1e6
            and pos.Y < (myRootPos.Y - 55)
        then
            return false
        end
        return true
    end

    Helpers.GetCharacterParts = function()
        local character = Services.LocalPlayer.Character
        if not character or not character.Parent then
            return nil, nil, nil
        end
        local rootPart = character:FindFirstChild("HumanoidRootPart")
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if rootPart and rootPart:IsA("BasePart") and humanoid and humanoid.Health > 0 then
            return character, rootPart, humanoid
        end
        return nil, nil, nil
    end

    Helpers.GetPlayerHealthPercent = function(humanoid)
        if not humanoid or typeof(humanoid) ~= "Instance" or not humanoid:IsA("Humanoid") then
            return 0
        end
        local health = humanoid.Health
        local maxHealth = humanoid.MaxHealth
        if type(health) ~= "number"
            or type(maxHealth) ~= "number"
            or health ~= health
            or maxHealth ~= maxHealth
            or maxHealth <= 0
            or maxHealth == math.huge
        then
            return 0
        end
        if health <= 0 then
            return 0
        end
        if health == math.huge then
            return 100
        end
        local pct = math.floor(math.clamp(health / maxHealth, 0, 1) * 100 + 0.5)
        if pct <= 0 then
            return 1
        end
        return math.clamp(pct, 0, 100)
    end

    Helpers.GetPlayerByUserId = function(userId)
        if type(userId) ~= "number" or userId ~= userId or math.abs(userId) == math.huge then
            return nil
        end
        local ok, plr = pcall(Services.Players.GetPlayerByUserId, Services.Players, userId)
        if not ok or not plr or typeof(plr) ~= "Instance" then
            return nil
        end
        if plr.Parent ~= Services.Players or plr == Services.LocalPlayer then
            return nil
        end
        return plr
    end

    Helpers.GetAliveRoot = function(requiredTaskId)
        if not Helpers.IsSessionValid() then
            return nil, nil
        end
        if requiredTaskId ~= nil and not Helpers.GetTaskFlag(requiredTaskId) then
            return nil, nil
        end
        local character, rootPart, humanoid = Helpers.GetCharacterParts()
        if not character or not rootPart or not humanoid then
            return nil, nil
        end
        return character, rootPart
    end

    Helpers.WaitUntil = function(predicate, maxWait, pollInterval, requiredTaskId)
        if type(predicate) ~= "function" then
            return false, "aborted"
        end

        local timeout = (type(maxWait) == "number" and maxWait >= 0) and maxWait or 0
        local step = (type(pollInterval) == "number" and pollInterval > 0) and pollInterval or 0.025
        local deadline = os.clock() + timeout

        while true do
            if not Helpers.IsSessionValid() then
                return false, "aborted"
            end
            if requiredTaskId ~= nil and not Helpers.GetTaskFlag(requiredTaskId) then
                return false, "aborted"
            end
            local char, root, humanoid = Helpers.GetCharacterParts()
            if not char or not root or not humanoid then
                return false, "aborted"
            end

            if predicate(char, root, humanoid) then
                return true, "matched"
            end

            local remaining = deadline - os.clock()
            if remaining <= 0 then
                return false, "timeout"
            end

            task.wait(math.min(step, remaining))
        end
    end

    Helpers.GetPromptPos = function(desc)
        if not desc or not desc.Parent then
            return nil
        end
        local parent = desc.Parent
        if parent:IsA("BasePart") then
            return parent.Position
        elseif parent:IsA("Attachment") then
            return parent.WorldPosition
        elseif parent:IsA("Model") then
            if parent.PrimaryPart then
                return parent.PrimaryPart.Position
            end
            local ok, cf = pcall(function()
                return parent:GetPivot()
            end)
            if ok and cf then
                return cf.Position
            end
        end
        return nil
    end

    Helpers.IsPromptValid = function(prompt, char)
        if not prompt then
            return false
        end
        if typeof(prompt) == "Instance" then
            if not prompt.Parent or not prompt:IsDescendantOf(Services.Workspace) then
                return false
            end
            if char and typeof(char) == "Instance" and prompt:IsDescendantOf(char) then
                return false
            end
            if prompt:IsA("ProximityPrompt") and not prompt.Enabled then
                return false
            end
        end
        return true
    end

    Helpers.NormalizeText = function(str)
        if not str or str == "" then
            return ""
        end
        local folded = string.gsub(tostring(str), "[\194-\244][\128-\191]*", Constants.TurkishCharMap)
        return string.lower(folded)
    end

    Helpers.GetNormalizedList = function(list)
        if type(list) ~= "table" then
            return nil
        end
        local listCount = #list
        local cached = RuntimeCache.NormalizedCache[list]
        if cached and cached.count == listCount then
            return cached.items
        end
        local normalized = {}
        for _, item in ipairs(list) do
            local normItem = Helpers.NormalizeText(item)
            if normItem ~= "" then
                table.insert(normalized, normItem)
            end
        end
        RuntimeCache.NormalizedCache[list] = {
            count = listCount,
            items = normalized,
        }
        return normalized
    end

    Helpers.MatchesNormalizedWord = function(fullText, paddedText, normKw)
        if type(fullText) ~= "string" or type(normKw) ~= "string" or normKw == "" then
            return false
        end
        if #normKw <= 3 then
            local padded = paddedText or (" " .. string.gsub(fullText, "[%p%c]", " ") .. " ")
            return string.find(padded, " " .. normKw .. " ", 1, true) ~= nil
        end
        return string.find(fullText, normKw, 1, true) ~= nil
    end

    Helpers.MatchesKeyword = function(fullText, paddedText, kw)
        return Helpers.MatchesNormalizedWord(fullText, paddedText, Helpers.NormalizeText(kw))
    end

    Helpers.IsBlacklisted = function(text, list)
        local normList = Helpers.GetNormalizedList(list)
        if not normList then
            return false
        end
        for _, normEx in ipairs(normList) do
            if string.find(text, normEx, 1, true) then
                return true
            end
        end
        return false
    end
end

-- ============================================================================
-- [MODULE: 02a_engine_prompts.lua]
-- ============================================================================
-- ============================================================================
-- 02a_engine_prompts.lua: Olay Tabanlı Prompt & Efekt Önbelleği, Radar, Ateşleme
-- ============================================================================
do
    local ROOM_CACHE_TTL = 0.25
    local ROOM_CACHE_MOVE_TOLERANCE = 4
    local COOK_OVEN_FULL_EXCLUDE = { "incin", "furnace", "cremat", "coffin", "tabut", "burn" }
    local OVEN_PICKUP_EXCLUDE = { "pick up", "grab", "take" }

    local roomCache = {
        valid = false,
        result = false,
        time = 0,
        pos = nil,
    }

    local function readPromptHold(prompt)
        return prompt.HoldDuration
    end

    local function readPromptLoS(prompt)
        return prompt.RequiresLineOfSight
    end

    local function setPromptLoS(prompt, value)
        prompt.RequiresLineOfSight = value
    end

    local function beginPromptHold(prompt)
        prompt:InputHoldBegin()
    end

    local function endPromptHold(prompt)
        prompt:InputHoldEnd()
    end

    local function lookAtHorizontal(rootPart, lookPos)
        rootPart.CFrame = CFrame.lookAt(rootPart.Position, lookPos)
    end

    local function isEligibleOvenEffect(inst)
        local parent = inst.Parent
        if not parent then
            return false
        end
        local validHost = parent:IsA("BasePart")
            or (parent:IsA("Attachment") and parent.Parent ~= nil and parent.Parent:IsA("BasePart"))
        if not validHost then
            return false
        end
        for _, plr in ipairs(Services.Players:GetPlayers()) do
            local plrChar = plr.Character
            if plrChar and inst:IsDescendantOf(plrChar) then
                return false
            end
        end
        return true
    end

    local function registerWorkspaceDescendant(inst)
        if not Helpers.IsSessionValid() or not inst then
            return
        end
        if inst:IsA("ProximityPrompt") then
            RuntimeCache.PromptCache[inst] = {}
        elseif (inst:IsA("ParticleEmitter") or inst:IsA("Fire")) and isEligibleOvenEffect(inst) then
            RuntimeCache.OvenEffectCache[inst] = true
        end
    end

    local function unregisterWorkspaceDescendant(inst)
        if RuntimeCache.PromptCache[inst] then
            RuntimeCache.PromptCache[inst] = nil
        end
        if RuntimeCache.OvenEffectCache[inst] then
            RuntimeCache.OvenEffectCache[inst] = nil
        end
    end

    local function getPromptEntry(desc)
        local entry = RuntimeCache.PromptCache[desc]
        if type(entry) ~= "table" then
            entry = {}
            RuntimeCache.PromptCache[desc] = entry
        end

        local act = desc.ActionText or ""
        local obj = desc.ObjectText or ""
        local name = desc.Name
        local parent = desc.Parent
        local gp = parent and parent.Parent or nil
        local ggp = gp and gp.Parent or nil

        if entry.localText == nil
            or entry.act ~= act
            or entry.obj ~= obj
            or entry.name ~= name
            or entry.parent ~= parent
            or entry.gp ~= gp
            or entry.ggp ~= ggp
        then
            local pName = parent and parent.Name or ""
            local gpName = gp and gp.Name or ""
            local ggpName = ggp and ggp.Name or ""
            local directPartName = (parent and parent:IsA("Attachment") and gp and gp:IsA("BasePart")) and gpName or ""

            local normAct = Helpers.NormalizeText(act)
            local localRest = Helpers.NormalizeText(obj .. " " .. name .. " " .. pName .. " " .. directPartName)
            local localText = normAct ~= "" and (normAct .. " " .. localRest) or localRest
            local ancestorText = Helpers.NormalizeText(gpName .. " " .. ggpName)
            local fullText = ancestorText ~= "" and (localText .. " " .. ancestorText) or localText

            entry.act = act
            entry.obj = obj
            entry.name = name
            entry.parent = parent
            entry.gp = gp
            entry.ggp = ggp
            entry.normAct = normAct
            entry.localText = localText
            entry.fullText = fullText
            entry.paddedText = nil
        end

        return entry
    end

    local function getPaddedText(entry)
        local padded = entry.paddedText
        if padded == nil then
            padded = " " .. string.gsub(entry.fullText, "[%p%c]", " ") .. " "
            entry.paddedText = padded
        end
        return padded
    end

    local function getAutoCrossExclude(includeKws)
        if includeKws == Config.KitchenBeefKeywords then
            return Constants.KitchenCrossExclude.Beef
        end
        if includeKws == Config.KitchenPotatoKeywords then
            return Constants.KitchenCrossExclude.Potato
        end
        if includeKws == Config.KitchenCookKeywords then
            return Constants.KitchenCrossExclude.Cook
        end
        if includeKws == Config.KitchenStoreKeywords then
            return Constants.KitchenCrossExclude.Store
        end
        if includeKws == Config.KitchenReadyKeywords then
            return Constants.KitchenCrossExclude.Ready
        end
        return nil
    end

    local function isPromptInRoomRange(prompt, rootPos, maxDistance, maxYDiff)
        if not prompt then
            return false
        end
        local pos = Helpers.GetPromptPos(prompt)
        if not pos then
            return false
        end
        local dist = (rootPos - pos).Magnitude
        local yDiff = math.abs(rootPos.Y - pos.Y)
        return dist <= maxDistance and yDiff <= maxYDiff
    end

    Core.ResetPromptRuntimeCache = function()
        roomCache.valid = false
        roomCache.result = false
        roomCache.time = 0
        roomCache.pos = nil
    end

    Core.InitPromptCache = function()
        Core.ResetPromptRuntimeCache()
        table.clear(RuntimeCache.PromptCache)
        table.clear(RuntimeCache.OvenEffectCache)

        for _, desc in ipairs(Services.Workspace:GetDescendants()) do
            if desc:IsA("ProximityPrompt") then
                RuntimeCache.PromptCache[desc] = {}
            elseif (desc:IsA("ParticleEmitter") or desc:IsA("Fire")) and isEligibleOvenEffect(desc) then
                RuntimeCache.OvenEffectCache[desc] = true
            end
        end

        Helpers.AddConnection("Core", Services.Workspace.DescendantAdded:Connect(registerWorkspaceDescendant))
        Helpers.AddConnection("Core", Services.Workspace.DescendantRemoving:Connect(unregisterWorkspaceDescendant))
    end

    Core.GetPrompt = function(includeKws, excludeKws, ignoreEnabled, filterFn)
        local char, myRoot = Helpers.GetCharacterParts()
        local myPos = myRoot and myRoot.Position or nil
        if myPos == nil then
            return nil
        end

        local normIncludeList = Helpers.GetNormalizedList(includeKws)
        if not normIncludeList or #normIncludeList == 0 then
            return nil
        end

        local crossEx = getAutoCrossExclude(includeKws)
        local isKitchenCook = (includeKws == Config.KitchenCookKeywords)
        local needsPadded = false
        for _, normInc in ipairs(normIncludeList) do
            if #normInc <= 3 then
                needsPadded = true
                break
            end
        end

        local bestPrompt = nil
        local bestDist = math.huge

        for desc in pairs(RuntimeCache.PromptCache) do
            if not desc or not desc.Parent or not desc:IsDescendantOf(Services.Workspace) then
                RuntimeCache.PromptCache[desc] = nil
            elseif (ignoreEnabled or desc.Enabled) and not (char and desc:IsDescendantOf(char)) then
                local parent = desc.Parent
                if parent:IsA("BasePart") or parent:IsA("Model") or parent:IsA("Attachment") then
                    local entry = getPromptEntry(desc)
                    local localText = entry.localText
                    local fullText = entry.fullText

                    if not Helpers.IsBlacklisted(localText, excludeKws)
                        and not Helpers.IsBlacklisted(localText, crossEx)
                        and (not isKitchenCook or not Helpers.IsBlacklisted(fullText, COOK_OVEN_FULL_EXCLUDE))
                    then
                        local matched = false
                        local padded = needsPadded and getPaddedText(entry) or nil
                        for _, normInc in ipairs(normIncludeList) do
                            if Helpers.MatchesNormalizedWord(fullText, padded, normInc) then
                                matched = true
                                break
                            end
                        end

                        if matched then
                            local pos = Helpers.GetPromptPos(desc)
                            if pos then
                                local dist = (myPos - pos).Magnitude
                                if dist < bestDist
                                    and Helpers.IsSafePos(pos, myPos)
                                    and (filterFn == nil or filterFn(desc, pos, dist))
                                then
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

    Core.GetOvenPrompt = function(ignoreEnabled)
        local char, myRoot = Helpers.GetCharacterParts()
        local myPos = myRoot and myRoot.Position or nil
        if myPos == nil then
            return nil
        end

        local normBurnKws = Helpers.GetNormalizedList(Config.BurnKeywords)
        local allowDisabled = ignoreEnabled == true
        local bestPrompt = nil
        local bestDist = math.huge

        for desc in pairs(RuntimeCache.PromptCache) do
            if not desc or not desc.Parent or not desc:IsDescendantOf(Services.Workspace) then
                RuntimeCache.PromptCache[desc] = nil
            elseif (allowDisabled or desc.Enabled) and not (char and desc:IsDescendantOf(char)) then
                local parent = desc.Parent
                if parent:IsA("BasePart") or parent:IsA("Model") or parent:IsA("Attachment") then
                    local entry = getPromptEntry(desc)
                    local localText = entry.localText
                    local fullText = entry.fullText

                    if not Helpers.IsBlacklisted(localText, Constants.OvenExclude)
                        and not Helpers.IsBlacklisted(fullText, Constants.OvenFullExclude)
                        and not Helpers.IsBlacklisted(localText, OVEN_PICKUP_EXCLUDE)
                    then
                        local hasOvenKeyword = string.find(fullText, "incin", 1, true) ~= nil
                            or string.find(fullText, "firin", 1, true) ~= nil
                            or string.find(fullText, "oven", 1, true) ~= nil

                        if not hasOvenKeyword then
                            local padded = getPaddedText(entry)
                            if string.find(padded, " yak ", 1, true) ~= nil then
                                hasOvenKeyword = true
                            elseif normBurnKws then
                                for _, normBurn in ipairs(normBurnKws) do
                                    if Helpers.MatchesNormalizedWord(fullText, padded, normBurn) then
                                        hasOvenKeyword = true
                                        break
                                    end
                                end
                            end
                        end

                        local isContextInteract = (entry.normAct == "interact") and (
                            hasOvenKeyword
                            or string.find(fullText, "fire", 1, true) ~= nil
                        )

                        if hasOvenKeyword or isContextInteract then
                            local pos = Helpers.GetPromptPos(desc)
                            if pos then
                                local dist = (myPos - pos).Magnitude
                                if dist < bestDist and Helpers.IsSafePos(pos, myPos) then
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

    Core.IsInCoffinRoom = function(rootPart)
        if not rootPart
            or typeof(rootPart) ~= "Instance"
            or not rootPart.Parent
            or not rootPart:IsA("BasePart")
        then
            return false
        end

        local now = os.clock()
        local rootPos = rootPart.Position
        if roomCache.valid
            and roomCache.pos ~= nil
            and (now - roomCache.time) < ROOM_CACHE_TTL
            and (rootPos - roomCache.pos).Magnitude < ROOM_CACHE_MOVE_TOLERANCE
        then
            return roomCache.result
        end

        local maxDistance = Constants.CoffinSettings.RoomMaxDistance
        local maxYDiff = Constants.CoffinSettings.RoomMaxYDiff

        local result = isPromptInRoomRange(Core.GetOvenPrompt(false), rootPos, maxDistance, maxYDiff)
        if not result then
            result = isPromptInRoomRange(
                Core.GetPrompt(Config.CoffinKeywords, Config.CoffinBlacklist, false),
                rootPos,
                maxDistance,
                maxYDiff
            )
        end
        if not result then
            result = isPromptInRoomRange(Core.GetOvenPrompt(true), rootPos, maxDistance, maxYDiff)
        end
        if not result then
            result = isPromptInRoomRange(
                Core.GetPrompt(Config.CoffinKeywords, Config.CoffinBlacklist, true),
                rootPos,
                maxDistance,
                maxYDiff
            )
        end

        roomCache.valid = true
        roomCache.result = result
        roomCache.time = now
        roomCache.pos = rootPos
        return result
    end

    Core.FirePrompt = function(prompt, rootPart, targetPos, fastMode)
        if not Helpers.IsSessionValid() then
            return false
        end
        if not prompt or typeof(prompt) ~= "Instance" or not prompt.Parent or not prompt:IsA("ProximityPrompt") then
            return false
        end
        if not rootPart
            or typeof(rootPart) ~= "Instance"
            or not rootPart.Parent
            or not rootPart:IsA("BasePart")
        then
            return false
        end
        if not Helpers.IsSafePos(targetPos, rootPart.Position) then
            return false
        end

        local initChar, initRoot = Helpers.GetCharacterParts()
        if not initChar or initRoot ~= rootPart then
            return false
        end
        if not Helpers.IsPromptValid(prompt, initChar) then
            return false
        end

        if (rootPart.Position - targetPos).Magnitude > 30 then
            return false
        end

        if not fastMode then
            local lookPos = Vector3.new(targetPos.X, rootPart.Position.Y, targetPos.Z)
            local lookDir = lookPos - rootPart.Position
            if lookDir.Magnitude > 0.1 and rootPart.CFrame.LookVector:Dot(lookDir.Unit) < 0.85 then
                pcall(lookAtHorizontal, rootPart, lookPos)
                task.wait(Constants.Timing.PromptPreFaceWait)

                if not Helpers.IsSessionValid() then
                    return false
                end
                local liveChar, liveRoot = Helpers.GetCharacterParts()
                if not liveChar or liveRoot ~= rootPart or not rootPart.Parent then
                    return false
                end
                if not Helpers.IsPromptValid(prompt, liveChar) then
                    return false
                end
                local livePromptPos = Helpers.GetPromptPos(prompt)
                if not livePromptPos or not Helpers.IsSafePos(livePromptPos, liveRoot.Position) then
                    return false
                end
                if (liveRoot.Position - livePromptPos).Magnitude > 30 then
                    return false
                end
            end
        end

        local okHold, rawHold = pcall(readPromptHold, prompt)
        local origHold = (okHold and type(rawHold) == "number" and rawHold == rawHold and rawHold >= 0) and rawHold or 0

        local okLoS, rawLoS = pcall(readPromptLoS, prompt)
        local origLoS = okLoS and rawLoS or nil
        if okLoS then
            pcall(setPromptLoS, prompt, false)
        end

        local fired = false
        if typeof(fireproximityprompt) == "function" then
            local okFire = pcall(fireproximityprompt, prompt, 1, true)
            if not okFire then
                okFire = pcall(fireproximityprompt, prompt)
            end
            fired = okFire
        end

        if not fired then
            local okBegin = pcall(beginPromptHold, prompt)
            if okBegin then
                local holdWait = origHold > 0 and (origHold + 0.05) or 0.10
                local holdStart = os.clock()
                local holdDeadline = holdStart + holdWait
                local holdStep = Constants.Timing.PromptHoldStep
                local holdCompleted = true

                while true do
                    local remaining = holdDeadline - os.clock()
                    if remaining <= 0 then
                        break
                    end
                    task.wait(math.min(holdStep, remaining))

                    if not Helpers.IsSessionValid() then
                        holdCompleted = false
                        break
                    end
                    local liveChar, liveRoot = Helpers.GetCharacterParts()
                    if not liveChar or liveRoot ~= rootPart then
                        holdCompleted = false
                        break
                    end
                    if not Helpers.IsPromptValid(prompt, liveChar) then
                        if (os.clock() - holdStart + 1e-4) < origHold then
                            holdCompleted = false
                        end
                        break
                    end
                end

                if prompt and prompt.Parent then
                    pcall(endPromptHold, prompt)
                end
                fired = holdCompleted
            end
        end

        if okLoS and prompt and prompt.Parent then
            pcall(setPromptLoS, prompt, origLoS)
        end

        return fired
    end
end

-- ============================================================================
-- [MODULE: 02b_engine_movement.lua]
-- ============================================================================
-- ============================================================================
-- 02b_engine_movement.lua: Önbellekli Noclip ve Güvenli Hareket Motoru
-- ============================================================================
do
    local SAFE_MOVE_OFFSET = Vector3.new(1.0, 2.5, 1.0)
    local activeMoveToken = nil
    local boundNoclipChar = nil

    local function setPartCanCollide(part, value)
        part.CanCollide = value
    end

    local function zeroRootVelocity(root)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end

    local function releaseRootPart(root)
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.Anchored = false
    end

    local function cancelTweenSafe(tween)
        tween:Cancel()
    end

    local function unsitHumanoid(humanoid)
        humanoid.Sit = false
        humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
    end

    local function teleportRootTo(root, dest)
        root.Anchored = true
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        root.CFrame = CFrame.new(dest)
    end

    Core.RestoreNoclip = function()
        for part, origCollide in pairs(RuntimeCache.NoclipSaved) do
            if part and part.Parent and part:IsA("BasePart") then
                pcall(setPartCanCollide, part, origCollide)
            end
            RuntimeCache.NoclipSaved[part] = nil
        end
    end

    Core.BindCharacterNoclipCache = function(character)
        Core.RestoreNoclip()
        table.clear(RuntimeCache.CharacterParts)
        Helpers.SetTransientConnection("CharNoclipAdd", nil)
        Helpers.SetTransientConnection("CharNoclipRem", nil)

        if not character or typeof(character) ~= "Instance" then
            boundNoclipChar = nil
            return
        end

        boundNoclipChar = character

        for _, desc in ipairs(character:GetDescendants()) do
            if desc:IsA("BasePart") then
                RuntimeCache.CharacterParts[desc] = true
            end
        end

        Helpers.SetTransientConnection("CharNoclipAdd", character.DescendantAdded:Connect(function(desc)
            if not Helpers.IsSessionValid() then
                return
            end
            if desc and desc:IsA("BasePart") then
                RuntimeCache.CharacterParts[desc] = true
            end
        end))

        Helpers.SetTransientConnection("CharNoclipRem", character.DescendantRemoving:Connect(function(desc)
            if RuntimeCache.CharacterParts[desc] then
                RuntimeCache.CharacterParts[desc] = nil
            end
            local origCollide = RuntimeCache.NoclipSaved[desc]
            if origCollide ~= nil then
                RuntimeCache.NoclipSaved[desc] = nil
                if desc and desc:IsA("BasePart") then
                    pcall(setPartCanCollide, desc, origCollide)
                end
            end
        end))
    end

    Core.EnsureUnsit = function(humanoid, char, rootPart, taskId)
        if not humanoid or typeof(humanoid) ~= "Instance" or not humanoid.Parent then
            return false
        end
        if not humanoid.Sit and humanoid.SeatPart == nil then
            return true
        end

        pcall(unsitHumanoid, humanoid)
        local _, reason = Helpers.WaitUntil(function(liveChar, liveRoot, liveHum)
            if liveChar ~= char or liveRoot ~= rootPart or liveHum ~= humanoid then
                return true
            end
            return not liveHum.Sit and liveHum.SeatPart == nil
        end, Constants.Timing.UnsitMaxWait, Constants.Timing.MoveTweenPoll, taskId)

        if reason == "aborted" or not Helpers.IsSessionValid() then
            return false
        end
        if taskId ~= nil and not Helpers.GetTaskFlag(taskId) then
            return false
        end
        if Services.LocalPlayer.Character ~= char then
            return false
        end
        if not char or not char.Parent or not rootPart or not rootPart.Parent then
            return false
        end
        if not humanoid.Parent or humanoid.Health <= 0 then
            return false
        end
        return true
    end

    Core.InitMovement = function()
        if Services.LocalPlayer.Character then
            Core.BindCharacterNoclipCache(Services.LocalPlayer.Character)
        end

        Helpers.AddConnection("Core", Services.RunService.Stepped:Connect(function()
            if not Helpers.IsSessionValid() then
                return
            end
            local liveChar = Services.LocalPlayer.Character
            if State.IsMoving and Config.NoclipOnMove and liveChar and liveChar.Parent then
                if boundNoclipChar ~= liveChar then
                    Core.BindCharacterNoclipCache(liveChar)
                end
                for part in pairs(RuntimeCache.CharacterParts) do
                    if not part or not part.Parent then
                        RuntimeCache.CharacterParts[part] = nil
                        RuntimeCache.NoclipSaved[part] = nil
                    elseif part.CanCollide then
                        if RuntimeCache.NoclipSaved[part] == nil then
                            RuntimeCache.NoclipSaved[part] = true
                        end
                        part.CanCollide = false
                    end
                end
            elseif next(RuntimeCache.NoclipSaved) ~= nil then
                Core.RestoreNoclip()
            end
        end))
    end

    Core.CancelMovement = function()
        activeMoveToken = nil

        if State.ActiveTween then
            local tweenToCancel = State.ActiveTween
            State.ActiveTween = nil
            pcall(cancelTweenSafe, tweenToCancel)
        end

        Helpers.SetTransientConnection("TweenCompleted", nil)

        if State.ActiveMoveRoot then
            local rootToRelease = State.ActiveMoveRoot
            State.ActiveMoveRoot = nil
            if rootToRelease.Parent then
                pcall(releaseRootPart, rootToRelease)
            end
        end

        State.IsMoving = false
        Core.RestoreNoclip()
    end

    Core.MoveToPosition = function(targetPos, speedMultiplier, taskId)
        if not Helpers.IsSessionValid() then
            return false
        end
        if taskId ~= nil and not Helpers.GetTaskFlag(taskId) then
            return false
        end

        local char, rootPart, humanoid = Helpers.GetCharacterParts()
        if not char or not rootPart or not humanoid then
            return false
        end
        if not Helpers.IsSafePos(targetPos, rootPart.Position) then
            return false
        end

        if not Core.EnsureUnsit(humanoid, char, rootPart, taskId) then
            return false
        end
        if not Helpers.IsSafePos(targetPos, rootPart.Position) then
            return false
        end

        local multiplier = speedMultiplier or 1
        local dest = targetPos + SAFE_MOVE_OFFSET

        local initialDist = (rootPart.Position - dest).Magnitude
        if initialDist <= 1.8 then
            pcall(zeroRootVelocity, rootPart)
            return true
        end

        if State.ActiveTween then
            local prevTween = State.ActiveTween
            State.ActiveTween = nil
            pcall(cancelTweenSafe, prevTween)
            Helpers.SetTransientConnection("TweenCompleted", nil)
        end

        if State.ActiveMoveRoot and State.ActiveMoveRoot ~= rootPart and State.ActiveMoveRoot.Parent then
            pcall(releaseRootPart, State.ActiveMoveRoot)
        end

        local moveToken = {}
        activeMoveToken = moveToken

        if Config.MovementMode == "Teleport" then
            State.ActiveMoveRoot = rootPart
            local okTeleport = pcall(teleportRootTo, rootPart, dest)

            task.wait(Constants.Timing.MoveTeleportSettle)

            if Helpers.IsSessionValid()
                and activeMoveToken == moveToken
                and State.ActiveMoveRoot == rootPart
            then
                activeMoveToken = nil
                State.ActiveMoveRoot = nil
                if rootPart.Parent then
                    pcall(releaseRootPart, rootPart)
                end
            end

            if not okTeleport or not Helpers.IsSessionValid() then
                return false
            end
            if taskId ~= nil and not Helpers.GetTaskFlag(taskId) then
                return false
            end
            return Services.LocalPlayer.Character == char
                and char.Parent ~= nil
                and rootPart.Parent ~= nil
                and humanoid.Parent ~= nil
                and humanoid.Health > 0
        else
            State.IsMoving = true
            State.ActiveMoveRoot = rootPart

            local activeSpeed = math.max((Config.TweenSpeed or 95) * multiplier, 15)
            local duration = math.clamp(initialDist / activeSpeed, 0.08, 12.0)
            local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear)

            local completed = false
            local cancelled = false

            local okMove = pcall(function()
                rootPart.Anchored = true
                rootPart.AssemblyLinearVelocity = Vector3.zero
                rootPart.AssemblyAngularVelocity = Vector3.zero

                local tween = Services.TweenService:Create(rootPart, tweenInfo, { CFrame = CFrame.new(dest) })
                State.ActiveTween = tween

                Helpers.SetTransientConnection("TweenCompleted", tween.Completed:Connect(function(playbackState)
                    if playbackState == Enum.PlaybackState.Completed then
                        completed = true
                    else
                        cancelled = true
                    end
                end))

                tween:Play()

                while not completed and not cancelled do
                    local taskStopped = (taskId ~= nil and not Helpers.GetTaskFlag(taskId))
                    if not Helpers.IsSessionValid()
                        or taskStopped
                        or not Helpers.HasAnyTaskEnabled()
                        or activeMoveToken ~= moveToken
                        or State.ActiveTween ~= tween
                        or Services.LocalPlayer.Character ~= char
                        or not char.Parent
                        or not rootPart.Parent
                        or not humanoid.Parent
                        or humanoid.Health <= 0
                    then
                        pcall(cancelTweenSafe, tween)
                        cancelled = true
                        break
                    end
                    task.wait(Constants.Timing.MoveTweenPoll)
                end
            end)

            if Helpers.IsSessionValid()
                and activeMoveToken == moveToken
                and State.ActiveMoveRoot == rootPart
            then
                Helpers.SetTransientConnection("TweenCompleted", nil)
                State.ActiveTween = nil
                State.IsMoving = false
                State.ActiveMoveRoot = nil
                activeMoveToken = nil

                if rootPart.Parent then
                    pcall(releaseRootPart, rootPart)
                end
                Core.RestoreNoclip()
            end

            if Helpers.IsSessionValid() and okMove and completed and not cancelled then
                task.wait(Constants.Timing.MoveTweenSettle)
                return Helpers.IsSessionValid()
                    and Services.LocalPlayer.Character == char
                    and char.Parent ~= nil
                    and rootPart.Parent ~= nil
                    and humanoid.Parent ~= nil
                    and humanoid.Health > 0
                    and (taskId == nil or Helpers.GetTaskFlag(taskId))
            end

            return false
        end
    end
end

-- ============================================================================
-- [MODULE: 02c_task_execute.lua]
-- ============================================================================
-- ============================================================================
-- 02c_task_execute.lua: Görev 1 - Aimbot & Olay Tabanlı Hedef Gösterge Önbelleği
-- ============================================================================
do
    local CAM_LOCAL_OFFSET = CFrame.new(0, 1.5, 4)
    local FALLBACK_STAND_OFFSET = Vector3.new(0, 0, -8)
    local MAX_TARGET_VELOCITY = 200

    local PlayerTrackerConns = {}
    local TempIgnoreTargets = {}
    local LastWeaponStatusTime = 0

    local function disconnectConnSafe(conn)
        if conn then
            pcall(conn.Disconnect, conn)
        end
    end

    local function getIndicatorKind(desc)
        if not desc then
            return nil
        end
        if desc:IsA("Highlight") then
            return "Highlight"
        elseif desc:IsA("TextLabel") then
            return "TextLabel"
        end
        return nil
    end

    local function matchesNormalizedList(normName, list)
        local normList = Helpers.GetNormalizedList(list)
        if not normList then
            return false
        end
        for _, keyword in ipairs(normList) do
            if string.find(normName, keyword, 1, true) then
                return true
            end
        end
        return false
    end

    local function checkWeaponTool(tool)
        if not tool or not tool:IsA("Tool") then
            return false
        end
        local normName = Helpers.NormalizeText(tool.Name)
        if normName == "" then
            return false
        end
        return matchesNormalizedList(normName, Config.WeaponNames)
    end

    local function isHKillKeywordTool(tool)
        if not tool or not tool:IsA("Tool") then
            return false
        end
        if Core.IsHKillBlacklistedTool(tool.Name) then
            return false
        end
        local normName = Helpers.NormalizeText(tool.Name)
        if normName == "" then
            return false
        end
        return matchesNormalizedList(normName, Config.HKillToolKeywords)
            or matchesNormalizedList(normName, Config.WeaponNames)
    end

    local function isHKillFallbackTool(tool)
        if not tool or not tool:IsA("Tool") then
            return false
        end
        if Core.IsHKillBlacklistedTool(tool.Name) then
            return false
        end
        local hasScript = false
        for _, child in ipairs(tool:GetChildren()) do
            if child.Name == "Handle" or child:IsA("BasePart") or child:IsA("RemoteEvent") then
                return true
            end
            if child:IsA("LocalScript") or child:IsA("Script") then
                hasScript = true
            end
        end
        if tool:FindFirstChild("Handle", true) ~= nil then
            return true
        end
        if tool.RequiresHandle == false and hasScript then
            return true
        end
        return false
    end

    local function equipToolSafe(humanoid, tool)
        humanoid:EquipTool(tool)
    end

    local function setAutoRotate(humanoid, value)
        humanoid.AutoRotate = value
    end

    local function setCameraType(cam, camType)
        cam.CameraType = camType
    end

    local function setMouseBehavior(behavior)
        Services.UserInputService.MouseBehavior = behavior
    end

    local function setTargetHitbox(tRoot, size, transparency)
        tRoot.Size = size
        tRoot.Transparency = transparency
    end

    local function zeroRootVelocity(rootPart)
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
    end

    local function isEliminatedTextLabel(label)
        if not label.Visible then
            return false
        end
        local text = label.Text
        if #text < 10 or string.find(string.lower(text), "eliminated", 1, true) == nil then
            return false
        end
        local billboard = label:FindFirstAncestorOfClass("BillboardGui")
        if billboard and not billboard.Enabled then
            return false
        end
        if not billboard then
            local surfaceGui = label:FindFirstAncestorOfClass("SurfaceGui")
            if surfaceGui and not surfaceGui.Enabled then
                return false
            end
        end
        return true
    end

    local function isFiniteVec3(v)
        return v.X == v.X and v.Y == v.Y and v.Z == v.Z
            and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
    end

    local function hasActiveEliminatedIndicator(entry, candidateChar)
        if not entry or entry.character ~= candidateChar then
            return false
        end
        for desc, kind in pairs(entry.indicators) do
            if not desc or not desc.Parent or not desc:IsDescendantOf(candidateChar) then
                entry.indicators[desc] = nil
            elseif kind == "Highlight" then
                if desc.Enabled
                    and desc.FillColor.R > 0.5
                    and desc.FillColor.G < 0.5
                    and desc.FillColor.B < 0.5
                then
                    return true
                end
            elseif kind == "TextLabel" then
                if isEliminatedTextLabel(desc) then
                    return true
                end
            end
        end
        return false
    end

    local function applyAimFrame(rootPart, standPos, aimPos)
        if not isFiniteVec3(standPos) or not isFiniteVec3(aimPos) then
            return
        end
        local dir = aimPos - standPos
        local dirMag = dir.Magnitude
        if dirMag <= 1e-3 or dirMag ~= dirMag then
            return
        end

        Services.UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

        local upVec = Vector3.yAxis
        if math.abs(dir.Unit:Dot(Vector3.yAxis)) > 0.999 then
            upVec = Vector3.zAxis
        end

        local lookCFrame = CFrame.lookAt(standPos, aimPos, upVec)
        rootPart.CFrame = lookCFrame
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero

        local liveCam = Helpers.GetCamera()
        if liveCam then
            local camPos = (lookCFrame * CAM_LOCAL_OFFSET).Position
            if isFiniteVec3(camPos) then
                local camDir = aimPos - camPos
                if camDir.Magnitude > 0.05 then
                    local camUp = Vector3.yAxis
                    if math.abs(camDir.Unit:Dot(Vector3.yAxis)) > 0.999 then
                        camUp = Vector3.zAxis
                    end
                    liveCam.CFrame = CFrame.lookAt(camPos, aimPos, camUp)
                end
            end
        end
    end

    local function disconnectPlayerCharConns(plr)
        local tracker = PlayerTrackerConns[plr]
        if tracker then
            disconnectConnSafe(tracker.descAdd)
            disconnectConnSafe(tracker.descRem)
            tracker.descAdd = nil
            tracker.descRem = nil
        end
        RuntimeCache.PlayerIndicators[plr] = nil
    end

    local function bindPlayerCharacter(plr, char)
        disconnectPlayerCharConns(plr)
        if not Helpers.IsSessionValid() or not char or typeof(char) ~= "Instance" then
            return
        end

        local tracker = PlayerTrackerConns[plr]
        if not tracker then
            return
        end

        local entry = {
            character = char,
            indicators = {},
        }
        RuntimeCache.PlayerIndicators[plr] = entry

        for _, desc in ipairs(char:GetDescendants()) do
            local kind = getIndicatorKind(desc)
            if kind then
                entry.indicators[desc] = kind
            end
        end

        tracker.descAdd = char.DescendantAdded:Connect(function(desc)
            if not Helpers.IsSessionValid() then
                return
            end
            local kind = getIndicatorKind(desc)
            if kind then
                entry.indicators[desc] = kind
            end
        end)

        tracker.descRem = char.DescendantRemoving:Connect(function(desc)
            if entry.indicators[desc] then
                entry.indicators[desc] = nil
            end
        end)
    end

    local function untrackPlayer(plr)
        disconnectPlayerCharConns(plr)
        local tracker = PlayerTrackerConns[plr]
        if tracker then
            disconnectConnSafe(tracker.charAdd)
            disconnectConnSafe(tracker.charRem)
            PlayerTrackerConns[plr] = nil
        end
        RuntimeCache.PlayerIndicators[plr] = nil
        TempIgnoreTargets[plr] = nil
    end

    local function trackPlayer(plr)
        if not Helpers.IsSessionValid() or not plr or plr == Services.LocalPlayer then
            return
        end
        untrackPlayer(plr)

        local tracker = {}
        PlayerTrackerConns[plr] = tracker

        if plr.Character then
            bindPlayerCharacter(plr, plr.Character)
        end

        tracker.charAdd = plr.CharacterAdded:Connect(function(newChar)
            TempIgnoreTargets[plr] = nil
            if Helpers.IsSessionValid() then
                bindPlayerCharacter(plr, newChar)
            end
        end)

        tracker.charRem = plr.CharacterRemoving:Connect(function(oldChar)
            local entry = RuntimeCache.PlayerIndicators[plr]
            if not entry or entry.character == oldChar then
                disconnectPlayerCharConns(plr)
            end
        end)
    end

    Core.CleanupPlayerIndicatorCache = function()
        for plr in pairs(PlayerTrackerConns) do
            untrackPlayer(plr)
        end
        table.clear(PlayerTrackerConns)
        table.clear(RuntimeCache.PlayerIndicators)
        table.clear(TempIgnoreTargets)
        LastWeaponStatusTime = 0
    end

    Core.InitPlayerIndicatorCache = function()
        Core.CleanupPlayerIndicatorCache()

        for _, plr in ipairs(Services.Players:GetPlayers()) do
            trackPlayer(plr)
        end

        Helpers.AddConnection("Core", Services.Players.PlayerAdded:Connect(function(plr)
            if Helpers.IsSessionValid() then
                trackPlayer(plr)
            end
        end))

        Helpers.AddConnection("Core", Services.Players.PlayerRemoving:Connect(function(plr)
            untrackPlayer(plr)
        end))
    end

    Core.EquipWeapon = function()
        local character, _, humanoid = Helpers.GetCharacterParts()
        if character then
            for _, tool in ipairs(character:GetChildren()) do
                if checkWeaponTool(tool) then
                    return tool
                end
            end
        end

        local backpack = Services.LocalPlayer:FindFirstChildOfClass("Backpack")
        if backpack and humanoid then
            for _, tool in ipairs(backpack:GetChildren()) do
                if checkWeaponTool(tool) then
                    pcall(equipToolSafe, humanoid, tool)
                    return tool
                end
            end
        end

        return nil
    end

    Core.IsHKillBlacklistedTool = function(toolName)
        if type(toolName) ~= "string" or toolName == "" then
            return false
        end
        local normList = Helpers.GetNormalizedList(Config.HKillToolBlacklist)
        if not normList then
            return false
        end
        local normName = Helpers.NormalizeText(toolName)
        if normName == "" then
            return false
        end
        local padded = " " .. string.gsub(normName, "[%p%c]", " ") .. " "
        for _, normBlack in ipairs(normList) do
            if Helpers.MatchesNormalizedWord(normName, padded, normBlack) then
                return true
            end
        end
        return false
    end

    Core.EquipHKillTool = function()
        if not Helpers.IsSessionValid() then
            return nil
        end

        local character, _, humanoid = Helpers.GetCharacterParts()
        if not character or not humanoid then
            return nil
        end

        -- Öncelik 1: Character içinde halihazırda elde tutulan ve blacklist'te olmayan Tool
        local charChildren = character:GetChildren()
        local firstCharTool = nil
        for _, child in ipairs(charChildren) do
            if child:IsA("Tool") and not Core.IsHKillBlacklistedTool(child.Name) then
                if isHKillKeywordTool(child) then
                    return child
                end
                if not firstCharTool then
                    firstCharTool = child
                end
            end
        end
        if firstCharTool then
            return firstCharTool
        end

        local backpack = Services.LocalPlayer:FindFirstChildOfClass("Backpack")
        if not backpack then
            return nil
        end

        local backpackChildren = backpack:GetChildren()
        local selectedTool = nil

        -- Öncelik 2: Backpack içinde HKillToolKeywords veya WeaponNames ile eşleşen (blacklist dışı) Tool
        for _, child in ipairs(backpackChildren) do
            if isHKillKeywordTool(child) then
                selectedTool = child
                break
            end
        end

        -- Öncelik 3 (fallback): Backpack içinde blacklist dışı ve doğrudan Handle/BasePart/RemoteEvent içeren Tool
        if not selectedTool then
            for _, child in ipairs(backpackChildren) do
                if isHKillFallbackTool(child) then
                    selectedTool = child
                    break
                end
            end
        end

        if not selectedTool then
            return nil
        end

        local maxWait = (Constants.KillLoopSettings and Constants.KillLoopSettings.EquipMaxWait) or 0.45
        local pollStep = (Constants.Timing and Constants.Timing.PollFast) or 0.025
        local requiredTask = Helpers.GetTaskFlag("KillLoop") and "KillLoop" or nil

        pcall(equipToolSafe, humanoid, selectedTool)

        if selectedTool.Parent ~= character then
            local _, waitReason = Helpers.WaitUntil(function(liveChar)
                if not selectedTool or not selectedTool.Parent then
                    return true
                end
                return selectedTool.Parent == liveChar
            end, maxWait, pollStep, requiredTask)

            if waitReason == "aborted" then
                return nil
            end
        end

        if not Helpers.IsSessionValid() then
            return nil
        end
        if requiredTask ~= nil and not Helpers.GetTaskFlag(requiredTask) then
            return nil
        end

        local liveChar, _, liveHum = Helpers.GetCharacterParts()
        if not liveChar or not liveHum then
            return nil
        end

        if selectedTool.Parent == liveChar and not Core.IsHKillBlacklistedTool(selectedTool.Name) then
            return selectedTool
        end

        return nil
    end

    Core.CleanupExecute = function()
        Helpers.SetTransientConnection("AimRenderStepped", nil)

        local ctx = State.ActiveExecuteContext
        State.ActiveExecuteContext = nil

        if ctx then
            if ctx.humanoid and ctx.humanoid.Parent then
                local nextAutoRotate = true
                if ctx.origAutoRotate ~= nil then
                    nextAutoRotate = ctx.origAutoRotate
                end
                pcall(setAutoRotate, ctx.humanoid, nextAutoRotate)
            end

            local cam = Helpers.GetCamera()
            if cam and ctx.origCamType ~= nil then
                pcall(setCameraType, cam, ctx.origCamType)
            end

            if ctx.origMouseBehavior ~= nil then
                pcall(setMouseBehavior, ctx.origMouseBehavior)
            end

            if ctx.tRoot and ctx.tRoot.Parent then
                pcall(setTargetHitbox, ctx.tRoot, ctx.origSize, ctx.origTrans)
            end

            if ctx.weapon and ctx.weapon.Parent then
                pcall(ctx.weapon.Deactivate, ctx.weapon)
            end

            if ctx.rootPart and ctx.rootPart.Parent then
                pcall(zeroRootVelocity, ctx.rootPart)
            end
        end

        if State.ActiveKillLoopContext == nil then
            State.IsMoving = false
            if State.ActiveTween == nil and type(Core.RestoreNoclip) == "function" then
                pcall(Core.RestoreNoclip)
            end
        end
    end

    Core.CheckAndExecuteTargets = function()
        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("Execute") then
            return false
        end

        local myInitChar, myInitRoot, myInitHum = Helpers.GetCharacterParts()
        if not myInitChar or not myInitRoot or not myInitHum then
            return false
        end

        local myInitPos = myInitRoot.Position
        local myTeam = Services.LocalPlayer.Team
        local now = os.clock()

        local targetPlr = nil
        local targetChar = nil
        local bestDist = math.huge

        for _, plr in ipairs(Services.Players:GetPlayers()) do
            local candidateChar = (plr ~= Services.LocalPlayer and plr.Parent == Services.Players) and plr.Character or nil
            local sameTeam = plr.Team ~= nil and myTeam ~= nil and plr.Team == myTeam

            local isIgnored = false
            local ignoreUntil = TempIgnoreTargets[plr]
            if ignoreUntil ~= nil then
                if now < ignoreUntil then
                    isIgnored = true
                else
                    TempIgnoreTargets[plr] = nil
                end
            end

            if candidateChar and candidateChar.Parent and not sameTeam and not isIgnored then
                local candidateHum = candidateChar:FindFirstChildOfClass("Humanoid")
                local candidateRoot = candidateChar:FindFirstChild("HumanoidRootPart")
                    or candidateChar:FindFirstChild("Head")

                if candidateHum
                    and candidateHum.Health > 0
                    and candidateRoot
                    and candidateRoot:IsA("BasePart")
                then
                    local candPos = candidateRoot.Position
                    local dist = (myInitPos - candPos).Magnitude
                    if dist < bestDist and Helpers.IsSafePos(candPos, myInitPos) then
                        local entry = RuntimeCache.PlayerIndicators[plr]
                        if entry == nil or entry.character ~= candidateChar then
                            if not PlayerTrackerConns[plr] then
                                trackPlayer(plr)
                            else
                                bindPlayerCharacter(plr, candidateChar)
                            end
                            entry = RuntimeCache.PlayerIndicators[plr]
                        end

                        if hasActiveEliminatedIndicator(entry, candidateChar) then
                            bestDist = dist
                            targetPlr = plr
                            targetChar = candidateChar
                        end
                    end
                end
            end
        end

        if not targetChar or not targetPlr then
            return false
        end

        local weapon = Core.EquipWeapon()
        if not weapon then
            local statusNow = os.clock()
            if (statusNow - LastWeaponStatusTime) >= 0.5 then
                LastWeaponStatusTime = statusNow
                Helpers.SetStatus("Gun is being searched...")
            end
            return false
        end

        local initTargetHum = targetChar:FindFirstChildOfClass("Humanoid")
        local function isTargetStillValidForEquip()
            if targetPlr.Parent ~= Services.Players
                or targetPlr.Character ~= targetChar
                or not targetChar.Parent
                or not initTargetHum
                or not initTargetHum.Parent
                or initTargetHum.Health <= 0
            then
                return false
            end
            return hasActiveEliminatedIndicator(RuntimeCache.PlayerIndicators[targetPlr], targetChar)
        end

        if weapon.Parent ~= myInitChar then
            local equipped, waitReason = Helpers.WaitUntil(function(liveChar)
                if not isTargetStillValidForEquip() then
                    return true
                end
                return weapon.Parent == liveChar
            end, Constants.Timing.ExecuteEquipMaxWait, Constants.Timing.PollFast, "Execute")

            if waitReason == "aborted" or not isTargetStillValidForEquip() then
                return false
            end

            if not equipped or weapon.Parent ~= Services.LocalPlayer.Character then
                local retryChar, _, retryHum = Helpers.GetCharacterParts()
                if retryChar and retryHum and weapon.Parent ~= retryChar and weapon.Parent ~= nil then
                    pcall(equipToolSafe, retryHum, weapon)
                    Helpers.WaitUntil(function(liveChar)
                        return not isTargetStillValidForEquip() or weapon.Parent == liveChar
                    end, 0.15, Constants.Timing.PollFast, "Execute")
                end
            end
        end

        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("Execute") then
            return false
        end
        if targetPlr.Parent ~= Services.Players or targetPlr.Character ~= targetChar or not targetChar.Parent then
            return false
        end
        local currentTeam = Services.LocalPlayer.Team
        if targetPlr.Team ~= nil and currentTeam ~= nil and targetPlr.Team == currentTeam then
            return false
        end

        local targetHum = targetChar:FindFirstChildOfClass("Humanoid")
        if not targetHum or targetHum.Health <= 0 then
            return false
        end

        local tRoot = targetChar:FindFirstChild("HumanoidRootPart") or targetChar:FindFirstChild("Head")
        if not tRoot or not tRoot:IsA("BasePart") then
            return false
        end

        local myChar, rootPart, humanoid = Helpers.GetCharacterParts()
        if not myChar or not rootPart or not humanoid then
            return false
        end
        if not Helpers.IsSafePos(tRoot.Position, rootPart.Position) then
            return false
        end
        if weapon.Parent ~= myChar then
            return false
        end

        if not hasActiveEliminatedIndicator(RuntimeCache.PlayerIndicators[targetPlr], targetChar) then
            return false
        end

        if (State.ActiveTween ~= nil or State.ActiveMoveRoot ~= nil) and type(Core.CancelMovement) == "function" then
            pcall(Core.CancelMovement)
        end

        if type(Core.EnsureUnsit) == "function"
            and not Core.EnsureUnsit(humanoid, myChar, rootPart, "Execute")
        then
            return false
        end
        if weapon.Parent ~= myChar
            or targetPlr.Parent ~= Services.Players
            or not targetChar.Parent
            or not tRoot.Parent
            or not targetHum.Parent
            or targetHum.Health <= 0
            or not Helpers.IsSafePos(tRoot.Position, rootPart.Position)
            or not hasActiveEliminatedIndicator(RuntimeCache.PlayerIndicators[targetPlr], targetChar)
        then
            return false
        end

        if State.ActiveExecuteContext ~= nil then
            Core.CleanupExecute()
        end
        if State.ActiveKillLoopContext ~= nil and type(Core.CleanupKillLoopCombat) == "function" then
            pcall(Core.CleanupKillLoopCombat)
        end

        Helpers.SetStatus("Being Killed. " .. targetChar.Name)
        local execStartTime = os.clock()

        local cam = Helpers.GetCamera()
        local origAutoRotate = humanoid.AutoRotate
        local origSize = tRoot.Size
        local origTrans = tRoot.Transparency
        local origCamType = cam and cam.CameraType or Enum.CameraType.Custom
        local origMouseBehavior = Services.UserInputService.MouseBehavior

        local execCtx = {
            humanoid = humanoid,
            rootPart = rootPart,
            origAutoRotate = origAutoRotate,
            origCamType = origCamType,
            origMouseBehavior = origMouseBehavior,
            tRoot = tRoot,
            origSize = origSize,
            origTrans = origTrans,
            weapon = weapon,
        }
        State.ActiveExecuteContext = execCtx
        State.IsMoving = true

        pcall(setAutoRotate, humanoid, false)
        pcall(setTargetHitbox, tRoot, Vector3.new(5, 5, 5), 1)
        local liveInitCam = Helpers.GetCamera()
        if liveInitCam then
            pcall(setCameraType, liveInitCam, Enum.CameraType.Scriptable)
        end
        pcall(setMouseBehavior, Enum.MouseBehavior.LockCenter)

        Helpers.SetTransientConnection("AimRenderStepped", Services.RunService.RenderStepped:Connect(function()
            if State.ActiveExecuteContext ~= execCtx then
                return
            end
            if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("Execute") then
                return
            end
            if Services.LocalPlayer.Character ~= myChar
                or not myChar.Parent
                or not rootPart.Parent
                or not humanoid.Parent
                or humanoid.Health <= 0
                or weapon.Parent ~= myChar
            then
                return
            end
            if targetPlr.Parent ~= Services.Players
                or targetPlr.Character ~= targetChar
                or not targetChar.Parent
                or not tRoot.Parent
                or not targetHum.Parent
                or targetHum.Health <= 0
            then
                return
            end
            local frameTeam = Services.LocalPlayer.Team
            if targetPlr.Team ~= nil and frameTeam ~= nil and targetPlr.Team == frameTeam then
                return
            end

            local velocity = tRoot.AssemblyLinearVelocity
            local vx, vy, vz = velocity.X, velocity.Y, velocity.Z
            if vx ~= vx or vy ~= vy or vz ~= vz
                or math.abs(vx) == math.huge
                or math.abs(vy) == math.huge
                or math.abs(vz) == math.huge
            then
                velocity = Vector3.zero
            else
                local speed = velocity.Magnitude
                if speed > MAX_TARGET_VELOCITY then
                    velocity = velocity.Unit * MAX_TARGET_VELOCITY
                end
            end

            local aimPos = tRoot.Position + (velocity * 0.08)
            local forwardDir = tRoot.CFrame.LookVector
            local flatDir = Vector3.new(forwardDir.X, 0, forwardDir.Z)
            local standOffset = flatDir.Magnitude > 0.05 and (flatDir.Unit * 8) or FALLBACK_STAND_OFFSET
            local standPos = aimPos + standOffset
            standPos = Vector3.new(standPos.X, aimPos.Y, standPos.Z)
            if not ((standPos - aimPos).Magnitude > 0.1) then
                standPos = aimPos + FALLBACK_STAND_OFFSET
            end

            if not Helpers.IsSafePos(aimPos, rootPart.Position)
                or not Helpers.IsSafePos(standPos, rootPart.Position)
            then
                return
            end

            pcall(applyAimFrame, rootPart, standPos, aimPos)
        end))

        Services.RunService.RenderStepped:Wait()

        local timedOut = false
        local execTimeout = Constants.Timing.ExecuteTimeout
        local execStep = Constants.Timing.ExecuteLoopStep

        while Helpers.IsSessionValid()
            and Helpers.GetTaskFlag("Execute")
            and State.ActiveExecuteContext == execCtx
            and targetPlr.Parent == Services.Players
            and targetPlr.Character == targetChar
            and targetChar.Parent
            and tRoot.Parent ~= nil
            and targetHum.Parent
            and targetHum.Health > 0
            and Services.LocalPlayer.Character == myChar
            and myChar.Parent
            and rootPart.Parent
            and humanoid.Parent
            and humanoid.Health > 0
            and weapon.Parent == myChar
        do
            local loopTeam = Services.LocalPlayer.Team
            if targetPlr.Team ~= nil and loopTeam ~= nil and targetPlr.Team == loopTeam then
                break
            end
            if not hasActiveEliminatedIndicator(RuntimeCache.PlayerIndicators[targetPlr], targetChar) then
                break
            end
            if not Helpers.IsSafePos(tRoot.Position, rootPart.Position) then
                break
            end
            if (os.clock() - execStartTime) > execTimeout then
                timedOut = true
                break
            end
            State.IsMoving = true
            pcall(weapon.Activate, weapon)
            task.wait(execStep)
        end

        local targetAlive = targetPlr.Parent == Services.Players
            and targetChar.Parent ~= nil
            and targetHum.Parent ~= nil
            and targetHum.Health > 0
        local executed = false
        if timedOut and targetAlive then
            TempIgnoreTargets[targetPlr] = os.clock() + Constants.Timing.ExecuteIgnoreDuration
            executed = false
        elseif not targetAlive then
            executed = true
        end

        if State.ActiveExecuteContext == execCtx then
            Core.CleanupExecute()
        end
        return executed
    end
end

-- ============================================================================
-- [MODULE: 02d_task_clean.lua]
-- ============================================================================
-- ============================================================================
-- 02d_task_clean.lua: Görev 2 - Akıllı Bölgesel Beden Temizliği (AI v2)
-- ============================================================================
do
    local CleanAI = {
        TempIgnore = setmetatable({}, { __mode = "k" }),
        FailCounts = setmetatable({}, { __mode = "k" }),
        LastChar = nil,
        LastPrompt = nil,
        LastStatusTime = 0,
        LastCleanupTime = 0,
    }

    local function setCleanStatus(msg, force)
        local now = os.clock()
        if force or (now - CleanAI.LastStatusTime >= Constants.CleanSettings.StatusThrottle) then
            CleanAI.LastStatusTime = now
            Helpers.SetStatus(msg)
        end
    end

    local function pruneIgnoreTables()
        local now = os.clock()
        if (now - CleanAI.LastCleanupTime) < Constants.CleanSettings.CleanupInterval then
            return
        end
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
        if not prompt then
            return
        end
        local count = (CleanAI.FailCounts[prompt] or 0) + 1
        CleanAI.FailCounts[prompt] = count
        if count >= Constants.CleanSettings.MaxPromptFails then
            CleanAI.TempIgnore[prompt] = os.clock() + Constants.CleanSettings.IgnoreDuration
            CleanAI.FailCounts[prompt] = nil
            CleanAI.LastPrompt = nil
        end
    end

    local function isPromptIgnored(prompt)
        if not prompt then
            return true
        end
        local untilTime = CleanAI.TempIgnore[prompt]
        if untilTime then
            if os.clock() < untilTime then
                return true
            end
            CleanAI.TempIgnore[prompt] = nil
        end
        return false
    end

    local function cleanPromptFilter(desc, _pos, dist)
        if isPromptIgnored(desc) then
            return false
        end
        local maxDist = Config.MaxCleanDistance or Constants.CleanSettings.DefaultMaxDist
        return dist <= maxDist
    end

    local function getAliveCleanRoot()
        local char, root = Helpers.GetAliveRoot("Clean")
        if not char or not root then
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

    local function isTargetEligible(targetPos, myPos)
        if not targetPos or not myPos then
            return false
        end
        local maxDist = Config.MaxCleanDistance or Constants.CleanSettings.DefaultMaxDist
        if (myPos - targetPos).Magnitude > maxDist then
            return false
        end
        return Helpers.IsSafePos(targetPos, myPos)
    end

    local function smartCleanInteract(prompt)
        local holdDuration = 0
        if typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt") then
            holdDuration = prompt.HoldDuration or 0
        end
        local waitLimit = math.max(0.25, holdDuration + 0.22)

        for attempt = 1, Constants.CleanSettings.MaxRetries do
            local char, root = getAliveCleanRoot()
            if not char or not root then
                return false
            end
            if not Helpers.IsPromptValid(prompt, char) then
                return true
            end

            local targetPos = Helpers.GetPromptPos(prompt)
            if not isTargetEligible(targetPos, root.Position) then
                markPromptFailed(prompt)
                return false
            end

            setCleanStatus("Fast Body Cleaning...", attempt == 1)

            local dist = (root.Position - targetPos).Magnitude
            local mustMove = (CleanAI.LastPrompt ~= prompt) or (dist > Constants.CleanSettings.SamePromptSkipDist)
            local arrived = true
            if mustMove then
                arrived = Core.MoveToPosition(targetPos, Constants.CleanSettings.SpeedMultiplier, "Clean")
            end

            if arrived then
                CleanAI.LastPrompt = prompt
                local freshChar, freshRoot = getAliveCleanRoot()
                if not freshChar or not freshRoot then
                    return false
                end

                if not Helpers.IsPromptValid(prompt, freshChar) then
                    CleanAI.FailCounts[prompt] = nil
                    return true
                end

                local freshPos = Helpers.GetPromptPos(prompt)
                if not freshPos or not isTargetEligible(freshPos, freshRoot.Position) then
                    markPromptFailed(prompt)
                    return false
                end

                if (freshRoot.Position - freshPos).Magnitude > Constants.CleanSettings.RagdollDriftLimit then
                    if not Core.MoveToPosition(freshPos, Constants.CleanSettings.SpeedMultiplier, "Clean") then
                        if getAliveCleanRoot() then
                            markPromptFailed(prompt)
                        end
                        return false
                    end
                    freshChar, freshRoot = getAliveCleanRoot()
                    if not freshChar or not freshRoot then
                        return false
                    end
                    if not Helpers.IsPromptValid(prompt, freshChar) then
                        CleanAI.FailCounts[prompt] = nil
                        CleanAI.LastPrompt = nil
                        return true
                    end
                    freshPos = Helpers.GetPromptPos(prompt)
                    if not freshPos or not isTargetEligible(freshPos, freshRoot.Position) then
                        markPromptFailed(prompt)
                        return false
                    end
                end

                local fired = Core.FirePrompt(prompt, freshRoot, freshPos, true)
                if not fired then
                    if not getAliveCleanRoot() then
                        return false
                    end
                else
                    local cleared, waitReason = Helpers.WaitUntil(function(aliveChar)
                        return not Helpers.IsPromptValid(prompt, aliveChar)
                    end, waitLimit, Constants.Timing.PollFast, "Clean")

                    if waitReason == "aborted" then
                        return false
                    end
                    if cleared then
                        CleanAI.FailCounts[prompt] = nil
                        CleanAI.LastPrompt = nil
                        return true
                    end
                end
            end

            if not getAliveCleanRoot() then
                return false
            end
            if attempt < Constants.CleanSettings.MaxRetries then
                task.wait(Constants.Timing.RetryBackoffFast)
                if not getAliveCleanRoot() then
                    return false
                end
            end
        end

        if not getAliveCleanRoot() then
            return false
        end
        markPromptFailed(prompt)
        return false
    end

    Core.ResetCleanState = function()
        CleanAI.LastChar = nil
        CleanAI.LastPrompt = nil
        CleanAI.LastStatusTime = 0
        CleanAI.LastCleanupTime = 0
        table.clear(CleanAI.TempIgnore)
        table.clear(CleanAI.FailCounts)
    end

    Core.CheckAndCleanBodies = function()
        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("Clean") then
            return false
        end

        pruneIgnoreTables()

        local char, myRoot = getAliveCleanRoot()
        if not char or not myRoot then
            return false
        end

        local bodyPrompt = Core.GetPrompt(Config.BodyKeywords, Config.BodyBlacklist, false, cleanPromptFilter)
        if not Helpers.IsPromptValid(bodyPrompt, char) then
            return false
        end

        if isPromptIgnored(bodyPrompt) then
            return false
        end

        local targetPos = Helpers.GetPromptPos(bodyPrompt)
        if not isTargetEligible(targetPos, myRoot.Position) then
            return false
        end

        return smartCleanInteract(bodyPrompt)
    end
end

-- ============================================================================
-- [MODULE: 02e_task_coffin.lua]
-- ============================================================================
-- ============================================================================
-- 02e_task_coffin.lua: Görev 3 - Akıllı Tabut Taşıma ve Yakma (AI v3)
-- ============================================================================
do
    local CoffinAI = {
        LearnedCarry = nil,
        CachedOvenPos = nil,
        LastOvenScanTime = 0,
        LastChar = nil,
        LastPrompt = nil,
        LastStateChange = 0,
        LastStatusTime = 0,
        CooldownUntil = 0,
        ConsecutiveFails = 0,
        BurnRetryCount = 0,
    }

    local function setCoffinState(newState)
        if State.CoffinData.State ~= newState then
            State.CoffinData.State = newState
            CoffinAI.LastStateChange = os.clock()
            CoffinAI.LastPrompt = nil
            if newState == "PICKUP" then
                CoffinAI.BurnRetryCount = 0
            end
        end
    end

    local function setCoffinStatus(msg, force)
        local now = os.clock()
        if force or (now - CoffinAI.LastStatusTime >= Constants.CoffinSettings.StatusThrottle) then
            CoffinAI.LastStatusTime = now
            Helpers.SetStatus(msg)
        end
    end

    local function getAliveCoffinRoot()
        local char, root = Helpers.GetAliveRoot("Burn")
        if not char or not root then
            setCoffinState("PICKUP")
            CoffinAI.CachedOvenPos = nil
            return nil, nil
        end

        if CoffinAI.LastChar ~= char then
            CoffinAI.LastChar = char
            setCoffinState("PICKUP")
            CoffinAI.CachedOvenPos = nil
            CoffinAI.BurnRetryCount = 0
            CoffinAI.ConsecutiveFails = 0
            CoffinAI.LastPrompt = nil
        end

        if not State.CoffinData.State then
            setCoffinState("PICKUP")
        end

        return char, root
    end

    local function takeCarrySnapshot(char)
        local snap = { tools = {}, models = {} }
        local lp = Services.LocalPlayer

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

    local function matchesKeywordList(norm, padded, list)
        local normList = Helpers.GetNormalizedList(list)
        if not normList then
            return false
        end
        for _, normKw in ipairs(normList) do
            if Helpers.MatchesNormalizedWord(norm, padded, normKw) then
                return true
            end
        end
        return false
    end

    local function isAllowedCarryCandidate(name)
        local norm = Helpers.NormalizeText(name)
        if norm == "" then
            return false
        end
        local padded = " " .. string.gsub(norm, "[%p%c]", " ") .. " "

        if matchesKeywordList(norm, padded, Config.WeaponNames)
            or matchesKeywordList(norm, padded, Config.CoffinBlacklist)
            or matchesKeywordList(norm, padded, Config.KitchenBeefKeywords)
            or matchesKeywordList(norm, padded, Config.KitchenPotatoKeywords)
            or matchesKeywordList(norm, padded, Config.KitchenReadyKeywords)
            or matchesKeywordList(norm, padded, Constants.KitchenGenericContainers)
        then
            return false
        end

        return true
    end

    local function hasChildOfClassByName(container, name, className)
        if not container or typeof(container) ~= "Instance" then
            return false
        end
        local direct = container:FindFirstChild(name)
        if not direct then
            return false
        end
        if direct:IsA(className) then
            return true
        end
        for _, child in ipairs(container:GetChildren()) do
            if child.Name == name and child:IsA(className) then
                return true
            end
        end
        return false
    end

    local function detectCarryGain(beforeSnap, afterSnap)
        for name, count in pairs(afterSnap.tools) do
            if count > (beforeSnap.tools[name] or 0) and isAllowedCarryCandidate(name) then
                CoffinAI.LearnedCarry = CoffinAI.LearnedCarry or { kind = "tool", key = name }
                return true
            end
        end
        for name, count in pairs(afterSnap.models) do
            if count > (beforeSnap.models[name] or 0) and isAllowedCarryCandidate(name) then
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
            if (afterSnap.tools[name] or 0) < count and isAllowedCarryCandidate(name) then
                return true
            end
        end
        for name, count in pairs(beforeSnap.models) do
            if (afterSnap.models[name] or 0) < count and isAllowedCarryCandidate(name) then
                return true
            end
        end
        return false
    end

    local function isCarryingLearned(char)
        local learned = CoffinAI.LearnedCarry
        if not learned then
            return nil
        end

        if learned.kind == "tool" then
            local lp = Services.LocalPlayer
            if lp then
                local bp = lp:FindFirstChildOfClass("Backpack")
                if hasChildOfClassByName(bp, learned.key, "Tool") then
                    return true
                end
            end
            return hasChildOfClassByName(char, learned.key, "Tool")
        elseif learned.kind == "model" then
            return hasChildOfClassByName(char, learned.key, "Model")
        end
        return nil
    end

    local function smartCoffinInteract(prompt, statusMsg, mode)
        local holdDuration = 0
        if typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt") then
            holdDuration = prompt.HoldDuration or 0
        end

        local baseWait = (mode == "BURN") and 0.95 or 0.60
        local waitLimit = math.max(baseWait, holdDuration + 0.30)

        for attempt = 1, Constants.CoffinSettings.MaxRetries do
            local char, root = getAliveCoffinRoot()
            if not char or not root or not Core.IsInCoffinRoom(root) then
                return false
            end
            if not Helpers.IsPromptValid(prompt, char) then
                return false
            end

            local targetPos = Helpers.GetPromptPos(prompt)
            if not targetPos then
                return false
            end

            setCoffinStatus(statusMsg, attempt == 1)

            local dist = (root.Position - targetPos).Magnitude
            local mustMove = (CoffinAI.LastPrompt ~= prompt) or (dist > Constants.CoffinSettings.SamePromptSkipDist)
            local arrived = true
            if mustMove then
                arrived = Core.MoveToPosition(targetPos, Constants.CoffinSettings.SpeedMultiplier, "Burn")
            end

            if arrived then
                CoffinAI.LastPrompt = prompt
                local freshChar, freshRoot = getAliveCoffinRoot()
                local freshPos = Helpers.GetPromptPos(prompt)
                if not freshChar or not freshRoot or not freshPos then
                    return false
                end
                if not Core.IsInCoffinRoom(freshRoot) or not Helpers.IsPromptValid(prompt, freshChar) then
                    return false
                end

                local beforeSnap = takeCarrySnapshot(freshChar)
                local hadOvenBefore = (mode == "PICKUP") and Helpers.IsPromptValid(Core.GetOvenPrompt(), freshChar) or false

                local fired = Core.FirePrompt(prompt, freshRoot, freshPos, false)
                if not fired then
                    if not getAliveCoffinRoot() then
                        return false
                    end
                else
                    local waitStart = os.clock()
                    local deadline = waitStart + waitLimit
                    local step = Constants.Timing.PollFast
                    local ovenPollTick = 0
                    local confirmed = false

                    while true do
                        local aliveChar, aliveRoot = getAliveCoffinRoot()
                        if not aliveChar or not aliveRoot then
                            return false
                        end

                        if not Helpers.IsPromptValid(prompt, aliveChar) then
                            confirmed = true
                            break
                        end

                        local afterSnap = takeCarrySnapshot(aliveChar)
                        if (mode == "PICKUP" and detectCarryGain(beforeSnap, afterSnap))
                            or (mode == "BURN" and detectCarryLoss(beforeSnap, afterSnap))
                        then
                            confirmed = true
                            break
                        end

                        local nowClock = os.clock()
                        if mode == "PICKUP" and not hadOvenBefore and (nowClock - waitStart) >= 0.08 then
                            if (ovenPollTick % 2) == 0 then
                                local liveOven = Core.GetOvenPrompt()
                                if Helpers.IsPromptValid(liveOven, aliveChar) and liveOven ~= prompt then
                                    confirmed = true
                                    break
                                end
                            end
                            ovenPollTick = ovenPollTick + 1
                        end

                        local remaining = deadline - nowClock
                        if remaining <= 0 then
                            break
                        end
                        task.wait(math.min(step, remaining))
                    end

                    if confirmed then
                        CoffinAI.ConsecutiveFails = 0
                        return true
                    end

                    local postChar = getAliveCoffinRoot()
                    if not postChar then
                        return false
                    end

                    local carryingNow = isCarryingLearned(postChar)
                    if carryingNow ~= nil then
                        if (mode == "PICKUP" and carryingNow == true) or (mode == "BURN" and carryingNow == false) then
                            CoffinAI.ConsecutiveFails = 0
                            return true
                        end
                    elseif not Helpers.IsPromptValid(prompt, postChar)
                        or (attempt == Constants.CoffinSettings.MaxRetries and mode == "BURN")
                    then
                        CoffinAI.ConsecutiveFails = 0
                        return true
                    end
                end
            end

            if not getAliveCoffinRoot() then
                return false
            end
            if attempt < Constants.CoffinSettings.MaxRetries then
                task.wait(Constants.Timing.RetryBackoffStandard)
                if not getAliveCoffinRoot() then
                    return false
                end
            end
        end

        if not getAliveCoffinRoot() then
            return false
        end
        CoffinAI.ConsecutiveFails = CoffinAI.ConsecutiveFails + 1
        if CoffinAI.ConsecutiveFails >= 3 then
            CoffinAI.CooldownUntil = os.clock() + 1.2
            CoffinAI.ConsecutiveFails = 0
        end
        return false
    end

    local function resolveOvenPosition(char, myRoot)
        local ovenP = Core.GetOvenPrompt()
        if Helpers.IsPromptValid(ovenP, char) then
            local pos = Helpers.GetPromptPos(ovenP)
            if pos and Helpers.IsSafePos(pos, myRoot.Position) then
                CoffinAI.CachedOvenPos = pos
                return pos
            end
        end

        if CoffinAI.CachedOvenPos then
            if Helpers.IsSafePos(CoffinAI.CachedOvenPos, myRoot.Position)
                and (myRoot.Position - CoffinAI.CachedOvenPos).Magnitude <= Constants.CoffinSettings.OvenCacheMaxDist
            then
                return CoffinAI.CachedOvenPos
            end
            CoffinAI.CachedOvenPos = nil
        end

        local now = os.clock()
        if (now - CoffinAI.LastOvenScanTime) < Constants.CoffinSettings.OvenScanCooldown then
            return nil
        end
        CoffinAI.LastOvenScanTime = now

        local coffinRefPrompt = Core.GetPrompt(Config.CoffinKeywords, Config.CoffinBlacklist, false)
        local coffinRefPos = coffinRefPrompt and Helpers.GetPromptPos(coffinRefPrompt) or nil
        local roomMaxDist = Constants.CoffinSettings.RoomMaxDistance
        local roomMaxY = Constants.CoffinSettings.RoomMaxYDiff
        local effectMaxDist = Constants.CoffinSettings.OvenEffectMaxDist

        local bestPos = nil
        local bestScore = math.huge

        local playerChars = {}
        for _, plr in ipairs(Services.Players:GetPlayers()) do
            if plr.Character then
                table.insert(playerChars, plr.Character)
            end
        end

        for desc in pairs(RuntimeCache.OvenEffectCache) do
            if not desc or not desc.Parent or not desc:IsDescendantOf(Services.Workspace) then
                RuntimeCache.OvenEffectCache[desc] = nil
            else
                local inPlayerChar = false
                for _, pChar in ipairs(playerChars) do
                    if desc:IsDescendantOf(pChar) then
                        inPlayerChar = true
                        break
                    end
                end

                if not inPlayerChar then
                    local parent = desc.Parent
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

                    if pos and refPart and Helpers.IsSafePos(pos, myRoot.Position) then
                        local dist = (myRoot.Position - pos).Magnitude
                        if dist <= effectMaxDist then
                            local p1 = refPart.Parent
                            local p2 = p1 and p1.Parent or nil
                            local p3 = p2 and p2.Parent or nil
                            local ancestorText = Helpers.NormalizeText(
                                refPart.Name
                                    .. " " .. (p1 and p1.Name or "")
                                    .. " " .. (p2 and p2.Name or "")
                                    .. " " .. (p3 and p3.Name or "")
                            )

                            if not Helpers.IsBlacklisted(ancestorText, Constants.OvenFullExclude) then
                                local pName = string.lower(refPart.Name)
                                local isNamedOven = string.find(pName, "oven", 1, true) ~= nil
                                    or string.find(pName, "burn", 1, true) ~= nil
                                    or string.find(pName, "furnace", 1, true) ~= nil
                                    or string.find(pName, "cremat", 1, true) ~= nil
                                    or string.find(pName, "fire", 1, true) ~= nil

                                local inRoom = false
                                if coffinRefPos then
                                    local refDist = (pos - coffinRefPos).Magnitude
                                    local refYDiff = math.abs(pos.Y - coffinRefPos.Y)
                                    if refDist <= roomMaxDist and refYDiff <= roomMaxY then
                                        inRoom = true
                                    end
                                end

                                local descNameLower = string.lower(desc.Name)
                                local isFireLikeEffect = desc:IsA("Fire")
                                    or string.find(descNameLower, "fire", 1, true) ~= nil
                                    or string.find(descNameLower, "flame", 1, true) ~= nil
                                    or string.find(descNameLower, "smoke", 1, true) ~= nil
                                    or string.find(descNameLower, "ember", 1, true) ~= nil

                                if isNamedOven
                                    or (inRoom and isFireLikeEffect and string.find(pName, "part", 1, true) ~= nil)
                                then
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
        end

        if bestPos and Helpers.IsSafePos(bestPos, myRoot.Position) then
            CoffinAI.CachedOvenPos = bestPos
            return bestPos
        end
        return nil
    end

    Core.ResetCoffinState = function(clearLearned)
        State.CoffinData.State = "PICKUP"
        CoffinAI.CachedOvenPos = nil
        CoffinAI.LastOvenScanTime = 0
        CoffinAI.LastChar = nil
        CoffinAI.LastPrompt = nil
        CoffinAI.LastStateChange = 0
        CoffinAI.LastStatusTime = 0
        CoffinAI.CooldownUntil = 0
        CoffinAI.ConsecutiveFails = 0
        CoffinAI.BurnRetryCount = 0
        if clearLearned == true then
            CoffinAI.LearnedCarry = nil
        end
    end

    Core.IsCoffinMidAction = function(root)
        if not Helpers.GetTaskFlag("Burn") then
            return false
        end
        local st = State.CoffinData.State
        if st == "WALK_TO_OVEN" or st == "BURN" then
            if not root then
                return false
            end
            local ok, inside = pcall(Core.IsInCoffinRoom, root)
            return ok and inside == true
        end
        return false
    end

    Core.CheckAndBurnCoffins = function()
        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("Burn") then
            return false
        end

        if os.clock() < CoffinAI.CooldownUntil then
            setCoffinStatus("Short recovery expected...")
            return false
        end

        local char, myRoot = getAliveCoffinRoot()
        if not char or not myRoot then
            return false
        end

        if not Core.IsInCoffinRoom(myRoot) then
            if not Helpers.GetTaskFlag("Kitchen") then
                setCoffinStatus("WARNING: You must be in the Coffin Room!")
            end
            return false
        end

        if State.CoffinData.State ~= "PICKUP" and CoffinAI.LastStateChange > 0 then
            if (os.clock() - CoffinAI.LastStateChange) > Constants.CoffinSettings.StateTimeout then
                setCoffinState("PICKUP")
            end
        end

        local carrying = isCarryingLearned(char)
        if carrying == true and State.CoffinData.State == "PICKUP" then
            setCoffinState("WALK_TO_OVEN")
        elseif carrying == false and State.CoffinData.State ~= "PICKUP" then
            setCoffinState("PICKUP")
        end

        -- 1. ADIM: TABUT AL
        if State.CoffinData.State == "PICKUP" then
            local coffinPrompt = Core.GetPrompt(Config.CoffinKeywords, Config.CoffinBlacklist, false)
            if Helpers.IsPromptValid(coffinPrompt, char) then
                if smartCoffinInteract(coffinPrompt, "The coffin is purchased...", "PICKUP") then
                    setCoffinState("WALK_TO_OVEN")
                    return true
                end
                return false
            else
                setCoffinStatus("New coffin is awaited/searched for...")
                return false
            end
        end

        -- 2. ADIM: FIRINA YÜRÜ
        if State.CoffinData.State == "WALK_TO_OVEN" then
            local ovenPos = resolveOvenPosition(char, myRoot)
            if not ovenPos then
                setCoffinStatus("Oven location search...")
                return false
            end

            local distToOven = (myRoot.Position - ovenPos).Magnitude
            local arrived = true
            if distToOven > 3.0 then
                setCoffinStatus("Walking to the oven...", true)
                arrived = Core.MoveToPosition(ovenPos, Constants.CoffinSettings.SpeedMultiplier, "Burn")
            end

            if arrived then
                if not getAliveCoffinRoot() then
                    return false
                end
                setCoffinState("BURN")
            else
                return false
            end
        end

        -- 3. ADIM: FIRINA AT VE YAK
        if State.CoffinData.State == "BURN" then
            local freshChar, freshRoot = getAliveCoffinRoot()
            if not freshChar or not freshRoot or not Core.IsInCoffinRoom(freshRoot) then
                return false
            end

            local burnPrompt = Core.GetOvenPrompt()
            if not Helpers.IsPromptValid(burnPrompt, freshChar) then
                local _, waitReason = Helpers.WaitUntil(function(aliveChar, aliveRoot)
                    if not Core.IsInCoffinRoom(aliveRoot) then
                        return true
                    end
                    burnPrompt = Core.GetOvenPrompt()
                    return Helpers.IsPromptValid(burnPrompt, aliveChar)
                end, 0.45, Constants.Timing.PollFast, "Burn")

                if waitReason == "aborted" then
                    return false
                end
            end

            freshChar, freshRoot = getAliveCoffinRoot()
            if not freshChar or not freshRoot or not Core.IsInCoffinRoom(freshRoot) then
                return false
            end

            if Helpers.IsPromptValid(burnPrompt, freshChar) then
                local pPos = Helpers.GetPromptPos(burnPrompt)
                if pPos and Helpers.IsSafePos(pPos, freshRoot.Position) then
                    CoffinAI.CachedOvenPos = pPos
                end

                if smartCoffinInteract(burnPrompt, "Thrown into the oven...", "BURN") then
                    setCoffinState("PICKUP")
                    return true
                end

                freshChar, freshRoot = getAliveCoffinRoot()
                if not freshChar or not freshRoot then
                    return false
                end

                CoffinAI.BurnRetryCount = CoffinAI.BurnRetryCount + 1
                local stillCarrying = isCarryingLearned(freshChar)

                if CoffinAI.BurnRetryCount >= 3 then
                    CoffinAI.LearnedCarry = nil
                    CoffinAI.CachedOvenPos = nil
                    setCoffinState("PICKUP")
                elseif stillCarrying == false then
                    setCoffinState("PICKUP")
                else
                    setCoffinState("WALK_TO_OVEN")
                end

                return false
            end

            local stillCarrying = isCarryingLearned(freshChar)
            if stillCarrying == false then
                setCoffinState("PICKUP")
            else
                setCoffinStatus("Oven busy, waiting...")
            end

            return false
        end

        return false
    end
end

-- ============================================================================
-- [MODULE: 02f_task_kitchen.lua]
-- ============================================================================
-- ============================================================================
-- 02f_task_kitchen.lua: Görev 4 - Akıllı Kitchen (AI v5 - Plate Korumalı & Anti-Loop)
-- ============================================================================
do
    local KitchenAI = {
        HasReadyFood = false,
        HasBeef = false,
        HasPotato = false,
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
    }

    local ToolClassCache = {}
    local ToolClassCacheSize = 0
    local MAX_TOOL_CLASS_CACHE = 128

    local function matchesStrictRule(norm, padded, itemKey)
        local rule = Constants.KitchenStrictToolRules[itemKey]
        if not rule then
            return false
        end

        local normExclude = Helpers.GetNormalizedList(rule.exclude)
        if normExclude then
            for _, normEx in ipairs(normExclude) do
                if Helpers.MatchesNormalizedWord(norm, padded, normEx) then
                    return false
                end
            end
        end

        local normInclude = Helpers.GetNormalizedList(rule.include)
        if normInclude then
            for _, normInc in ipairs(normInclude) do
                if Helpers.MatchesNormalizedWord(norm, padded, normInc) then
                    return true
                end
            end
        end

        return false
    end

    local function classifyToolName(toolName)
        if type(toolName) ~= "string" or toolName == "" then
            return "None"
        end
        local cached = ToolClassCache[toolName]
        if cached ~= nil then
            return cached
        end

        local result = "None"
        local norm = Helpers.NormalizeText(toolName)
        if norm ~= "" then
            local padded = " " .. string.gsub(norm, "[%p%c]", " ") .. " "
            local blacklisted = Helpers.IsBlacklisted(norm, Config.KitchenBlacklist)

            if not blacklisted then
                if matchesStrictRule(norm, padded, "ReadyFood") then
                    result = "ReadyFood"
                elseif matchesStrictRule(norm, padded, "Beef") then
                    result = "Beef"
                elseif matchesStrictRule(norm, padded, "Potato") then
                    result = "Potato"
                end
            end

            if result == "None" then
                local normContainers = Helpers.GetNormalizedList(Constants.KitchenGenericContainers)
                if normContainers then
                    for _, word in ipairs(normContainers) do
                        if string.find(norm, word, 1, true) then
                            result = "Plate"
                            break
                        end
                    end
                end
                if result == "None" and norm == "food" then
                    result = "Plate"
                end
            end
        end

        if ToolClassCacheSize >= MAX_TOOL_CLASS_CACHE then
            table.clear(ToolClassCache)
            ToolClassCacheSize = 0
        end
        ToolClassCache[toolName] = result
        ToolClassCacheSize = ToolClassCacheSize + 1
        return result
    end

    local function isStrictToolForKey(toolName, itemKey)
        return classifyToolName(toolName) == itemKey
    end

    local function isGenericPlateToolName(toolName)
        return classifyToolName(toolName) == "Plate"
    end

    local function isToolBoundToOtherKey(toolName, targetKey)
        for key, boundName in pairs(KitchenAI.LearnedTools) do
            if key ~= targetKey and boundName == toolName then
                return true
            end
        end
        return false
    end

    local function resetKitchenCycle()
        KitchenAI.HasReadyFood = false
        KitchenAI.HasBeef = false
        KitchenAI.HasPotato = false
        KitchenAI.LastActionTime = 0
        KitchenAI.StoreFailCount = 0
        KitchenAI.LastPrompt = nil
    end

    local function getAliveKitchenRoot()
        local char, root = Helpers.GetAliveRoot("Kitchen")
        if not char or not root then
            resetKitchenCycle()
            return nil, nil
        end

        if KitchenAI.LastChar ~= char then
            KitchenAI.LastChar = char
            resetKitchenCycle()
        end

        if KitchenAI.LastActionTime > 0
            and (os.clock() - KitchenAI.LastActionTime) > Constants.KitchenSettings.StateTimeout
        then
            resetKitchenCycle()
        end

        return char, root
    end

    local function setKitchenStatus(msg, force)
        local now = os.clock()
        if force or (now - KitchenAI.LastStatusTime >= Constants.KitchenSettings.StatusThrottle) then
            KitchenAI.LastStatusTime = now
            Helpers.SetStatus(msg)
        end
    end

    local function scanTools(container, outTools)
        if not container then
            return
        end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") then
                outTools[child.Name] = (outTools[child.Name] or 0) + 1
            end
        end
    end

    local function getOwnedTools(char)
        local tools = {}
        local lp = Services.LocalPlayer
        if lp then
            scanTools(lp:FindFirstChildOfClass("Backpack"), tools)
        end
        if char and typeof(char) == "Instance" then
            scanTools(char, tools)
        end
        return tools
    end

    local function hasAnyReadyOrPlateTool(tools)
        if not tools then
            return false
        end
        local learnedReady = KitchenAI.LearnedTools.ReadyFood
        if learnedReady and (tools[learnedReady] or 0) > 0 then
            return true
        end
        for tName, count in pairs(tools) do
            if count > 0 and (isStrictToolForKey(tName, "ReadyFood") or isGenericPlateToolName(tName)) then
                return true
            end
        end
        return false
    end

    local function hasReadyOrPlateLoss(beforeTools, nowTools)
        if not beforeTools or not nowTools then
            return false
        end
        local learnedReady = KitchenAI.LearnedTools.ReadyFood
        if learnedReady and (nowTools[learnedReady] or 0) < (beforeTools[learnedReady] or 0) then
            return true
        end
        for tName, beforeCount in pairs(beforeTools) do
            if beforeCount > 0 and (nowTools[tName] or 0) < beforeCount then
                local cls = classifyToolName(tName)
                if cls == "ReadyFood" or cls == "Plate" then
                    return true
                end
            end
        end
        return false
    end

    local function hasGenericPlate(tools)
        for toolName, count in pairs(tools) do
            if count > 0 and isGenericPlateToolName(toolName) then
                return true
            end
        end
        return false
    end

    local function hasStrictToolForKey(tools, itemKey)
        local learned = KitchenAI.LearnedTools[itemKey]
        if learned then
            if not isStrictToolForKey(learned, itemKey) or isGenericPlateToolName(learned) then
                KitchenAI.LearnedTools[itemKey] = nil
            else
                return (tools[learned] or 0) > 0
            end
        end

        for toolName, count in pairs(tools) do
            if count > 0
                and not isGenericPlateToolName(toolName)
                and not isToolBoundToOtherKey(toolName, itemKey)
                and isStrictToolForKey(toolName, itemKey)
            then
                KitchenAI.LearnedTools[itemKey] = toolName
                return true
            end
        end
        return false
    end

    local function syncToolInventory(char)
        local tools = getOwnedTools(char)

        local hasReady = hasStrictToolForKey(tools, "ReadyFood")
        local hasBeef = hasStrictToolForKey(tools, "Beef")
        local hasPotato = hasStrictToolForKey(tools, "Potato")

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

    local function smartInteract(prompt, statusMsg, expectDisappear, maxWait, toolKey, expectLoss)
        local holdDuration = 0
        if typeof(prompt) == "Instance" and prompt:IsA("ProximityPrompt") then
            holdDuration = prompt.HoldDuration or 0
        end
        local waitLimit = math.max(maxWait or 0.32, holdDuration + 0.25)

        for attempt = 1, Constants.KitchenSettings.MaxRetries do
            local char, root = getAliveKitchenRoot()
            if not char or not root then
                return false
            end
            if not Helpers.IsPromptValid(prompt, char) then
                return false
            end

            local targetPos = Helpers.GetPromptPos(prompt)
            if not targetPos then
                return false
            end

            setKitchenStatus(statusMsg, attempt == 1)

            local dist = (root.Position - targetPos).Magnitude
            local mustMove = (KitchenAI.LastPrompt ~= prompt) or (dist > Constants.KitchenSettings.SamePromptSkipDist)
            local arrived = true
            if mustMove then
                arrived = Core.MoveToPosition(targetPos, Constants.KitchenSettings.SpeedMultiplier, "Kitchen")
            end

            if arrived then
                KitchenAI.LastPrompt = prompt
                local freshChar, freshRoot = getAliveKitchenRoot()
                local freshPos = Helpers.GetPromptPos(prompt)
                if not freshChar or not freshRoot or not freshPos or not Helpers.IsPromptValid(prompt, freshChar) then
                    return false
                end

                local beforeTools = (toolKey or expectLoss) and getOwnedTools(freshChar) or nil
                local hadTrackableLossTool = expectLoss == true
                    and beforeTools ~= nil
                    and hasAnyReadyOrPlateTool(beforeTools)

                local fired = Core.FirePrompt(prompt, freshRoot, freshPos, false)
                if not fired then
                    if not getAliveKitchenRoot() then
                        return false
                    end
                else
                    local deadline = os.clock() + waitLimit
                    local step = Constants.Timing.PollFast
                    local confirmed = false

                    while true do
                        local aliveChar, aliveRoot = getAliveKitchenRoot()
                        if not aliveChar or not aliveRoot then
                            return false
                        end

                        if (expectDisappear or expectLoss) and not Helpers.IsPromptValid(prompt, aliveChar) then
                            confirmed = true
                            break
                        end

                        if (toolKey or expectLoss) and beforeTools then
                            local nowTools = getOwnedTools(aliveChar)
                            if expectLoss and hasReadyOrPlateLoss(beforeTools, nowTools) then
                                confirmed = true
                                break
                            end

                            if toolKey then
                                for tName, tCount in pairs(nowTools) do
                                    if tCount > (beforeTools[tName] or 0) then
                                        local strictMatch = isStrictToolForKey(tName, toolKey)
                                            and not isGenericPlateToolName(tName)
                                            and not isToolBoundToOtherKey(tName, toolKey)

                                        if strictMatch then
                                            KitchenAI.LearnedTools[toolKey] = tName
                                            confirmed = true
                                            break
                                        elseif (toolKey == "ReadyFood" and isGenericPlateToolName(tName))
                                            or not expectDisappear
                                        then
                                            confirmed = true
                                            break
                                        end
                                    end
                                end
                                if confirmed then
                                    break
                                end
                            end
                        end

                        local remaining = deadline - os.clock()
                        if remaining <= 0 then
                            break
                        end
                        task.wait(math.min(step, remaining))
                    end

                    if confirmed then
                        KitchenAI.ConsecutiveFails = 0
                        KitchenAI.LastActionTime = os.clock()
                        return true
                    end

                    local postChar = getAliveKitchenRoot()
                    if not postChar then
                        return false
                    end

                    if expectLoss and beforeTools then
                        if not Helpers.IsPromptValid(prompt, postChar)
                            or (hadTrackableLossTool and hasReadyOrPlateLoss(beforeTools, getOwnedTools(postChar)))
                            or (not expectDisappear and not hadTrackableLossTool and attempt == Constants.KitchenSettings.MaxRetries)
                        then
                            KitchenAI.ConsecutiveFails = 0
                            KitchenAI.LastActionTime = os.clock()
                            return true
                        end
                    elseif toolKey and beforeTools and KitchenAI.LearnedTools[toolKey] then
                        local learnedName = KitchenAI.LearnedTools[toolKey]
                        local checkTools = getOwnedTools(postChar)
                        if (checkTools[learnedName] or 0) > (beforeTools[learnedName] or 0) then
                            KitchenAI.ConsecutiveFails = 0
                            KitchenAI.LastActionTime = os.clock()
                            return true
                        end
                    elseif not expectDisappear
                        and (not expectLoss or not hadTrackableLossTool)
                        and attempt == Constants.KitchenSettings.MaxRetries
                    then
                        KitchenAI.ConsecutiveFails = 0
                        KitchenAI.LastActionTime = os.clock()
                        return true
                    end
                end
            end

            if not getAliveKitchenRoot() then
                return false
            end
            if attempt < Constants.KitchenSettings.MaxRetries then
                task.wait(Constants.Timing.RetryBackoffStandard)
                if not getAliveKitchenRoot() then
                    return false
                end
            end
        end

        if not getAliveKitchenRoot() then
            return false
        end
        KitchenAI.ConsecutiveFails = KitchenAI.ConsecutiveFails + 1
        if KitchenAI.ConsecutiveFails >= 3 then
            KitchenAI.CooldownUntil = os.clock() + 1.2
            KitchenAI.ConsecutiveFails = 0
        end
        return false
    end

    local function getOptimalIngredientOrder(myPos, beef, potato, stovePos)
        local beefPos = Helpers.GetPromptPos(beef)
        local potatoPos = Helpers.GetPromptPos(potato)
        if not beefPos or not potatoPos or not stovePos then
            return nil
        end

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
                { prompt = potato, flag = "HasPotato", key = "Potato", label = "Potatoes are being taken..." },
                { prompt = beef, flag = "HasBeef", key = "Beef", label = "Beef are being taken..." },
            }
        else
            return {
                { prompt = beef, flag = "HasBeef", key = "Beef", label = "Beef are being taken..." },
                { prompt = potato, flag = "HasPotato", key = "Potato", label = "Potatoes are being taken..." },
            }
        end
    end

    local function handleStoveRejection(char)
        KitchenAI.HasBeef = false
        KitchenAI.HasPotato = false
        KitchenAI.HasReadyFood = false
        KitchenAI.StoreFailCount = 0
        KitchenAI.LastPrompt = nil
        KitchenAI.FlipOrder = not KitchenAI.FlipOrder
        syncToolInventory(char)
        setKitchenStatus("Shortage of materials detected, materials are being replenished...", true)
    end

    Core.ResetKitchenState = function(clearLearned)
        resetKitchenCycle()
        KitchenAI.LastChar = nil
        KitchenAI.LastStatusTime = 0
        KitchenAI.CooldownUntil = 0
        KitchenAI.ConsecutiveFails = 0
        KitchenAI.FlipOrder = false
        if clearLearned == true then
            KitchenAI.LearnedTools.Beef = nil
            KitchenAI.LearnedTools.Potato = nil
            KitchenAI.LearnedTools.ReadyFood = nil
            table.clear(ToolClassCache)
            ToolClassCacheSize = 0
        end
    end

    Core.CheckAndKitchenFarm = function()
        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("Kitchen") then
            return false
        end

        if os.clock() < KitchenAI.CooldownUntil then
            setKitchenStatus("A short recovery is expected...")
            return false
        end

        local char, myRoot = getAliveKitchenRoot()
        if not char or not myRoot then
            return false
        end

        syncToolInventory(char)

        -- 1. ÖNCELİK: HAZIR YEMEĞİ AL VE DEPOLA
        local store = Core.GetPrompt(Config.KitchenStoreKeywords, Config.KitchenBlacklist, false)

        if KitchenAI.HasReadyFood then
            if Helpers.IsPromptValid(store, char) then
                if smartInteract(store, "Food is being stored...", false, 0.35, nil, true) then
                    KitchenAI.HasReadyFood = false
                    KitchenAI.StoreFailCount = 0
                    return true
                else
                    if not getAliveKitchenRoot() then
                        return false
                    end
                    KitchenAI.StoreFailCount = KitchenAI.StoreFailCount + 1
                    if KitchenAI.StoreFailCount >= 2 then
                        KitchenAI.HasReadyFood = false
                        KitchenAI.StoreFailCount = 0
                    end
                end
                return false
            else
                setKitchenStatus("There is food in stock but the warehouse is full or could not be found!")
                return false
            end
        end

        local readyFood = Core.GetPrompt(Config.KitchenReadyKeywords, Config.KitchenBlacklist, false)
        if Helpers.IsPromptValid(readyFood, char) then
            if Helpers.IsPromptValid(store, char) then
                if smartInteract(readyFood, "Ready to eat meal is being purchased...", true, 0.4, "ReadyFood", false) then
                    KitchenAI.HasReadyFood = true
                    char, myRoot = getAliveKitchenRoot()
                    if not char or not myRoot then
                        return false
                    end

                    if not Helpers.IsPromptValid(store, char) then
                        store = Core.GetPrompt(Config.KitchenStoreKeywords, Config.KitchenBlacklist, false)
                    end

                    if Helpers.IsPromptValid(store, char)
                        and smartInteract(store, "Food is being stored...", false, 0.35, nil, true)
                    then
                        KitchenAI.HasReadyFood = false
                        KitchenAI.StoreFailCount = 0
                        return true
                    end
                    return false
                end

                char, myRoot = getAliveKitchenRoot()
                if not char or not myRoot then
                    return false
                end
                local ownedTools = syncToolInventory(char)

                if not (hasGenericPlate(ownedTools) or KitchenAI.HasBeef or KitchenAI.HasPotato) then
                    return false
                end
            else
                setKitchenStatus("There is ready-made food but the warehouse is not suitable!")
            end
        end

        -- 2. ÖNCELİK: MALZEME TOPLA VE PİŞİR
        local stove = Core.GetPrompt(Config.KitchenCookKeywords, Config.KitchenBlacklist, false)

        if KitchenAI.HasBeef and KitchenAI.HasPotato then
            if Helpers.IsPromptValid(stove, char) then
                if smartInteract(stove, "The ingredients are put on the stove...", true, 0.55, nil) then
                    KitchenAI.HasBeef = false
                    KitchenAI.HasPotato = false
                    KitchenAI.HasReadyFood = false
                    KitchenAI.FlipOrder = false
                    return true
                end
                char, myRoot = getAliveKitchenRoot()
                if char and myRoot and Helpers.IsPromptValid(stove, char) then
                    handleStoveRejection(char)
                end
            else
                setKitchenStatus("The ingredients are ready, the empty stove is waiting...")
            end
            return false
        end

        local beef = nil
        if not KitchenAI.HasBeef then
            beef = Core.GetPrompt(Config.KitchenBeefKeywords, Config.KitchenBlacklist, false)
        end
        local potato = nil
        if not KitchenAI.HasPotato then
            potato = Core.GetPrompt(Config.KitchenPotatoKeywords, Config.KitchenBlacklist, false)
        end

        local beefReady = KitchenAI.HasBeef or Helpers.IsPromptValid(beef, char)
        local potatoReady = KitchenAI.HasPotato or Helpers.IsPromptValid(potato, char)

        if Helpers.IsPromptValid(stove, char) and beefReady and potatoReady then
            local stovePos = Helpers.GetPromptPos(stove)
            if not stovePos then
                return false
            end

            local tasks = {}
            if not KitchenAI.HasBeef and not KitchenAI.HasPotato then
                tasks = getOptimalIngredientOrder(myRoot.Position, beef, potato, stovePos) or {}
            elseif not KitchenAI.HasBeef then
                table.insert(tasks, { prompt = beef, flag = "HasBeef", key = "Beef", label = "Insufficient beef is being purchased..." })
            elseif not KitchenAI.HasPotato then
                table.insert(tasks, { prompt = potato, flag = "HasPotato", key = "Potato", label = "Insufficient potatoes is being purchased..." })
            end

            for idx, item in ipairs(tasks) do
                if idx > 1 then
                    syncToolInventory(char)
                end
                if not KitchenAI[item.flag] then
                    if not smartInteract(item.prompt, item.label, false, 0.32, item.key) then
                        return false
                    end
                    KitchenAI[item.flag] = true
                    char, myRoot = getAliveKitchenRoot()
                    if not char or not myRoot then
                        return false
                    end
                end
            end

            if not KitchenAI.HasBeef or not KitchenAI.HasPotato then
                return false
            end

            if not Helpers.IsPromptValid(stove, char) then
                stove = Core.GetPrompt(Config.KitchenCookKeywords, Config.KitchenBlacklist, false)
            end

            if Helpers.IsPromptValid(stove, char) then
                if smartInteract(stove, "Put on the stove...", true, 0.55, nil) then
                    KitchenAI.HasBeef = false
                    KitchenAI.HasPotato = false
                    KitchenAI.HasReadyFood = false
                    KitchenAI.FlipOrder = false
                    return true
                end
                char, myRoot = getAliveKitchenRoot()
                if char and myRoot and Helpers.IsPromptValid(stove, char) then
                    handleStoveRejection(char)
                end
            else
                setKitchenStatus("The target stove is full, a new empty stove is expected...")
            end
            return false
        end

        -- 3. DURUM: BEKLEME RAPORLAMASI
        if not beefReady and not potatoReady then
            setKitchenStatus("There are no potatoes and beef, waiting...")
        elseif not beefReady then
            setKitchenStatus("There are no beef left, waiting...")
        elseif not potatoReady then
            setKitchenStatus("There are no potatoes left, waiting...")
        elseif not Helpers.IsPromptValid(stove, char) then
            setKitchenStatus("All the stoves are full, waiting for the food to cook...")
        else
            setKitchenStatus("New kitchen action expected...")
        end

        return false
    end
end

-- ============================================================================
-- [MODULE: 02fa_task_killloop.lua]
-- ============================================================================
-- ============================================================================
-- 02fa_task_killloop.lua: Görev 5 - Canlı Oyuncu Listeli Kill Loop & HKill Modu
-- ============================================================================
do
    local CAM_LOCAL_OFFSET = CFrame.new(0, 1.5, 4)
    local MAX_TARGET_VELOCITY = 200

    local LastDeadCharacter = nil
    local RespawnSeenChar = nil
    local RespawnReadyAt = 0
    local IsStopping = false
    local KillLoopInitialized = false
    local LastToolWarnTime = 0
    local LastStatusUpdateTime = 0
    local LastUiSyncTime = 0

    local function safeSyncKillLoopPlayers()
        if type(UI.SyncKillLoopPlayers) == "function" then
            pcall(UI.SyncKillLoopPlayers)
        end
    end

    local function safeSyncKillLoopState()
        if type(UI.SyncKillLoopState) == "function" then
            pcall(UI.SyncKillLoopState)
        end
    end

    local function safeSyncToggles()
        if type(UI.SyncToggles) == "function" then
            pcall(UI.SyncToggles)
        end
    end

    local function setThrottledStatus(msg, force)
        local now = os.clock()
        local throttle = Constants.KillLoopSettings.StatusThrottle or 0.25
        if force or (now - LastStatusUpdateTime) >= throttle then
            LastStatusUpdateTime = now
            Helpers.SetStatus(msg)
        end
    end

    local function isHKillEnabled()
        if RuntimeCache.Env.AutoKillLoopHKill ~= nil then
            local envVal = RuntimeCache.Env.AutoKillLoopHKill == true
            State.KillLoop.HKillMode = envVal
            return envVal
        end
        return State.KillLoop.HKillMode == true
    end

    local function equipToolSafe(humanoid, tool)
        humanoid:EquipTool(tool)
    end

    local function setAutoRotate(humanoid, value)
        humanoid.AutoRotate = value
    end

    local function setCameraType(cam, camType)
        cam.CameraType = camType
    end

    local function setMouseBehavior(behavior)
        Services.UserInputService.MouseBehavior = behavior
    end

    local function setTargetHitbox(tRoot, size, transparency)
        tRoot.Size = size
        tRoot.Transparency = transparency
    end

    local function zeroRootVelocity(rootPart)
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero
    end

    local function getHumanoidState(humanoid)
        return humanoid:GetState()
    end

    local function isFiniteVec3(v)
        return v.X == v.X and v.Y == v.Y and v.Z == v.Z
            and math.abs(v.X) < 1e6 and math.abs(v.Y) < 1e6 and math.abs(v.Z) < 1e6
    end

    local function applyAimFrame(rootPart, standPos, aimPos)
        if not isFiniteVec3(standPos) or not isFiniteVec3(aimPos) then
            return
        end
        local dir = aimPos - standPos
        local dirMag = dir.Magnitude
        if dirMag <= 1e-3 or dirMag ~= dirMag then
            return
        end

        Services.UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter

        local upVec = Vector3.yAxis
        if math.abs(dir.Unit:Dot(Vector3.yAxis)) > 0.999 then
            upVec = Vector3.zAxis
        end

        local lookCFrame = CFrame.lookAt(standPos, aimPos, upVec)
        rootPart.CFrame = lookCFrame
        rootPart.AssemblyLinearVelocity = Vector3.zero
        rootPart.AssemblyAngularVelocity = Vector3.zero

        local liveCam = Helpers.GetCamera()
        if liveCam then
            local camPos = (lookCFrame * CAM_LOCAL_OFFSET).Position
            if isFiniteVec3(camPos) then
                local camDir = aimPos - camPos
                if camDir.Magnitude > 0.05 then
                    local camUp = Vector3.yAxis
                    if math.abs(camDir.Unit:Dot(Vector3.yAxis)) > 0.999 then
                        camUp = Vector3.zAxis
                    end
                    liveCam.CFrame = CFrame.lookAt(camPos, aimPos, camUp)
                end
            end
        end
    end

    local function resolveDisplayName(plr)
        if type(plr.DisplayName) == "string" and plr.DisplayName ~= "" then
            return plr.DisplayName
        end
        return plr.Name
    end

    local function sortPlayerEntries(a, b)
        local aDisp = string.lower(a.DisplayName)
        local bDisp = string.lower(b.DisplayName)
        if aDisp ~= bDisp then
            return aDisp < bDisp
        end
        local aUser = string.lower(a.Username)
        local bUser = string.lower(b.Username)
        if aUser ~= bUser then
            return aUser < bUser
        end
        return a.UserId < b.UserId
    end

    local function copyPlayerList(source)
        local out = {}
        for _, entry in ipairs(source) do
            table.insert(out, {
                UserId = entry.UserId,
                Username = entry.Username,
                DisplayName = entry.DisplayName,
            })
        end
        return out
    end

    local function clearTargetSelection()
        State.KillLoop.TargetUserId = nil
        State.KillLoop.TargetUsername = nil
        State.KillLoop.TargetDisplayName = nil
        State.KillLoop.TargetHpPercent = 0
        State.KillLoop.ActiveToolName = nil
    end

    local function rebuildPlayerList(excludePlayer)
        local list = {}
        local selectedEntry = nil
        local selectedId = State.KillLoop.TargetUserId

        for _, plr in ipairs(Services.Players:GetPlayers()) do
            if plr ~= Services.LocalPlayer
                and plr ~= excludePlayer
                and plr.Parent == Services.Players
            then
                local entry = {
                    UserId = plr.UserId,
                    Username = plr.Name,
                    DisplayName = resolveDisplayName(plr),
                }
                table.insert(list, entry)
                if selectedId ~= nil and plr.UserId == selectedId then
                    selectedEntry = entry
                end
            end
        end

        table.sort(list, sortPlayerEntries)
        State.KillLoop.Players = list

        if selectedId ~= nil then
            if selectedEntry then
                State.KillLoop.TargetUsername = selectedEntry.Username
                State.KillLoop.TargetDisplayName = selectedEntry.DisplayName
            else
                if Helpers.GetTaskFlag("KillLoop") or State.ActiveKillLoopContext ~= nil then
                    Core.StopKillLoop("Target left server", false)
                end
                clearTargetSelection()
            end
        end

        return list
    end

    local function bindTargetCharacterAdded(targetPlr)
        Helpers.SetTransientConnection("KillLoopTargetCharAdded", nil)
        if not Helpers.IsSessionValid()
            or not targetPlr
            or targetPlr.Parent ~= Services.Players
        then
            return
        end

        local targetId = targetPlr.UserId
        Helpers.SetTransientConnection("KillLoopTargetCharAdded", targetPlr.CharacterAdded:Connect(function(newChar)
            if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
                return
            end
            if State.KillLoop.TargetUserId ~= targetId then
                return
            end
            if newChar and newChar ~= LastDeadCharacter then
                RespawnSeenChar = newChar
                RespawnReadyAt = os.clock() + (Constants.KillLoopSettings.RespawnSettleDelay or 0.25)
            end
        end))
    end

    local function isTargetCharacterDead(targetPlr, targetChar, targetHum)
        if not targetChar
            or targetChar.Parent == nil
            or targetPlr.Character ~= targetChar
        then
            return true
        end
        if not targetHum
            or targetHum.Parent == nil
            or targetHum.Health <= 0
        then
            return true
        end
        local okState, humState = pcall(getHumanoidState, targetHum)
        if okState and humState == Enum.HumanoidStateType.Dead then
            return true
        end
        return false
    end

    local function getTargetAliveParts(targetPlr)
        if not targetPlr or targetPlr.Parent ~= Services.Players then
            return nil, nil, nil
        end
        local char = targetPlr.Character
        if not char or not char.Parent then
            return nil, nil, nil
        end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum or not hum.Parent or hum.Health <= 0 then
            return nil, nil, nil
        end
        local okState, humState = pcall(getHumanoidState, hum)
        if okState and humState == Enum.HumanoidStateType.Dead then
            return nil, nil, nil
        end
        local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
        if not root or not root:IsA("BasePart") or not root.Parent then
            return nil, nil, nil
        end
        return char, root, hum
    end

    local function getToolTouchParts(tool)
        if not tool or typeof(tool) ~= "Instance" or not tool:IsA("Tool") then
            return nil
        end

        local cached = RuntimeCache.KillLoopToolParts[tool]
        if type(cached) == "table" then
            local hasValid = false
            for _, part in ipairs(cached) do
                if part and part.Parent and part:IsDescendantOf(tool) then
                    hasValid = true
                    break
                end
            end
            if hasValid or #cached == 0 then
                return cached
            end
        end

        local maxParts = Constants.KillLoopSettings.MaxTouchParts or 4
        local parts = {}
        local handle = tool:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") then
            table.insert(parts, handle)
        end

        if #parts < maxParts then
            for _, desc in ipairs(tool:GetDescendants()) do
                if #parts >= maxParts then
                    break
                end
                if desc:IsA("BasePart") and desc ~= handle then
                    table.insert(parts, desc)
                end
            end
        end

        RuntimeCache.KillLoopToolParts[tool] = parts
        return parts
    end

    local function applyHKillTouchStrike(tool, targetChar, tRoot)
        if typeof(firetouchinterest) ~= "function" then
            return
        end
        if not tool or not tool.Parent or not tRoot or not tRoot.Parent then
            return
        end

        local parts = getToolTouchParts(tool)
        if not parts or #parts == 0 then
            return
        end

        local head = targetChar and targetChar.Parent and targetChar:FindFirstChild("Head") or nil
        if head and (not head:IsA("BasePart") or head == tRoot or not head.Parent) then
            head = nil
        end

        for _, toolPart in ipairs(parts) do
            if toolPart and toolPart.Parent and toolPart:IsDescendantOf(tool) then
                pcall(firetouchinterest, tRoot, toolPart, 0)
                pcall(firetouchinterest, tRoot, toolPart, 1)
                if head and head.Parent then
                    pcall(firetouchinterest, head, toolPart, 0)
                    pcall(firetouchinterest, head, toolPart, 1)
                end
            end
        end
    end

    local function recordKillAndAdvance(deadChar)
        Core.CleanupKillLoopCombat()

        if deadChar ~= nil and LastDeadCharacter == deadChar then
            return true
        end

        LastDeadCharacter = deadChar
        State.KillLoop.CompletedKills = State.KillLoop.CompletedKills + 1
        State.KillLoop.TargetHpPercent = 0
        RespawnSeenChar = nil
        RespawnReadyAt = 0

        local completed = State.KillLoop.CompletedKills
        local total = State.KillLoop.LoopCount

        if completed >= total then
            Core.StopKillLoop(
                "Kill Loop completed (" .. tostring(completed) .. "/" .. tostring(total) .. ")",
                true
            )
            return false
        end

        local now = os.clock()
        State.KillLoop.Phase = "RESPAWN_WAIT"
        State.KillLoop.PauseDeadline = now + (Config.KillLoop.RespawnPauseSeconds or 3.0)
        State.KillLoop.RespawnWaitDeadline = now + (Config.KillLoop.MaxRespawnWaitSeconds or 30.0)
        setThrottledStatus(
            string.format("Kill Loop (%d/%d): Respawn pause...", completed, total),
            true
        )
        safeSyncKillLoopState()
        return true
    end

    Core.RefreshPlayerList = function()
        if not Helpers.IsSessionValid() then
            return {}
        end
        rebuildPlayerList(nil)
        safeSyncKillLoopPlayers()
        safeSyncKillLoopState()
        return copyPlayerList(State.KillLoop.Players)
    end

    Core.GetPlayerList = function()
        return copyPlayerList(State.KillLoop.Players)
    end

    Core.InitKillLoop = function()
        if not Helpers.IsSessionValid() then
            return
        end

        State.KillLoop.HKillMode = isHKillEnabled()
        rebuildPlayerList(nil)
        safeSyncKillLoopPlayers()
        safeSyncKillLoopState()

        if KillLoopInitialized then
            return
        end
        KillLoopInitialized = true

        Helpers.AddConnection("Core", Services.Players.PlayerAdded:Connect(function()
            if not Helpers.IsSessionValid() then
                return
            end
            rebuildPlayerList(nil)
            safeSyncKillLoopPlayers()
            safeSyncKillLoopState()
        end))

        Helpers.AddConnection("Core", Services.Players.PlayerRemoving:Connect(function(plr)
            if not Helpers.IsSessionValid() then
                return
            end
            local wasTarget = (State.KillLoop.TargetUserId ~= nil
                and plr ~= nil
                and plr.UserId == State.KillLoop.TargetUserId)

            if wasTarget then
                if Helpers.GetTaskFlag("KillLoop")
                    or State.ActiveKillLoopContext ~= nil
                    or State.KillLoop.Phase == "ENGAGING"
                    or State.KillLoop.Phase == "RESPAWN_WAIT"
                    or State.KillLoop.Phase == "WAITING_RESPAWN"
                then
                    Core.StopKillLoop("Target left server", false)
                end
                clearTargetSelection()
            end

            rebuildPlayerList(plr)
            safeSyncKillLoopPlayers()
            safeSyncKillLoopState()
        end))
    end

    Core.SelectKillLoopTarget = function(userId)
        if not Helpers.IsSessionValid() then
            return false
        end

        if userId == nil then
            if Helpers.GetTaskFlag("KillLoop") then
                Core.StopKillLoop("Kill Loop stopped: Target cleared", false)
            end
            clearTargetSelection()
            safeSyncKillLoopState()
            return false
        end

        local targetPlr = Helpers.GetPlayerByUserId(userId)
        if not targetPlr then
            Core.RefreshPlayerList()
            return false
        end

        local targetChanged = (State.KillLoop.TargetUserId ~= targetPlr.UserId)
        State.KillLoop.TargetUserId = targetPlr.UserId
        State.KillLoop.TargetUsername = targetPlr.Name
        State.KillLoop.TargetDisplayName = resolveDisplayName(targetPlr)

        local _, _, targetHum = getTargetAliveParts(targetPlr)
        State.KillLoop.TargetHpPercent = Helpers.GetPlayerHealthPercent(targetHum)

        if targetChanged then
            if Helpers.GetTaskFlag("KillLoop") then
                Core.CleanupKillLoopCombat()
                State.KillLoop.CompletedKills = 0
                State.KillLoop.Phase = "ENGAGING"
                State.KillLoop.PauseDeadline = 0
                State.KillLoop.RespawnWaitDeadline = 0
                State.KillLoop.ActiveToolName = nil
                LastDeadCharacter = nil
                RespawnSeenChar = nil
                RespawnReadyAt = 0
                bindTargetCharacterAdded(targetPlr)
            elseif State.KillLoop.Phase == "COMPLETED" or State.KillLoop.Phase == "STOPPED" then
                State.KillLoop.Phase = "IDLE"
                State.KillLoop.CompletedKills = 0
            end
        end

        safeSyncKillLoopState()
        return true
    end

    Core.SetKillLoopCount = function(count)
        local minCount = Config.KillLoop.MinLoopCount or 1
        local maxCount = Config.KillLoop.MaxLoopCount or 99
        local parsed = tonumber(count)
        if parsed ~= nil and parsed == parsed and math.abs(parsed) ~= math.huge then
            State.KillLoop.LoopCount = math.clamp(math.floor(parsed + 0.5), minCount, maxCount)
        else
            State.KillLoop.LoopCount = math.clamp(
                State.KillLoop.LoopCount or Config.KillLoop.DefaultLoopCount or 5,
                minCount,
                maxCount
            )
        end

        if Helpers.GetTaskFlag("KillLoop")
            and State.KillLoop.CompletedKills >= State.KillLoop.LoopCount
        then
            Core.StopKillLoop(
                "Kill Loop completed (" .. tostring(State.KillLoop.CompletedKills) .. "/" .. tostring(State.KillLoop.LoopCount) .. ")",
                true
            )
        else
            safeSyncKillLoopState()
        end

        return State.KillLoop.LoopCount
    end

    Core.SetHKillMode = function(enabled)
        local boolVal = enabled == true
        local changed = (isHKillEnabled() ~= boolVal)
        State.KillLoop.HKillMode = boolVal
        RuntimeCache.Env.AutoKillLoopHKill = boolVal

        if changed and State.ActiveKillLoopContext ~= nil then
            Core.CleanupKillLoopCombat()
        end

        safeSyncKillLoopState()
        return boolVal
    end

    Core.ToggleHKillMode = function()
        return Core.SetHKillMode(not isHKillEnabled())
    end

    Core.GetKillLoopSnapshot = function()
        local now = os.clock()
        local pauseRemaining = 0
        if State.KillLoop.Phase == "RESPAWN_WAIT" and State.KillLoop.PauseDeadline > now then
            pauseRemaining = math.max(0, State.KillLoop.PauseDeadline - now)
        end
        local respawnRemaining = 0
        if (State.KillLoop.Phase == "RESPAWN_WAIT" or State.KillLoop.Phase == "WAITING_RESPAWN")
            and State.KillLoop.RespawnWaitDeadline > now
        then
            respawnRemaining = math.max(0, State.KillLoop.RespawnWaitDeadline - now)
        end

        return {
            Enabled = Helpers.GetTaskFlag("KillLoop"),
            HKillMode = isHKillEnabled(),
            TargetUserId = State.KillLoop.TargetUserId,
            TargetUsername = State.KillLoop.TargetUsername,
            TargetDisplayName = State.KillLoop.TargetDisplayName,
            LoopCount = State.KillLoop.LoopCount,
            CompletedKills = State.KillLoop.CompletedKills,
            Phase = State.KillLoop.Phase,
            TargetHpPercent = State.KillLoop.TargetHpPercent,
            ActiveToolName = State.KillLoop.ActiveToolName,
            PauseRemaining = pauseRemaining,
            RespawnWaitRemaining = respawnRemaining,
            PlayerCount = #State.KillLoop.Players,
        }
    end

    Core.PrepareKillLoopStart = function()
        if not Helpers.IsSessionValid() then
            return false, "Session inactive"
        end

        if State.KillLoop.TargetUserId == nil then
            return false, "Select a player first"
        end

        local targetPlr = Helpers.GetPlayerByUserId(State.KillLoop.TargetUserId)
        if not targetPlr then
            clearTargetSelection()
            Core.RefreshPlayerList()
            return false, "Select a player first"
        end

        State.KillLoop.TargetUsername = targetPlr.Name
        State.KillLoop.TargetDisplayName = resolveDisplayName(targetPlr)

        local minCount = Config.KillLoop.MinLoopCount or 1
        local maxCount = Config.KillLoop.MaxLoopCount or 99
        State.KillLoop.LoopCount = math.clamp(
            math.floor((State.KillLoop.LoopCount or Config.KillLoop.DefaultLoopCount or 5) + 0.5),
            minCount,
            maxCount
        )

        State.KillLoop.CompletedKills = 0
        State.KillLoop.Phase = "ENGAGING"
        State.KillLoop.PauseDeadline = 0
        State.KillLoop.RespawnWaitDeadline = 0
        State.KillLoop.ActiveToolName = nil
        State.KillLoop.HKillMode = isHKillEnabled()

        LastDeadCharacter = nil
        RespawnSeenChar = nil
        RespawnReadyAt = 0
        LastToolWarnTime = 0
        LastStatusUpdateTime = 0
        LastUiSyncTime = 0

        local _, _, targetHum = getTargetAliveParts(targetPlr)
        State.KillLoop.TargetHpPercent = Helpers.GetPlayerHealthPercent(targetHum)

        bindTargetCharacterAdded(targetPlr)
        return true, nil
    end

    Core.IsKillLoopMidAction = function(root)
        if not Helpers.IsSessionValid() or root == nil then
            return false
        end
        return Helpers.GetTaskFlag("KillLoop") and State.ActiveKillLoopContext ~= nil
    end

    Core.CleanupKillLoopCombat = function()
        Helpers.SetTransientConnection("KillLoopRenderStepped", nil)

        local ctx = State.ActiveKillLoopContext
        State.ActiveKillLoopContext = nil

        if ctx then
            if ctx.humanoid and ctx.humanoid.Parent then
                local nextAutoRotate = true
                if ctx.origAutoRotate ~= nil then
                    nextAutoRotate = ctx.origAutoRotate
                end
                pcall(setAutoRotate, ctx.humanoid, nextAutoRotate)
            end

            local cam = Helpers.GetCamera()
            if cam and ctx.origCamType ~= nil then
                pcall(setCameraType, cam, ctx.origCamType)
            end

            if ctx.origMouseBehavior ~= nil then
                pcall(setMouseBehavior, ctx.origMouseBehavior)
            end

            if ctx.tRoot and ctx.tRoot.Parent and ctx.origSize ~= nil and ctx.origTrans ~= nil then
                pcall(setTargetHitbox, ctx.tRoot, ctx.origSize, ctx.origTrans)
            end

            if ctx.tool and ctx.tool.Parent then
                pcall(ctx.tool.Deactivate, ctx.tool)
            end

            if ctx.rootPart and ctx.rootPart.Parent then
                pcall(zeroRootVelocity, ctx.rootPart)
            end
        end

        if State.ActiveTween == nil and State.ActiveExecuteContext == nil then
            State.IsMoving = false
            if type(Core.RestoreNoclip) == "function" then
                pcall(Core.RestoreNoclip)
            end
        end
    end

    Core.CleanupKillLoop = function(fullReset)
        Core.CleanupKillLoopCombat()
        Helpers.SetTransientConnection("KillLoopTargetCharAdded", nil)

        LastDeadCharacter = nil
        RespawnSeenChar = nil
        RespawnReadyAt = 0
        LastToolWarnTime = 0
        LastStatusUpdateTime = 0
        LastUiSyncTime = 0

        State.KillLoop.PauseDeadline = 0
        State.KillLoop.RespawnWaitDeadline = 0
        State.KillLoop.ActiveToolName = nil

        if fullReset == true then
            KillLoopInitialized = false
            clearTargetSelection()
            State.KillLoop.CompletedKills = 0
            State.KillLoop.HKillMode = false
            State.KillLoop.Phase = "IDLE"
            table.clear(State.KillLoop.Players)
            table.clear(RuntimeCache.KillLoopToolParts)
        elseif not IsStopping then
            State.KillLoop.Phase = "IDLE"
        end
    end

    Core.StopKillLoop = function(reasonMsg, isCompleted)
        if IsStopping then
            return
        end
        IsStopping = true

        local okStop, errStop = pcall(function()
            State.KillLoop.Phase = (isCompleted == true) and "COMPLETED" or "STOPPED"
            Core.CleanupKillLoop(false)

            if Helpers.GetTaskFlag("KillLoop") then
                if type(Core.SetTaskEnabled) == "function" then
                    Core.SetTaskEnabled("KillLoop", false)
                else
                    Helpers.SetTaskFlag("KillLoop", false)
                end
            end

            if type(reasonMsg) == "string" and reasonMsg ~= "" then
                Helpers.SetStatus(reasonMsg)
            end

            safeSyncKillLoopState()
            safeSyncToggles()
        end)

        IsStopping = false
        if not okStop then
            warn("[KillLoop] StopKillLoop error: " .. tostring(errStop))
        end
    end

    Core.CheckAndKillLoop = function()
        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
            return false
        end

        local targetPlr = Helpers.GetPlayerByUserId(State.KillLoop.TargetUserId)
        if not targetPlr then
            Core.StopKillLoop("Target left server", false)
            return false
        end

        if State.KillLoop.CompletedKills >= State.KillLoop.LoopCount then
            Core.StopKillLoop(
                "Kill Loop completed (" .. tostring(State.KillLoop.CompletedKills) .. "/" .. tostring(State.KillLoop.LoopCount) .. ")",
                true
            )
            return false
        end

        -- Non-blocking RESPAWN_WAIT (3.0s) ve WAITING_RESPAWN (30.0s) fazları
        if State.KillLoop.Phase == "RESPAWN_WAIT" or State.KillLoop.Phase == "WAITING_RESPAWN" then
            local now = os.clock()
            local liveChar, liveRoot, liveHum = getTargetAliveParts(targetPlr)

            if liveChar and liveRoot and liveHum and liveChar ~= LastDeadCharacter then
                if RespawnSeenChar ~= liveChar then
                    RespawnSeenChar = liveChar
                    RespawnReadyAt = now + (Constants.KillLoopSettings.RespawnSettleDelay or 0.25)
                end

                local nextHp = Helpers.GetPlayerHealthPercent(liveHum)
                if State.KillLoop.TargetHpPercent ~= nextHp then
                    State.KillLoop.TargetHpPercent = nextHp
                    safeSyncKillLoopState()
                end

                local pauseDone = (State.KillLoop.Phase ~= "RESPAWN_WAIT")
                    or (now >= State.KillLoop.PauseDeadline)

                if pauseDone and now >= RespawnReadyAt then
                    State.KillLoop.Phase = "ENGAGING"
                    State.KillLoop.PauseDeadline = 0
                    State.KillLoop.RespawnWaitDeadline = 0
                    RespawnSeenChar = nil
                    RespawnReadyAt = 0
                    safeSyncKillLoopState()
                    return true
                end

                local remPause = math.max(
                    0,
                    (State.KillLoop.Phase == "RESPAWN_WAIT") and (State.KillLoop.PauseDeadline - now) or 0,
                    RespawnReadyAt - now
                )
                setThrottledStatus(
                    string.format(
                        "Kill Loop (%d/%d): Respawn pause %.1fs",
                        State.KillLoop.CompletedKills,
                        State.KillLoop.LoopCount,
                        remPause
                    ),
                    false
                )
                if (now - LastUiSyncTime) >= (Constants.KillLoopSettings.StatusThrottle or 0.25) then
                    LastUiSyncTime = now
                    safeSyncKillLoopState()
                end
                return false
            end

            if State.KillLoop.TargetHpPercent ~= 0 then
                State.KillLoop.TargetHpPercent = 0
                safeSyncKillLoopState()
            end

            if State.KillLoop.Phase == "RESPAWN_WAIT" and now >= State.KillLoop.PauseDeadline then
                State.KillLoop.Phase = "WAITING_RESPAWN"
                safeSyncKillLoopState()
            end

            if State.KillLoop.RespawnWaitDeadline > 0 and now >= State.KillLoop.RespawnWaitDeadline then
                Core.StopKillLoop("Kill Loop stopped: Respawn timeout", false)
                return false
            end

            local remWait = 0
            local phaseLabel = "Waiting respawn"
            if State.KillLoop.Phase == "RESPAWN_WAIT" then
                remWait = math.max(0, State.KillLoop.PauseDeadline - now)
                phaseLabel = "Respawn pause"
            else
                remWait = math.max(0, State.KillLoop.RespawnWaitDeadline - now)
            end

            setThrottledStatus(
                string.format(
                    "Kill Loop (%d/%d): %s %.1fs",
                    State.KillLoop.CompletedKills,
                    State.KillLoop.LoopCount,
                    phaseLabel,
                    remWait
                ),
                false
            )
            if (now - LastUiSyncTime) >= (Constants.KillLoopSettings.StatusThrottle or 0.25) then
                LastUiSyncTime = now
                safeSyncKillLoopState()
            end
            return false
        end

        if State.KillLoop.Phase ~= "ENGAGING" then
            State.KillLoop.Phase = "ENGAGING"
            safeSyncKillLoopState()
        end

        local myInitChar, myInitRoot, myInitHum = Helpers.GetCharacterParts()
        if not myInitChar or not myInitRoot or not myInitHum then
            return false
        end

        local targetChar, tRoot, targetHum = getTargetAliveParts(targetPlr)
        if not targetChar or not tRoot or not targetHum then
            local nowWait = os.clock()
            local rawChar = targetPlr.Character
            local rawHum = (rawChar and rawChar.Parent) and rawChar:FindFirstChildOfClass("Humanoid") or nil
            if rawChar ~= nil and rawHum ~= nil and isTargetCharacterDead(targetPlr, rawChar, rawHum) then
                LastDeadCharacter = rawChar
            end
            RespawnSeenChar = nil
            RespawnReadyAt = 0
            State.KillLoop.TargetHpPercent = 0
            State.KillLoop.Phase = "WAITING_RESPAWN"
            State.KillLoop.PauseDeadline = 0
            State.KillLoop.RespawnWaitDeadline = nowWait + (Config.KillLoop.MaxRespawnWaitSeconds or 30.0)
            setThrottledStatus(
                string.format(
                    "Kill Loop (%d/%d): Waiting for target spawn...",
                    State.KillLoop.CompletedKills,
                    State.KillLoop.LoopCount
                ),
                true
            )
            safeSyncKillLoopState()
            return false
        end

        if not Helpers.IsSafePos(tRoot.Position, myInitRoot.Position) then
            setThrottledStatus("Kill Loop: Target in unsafe position", false)
            return false
        end

        local initHp = Helpers.GetPlayerHealthPercent(targetHum)
        if State.KillLoop.TargetHpPercent ~= initHp then
            State.KillLoop.TargetHpPercent = initHp
            safeSyncKillLoopState()
        end

        local hkillActive = isHKillEnabled()
        local tool = nil
        if hkillActive then
            if type(Core.EquipHKillTool) == "function" then
                local okEquip, resTool = pcall(Core.EquipHKillTool)
                if okEquip then
                    tool = resTool
                end
            elseif type(Core.EquipWeapon) == "function" then
                local okEquip, resTool = pcall(Core.EquipWeapon)
                if okEquip then
                    tool = resTool
                end
            end
        elseif type(Core.EquipWeapon) == "function" then
            local okEquip, resTool = pcall(Core.EquipWeapon)
            if okEquip then
                tool = resTool
            end
        end

        if not tool or typeof(tool) ~= "Instance" or not tool:IsA("Tool") then
            State.KillLoop.ActiveToolName = nil
            local nowWarn = os.clock()
            if (nowWarn - LastToolWarnTime) >= 0.5 then
                LastToolWarnTime = nowWarn
                if hkillActive then
                    Helpers.SetStatus("HKill: Combat tool not found")
                else
                    Helpers.SetStatus("Kill Loop: Weapon not found")
                end
                safeSyncKillLoopState()
            end
            return false
        end

        if tool.Parent ~= myInitChar then
            local equipped, waitReason = Helpers.WaitUntil(function(liveChar)
                if targetPlr.Parent ~= Services.Players
                    or State.KillLoop.TargetUserId ~= targetPlr.UserId
                    or isTargetCharacterDead(targetPlr, targetChar, targetHum)
                then
                    return true
                end
                return tool.Parent == liveChar
            end, Constants.KillLoopSettings.EquipMaxWait or 0.45, Constants.Timing.PollFast, "KillLoop")

            if waitReason == "aborted" or not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
                return false
            end
            if targetPlr.Parent ~= Services.Players then
                Core.StopKillLoop("Target left server", false)
                return false
            end
            if State.KillLoop.TargetUserId ~= targetPlr.UserId then
                return false
            end

            if not equipped or tool.Parent ~= Services.LocalPlayer.Character then
                local retryChar, _, retryHum = Helpers.GetCharacterParts()
                if retryChar and retryHum and tool.Parent ~= retryChar and tool.Parent ~= nil then
                    pcall(equipToolSafe, retryHum, tool)
                    Helpers.WaitUntil(function(liveChar)
                        return targetPlr.Parent ~= Services.Players or tool.Parent == liveChar
                    end, 0.15, Constants.Timing.PollFast, "KillLoop")
                end
            end
        end

        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
            return false
        end
        if targetPlr.Parent ~= Services.Players then
            Core.StopKillLoop("Target left server", false)
            return false
        end
        if State.KillLoop.TargetUserId ~= targetPlr.UserId then
            return false
        end

        local myChar, rootPart, humanoid = Helpers.GetCharacterParts()
        if not myChar or not rootPart or not humanoid then
            return false
        end
        if tool.Parent ~= myChar then
            return false
        end

        targetChar, tRoot, targetHum = getTargetAliveParts(targetPlr)
        if not targetChar or not tRoot or not targetHum then
            return false
        end

        State.KillLoop.ActiveToolName = tool.Name

        if State.ActiveExecuteContext ~= nil and type(Core.CleanupExecute) == "function" then
            pcall(Core.CleanupExecute)
        end
        if (State.ActiveTween ~= nil or State.ActiveMoveRoot ~= nil) and type(Core.CancelMovement) == "function" then
            pcall(Core.CancelMovement)
        end

        local approachDist = Config.KillLoop.ApproachDistance or 35.0
        local distToTarget = (rootPart.Position - tRoot.Position).Magnitude
        if distToTarget > approachDist and type(Core.MoveToPosition) == "function" then
            setThrottledStatus(
                string.format(
                    "%s (%d/%d): Approaching %s",
                    hkillActive and "HKill" or "Kill Loop",
                    State.KillLoop.CompletedKills,
                    State.KillLoop.LoopCount,
                    State.KillLoop.TargetDisplayName or targetPlr.Name
                ),
                false
            )
            Core.MoveToPosition(tRoot.Position, 1.35, "KillLoop")

            if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
                return false
            end
            if targetPlr.Parent ~= Services.Players then
                Core.StopKillLoop("Target left server", false)
                return false
            end
            if State.KillLoop.TargetUserId ~= targetPlr.UserId then
                return false
            end

            myChar, rootPart, humanoid = Helpers.GetCharacterParts()
            if not myChar or not rootPart or not humanoid then
                return false
            end

            targetChar, tRoot, targetHum = getTargetAliveParts(targetPlr)
            if not targetChar or not tRoot or not targetHum then
                return false
            end

            if tool.Parent ~= myChar then
                if tool.Parent ~= nil then
                    pcall(equipToolSafe, humanoid, tool)
                    Helpers.WaitUntil(function(liveChar)
                        return targetPlr.Parent ~= Services.Players or tool.Parent == liveChar
                    end, 0.2, Constants.Timing.PollFast, "KillLoop")
                end
                if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
                    return false
                end
                if targetPlr.Parent ~= Services.Players then
                    Core.StopKillLoop("Target left server", false)
                    return false
                end
                myChar, rootPart, humanoid = Helpers.GetCharacterParts()
                if not myChar or not rootPart or not humanoid or tool.Parent ~= myChar then
                    return false
                end
                targetChar, tRoot, targetHum = getTargetAliveParts(targetPlr)
                if not targetChar or not tRoot or not targetHum then
                    return false
                end
            end
        end

        if type(Core.EnsureUnsit) == "function"
            and not Core.EnsureUnsit(humanoid, myChar, rootPart, "KillLoop")
        then
            return false
        end

        if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
            return false
        end
        if targetPlr.Parent ~= Services.Players then
            Core.StopKillLoop("Target left server", false)
            return false
        end
        if State.KillLoop.TargetUserId ~= targetPlr.UserId then
            return false
        end

        myChar, rootPart, humanoid = Helpers.GetCharacterParts()
        if not myChar or not rootPart or not humanoid or tool.Parent ~= myChar then
            return false
        end

        targetChar, tRoot, targetHum = getTargetAliveParts(targetPlr)
        if not targetChar or not tRoot or not targetHum then
            return false
        end
        if not Helpers.IsSafePos(tRoot.Position, rootPart.Position) then
            return false
        end

        if State.ActiveExecuteContext ~= nil and type(Core.CleanupExecute) == "function" then
            pcall(Core.CleanupExecute)
        end
        if State.ActiveKillLoopContext ~= nil then
            Core.CleanupKillLoopCombat()
        end

        if hkillActive then
            getToolTouchParts(tool)
        end

        local cam = Helpers.GetCamera()
        local origAutoRotate = humanoid.AutoRotate
        local origSize = tRoot.Size
        local origTrans = tRoot.Transparency
        local origCamType = cam and cam.CameraType or Enum.CameraType.Custom
        local origMouseBehavior = Services.UserInputService.MouseBehavior

        local killCtx = {
            humanoid = humanoid,
            rootPart = rootPart,
            origAutoRotate = origAutoRotate,
            origCamType = origCamType,
            origMouseBehavior = origMouseBehavior,
            tRoot = tRoot,
            origSize = origSize,
            origTrans = origTrans,
            tool = tool,
            targetPlr = targetPlr,
            targetChar = targetChar,
            targetHum = targetHum,
        }
        State.ActiveKillLoopContext = killCtx
        State.IsMoving = true

        local standDist = hkillActive
            and (Config.KillLoop.HKillStandDistance or 2.6)
            or (Config.KillLoop.StandardStandDistance or 8.0)
        local fallbackStandOffset = Vector3.new(0, 0, standDist)
        local hitboxSize = Constants.KillLoopSettings.HitboxExpandSize or Vector3.new(5, 5, 5)
        local velLead = hkillActive and 0.06 or 0.08

        pcall(setAutoRotate, humanoid, false)
        pcall(setTargetHitbox, tRoot, hitboxSize, 1)
        local liveInitCam = Helpers.GetCamera()
        if liveInitCam then
            pcall(setCameraType, liveInitCam, Enum.CameraType.Scriptable)
        end
        pcall(setMouseBehavior, Enum.MouseBehavior.LockCenter)

        Helpers.SetTransientConnection("KillLoopRenderStepped", Services.RunService.RenderStepped:Connect(function()
            if State.ActiveKillLoopContext ~= killCtx then
                return
            end
            if not Helpers.IsSessionValid() or not Helpers.GetTaskFlag("KillLoop") then
                return
            end
            if Services.LocalPlayer.Character ~= myChar
                or not myChar.Parent
                or not rootPart.Parent
                or not humanoid.Parent
                or humanoid.Health <= 0
                or tool.Parent ~= myChar
            then
                return
            end
            if targetPlr.Parent ~= Services.Players
                or targetPlr.Character ~= targetChar
                or not targetChar.Parent
                or not tRoot.Parent
                or not targetHum.Parent
                or targetHum.Health <= 0
            then
                return
            end

            local velocity = tRoot.AssemblyLinearVelocity
            local vx, vy, vz = velocity.X, velocity.Y, velocity.Z
            if vx ~= vx or vy ~= vy or vz ~= vz
                or math.abs(vx) == math.huge
                or math.abs(vy) == math.huge
                or math.abs(vz) == math.huge
            then
                velocity = Vector3.zero
            else
                local speed = velocity.Magnitude
                if speed > MAX_TARGET_VELOCITY then
                    velocity = velocity.Unit * MAX_TARGET_VELOCITY
                end
            end

            local aimPos = tRoot.Position + (velocity * velLead)
            local forwardDir = tRoot.CFrame.LookVector
            local flatDir = Vector3.new(forwardDir.X, 0, forwardDir.Z)
            local standOffset = flatDir.Magnitude > 0.05 and (-flatDir.Unit * standDist) or fallbackStandOffset
            local standPos = Vector3.new(aimPos.X + standOffset.X, aimPos.Y, aimPos.Z + standOffset.Z)
            if not ((standPos - aimPos).Magnitude > 0.1) then
                standPos = aimPos + fallbackStandOffset
            end

            if not Helpers.IsSafePos(aimPos, rootPart.Position)
                or not Helpers.IsSafePos(standPos, rootPart.Position)
            then
                return
            end

            pcall(applyAimFrame, rootPart, standPos, aimPos)
        end))

        Services.RunService.RenderStepped:Wait()

        local engageStart = os.clock()
        local lastHpDropTime = engageStart
        local lastObservedHp = targetHum.Health
        local attackStep = hkillActive
            and (Constants.KillLoopSettings.HKillAttackStep or 0.06)
            or (Constants.KillLoopSettings.AttackStep or 0.03)
        local stallTimeout = Constants.KillLoopSettings.StallTimeout or 6.0
        local engagementTimeout = Constants.KillLoopSettings.EngagementTimeout or 18.0
        local targetLeft = false
        local targetDied = false
        local modePrefix = hkillActive and "HKill" or "Kill Loop"
        local targetLabel = State.KillLoop.TargetDisplayName or targetPlr.Name

        while Helpers.IsSessionValid()
            and Helpers.GetTaskFlag("KillLoop")
            and State.ActiveKillLoopContext == killCtx
            and State.KillLoop.TargetUserId == targetPlr.UserId
            and isHKillEnabled() == hkillActive
            and Services.LocalPlayer.Character == myChar
            and myChar.Parent
            and rootPart.Parent
            and humanoid.Parent
            and humanoid.Health > 0
            and tool.Parent == myChar
        do
            if targetPlr.Parent ~= Services.Players then
                targetLeft = true
                break
            end

            if isTargetCharacterDead(targetPlr, targetChar, targetHum) then
                targetDied = true
                break
            end

            if not tRoot.Parent or not Helpers.IsSafePos(tRoot.Position, rootPart.Position) then
                break
            end

            local curHealth = targetHum.Health
            local curHpPct = Helpers.GetPlayerHealthPercent(targetHum)
            if State.KillLoop.TargetHpPercent ~= curHpPct then
                State.KillLoop.TargetHpPercent = curHpPct
                safeSyncKillLoopState()
            end

            local loopNow = os.clock()
            if type(curHealth) == "number" and curHealth == curHealth then
                if curHealth < (lastObservedHp - 0.05) then
                    lastObservedHp = curHealth
                    lastHpDropTime = loopNow
                elseif curHealth > lastObservedHp then
                    lastObservedHp = curHealth
                end
            end

            if (loopNow - lastHpDropTime) >= stallTimeout
                or (loopNow - engageStart) >= engagementTimeout
            then
                break
            end

            setThrottledStatus(
                string.format(
                    "%s (%d/%d): %s (%d%%)",
                    modePrefix,
                    State.KillLoop.CompletedKills,
                    State.KillLoop.LoopCount,
                    targetLabel,
                    curHpPct
                ),
                false
            )

            State.IsMoving = true
            pcall(tool.Activate, tool)
            if hkillActive then
                applyHKillTouchStrike(tool, targetChar, tRoot)
            end

            task.wait(attackStep)
        end

        if State.ActiveKillLoopContext == killCtx then
            Core.CleanupKillLoopCombat()
        end

        if not Helpers.IsSessionValid() then
            return false
        end

        if targetLeft or targetPlr.Parent ~= Services.Players then
            if Helpers.GetTaskFlag("KillLoop") then
                Core.StopKillLoop("Target left server", false)
            end
            return false
        end

        if not targetDied and isTargetCharacterDead(targetPlr, targetChar, targetHum) then
            targetDied = true
        end

        if targetDied
            and Helpers.GetTaskFlag("KillLoop")
            and State.KillLoop.TargetUserId == targetPlr.UserId
        then
            return recordKillAndAdvance(targetChar)
        end

        return false
    end
end

-- ============================================================================
-- [MODULE: 02g_orchestrator.lua]
-- ============================================================================
-- ============================================================================
-- 02g_orchestrator.lua: Merkezi AI Orchestrator, UI Callback'leri ve Temizlik
-- ============================================================================
do
    local OrchState = {
        LockedTaskId = nil,
        LockStartTime = 0,
        LastWorkTime = 0,
        LastIdleTextTime = 0,
    }

    local function safeInCoffinRoom(root)
        if not root or type(Core.IsInCoffinRoom) ~= "function" then
            return false
        end
        local ok, inside = pcall(Core.IsInCoffinRoom, root)
        return ok and inside == true
    end

    local Tasks = {
        {
            id = "KillLoop",
            flagId = "KillLoop",
            name = "Görev 5 (Kill Loop)",
            basePriority = 110,
            maxStreak = 5,
            yieldDelay = 0.05,
            idleBackoff = 0.08,
            canBreakLock = true,
            nextAllowed = 0,
            streak = 0,
            lastRunTime = 0,
            errorCount = 0,
            quarantineUntil = 0,
            lockCooldownUntil = 0,
            isEnabled = function()
                return Helpers.GetTaskFlag("KillLoop") and type(Core.CheckAndKillLoop) == "function"
            end,
            isContextReady = function(_root)
                return true
            end,
            isLocked = function(root)
                if type(Core.IsKillLoopMidAction) ~= "function" then
                    return false
                end
                return Core.IsKillLoopMidAction(root) == true
            end,
            run = function()
                return Core.CheckAndKillLoop()
            end,
        },
        {
            id = "Execute",
            flagId = "Execute",
            name = "Görev 1 (İnfaz)",
            basePriority = 100,
            maxStreak = 3,
            yieldDelay = 0.20,
            idleBackoff = 0.06,
            canBreakLock = true,
            nextAllowed = 0,
            streak = 0,
            lastRunTime = 0,
            errorCount = 0,
            quarantineUntil = 0,
            lockCooldownUntil = 0,
            isEnabled = function()
                return Helpers.GetTaskFlag("Execute") and type(Core.CheckAndExecuteTargets) == "function"
            end,
            isContextReady = function(_root)
                return true
            end,
            isLocked = function(_root)
                return false
            end,
            run = function()
                return Core.CheckAndExecuteTargets()
            end,
        },
        {
            id = "Clean",
            flagId = "Clean",
            name = "Görev 2 (Temizlik)",
            basePriority = 84,
            maxStreak = 2,
            yieldDelay = 0.35,
            idleBackoff = 0.10,
            canBreakLock = false,
            nextAllowed = 0,
            streak = 0,
            lastRunTime = 0,
            errorCount = 0,
            quarantineUntil = 0,
            lockCooldownUntil = 0,
            isEnabled = function()
                return Helpers.GetTaskFlag("Clean") and type(Core.CheckAndCleanBodies) == "function"
            end,
            isContextReady = function(_root)
                return true
            end,
            isLocked = function(_root)
                return false
            end,
            run = function()
                return Core.CheckAndCleanBodies()
            end,
        },
        {
            id = "Kitchen",
            flagId = "Kitchen",
            name = "Görev 4 (Mutfak)",
            basePriority = 82,
            maxStreak = 2,
            yieldDelay = 0.30,
            idleBackoff = 0.12,
            canBreakLock = false,
            nextAllowed = 0,
            streak = 0,
            lastRunTime = 0,
            errorCount = 0,
            quarantineUntil = 0,
            lockCooldownUntil = 0,
            isEnabled = function()
                return Helpers.GetTaskFlag("Kitchen") and type(Core.CheckAndKitchenFarm) == "function"
            end,
            isContextReady = function(_root)
                return true
            end,
            isLocked = function(_root)
                return false
            end,
            run = function()
                return Core.CheckAndKitchenFarm()
            end,
        },
        {
            id = "Coffin",
            flagId = "Burn",
            name = "Görev 3 (Tabut)",
            basePriority = 80,
            maxStreak = 2,
            yieldDelay = 0.30,
            idleBackoff = 0.12,
            canBreakLock = false,
            nextAllowed = 0,
            streak = 0,
            lastRunTime = 0,
            errorCount = 0,
            quarantineUntil = 0,
            lockCooldownUntil = 0,
            isEnabled = function()
                return Helpers.GetTaskFlag("Burn") and type(Core.CheckAndBurnCoffins) == "function"
            end,
            isContextReady = function(root, inCoffinRoomHint)
                local inRoom = inCoffinRoomHint
                if inRoom == nil then
                    inRoom = safeInCoffinRoom(root)
                end
                if inRoom then
                    return true
                end
                local otherActive = Helpers.GetTaskFlag("Execute")
                    or Helpers.GetTaskFlag("Clean")
                    or Helpers.GetTaskFlag("Kitchen")
                    or Helpers.GetTaskFlag("KillLoop")
                return not otherActive
            end,
            isLocked = function(root)
                if type(Core.IsCoffinMidAction) ~= "function" then
                    return false
                end
                return Core.IsCoffinMidAction(root)
            end,
            run = function()
                return Core.CheckAndBurnCoffins()
            end,
        },
    }

    local function resetRuntimeCounters()
        local now = os.clock()
        OrchState.LockedTaskId = nil
        OrchState.LockStartTime = 0
        OrchState.LastWorkTime = now
        OrchState.LastIdleTextTime = 0
        for _, t in ipairs(Tasks) do
            t.nextAllowed = 0
            t.streak = 0
            t.lastRunTime = now
            t.errorCount = 0
            t.quarantineUntil = 0
            t.lockCooldownUntil = 0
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
            if t.id == id then
                return t
            end
        end
        return nil
    end

    local function getTaskByFlagId(flagId)
        for _, t in ipairs(Tasks) do
            if t.flagId == flagId then
                return t
            end
        end
        return nil
    end

    local function updateTaskLock(root, now)
        if OrchState.LockedTaskId then
            local lockedTask = getTaskById(OrchState.LockedTaskId)
            local expired = (now - OrchState.LockStartTime) > Config.Orchestrator.MaxLockDuration
            if not lockedTask
                or expired
                or not lockedTask.isEnabled()
                or now < lockedTask.quarantineUntil
                or not lockedTask.isLocked(root)
            then
                if lockedTask and expired then
                    lockedTask.lockCooldownUntil = now + math.max(lockedTask.yieldDelay * 4, 2.0)
                    lockedTask.nextAllowed = math.max(lockedTask.nextAllowed or 0, now + lockedTask.yieldDelay)
                end
                OrchState.LockedTaskId = nil
                OrchState.LockStartTime = 0
            end
        end

        if not OrchState.LockedTaskId then
            for _, t in ipairs(Tasks) do
                if t.isEnabled()
                    and now >= t.quarantineUntil
                    and now >= (t.lockCooldownUntil or 0)
                    and t.isLocked(root)
                then
                    OrchState.LockedTaskId = t.id
                    OrchState.LockStartTime = now
                    break
                end
            end
        end
    end

    local function pickBestTask(root, now)
        updateTaskLock(root, now)

        local cachedInRoom = nil
        local function getInCoffinRoom()
            if cachedInRoom == nil then
                cachedInRoom = safeInCoffinRoom(root)
            end
            return cachedInRoom
        end

        if OrchState.LockedTaskId then
            for _, t in ipairs(Tasks) do
                if t.canBreakLock
                    and t.isEnabled()
                    and now >= t.quarantineUntil
                    and now >= t.nextAllowed
                then
                    local inCoffinRoom = nil
                    if t.id == "Coffin" then
                        inCoffinRoom = getInCoffinRoom()
                    end
                    if t.isContextReady(root, inCoffinRoom) then
                        return t
                    end
                end
            end

            local lockedTask = getTaskById(OrchState.LockedTaskId)
            if lockedTask and lockedTask.isEnabled() and now >= lockedTask.quarantineUntil then
                if now >= lockedTask.nextAllowed then
                    return lockedTask
                end
                return nil
            end
        end

        local bestTask = nil
        local bestScore = -math.huge

        for _, t in ipairs(Tasks) do
            if t.isEnabled()
                and now >= t.quarantineUntil
                and now >= t.nextAllowed
            then
                local inCoffinRoom = nil
                if t.id == "Coffin" then
                    inCoffinRoom = getInCoffinRoom()
                end
                if t.isContextReady(root, inCoffinRoom) then
                    local score = t.basePriority

                    if t.id == "Coffin" and inCoffinRoom then
                        score = score + 15
                    end

                    local waitBonus = math.min((now - t.lastRunTime) * 4, 24)
                    score = score + waitBonus

                    score = score - (t.streak * 12)

                    if score > bestScore then
                        bestScore = score
                        bestTask = t
                    end
                end
            end
        end

        return bestTask
    end

    local function executeTask(taskObj)
        local ok, didWork = pcall(taskObj.run)
        local finishTime = os.clock()
        taskObj.lastRunTime = finishTime

        if not ok then
            taskObj.errorCount = taskObj.errorCount + 1
            taskObj.streak = 0
            local quarantine = math.min(Config.Orchestrator.ErrorQuarantine * taskObj.errorCount, 15)
            taskObj.quarantineUntil = finishTime + quarantine
            if OrchState.LockedTaskId == taskObj.id then
                OrchState.LockedTaskId = nil
                OrchState.LockStartTime = 0
            end
            if type(Core.CancelMovement) == "function" then
                pcall(Core.CancelMovement)
            end
            if taskObj.id == "Execute" and type(Core.CleanupExecute) == "function" then
                pcall(Core.CleanupExecute)
            elseif taskObj.id == "KillLoop" and type(Core.CleanupKillLoopCombat) == "function" then
                pcall(Core.CleanupKillLoopCombat)
            end
            warn(string.format("[AI Orchestrator] %s error (%d): %s", taskObj.name, taskObj.errorCount, tostring(didWork)))
            return false
        end

        taskObj.errorCount = 0

        local _, freshRoot = Helpers.GetAliveRoot()

        if didWork then
            OrchState.LastWorkTime = finishTime
            for _, other in ipairs(Tasks) do
                if other ~= taskObj then
                    other.streak = 0
                end
            end

            taskObj.streak = taskObj.streak + 1

            local multiEnabled = countEnabledTasks() > 1
            local isStillLocked = freshRoot ~= nil and taskObj.isLocked(freshRoot)
            if multiEnabled and not isStillLocked and taskObj.streak >= taskObj.maxStreak then
                taskObj.nextAllowed = finishTime + taskObj.yieldDelay
                taskObj.streak = 0
            else
                taskObj.nextAllowed = 0
            end
            return true
        else
            taskObj.streak = 0
            local backoff = taskObj.idleBackoff
            if taskObj.id == "Coffin" and not safeInCoffinRoom(freshRoot) then
                backoff = 0.85
            end
            taskObj.nextAllowed = finishTime + backoff
            return false
        end
    end

    Core.StartGuardLogicLoop = function()
        if State.MainLoopRunning or not Helpers.IsSessionValid() then
            return
        end
        State.MainLoopRunning = true

        local myToken = {}
        State.OrchestratorToken = myToken
        RuntimeCache.Env._AIOrchestratorToken = myToken
        resetRuntimeCounters()
        local lastTaskId = nil

        while Helpers.IsSessionValid()
            and Helpers.HasAnyTaskEnabled()
            and State.OrchestratorToken == myToken
            and RuntimeCache.Env._AIOrchestratorToken == myToken
        do
            local _, root = Helpers.GetAliveRoot()
            if not root then
                OrchState.LockedTaskId = nil
                task.wait(Config.Orchestrator.DeadTick)
            else
                local now = os.clock()
                local chosen = pickBestTask(root, now)

                if chosen then
                    lastTaskId = chosen.id
                    local didWork = executeTask(chosen)
                    if didWork then
                        task.wait(Config.Orchestrator.ActiveTick)
                    else
                        task.wait(Config.Orchestrator.SwitchTick)
                    end
                else
                    if (now - OrchState.LastWorkTime) >= Config.Orchestrator.IdleStatusDelay
                        and (now - OrchState.LastIdleTextTime) >= 1.5
                    then
                        OrchState.LastIdleTextTime = now
                        if not Helpers.GetTaskFlag("Kitchen")
                            and not Helpers.GetTaskFlag("Burn")
                            and not Helpers.GetTaskFlag("KillLoop")
                        then
                            Helpers.SetStatus("Waiting...")
                        end
                    end
                    task.wait(Config.Orchestrator.IdleTick)
                end
            end
        end

        if State.OrchestratorToken == myToken then
            State.MainLoopRunning = false
            State.OrchestratorToken = nil
            if RuntimeCache.Env._AIOrchestratorToken == myToken then
                RuntimeCache.Env._AIOrchestratorToken = nil
            end
            if Helpers.IsSessionValid() then
                if Helpers.HasAnyTaskEnabled() then
                    Core.TriggerLoop()
                else
                    if type(Core.CancelMovement) == "function" then
                        pcall(Core.CancelMovement)
                    end
                    if type(Core.CleanupExecute) == "function" then
                        pcall(Core.CleanupExecute)
                    end
                    if type(Core.CleanupKillLoopCombat) == "function" then
                        pcall(Core.CleanupKillLoopCombat)
                    end
                    if type(UI.SyncToggles) == "function" then
                        pcall(UI.SyncToggles)
                    end
                    local keepKillLoopStatus = (lastTaskId == nil or lastTaskId == "KillLoop")
                        and (State.KillLoop.Phase == "COMPLETED" or State.KillLoop.Phase == "STOPPED")
                    if not keepKillLoopStatus then
                        Helpers.SetStatus("Stopped")
                    end
                end
            end
        end
    end

    Core.TriggerLoop = function()
        if Helpers.IsSessionValid() and not State.MainLoopRunning and Helpers.HasAnyTaskEnabled() then
            task.spawn(Core.StartGuardLogicLoop)
        end
    end

    Core.SetTaskEnabled = function(taskId, enabled)
        if not Helpers.IsSessionValid() or Constants.TaskFlagMap[taskId] == nil then
            return false
        end

        local wantEnabled = enabled == true
        if taskId == "KillLoop" and wantEnabled then
            local prepOk = false
            local prepErr = nil
            if type(Core.PrepareKillLoopStart) == "function" then
                local okCall, resOk, resErr = pcall(Core.PrepareKillLoopStart)
                if okCall then
                    prepOk = resOk == true
                    prepErr = resErr
                end
            end
            if not prepOk then
                Helpers.SetTaskFlag("KillLoop", false)
                if type(prepErr) == "string" and prepErr ~= "" then
                    Helpers.SetStatus(prepErr)
                end
                if type(UI.SyncToggles) == "function" then
                    pcall(UI.SyncToggles)
                end
                if type(UI.SyncKillLoopState) == "function" then
                    pcall(UI.SyncKillLoopState)
                end
                return false
            end
        end

        local isEnabled = Helpers.SetTaskFlag(taskId, wantEnabled)
        local taskObj = getTaskByFlagId(taskId)

        if isEnabled then
            if taskId == "Burn" then
                if type(Core.ResetCoffinState) == "function" then
                    pcall(Core.ResetCoffinState, false)
                else
                    State.CoffinData.State = "PICKUP"
                end
            end
            if taskObj then
                taskObj.quarantineUntil = 0
                taskObj.errorCount = 0
                taskObj.nextAllowed = 0
                taskObj.lockCooldownUntil = 0
                taskObj.streak = 0
            end
        else
            if taskId == "Execute" then
                if type(Core.CleanupExecute) == "function" then
                    pcall(Core.CleanupExecute)
                end
            elseif taskId == "Clean" then
                if type(Core.ResetCleanState) == "function" then
                    pcall(Core.ResetCleanState)
                end
            elseif taskId == "Burn" then
                if type(Core.ResetCoffinState) == "function" then
                    pcall(Core.ResetCoffinState, false)
                end
            elseif taskId == "Kitchen" then
                if type(Core.ResetKitchenState) == "function" then
                    pcall(Core.ResetKitchenState, false)
                end
            elseif taskId == "KillLoop" then
                if type(Core.CleanupKillLoop) == "function" then
                    pcall(Core.CleanupKillLoop, false)
                end
            end
            if taskObj and OrchState.LockedTaskId == taskObj.id then
                OrchState.LockedTaskId = nil
                OrchState.LockStartTime = 0
            end
        end

        if type(UI.SyncToggles) == "function" then
            pcall(UI.SyncToggles)
        end
        if taskId == "KillLoop" and type(UI.SyncKillLoopState) == "function" then
            pcall(UI.SyncKillLoopState)
        end

        if isEnabled then
            Core.TriggerLoop()
        elseif not Helpers.HasAnyTaskEnabled() then
            if type(Core.CancelMovement) == "function" then
                pcall(Core.CancelMovement)
            end
            if type(Core.CleanupExecute) == "function" then
                pcall(Core.CleanupExecute)
            end
            if type(Core.CleanupKillLoopCombat) == "function" then
                pcall(Core.CleanupKillLoopCombat)
            end
        end

        return isEnabled
    end

    Core.ToggleTask = function(taskId)
        return Core.SetTaskEnabled(taskId, not Helpers.GetTaskFlag(taskId))
    end

    Core.GetTaskEnabled = function(taskId)
        return Helpers.GetTaskFlag(taskId)
    end

    Core.ToggleMovementMode = function()
        if Config.MovementMode == "Tween" then
            Config.MovementMode = "Teleport"
        else
            Config.MovementMode = "Tween"
        end

        if type(UI.SyncMovementMode) == "function" then
            pcall(UI.SyncMovementMode)
        end

        return Config.MovementMode
    end

    Core.GetMovementMode = function()
        return Config.MovementMode
    end

    local function bindCharacterDied(character)
        Helpers.SetTransientConnection("LocalHumanoidDied", nil)
        Helpers.SetTransientConnection("LocalHumanoidWait", nil)

        if not character or typeof(character) ~= "Instance" then
            return
        end

        local function attachHumanoid(humanoid)
            Helpers.SetTransientConnection("LocalHumanoidWait", nil)
            if not Helpers.IsSessionValid() then
                return
            end
            if humanoid.Health <= 0 then
                if Services.LocalPlayer.Character == character then
                    Core.OnCharacterRemoving()
                end
                return
            end
            Helpers.SetTransientConnection("LocalHumanoidDied", humanoid.Died:Connect(function()
                if Helpers.IsSessionValid() and Services.LocalPlayer.Character == character then
                    Core.OnCharacterRemoving()
                end
            end))
        end

        local existingHumanoid = character:FindFirstChildOfClass("Humanoid")
        if existingHumanoid then
            attachHumanoid(existingHumanoid)
        else
            Helpers.SetTransientConnection("LocalHumanoidWait", character.ChildAdded:Connect(function(child)
                if not Helpers.IsSessionValid() or Services.LocalPlayer.Character ~= character then
                    Helpers.SetTransientConnection("LocalHumanoidWait", nil)
                    return
                end
                if child and child:IsA("Humanoid") then
                    attachHumanoid(child)
                end
            end))
        end
    end

    Core.OnCharacterRemoving = function()
        if not Helpers.IsSessionValid() then
            return
        end

        Helpers.SetTransientConnection("LocalHumanoidDied", nil)
        Helpers.SetTransientConnection("LocalHumanoidWait", nil)

        if type(Core.CleanupExecute) == "function" then
            pcall(Core.CleanupExecute)
        end
        if type(Core.CleanupKillLoopCombat) == "function" then
            pcall(Core.CleanupKillLoopCombat)
        end
        if type(Core.CancelMovement) == "function" then
            pcall(Core.CancelMovement)
        end
        if type(Core.BindCharacterNoclipCache) == "function" then
            pcall(Core.BindCharacterNoclipCache, nil)
        end
        if type(Core.ResetPromptRuntimeCache) == "function" then
            pcall(Core.ResetPromptRuntimeCache)
        end
        if type(Core.ResetCleanState) == "function" then
            pcall(Core.ResetCleanState)
        end
        if type(Core.ResetCoffinState) == "function" then
            pcall(Core.ResetCoffinState, false)
        end
        if type(Core.ResetKitchenState) == "function" then
            pcall(Core.ResetKitchenState, false)
        end

        OrchState.LockedTaskId = nil
        OrchState.LockStartTime = 0
    end

    Core.OnCharacterAdded = function(character)
        if not Helpers.IsSessionValid() then
            return
        end

        if type(Core.CleanupExecute) == "function" then
            pcall(Core.CleanupExecute)
        end
        if type(Core.CleanupKillLoopCombat) == "function" then
            pcall(Core.CleanupKillLoopCombat)
        end
        if type(Core.CancelMovement) == "function" then
            pcall(Core.CancelMovement)
        end
        if type(Core.BindCharacterNoclipCache) == "function" then
            pcall(Core.BindCharacterNoclipCache, character)
        end
        if type(Core.ResetPromptRuntimeCache) == "function" then
            pcall(Core.ResetPromptRuntimeCache)
        end
        if type(Core.ResetCleanState) == "function" then
            pcall(Core.ResetCleanState)
        end
        if type(Core.ResetCoffinState) == "function" then
            pcall(Core.ResetCoffinState, false)
        end
        if type(Core.ResetKitchenState) == "function" then
            pcall(Core.ResetKitchenState, false)
        end

        OrchState.LockedTaskId = nil
        OrchState.LockStartTime = 0

        bindCharacterDied(character)
    end

    Core.Cleanup = function()
        if State.IsDisposed then
            return
        end
        State.IsDisposed = true
        State.SessionToken = nil
        State.OrchestratorToken = nil
        State.MainLoopRunning = false
        RuntimeCache.Env._AIOrchestratorToken = nil
        OrchState.LockedTaskId = nil
        OrchState.LockStartTime = 0

        Helpers.SetTaskFlag("Execute", false)
        Helpers.SetTaskFlag("Clean", false)
        Helpers.SetTaskFlag("Burn", false)
        Helpers.SetTaskFlag("Kitchen", false)
        Helpers.SetTaskFlag("KillLoop", false)
        RuntimeCache.Env.AutoKillLoopHKill = false

        if type(Core.CleanupExecute) == "function" then
            pcall(Core.CleanupExecute)
        end
        if type(Core.CleanupKillLoop) == "function" then
            pcall(Core.CleanupKillLoop, true)
        end
        if type(Core.CancelMovement) == "function" then
            pcall(Core.CancelMovement)
        end
        if type(Core.RestoreNoclip) == "function" then
            pcall(Core.RestoreNoclip)
        end
        if type(Core.ResetPromptRuntimeCache) == "function" then
            pcall(Core.ResetPromptRuntimeCache)
        end
        if type(Core.CleanupPlayerIndicatorCache) == "function" then
            pcall(Core.CleanupPlayerIndicatorCache)
        end
        if type(Core.ResetCleanState) == "function" then
            pcall(Core.ResetCleanState)
        end
        if type(Core.ResetCoffinState) == "function" then
            pcall(Core.ResetCoffinState, true)
        end
        if type(Core.ResetKitchenState) == "function" then
            pcall(Core.ResetKitchenState, true)
        end

        Helpers.DisconnectAllConnections()

        table.clear(RuntimeCache.PromptCache)
        table.clear(RuntimeCache.OvenEffectCache)
        table.clear(RuntimeCache.CharacterParts)
        table.clear(RuntimeCache.NoclipSaved)
        table.clear(RuntimeCache.PlayerIndicators)
        table.clear(RuntimeCache.NormalizedCache)
        table.clear(RuntimeCache.KillLoopToolParts)

        if type(UI.Destroy) == "function" then
            pcall(UI.Destroy)
        end
        State.UIMounted = false

        if RuntimeCache.Env.GuardCleanup == Core.Cleanup
            or RuntimeCache.Env.GuardCleanup == RuntimeCache.EarlyCleanupFn
        then
            RuntimeCache.Env.GuardCleanup = nil
        end
        RuntimeCache.EarlyCleanupFn = nil
    end
end

-- ============================================================================
-- [MODULE: 03_ui.lua]
-- ============================================================================
-- ============================================================================
-- SGX Guard V3.8 | Arayüz Modülü (PC & Mobil Uyumlu, 2 Sekmeli)
-- Yalnızca görsel arayüz, giriş/sürükleme ve Core/State/Helpers köprüsü içerir.
-- ============================================================================

do
    local Layout = {
        DefaultGuiName = "SGX_Guard_V3_8_UI",
        LegacyGuiPrefix = "SGX_Guard_V3.8_",
        BaseWidth = 340,
        BaseHeight = 410,
        MinScale = 0.58,
        MaxScale = 1,
        ViewportMargin = 24,
        DragThresholdMouse = 6,
        DragThresholdTouch = 14,
        ButtonTweenInfo = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        TabTasks = "Tasks",
        TabKillLoop = "KillLoop",
    }

    local Palette = {
        Bg = Color3.fromRGB(20, 22, 28),
        TopBar = Color3.fromRGB(0, 180, 80),
        Close = Color3.fromRGB(150, 30, 50),
        StatusBg = Color3.fromRGB(28, 31, 40),
        StatusText = Color3.fromRGB(255, 205, 85),
        FloatBg = Color3.fromRGB(30, 33, 42),
        FloatAccent = Color3.fromRGB(0, 255, 100),
        ToggleOn = Color3.fromRGB(46, 170, 95),
        ToggleOff = Color3.fromRGB(180, 50, 60),
        HKillOn = Color3.fromRGB(215, 115, 35),
        HKillOff = Color3.fromRGB(45, 50, 64),
        ModeBg = Color3.fromRGB(45, 50, 64),
        ModeText = Color3.fromRGB(230, 235, 245),
        HintBg = Color3.fromRGB(25, 28, 36),
        HintText = Color3.fromRGB(150, 158, 175),
        TabActive = Color3.fromRGB(38, 44, 58),
        TabInactive = Color3.fromRGB(26, 29, 38),
        TabTextInactive = Color3.fromRGB(165, 172, 188),
        RowBg = Color3.fromRGB(33, 37, 48),
        RowSelected = Color3.fromRGB(28, 86, 56),
        RowStroke = Color3.fromRGB(52, 58, 74),
        SubText = Color3.fromRGB(172, 180, 198),
        PhaseActive = Color3.fromRGB(105, 230, 145),
        PhaseWait = Color3.fromRGB(255, 196, 86),
        PhaseDone = Color3.fromRGB(110, 210, 255),
        White = Color3.fromRGB(255, 255, 255),
    }

    local TASK_SPECS = {
        {
            key = "Execute",
            label = "1. AIMBOT",
            posY = 0,
            textSize = 11,
        },
        {
            key = "Clean",
            label = "2. AUTO CLEAN",
            posY = 42,
            textSize = 12,
        },
        {
            key = "Burn",
            label = "3. AUTO COFFIN",
            posY = 84,
            textSize = 11,
        },
        {
            key = "Kitchen",
            label = "4. AUTO KITCHEN",
            posY = 126,
            textSize = 10,
        },
    }

    local Refs = {
        screenGui = nil,
        mainFrame = nil,
        mainScale = nil,
        floatingBtn = nil,
        statusLabel = nil,
        modeBtn = nil,
        tasksTabBtn = nil,
        killLoopTabBtn = nil,
        tasksTabAccent = nil,
        killLoopTabAccent = nil,
        tasksTabDot = nil,
        killLoopTabDot = nil,
        tasksContainer = nil,
        killLoopContainer = nil,
        targetNameLabel = nil,
        progressLabel = nil,
        playerListFrame = nil,
        emptyPlayersLabel = nil,
        loopCountBox = nil,
        hkillBtn = nil,
        killLoopToggleBtn = nil,
    }

    local taskButtons = {}
    local playerRowItems = {}
    local playerRowConns = {}
    local activeTweens = {}
    local dragControllers = {}

    local function getService(serviceName)
        if Services and Services[serviceName] then
            return Services[serviceName]
        end
        local okSvc, svc = pcall(function()
            return game:GetService(serviceName)
        end)
        if okSvc then
            return svc
        end
        return nil
    end

    local function getLocalPlayer()
        if Services and Services.LocalPlayer then
            return Services.LocalPlayer
        end
        local playersSvc = getService("Players")
        if playersSvc then
            return playersSvc.LocalPlayer
        end
        return nil
    end

    local function getGuiName()
        if Constants and type(Constants.GuiName) == "string" and #Constants.GuiName > 0 then
            return Constants.GuiName
        end
        return Layout.DefaultGuiName
    end

    local function getToggleKeyCode()
        local toggleKey = Config and Config.ToggleKey or nil
        if toggleKey ~= nil then
            local keyType = typeof(toggleKey)
            if keyType == "EnumItem" and toggleKey.EnumType == Enum.KeyCode then
                return toggleKey
            end
        end
        return Enum.KeyCode.RightShift
    end

    local function getLoopBounds()
        local klCfg = Config and Config.KillLoop or nil
        local minCount = (klCfg and type(klCfg.MinLoopCount) == "number") and klCfg.MinLoopCount or 1
        local maxCount = (klCfg and type(klCfg.MaxLoopCount) == "number") and klCfg.MaxLoopCount or 99
        local defCount = (klCfg and type(klCfg.DefaultLoopCount) == "number") and klCfg.DefaultLoopCount or 5
        return minCount, maxCount, defCount
    end

    local function registerConn(conn)
        if not conn then
            return
        end
        if Helpers and type(Helpers.AddConnection) == "function" then
            Helpers.AddConnection("UI", conn)
        elseif Connections then
            if not Connections.UI then
                Connections.UI = {}
            end
            table.insert(Connections.UI, conn)
        end
    end

    local function addCorner(parentObj, radius)
        local corner = Instance.new("UICorner")
        corner.CornerRadius = radius
        corner.Parent = parentObj
        return corner
    end

    local function cancelButtonTween(btnObj)
        local prevTween = activeTweens[btnObj]
        if prevTween then
            pcall(function()
                prevTween:Cancel()
            end)
            activeTweens[btnObj] = nil
        end
    end

    local function cancelAllTweens()
        for targetObj, tweenObj in pairs(activeTweens) do
            pcall(function()
                tweenObj:Cancel()
            end)
            activeTweens[targetObj] = nil
        end
    end

    local function setButtonColor(btnObj, targetColor, animate)
        if not btnObj or not btnObj.Parent then
            return
        end
        cancelButtonTween(btnObj)

        if btnObj.BackgroundColor3 == targetColor then
            return
        end

        if animate then
            local tweenSvc = getService("TweenService")
            if tweenSvc then
                local okTween, newTween = pcall(function()
                    return tweenSvc:Create(
                        btnObj,
                        Layout.ButtonTweenInfo,
                        { BackgroundColor3 = targetColor }
                    )
                end)
                if okTween and newTween then
                    activeTweens[btnObj] = newTween
                    pcall(function()
                        newTween.Completed:Once(function()
                            if activeTweens[btnObj] == newTween then
                                activeTweens[btnObj] = nil
                            end
                        end)
                    end)
                    pcall(function()
                        newTween:Play()
                    end)
                    return
                end
            end
        end

        btnObj.BackgroundColor3 = targetColor
    end

    local function clearPlayerRows()
        for i = #playerRowConns, 1, -1 do
            local conn = playerRowConns[i]
            playerRowConns[i] = nil
            if conn then
                pcall(function()
                    conn:Disconnect()
                end)
            end
        end

        for userId, rowData in pairs(playerRowItems) do
            playerRowItems[userId] = nil
            if rowData and rowData.button then
                cancelButtonTween(rowData.button)
                pcall(function()
                    rowData.button:Destroy()
                end)
            end
        end
    end

    local function isTaskEnabledSafe(taskKey)
        if Core and type(Core.GetTaskEnabled) == "function" then
            local ok, enabled = pcall(Core.GetTaskEnabled, taskKey)
            if ok then
                return enabled == true
            end
        end
        if State and State.Flags then
            return State.Flags[taskKey] == true
        end
        return false
    end

    local function getKillLoopSnapshot()
        local snap = nil
        if Core and type(Core.GetKillLoopSnapshot) == "function" then
            local ok, res = pcall(Core.GetKillLoopSnapshot)
            if ok and type(res) == "table" then
                snap = res
            end
        end

        local source = snap or (State and State.KillLoop) or {}
        local minCount, maxCount, defCount = getLoopBounds()

        local enabled = false
        if snap ~= nil and snap.Enabled ~= nil then
            enabled = snap.Enabled == true
        else
            enabled = isTaskEnabledSafe("KillLoop")
        end

        local rawLoop = source.LoopCount
        if type(rawLoop) ~= "number" or rawLoop ~= rawLoop then
            rawLoop = defCount
        end
        local loopCount = math.clamp(math.floor(rawLoop + 0.5), minCount, maxCount)

        local rawCompleted = source.CompletedKills
        if type(rawCompleted) ~= "number" or rawCompleted ~= rawCompleted then
            rawCompleted = 0
        end
        local completedKills = math.max(0, math.floor(rawCompleted + 0.5))

        local rawHp = source.TargetHpPercent
        if type(rawHp) ~= "number" or rawHp ~= rawHp then
            rawHp = 0
        end
        local targetHp = math.clamp(math.floor(rawHp + 0.5), 0, 100)

        local targetUserId = type(source.TargetUserId) == "number" and source.TargetUserId or nil
        local targetUsername = type(source.TargetUsername) == "string" and source.TargetUsername or nil
        local targetDisplayName = type(source.TargetDisplayName) == "string" and source.TargetDisplayName or nil
        local phase = type(source.Phase) == "string" and #source.Phase > 0 and source.Phase or "IDLE"

        return {
            Enabled = enabled,
            TargetUserId = targetUserId,
            TargetUsername = targetUsername,
            TargetDisplayName = targetDisplayName,
            LoopCount = loopCount,
            CompletedKills = completedKills,
            HKillMode = source.HKillMode == true,
            Phase = phase,
            TargetHpPercent = targetHp,
        }
    end

    local function getPlayerListSafe()
        if Core and type(Core.GetPlayerList) == "function" then
            local ok, list = pcall(Core.GetPlayerList)
            if ok and type(list) == "table" then
                return list
            end
        end
        if State and State.KillLoop and type(State.KillLoop.Players) == "table" then
            return State.KillLoop.Players
        end
        return {}
    end

    local function resolveTabName(tabName)
        if type(tabName) == "string" and string.lower(tabName) == "killloop" then
            return Layout.TabKillLoop
        end
        return Layout.TabTasks
    end

    local function updateTabIndicators()
        local activeTaskCount = 0
        for _, spec in ipairs(TASK_SPECS) do
            if isTaskEnabledSafe(spec.key) then
                activeTaskCount = activeTaskCount + 1
            end
        end
        local killLoopActive = isTaskEnabledSafe("KillLoop")

        if Refs.tasksTabBtn and Refs.tasksTabBtn.Parent then
            Refs.tasksTabBtn.Text = activeTaskCount > 0
                and ("TASKS (" .. tostring(activeTaskCount) .. ")")
                or "TASKS"
        end
        if Refs.tasksTabDot and Refs.tasksTabDot.Parent then
            Refs.tasksTabDot.Visible = activeTaskCount > 0
        end

        if Refs.killLoopTabBtn and Refs.killLoopTabBtn.Parent then
            Refs.killLoopTabBtn.Text = killLoopActive and "KILL LOOP • ON" or "KILL LOOP"
        end
        if Refs.killLoopTabDot and Refs.killLoopTabDot.Parent then
            Refs.killLoopTabDot.Visible = killLoopActive
        end
    end

    local function updatePlayerRowHighlights(selectedUserId, animate)
        for userId, rowData in pairs(playerRowItems) do
            local btnObj = rowData.button
            if btnObj and btnObj.Parent then
                local isSelected = selectedUserId ~= nil and userId == selectedUserId
                setButtonColor(
                    btnObj,
                    isSelected and Palette.RowSelected or Palette.RowBg,
                    animate
                )
                if rowData.stroke and rowData.stroke.Parent then
                    rowData.stroke.Color = isSelected and Palette.TopBar or Palette.RowStroke
                    rowData.stroke.Thickness = isSelected and 1.5 or 1
                end
                if rowData.badge and rowData.badge.Parent then
                    rowData.badge.Visible = isSelected
                end
            end
        end
    end

    local function formatTargetLabel(snap)
        if snap.TargetUserId == nil then
            return "Target: None"
        end
        local disp = snap.TargetDisplayName
        local user = snap.TargetUsername
        if (not disp or disp == "") and user and user ~= "" then
            disp = user
        end
        if (not user or user == "") and disp and disp ~= "" then
            user = disp
        end
        if disp and disp ~= "" and user and user ~= "" then
            return "Target: " .. disp .. " (@" .. user .. ")"
        end
        return "Target: #" .. tostring(snap.TargetUserId)
    end

    local function getPhaseTextColor(phase)
        if phase == "ENGAGING" then
            return Palette.PhaseActive
        elseif phase == "RESPAWN_WAIT" or phase == "WAITING_RESPAWN" then
            return Palette.PhaseWait
        elseif phase == "COMPLETED" then
            return Palette.PhaseDone
        end
        return Palette.StatusText
    end

    local function syncKillLoopStateInternal(animate)
        local snap = getKillLoopSnapshot()

        if Refs.targetNameLabel and Refs.targetNameLabel.Parent then
            Refs.targetNameLabel.Text = formatTargetLabel(snap)
        end

        if Refs.progressLabel and Refs.progressLabel.Parent then
            Refs.progressLabel.Text = string.format(
                "%d/%d | %s | HP: %d%%",
                snap.CompletedKills,
                snap.LoopCount,
                snap.Phase,
                snap.TargetHpPercent
            )
            Refs.progressLabel.TextColor3 = getPhaseTextColor(snap.Phase)
        end

        if Refs.loopCountBox and Refs.loopCountBox.Parent then
            local okFocus, isFocused = pcall(function()
                return Refs.loopCountBox:IsFocused()
            end)
            if not (okFocus and isFocused) then
                Refs.loopCountBox.Text = tostring(snap.LoopCount)
            end
        end

        if Refs.hkillBtn and Refs.hkillBtn.Parent then
            Refs.hkillBtn.Text = snap.HKillMode and "HKILL MODE: ON" or "HKILL MODE: OFF"
            setButtonColor(
                Refs.hkillBtn,
                snap.HKillMode and Palette.HKillOn or Palette.HKillOff,
                animate
            )
        end

        if Refs.killLoopToggleBtn and Refs.killLoopToggleBtn.Parent then
            Refs.killLoopToggleBtn.Text = snap.Enabled and "KILL LOOP: ON" or "KILL LOOP: OFF"
            setButtonColor(
                Refs.killLoopToggleBtn,
                snap.Enabled and Palette.ToggleOn or Palette.ToggleOff,
                animate
            )
        end

        updatePlayerRowHighlights(snap.TargetUserId, animate)
        updateTabIndicators()
    end

    local function applyLoopCount(rawValue)
        local minCount, maxCount = getLoopBounds()
        local numVal = tonumber(rawValue)
        if type(numVal) == "number" and numVal == numVal then
            local clamped = math.clamp(math.floor(numVal + 0.5), minCount, maxCount)
            if Core and type(Core.SetKillLoopCount) == "function" then
                pcall(Core.SetKillLoopCount, clamped)
            elseif State and State.KillLoop then
                State.KillLoop.LoopCount = clamped
            end
        end
        syncKillLoopStateInternal(true)
    end

    local function destroyMatchingGuis(container, targetGuiName)
        if not container then
            return
        end
        local okChildren, childrenList = pcall(function()
            return container:GetChildren()
        end)
        if not okChildren or type(childrenList) ~= "table" then
            return
        end

        for _, childObj in ipairs(childrenList) do
            local okMatch, isMatch = pcall(function()
                if not childObj:IsA("ScreenGui") then
                    return false
                end
                local nameStr = childObj.Name
                return nameStr == targetGuiName
                    or string.sub(nameStr, 1, #Layout.LegacyGuiPrefix) == Layout.LegacyGuiPrefix
            end)
            if okMatch and isMatch then
                pcall(function()
                    childObj:Destroy()
                end)
            end
        end
    end

    local function cleanupOrphanGuis(targetGuiName)
        if typeof(gethui) == "function" then
            local okHui, huiContainer = pcall(gethui)
            if okHui and huiContainer then
                destroyMatchingGuis(huiContainer, targetGuiName)
            end
        end

        local coreGuiSvc = getService("CoreGui")
        if coreGuiSvc then
            destroyMatchingGuis(coreGuiSvc, targetGuiName)
        end

        local localPlr = getLocalPlayer()
        if localPlr then
            local okPg, plrGui = pcall(function()
                return localPlr:FindFirstChildOfClass("PlayerGui")
            end)
            if okPg and plrGui then
                destroyMatchingGuis(plrGui, targetGuiName)
            end
        end
    end

    local function mountScreenGui(guiObj)
        if typeof(gethui) == "function" then
            local okHui = pcall(function()
                local huiTarget = gethui()
                if huiTarget then
                    guiObj.Parent = huiTarget
                end
            end)
            if okHui and guiObj.Parent then
                return true
            end
        end

        local okCore = pcall(function()
            local coreTarget = getService("CoreGui")
            if coreTarget then
                guiObj.Parent = coreTarget
            end
        end)
        if okCore and guiObj.Parent then
            return true
        end

        local localPlr = getLocalPlayer()
        if localPlr then
            local okPg = pcall(function()
                local plrGui = localPlr:WaitForChild("PlayerGui", 5)
                if plrGui and (not Helpers or not Helpers.IsSessionValid or Helpers.IsSessionValid()) then
                    guiObj.Parent = plrGui
                end
            end)
            if okPg and guiObj.Parent then
                return true
            end
        end

        return guiObj.Parent ~= nil
    end

    local function getGuiInsetOffset()
        local guiSvc = getService("GuiService")
        if not guiSvc then
            return Vector2.new(0, 0)
        end
        local okInset, topLeftInset = pcall(function()
            local insetTopLeft = guiSvc:GetGuiInset()
            return insetTopLeft
        end)
        if okInset and topLeftInset then
            return topLeftInset
        end
        return Vector2.new(0, 0)
    end

    local function isPointInsideGui(guiObj, pointVec)
        if not guiObj or not guiObj.Parent then
            return false
        end
        local absPos = guiObj.AbsolutePosition
        local absSize = guiObj.AbsoluteSize
        return pointVec.X >= absPos.X
            and pointVec.X <= (absPos.X + absSize.X)
            and pointVec.Y >= absPos.Y
            and pointVec.Y <= (absPos.Y + absSize.Y)
    end

    local function getRelativeAnchor(targetObj)
        local rootPos = Refs.screenGui and Refs.screenGui.AbsolutePosition or Vector2.new(0, 0)
        local relTopLeft = targetObj.AbsolutePosition - rootPos
        local absSize = targetObj.AbsoluteSize
        local ap = targetObj.AnchorPoint
        return Vector2.new(
            relTopLeft.X + (absSize.X * ap.X),
            relTopLeft.Y + (absSize.Y * ap.Y)
        )
    end

    local function setClampedPosition(targetObj, desiredAnchorX, desiredAnchorY)
        if not Refs.screenGui or not targetObj or not targetObj.Parent then
            return
        end
        local vp = Refs.screenGui.AbsoluteSize
        if vp.X <= 0 or vp.Y <= 0 then
            return
        end
        local inset = getGuiInsetOffset()
        local absSize = targetObj.AbsoluteSize
        local ap = targetObj.AnchorPoint
        local minX = absSize.X * ap.X
        local maxX = math.max(minX, vp.X - (absSize.X * (1 - ap.X)))
        local minY = inset.Y + (absSize.Y * ap.Y)
        local maxY = math.max(minY, vp.Y - (absSize.Y * (1 - ap.Y)))
        targetObj.Position = UDim2.fromOffset(
            math.clamp(desiredAnchorX, minX, maxX),
            math.clamp(desiredAnchorY, minY, maxY)
        )
    end

    local function clampGuiToViewport(targetObj)
        if not Refs.screenGui or not targetObj or not targetObj.Parent then
            return
        end
        local vp = Refs.screenGui.AbsoluteSize
        if vp.X <= 0 or vp.Y <= 0 then
            return
        end
        local inset = getGuiInsetOffset()
        local rootPos = Refs.screenGui.AbsolutePosition
        local relTopLeft = targetObj.AbsolutePosition - rootPos
        local absSize = targetObj.AbsoluteSize
        local outX = relTopLeft.X < 0 or (relTopLeft.X + absSize.X) > vp.X
        local outY = relTopLeft.Y < inset.Y or (relTopLeft.Y + absSize.Y) > vp.Y
        if not outX and not outY then
            return
        end
        local anchor = getRelativeAnchor(targetObj)
        setClampedPosition(targetObj, anchor.X, anchor.Y)
    end

    local function resetDragController(ctrl, clearSuppress)
        ctrl.active = false
        ctrl.inputType = nil
        ctrl.touchInput = nil
        ctrl.startInputPos = nil
        ctrl.startRelAnchor = nil
        ctrl.moved = false
        if clearSuppress then
            ctrl.suppressUntil = 0
        end
    end

    local function resetAllDragControllers()
        for _, ctrl in ipairs(dragControllers) do
            resetDragController(ctrl, true)
        end
    end

    local function isTouchClaimed(touchObj)
        for _, ctrl in ipairs(dragControllers) do
            if ctrl.active and ctrl.touchInput == touchObj then
                return true
            end
        end
        return false
    end

    local function bindDraggable(handleObj, targetObj, ignoreGuiObj)
        local ctrl = {
            target = targetObj,
            active = false,
            inputType = nil,
            touchInput = nil,
            startInputPos = nil,
            startRelAnchor = nil,
            moved = false,
            suppressUntil = 0,
        }
        table.insert(dragControllers, ctrl)

        registerConn(handleObj.InputBegan:Connect(function(inputObj)
            local inType = inputObj.UserInputType
            local isMouse = inType == Enum.UserInputType.MouseButton1
            local isTouch = inType == Enum.UserInputType.Touch
            if not isMouse and not isTouch then
                return
            end
            if ignoreGuiObj and isPointInsideGui(ignoreGuiObj, inputObj.Position) then
                return
            end
            if ctrl.active then
                return
            end
            if isTouch and isTouchClaimed(inputObj) then
                return
            end
            if not targetObj or not targetObj.Parent then
                return
            end

            ctrl.active = true
            ctrl.inputType = inType
            ctrl.touchInput = isTouch and inputObj or nil
            ctrl.startInputPos = Vector2.new(inputObj.Position.X, inputObj.Position.Y)
            ctrl.startRelAnchor = getRelativeAnchor(targetObj)
            ctrl.moved = false
            ctrl.suppressUntil = 0
        end))

        return ctrl
    end

    local function bindGlobalInputHandlers()
        local uis = getService("UserInputService")
        if not uis then
            return
        end

        registerConn(uis.InputChanged:Connect(function(inputObj)
            for _, ctrl in ipairs(dragControllers) do
                if ctrl.active and ctrl.target and ctrl.target.Parent then
                    if inputObj.UserInputState == Enum.UserInputState.Cancel then
                        resetDragController(ctrl, true)
                    else
                        local matchMouse = ctrl.inputType == Enum.UserInputType.MouseButton1
                            and inputObj.UserInputType == Enum.UserInputType.MouseMovement
                        local matchTouch = ctrl.inputType == Enum.UserInputType.Touch
                            and inputObj == ctrl.touchInput
                        if matchMouse or matchTouch then
                            local delta = Vector2.new(inputObj.Position.X, inputObj.Position.Y)
                                - ctrl.startInputPos
                            local dragThreshold = ctrl.inputType == Enum.UserInputType.Touch
                                and Layout.DragThresholdTouch
                                or Layout.DragThresholdMouse
                            if not ctrl.moved and delta.Magnitude > dragThreshold then
                                ctrl.moved = true
                                ctrl.suppressUntil = os.clock() + 0.15
                            end
                            if ctrl.moved then
                                setClampedPosition(
                                    ctrl.target,
                                    ctrl.startRelAnchor.X + delta.X,
                                    ctrl.startRelAnchor.Y + delta.Y
                                )
                            end
                        end
                    end
                end
            end
        end))

        registerConn(uis.InputEnded:Connect(function(inputObj)
            for _, ctrl in ipairs(dragControllers) do
                if ctrl.active then
                    local matchMouse = ctrl.inputType == Enum.UserInputType.MouseButton1
                        and inputObj.UserInputType == Enum.UserInputType.MouseButton1
                    local matchTouch = ctrl.inputType == Enum.UserInputType.Touch
                        and inputObj == ctrl.touchInput
                    if matchMouse or matchTouch then
                        local wasMoved = ctrl.moved
                        resetDragController(ctrl, false)
                        if wasMoved then
                            ctrl.suppressUntil = os.clock() + 0.15
                        else
                            ctrl.suppressUntil = 0
                        end
                    end
                end
            end
        end))

        registerConn(uis.WindowFocusReleased:Connect(function()
            resetAllDragControllers()
        end))

        registerConn(uis.InputBegan:Connect(function(inputObj, gameProcessed)
            if gameProcessed then
                return
            end
            if inputObj.UserInputType == Enum.UserInputType.Keyboard
                and inputObj.KeyCode == getToggleKeyCode()
            then
                local currentlyVisible = true
                if State and State.UIVisible ~= nil then
                    currentlyVisible = State.UIVisible == true
                elseif Refs.mainFrame then
                    currentlyVisible = Refs.mainFrame.Visible
                end
                UI.SetVisible(not currentlyVisible)
            end
        end))
    end

    local function updateResponsiveLayout()
        if not Refs.screenGui or not Refs.screenGui.Parent then
            return
        end
        local vp = Refs.screenGui.AbsoluteSize
        if vp.X <= 0 or vp.Y <= 0 then
            return
        end

        local inset = getGuiInsetOffset()
        if Refs.mainScale and Refs.mainScale.Parent then
            local scaleX = (vp.X - Layout.ViewportMargin) / Layout.BaseWidth
            local scaleY = (vp.Y - inset.Y - Layout.ViewportMargin) / Layout.BaseHeight
            Refs.mainScale.Scale = math.clamp(math.min(scaleX, scaleY), Layout.MinScale, Layout.MaxScale)
        end

        clampGuiToViewport(Refs.floatingBtn)
        clampGuiToViewport(Refs.mainFrame)

        local targetGui = Refs.screenGui
        task.defer(function()
            if Refs.screenGui == targetGui and targetGui.Parent then
                clampGuiToViewport(Refs.floatingBtn)
                clampGuiToViewport(Refs.mainFrame)
            end
        end)
    end

    local function syncTogglesInternal(animate)
        for _, spec in ipairs(TASK_SPECS) do
            local btnObj = taskButtons[spec.key]
            if btnObj and btnObj.Parent then
                local enabled = isTaskEnabledSafe(spec.key)
                btnObj.Text = spec.label .. (enabled and ": ON" or ": OFF")
                setButtonColor(
                    btnObj,
                    enabled and Palette.ToggleOn or Palette.ToggleOff,
                    animate
                )
            end
        end

        if Refs.killLoopToggleBtn and Refs.killLoopToggleBtn.Parent then
            local klEnabled = isTaskEnabledSafe("KillLoop")
            Refs.killLoopToggleBtn.Text = klEnabled and "KILL LOOP: ON" or "KILL LOOP: OFF"
            setButtonColor(
                Refs.killLoopToggleBtn,
                klEnabled and Palette.ToggleOn or Palette.ToggleOff,
                animate
            )
        end

        updateTabIndicators()
    end

    local function createTabButton(parentBar, name, pos, defaultText)
        local btn = Instance.new("TextButton")
        btn.Name = name
        btn.Size = UDim2.new(0.5, -3, 1, 0)
        btn.Position = pos
        btn.BackgroundColor3 = Palette.TabInactive
        btn.BorderSizePixel = 0
        btn.Text = defaultText
        btn.TextColor3 = Palette.TabTextInactive
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 11
        btn.AutoButtonColor = false
        addCorner(btn, UDim.new(0, 7))
        btn.Parent = parentBar

        local accent = Instance.new("Frame")
        accent.Name = "ActiveAccent"
        accent.Size = UDim2.new(1, -16, 0, 2)
        accent.Position = UDim2.new(0, 8, 1, -3)
        accent.BackgroundColor3 = Palette.TopBar
        accent.BorderSizePixel = 0
        accent.Visible = false
        accent.Parent = btn

        local dot = Instance.new("Frame")
        dot.Name = "ActiveDot"
        dot.Size = UDim2.new(0, 7, 0, 7)
        dot.AnchorPoint = Vector2.new(1, 0.5)
        dot.Position = UDim2.new(1, -8, 0.5, 0)
        dot.BackgroundColor3 = Palette.FloatAccent
        dot.BorderSizePixel = 0
        dot.Visible = false
        addCorner(dot, UDim.new(1, 0))
        dot.Parent = btn

        return btn, accent, dot
    end

    function UI.UpdateStatus(text)
        if Refs.statusLabel and Refs.statusLabel.Parent then
            Refs.statusLabel.Text = " Status: " .. tostring(text)
        end
    end

    function UI.SyncToggles()
        syncTogglesInternal(true)
    end

    function UI.SyncMovementMode()
        if not Refs.modeBtn or not Refs.modeBtn.Parent then
            return
        end
        local modeText = "Tween"
        if Core and type(Core.GetMovementMode) == "function" then
            local ok, resolvedMode = pcall(Core.GetMovementMode)
            if ok and resolvedMode ~= nil then
                modeText = tostring(resolvedMode)
            end
        end
        Refs.modeBtn.Text = "Mode: " .. modeText
    end

    local function setActiveTabInternal(tabName, animate)
        local resolvedTab = resolveTabName(tabName)
        if State then
            State.UIActiveTab = resolvedTab
        end

        local isTasks = resolvedTab == Layout.TabTasks
        if Refs.tasksContainer and Refs.tasksContainer.Parent then
            Refs.tasksContainer.Visible = isTasks
        end
        if Refs.killLoopContainer and Refs.killLoopContainer.Parent then
            Refs.killLoopContainer.Visible = not isTasks
        end

        if Refs.tasksTabBtn and Refs.tasksTabBtn.Parent then
            setButtonColor(
                Refs.tasksTabBtn,
                isTasks and Palette.TabActive or Palette.TabInactive,
                animate
            )
            Refs.tasksTabBtn.TextColor3 = isTasks and Palette.White or Palette.TabTextInactive
        end
        if Refs.tasksTabAccent and Refs.tasksTabAccent.Parent then
            Refs.tasksTabAccent.Visible = isTasks
        end

        if Refs.killLoopTabBtn and Refs.killLoopTabBtn.Parent then
            setButtonColor(
                Refs.killLoopTabBtn,
                (not isTasks) and Palette.TabActive or Palette.TabInactive,
                animate
            )
            Refs.killLoopTabBtn.TextColor3 = (not isTasks) and Palette.White or Palette.TabTextInactive
        end
        if Refs.killLoopTabAccent and Refs.killLoopTabAccent.Parent then
            Refs.killLoopTabAccent.Visible = not isTasks
        end

        if not isTasks then
            syncKillLoopStateInternal(false)
        end
    end

    function UI.SetActiveTab(tabName)
        setActiveTabInternal(tabName, true)
    end

    function UI.SyncKillLoopPlayers()
        if not Refs.playerListFrame or not Refs.playerListFrame.Parent then
            return
        end

        clearPlayerRows()

        local players = getPlayerListSafe()
        local snap = getKillLoopSnapshot()
        local selectedUserId = snap.TargetUserId
        local rowCount = 0

        for idx, entry in ipairs(players) do
            if type(entry) == "table" and type(entry.UserId) == "number" then
                rowCount = rowCount + 1
                local userId = entry.UserId
                local username = (type(entry.Username) == "string" and #entry.Username > 0)
                    and entry.Username
                    or tostring(userId)
                local displayName = (type(entry.DisplayName) == "string" and #entry.DisplayName > 0)
                    and entry.DisplayName
                    or username
                local isSelected = selectedUserId ~= nil and userId == selectedUserId

                local rowBtn = Instance.new("TextButton")
                rowBtn.Name = "PlayerRow_" .. tostring(userId)
                rowBtn.Size = UDim2.new(1, 0, 0, 34)
                rowBtn.LayoutOrder = idx
                rowBtn.BackgroundColor3 = isSelected and Palette.RowSelected or Palette.RowBg
                rowBtn.BorderSizePixel = 0
                rowBtn.Text = ""
                rowBtn.AutoButtonColor = false
                addCorner(rowBtn, UDim.new(0, 6))

                local rowStroke = Instance.new("UIStroke")
                rowStroke.Color = isSelected and Palette.TopBar or Palette.RowStroke
                rowStroke.Thickness = isSelected and 1.5 or 1
                rowStroke.Parent = rowBtn

                local dispLabel = Instance.new("TextLabel")
                dispLabel.Name = "DisplayName"
                dispLabel.Size = UDim2.new(1, -76, 0, 16)
                dispLabel.Position = UDim2.new(0, 8, 0, 2)
                dispLabel.BackgroundTransparency = 1
                dispLabel.Text = displayName
                dispLabel.TextColor3 = Palette.White
                dispLabel.Font = Enum.Font.GothamBold
                dispLabel.TextSize = 11
                dispLabel.TextXAlignment = Enum.TextXAlignment.Left
                dispLabel.TextTruncate = Enum.TextTruncate.AtEnd
                dispLabel.Parent = rowBtn

                local userLabel = Instance.new("TextLabel")
                userLabel.Name = "Username"
                userLabel.Size = UDim2.new(1, -76, 0, 14)
                userLabel.Position = UDim2.new(0, 8, 0, 18)
                userLabel.BackgroundTransparency = 1
                userLabel.Text = "@" .. username
                userLabel.TextColor3 = Palette.SubText
                userLabel.Font = Enum.Font.Gotham
                userLabel.TextSize = 10
                userLabel.TextXAlignment = Enum.TextXAlignment.Left
                userLabel.TextTruncate = Enum.TextTruncate.AtEnd
                userLabel.Parent = rowBtn

                local badgeLabel = Instance.new("TextLabel")
                badgeLabel.Name = "SelectedBadge"
                badgeLabel.Size = UDim2.new(0, 62, 0, 18)
                badgeLabel.AnchorPoint = Vector2.new(1, 0.5)
                badgeLabel.Position = UDim2.new(1, -6, 0.5, 0)
                badgeLabel.BackgroundColor3 = Palette.TopBar
                badgeLabel.BackgroundTransparency = 0.2
                badgeLabel.Text = "TARGET"
                badgeLabel.TextColor3 = Palette.White
                badgeLabel.Font = Enum.Font.GothamBold
                badgeLabel.TextSize = 9
                badgeLabel.Visible = isSelected
                addCorner(badgeLabel, UDim.new(0, 4))
                badgeLabel.Parent = rowBtn

                rowBtn.Parent = Refs.playerListFrame

                playerRowItems[userId] = {
                    button = rowBtn,
                    stroke = rowStroke,
                    badge = badgeLabel,
                }

                local rowConn = rowBtn.Activated:Connect(function()
                    if Core and type(Core.SelectKillLoopTarget) == "function" then
                        pcall(Core.SelectKillLoopTarget, userId)
                    else
                        syncKillLoopStateInternal(true)
                    end
                end)
                table.insert(playerRowConns, rowConn)
            end
        end

        if Refs.emptyPlayersLabel and Refs.emptyPlayersLabel.Parent then
            Refs.emptyPlayersLabel.Visible = rowCount == 0
        end
    end

    function UI.SyncKillLoopState()
        syncKillLoopStateInternal(true)
    end

    function UI.SetVisible(visible)
        local isVisible = visible == true
        if State then
            State.UIVisible = isVisible
        end
        if Refs.mainFrame and Refs.mainFrame.Parent then
            Refs.mainFrame.Visible = isVisible
        end
    end

    function UI.Destroy()
        cancelAllTweens()
        resetAllDragControllers()
        table.clear(dragControllers)
        clearPlayerRows()

        if Helpers and type(Helpers.DisconnectBucket) == "function" then
            Helpers.DisconnectBucket("UI")
        elseif Connections and Connections.UI then
            for _, conn in ipairs(Connections.UI) do
                pcall(function()
                    conn:Disconnect()
                end)
            end
            table.clear(Connections.UI)
        end

        if Refs.screenGui then
            local targetGui = Refs.screenGui
            Refs.screenGui = nil
            pcall(function()
                targetGui:Destroy()
            end)
        end

        Refs.mainFrame = nil
        Refs.mainScale = nil
        Refs.floatingBtn = nil
        Refs.statusLabel = nil
        Refs.modeBtn = nil
        Refs.tasksTabBtn = nil
        Refs.killLoopTabBtn = nil
        Refs.tasksTabAccent = nil
        Refs.killLoopTabAccent = nil
        Refs.tasksTabDot = nil
        Refs.killLoopTabDot = nil
        Refs.tasksContainer = nil
        Refs.killLoopContainer = nil
        Refs.targetNameLabel = nil
        Refs.progressLabel = nil
        Refs.playerListFrame = nil
        Refs.emptyPlayersLabel = nil
        Refs.loopCountBox = nil
        Refs.hkillBtn = nil
        Refs.killLoopToggleBtn = nil
        table.clear(taskButtons)

        if State then
            State.UIMounted = false
        end
    end

    function UI.Mount()
        if Helpers and type(Helpers.IsSessionValid) == "function" and not Helpers.IsSessionValid() then
            return nil
        end

        UI.Destroy()

        local guiName = getGuiName()
        cleanupOrphanGuis(guiName)

        local newGui = Instance.new("ScreenGui")
        newGui.Name = guiName
        newGui.ResetOnSpawn = false
        newGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        newGui.IgnoreGuiInset = true
        newGui.DisplayOrder = 9999

        Refs.screenGui = newGui
        local mounted = mountScreenGui(newGui)
        local sessionInvalid = Helpers and type(Helpers.IsSessionValid) == "function" and not Helpers.IsSessionValid()
        if not mounted or Refs.screenGui ~= newGui or sessionInvalid then
            if Refs.screenGui == newGui or sessionInvalid then
                UI.Destroy()
            end
            pcall(function()
                newGui:Destroy()
            end)
            return nil
        end

        local newFloat = Instance.new("TextButton")
        newFloat.Name = "FloatingToggle"
        newFloat.Size = UDim2.new(0, 50, 0, 50)
        newFloat.Position = UDim2.new(1, -60, 0.5, -25)
        newFloat.BackgroundColor3 = Palette.FloatBg
        newFloat.Text = "GRD-38"
        newFloat.TextColor3 = Palette.FloatAccent
        newFloat.Font = Enum.Font.GothamBold
        newFloat.TextSize = 12
        newFloat.Active = true
        newFloat.ZIndex = 10
        addCorner(newFloat, UDim.new(1, 0))

        local floatStroke = Instance.new("UIStroke")
        floatStroke.Color = Palette.FloatAccent
        floatStroke.Thickness = 2
        floatStroke.Parent = newFloat
        newFloat.Parent = newGui
        Refs.floatingBtn = newFloat

        local newMain = Instance.new("Frame")
        newMain.Name = "MainFrame"
        newMain.Size = UDim2.new(0, Layout.BaseWidth, 0, Layout.BaseHeight)
        newMain.AnchorPoint = Vector2.new(0.5, 0.5)
        newMain.Position = UDim2.new(0.5, 0, 0.5, 0)
        newMain.BackgroundColor3 = Palette.Bg
        newMain.BorderSizePixel = 0
        newMain.Active = true
        newMain.Visible = not (State and State.UIVisible == false)
        addCorner(newMain, UDim.new(0, 10))

        local mainStroke = Instance.new("UIStroke")
        mainStroke.Color = Palette.TopBar
        mainStroke.Transparency = 0.65
        mainStroke.Thickness = 1
        mainStroke.Parent = newMain

        local newScale = Instance.new("UIScale")
        newScale.Scale = 1
        newScale.Parent = newMain
        Refs.mainScale = newScale

        newMain.Parent = newGui
        Refs.mainFrame = newMain

        local topBar = Instance.new("Frame")
        topBar.Name = "TopBar"
        topBar.Size = UDim2.new(1, 0, 0, 36)
        topBar.BackgroundColor3 = Palette.TopBar
        topBar.BorderSizePixel = 0
        topBar.Active = true
        addCorner(topBar, UDim.new(0, 10))
        topBar.Parent = newMain

        local titleLabel = Instance.new("TextLabel")
        titleLabel.Name = "TitleLabel"
        titleLabel.Size = UDim2.new(1, -48, 1, 0)
        titleLabel.Position = UDim2.new(0, 12, 0, 0)
        titleLabel.BackgroundTransparency = 1
        titleLabel.Text = "Squid Game X | Guard V3.8"
        titleLabel.TextColor3 = Palette.White
        titleLabel.Font = Enum.Font.GothamBold
        titleLabel.TextSize = 12
        titleLabel.TextXAlignment = Enum.TextXAlignment.Left
        titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
        titleLabel.Parent = topBar

        local closeBtn = Instance.new("TextButton")
        closeBtn.Name = "CloseButton"
        closeBtn.Size = UDim2.new(0, 30, 0, 30)
        closeBtn.Position = UDim2.new(1, -34, 0, 3)
        closeBtn.BackgroundColor3 = Palette.Close
        closeBtn.Text = "X"
        closeBtn.TextColor3 = Palette.White
        closeBtn.Font = Enum.Font.GothamBold
        closeBtn.TextSize = 12
        addCorner(closeBtn, UDim.new(0, 6))
        closeBtn.Parent = topBar

        local initialStatus = "V3.8 Pending..."
        if State and State.LastStatusText ~= nil then
            initialStatus = tostring(State.LastStatusText)
        end

        local newStatus = Instance.new("TextLabel")
        newStatus.Name = "StatusLabel"
        newStatus.Size = UDim2.new(1, -24, 0, 28)
        newStatus.Position = UDim2.new(0, 12, 0, 44)
        newStatus.BackgroundColor3 = Palette.StatusBg
        newStatus.Text = " Status: " .. initialStatus
        newStatus.TextColor3 = Palette.StatusText
        newStatus.Font = Enum.Font.GothamBold
        newStatus.TextSize = 11
        newStatus.TextXAlignment = Enum.TextXAlignment.Left
        newStatus.TextTruncate = Enum.TextTruncate.AtEnd
        addCorner(newStatus, UDim.new(0, 8))
        newStatus.Parent = newMain
        Refs.statusLabel = newStatus

        -- Sekme Çubuğu ([TASKS] | [KILL LOOP])
        local tabBar = Instance.new("Frame")
        tabBar.Name = "TabBar"
        tabBar.Size = UDim2.new(1, -24, 0, 32)
        tabBar.Position = UDim2.new(0, 12, 0, 78)
        tabBar.BackgroundTransparency = 1
        tabBar.Parent = newMain

        Refs.tasksTabBtn, Refs.tasksTabAccent, Refs.tasksTabDot = createTabButton(
            tabBar,
            "TasksTabButton",
            UDim2.new(0, 0, 0, 0),
            "TASKS"
        )
        Refs.killLoopTabBtn, Refs.killLoopTabAccent, Refs.killLoopTabDot = createTabButton(
            tabBar,
            "KillLoopTabButton",
            UDim2.new(0.5, 3, 0, 0),
            "KILL LOOP"
        )

        registerConn(Refs.tasksTabBtn.Activated:Connect(function()
            UI.SetActiveTab(Layout.TabTasks)
        end))

        registerConn(Refs.killLoopTabBtn.Activated:Connect(function()
            UI.SetActiveTab(Layout.TabKillLoop)
        end))

        -- ====================================================================
        -- SEKME 1: TASKS (Mevcut 4 Görev + ModeButton + HintLabel)
        -- ====================================================================
        local newTasksContainer = Instance.new("Frame")
        newTasksContainer.Name = "TasksContainer"
        newTasksContainer.Size = UDim2.new(1, -24, 0, 280)
        newTasksContainer.Position = UDim2.new(0, 12, 0, 118)
        newTasksContainer.BackgroundTransparency = 1
        newTasksContainer.Parent = newMain
        Refs.tasksContainer = newTasksContainer

        for _, spec in ipairs(TASK_SPECS) do
            local taskKey = spec.key
            local taskBtn = Instance.new("TextButton")
            taskBtn.Name = taskKey .. "Button"
            taskBtn.Size = UDim2.new(1, 0, 0, 36)
            taskBtn.Position = UDim2.new(0, 0, 0, spec.posY)
            taskBtn.BackgroundColor3 = Palette.ToggleOff
            taskBtn.Text = spec.label .. ": OFF"
            taskBtn.TextColor3 = Palette.White
            taskBtn.Font = Enum.Font.GothamBold
            taskBtn.TextSize = spec.textSize
            addCorner(taskBtn, UDim.new(0, 8))
            taskBtn.Parent = newTasksContainer
            taskButtons[taskKey] = taskBtn

            registerConn(taskBtn.Activated:Connect(function()
                if Core and type(Core.ToggleTask) == "function" then
                    pcall(Core.ToggleTask, taskKey)
                else
                    UI.SyncToggles()
                end
            end))
        end

        local newModeBtn = Instance.new("TextButton")
        newModeBtn.Name = "ModeButton"
        newModeBtn.Size = UDim2.new(1, 0, 0, 34)
        newModeBtn.Position = UDim2.new(0, 0, 0, 172)
        newModeBtn.BackgroundColor3 = Palette.ModeBg
        newModeBtn.Text = "Mode: Tween"
        newModeBtn.TextColor3 = Palette.ModeText
        newModeBtn.Font = Enum.Font.GothamBold
        newModeBtn.TextSize = 11
        addCorner(newModeBtn, UDim.new(0, 8))
        newModeBtn.Parent = newTasksContainer
        Refs.modeBtn = newModeBtn

        registerConn(newModeBtn.Activated:Connect(function()
            if Core and type(Core.ToggleMovementMode) == "function" then
                pcall(Core.ToggleMovementMode)
            else
                UI.SyncMovementMode()
            end
        end))

        local hintLabel = Instance.new("TextLabel")
        hintLabel.Name = "HintLabel"
        hintLabel.Size = UDim2.new(1, 0, 0, 56)
        hintLabel.Position = UDim2.new(0, 0, 0, 216)
        hintLabel.BackgroundColor3 = Palette.HintBg
        hintLabel.Text = "Drag header or GRD-38 to move | RightShift: Toggle"
        hintLabel.TextColor3 = Palette.HintText
        hintLabel.Font = Enum.Font.Gotham
        hintLabel.TextSize = 10
        hintLabel.TextWrapped = true
        addCorner(hintLabel, UDim.new(0, 8))
        hintLabel.Parent = newTasksContainer

        -- ====================================================================
        -- SEKME 2: KILL LOOP (Hedef, Oyuncu Listesi, Loop Sayısı, HKill, Ana Buton)
        -- ====================================================================
        local newKillLoopContainer = Instance.new("Frame")
        newKillLoopContainer.Name = "KillLoopContainer"
        newKillLoopContainer.Size = UDim2.new(1, -24, 0, 280)
        newKillLoopContainer.Position = UDim2.new(0, 12, 0, 118)
        newKillLoopContainer.BackgroundTransparency = 1
        newKillLoopContainer.Visible = false
        newKillLoopContainer.Parent = newMain
        Refs.killLoopContainer = newKillLoopContainer

        -- 1. Hedef & Canlı İlerleme Kartı + Refresh Butonu
        local targetCard = Instance.new("Frame")
        targetCard.Name = "TargetCard"
        targetCard.Size = UDim2.new(1, 0, 0, 44)
        targetCard.Position = UDim2.new(0, 0, 0, 0)
        targetCard.BackgroundColor3 = Palette.StatusBg
        targetCard.BorderSizePixel = 0
        addCorner(targetCard, UDim.new(0, 8))
        targetCard.Parent = newKillLoopContainer

        local newTargetName = Instance.new("TextLabel")
        newTargetName.Name = "TargetNameLabel"
        newTargetName.Size = UDim2.new(1, -86, 0, 20)
        newTargetName.Position = UDim2.new(0, 8, 0, 3)
        newTargetName.BackgroundTransparency = 1
        newTargetName.Text = "Target: None"
        newTargetName.TextColor3 = Palette.White
        newTargetName.Font = Enum.Font.GothamBold
        newTargetName.TextSize = 11
        newTargetName.TextXAlignment = Enum.TextXAlignment.Left
        newTargetName.TextTruncate = Enum.TextTruncate.AtEnd
        newTargetName.Parent = targetCard
        Refs.targetNameLabel = newTargetName

        local newProgressLabel = Instance.new("TextLabel")
        newProgressLabel.Name = "ProgressLabel"
        newProgressLabel.Size = UDim2.new(1, -86, 0, 18)
        newProgressLabel.Position = UDim2.new(0, 8, 0, 23)
        newProgressLabel.BackgroundTransparency = 1
        newProgressLabel.Text = "0/5 | IDLE | HP: 0%"
        newProgressLabel.TextColor3 = Palette.StatusText
        newProgressLabel.Font = Enum.Font.GothamBold
        newProgressLabel.TextSize = 10
        newProgressLabel.TextXAlignment = Enum.TextXAlignment.Left
        newProgressLabel.TextTruncate = Enum.TextTruncate.AtEnd
        newProgressLabel.Parent = targetCard
        Refs.progressLabel = newProgressLabel

        local newRefreshBtn = Instance.new("TextButton")
        newRefreshBtn.Name = "RefreshButton"
        newRefreshBtn.Size = UDim2.new(0, 72, 0, 32)
        newRefreshBtn.Position = UDim2.new(1, -78, 0, 6)
        newRefreshBtn.BackgroundColor3 = Palette.ModeBg
        newRefreshBtn.Text = "Refresh"
        newRefreshBtn.TextColor3 = Palette.ModeText
        newRefreshBtn.Font = Enum.Font.GothamBold
        newRefreshBtn.TextSize = 11
        addCorner(newRefreshBtn, UDim.new(0, 6))
        newRefreshBtn.Parent = targetCard

        registerConn(newRefreshBtn.Activated:Connect(function()
            if Core and type(Core.RefreshPlayerList) == "function" then
                pcall(Core.RefreshPlayerList)
            end
            UI.SyncKillLoopPlayers()
            syncKillLoopStateInternal(true)
        end))

        -- 2. Canlı Oyuncu Listesi (ScrollingFrame)
        local newPlayerList = Instance.new("ScrollingFrame")
        newPlayerList.Name = "PlayerListFrame"
        newPlayerList.Size = UDim2.new(1, 0, 0, 114)
        newPlayerList.Position = UDim2.new(0, 0, 0, 50)
        newPlayerList.BackgroundColor3 = Palette.HintBg
        newPlayerList.BorderSizePixel = 0
        newPlayerList.ScrollBarThickness = 5
        newPlayerList.ScrollBarImageColor3 = Palette.TopBar
        newPlayerList.CanvasSize = UDim2.new(0, 0, 0, 0)
        newPlayerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
        newPlayerList.ScrollingDirection = Enum.ScrollingDirection.Y
        newPlayerList.ClipsDescendants = true
        newPlayerList.Active = true
        addCorner(newPlayerList, UDim.new(0, 8))

        local listStroke = Instance.new("UIStroke")
        listStroke.Color = Palette.RowStroke
        listStroke.Thickness = 1
        listStroke.Parent = newPlayerList

        local listPad = Instance.new("UIPadding")
        listPad.PaddingTop = UDim.new(0, 4)
        listPad.PaddingBottom = UDim.new(0, 4)
        listPad.PaddingLeft = UDim.new(0, 4)
        listPad.PaddingRight = UDim.new(0, 9)
        listPad.Parent = newPlayerList

        local listLayout = Instance.new("UIListLayout")
        listLayout.FillDirection = Enum.FillDirection.Vertical
        listLayout.SortOrder = Enum.SortOrder.LayoutOrder
        listLayout.Padding = UDim.new(0, 4)
        listLayout.Parent = newPlayerList

        local newEmptyLabel = Instance.new("TextLabel")
        newEmptyLabel.Name = "EmptyPlayersLabel"
        newEmptyLabel.Size = UDim2.new(1, 0, 0, 36)
        newEmptyLabel.LayoutOrder = 0
        newEmptyLabel.BackgroundTransparency = 1
        newEmptyLabel.Text = "No other players"
        newEmptyLabel.TextColor3 = Palette.HintText
        newEmptyLabel.Font = Enum.Font.Gotham
        newEmptyLabel.TextSize = 11
        newEmptyLabel.Visible = false
        newEmptyLabel.Parent = newPlayerList
        Refs.emptyPlayersLabel = newEmptyLabel

        newPlayerList.Parent = newKillLoopContainer
        Refs.playerListFrame = newPlayerList

        -- 3. Loop Sayısı Kontrolü (Loop:  [-]  [TextBox]  [+])
        local loopRow = Instance.new("Frame")
        loopRow.Name = "LoopControlRow"
        loopRow.Size = UDim2.new(1, 0, 0, 34)
        loopRow.Position = UDim2.new(0, 0, 0, 170)
        loopRow.BackgroundColor3 = Palette.StatusBg
        loopRow.BorderSizePixel = 0
        addCorner(loopRow, UDim.new(0, 8))
        loopRow.Parent = newKillLoopContainer

        local loopTitle = Instance.new("TextLabel")
        loopTitle.Name = "LoopTitleLabel"
        loopTitle.Size = UDim2.new(0, 90, 1, 0)
        loopTitle.Position = UDim2.new(0, 10, 0, 0)
        loopTitle.BackgroundTransparency = 1
        loopTitle.Text = "Loop:"
        loopTitle.TextColor3 = Palette.ModeText
        loopTitle.Font = Enum.Font.GothamBold
        loopTitle.TextSize = 12
        loopTitle.TextXAlignment = Enum.TextXAlignment.Left
        loopTitle.Parent = loopRow

        local newMinusBtn = Instance.new("TextButton")
        newMinusBtn.Name = "LoopMinusButton"
        newMinusBtn.Size = UDim2.new(0, 44, 0, 32)
        newMinusBtn.Position = UDim2.new(1, -162, 0, 1)
        newMinusBtn.BackgroundColor3 = Palette.ModeBg
        newMinusBtn.Text = "-"
        newMinusBtn.TextColor3 = Palette.White
        newMinusBtn.Font = Enum.Font.GothamBold
        newMinusBtn.TextSize = 16
        addCorner(newMinusBtn, UDim.new(0, 6))
        newMinusBtn.Parent = loopRow

        local newLoopBox = Instance.new("TextBox")
        newLoopBox.Name = "LoopCountBox"
        newLoopBox.Size = UDim2.new(0, 60, 0, 32)
        newLoopBox.Position = UDim2.new(1, -112, 0, 1)
        newLoopBox.BackgroundColor3 = Palette.Bg
        newLoopBox.BorderSizePixel = 0
        newLoopBox.Text = "5"
        newLoopBox.PlaceholderText = "1-99"
        newLoopBox.TextColor3 = Palette.White
        newLoopBox.PlaceholderColor3 = Palette.HintText
        newLoopBox.Font = Enum.Font.GothamBold
        newLoopBox.TextSize = 12
        newLoopBox.ClearTextOnFocus = false
        newLoopBox.TextXAlignment = Enum.TextXAlignment.Center
        addCorner(newLoopBox, UDim.new(0, 6))

        local boxStroke = Instance.new("UIStroke")
        boxStroke.Color = Palette.RowStroke
        boxStroke.Thickness = 1
        boxStroke.Parent = newLoopBox
        newLoopBox.Parent = loopRow
        Refs.loopCountBox = newLoopBox

        local newPlusBtn = Instance.new("TextButton")
        newPlusBtn.Name = "LoopPlusButton"
        newPlusBtn.Size = UDim2.new(0, 44, 0, 32)
        newPlusBtn.Position = UDim2.new(1, -46, 0, 1)
        newPlusBtn.BackgroundColor3 = Palette.ModeBg
        newPlusBtn.Text = "+"
        newPlusBtn.TextColor3 = Palette.White
        newPlusBtn.Font = Enum.Font.GothamBold
        newPlusBtn.TextSize = 16
        addCorner(newPlusBtn, UDim.new(0, 6))
        newPlusBtn.Parent = loopRow

        registerConn(newMinusBtn.Activated:Connect(function()
            local snap = getKillLoopSnapshot()
            applyLoopCount(snap.LoopCount - 1)
        end))

        registerConn(newPlusBtn.Activated:Connect(function()
            local snap = getKillLoopSnapshot()
            applyLoopCount(snap.LoopCount + 1)
        end))

        registerConn(newLoopBox.FocusLost:Connect(function()
            local rawText = newLoopBox.Text or ""
            local parsed = tonumber(rawText) or tonumber(string.match(rawText, "%-?%d+"))
            applyLoopCount(parsed)
        end))

        -- 4. HKill Toggle + Kill Loop Ana Başlat/Durdur Butonu
        local newHKillBtn = Instance.new("TextButton")
        newHKillBtn.Name = "HKillModeButton"
        newHKillBtn.Size = UDim2.new(1, 0, 0, 32)
        newHKillBtn.Position = UDim2.new(0, 0, 0, 210)
        newHKillBtn.BackgroundColor3 = Palette.HKillOff
        newHKillBtn.Text = "HKILL MODE: OFF"
        newHKillBtn.TextColor3 = Palette.White
        newHKillBtn.Font = Enum.Font.GothamBold
        newHKillBtn.TextSize = 11
        addCorner(newHKillBtn, UDim.new(0, 8))
        newHKillBtn.Parent = newKillLoopContainer
        Refs.hkillBtn = newHKillBtn

        registerConn(newHKillBtn.Activated:Connect(function()
            if Core and type(Core.ToggleHKillMode) == "function" then
                pcall(Core.ToggleHKillMode)
            end
            syncKillLoopStateInternal(true)
        end))

        local newKillLoopBtn = Instance.new("TextButton")
        newKillLoopBtn.Name = "KillLoopToggleButton"
        newKillLoopBtn.Size = UDim2.new(1, 0, 0, 34)
        newKillLoopBtn.Position = UDim2.new(0, 0, 0, 246)
        newKillLoopBtn.BackgroundColor3 = Palette.ToggleOff
        newKillLoopBtn.Text = "KILL LOOP: OFF"
        newKillLoopBtn.TextColor3 = Palette.White
        newKillLoopBtn.Font = Enum.Font.GothamBold
        newKillLoopBtn.TextSize = 12
        addCorner(newKillLoopBtn, UDim.new(0, 8))
        newKillLoopBtn.Parent = newKillLoopContainer
        Refs.killLoopToggleBtn = newKillLoopBtn

        registerConn(newKillLoopBtn.Activated:Connect(function()
            if Core and type(Core.ToggleTask) == "function" then
                pcall(Core.ToggleTask, "KillLoop")
            else
                UI.SyncToggles()
                syncKillLoopStateInternal(true)
            end
        end))

        -- Sürükleme & Global Giriş Bağlantıları
        local floatDragCtrl = bindDraggable(newFloat, newFloat, nil)
        bindDraggable(topBar, newMain, closeBtn)
        bindGlobalInputHandlers()

        registerConn(newFloat.Activated:Connect(function()
            if os.clock() < floatDragCtrl.suppressUntil then
                floatDragCtrl.suppressUntil = 0
                return
            end
            local currentlyVisible = true
            if State and State.UIVisible ~= nil then
                currentlyVisible = State.UIVisible == true
            elseif Refs.mainFrame then
                currentlyVisible = Refs.mainFrame.Visible
            end
            UI.SetVisible(not currentlyVisible)
        end))

        registerConn(closeBtn.Activated:Connect(function()
            UI.SetVisible(false)
        end))

        registerConn(newGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            updateResponsiveLayout()
        end))

        local mountedGui = newGui
        task.defer(function()
            if Refs.screenGui == mountedGui and mountedGui.Parent then
                updateResponsiveLayout()
            end
        end)

        if State then
            State.UIMounted = true
            if State.UIVisible == nil then
                State.UIVisible = true
            end
        end

        local initialTab = (State and State.UIActiveTab) or Layout.TabTasks
        UI.SetVisible(not (State and State.UIVisible == false))
        setActiveTabInternal(initialTab, false)
        syncTogglesInternal(false)
        UI.SyncMovementMode()
        UI.SyncKillLoopPlayers()
        syncKillLoopStateInternal(false)

        return newGui
    end
end

-- ============================================================================
-- [MODULE: 04_bootstrap.lua]
-- ============================================================================
-- ============================================================================
-- 04_bootstrap.lua: Güvenli Başlatma, Olay Bağlama ve Arayüz Montajı
-- ============================================================================
do
    task.wait(1)
    if not Helpers.IsSessionValid(SessionToken) then
        return
    end

    local function safeInit(label, fn, ...)
        if type(fn) ~= "function" then
            return false
        end
        local ok, err = pcall(fn, ...)
        if not ok then
            warn(string.format("[Guard Bootstrap] %s failed: %s", tostring(label), tostring(err)))
        end
        return ok
    end

    RuntimeCache.Env.GuardCleanup = Core.Cleanup

    Helpers.AddConnection("Core", Services.LocalPlayer.CharacterAdded:Connect(function(char)
        if Helpers.IsSessionValid(SessionToken) then
            Core.OnCharacterAdded(char)
        end
    end))

    Helpers.AddConnection("Core", Services.LocalPlayer.CharacterRemoving:Connect(function()
        if Helpers.IsSessionValid(SessionToken) then
            Core.OnCharacterRemoving()
        end
    end))

    safeInit("InitPromptCache", Core.InitPromptCache)
    safeInit("InitMovement", Core.InitMovement)
    if Services.LocalPlayer.Character then
        safeInit("OnCharacterAdded", Core.OnCharacterAdded, Services.LocalPlayer.Character)
    end
    safeInit("InitPlayerIndicatorCache", Core.InitPlayerIndicatorCache)
    safeInit("InitKillLoop", Core.InitKillLoop)

    if not Helpers.IsSessionValid(SessionToken) then
        return
    end

    safeInit("UI.Mount", UI.Mount)
    if not Helpers.IsSessionValid(SessionToken) then
        return
    end

    pcall(function()
        Services.StarterGui:SetCore("SendNotification", {
            Title = "Guard V3.8 Active",
            Text = "The Coffin Room boundaries were narrowed and a Height control was added.",
            Duration = 5,
        })
    end)
end

