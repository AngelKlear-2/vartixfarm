local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()

if not getgenv().VartixAuthed then
    local AuthWindow = Fluent:CreateWindow({
        Title = "VartixFarm Auth",
        SubTitle = "Введите пароль",
        TabWidth = 160,
        Size = UDim2.fromOffset(300, 150),
        Acrylic = true,
        Theme = "Dark",
        MinimizeKey = Enum.KeyCode.LeftControl
    })
    local AuthTab = AuthWindow:AddTab({ Title = "Авторизация", Icon = "lock" })
    AuthTab:AddInput("KeyInput", {
        Title = "Пароль",
        Default = "",
        Placeholder = "Vartix2026",
        Numeric = false,
        Finished = false,
        Callback = function(Value) end
    })
    AuthTab:AddButton({
        Title = "Войти",
        Callback = function()
            local key = AuthWindow:GetInput("KeyInput")
            if key == "Vartix2026" then
                getgenv().VartixAuthed = true
                Fluent:Notify({ Title = "Успех", Content = "Авторизация пройдена", Duration = 3 })
                task.wait(1)
                AuthWindow:Destroy()
                loadstring(game:HttpGet("https://raw.githubusercontent.com/AngelKlear-2/vartixfarm/refs/heads/main/Vartixfarm-deadrails.lua"))()
            else
                Fluent:Notify({ Title = "Ошибка", Content = "Неверный пароль", Duration = 3 })
            end
        end
    })
    return
end

getgenv().VartixFarm = getgenv().VartixFarm or {
    AutoExecute = true,
    TweenDuration = 20,
    HealThreshold = 70,
    BuyingSnakeOil = true,
    Running = false
}

local VF = getgenv().VartixFarm

local function getQueueOnTeleport()
    return queue_on_teleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport) or (delta and delta.queue_on_teleport)
end

local function notify(title, content)
    Fluent:Notify({ Title = title, Content = content, Duration = 5 })
end

local function safeTeleport(targetPosition)
    local player = game:GetService("Players").LocalPlayer
    local character = player.Character or player.CharacterAdded:Wait()
    local hrp = character:FindFirstChild("HumanoidRootPart")
    if hrp and targetPosition then
        local tweenInfo = TweenInfo.new(VF.TweenDuration / 10, Enum.EasingStyle.Linear)
        local tween = game:GetService("TweenService"):Create(hrp, tweenInfo, { CFrame = CFrame.new(targetPosition) })
        tween:Play()
        tween.Completed:Wait()
    end
end

local function selectCowboyClass()
    local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
    if remotes then
        local equipClass = remotes:FindFirstChild("EquipClass")
        if equipClass then
            pcall(function() equipClass:FireServer("Cowboy") end)
            task.wait(1)
        end
    end
end

local function buySnakeOil()
    if not VF.BuyingSnakeOil then return end
    print("[VartixFarm] Попытка покупки Snake Oil...")
    task.wait(0.5)
end

local function useSnakeOil()
    local player = game:GetService("Players").LocalPlayer
    local backpack = player:FindFirstChild("Backpack")
    local char = player.Character
    if not backpack or not char then return end
    for _, tool in ipairs(backpack:GetChildren()) do
        if tool.Name:lower():find("snake") then
            tool.Parent = char
            task.wait(0.1)
            tool:Activate()
            task.wait(0.5)
            return true
        end
    end
    return false
end

local function autoCollectBonds()
    local success, err = pcall(function()
        local RS = game:GetService("ReplicatedStorage")
        local world = require(RS.Shared.Universe.ECS.world)
        local comps = require(RS.Shared.Universe.ECS.components)
        local replicator = require(RS.Client.Universe.Replication.clientReplicator)
        local Remotes = require(RS.Shared.Universe.Remotes)
        local Event = RS.Shared.Universe.Network.RemoteEvent.Actionable
        local char = world:get_resource(comps.ClientStateResource).localCharacter
        if not char then return false end
        if not world:has(char, comps.Sack) then
            world:add(char, comps.Sack)
            world:set(char, comps.Sack, { contents = {}, maxContents = 10 })
        end
        local found = false
        for id = 1, 100000 do
            if world:has(id, comps.Storable) and world:get(id, comps.ObjectId) == "bond" then
                local sr = replicator:get_server_entity(id)
                if sr and sr ~= id then
                    Remotes.Store:FireServer(sr)
                    Remotes.Store:FireServer()
                    Event:FireServer(sr)
                    found = true
                    task.wait(0.1)
                end
            end
        end
        return found
    end)
    if not success then return false end
    return false
