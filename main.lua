local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"))()

local Window = Fluent:CreateWindow({
    Title = "Ultra Unfair - Auto Farm",
    SubTitle = "v2.1 | BY DORACKE - DORAEMON",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local Tabs = {
    Home = Window:AddTab({ Title = "Home", Icon = "home" }),
    Main = Window:AddTab({ Title = "Main", Icon = "home" }),
    Combat = Window:AddTab({ Title = "Combat", Icon = "swords" }),
    Stats = Window:AddTab({ Title = "Stats", Icon = "bar-chart" }),
    Misc = Window:AddTab({ Title = "Misc", Icon = "box" }),
    Teleport = Window:AddTab({ Title = "Teleport", Icon = "map-pin" }),
    Updates = Window:AddTab({ Title = "Updates", Icon = "scroll" }),
    Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
}

-- Updates Section
Tabs.Updates:AddParagraph({
    Title = "Version 2.1 (Force Complete)",
    Content = "- Added a 'Spam Complete Quest' toggle in the Main tab. This continuously fires the 'Completed' remote, allowing you to force-complete quests either after 5 kills or every single kill as an exploit/fallback."
})

Tabs.Updates:AddParagraph({
    Title = "Version 2.0 (Ultimate Loop & Auto-Roll)",
    Content = "- BULLETPROOF QUESTS: The auto-quest loop has been completely rewritten. It now instantly fires 'Completed' and retakes the quest without accidentally abandoning it or resetting to 0.\n- Added Auto Roll (Tickets) to the Misc tab to automatically spend your stored tickets for abilities."
})

Tabs.Updates:AddParagraph({
    Title = "Version 1.9 (Home Dashboard)",
    Content = "- Added Home Tab with Execution Counter, Live Playtime, and Player Info.\n- Script execution data is now persistently saved in your workspace folder."
})

Tabs.Updates:AddParagraph({
    Title = "Version 1.8 (Auto Potential)",
    Content = "- Added Auto Potential to automatically use your Potential Tokens and upgrade your aura potential.\n- Live Stats dashboard now seamlessly tracks Potential Tokens usage."
})

Tabs.Updates:AddParagraph({
    Title = "Version 1.6 & 1.7 (Quest Sync & Live Stats)",
    Content = "- Added Live Player Stats dashboard.\n- Fixed Quest rubber-banding by explicitly pausing combat while turning in quests.\n- Fixed Auto Achieve & Auto Spin logic."
})

local Options = Fluent.Options

-- Services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local localPlayer = Players.LocalPlayer

-- Remotes
local Remotes = {
    Punch = ReplicatedStorage:WaitForChild("Punch"),
    PlayFx = ReplicatedStorage:WaitForChild("PlayFx"),
    Knockback = ReplicatedStorage:WaitForChild("Knockback"),
    Block = ReplicatedStorage:WaitForChild("Block"),
    ToggleAbility = ReplicatedStorage:WaitForChild("ToggleAbility"),
    TakeQuest = ReplicatedStorage:WaitForChild("TakeQuest"),
    StatPoint = ReplicatedStorage:WaitForChild("StatPoint"),
    SpinWheel = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SpinWheel"),
    Achieved = ReplicatedStorage:WaitForChild("Achieved"),
    PotentialToken = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PotentialToken"),
    Reroll = ReplicatedStorage:WaitForChild("Reroll")
}

-- State
local Toggles = {
    AutoFarm = false,
    AutoQuest = false,
    SpamComplete = false,
    AutoCollect = false,
    KillAura = false,
    AutoSkills = false,
    AutoBlock = false,
    NPC_Drag = false,
    AutoSpin = false,
    AutoAchieve = false,
    AutoRoll = false,
    AutoPotential = false,
    AutoStats = {
        Power = false,
        Defense = false,
        Speed = false,
        Recovery = false,
        Trick = false
    }
}

local CONFIG = {
    AttackCooldown = 0.25,
    DragOffset = Vector3.new(0, 8, 0),
    TweenSpeed = 150,
    SearchRadius = 1500
}

-- Quest Mapping
local QuestData = {
    ["Real Amgogus"] = {Targets = "Cripple", NPC_Pos = Vector3.new(-130, 287, 769)},
    ["Gaming Disorder"] = {Targets = "Clown,Crail", NPC_Pos = Vector3.new(-52, 284, 1087)},
    ["Kingdom"] = {Targets = "Blyke,Remi", NPC_Pos = Vector3.new(-69, 285, 422)},
    ["Rigged Game"] = {Targets = "Arlo,John,Vaughn", NPC_Pos = Vector3.new(53, 284, 1493)},
    ["Trouble in the backrooms"] = {Targets = "Seer", NPC_Pos = Vector3.new(-77, 284, 175)},
    ["Something is in the sewers"] = {Targets = "Cultist", NPC_Pos = Vector3.new(-205, 284, 1283)},
    ["Cooking some crossovers"] = {Targets = "Thunderclap", NPC_Pos = Vector3.new(358, 284, 1101)},
    ["Troubles from another timeline"] = {Targets = "Roku", NPC_Pos = Vector3.new(-400, 285, 1282)},
    ["From another world"] = {Targets = "Otherworlders", NPC_Pos = Vector3.new(310, 284, 360)},
    ["Ultra Fair"] = {Targets = "God", NPC_Pos = Vector3.new(160, 284, 175)},
    ["Alien Threat"] = {Targets = "Boros", NPC_Pos = Vector3.new(158, 278, 176)},
    ["Some sorcery is going on"] = {Targets = "Ryomen", NPC_Pos = Vector3.new(-211, 280, 316)}
}

local SelectedQuest = "Real Amgogus"
local SelectedNPCs = {"Cripple"}

-- Functions
local function formatNumber(n)
    if not n then return "0" end
    if n >= 10^15 then return string.format("%.1fQ", n / 10^15) end
    if n >= 10^12 then return string.format("%.1fT", n / 10^12) end
    if n >= 10^9 then return string.format("%.1fB", n / 10^9) end
    if n >= 10^6 then return string.format("%.1fM", n / 10^6) end
    if n >= 10^3 then return string.format("%.1fK", n / 10^3) end
    return tostring(n)
end

local function getQuestProgress()
    local playerGui = localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then return nil end
    
    local mainGui = playerGui:FindFirstChild("Gui")
    if mainGui then
        local questFrame = mainGui:FindFirstChild("Quest")
        if questFrame and questFrame.Visible and questFrame:FindFirstChild("name") then
            return questFrame.name.Text
        end
    end
    
    return nil
end

local function hasQuest()
    local progress = getQuestProgress()
    if not progress or progress == "" or progress:lower():find("none") then
        return false
    end
    return true
end

local function isQuestCompleted()
    local playerGui = localPlayer:FindFirstChild("PlayerGui")
    if not playerGui then return false end
    
    local mainGui = playerGui:FindFirstChild("Gui")
    if mainGui then
        local questFrame = mainGui:FindFirstChild("Quest")
        if questFrame and questFrame.Visible then
            local text = questFrame.name.Text:lower()
            if text:find("completed") or text:find("return") then return true end
            
            -- Check dynamic objectives
            local folder = questFrame:FindFirstChild("Folder")
            if folder then
                local allDone = true
                local found = false
                for _, desc in ipairs(folder:GetDescendants()) do
                    if desc:IsA("TextLabel") then
                        local c, m = desc.Text:match("(%d+)/(%d+)")
                        if c and m then
                            found = true
                            if tonumber(c) < tonumber(m) then
                                allDone = false
                            end
                        end
                    end
                end
                if found and allDone then return true end
            end
        end
    end
    return false
end

local function takeQuest(name)
    pcall(function()
        Remotes.TakeQuest:FireServer(name)
    end)
end

local function getTargetNPC()
    local char = localPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end

    local closest = nil
    local shortestDist = math.huge

    for _, obj in ipairs(workspace:GetChildren()) do
        -- Only target models directly in workspace (skips immortal Quest NPCs inside folders)
        if obj:IsA("Model") and obj ~= char and obj:FindFirstChild("Humanoid") and obj.Humanoid.Health > 0 and obj:FindFirstChild("HumanoidRootPart") then
            local isTarget = false
            
            for _, name in pairs(SelectedNPCs) do
                if obj.Name:find(name) then
                    isTarget = true
                    break
                end
            end

            if isTarget then
                local dist = (root.Position - obj.HumanoidRootPart.Position).Magnitude
                if dist < shortestDist then
                    shortestDist = dist
                    closest = obj
                end
            end
        end
    end
    
    -- Fallback for Kill Aura if quest target not found
    if not closest and Toggles.KillAura then
        for _, obj in ipairs(workspace:GetChildren()) do
            if obj:IsA("Model") and obj ~= char and obj:FindFirstChild("Humanoid") and obj.Humanoid.Health > 0 and obj:FindFirstChild("HumanoidRootPart") then
                local dist = (root.Position - obj.HumanoidRootPart.Position).Magnitude
                if dist < shortestDist then
                    shortestDist = dist
                    closest = obj
                end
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

-- File & Executions Logic
local execCount = 1
pcall(function()
    if isfolder and makefolder and readfile and writefile then
        if not isfolder("UltraUnfairGemini") then
            makefolder("UltraUnfairGemini")
        end
        if isfile("UltraUnfairGemini/Executions.txt") then
            local count = tonumber(readfile("UltraUnfairGemini/Executions.txt"))
            if count then execCount = count + 1 end
        end
        writefile("UltraUnfairGemini/Executions.txt", tostring(execCount))
    end
end)

-- UI Elements: Home
local executorName = identifyexecutor and identifyexecutor() or "Unknown Executor"

Tabs.Home:AddParagraph({
    Title = "Welcome, " .. localPlayer.DisplayName .. " (@" .. localPlayer.Name .. ")",
    Content = string.format("Account Age: %d days\nUser ID: %s", localPlayer.AccountAge, tostring(localPlayer.UserId))
})

local SessionInfo = Tabs.Home:AddParagraph({
    Title = "Session Info",
    Content = string.format("Executor: %s\nTimes Injected: %d\nPlaytime: 00:00:00", executorName, execCount)
})

local LiveStats = Tabs.Home:AddParagraph({
    Title = "Live Player Stats",
    Content = "Loading Data..."
})

-- Format Time
local function formatTime(seconds)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = math.floor(seconds % 60)
    return string.format("%02d:%02d:%02d", h, m, s)
end

local startTime = tick()

task.spawn(function()
    while task.wait(1) do
        -- Update Playtime
        pcall(function()
            local elapsed = tick() - startTime
            SessionInfo:SetDesc(string.format("Executor: %s\nTimes Injected: %d\nPlaytime: %s", executorName, execCount, formatTime(elapsed)))
        end)
        
        -- Update Live Stats
        pcall(function()
            local statsVal = localPlayer:FindFirstChild("Stats")
            if statsVal and statsVal:IsA("StringValue") then
                local data = HttpService:JSONDecode(statsVal.Value)
                local mLevel = data.MasteryLevel or 0
                local money = data.Money or 0
                local pTokens = data.PotentialTokens or 0
                local cQuest = (data.Quest and data.Quest.Name) or "None"
                
                LiveStats:SetDesc(
                    string.format("Level: %s | Money: $%s\nTokens: %s | Active Quest: %s",
                    formatNumber(mLevel), formatNumber(money), formatNumber(pTokens), cQuest)
                )
            end
        end)
    end
end)

-- UI Elements: Main
Tabs.Main:AddToggle("AutoFarm", {Title = "Auto Farm", Default = false}):OnChanged(function()
    Toggles.AutoFarm = Options.AutoFarm.Value
end)

Tabs.Main:AddToggle("AutoQuest", {Title = "Auto Quest", Default = false}):OnChanged(function()
    Toggles.AutoQuest = Options.AutoQuest.Value
end)

Tabs.Main:AddToggle("SpamComplete", {Title = "Spam Complete Quest", Default = false}):OnChanged(function()
    Toggles.SpamComplete = Options.SpamComplete.Value
end)

Tabs.Main:AddToggle("AutoCollect", {Title = "Auto Collect Drops", Default = false}):OnChanged(function()
    Toggles.AutoCollect = Options.AutoCollect.Value
end)

local QuestDropdown = Tabs.Main:AddDropdown("QuestDropdown", {
    Title = "Select Quest",
    Values = {"Real Amgogus", "Gaming Disorder", "Kingdom", "Rigged Game", "Trouble in the backrooms", "Something is in the sewers", "Troubles from another timeline", "Cooking some crossovers", "From another world", "Ultra Fair", "Alien Threat", "Some sorcery is going on"},
    Default = "Real Amgogus",
    Callback = function(Value)
        SelectedQuest = Value
        SelectedNPCs = string.split(QuestData[Value].Targets, ",")
    end
})

-- UI Elements: Combat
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

-- UI Elements: Stats
for _, stat in pairs({"Power", "Defense", "Speed", "Recovery", "Trick"}) do
    Tabs.Stats:AddToggle("AutoStat"..stat, {Title = "Auto "..stat, Default = false}):OnChanged(function()
        Toggles.AutoStats[stat] = Options["AutoStat"..stat].Value
    end)
end

Tabs.Stats:AddToggle("AutoPotential", {Title = "Auto Upgrade Potential", Default = false}):OnChanged(function()
    Toggles.AutoPotential = Options.AutoPotential.Value
end)

-- UI Elements: Misc
Tabs.Misc:AddToggle("AutoSpin", {Title = "Auto Spin Wheel", Default = false}):OnChanged(function()
    Toggles.AutoSpin = Options.AutoSpin.Value
end)

Tabs.Misc:AddToggle("AutoAchieve", {Title = "Auto Claim Achievements", Default = false}):OnChanged(function()
    Toggles.AutoAchieve = Options.AutoAchieve.Value
end)

Tabs.Misc:AddToggle("AutoRoll", {Title = "Auto Roll (Tickets)", Default = false}):OnChanged(function()
    Toggles.AutoRoll = Options.AutoRoll.Value
end)

-- UI Elements: Teleport
for qName, qData in pairs(QuestData) do
    Tabs.Teleport:AddButton({
        Title = "Quest: "..qName,
        Description = "Teleport to NPC",
        Callback = function()
            local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
            if root then
                root.CFrame = CFrame.new(qData.NPC_Pos)
            end
        end
    })
end

-- Loops
local doingQuest = false

-- Spam Complete Loop
task.spawn(function()
    while task.wait(0.5) do
        if Toggles.SpamComplete then
            pcall(function()
                Remotes.TakeQuest:FireServer("Completed")
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(0.5) do
        if Toggles.AutoFarm then
            if Toggles.AutoQuest then
                local questActive = hasQuest()
                local questDone = isQuestCompleted()
                
                if not questActive or questDone then
                    doingQuest = true
                    
                    if questDone then
                        takeQuest("Completed")
                        task.wait(1)
                    end
                    
                    if not hasQuest() then
                        local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
                        local npcPos = QuestData[SelectedQuest].NPC_Pos
                        
                        -- Optional: Tween to NPC if too far to secure the quest remote
                        if root and (root.Position - npcPos).Magnitude > 25 then
                            local tween = tweenTo(CFrame.new(npcPos))
                            if tween then
                                local completed = false
                                local conn
                                conn = tween.Completed:Connect(function() completed = true end)
                                local start = tick()
                                while not completed and tick() - start < 15 do task.wait(0.1) end
                                if conn then conn:Disconnect() end
                            end
                        end
                        
                        -- Fire only if we still don't have a quest to avoid Abandoning
                        if not hasQuest() then
                            takeQuest(SelectedQuest)
                            task.wait(1)
                        end
                    end
                    
                    doingQuest = false
                    continue -- Skip target finding for this tick
                else
                    doingQuest = false
                end
            else
                doingQuest = false
            end

            if not doingQuest then
                local target = getTargetNPC()
                if target and target:FindFirstChild("HumanoidRootPart") then
                    local char = localPlayer.Character
                    local root = char and char:FindFirstChild("HumanoidRootPart")
                    if root then
                        if (root.Position - target.HumanoidRootPart.Position).Magnitude > 30 then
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
    end
end)

local lastAttackTime = 0
local comboIndex = 1

RunService.Heartbeat:Connect(function()
    if not Toggles.AutoFarm and not Toggles.KillAura then return end
    if doingQuest and not Toggles.KillAura then return end -- Stop attacking if travelling to quest NPC
    
    local char = localPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    local target = getTargetNPC()

    if target and target:FindFirstChild("Humanoid") and target.Humanoid.Health > 0 then
        -- Drag
        if Toggles.NPC_Drag then
            pcall(function()
                target.HumanoidRootPart.CFrame = root.CFrame * CFrame.new(CONFIG.DragOffset)
                target.HumanoidRootPart.Velocity = Vector3.new(0,0,0)
                target.HumanoidRootPart.RotVelocity = Vector3.new(0,0,0)
            end)
        end

        -- Attack
        local currentTime = tick()
        if currentTime - lastAttackTime >= CONFIG.AttackCooldown then
            lastAttackTime = currentTime
            
            pcall(function()
                if target.Humanoid.Health > 0 then
                    local cancellations = 0
                    if char:FindFirstChild("Cancellations") then
                        cancellations = char.Cancellations.Value
                    end
                    
                    Remotes.PlayFx:FireServer("", comboIndex)
                    if comboIndex == 6 then
                        Remotes.Punch:FireServer(target.Humanoid, 6, cancellations, "Heavy", "DamageMultiplier: 2")
                    else
                        Remotes.Punch:FireServer(target.Humanoid, comboIndex, cancellations, nil, "DamageMultiplier: 1")
                    end
                    
                    local safeName = target.Name
                    for _, n in pairs(SelectedNPCs) do
                        if target.Name:find(n) then
                            safeName = n
                            break
                        end
                    end
                    Remotes.Knockback:FireServer(safeName, 2)
                    
                    comboIndex = comboIndex + 1
                    if comboIndex > 6 then comboIndex = 1 end
                else
                    comboIndex = 1
                end
            end)
        end
    end
end)

-- Auto Collect
task.spawn(function()
    while task.wait(0.5) do
        if Toggles.AutoCollect then
            pcall(function()
                local char = localPlayer.Character
                local root = char and char:FindFirstChild("HumanoidRootPart")
                local drops = workspace:FindFirstChild("drops")
                
                if root and drops and firetouchinterest then
                    for _, drop in ipairs(drops:GetDescendants()) do
                        if drop:IsA("BasePart") and drop:FindFirstChild("TouchInterest") then
                            firetouchinterest(root, drop, 0)
                            task.wait()
                            firetouchinterest(root, drop, 1)
                        end
                    end
                end
            end)
        end
    end
end)

-- Stats Loop
task.spawn(function()
    while task.wait(2) do
        for stat, enabled in pairs(Toggles.AutoStats) do
            if enabled then
                pcall(function()
                    Remotes.StatPoint:InvokeServer(stat)
                end)
            end
        end
    end
end)

-- Misc Loops
task.spawn(function()
    while task.wait(5) do
        if Toggles.AutoSpin then
            pcall(function()
                if localPlayer:FindFirstChild("WheelSpins") and localPlayer.WheelSpins.Value > 0 then
                    Remotes.SpinWheel:InvokeServer("Roll")
                end
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(5) do
        if Toggles.AutoRoll then
            pcall(function()
                Remotes.Reroll:InvokeServer()
            end)
        end
    end
end)

task.spawn(function()
    while task.wait(10) do
        if Toggles.AutoAchieve then
            pcall(function()
                -- Real achievement names found from decompiled Info module
                local achieves = {"Rank Up", "Aura Pro", "Face Puncher", "Skilled Fighter", "Boss Slayer"}
                for _, ach in ipairs(achieves) do
                    Remotes.Achieved:InvokeServer(ach)
                    task.wait(0.2)
                end
            end)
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
    Title = "Ultra Unfair v2.1",
    Content = "Ultimate Auto Farm Loaded!",
    Duration = 5
})
