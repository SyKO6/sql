local player = game.Players.LocalPlayer
local workspace = game.Workspace
local runService = game:GetService("RunService")
local uis = game:GetService("UserInputService")
local soundService = game:GetService("SoundService")

-- LIMPIEZA: Borrar highlights, labels y GUI anterior
local oldHighlights = workspace:FindFirstChild("CustomHighlights")
if oldHighlights then oldHighlights:Destroy() end
local oldGui = player.PlayerGui:FindFirstChild("BoostGui")
if oldGui then oldGui:Destroy() end

-- Highlights y Labels folder
local highlightFolder = Instance.new("Folder")
highlightFolder.Name = "CustomHighlights"
highlightFolder.Parent = workspace

-- Caches
local itemHighlights = {}
local monsterHighlights = {}
local generatorHighlights = {}
local playerHighlights = {}
local itemLabels = {}

-- Colores base
local yellow = Color3.new(1, 1, 0)
local red = Color3.new(1, 0, 0)
local white = Color3.new(1, 1, 1)
local green = Color3.new(0, 1, 0)
local purple = Color3.new(0.5, 0, 1)
local pink    = Color3.fromRGB(250, 138, 138)

-- Colores especiales para items
local cyan    = Color3.fromRGB(0, 220, 255)    -- celeste brillante
local magenta = Color3.fromRGB(255, 0, 200)
local orange = Color3.fromRGB(255, 140, 0)

-- Función para interpolar colores
local function lerpColor(c1, c2, t)
    return Color3.new(
        c1.R + (c2.R - c1.R) * t,
        c1.G + (c2.G - c1.G) * t,
        c1.B + (c2.B - c1.B) * t
    )
end

-- Nueva: Color del Ichor según progreso (rojo → amarillo → verde)
local function getIchorColor(progress)
    progress = math.clamp(progress, 0, 1)
    if progress <= 0.5 then
        return lerpColor(red, yellow, progress * 2)   -- 0% → 50%
    else
        return lerpColor(yellow, green, (progress - 0.5) * 2) -- 50% → 100%
    end
end

local function getOrCreateHighlight(adornee)
    local hl = Instance.new("Highlight")
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.OutlineTransparency = 0
    hl.FillTransparency = 0.8
    hl.Adornee = adornee
    hl.Parent = highlightFolder
    return hl
end

local function findMapModel(currentRoom)
    for _, child in ipairs(currentRoom:GetChildren()) do
        if child:IsA("Model") then
            if child:FindFirstChild("Items") or child:FindFirstChild("Monsters") or child:FindFirstChild("Generators") then
                return child
            end
        end
    end
    return nil
end

local function getItemColor(name)
    if name == "ResearchCapsule" or name == "Tape" then
        return cyan
    elseif name == "HealthKit" or name == "Bandage" then
        return magenta
    elseif name == "HolidayCollectibleItem" then
        return pink
    elseif name == "FakeCapsule" then
        return red
    elseif name == "ChocolateBox" or name == "PopBottle" or name == "JumperCable" or name == "Valve" then
        return orange
    else
        return yellow
    end
end

local function createOrUpdateItemLabel(model)
    if not model:IsA("Model") then return end
    if itemLabels[model] and itemLabels[model].Parent then return end

    local rootPart = model.PrimaryPart 
                  or model:FindFirstChild("HumanoidRootPart") 
                  or model:FindFirstChildWhichIsA("BasePart", true)
    
    if not rootPart then return end

    local itemColor = getItemColor(model.Name)

    local bb = Instance.new("BillboardGui")
    bb.Name = "ItemNameLabel"
    bb.Adornee = rootPart
    bb.AlwaysOnTop = true
    bb.Size = UDim2.new(0, 260, 0, 50)
    bb.StudsOffset = Vector3.new(0, 4.5, 0)
    bb.MaxDistance = 300
    bb.LightInfluence = 0
    bb.ResetOnSpawn = false
    bb.Parent = model

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, 0, 1, 0)
    text.BackgroundTransparency = 1
    text.TextTransparency = 0.5
    text.TextColor3 = itemColor
    text.TextStrokeTransparency = 0.65
    text.TextStrokeColor3 = Color3.new(0,0,0)
    text.Font = Enum.Font.SourceSansBold
    text.TextSize = 16
    text.Text = model.Name
    text.TextXAlignment = Enum.TextXAlignment.Center
    text.Parent = bb

    itemLabels[model] = bb

    local ancestryConn
    ancestryConn = model.AncestryChanged:Connect(function(_, parent)
        if parent == nil then
            if bb then bb:Destroy() end
            if ancestryConn then ancestryConn:Disconnect() end
            itemLabels[model] = nil
        end
    end)