end

local function returnToLobby()
    print("[VartixFarm] Возврат в лобби...")
    local char = game:GetService("Players").LocalPlayer.Character
    if char and char:FindFirstChild("Humanoid") then
        char.Humanoid.Health = 0
    end
    task.wait(5)
end

local function startFarmLoop()
    if VF.Running then return end
    VF.Running = true
    task.spawn(function()
        while VF.Running do
            print("[VartixFarm] Начало нового цикла...")
            selectCowboyClass()
            buySnakeOil()
            local bondsAvailable = true
            while VF.Running and bondsAvailable do
                local player = game:GetService("Players").LocalPlayer
                local humanoid = player.Character and player.Character:FindFirstChild("Humanoid")
                if humanoid and humanoid.Health <= VF.HealThreshold then
                    useSnakeOil()
                end
                autoCollectBonds()
                task.wait(1)
                if not VF.Running or (humanoid and humanoid.Health <= 0) then
                    bondsAvailable = false
                end
            end
            if VF.Running then returnToLobby() end
            task.wait(2)
        end
    end)
end

local function stopFarmLoop()
    VF.Running = false
    print("[VartixFarm] Цикл остановлен")
end

local Window = Fluent:CreateWindow({
    Title = "VartixFarm | Dead Rails",
    SubTitle = "by VartixTM",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460),
    Acrylic = true,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

local MainTab = Window:AddTab({ Title = "Главная", Icon = "home" })

MainTab:AddToggle("AutoExecute", {
    Title = "Авто-перезапуск при телепортации (Delta)",
    Default = VF.AutoExecute,
    Callback = function(value)
        VF.AutoExecute = value
        if value then
            local qot = getQueueOnTeleport()
            if qot then
                local scriptUrl = "https://raw.githubusercontent.com/AngelKlear-2/vartixfarm/refs/heads/main/Vartixfarm-deadrails.lua"
                qot(string.format([[
                    if not game:IsLoaded() then game.Loaded:Wait() end
                    loadstring(game:HttpGet("%s"))()
                ]], scriptUrl))
                notify("VartixFarm", "Авто-перезапуск включен")
            else
                notify("VartixFarm", "Ваш экзекутор не поддерживает queue_on_teleport")
            end
        end
    end
})

MainTab:AddSlider("TweenDuration", {
    Title = "Скорость телепортации",
    Default = VF.TweenDuration,
    Min = 5,
    Max = 50,
    Rounding = 0,
    Callback = function(value)
        VF.TweenDuration = value
    end
})

MainTab:AddSlider("HealThreshold", {
    Title = "Порог лечения (HP)",
    Default = VF.HealThreshold,
    Min = 10,
    Max = 100,
    Rounding = 0,
    Callback = function(value)
        VF.HealThreshold = value
    end
})

MainTab:AddToggle("BuyingSnakeOil", {
    Title = "Покупать Snake Oil",
    Default = VF.BuyingSnakeOil,
    Callback = function(value)
        VF.BuyingSnakeOil = value
    end
})

MainTab:AddButton({
    Title = "▶ Запустить фарм",
    Callback = function()
        startFarmLoop()
        notify("VartixFarm", "Цикл фарма запущен")
    end
})

MainTab:AddButton({
    Title = "⏹ Остановить фарм",
    Callback = function()
        stopFarmLoop()
        notify("VartixFarm", "Цикл фарма остановлен")
    end
})
