local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    TitleLabel = require(Package.Components.Labels.Title),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GuildIcon = require(Package.Components.Menu.Guild.GuildIcon),
    GuildColorProcessor = require(Package.Components.Processors.Guild.GuildColor),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    PlayerChat = require(Package.Components.HUD.PlayerChat)
}

type Properties = {
    Username: Fusion.UsedAs<string>?,
    DisplayName: Fusion.UsedAs<string>?,
    Label: Fusion.UsedAs<string>?,
    LabelGradient: Fusion.UsedAs<ColorSequence>?,
    Detailed: Fusion.UsedAs<boolean>?,
    UIScale: UIScale?,

    OverheadData: Fusion.UsedAs<{
        VIP: boolean?,
        Level: number,
        TitleData: {}?,

        GuildName: string?,
        GuildColor: string?,
        GuildImage: string?,
        GuildColoredImage: boolean?
    }>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromOffset(960, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8),
    Offset = 3,
    MaxDistance = 50,
    LabelGradient = Colors.Gradients.SolidWhite
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local isDetailed = scope:Fallback(props.Detailed, true)
    local level = scope:KeyOf(props.OverheadData, "Level")
    local titleData = scope:KeyOf(props.OverheadData, "TitleData")
    local hasVIP = scope:KeyOf(props.OverheadData, "VIP")

    local guildName = scope:KeyOf(props.OverheadData, "GuildName")
    local guildColor = scope:KeyOf(props.OverheadData, "GuildColor")
    local guildImage = scope:KeyOf(props.OverheadData, "GuildImage")
    local isGuildImageColored = scope:KeyOf(props.OverheadData, "GuildColoredImage")

    local hasLevel = scope:IsValid(level)
    local hasTitle = scope:IsValid(titleData)
    local hasLabel = scope:IsValid(props.Label)
    local hasGuild = scope:IsValid(guildName, "string")
    local guildColorStates = scope:GuildColorProcessor({
        Color = scope:Output(Color3.fromHex, guildColor)
    })

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:PlayerChat({
                Player = props.Player
            }),

            Scaled = scope:Block({
                Size = UDim2.fromOffset(960, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom,
                LayoutOrder = 100,

                [Children] = {
                    props.UIScale or scope:New "UIScale" {},

                    Guild = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasGuild) then
                            return {
                                scope:GuildIcon({
                                    Size = UDim2.fromOffset(80, 80),
                                    Image = scope:Output(string.format, "rbxassetid://%s", guildImage),
                                    Color = guildColorStates.HighlightColor,
                                    Colored = isGuildImageColored,
                                    BackgroundTransparency = 1,
                                    StrokeTransparency = 1
                                }),
                                Name = scope:StyledTextLabel({
                                    Size = UDim2.new(1, 0, 0, 28),
                                    Text = scope:Output(string.format, "[%s]", guildName),
                                    TextSize = 24,
                                    TextYAlignment = Enum.TextYAlignment.Bottom,
                                    TextGradient = guildColorStates.Gradient,
                                    StrokeColor = guildColorStates.StrokeColor,
                                    GlowGradient = guildColorStates.GlowGradient,
                                    RichText = false,
                                    ZIndex = -10,
                                    LayoutOrder = 10
                                })
                            }
                        end
                    end),
                    Title = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasTitle) then
                            return scope:New "Frame" {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                BackgroundTransparency = 1,
                                LayoutOrder = 15,
                                ZIndex = -10,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:TitleLabel({
                                        Position = UDim2.fromScale(0.5, 0),
                                        AnchorPoint = Vector2.new(0.5, 0),
                                        Data = titleData,
                                        Detailed = isDetailed,
                                        FullLength = true,

                                        [Children] = scope:New "UIScale" {
                                            Scale = 22 / 24
                                        }
                                    })
                                }
                            }
                        end
                    end),
                    Level = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasLevel) then
                            return scope:StyledTextLabel({
                                Size = UDim2.new(1, 0, 0, 24),
                                Text = scope:Output(string.format, `Level %i`, level),
                                TextSize = 24,
                                TextGradient = Colors.Gradients.BrightYellow,
                                RichText = false,
                                LayoutOrder = 20
                            })
                        end
                    end),
                    Label = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasLabel) then
                            return scope:StyledTextLabel({
                                Size = UDim2.new(1, 0, 0, 24),
                                Text = props.Label,
                                TextSize = 24,
                                TextGradient = props.LabelGradient,
                                RichText = false,
                                LayoutOrder = 25
                            })
                        end
                    end),
                    DisplayName = scope:StyledTextLabel({
                        Size = UDim2.new(1, 0, 0, 24),
                        Text = props.DisplayName,
                        TextSize = 24,
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = scope:Switch(hasVIP)({
                                Default = Colors.Gradients.SolidWhite,
                                [true] = Colors.Gradients.Rainbow
                            }),
                            Disabled = scope:Or(scope:Not(hasVIP), scope:Not(isDetailed))
                        }),
                        GradientRotation = 0,
                        RichText = false,
                        LayoutOrder = 30
                    })
                }
            })
        }
    }))
end
