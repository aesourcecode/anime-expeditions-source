local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local TournamentProcessor = require(Package.Components.Processors.Tournament)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    HoverStroke = require(Package.Components.Base.Stroke.Hover),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TournamentProcessor = require(Package.Components.Processors.Tournament)
}

type Properties = {
    TournamentStates: TournamentProcessor.State,
    Stat: "DisplayTimeLeft" | "HighestScore" | "BracketDisplay",
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local tournamentStates = props.TournamentStates

    -- States
    local value = scope:KeyOf(tournamentStates, props.Stat)
    local hasValue = scope:IsValid(value)

    -- Styling
    local gradient = tournamentStates.Gradient
    local formatter = scope:Switch(props.Stat)({
        Default = tostring,
        DisplayTimeLeft = function(value: any)
            if type(value) == "number" then
                return Utils.formatTime(value, 2, "Short")
            end
            return value
        end,
        HighestScore = function(value: any)
            local value = value or 0
            return Utils.formatNumber(value)
        end
    })

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(hasValue) then
            return
        end

        return scope:StyledBlock({
            Size = props.Size or UDim2.new(1, 0, 0, 34),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 6),
            LayoutOrder = props.LayoutOrder,
            ZIndex = props.ZIndex,

            Content = {
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 12),
                    PaddingTop = UDim.new(0, 4),
                    PaddingBottom = UDim.new(0, 4)
                },
                Icon = scope:Icon_26px({
                    Icon = scope:Switch(props.Stat)({
                        Default = Images.Icons_26px.Stats,
                        DisplayTimeLeft = Images.Icons_26px.Clock,
                        HighestScore = Images.Icons_26px.Trophy,
                        Bracket = Images.Icons_26px.Friend
                    })
                }),
                Season = scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = scope:Switch(props.Stat)({
                        Default = props.Stat,
                        DisplayTimeLeft = "Time Left",
                        HighestScore = "Highest Score",
                        BracketDisplay = "Bracket"
                    }),
                    TextSize = 18,
                    TextTransparency = 0.25,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                    LayoutOrder = 10
                }),
                Value = scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = scope:Output(formatter, value),
                    TextSize = 18,
                    TextWrapped = true,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                    TextXAlignment = Enum.TextXAlignment.Right,
                    LayoutOrder = 20,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                })
            },
            Styling = {
                Fill = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,

                    [Children] = {
                        scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    }
                },
                scope:Stroke({
                    Thickness = 2,
                    Inset = 2,
                    Color = Colors.DarkGray,
                    CornerRadius = props.CornerRadius,
                    ZIndex = 10
                })
            }
        })
    end)
end
