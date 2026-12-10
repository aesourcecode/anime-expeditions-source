local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local ButtonBase = require(Package.Components.Base.Button)
local UnitPreview = require(Package.Components.Menu.UnitInventory.UnitPreview)
local Components = {
    ButtonBase = ButtonBase,
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    UnitPreview = require(Package.Components.Menu.UnitInventory.UnitPreview)
}

type Properties = ButtonBase.Properties & UnitPreview.Properties & {
    Description: Fusion.UsedAs<string>?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- State
    local unitStates = props.UnitStates
    local unitData = unitStates and unitStates.Data or props.Data
    local isUnitSelected = scope:IsValid(unitData)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return scope:UnitPreview(Utils.merge(props, {
        Interactable = true,

        Styling = {
            button:set(scope:ButtonBase(Utils.merge(props, {
                [Keys.Tooltip] = scope:Switch(isUnitSelected)({
                    [false] = "Select Unit",
                    [true] = "Change Unit"
                })
            }))),

            HoverOverlay = scope:Computed(function(use, scope: typeof(scope))
                if use(buttonStates.Hovering) then
                    return scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.5,
                        ZIndex = 50,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }
                end
            end)
        },
        Overlay = {
            scope:HoverStroke({
                Hovering = buttonStates.Hovering,
                CornerRadius = props.CornerRadius
            }),
            ButtonContent = scope:Computed(function(use, scope: typeof(scope))
                if not use(isUnitSelected) then
                    return scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        ZIndex = 150,

                        [Children] = {
                            scope:StyledBlock({
                                Size = scope:Lerp(
                                    UDim2.fromOffset(64, 64),
                                    UDim2.fromOffset(80, 80),
                                    buttonStates.Spring
                                ),
                                AutomaticSize = Enum.AutomaticSize.None,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                Content = {
                                    scope:Icon_26px({
                                        Size = UDim2.fromOffset(52, 52),
                                        Icon = Images.Icons_26px.Add,
                                        ImageTransparency = 0.25
                                    })
                                },
                                Styling = {
                                    scope:Stroke({
                                        Thickness = 2,
                                        Transparency = 0.25,
                                        Color = Colors.White,
                                        CornerRadius = UDim.new(0, 8)
                                    })
                                }
                            }),
                            scope:Block({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                Padding = UDim.new(0, 2),
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = "Select Unit",
                                        TextSize = 32
                                    }),
                                    scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = props.Description,
                                        TextSize = 22,
                                        TextTransparency = 0.25,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    })
                                }
                            })
                        }
                    })
                end
            end)
        }
    }))
end