end

local function updateStaticHighlights(mapModel)
    -- Items
    local currentItems = {}
    local itemsFolder = mapModel:FindFirstChild("Items")
    if itemsFolder then
        for _, model in ipairs(itemsFolder:GetChildren()) do
            if model:IsA("Model") then
                currentItems[model] = true
                
                local itemColor = getItemColor(model.Name)
                
                local hl = itemHighlights[model]
                if not hl then
                    hl = getOrCreateHighlight(model)
                    itemHighlights[model] = hl
                end
                hl.FillColor   = itemColor
                hl.OutlineColor = itemColor
                hl.Enabled = true
                
                createOrUpdateItemLabel(model)
            end
        end
    end

    for model, hl in pairs(itemHighlights) do
        if not currentItems[model] or not model.Parent then
            hl:Destroy()
            itemHighlights[model] = nil
        end
    end
    for model, bb in pairs(itemLabels) do
        if not currentItems[model] or not model.Parent then
            if bb then bb:Destroy() end
            itemLabels[model] = nil
        end
    end

    -- Monsters
    local currentMonsters = {}
    local monstersFolder = mapModel:FindFirstChild("Monsters")
    if monstersFolder then
        for _, model in ipairs(monstersFolder:GetChildren()) do
            if model:IsA("Model") then
                currentMonsters[model] = true
                local hl = monsterHighlights[model]
                if not hl then
                    hl = getOrCreateHighlight(model)
                    monsterHighlights[model] = hl
                end
                hl.FillColor = red
                hl.OutlineColor = red
                hl.Enabled = true
            end
        end
    end
    for model, hl in pairs(monsterHighlights) do
        if not currentMonsters[model] or not model.Parent then
            hl:Destroy()
            monsterHighlights[model] = nil
        end
    end

    -- Generators + Ichor color dinámico
    local currentGens = {}
    local gensFolder = mapModel:FindFirstChild("Generators")
    if gensFolder then
        for _, model in ipairs(gensFolder:GetChildren()) do
            if model:IsA("Model") then
                currentGens[model] = true

                local shouldShow = true
                local stats = model:FindFirstChild("Stats")
                if stats then
                    local completed = stats:FindFirstChild("Completed")
                    if completed and completed:IsA("BoolValue") and completed.Value then
                        shouldShow = false
                    end
                end

                local hl = generatorHighlights[model]
                if not hl then
                    hl = getOrCreateHighlight(model)
                    generatorHighlights[model] = hl
                end
                hl.FillColor = white
                hl.OutlineColor = white
                hl.Enabled = shouldShow

                -- Color dinámico Ichor
                if stats then
                    local currentVal = stats:FindFirstChild("CurrentAmount")
                    local requiredVal = stats:FindFirstChild("RequiredAmount")

                    local current = tonumber(currentVal and currentVal.Value) or 0
                    local required = tonumber(requiredVal and requiredVal.Value) or 1
                    local progress = (required > 0) and math.clamp(current / required, 0, 1) or 0

                    local ichorPart = model:FindFirstChild("Ichor", true)
                    if ichorPart and ichorPart:IsA("BasePart") then
                        ichorPart.Color = getIchorColor(progress)
                    end

                    local ichorFullPart = model:FindFirstChild("IchorFull", true)
                    if ichorFullPart and ichorFullPart:IsA("BasePart") then
                        ichorFullPart.Color = green
                    end
                end
            end
        end
    end

    for model, hl in pairs(generatorHighlights) do
        if not currentGens[model] or not model.Parent then
            hl:Destroy()
            generatorHighlights[model] = nil
        end
    end
