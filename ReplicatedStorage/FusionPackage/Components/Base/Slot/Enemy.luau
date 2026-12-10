local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    SlotBackground = require(Package.Components.Base.Slot.Background),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Block = require(Package.Components.Base.Block),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy)
}

type Properties = {
    AssetStates: AssetDataProcessor.State,
    DisplayType: Fusion.UsedAs<"Textless">,

    Selected: Fusion.UsedAs<boolean>,
    Disabled: Fusion.UsedAs<boolean>?,
    Selling: Fusion.UsedAs<boolean>?,
    Claimed: Fusion.UsedAs<boolean>?,
    Animated: Fusion.UsedAs<boolean>?,
    Hidden: Fusion.UsedAs<boolean>?,
    OnModelCreated: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties: Properties = {
    HoverSpring = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Viewport/Model
    local enemyStates = scope:EnemyProcessor(props)
    local animationSpeed = props.AnimationSpeed or 1

    return {
        Content = {
            Viewport = scope:ModelDisplay({
                Size = scope:Lerp(UDim2.fromScale(0.96, 0.92), UDim2.fromScale(1.02, 1.2), props.HoverSpring),
                Position = UDim2.fromScale(0.5, 0.938),
                AnchorPoint = Vector2.new(0.5, 1),
                Model = enemyStates.Model,
                ModelOffset = enemyStates.ViewportOffset,
                FitModel = enemyStates.AutoFrame,
                Animation = enemyStates.Animation,
                AnimationSpeed = scope:Lerp(0, 0.5, animationSpeed),
                AnimationTimePosition = props.AnimationTimePosition,
                ImageTransparency = props.ImageTransparency,
                ImageColor3 = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Hidden) then
                        return Colors.Black
                    end
                    if use(props.Disabled) or use(props.Claimed) then
                        return Colors.Gray
                    end
                    return Colors.White
                end),
                CameraOffset = scope:Fallback(
                    enemyStates.CameraOffset,
                    scope:Lerp(Vector3.new(0, 1.45, -3.75), Vector3.new(0, 1.55, -2.5), props.HoverSpring)
                ),
                OnModelCreated = props.OnModelCreated,
                GradientTransparency = NumberSequence.new(0),
                HasShadow = false,
                ZIndex = 4
            })
        },
        Inner = {},
        Outer = {}
    }
end
