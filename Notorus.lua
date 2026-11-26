local ok, Rayfield = pcall(function()
    return loadstring(game:HttpGet('https://sirius.menu/rayfield'))()
end)

if not ok or not Rayfield then
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title = "Erro",
        Text = "Falha ao carregar Rayfield.",
        Duration = 5
    })
    return
end

local Window = Rayfield:CreateWindow({
    Name = "Notorus Hub",
    Icon = 0,
    LoadingTitle = "Carregando...",
    LoadingSubtitle = "Notorus Hub",
    ConfigurationSaving = { Enabled = false },
    KeySystem = false
})

local function safeBtn(tab, name, fn)
    tab:CreateButton({
        Name = name,
        Callback = function()
            local success, err = pcall(fn)
            if not success then
                Rayfield:Notify({ Title = "Erro", Content = tostring(err):sub(1,80), Duration = 5 })
            end
        end
    })
end

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")

-- ===================== MM2 ESP (JOGADORES + ARMA CAÍDA) =====================
local COLOR_GRAY   = Color3.fromRGB(150, 150, 150)
local COLOR_RED    = Color3.fromRGB(255, 50, 50)
local COLOR_BLUE   = Color3.fromRGB(50, 150, 255)
local COLOR_GREEN  = Color3.fromRGB(50, 255, 50)
local COLOR_YELLOW = Color3.fromRGB(255, 255, 0)

local cachedRoles = {}
local espCache = {}
local myRole = nil
local weaponEspCache = {}

local function detectMyRole()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char then return end
    local function checkTools(c)
        if not c then return nil end
        for _, t in ipairs(c:GetChildren()) do
            if t:IsA("Tool") then
                local n = t.Name:lower()
                if n:find("knife") or n:find("dagger") then return "Murderer" end
                if n:find("gun") or n:find("revolver") or n:find("pistol") then return "Sheriff" end
            end
        end
        return nil
    end
    local r = checkTools(char) or checkTools(backpack)
    if r then myRole = r end
end

local function tryCaptureRoles()
    detectMyRole()
    local specialFound = false
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            local backpack = plr:FindFirstChild("Backpack")
            if char then
                if not (cachedRoles[plr] and cachedRoles[plr] ~= "Innocent") then
                    local role = nil
                    for _, tool in ipairs(char:GetChildren()) do
                        if tool:IsA("Tool") then
                            local n = tool.Name:lower()
                            if n:find("knife") or n:find("dagger") then role = "Murderer" end
                            if n:find("gun") or n:find("revolver") or n:find("pistol") then role = "Sheriff" end
                        end
                    end
                    if not role and backpack then
                        for _, tool in ipairs(backpack:GetChildren()) do
                            if tool:IsA("Tool") then
                                local n = tool.Name:lower()
                                if n:find("knife") or n:find("dagger") then role = "Murderer" end
                                if n:find("gun") or n:find("revolver") or n:find("pistol") then role = "Sheriff" end
                            end
                        end
                    end
                    if role then cachedRoles[plr] = role; specialFound = true end
                else
                    specialFound = true
                end
            end
        end
    end
    if specialFound or myRole == "Murderer" or myRole == "Sheriff" then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and not cachedRoles[plr] then cachedRoles[plr] = "Innocent" end
        end
    end
end

local function getColor(plr)
    local role = cachedRoles[plr]
    if role == "Murderer" then return COLOR_RED end
    if role == "Sheriff" then return COLOR_BLUE end
    if role == "Innocent" then return COLOR_GREEN end
    return COLOR_GRAY
end

local function clearAll()
    for _, entry in pairs(espCache) do
        if entry.highlight then entry.highlight:Destroy() end
    end
    espCache = {}
    cachedRoles = {}
    myRole = nil
    for _, entry in pairs(weaponEspCache) do
        if entry.box then entry.box:Destroy() end
    end
    weaponEspCache = {}
end

