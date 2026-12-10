local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local MenuButton = require(script.Parent.Default)
local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    DefaultButton = require(script.Parent.Default)
}

local BATTLEPASS_KEY = "HalloweenEvent"

export type Properties = MenuButton.Properties
local DefaultProperties = {}

-- The season Battlepass button without the featured unit, for the Halloween Event's
-- battlepass
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local battlepassStates = scope:BattlepassProcessor({
        DataKey = BATTLEPASS_KEY
    })
    local gradient = Colors.Gradients.HalloweenTrick

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return button:set(scope:DefaultButton(Utils.merge(props, {
        Label = "Battlepass",
        Gradient = gradient,

        Labels = {
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = "Halloween",
                TextSize = 18,
                TextTransparency = 0.25,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 110
            }),
            scope:New "Frame" {
                BackgroundTransparency = 1,
                LayoutOrder = 50,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Output(string.format, "Lvl %i/%i", battlepassStates.Level, battlepassStates.MaxLevel),
                TextSize = 18,
                TextGradient = Utils.overlay(Utils.overlay(gradient)),
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                LayoutOrder = 10
            })
        },

        Styling = {
            scope:AssetIcon({
                Size = UDim2.new(1, -16, 1, -16),
                Position = UDim2.fromScale(0.5, 0.5),
                Rotation = scope:Lerp(0, 10, buttonStates.Spring),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Asset = "HalloweenBattlepassEXP",
                ZIndex = 50,

                [Children] = scope:New "UIScale" {
                    Scale = scope:Lerp(1, 1.1, buttonStates.Spring)
                }
            })
        }
    })))
end
