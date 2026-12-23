--// Serviços
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

--// Configurações
local DAMAGE_AMOUNT = 5000000
local RESPAWN_DELAY = 1
local RANGE = 20 -- range de 20 studs

--// Lista de Enableds que vamos controlar
local enabledParts = {
    "Neck",
    "Right Shoulder",
    "Right Hip",
    "Left Shoulder",
    "Left Hip"
}

--// Criar GUI estilo YouTube
local ScreenGui = Instance.new("ScreenGui", LocalPlayer.PlayerGui)
ScreenGui.Name = "SCPKillerGui"

local MainFrame = Instance.new("Frame", ScreenGui)
MainFrame.Size = UDim2.new(0, 250, 0, 100)
MainFrame.Position = UDim2.new(0.3, 0, 0.3, 0)
MainFrame.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true

-- Título
local Title = Instance.new("TextLabel", MainFrame)
Title.Size = UDim2.new(1, 0, 0, 40)
Title.Text = "💀 SCP-173 Master Kill"
Title.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 18

-- Botão único
local Button = Instance.new("TextButton", MainFrame)
Button.Size = UDim2.new(1, -20, 0, 50)
Button.Position = UDim2.new(0, 10, 0, 45)
Button.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
Button.TextColor3 = Color3.fromRGB(255, 255, 255)
Button.Font = Enum.Font.GothamBold
Button.TextSize = 18
Button.Text = "Kill SCP-173 (Range 20)"
Button.AutoButtonColor = true

-- Função para matar SCP dentro do range aplicando TakeDamage em todas as partes
local function killSCPInRange()
    local npc = workspace:FindFirstChild("SCP-173")
    if npc and npc:FindFirstChild("Humanoid") then
        local hrp = npc:FindFirstChild("HumanoidRootPart")
        if hrp then
            local distance = (LocalPlayer.Character.HumanoidRootPart.Position - hrp.Position).Magnitude
            if distance <= RANGE then
                -- Desativa todos os Enableds
                if npc:FindFirstChild("Torso") then
                    for _, partName in ipairs(enabledParts) do
                        if npc.Torso:FindFirstChild(partName) then
                            npc.Torso[partName].Enabled = false
                        end
                    end
                end

                -- Aplica TakeDamage em todas as partes do modelo
                for _, part in ipairs(npc:GetDescendants()) do
                    if part:IsA("BasePart") then
                        if npc:FindFirstChild("Humanoid") then
                            npc.Humanoid:TakeDamage(DAMAGE_AMOUNT)
                        end
                    end
                end

                -- Respawn automático
                spawn(function()
                    wait(RESPAWN_DELAY)
                    if npc.Parent then npc:Destroy() end
                    print("SCP-173 respawnado!")
                end)
            else
                print("SCP-173 fora do range (20)")
            end
        end
    end
end

Button.MouseButton1Click:Connect(killSCPInRange)