local function updatePlayerESP()
    local players = Players:GetPlayers()
    local seen = {}
    for _, plr in ipairs(players) do
        if plr ~= LocalPlayer then
            local char = plr.Character
            if char then
                seen[plr] = true
                local color = getColor(plr)
                local entry = espCache[plr]
                if not entry then
                    local hl = Instance.new("Highlight")
                    hl.Name = "MM2_Role_ESP"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.75
                    hl.OutlineTransparency = 0
                    hl.Adornee = char
                    hl.FillColor = color
                    hl.OutlineColor = color
                    hl.Parent = game:GetService("CoreGui")
                    espCache[plr] = {highlight = hl, adornee = char, color = color}
                else
                    if entry.adornee ~= char then
                        entry.highlight.Adornee = char
                        entry.adornee = char
                    end
                    if entry.color ~= color then
                        entry.highlight.FillColor = color
                        entry.highlight.OutlineColor = color
                        entry.color = color
                    end
                end
            else
                if espCache[plr] then
                    if espCache[plr].highlight then espCache[plr].highlight:Destroy() end
                    espCache[plr] = nil
                end
            end
        end
    end
    for plr, entry in pairs(espCache) do
        if not seen[plr] then
            if entry.highlight then entry.highlight:Destroy() end
            espCache[plr] = nil
        end
    end
end

local function updateWeaponESP()
    local seen = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Tool") then
            local n = obj.Name:lower()
            local isWeapon = n:find("knife") or n:find("dagger") or n:find("gun") or n:find("revolver") or n:find("pistol")
            if isWeapon then
                local parent = obj.Parent
                local equipada = false
                if parent and parent:IsA("Model") and parent:FindFirstChildOfClass("Humanoid") then
                    equipada = true
                end
                if parent and parent:IsA("Backpack") then
                    equipada = true
                end
                if not equipada then
                    local handle = obj:FindFirstChild("Handle") or obj:FindFirstChildWhichIsA("BasePart")
                    if handle then
                        seen[obj] = true
                        local entry = weaponEspCache[obj]
                        if not entry then
                            local box = Instance.new("BoxHandleAdornment")
                            box.Name = "Notorus_Weapon_ESP"
                            box.Adornee = handle
                            box.Size = Vector3.new(3, 3, 3)
                            box.AlwaysOnTop = true
                            box.ZIndex = 5
                            box.Transparency = 0.3
                            box.Color3 = COLOR_YELLOW
                            box.Parent = game:GetService("CoreGui")
                            weaponEspCache[obj] = {box = box, adornee = handle}
                        else
                            if entry.adornee ~= handle then
                                entry.box.Adornee = handle
                                entry.adornee = handle
                            end
                        end
                    end
                end
            end
        end
    end
    for obj, entry in pairs(weaponEspCache) do
        if not seen[obj] then
            if entry.box then entry.box:Destroy() end
            weaponEspCache[obj] = nil
        end
    end
end

-- Loop único (jogadores + armas + reset de partida)
local espRunning = false
local espConn = nil
local espTimer, roleTimer = 0, 0
local lastMapName = nil
local lastToolCount = 0

local function startESP()
    if espRunning then return end
    espRunning = true
    espTimer, roleTimer = 0, 0
    lastMapName, lastToolCount = nil, 0
    espConn = RunService.Heartbeat:Connect(function(dt)
        if not espRunning then return end
        espTimer = espTimer + dt
        roleTimer = roleTimer + dt

        -- Reset automático: troca de mapa
        local currentMap = nil
        for _, obj in ipairs(workspace:GetChildren()) do
            local n = obj.Name:lower()
            if n:find("map") or n:find("house") or n:find("area") then currentMap = obj.Name; break end
        end
        if currentMap and lastMapName and currentMap ~= lastMapName then clearAll() end
        lastMapName = currentMap or lastMapName

        -- Reset automático: ninguém com ferramenta
        local toolCount = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            local char = plr.Character
            if char and char:FindFirstChildWhichIsA("Tool") then toolCount = toolCount + 1 end
        end
        if toolCount == 0 and lastToolCount > 0 then clearAll() end
        lastToolCount = toolCount

        if LocalPlayer.Character == nil and lastToolCount > 0 then clearAll() end

        if espTimer >= 0.3 then
            espTimer = 0
            updatePlayerESP()
            updateWeaponESP()
        end
        if roleTimer >= 0.5 then roleTimer = 0; tryCaptureRoles() end
    end)