end

-- Loop principal
task.spawn(function()
    warn("✅ Script iniciado - Ichor dinámico + anti-fog reforzado")
    while true do
        task.wait(0.2)
        local currentRoom = workspace:FindFirstChild("CurrentRoom")
        if currentRoom then
            local mapModel = findMapModel(currentRoom)
            if mapModel then
                updateStaticHighlights(mapModel)

                local monsterPositions = {}
                local monstersFolder = mapModel:FindFirstChild("Monsters")
                if monstersFolder then
                    for _, mon in ipairs(monstersFolder:GetChildren()) do
                        if mon:IsA("Model") then
                            local root = mon:FindFirstChild("HumanoidRootPart") or mon:FindFirstChildWhichIsA("BasePart")
                            if root then
                                table.insert(monsterPositions, root.Position)
                            end
                        end
                    end
                end

                local currentPlayers = {}
                local inGamePlayers = workspace:FindFirstChild("InGamePlayers")
                if inGamePlayers then
                    for _, model in ipairs(inGamePlayers:GetChildren()) do
                        if model:IsA("Model") then
                            currentPlayers[model] = true
                            local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
                            if root then
                                local pos = root.Position
                                local minDist = math.huge
                                for _, mPos in ipairs(monsterPositions) do
                                    minDist = math.min(minDist, (pos - mPos).Magnitude)
                                end

                                local progress = 0
                                if minDist <= 20 then
                                    progress = math.clamp((20 - minDist) / 10, 0, 1)
                                end

                                local isSelf = (model.Name == player.Name)
                                local hl = playerHighlights[model]

                                if isSelf then
                                    local trans = 1
                                    if minDist <= 20 then
                                        trans = 0.8 - progress * 0.4
                                    end
                                    if trans < 1 then
                                        if not hl then
                                            hl = getOrCreateHighlight(model)
                                            playerHighlights[model] = hl
                                        end
                                        hl.FillColor = purple
                                        hl.OutlineColor = purple
                                        hl.FillTransparency = trans
                                        hl.Enabled = true
                                    elseif hl then
                                        hl:Destroy()
                                        playerHighlights[model] = nil
                                    end
                                else
                                    if not hl then
                                        hl = getOrCreateHighlight(model)
                                        playerHighlights[model] = hl
                                    end
                                    local color = lerpColor(green, purple, progress)
                                    hl.FillColor = color
                                    hl.OutlineColor = color
                                    hl.FillTransparency = 0.8
                                    hl.Enabled = true
                                end
                            end
                        end
                    end
                end
                for model, hl in pairs(playerHighlights) do
                    if not currentPlayers[model] or not model.Parent then
                        hl:Destroy()
                        playerHighlights[model] = nil
                    end
                end
            end
        end
    end
end)

-- Cámara
player.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
player.CameraMaxZoomDistance = 2000
player.CameraMinZoomDistance = 0.5

-- BOTÓN SPEED BOOST
local screenGui = Instance.new("ScreenGui")
local offImageId = "rbxassetid://114656598788841"
local onImageId  = "rbxassetid://121073386967308"
screenGui.Name = "BoostGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("ImageButton")
button.Name = "SprintButton"
button.Size = UDim2.new(0, 85, 0, 85)
button.Position = UDim2.new(1, -70, 1, -70)
button.AnchorPoint = Vector2.new(1, 1)
button.BackgroundTransparency = 1
button.Image = offImageId
button.ImageColor3 = Color3.new(1,1,1)
button.ZIndex = 10
button.Parent = screenGui

