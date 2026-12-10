local Players = game:GetService("Players")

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
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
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
    local emoteStates = scope:EmoteProcessor(props)
    local playerModel = scope:PlayerModel(Players.LocalPlayer.UserId)

    return {
        Content = {
            Viewport = scope:ModelDisplay({
                Size = scope:Lerp(UDim2.fromScale(0.96, 0.92), UDim2.fromScale(1.02, 1.2), props.HoverSpring),
                Position = UDim2.fromScale(0.5, 0.938),
                AnchorPoint = Vector2.new(0.5, 1),
                Model = playerModel,
                ModelOffset = emoteStates.ViewportOffset,
                Animation = emoteStates.Animation,
                AnimationSpeed = props.AnimationSpeed,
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
                CameraOffset = scope:Lerp(Vector3.new(0, 1.45, -1.75), Vector3.new(0, 1.55, -0.5), props.HoverSpring),
                GradientTransparency = NumberSequence.new(0),
                OnModelCreated = props.OnModelCreated,
                HasShadow = false,
                ZIndex = 4
            }),
            Equipped = scope:Computed(function(use, scope: typeof(scope))
                if use(emoteStates.Equipped) then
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
