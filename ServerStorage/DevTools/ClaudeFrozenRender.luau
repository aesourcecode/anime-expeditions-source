-- CoreGui preview of ClaudeTests.FrozenUnitDisplay over a ViewportFrame copy of the
-- Winter map (read-only clones, no dim). MODE = "Scene" | "Map" | "Board" | "Closeup" |
-- "Captain"; SCALE = UIScale for the billboards
return function(MODE: string, SCALE: number, CAMERA: CFrame?)
    local CoreGui = game:GetService("CoreGui")

    if shared.ClaudeFrozenCleanup then
        pcall(shared.ClaudeFrozenCleanup)
        shared.ClaudeFrozenCleanup = nil
    end
    local old = CoreGui:FindFirstChild("ClaudeFrozenPreview")
    if old then
        old:Destroy()
    end

    local mapRoot = game.ServerStorage.Assets.Maps.WinterGamemode
    local markers = mapRoot.Winter
    local enemies = game.ServerStorage.Assets.Enemies
    local center = Vector3.new(3905, 64, 245)
    local viewportSize = workspace.CurrentCamera.ViewportSize

    local gui = Instance.new("ScreenGui")
    gui.Name = "ClaudeFrozenPreview"
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100

    local vf = Instance.new("ViewportFrame")
    vf.Size = UDim2.fromScale(1, 1)
    vf.BackgroundColor3 = Color3.fromRGB(176, 208, 236)
    vf.Ambient = Color3.fromRGB(205, 210, 220)
    vf.LightColor = Color3.fromRGB(255, 250, 240)
    vf.LightDirection = Vector3.new(-0.5, -1, -0.35)
    vf.Parent = gui

    local world = Instance.new("WorldModel")
    world.Parent = vf
    local function copyNear(folder: Instance, radius: number)
        for _, d in folder:GetDescendants() do
            if d:IsA("BasePart") and (d.Position - center).Magnitude < radius then
                local c = d:Clone()
                c:ClearAllChildren()
                for _, child in d:GetChildren() do
                    if
                        child:IsA("DataModelMesh")
                        or child:IsA("Decal")
                        or child:IsA("Texture")
                        or child:IsA("SurfaceAppearance")
                    then
                        child:Clone().Parent = c
                    end
                end
                c.Parent = world
            end
        end
    end
    copyNear(mapRoot.Ground, 400)
    copyNear(mapRoot.Environment, 300)
    copyNear(mapRoot.PathModel, 300)

    local function placeModel(name: string, position: Vector3, rotation: CFrame?)
        local source = enemies:FindFirstChild(name, true)
        if not source then
            return nil
        end
        local model = source:Clone()
        local _, size = model:GetBoundingBox()
        model:PivotTo(CFrame.new(position + Vector3.new(0, size.Y / 2, 0)) * (rotation or CFrame.identity))
        model.Parent = world
        return model, size
    end

    local camera = Instance.new("Camera")
    camera.FieldOfView = 50
    camera.Parent = vf
    vf.CurrentCamera = camera

    local function project(position: Vector3): Vector2
        local relative = camera.CFrame:PointToObjectSpace(position)
        local tanY = math.tan(math.rad(camera.FieldOfView) / 2)
        local aspect = viewportSize.X / viewportSize.Y
        local x = relative.X / (-relative.Z * tanY * aspect)
        local y = relative.Y / (-relative.Z * tanY)
        return Vector2.new((x + 1) / 2 * viewportSize.X, (1 - y) / 2 * viewportSize.Y)
    end

    local pkg = game.ReplicatedStorage.FusionPackage:Clone()
    local Fusion = require("@packages/Fusion")
    local State = require(pkg.State)
    local folder = pkg.Stories.ClaudeTests.FrozenUnitDisplay
    local Rules = require(game.ReplicatedStorage.Shared.WinterRules)
    local scope = Fusion.scoped(Fusion, State, {
        FrozenUnitBillboard = require(pkg.Components.Base.Bar.FrozenUnitBillboard),
        EnemyHealthBar = require(pkg.Components.Base.Bar.EnemyHealth)
    })
    local pool = Rules.Captives.Pool
    local CAPTIVE_HEALTH = 84_500
    local CAPTAIN_HEALTH = 1_270_000

    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.fromScale(1, 1)
    overlay.BackgroundTransparency = 1
    overlay.Parent = gui

    local function captive(index: number, percent: number, freed: boolean?)
        local data = pool[index]
        return scope:FrozenUnitBillboard({
            Name = data.Name,
            Health = CAPTIVE_HEALTH * percent / 100,
            MaxHealth = CAPTIVE_HEALTH,
            Bonus = { Stat = data.Bonus.Stat, Text = data.Text },
            Freed = freed,
            Animated = false
        })
    end
    local function captain(percent: number, wave: number, freed: boolean?)
        return scope:FrozenUnitBillboard({
            Name = Rules.Captain.Name,
            Health = CAPTAIN_HEALTH * percent / 100,
            MaxHealth = CAPTAIN_HEALTH,
            Captain = true,
            Wave = wave,
            ReleaseWave = Rules.Captain.ReleaseWave,
            Freed = freed,
            Animated = false
        })
    end
    -- The live enemy bar exactly as Game.EnemyHealth mounts it (no tags/status icons)
    local function enemyBar(name: string, health: number, maxHealth: number)
        local holder = Instance.new("Frame")
        holder.Size = UDim2.fromOffset(240, 24 + 24 + 4 + 16)
        holder.BackgroundTransparency = 1
        local bar = scope:EnemyHealthBar({
            Size = UDim2.fromOffset(240, 24),
            Position = UDim2.new(0.5, 0, 1, -8),
            AnchorPoint = Vector2.new(0.5, 1),
            EnemyStates = { Name = name, Health = health, MaxHealth = maxHealth },
            Detailed = true,
            DisplayTags = false,
            DisplayStatusEffects = false
        })
        bar.Parent = holder
        return holder
    end

    local function mountAt(worldPosition: Vector3, child: GuiObject)
        local point = project(worldPosition)
        local anchor = Instance.new("Frame")
        anchor.Size = UDim2.fromOffset(0, 0)
        anchor.Position = UDim2.fromOffset(point.X, point.Y)
        anchor.BackgroundTransparency = 1
        anchor.Parent = overlay
        local scale = Instance.new("UIScale")
        scale.Scale = SCALE
        scale.Parent = anchor
        child.AnchorPoint = Vector2.new(0.5, 1)
        child.Parent = anchor
    end

    local function sheet(rows: { { GuiObject } }, gapX: number, gapY: number)
        local holder = Instance.new("Frame")
        holder.Size = UDim2.fromOffset(viewportSize.X / SCALE, viewportSize.Y / SCALE)
        holder.Position = UDim2.fromScale(0.5, 0.5)
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.BackgroundTransparency = 1
        holder.Parent = overlay
        local scale = Instance.new("UIScale")
        scale.Scale = SCALE
        scale.Parent = holder
        local list = Instance.new("UIListLayout")
        list.HorizontalAlignment = Enum.HorizontalAlignment.Center
        list.VerticalAlignment = Enum.VerticalAlignment.Center
        list.SortOrder = Enum.SortOrder.LayoutOrder
        list.Padding = UDim.new(0, gapY)
        list.Parent = holder
        for rowIndex, items in rows do
            local row = Instance.new("Frame")
            row.AutomaticSize = Enum.AutomaticSize.XY
            row.Size = UDim2.new()
            row.BackgroundTransparency = 1
            row.LayoutOrder = rowIndex
            row.Parent = holder
            local rowList = Instance.new("UIListLayout")
            rowList.FillDirection = Enum.FillDirection.Horizontal
            rowList.VerticalAlignment = Enum.VerticalAlignment.Bottom
            rowList.SortOrder = Enum.SortOrder.LayoutOrder
            rowList.Padding = UDim.new(0, gapX)
            rowList.Parent = row
            for itemIndex, item in items do
                item.LayoutOrder = itemIndex
                item.Parent = row
            end
        end
    end

    local spots = markers.FrozenUnits:GetChildren()
    table.sort(spots, function(a, b)
        return a.Name < b.Name
    end)

    local function aim(default: CFrame)
        camera.CFrame = CAMERA or default
    end

    if MODE == "Scene" then
        aim(CFrame.lookAt(center + Vector3.new(-4, 58, 78), center + Vector3.new(0, 0, -4)))
        local states = { 100, 55, 12, 100 }
        for index, spot in spots do
            local _, size = placeModel("Hollow", spot.Position, spot.CFrame.Rotation)
            mountAt(spot.Position + Vector3.new(0, (size and size.Y or 6) + 1.25, 0), captive(index, states[index]))
        end
        local _, captainSize = placeModel("Starrk (Boss)", markers.Captain.Position, markers.Captain.CFrame.Rotation)
        mountAt(
            markers.Captain.Position + Vector3.new(0, (captainSize and captainSize.Y or 6) + 1.25, 0),
            captain(100, 12)
        )
        local pathSpot = center + Vector3.new(-40, 0, -10)
        local _, enemySize = placeModel("Hollow", pathSpot)
        mountAt(pathSpot + Vector3.new(0, (enemySize and enemySize.Y or 6) + 1.25, 0), enemyBar("Hollow", 3_200, 4_800))
    elseif MODE == "Map" then
        aim(CFrame.lookAt(center + Vector3.new(0, 60, 80), center))
    elseif MODE == "Board" then
        aim(CFrame.lookAt(center + Vector3.new(-70, 52, 150), center + Vector3.new(-70, 0, 70)))
        sheet({
            { captive(1, 100), captive(2, 55), captive(3, 12), captive(1, 0, true) },
            { captain(100, 12), captain(64, 20), captain(0, 21, true), enemyBar("Hollow", 3_200, 4_800) }
        }, 40, 16)
    elseif MODE == "Closeup" then
        aim(CFrame.lookAt(center + Vector3.new(-70, 40, 120), center + Vector3.new(-70, 0, 60)))
        sheet({
            { captive(1, 100), captive(2, 55) },
            { captive(3, 12), captive(1, 0, true) },
            { enemyBar("Hollow", 3_200, 4_800) }
        }, 40, 24)
    elseif MODE == "Captain" then
        aim(CFrame.lookAt(center + Vector3.new(-70, 40, 120), center + Vector3.new(-70, 0, 60)))
        sheet({
            { captain(100, 12) },
            { captain(64, 20) },
            { captain(0, 21, true) },
            { enemyBar("Hollow", 3_200, 4_800) }
        }, 40, 24)
    end

    gui.Parent = CoreGui
    shared.ClaudeFrozenCleanup = function()
        scope:doCleanup()
        pkg:Destroy()
        gui:Destroy()
    end
    task.wait(4)
    return `{MODE} x{SCALE} rendered, viewport {viewportSize}, parts {#world:GetChildren()}`
end
