local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    CanScroll = require(Package.Components.Processors.CanScroll),
    ProfileProcessor = require(Package.Components.Processors.Profile),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    ProfilePage = require(Package.Components.Menu.Profile.Pages.Profile),
    BannersPage = require(Package.Components.Menu.Profile.Pages.Banners),
    TitlesPage = require(Package.Components.Menu.Profile.Pages.Titles),
    EmotesPage = require(Package.Components.Menu.Profile.Pages.Emotes)
}
type Properties = {
    Username: Fusion.UsedAs<string>?,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8)
}

local localPlayer = Players.LocalPlayer

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedPage = scope:GetState("ProfilePage", "Profile")
    local searchText = scope:GetState("ProfileSearch", peek(props.Username) or "")
    local username = scope:GetState("ProfileUsername", localPlayer.Name)
    local fetchedData = scope:GetState("ProfileFetchedData")

    local profileStates = scope:ProfileProcessor({
        Username = username,
        Data = fetchedData
    })
    local pageConstructor = scope:Switch(selectedPage)({
        Profile = Components.ProfilePage,
        Banners = Components.BannersPage,
        Titles = Components.TitlesPage,
        Emotes = Components.EmotesPage
    })
    local pageContent = scope:Computed(function(use, scope: typeof(scope))
        local pageConstructor = use(pageConstructor)
        if pageConstructor then
            return pageConstructor(
                scope,
                Utils.merge(props, {
                    ProfileStates = profileStates
                })
            )
        end
    end)
    local pageBackground = scope:KeyOf(pageContent, "Background")
    local isBackgroundEmpty = scope:IsEqual(pageBackground, "")

    -- Styling
    local intro = scope:Intro(8)
    local gradient = scope:Fallback(scope:KeyOf(pageContent, "Gradient"), profileStates.BannerStates.AssetGradient)
    local component = scope:GetState("ProfileComponent")
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)

    scope:Observer(selectedPage):onChange(function()
        intro:setPosition(0)
    end)
    scope:Observer(pageBackground):onChange(function()
        intro:setPosition(0)
    end)
    scope:Observer(selectedPage):onChange(function()
        searchText:set("")
    end)

    -- Actions

    return component:set(scope:Menu({
        Size = Constants.Size.Menu + UDim2.fromOffset(80, 40),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = scope:Fallback(scope:KeyOf(pageContent, "Title"), "Profile"),
        HeaderHeight = 64,
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("Profile")
        end,

        HeaderChildren = scope:Block({
            Size = UDim2.new(1, 0, 0, 44),
            Position = UDim2.fromScale(0, 0.5),
            AnchorPoint = Vector2.new(0, 0.5),
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),

            [Children] = {
                scope:KeyOf(pageContent, "HeaderChildren")
            }
        }),

        [Children] = {
            scope:New "UIListLayout" {
                SortOrder = Enum.SortOrder.LayoutOrder,
                Padding = UDim.new(0, 8)
            },
            scope:KeyOf(pageContent, "Content"),

            Actions = scope:StyledBlock({
                Size = UDim2.new(1, 0, 0, 64 + 16),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),
                LayoutOrder = 100,

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    scope:KeyOf(pageContent, "Footer")
                },
                Styling = {
                    Footer = scope:RoundFrame({
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0.5, 1)
                    })
                }
            })
        },

        Styling = {
            scope:KeyOf(pageContent, "Styling"),

            Clipped = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ClipsDescendants = true,
                ZIndex = -10,

                [Children] = {
                    scope:New "ImageLabel" {
                        Size = scope:Lerp(UDim2.fromScale(1.1, 1.1), UDim2.fromScale(1.025, 1.025), intro),
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local inputPosition = use(inputPosition) or Vector2.zero
                            return UDim2.fromScale(0.5 + inputPosition.X * 0.025, 0.5 + inputPosition.Y * 0.025)
                        end),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = scope:Fallback(
                            scope:KeyOf(pageContent, "Background"),
                            profileStates.BannerStates.Image,
                            scope:KeyOf(Dependencies.Information.Maps, "PreviewInfo", "Dressrosa", "PreviewImage")
                        ),
                        ImageTransparency = scope:Lerp(1, 0, intro),
                        ScaleType = Enum.ScaleType.Crop,

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new({
                                NumberSequenceKeypoint.new(0, 0),
                                NumberSequenceKeypoint.new(0.2, 0),
                                NumberSequenceKeypoint.new(0.6, 1),
                                NumberSequenceKeypoint.new(1, 1)
                            }),
                            Rotation = 90
                        }
                    },
                    scope:Shine({
                        Size = UDim2.fromScale(4, 4),
                        Position = scope:Computed(function(use, scope: typeof(scope))
                            local inputPosition = use(inputPosition) or Vector2.zero
                            return UDim2.fromScale(1 + inputPosition.X * 0.2, 0 + inputPosition.Y * 0.2)
                        end),
                        AnchorPoint = Vector2.new(0.4, 0.6),
                        Gradient = scope:Output(Utils.overlay, gradient),
                        Disabled = isBackgroundEmpty,
                        ZIndex = 10,

                        [Children] = scope:New "UIAspectRatioConstraint" {}
                    })
                }
            },
            scope:Checkered({
                Size = UDim2.fromScale(1, 1),
                ImageColor3 = Colors.Black,
                ImageTransparency = 0.9,
                ZIndex = 20,

                [Children] = scope:New "UICorner" {
                    CornerRadius = Constants.CornerRadius.Menu
                }
            }),
            scope:DirectionalSpecks({
                Size = UDim2.fromScale(1, 0.5),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                Gradient = scope:Output(Utils.overlay, gradient),
                Direction = -Vector2.yAxis,
                Count = 16,
                ClipsDescendants = true,
                Disabled = isBackgroundEmpty,
                ZIndex = 30
            }),
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0,
                ZIndex = 100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = Constants.CornerRadius.Menu
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(1, 0)
                        }),
                        Rotation = 90
                    }
                }
            },
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 0.25,
                ZIndex = 10,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = Constants.CornerRadius.Menu
                    },
                    scope:New "UIGradient" {
                        Color = gradient,
                        Transparency = NumberSequence.new({
                            NumberSequenceKeypoint.new(0, 1),
                            NumberSequenceKeypoint.new(1, 0)
                        }),
                        Rotation = 90
                    }
                }
            }
        }
    }))
end
