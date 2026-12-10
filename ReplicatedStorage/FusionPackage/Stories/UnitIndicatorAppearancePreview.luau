-- Isolated world-space review fixture. Does not move the camera or change player data.
-- require(thisModule)({Origin = Vector3.new(...)}) returns {Cleanup, Models}.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")
local Appearance = require(ReplicatedStorage.Shared.UnitIndicatorAppearance)
local Fusion = require("@packages/Fusion")
local Hitbox = require(Package.Components.Game.HitboxIndicator.GameUnit)
local Range = require(Package.Components.Game.RangeIndicator.GameUnit)
local State = require(Package.State)
local Zone = require(Package.Components.Game.ZoneIndicator)

return function(options)
    options = options or {}
    local origin = options.Origin or Vector3.new(0, -10000, 0)
    local scope = Fusion.scoped(Fusion, State)
    local models = {}
    local fixtures = {
        { Label = "Original Equipment", Equipment = "KenpachiEquipment" },
        { Label = "Sword · Crimson Default", Equipment = "KenpachiEquipment2" },
        { Label = "Sword · Custom Blue", Equipment = "KenpachiEquipment2", Color = "AOEColorBlue" }
    }

    for index, fixture in fixtures do
        local center = origin + Vector3.new((index - 2) * 34, 0, 0)
        local model = Instance.new("Model")
        model.Name = fixture.Label
        local anchor = Instance.new("Part")
        anchor.Name = "HumanoidRootPart"
        anchor.Size = Vector3.new(1, 1, 1)
        anchor.Transparency = 1
        anchor.Anchored = true
        anchor.CanCollide = false
        anchor.CanQuery = false
        anchor.CFrame = CFrame.new(center)
        anchor.Parent = model
        model.PrimaryPart = anchor
        model:SetAttribute("BoundingBoxSize", Vector3.new(1, 1, 1))
        model.Parent = workspace
        table.insert(scope, model)
        table.insert(models, model)

        local equipment = { ["1"] = { Asset = fixture.Equipment } }
        local data = {
            UnitData = { Asset = "KenpachiEVO", AOEColor = fixture.Color },
            EquipmentData = equipment,
            CurrentStats = { Range = 14, HitboxSize = 8, HitboxType = "Circle" },
            TargetPosition = center + Vector3.new(0, 0, -9)
        }
        Range(scope, { GameUnit = model, GameUnitData = data })
        Hitbox(scope, { GameUnit = model, GameUnitData = data })
        Zone(scope, {
            Parent = model,
            CFrame = CFrame.new(center + Vector3.new(0, 0.05, 0)),
            Size = 5,
            Color = Appearance.GetZoneColor(equipment, "Demons Presence", Color3.new(0.952941, 0.745098, 0))
        })

        local label = Instance.new("BillboardGui")
        label.Size = UDim2.fromOffset(300, 40)
        label.StudsOffsetWorldSpace = Vector3.new(0, 1, 18)
        label.AlwaysOnTop = true
        label.Parent = anchor
        local text = Instance.new("TextLabel")
        text.Size = UDim2.fromScale(1, 1)
        text.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        text.BackgroundTransparency = 0.2
        text.Text = fixture.Label
        text.Font = Enum.Font.FredokaOne
        text.TextSize = 20
        text.TextColor3 = Color3.new(1, 1, 1)
        text.TextStrokeTransparency = 0
        text.Parent = label
    end

    local cleaned = false
    return {
        Models = models,
        Cleanup = function()
            if cleaned then
                return
            end
            cleaned = true
            Fusion.doCleanup(scope)
        end
    }
end
