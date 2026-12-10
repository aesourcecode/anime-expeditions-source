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
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AccessoryProcessor = require(Package.Components.Processors.Asset.Accessory)
}

type Properties = {
    AssetStates: AssetDataProcessor.State,
    DisplayType: Fusion.UsedAs<"Inventory" | "Textless">,
    Selected: Fusion.UsedAs<boolean>,
    Disabled: Fusion.UsedAs<boolean>?,
    Claimed: Fusion.UsedAs<boolean>?,
    Animated: Fusion.UsedAs<boolean>?,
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
    local accessoryStates = scope:AccessoryProcessor(props)

    return {
        Content = {
            Viewport = scope:ModelDisplay({
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.fromScale(1.1, 1.1), props.HoverSpring),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageColor3 = scope:Switch(props.Disabled)({
                    Default = Colors.White,
                    [true] = Colors.Gray
                }),
                Model = accessoryStates.Model,
                ModelOffset = accessoryStates.ViewportOffset,
                CameraOffset = accessoryStates.CameraOffset,
                RotationOffset = 0,
                Animation = accessoryStates.Animation,
                AnimationSpeed = props.AnimationSpeed,
                AnimationTimePosition = props.AnimationTimePosition,
                OnModelCreated = props.OnModelCreated,
                GradientTransparency = NumberSequence.new(0),
                HasShadow = false,
                ZIndex = 4
            }),
            Shiny = scope:Computed(function(use, scope: typeof(scope))
                if use(accessoryStates.Shiny) then
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 0.25,
                        ZIndex = 4,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(0.12, 0)
                            },
                            scope:GradientShine({
                                Color = accessoryStates.Gradient,
                                Speed = 0.5,
                                Interval = 1,
                                Rotation = 45
                            })
                        }
                    }
                end
            end),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(accessoryStates.Equipped) then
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
