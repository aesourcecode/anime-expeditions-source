local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local MenuButton = require(script.Parent.Default)
local Components = {
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    DefaultButton = require(script.Parent.Default)
}

export type Properties = MenuButton.Properties
local DefaultProperties = {}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local seasonKey = Dependencies.Information.Battlepass.CurrentSeason
    local seasonIndex = scope:Output(string.match, seasonKey, "%d")

    local battlepassStates = scope:BattlepassProcessor({
        DataKey = seasonKey
    })
    -- Shows the premium featured unit (e.g. the shiny), else the free one
    local featuredEntry = scope:Fallback(
        scope:KeyOf(battlepassStates.FeaturedRewardEntries, "Premium"),
        scope:KeyOf(battlepassStates.FeaturedRewardEntries, "Free")
    )
    local unitStates = scope:UnitProcessor({
        Asset = scope:KeyOf(featuredEntry, "Asset"),
        Data = scope:KeyOf(featuredEntry, "Data")
    })

    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button)

    return button:set(scope:DefaultButton(Utils.merge(props, {
        Gradient = battlepassStates.Gradient,

        Labels = {
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = scope:Output(string.format, "Season %i", seasonIndex),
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
                TextGradient = scope:Output(Utils.overlay, scope:Output(Utils.overlay, battlepassStates.Gradient)),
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
                Asset = "BattlepassEXP",
                ZIndex = 50,

                [Children] = scope:New "UIScale" {
                    Scale = scope:Lerp(1, 1.1, buttonStates.Spring)
                }
            }),
            scope:ModelDisplay({
                Size = UDim2.fromScale(2, 2),
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.6),
                Model = unitStates.Model,
                ModelOffset = unitStates.ViewportOffset,
                CameraOffset = Vector3.new(0, 0.75, 0),
                CameraDistance = scope:Lerp(9, 8, buttonStates.Spring),
                CameraRotation = 0.25,
                ZIndex = -1000
            })
        }
    })))
end
