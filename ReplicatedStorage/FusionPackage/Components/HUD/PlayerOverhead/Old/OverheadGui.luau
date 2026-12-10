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
    TitleProcessor = require(Package.Components.Processors.Asset.Title)
}

type Properties = {
    Username: Fusion.UsedAs<string>?,
    DisplayName: Fusion.UsedAs<string>?,
    Label: Fusion.UsedAs<string>?,
    LabelGradient: Fusion.UsedAs<ColorSequence>?,
    Adornee: Fusion.UsedAs<Instance>?,
    AlwaysOnTop: Fusion.UsedAs<boolean>?,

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
    Offset = 3,
    MaxDistance = 50,
    LabelGradient = Colors.Gradients.SolidWhite
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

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

    return scope:New "BillboardGui" {
        Size = UDim2.fromScale(5, 2.5),
        StudsOffset = Vector3.new(0, props.Offset, 0),
        AlwaysOnTop = props.AlwaysOnTop,
        LightInfluence = 0,
        Brightness = 1,
        MaxDistance = props.MaxDistance,
        Adornee = props.Adornee,
        Enabled = props.Enabled,

        [Children] = {
            props[Children],

            scope:New "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Bottom
            },
            Guild = scope:Computed(function(use, scope: typeof(scope))
                if use(hasGuild) then
                    return {
                        scope:GuildIcon({
                            Size = UDim2.fromScale(0.5, 0.5),
                            Image = scope:Output(string.format, "rbxassetid://%s", guildImage),
                            Color = guildColorStates.HighlightColor,
                            Colored = isGuildImageColored,
                            BackgroundTransparency = 1,
                            StrokeTransparency = 1
                        }),
                        Name = scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0.25),
                            Text = scope:Output(string.format, "[%s]", guildName),
                            TextScaled = true,
                            TextGradient = guildColorStates.Gradient,
                            StrokeColor = guildColorStates.StrokeColor,
                            GlowGradient = guildColorStates.GlowGradient,
                            StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                            StrokeThickness = 0.1,
                            RichText = false,
                            ZIndex = -10,
                            LayoutOrder = 10,

                            [Children] = scope:New "UIPadding" {
                                PaddingTop = UDim.new(0.2, 0)
                            }
                        })
                    }
                end
            end),
            Title = scope:Computed(function(use, scope: typeof(scope))
                if use(hasTitle) then
                    return scope:TitleLabel({
                        Size = UDim2.fromScale(1, 0.2),
                        Data = titleData,
                        TextScaled = true,
                        StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                        StrokeThickness = 0.1,
                        LayoutOrder = 50
                    })
                end
            end),
            Level = scope:Computed(function(use, scope: typeof(scope))
                if use(hasLevel) then
                    return scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0.2),
                        Text = scope:Output(string.format, `Level %i`, level),
                        TextScaled = true,
                        TextGradient = Colors.Gradients.BrightYellow,
                        StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                        StrokeThickness = 0.1,
                        RichText = false,
                        LayoutOrder = 20
                    })
                end
            end),
            Label = scope:Computed(function(use, scope: typeof(scope))
                if use(hasLabel) then
                    return scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0.2),
                        Text = props.Label,
                        TextScaled = true,
                        TextGradient = props.LabelGradient,
                        StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                        StrokeThickness = 0.1,
                        RichText = false,
                        LayoutOrder = 25
                    })
                end
            end),
            DisplayName = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0.2),
                Text = props.DisplayName,
                TextScaled = true,
                TextGradient = scope:ScrollingGradient({
                    ColorSequence = scope:Switch(hasVIP)({
                        Default = Colors.Gradients.SolidWhite,
                        [true] = Colors.Gradients.Rainbow
                    }),
                    Disabled = scope:Not(hasVIP)
                }),
                GradientRotation = 0,
                StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize,
                StrokeThickness = 0.1,
                RichText = false,
                LayoutOrder = 30
            })
        }
    }
end