local active = false
local isDragging = false
local connections = {}
local lastValidSpeed = 16
local originalSpeed = nil

player.CharacterRemoving:Connect(function()
    originalSpeed = nil
end)

local activateSound = Instance.new("Sound")
activateSound.SoundId = "rbxassetid://101380118548989"
activateSound.Volume = 1.0
activateSound.Parent = button

local deactivateSound = Instance.new("Sound")
deactivateSound.SoundId = "rbxassetid://101380118548989"
deactivateSound.Volume = 1.0
deactivateSound.Parent = button

local holdConnections = {}

button.InputBegan:Connect(function(input)
    if not (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
        return
    end

    local startTime = tick()
    local startPos = button.Position
    local startMouse = uis:GetMouseLocation()

    local holdTrack = runService.Heartbeat:Connect(function()
        if tick() - startTime >= 0.25 then
            isDragging = true

            local moveConn = uis.InputChanged:Connect(function(moveInput)
                if isDragging and (moveInput.UserInputType == Enum.UserInputType.MouseMovement or moveInput.UserInputType == Enum.UserInputType.Touch) then
                    local currentMouse = uis:GetMouseLocation()
                    local delta = currentMouse - startMouse
                    button.Position = UDim2.new(
                        startPos.X.Scale,
                        startPos.X.Offset + delta.X,
                        startPos.Y.Scale,
                        startPos.Y.Offset + delta.Y
                    )
                end
            end)

            table.insert(connections, moveConn)
            pcall(function() holdTrack:Disconnect() end)
        end
    end)

    table.insert(holdConnections, holdTrack)

    local endedConn = uis.InputEnded:Connect(function(endInput)
        if endInput == input then
            pcall(function() endedConn:Disconnect() end)

            for _, conn in ipairs(holdConnections) do
                pcall(function() conn:Disconnect() end)
            end
            holdConnections = {}

            if isDragging then
                isDragging = false
            else
                active = not active
                local char = player.Character
                if char then
                    local hum = char:FindFirstChildOfClass("Humanoid")
                    if hum then
                        if active then
                            button.Image = onImageId
                            activateSound:Play()
                            if hum.WalkSpeed >= 10 then
                                lastValidSpeed = hum.WalkSpeed
                            end
                            hum.WalkSpeed = 30
                        else
                            button.Image = offImageId
                            deactivateSound:Play()
                            hum.WalkSpeed = lastValidSpeed
                        end
                    end
                end
            end
        end
    end)

    table.insert(connections, endedConn)
end)

screenGui.Destroying:Connect(function()
    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    for _, conn in ipairs(holdConnections) do
        pcall(function() conn:Disconnect() end)
    end
end)

runService.Heartbeat:Connect(function()
    if active then
        local char = player.Character
        if char then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum and hum.WalkSpeed < 50 then
                hum.WalkSpeed = 50
            end
        end
    end
end)

-- === NO FOG + FULLBRIGHT ULTRA REFORZADO ===
local lighting = game:GetService("Lighting")

local function forceFullbrightAndNoFog()
    lighting.FogEnd = 1000000
    lighting.FogStart = 1000000
    lighting.Brightness = 1
    lighting.GlobalShadows = false
    lighting.Ambient = Color3.fromRGB(255, 255, 255)
    lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
    lighting.ColorShift_Top = Color3.new(0,0,0)
    lighting.ColorShift_Bottom = Color3.new(0,0,0)
    lighting.ClockTime = 12
    lighting.GeographicLatitude = 0

    -- Destruir Atmosphere y cualquier cosa con "fog"
    for _, obj in ipairs(lighting:GetChildren()) do
        if obj:IsA("Atmosphere") or obj.Name:lower():find("fog") or obj:IsA("FogEnd") or obj:IsA("FogStart") then
            obj:Destroy()
        end
    end
end

-- Forzar cada frame + inicial
runService.Heartbeat:Connect(forceFullbrightAndNoFog)
forceFullbrightAndNoFog()
