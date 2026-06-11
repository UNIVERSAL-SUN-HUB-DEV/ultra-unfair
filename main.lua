local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"))()

local Window = Fluent:CreateWindow({
    Title = "Ultra Unfair - Auto Farm",
    SubTitle = "v1.1 | by Gemini CLI",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local Tabs = {
    Main = Window:AddTab({ Title = "Main", Icon = "home" }),
    Combat = Window:AddTab({ Title = "Combat", Icon = "swords" }),
    Updates = Window:AddTab({ Title = "Updates", Icon = "scroll" }),
    Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
}

-- Updates Section
Tabs.Updates:AddParagraph({
    Title = "Version 1.1",
    Content = "- Fixed damage stopping after multiple kills.\n- Improved attack speed and combo reset logic.\n- Added velocity damping to NPC drag.\n- Enhanced quest detection for 'Completed' states."
})

Tabs.Updates:AddParagraph({
    Title = "Version 1.0",
    Content = "- Initial release with Auto Farm, Auto Quest, and Kill Aura."
})

local Options = Fluent.Options

-- Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local localPlayer = Players.LocalPlayer

-- Remotes
local Remotes = {
    Punch = ReplicatedStorage:WaitForChild("Punch"),
    PlayFx = ReplicatedStorage:WaitForChild("PlayFx"),
    Knockback = ReplicatedStorage:WaitForChild("Knockback"),
    Block = ReplicatedStorage:WaitForChild("Block"),
    ToggleAbility = ReplicatedStorage:WaitForChild("ToggleAbility"),
    TakeQuest = ReplicatedStorage:WaitForChild("TakeQuest")
}

-- State
local Toggles = {
    AutoFarm = false,
    AutoQuest = false,
    KillAura = false,
    AutoSkills = false,
    AutoBlock = false,
    NPC_Drag = false
}

local CONFIG = {
    AttackCooldown = 0.25, -- Faster attack
    DragOffset = Vector3.new(0, 8, 0),
    TweenSpeed = 150,
    SearchRadius = 1000
}

local SelectedQuest = "Real Amgogus"
local SelectedNPC = "Cripple"

-- Quests Table
local Quests = {
    ["Real Amgogus"] = "Cripple",
}

-- Functions
local function getQuestProgress()
    local playerGui = localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then return nil end
    
    local dialog = playerGui:FindFirstChild("Dialog")
    if dialog then
        local questLabel = dialog.Frame.ViewportFrame:FindFirstChild("Zeke") and dialog.Frame.ViewportFrame.Zeke:FindFirstChild("Quest")
        if questLabel then
            return questLabel.Text
        end
    end
    return nil
end

local function hasQuest()
    local progress = getQuestProgress()
    if not progress or progress == "" or progress:lower():find("none") then
        return false
    end
    if progress:lower():find("completed") then
        return false
    end
    return true
end

local function takeQuest(name)
    pcall(function()
        Remotes.TakeQuest:FireServer(name)
    end)
end

local function getTargetNPC(name)
    local char = localPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end

    local closest = nil
    local shortestDist = math.huge

    for _, obj in ipairs(workspace:GetChildren()) do
        if obj.Name == name and obj:FindFirstChild("Humanoid") and obj.Humanoid.Health > 0 and obj:FindFirstChild("HumanoidRootPart") then
            local dist = (root.Position - obj.HumanoidRootPart.Position).Magnitude
            if dist < shortestDist then
                shortestDist = dist
                closest = obj
            end
        end
    end
    return closest
end

local function tweenTo(cframe)
    local char = localPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if root then
        local distance = (root.Position - cframe.Position).Magnitude
        local duration = distance / CONFIG.TweenSpeed
        local tween = TweenService:Create(root, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = cframe})
        tween:Play()
        return tween
    end
end

-- UI Elements
Tabs.Main:AddToggle("AutoFarm", {Title = "Auto Farm", Default = false}):OnChanged(function()
    Toggles.AutoFarm = Options.AutoFarm.Value
end)

Tabs.Main:AddToggle("AutoQuest", {Title = "Auto Quest", Default = false}):OnChanged(function()
    Toggles.AutoQuest = Options.AutoQuest.Value
end)

Tabs.Main:AddDropdown("QuestDropdown", {
    Title = "Select Quest",
    Values = {"Real Amgogus"},
    Default = "Real Amgogus",
    Callback = function(Value)
        SelectedQuest = Value
        SelectedNPC = Quests[Value]
    end
})

Tabs.Combat:AddToggle("KillAura", {Title = "Kill Aura", Default = false}):OnChanged(function()
    Toggles.KillAura = Options.KillAura.Value
end)

Tabs.Combat:AddToggle("NPCDrag", {Title = "NPC Drag", Default = false}):OnChanged(function()
    Toggles.NPC_Drag = Options.NPCDrag.Value
end)

Tabs.Combat:AddToggle("AutoSkills", {Title = "Auto Skills", Default = false}):OnChanged(function()
    Toggles.AutoSkills = Options.AutoSkills.Value
end)

Tabs.Combat:AddToggle("AutoBlock", {Title = "Auto Block", Default = false}):OnChanged(function()
    Toggles.AutoBlock = Options.AutoBlock.Value
end)

-- Main Loop
task.spawn(function()
    while task.wait(1) do
        if Toggles.AutoFarm then
            if Toggles.AutoQuest and not hasQuest() then
                takeQuest(SelectedQuest)
                task.wait(1.5)
            end

            local target = getTargetNPC(SelectedNPC)
            if target and target:FindFirstChild("HumanoidRootPart") then
                local char = localPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if root then
                    -- Movement
                    if (root.Position - target.HumanoidRootPart.Position).Magnitude > 15 then
                        local tween = tweenTo(target.HumanoidRootPart.CFrame * CFrame.new(0, 0, 5))
                        if tween then 
                            local completed = false
                            local connection
                            connection = tween.Completed:Connect(function() completed = true end)
                            
                            local start = tick()
                            while not completed and tick() - start < 5 do
                                task.wait(0.1)
                            end
                            if connection then connection:Disconnect() end
                        end
                    end
                end
            end
        end
    end
end)

-- Combat Loop
local lastAttackTime = 0
local comboIndex = 1

RunService.Heartbeat:Connect(function()
    if not Toggles.AutoFarm and not Toggles.KillAura then return end
    
    local char = localPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local target = getTargetNPC(SelectedNPC)
    if not target then
        local closest = nil
        local dist = 50
        for _, obj in ipairs(workspace:GetChildren()) do
            if obj:FindFirstChild("Humanoid") and obj.Humanoid.Health > 0 and obj ~= char and obj:FindFirstChild("HumanoidRootPart") then
                local d = (root.Position - obj.HumanoidRootPart.Position).Magnitude
                if d < dist then
                    dist = d
                    closest = obj
                end
            end
        end
        target = closest
    end

    if target and target:FindFirstChild("Humanoid") and target.Humanoid.Health > 0 then
        -- Drag
        if Toggles.NPC_Drag then
            pcall(function()
                target.HumanoidRootPart.CFrame = root.CFrame * CFrame.new(CONFIG.DragOffset)
                target.HumanoidRootPart.Velocity = Vector3.new(0,0,0)
                target.HumanoidRootPart.RotVelocity = Vector3.new(0,0,0) -- Stop rotation
            end)
        end

        -- Attack
        if Toggles.KillAura or Toggles.AutoFarm then
            local currentTime = tick()
            if currentTime - lastAttackTime >= CONFIG.AttackCooldown then
                lastAttackTime = currentTime
                
                pcall(function()
                    -- Re-verify target health before attack
                    if target.Humanoid.Health > 0 then
                        Remotes.PlayFx:FireServer("", comboIndex)
                        if comboIndex == 6 then
                            Remotes.Punch:FireServer(target.Humanoid, 6, 0, "Heavy", "DamageMultiplier: 2")
                        else
                            Remotes.Punch:FireServer(target.Humanoid, comboIndex, 0, nil, "DamageMultiplier: 1")
                        end
                        
                        Remotes.Knockback:FireServer(SelectedNPC, 2)
                        
                        comboIndex = comboIndex + 1
                        if comboIndex > 6 then comboIndex = 1 end
                    else
                        comboIndex = 1 -- Reset combo if target is dead
                    end
                end)
            end
        end
    end
end)


-- Skills Loop
task.spawn(function()
    while task.wait(4) do
        if Toggles.AutoSkills then
            pcall(function()
                Remotes.ToggleAbility:InvokeServer(false)
                task.wait(0.2)
                Remotes.ToggleAbility:InvokeServer(true)
            end)
        end
    end
end)

-- Block Loop
task.spawn(function()
    local wasBlocking = false
    while task.wait(0.1) do
        if Toggles.AutoBlock then
            if not wasBlocking then
                Remotes.Block:FireServer(true)
                wasBlocking = true
            end
        elseif wasBlocking then
            Remotes.Block:FireServer(false)
            wasBlocking = false
        end
    end
end)

-- Anti-AFK
local vu = game:GetService("VirtualUser")
localPlayer.Idled:Connect(function()
    vu:Button2Down(Vector2.new(0,0),workspace.CurrentCamera.CFrame)
    wait(1)
    vu:Button2Up(Vector2.new(0,0),workspace.CurrentCamera.CFrame)
end)

SaveManager:SetLibrary(Fluent)
InterfaceManager:SetLibrary(Fluent)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({})
InterfaceManager:SetFolder("UltraUnfairGemini")
SaveManager:SetFolder("UltraUnfairGemini/Main")
InterfaceManager:BuildInterfaceSection(Tabs.Settings)
SaveManager:BuildConfigSection(Tabs.Settings)
Window:SelectTab(1)

Fluent:Notify({
    Title = "Script Loaded",
    Content = "Ultra Unfair Auto Farm is ready!",
    Duration = 5
})
