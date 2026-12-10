local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local MapProcessor = require(Package.Components.Processors.Map)
local ModelDisplay = require(Package.Components.Base.ModelDisplay)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StageInfoProcessor = require(Package.Components.Processors.StageInfo),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy)
}

type Properties = ModelDisplay.Properties & {
    MapStates: MapProcessor.State
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    CFrame = CFrame.identity,
    CameraDistance = 9,
    CameraRotation = 0.5,
    AnimationSpeed = 0.5,
    FieldOfView = 45,
    Animated = true,
    ShadowTransparency = 0,
    GradientTransparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(0.8, 1),
        NumberSequenceKeypoint.new(1, 1)
    })
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local mapStates: MapProcessor.State = props.MapStates
    local stageInfoStates = scope:StageInfoProcessor(mapStates)

    local bossName = scope:KeyOf(stageInfoStates.OrderedBossAssets, stageInfoStates.BossCount)
    local enemyStates = scope:EnemyProcessor({
        Asset = bossName
    })
    local hasCameraOffset = scope:IsValid(enemyStates.CameraOffset)
    local fitModel = scope:Fallback(props.FitModel, enemyStates.AutoFrame)

    -- Styling

    return scope:Frame({
        Size = UDim2.fromScale(1, 1),
        ClipsDescendants = true,

        [Children] = {
            scope:ModelDisplay(Utils.merge(
                props,
                {
                    Position = scope:Fallback(
                        props.Position,
                        scope:Switch(fitModel)({
                            [true] = UDim2.fromScale(0, 0),
                            [false] = UDim2.fromScale(0.25, 0.05)
                        })
                    ),
                    AnchorPoint = Vector2.zero,
                    Model = enemyStates.Model,
                    FitModel = fitModel,
                    Animation = enemyStates.Animation,
                    ImageTransparency = scope:Switch(mapStates.ActUnlocked)({
                        [false] = 0.5,
                        [true] = 0
                    }),
                    CameraDistance = scope:Switch(hasCameraOffset)({
                        [false] = scope:Computed(function(use, scope: typeof(scope))
                            local scale = use(enemyStates.Scale) or 0.8
                            local cameraDistance = use(props.CameraDistance) or 8
                            return cameraDistance * (0.8 / scale)
                        end),
                        [true] = scope:Computed(function(use, scope: typeof(scope))
                            local scale = use(enemyStates.Scale) or 0.8
                            return 0.8 - scale
                        end)
                    }),
                    CameraOffset = scope:Computed(function(use, scope: typeof(scope))
                        local cameraOffset = use(enemyStates.CameraOffset)
                        if cameraOffset then
                            return cameraOffset
                        end
                    end),
                    RotationOffset = scope:Switch(hasCameraOffset)({
                        [true] = 0
                    })
                } :: Properties
            ))
        }
    })
end
