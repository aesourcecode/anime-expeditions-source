local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CompassHeader = require(Package.Components.Decals.CompassHeader),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    TournamentButton = require(Package.Components.Menu.Tournament.TournamentButton),
    EntryPage = require(Package.Components.Menu.Tournament.EntryPage),
    RewardPage = require(Package.Components.Menu.Tournament.RewardPage)
}
export type Properties = {
    Tournaments: Fusion.UsedAs<{ string }>?,
    Tournament: Fusion.UsedAs<string>?,
    Title: Fusion.UsedAs<string>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local viewingGamemode = scope:GetState("ViewingGamemode")
    local selectedPage = scope:GetState("Tournament_SelectedPage", "Entry")
    local displayedTournaments = scope:Fallback(
        props.Tournaments,
        scope:Computed(function(use, scope: typeof(scope))
            local orderedTournaments = use(Shared.OrderedTournaments) or {}
            local tournaments = use(Dependencies.TournamentData) or {}
            local output = {}

            for _, tournamentId in orderedTournaments do
                local tournamentData = use(tournaments[tournamentId]) or {}
                if tournamentData.MaxBrackets ~= 1 then
                    table.insert(output, tournamentId)
                end
            end
            return output
        end)
    )
    local tournamentCount = scope:Length(displayedTournaments)
    local isScrollable = scope:IsGreaterThan(tournamentCount, 3)

    local selectedId = scope:GetState("Tournament_SelectedId", peek(props.Tournament) or peek(displayedTournaments)[1])
    local tournamentStates = scope:TournamentProcessor({
        TournamentId = selectedId
    })
    local pageConstructor = scope:Switch(selectedPage)({
        Entry = Components.EntryPage,
        Rewards = Components.RewardPage
    })

    -- Styling
    local _intro = scope:Intro(12)
    local contentIntro = scope:Intro(12)
    local gradient = tournamentStates.Gradient

    scope:Observer(selectedId):onChange(function()
        contentIntro:setPosition(0)
    end)

    return scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(180, 60),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = props.Title or "Tournaments",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            viewingGamemode:set(nil)
        end,

        HeaderChildren = {},

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 12)
            },
            scope:New "UIPadding" {
                PaddingRight = UDim.new(0, 12)
            },
            Left = scope:StyledBlock({
                Size = UDim2.new(0, 360, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 12),

                Content = {
                    scope:Computed(function(use, scope: typeof(scope))
                        local tournamentButtons = scope:ForPairs(displayedTournaments, function(
                            use,
                            scope: typeof(scope),
                            index: number,
                            tournamentId: string
                        )
                            local isSelected = scope:IsEqual(selectedId, tournamentId)

                            return index,
                                scope:TournamentButton({
                                    Size = UDim2.new(1, 0, 0, 160),
                                    TournamentId = tournamentId,
                                    Gradient = gradient,
                                    Selected = isSelected,
                                    LayoutOrder = index,
                                    ZIndex = -index,

                                    [OnEvent("Activated")] = function()
                                        selectedId:set(tournamentId)
                                    end
                                })
                        end)

                        if use(isScrollable) then
                            return scope:StyledScrollingFrame({
                                Size = UDim2.fromScale(1, 1),
                                Padding = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),

                                Content = {
                                    tournamentButtons
                                }
                            })
                        end
                        return {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12),
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12)
                            },
                            tournamentButtons
                        }
                    end)
                },
                Styling = scope:RoundFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,
                    BackgroundTransparency = 0.5,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.new(0, 1)
                })
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),
                ZIndex = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Header = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 16),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 24),
                                PaddingBottom = UDim.new(0, 24),
                                PaddingLeft = UDim.new(0, 24),
                                PaddingRight = UDim.new(0, 24)
                            },
                            scope:CompassHeader({
                                ImageGradient = tournamentStates.Gradient,
                                GradientRotation = 90
                            }),
                            Labels = scope:Block({
                                Size = UDim2.new(),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    TournamentId = scope:FlowLabel({
                                        Size = UDim2.fromScale(2, 0),
                                        Text = tournamentStates.TournamentName,
                                        TextSize = 20,
                                        TextGradient = tournamentStates.Gradient,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                    }),
                                    MapName = scope:StyledTextLabel({
                                        Size = UDim2.new(0, 0, 0, 24),
                                        AutomaticSize = Enum.AutomaticSize.X,
                                        Text = tournamentStates.DisplayName,
                                        TextSize = 32,
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            scope:SplitTextLabel({
                                Size = UDim2.new(),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = tournamentStates.Description,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextTransparency = 0.35,
                                TextSize = 18,
                                TextWrapped = true,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 20,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        },
                        Styling = {
                            scope:New "ImageLabel" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                Image = scope:Fallback(tournamentStates.PreviewImage, ""),
                                ImageTransparency = 0.5,
                                ScaleType = Enum.ScaleType.Crop,
                                ClipsDescendants = true,

                                [Children] = {
                                    scope:New "UIGradient" {
                                        Color = ColorSequence.new({
                                            ColorSequenceKeypoint.new(0, Colors.DarkGray),
                                            ColorSequenceKeypoint.new(0.33, Colors.White),
                                            ColorSequenceKeypoint.new(0.66, Colors.White),
                                            ColorSequenceKeypoint.new(1, Colors.DarkGray)
                                        }),
                                        Rotation = 90
                                    },
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(0, 8)
                                    }
                                }
                            },
                            scope:Stroke({
                                Thickness = 3,
                                Inset = 3,
                                Color = Colors.White,
                                Transparency = 0.95,
                                CornerRadius = UDim.new(0, 8),
                                ZIndex = 10
                            }),
                            scope:DirectionalSpecks({
                                Size = UDim2.fromScale(1, 0.9),
                                Gradient = gradient,
                                Direction = Vector2.xAxis,
                                Count = 12,
                                ClipsDescendants = true,
                                ZIndex = 10
                            })
                        },
                        Overlay = {
                            Transition = scope:New "Frame" {
                                Size = UDim2.fromScale(1, 1),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = contentIntro,
                                ZIndex = 10
                            }
                        }
                    }),
                    PageContent = scope:Computed(function(use, scope: typeof(scope))
                        local pageConstructor = use(pageConstructor)
                        if pageConstructor then
                            return pageConstructor(scope, {
                                TournamentStates = tournamentStates
                            })
                        end
                    end)
                }
            })
        }
    })
end