end

local function stopESP()
    espRunning = false
    if espConn then espConn:Disconnect(); espConn = nil end
    clearAll()
end

-- ===================== COMBATE =====================
local Combat = Window:CreateTab("Combate", 4483362458)
safeBtn(Combat, "🎯 Aimbot + ESP", function() loadstring(game:HttpGet("https://raw.githubusercontent.com/parasopsays/Jam/refs/heads/main/beef"))() end)
safeBtn(Combat, "📐 Big Hitbox", function() loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-Big-Hitbox-19330"))() end)
safeBtn(Combat, "👊 Fling de Soco", function() loadstring(game:HttpGet("https://scriptblox.com/raw/Universal-Script-Velocity-Fling-with-direction-245941"))() end)

-- ===================== MOVIMENTO =====================
local Move = Window:CreateTab("Movimento", 4483362458)
safeBtn(Move, "🌀 TP TOOL", function() loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-TP-TOOL-213424"))() end)
safeBtn(Move, "🕊️ Fly Bypass (R15)", function() loadstring(game:HttpGet("https://scriptblox.com/raw/Universal-Script-Vencible-fly-gui-R15-210034"))() end)
Move:CreateSlider({ Name="🏃 WalkSpeed", Range={16,500}, Increment=1, CurrentValue=16, Callback=function(v) local h=game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=v end end })
Move:CreateSlider({ Name="🦘 JumpPower", Range={50,500}, Increment=1, CurrentValue=50, Callback=function(v) local h=game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid"); if h then h.JumpPower=v end end })
safeBtn(Move, "🌀 NoClip (Toggle)", function()
    local p = game.Players.LocalPlayer
    if _G.NoClipConn then _G.NoClipConn:Disconnect(); _G.NoClipConn = nil; return end
    _G.NoClipConn = RunService.Heartbeat:Connect(function()
        if p.Character then
            for _, v in pairs(p.Character:GetDescendants()) do
                if v:IsA("BasePart") then v.CanCollide = false end
            end
        end
    end)
end)

-- ===================== VISUAL =====================
local Vis = Window:CreateTab("Visual", 4483362458)
safeBtn(Vis, "🎨 Shaders RTX", function() loadstring(game:HttpGet("https://gist.githubusercontent.com/LickRazew/2d3f6937c63ba598f1858fba5a1ce39f/raw/"))() end)
safeBtn(Vis, "⚡ Flashback Cool", function() loadstring(game:HttpGet("https://raw.githubusercontent.com/0Ben1/fe./main/L"))() end)
safeBtn(Vis, "🔦 FullBright", function()
    game:GetService("Lighting").Brightness = 10
    game:GetService("Lighting").Ambient = Color3.fromRGB(255,255,255)
end)
safeBtn(Vis, "⚡ FPS Booster", function() loadstring(game:HttpGet("https://scriptblox.com/raw/Universal-Script-Fps-Booster-V3-Universal-Joshzz-56009"))() end)
Vis:CreateToggle({ Name = "📦 MM2 ESP (Jogadores + Arma Caída)", CurrentValue = false, Flag = "MM2ESP", Callback = function(state) if state then startESP() else stopESP() end end })

-- ===================== SCRIPTS =====================
local Scripts = Window:CreateTab("Scripts", 4483362458)
safeBtn(Scripts, "♾️ Infinity Yield", function() loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))() end)
safeBtn(Scripts, "👻 Invisibilidade", function() loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-Invisible-FE-19153"))() end)
safeBtn(Scripts, "👑 GOD MODE", function() loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-Fe-god-mode-32124"))() end)
safeBtn(Scripts, "🛡️ Anti-Fling", function() loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-anti-fling-script-241540"))() end)
safeBtn(Scripts, "👁️ Anti AFK", function()
    local VU = game:GetService("VirtualUser")
    LocalPlayer.Idled:Connect(function()
        VU:Button2Down(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
        task.wait(1)
        VU:Button2Up(Vector2.new(0,0), workspace.CurrentCamera.CFrame)
    end)
end)
safeBtn(Scripts, "💃 Emotes Free", function() loadstring(game:HttpGet("https://raw.githubusercontent.com/7yd7/Hub/refs/heads/Branch/GUIS/Emotes.lua"))() end)
safeBtn(Scripts, "📦 Bring Parts", function() loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-Bring-specific-named-part-134622"))() end)
safeBtn(Scripts, "🔪 Forsaken + MM2", function() loadstring(game:HttpGet("https://raw.githubusercontent.com/Joystickplays/psychic-octo-invention/main/source/yarhm/1.21/yarhm.lua"))() end)
safeBtn(Scripts, "🏠 Brookhaven", function() loadstring(game:HttpGet("https://raw.githubusercontent.com/KitUserss/DarkHub/refs/heads/main/carregamento"))() end)
safeBtn(Scripts, "🌪️ Natural Disaster", function() loadstring(game:HttpGet("https://pastebin.com/raw/Gk5jFVRK"))() end)
safeBtn(Scripts, "🔒 Shift Lock", function() loadstring(game:HttpGet("https://pastebin.com/raw/5Ce3YPsV"))() end)

-- ===================== BOTÃO FLUTUANTE DE VELOCIDADE =====================
safeBtn(Scripts, "⚡ Criar Botão de Velocidade", function()
    if _G.VelBtnGui and _G.VelBtnGui.Parent then
        Rayfield:Notify({Title="Velocidade", Content="O botão já está na tela!", Duration=2})
        return
    end

    _G.VelBtnGui = Instance.new("ScreenGui")
    _G.VelBtnGui.Name = "NotorusVelBtn"
    _G.VelBtnGui.Parent = game:GetService("CoreGui")
    _G.VelBtnGui.ResetOnSpawn = false
    _G.VelBtnGui.DisplayOrder = 999

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 60, 0, 60)
    btn.Position = UDim2.new(0.5, -30, 0.7, 0)
    btn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    btn.BackgroundTransparency = 0.2
    btn.Text = "⚡"
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 30
    btn.Font = Enum.Font.GothamBold
    btn.Active = true
    btn.Parent = _G.VelBtnGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 30)
    corner.Parent = btn

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Thickness = 2
    stroke.Parent = btn

    local dragging = false
    local dragStart, startPos
    btn.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = btn.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    game:GetService("UserInputService").InputChanged:Connect(function(input)
        if dragging then
            local delta = input.Position - dragStart
            btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)

    btn.MouseButton1Click:Connect(function()
        local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if h then
            h.WalkSpeed = 18.30
            btn.BackgroundColor3 = Color3.fromRGB(0, 200, 0)
            Rayfield:Notify({Title="Velocidade", Content="Velocidade ativada: 18.30", Duration=2})
            task.wait(0.5)
            btn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        end
    end)
end)

safeBtn(Scripts, "❌ Remover Botão de Velocidade", function()
    if _G.VelBtnGui then
        _G.VelBtnGui:Destroy()
        _G.VelBtnGui = nil
        Rayfield:Notify({Title="Velocidade", Content="Botão removido.", Duration=2})
    end
end)

-- ===================== LIMPAR SCRIPTS =====================
safeBtn(Scripts, "🧹 Limpar Scripts (só scripts, não o menu)", function()
    local removidos = 0
    local coreGui = game:GetService("CoreGui")

    local meusNomes = {
        ["Rayfield"] = true,
        ["RayfieldUI"] = true,
        ["RayfieldNotify"] = true,
        ["RayfieldKeySystem"] = true,
        ["NotorusClock"] = true,
        ["NotorusVelBtn"] = true,
    }

    local palavrasRoblox = {"touch", "control", "chat", "list", "backpack", "roblox", "topbar", "settings", "menu", "screen"}

    for _, gui in ipairs(coreGui:GetChildren()) do
        if gui:IsA("ScreenGui") then
            local nome = gui.Name
            local nomeLower = nome:lower()
            local remover = true

            if meusNomes[nome] then
                remover = false
            end

            if remover then
                pcall(function()
                    if gui:GetAttribute("Notorus_Protected") == true then
                        remover = false
                    end
                end)
            end

            if remover then
                for _, palavra in ipairs(palavrasRoblox) do
                    if nomeLower:find(palavra) then
                        remover = false
                        break
                    end
                end
            end

            if remover then
                pcall(function() gui:Destroy() end)
                removidos = removidos + 1
            end
        end
    end

    Rayfield:Notify({
        Title = "Limpar Scripts",
        Content = "Removidos "..removidos.." scripts. Menu, relógio e botões do Roblox intactos.",
        Duration = 4
    })
end)

-- ===================== MÚSICA =====================
local Music = Window:CreateTab("Música", 4483362458)
Music:CreateInput({
    Name = "ID da Música",
    PlaceholderText = "83707813531588",
    RemoveTextAfterFocusLost = false,
    Flag = "MusicID",
    Callback = function(t) _G.MusicID = t end
})

_G.CurrentSound = nil

Music:CreateSlider({
    Name = "Volume",
    Range = {0, 10},
    Increment = 1,
    Suffix = "vol",
    CurrentValue = 5,
    Flag = "MusicVolume",
    Callback = function(Value)
        if _G.CurrentSound then
            _G.CurrentSound.Volume = Value
        end
    end
})

safeBtn(Music, "🎵 Tocar", function()
    local id = _G.MusicID or "83707813531588"
    if _G.CurrentSound then
        _G.CurrentSound:Destroy()
    end
    local s = Instance.new("Sound")
    s.SoundId = "rbxassetid://" .. id
    s.Volume = 5
    s.Looped = true
    s.Parent = workspace
    s:Play()
    _G.CurrentSound = s
end)

safeBtn(Music, "⏹️ Parar", function()
    if _G.CurrentSound then
        _G.CurrentSound:Destroy()
        _G.CurrentSound = nil
    end
    for _, v in pairs(workspace:GetDescendants()) do
        if v:IsA("Sound") then
            v:Stop()
            v:Destroy()
        end
    end
end)

-- ===================== RELÓGIO =====================
local ClockGui = Instance.new("ScreenGui")
ClockGui.Name = "NotorusClock"
ClockGui.Parent = game:GetService("CoreGui")
ClockGui.ResetOnSpawn = false
ClockGui:SetAttribute("Notorus_Protected", true)

local ClockFrame = Instance.new("Frame")
ClockFrame.Size = UDim2.new(0, 80, 0, 30)
ClockFrame.Position = UDim2.new(1, -90, 0, 10)
ClockFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
ClockFrame.BackgroundTransparency = 0.2
ClockFrame.BorderSizePixel = 0
ClockFrame.Parent = ClockGui

local ClockCorner = Instance.new("UICorner")
ClockCorner.CornerRadius = UDim.new(0, 6)
ClockCorner.Parent = ClockFrame

local ClockLabel = Instance.new("TextLabel")
ClockLabel.Size = UDim2.new(1, 0, 1, 0)
ClockLabel.BackgroundTransparency = 1
ClockLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
ClockLabel.Font = Enum.Font.GothamBold
ClockLabel.TextSize = 15
ClockLabel.Text = "00:00"
ClockLabel.Parent = ClockFrame

task.spawn(function()
    while ClockGui.Parent do
        local t = os.date("*t")
        ClockLabel.Text = string.format("%02d:%02d", t.hour, t.min)
        task.wait(1)
    end
end)

Rayfield:Notify({ Title="Notorus Hub", Content="Menu carregado!", Duration=5 })
