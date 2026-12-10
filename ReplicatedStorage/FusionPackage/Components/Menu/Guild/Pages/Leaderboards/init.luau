local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    StyledFrame = require(Package.Components.Menu.Guild.Frame),
    GuildLabel = require(Package.Components.Menu.Guild.Pages.Leaderboards.GuildLabel),
    GuildHeader = require(Package.Components.Menu.Guild.Pages.Leaderboards.GuildHeader)
}

type Properties = {
    GuildStates: GuildProcessor.State,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(0, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 16),
    LayoutOrder = 10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local guildStates = props.GuildStates

    -- States
    local selectedCategory = scope:Value("Gold")
    local leaderboardData = scope:Value()
    local leaderboardCache = {}
    local fetchThread

    scope:Observer(selectedCategory):onBind(function()
        if fetchThread then
            task.cancel(fetchThread)
            fetchThread = nil
        end

        local selectedCategory = peek(selectedCategory)
        local cachedData = leaderboardCache[selectedCategory]
        leaderboardData:set(cachedData)

        if not cachedData then
            fetchThread = task.spawn(function()
                local success, result = pcall(Actions.FetchGuildLeaderboard, peek(selectedCategory))
                if success then
                    leaderboardData:set(result)
                    leaderboardCache[selectedCategory] = result

                    table.insert(
                        scope,
                        task.delay(1 * 60, function()
                            leaderboardCache[selectedCategory] = nil
                        end)
                    )
                end
            end)
        end
    end)
    table.insert(scope, function()
        if fetchThread then
            task.cancel(fetchThread)
            fetchThread = nil
        end
    end)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = props.Gradient

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:Lerp(UDim.new(0, 64), UDim.new(0, 24), intro),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, 12),
                PaddingRight = UDim.new(0, 12)
            },
            Header = scope:Block({
                Size = UDim2.new(1, 0, 0, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,

                [Children] = scope:GlowTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = "Global Leaderboards",
                    TextSize = 28,
                    TextGradient = gradient,
                    StrokeColor = guildStates.StrokeColor,
                    GlowGradient = guildStates.GlowGradient,
                    GradientRotation = 90
                })
            }),

            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Categories = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalFlex = Enum.UIFlexAlignment.Fill,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            scope:ForPairs(
                                { "Gold", "Exp" },
                                function(use, scope: typeof(scope), index: number, category: string)
                                    local isSelected = scope:IsEqual(selectedCategory, category)

                                    return index,
                                        scope:PrimaryButton({
                                            Size = UDim2.fromOffset(0, 48),
                                            Text = category,
                                            TextSize = 22,
                                            Gradient = scope:Switch(isSelected)({
                                                [false] = Colors.Gradients.Grey,
                                                [true] = guildStates.BrightGradient
                                            }),
                                            Outlined = isSelected,
                                            LayoutOrder = index,

                                            [OnEvent("Activated")] = function()
                                                selectedCategory:set(category)
                                            end
                                        })
                                end
                            )
                        },
                        Styling = scope:RoundFrame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.DarkerGray,
                            CornerRadius = Constants.CornerRadius.Block,
                            CornerPosition = Vector2.new(0.5, 0)
                        })
                    }),
                    scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,
                        LayoutOrder = 30,

                        ItemCount = scope:Length(leaderboardData),
                        ItemHeight = 54,
                        ItemPadding = 4,
                        PaddingTop = UDim.new(0, 28),

                        RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                            local entry = scope:KeyOf(leaderboardData, index)
                            local key = scope:KeyOf(entry, "key")
                            local value = scope:KeyOf(entry, "value")
                            local name = scope:KeyOf(entry, "name")
                            local image = scope:KeyOf(entry, "image")

                            return scope:GuildLabel({
                                Index = index,
                                Value = value,
                                GuildData = {
                                    Id = key,
                                    Name = name,
                                    Image = image
                                },
                                DisplayedStat = selectedCategory
                            })
                        end,

                        Overlay = scope:GuildHeader({
                            DisplayedStat = selectedCategory,
                            ZIndex = 100
                        }),
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            })
        }
    }))
end
