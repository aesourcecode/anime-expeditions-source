local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Shared = require(Package.Shared)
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

const GamemodeParameters = {
    Default = {
        {
            Parameter = "Yen",
            InputType = "Slider",
            Min = 0,
            Max = Dependencies.Information.MaxYen,
            Step = 1,
            TextBoxSize = UDim2.new(0, 128, 1, 0)
        },
        {
            Parameter = "BaseHealth",
            DisplayName = "Base Health",
            InputType = "Slider",
            Min = 1,
            Max = 99,
            Step = 1
        },
        {
            Parameter = "BaseShield",
            DisplayName = "Base Shield",
            InputType = "Slider",
            Min = 0,
            Max = 99,
            Step = 1
        },
        {
            Parameter = "PlayerCount",
            DisplayName = "Player Count Scaling",
            InputType = "Slider",
            Min = 1,
            Max = 20,
            Step = 1
        },
        {
            Parameter = "Wave",
            InputType = "Number",
            Min = 1,
            Max = 9999
        },
        {
            Parameter = "SkipWave",
            DisplayName = "Skip Wave",
            InputType = "Action",
            Action = "Sandbox_SkipWave",
            Icon = Images.Icons_26px.RightArrow
        },
        {
            Parameter = "WavesEnabled",
            DisplayName = "Waves Enabled",
            InputType = "Toggle"
        },
        -- { Parameter = "Difficulty", InputType = "Dropdown", Options = {"Normal",
        -- "Hard"}, },
        {
            Parameter = "GameSpeed",
            DisplayName = "Game Speed",
            InputType = "Slider",
            Min = 0,
            Max = 10,
            Step = 0.1
        }
    },
    Lobby = {
        {
            Parameter = "Yen",
            InputType = "Slider",
            Min = 0,
            Max = Dependencies.Information.MaxYen,
            Step = 1,
            TextBoxSize = UDim2.new(0, 128, 1, 0)
        },
        {
            Parameter = "Health",
            InputType = "Number",
            Min = 1,
            Max = 99999999
        },
        {
            Parameter = "Speed",
            InputType = "Slider",
            Min = 0,
            Max = 10,
            Step = 0.1
        },
        {
            Parameter = "Shield",
            InputType = "Slider",
            Min = 0,
            Max = 1000,
            Step = 1
        }
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gameState = {
        Yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen"),
        BaseHealth = scope:KeyOf(Dependencies.GameState, "BaseHealth"),
        BaseShield = scope:KeyOf(Dependencies.GameState, "BaseShield"),
        Wave = scope:KeyOf(Dependencies.GameState, "Wave"),
        WavesEnabled = scope:KeyOf(Dependencies.GameState, "WavesEnabled"),
        GameSpeed = scope:KeyOf(Dependencies.GameState, "GameSpeed"),
        Difficulty = scope:KeyOf(Dependencies.GameState, "Parameters", "Difficulty"),
        PlayerCount = scope:KeyOf(Dependencies.GameState, "ForcedPlayerCount"),

        -- Showcase Only
        Health = scope:KeyOf(Dependencies.GamePlayerState, "Health"),
        Speed = scope:KeyOf(Dependencies.GamePlayerState, "Speed"),
        Shield = scope:KeyOf(Dependencies.GamePlayerState, "Shield")
    }

    -- Parameters
    local parameters = scope:Switch(Shared.GameStates.Gamemode)(GamemodeParameters)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onParameterChanged(parameter: string, ...)
        return Actions.Sandbox_SetGameParameter(parameter, ...)
    end

    return scope:Block(Utils.merge(props, {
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
                        Text = "Game Controls",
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
                    scope:ForPairs(scope:StableKeys(parameters), function(use, scope: typeof(scope), index: string)
                        local parameterInfo = scope:KeyOf(parameters, index)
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
