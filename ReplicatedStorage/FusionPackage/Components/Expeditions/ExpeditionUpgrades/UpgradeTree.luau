local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local UpgradeInfo = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree.UpgradeInfo
local camera = workspace.CurrentCamera
local SQRT3 = math.sqrt(3)

local Components = {
    UpgradeNodes = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeNodes),
    UpgradeButton = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeButton),
    UpgradeProcessor = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeProcessor),
    ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
}

type Properties = {
    Scale: Fusion.UsedAs<number>,
    CameraOffset: Fusion.UsedAs<Vector2>,
    Gradient: Fusion.UsedAs<ColorSequence>,
    OnUpgradeActivated: (upgrade: string) -> nil,
    [any]: any
}
local Parameters = {
    ButtonSize = Vector2.new(100, 86),
    PixelsPerStud = 1000
}

local function axialToPixel(q: number, r: number, size: number): Vector2
    return Vector2.new(size * (1.5 * q), size * (SQRT3 * (r + 0.5 * q)))
end

local function uiPlaneCF(cam: CFrame, pX: number, pY: number, depth): CFrame
    local dx = pX / Parameters.PixelsPerStud
    local dz = pY / Parameters.PixelsPerStud

    local X = cam.RightVector
    local Y = cam.LookVector * depth
    local Z = -cam.UpVector

    local pos = cam.Position + Y + X * dx + Z * dz
    return CFrame.fromMatrix(pos, X, Y)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local upgradeNodes = scope:UpgradeNodes()
    local ResearchTree = Dependencies.Information.Expeditions.Buildings.ResearchLab.Tree
    local _unlockedUpgrades = scope:KeyOf(Dependencies.PlayerData, "ExpeditionData", "Upgrades")
    local buildingStates = scope:ExpeditionBuildingProcessor({
        Building = "ResearchLab"
    })

    local rootCenter = scope:Computed(function(use, scope: typeof(scope))
        local upgrades = use(UpgradeInfo) or {}
        for _, node in use(upgradeNodes) do
            local info = upgrades[node.Upgrade] or {}
            if info.Root then
                return axialToPixel(node.Q, node.R, Parameters.ButtonSize.X / 2)
            end
        end
        return Vector2.zero
    end)

    local partFolder = scope:New "Folder" {
        Name = "NodeParts",
        Parent = workspace
    }

    return scope:ForPairs(upgradeNodes, function(use, scope: typeof(scope), index: string, node)
        local upgradeStates = scope:UpgradeProcessor({
            UpgradeKey = node.Upgrade
        })
        local cframe = scope:Computed(function(use, scope: typeof(scope))
            local centerPx = use(rootCenter)
            local drag = use(props.CameraOffset)
            local scale = use(props.Scale)

            local nodePx = axialToPixel(node.Q, node.R, Parameters.ButtonSize.X / 2)
            local rel = nodePx - drag - centerPx

            return uiPlaneCF(camera.CFrame, rel.X, rel.Y, scale)
        end)

        -- Styling
        local button = scope:Value()
        local buttonStates = scope:ButtonStates(button)
        local rotation = scope:Spring(scope:Value(0), 15, 0.5)

        local rotatedCFrame = scope:Computed(function(use, scope: typeof(scope))
            local base: CFrame = use(cframe)
            local rot = use(rotation) or 0
            return base:ToWorldSpace(CFrame.fromOrientation(math.rad(rot), 0, math.rad(rot)))
        end)

        scope:Observer(upgradeStates.IsUnlocked):onChange(function()
            rotation:addVelocity(360)
        end)
        scope:Observer(buttonStates.Hovering):onChange(function()
            if peek(buttonStates.Hovering) then
                rotation:addVelocity(math.random(-360, 360))
            end
        end)

        local part = scope:New "Part" {
            Size = Vector3.new(
                Parameters.ButtonSize.X / Parameters.PixelsPerStud,
                0.01,
                Parameters.ButtonSize.Y / Parameters.PixelsPerStud
            ),
            Archivable = false,
            Anchored = true,
            CanCollide = false,
            CanTouch = false,
            CanQuery = true,
            Transparency = 1,
            CFrame = rotatedCFrame,
            Parent = partFolder
        }

        return node,
            scope:New "SurfaceGui" {
                LightInfluence = 0,
                Face = Enum.NormalId.Bottom,
                Adornee = part,
                PixelsPerStud = Parameters.PixelsPerStud,
                ZOffset = scope:Switch(scope:Or(buttonStates.Hovering, buttonStates.Selected))({
                    [false] = 50,
                    [true] = 51
                }),

                [Children] = button:set(scope:UpgradeButton({
                    UpgradeStates = upgradeStates,

                    [OnEvent("Activated")] = function()
                        if not peek(upgradeStates.IsMaxed) then
                            props.OnUpgradeActivated(peek(upgradeStates.NextUpgradeKey))
                        else
                            rotation:addVelocity(math.random(-360, 360))
                        end
                    end
                }))
            }
    end)
end
