local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local ThemedBlock = require(Package.Components.Base.StyledBlock.Themed)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Block = require(Package.Components.Base.Block),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    SoftGlow = require(Package.Components.Decals.SoftGlow)
}

type Properties = ButtonBase.Properties & ThemedBlock.Properties & {
    Asset: Fusion.UsedAs<string>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = Constants.CornerRadius.Block,
    DisableScaling = true,
    Unlocked = false,
    Theme = "PaperShadow"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local isUnlocked = scope:TKeyOf(Dependencies.PlayerData, { "Index", "Fish", props.Asset, "Obtained" }, false)
    local _isDisabled = scope:Not(isUnlocked)

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {
            scope:New "UIAspectRatioConstraint" {},

            scope:ThemedBlock(Utils.merge(props, {
                Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                BackgroundTransparency = props.BackgroundTransparency or scope:Switch(props.Selected)({
                    Default = 0,
                    [true] = 0.5
                }),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16)
                    },
                    scope:AssetIcon({
                        Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 12, 1, 12), buttonStates.Spring),
                        Asset = props.Asset,
                        ImageTransparency = scope:Switch(isUnlocked)({
                            Default = 0,
                            [false] = 0.5
                        }),
                        ImageColor3 = scope:Switch(isUnlocked)({
                            Default = Colors.White,
                            [false] = Colors.DarkGray
                        })
                    })
                },
                Styling = {
                    props.Styling,

                    Hovering = scope:HoverStroke({
                        Hovering = buttonStates.Hovering,
                        CornerRadius = props.CornerRadius
                    }),
                    Outlined = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.Selected) then
                            return
                        end

                        return scope:Stroke({
                            Thickness = 2,
                            Inset = -2,
                            Color = Colors.White,
                            Transparency = 0.25,
                            CornerRadius = props.CornerRadius
                        })
                    end)
                }
            }))
        }
    })))
end
