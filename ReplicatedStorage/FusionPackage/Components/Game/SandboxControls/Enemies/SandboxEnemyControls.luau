local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    ControlLabel = require(Package.Components.Game.SandboxControls.ControlLabel)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 12)
}

local Parameters = {
    {
        Parameter = "ClearEnemies",
        DisplayName = "Clear All Enemies",
        InputType = "Action",
        Action = "Sandbox_ClearEnemies",
        Icon = Images.Icons_26px.Trash
    },
    {
        Parameter = "EnemySpawnPosition",
        DisplayName = "Set Enemy Spawn",
        InputType = "Action",
        Action = "Sandbox_SetEnemySpawnPosition",
        Icon = Images.Icons_26px.Person
    },
    {
        Parameter = "EnemyVisibility",
        DisplayName = "Enemy Visibility",
        InputType = "Toggle"
    }
}

for _, element in Dependencies.Information.Elements:GetAll() do
    table.insert(Parameters, {
        Parameter = `{element}Multiplier`,
        DisplayName = `{element} Multiplier`,
        InputType = "Number"
    })
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gameState = {
        EnemyVisibility = scope:KeyOf(Dependencies.GameState, "EnemyVisibility"),
        EnemySpawnPosition = scope:KeyOf(Dependencies.GameState, "EnemySpawnPosition")
    }

    for _, element in Dependencies.Information.Elements:GetAll() do
        gameState[`{element}Multiplier`] = scope:KeyOf(Dependencies.GameState, `{element}Multiplier`)
    end

    -- Styling
    local gradient = props.Gradient

    -- Functions local function onParameterChanged(parameter: string, ...) return
    -- Actions.Sandbox_SetGameParameter(parameter, ...) end
    local function onParameterChanged(parameter: string, ...)
        local element = string.match(parameter, "^(%a+)Multiplier$")

        if element then
            return Actions.Sandbox_SetElementalMultiplier(element, ...)
        end
        return Actions.Sandbox_SetGameParameter(parameter, ...)
    end

    return scope:Block(Utils.merge(props, {
        FillDirection = Enum.FillDirection.Vertical,

        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:DarkGrayBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Enemy Controls",
                        TextSize = 20,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    })
                }
            }),
            Content = scope:GrayStrokeBlock({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                Wraps = true,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:ForPairs(Parameters, function(use, scope: typeof(scope), index: string, parameterInfo)
                        local parameter = scope:KeyOf(parameterInfo, "Parameter")

                        return index,
                            scope:ControlLabel({
                                Info = parameterInfo,
                                Value = scope:KeyOf(gameState, parameter),
                                Gradient = gradient,
                                LayoutOrder = index,

                                OnChange = function(newValue: any)
                                    onParameterChanged(peek(parameter), newValue)
                                end
                            })
                    end)
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
