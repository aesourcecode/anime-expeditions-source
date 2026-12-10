local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    SlotBackground = require(Package.Components.Base.Slot.Background),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Block = require(Package.Components.Base.Block),
    ThrottledModel = require(Package.Components.Base.ThrottledModel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MountProcessor = require(Package.Components.Processors.Asset.Mount),
    PlayerModel = require(Package.Components.Processors.PlayerModel)
}

type Properties = {
    AssetStates: AssetDataProcessor.State,
    DisplayType: Fusion.UsedAs<"Inventory" | "Textless">,
    Selected: Fusion.UsedAs<boolean>,
    Disabled: Fusion.UsedAs<boolean>?,
    Claimed: Fusion.UsedAs<boolean>?,
    Animated: Fusion.UsedAs<boolean>?,

    UIScale: Fusion.Spring<number>,
    ViewportScale: Fusion.Spring<number>,
    InnerChildren: Fusion.Child,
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
    local mountStates = scope:MountProcessor(props)

    return {
        Content = {
            Viewport = scope:ModelDisplay({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(1.1, 1.1), props.HoverSpring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Ambient = Color3.fromRGB(255, 243, 230),
                LightColor = Color3.fromRGB(255, 255, 255),
                LightDirection = Vector3.new(0, -2, -2),
                ImageColor3 = scope:Switch(props.Disabled)({
                    Default = Colors.White,
                    [true] = Colors.Gray
                }),
                Model = mountStates.Model,
                ModelOffset = scope:Fallback(mountStates.ModelOffset, mountStates.ViewportOffset),
                Animation = mountStates.Animation,
                AnimationSpeed = props.AnimationSpeed,
                AnimationTimePosition = props.AnimationTimePosition,
                CameraOffset = mountStates.CameraOffset,
                RotationOffset = 0,
                GradientTransparency = NumberSequence.new(0),
                OnModelCreated = props.OnModelCreated,
                CornerRadius = UDim.new(0.08, 0),
                HasShadow = false,
                ZIndex = 4
            }),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(mountStates.Equipped) then
                    return scope:Icon_26px({
                        Position = UDim2.fromScale(0.95, 0.05),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = Images.Icons_26px.Check,
                        ZIndex = 7,

                        [Children] = scope:New "UIGradient" {
                            Color = Colors.Gradients.Green,
                            Rotation = 90
                        }
                    })
                end
            end)
        },
        Inner = {},
        Outer = {}
    }
end
