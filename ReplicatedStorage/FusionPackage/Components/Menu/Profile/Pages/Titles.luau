local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ProfileProcessor = require(Package.Components.Processors.Profile)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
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
    TitleLabel = require(Package.Components.Labels.Title),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    CanScroll = require(Package.Components.Processors.CanScroll),
    ProfileProcessor = require(Package.Components.Processors.Profile),
    TitleProcessor = require(Package.Components.Processors.Asset.Title),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    TitleButton = require(Package.Components.Menu.Profile.TitleButton)
}
type Properties = {
    ProfileStates: ProfileProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8),
    Gradient = Colors.Gradients.BrightBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local profileStates = props.ProfileStates

    -- States
    local searchText = scope:Value("")
    local selectedPage = scope:GetState("ProfilePage", "Profile")

    local titles = Dependencies.Information.Titles
    local playerTitleData = Dependencies.TitleData

    local visibleTitles = scope:Computed(function(use, scope: typeof(scope))
        local playerTitleData = use(playerTitleData) or {}
        local output = {}

        for title, titleInfo in titles do
            if titleInfo.Hidden then
                continue
            end

            output[title] = titleInfo
        end
        for titleId, titleData in playerTitleData do
            local titleData = use(titleData) or {}
            local title = titleData.Asset
            local titleInfo = titles[title]
            if not titleInfo then
                continue
            end

            output[titleId] = titleData
        end
        return output
    end)
    local searchedTitles = scope:AssetSearcher({
        Assets = visibleTitles,
        Text = searchText
    })
    local orderedTitles = scope:OrderedKeys(searchedTitles)
    local _titleKeys = scope:StableKeys(orderedTitles)

    -- Styling
    local _intro = scope:Intro(12)
    local component = scope:GetState("ProfileComponent")
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local scrollingFrame = scope:Value()
    local _canScroll = scope:CanScroll(scrollingFrame)

    -- Functions
    local function back()
        selectedPage:set("Profile")
    end

    return {
        Title = "Titles",

        Content = {
            Body = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 24),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    Left = scope:Block({
                        Size = UDim2.new(0, 360, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 24),
                                PaddingBottom = UDim.new(0, 24)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Equipped Title",
                                TextSize = 22,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                ZIndex = 10
                            }),
                            scope:TitleLabel({
                                TitleStates = profileStates.TitleStates
                            })
                        }
                    }),
                    Right = scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Header = scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Horizontal,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                Padding = UDim.new(0, 12),

                                [Children] = scope:TextBox({
                                    Size = UDim2.fromOffset(0, 44),
                                    Text = searchText,
                                    TextSize = 20,
                                    Icon = Images.Icons_26px.Search,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            }),
                            Buttons = scope:BlackVirtualScroller({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Padding = UDim.new(0, 8),
                                LayoutOrder = 10,

                                ItemCount = scope:Length(orderedTitles),
                                ItemHeight = 108,
                                ItemPadding = 4,
                                RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                                    local scope = innerScope(scope, Fusion, State, Components)
                                    local titleId = scope:KeyOf(orderedTitles, index)

                                    return scope:TitleButton({
                                        ID = titleId,
                                        Gradient = props.Gradient,

                                        OnEquip = function()
                                            Actions.ProfileEquipTitle(peek(titleId))
                                        end,
                                        OnUnequip = function()
                                            Actions.ProfileUnequipTitle(peek(titleId))
                                        end
                                    })
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    })
                }
            })
        },
        Footer = scope:PrimaryButton({
            Size = UDim2.fromScale(0, 1),
            Text = "Back",
            TextSize = 24,
            Gradient = Colors.Gradients.Grey,

            [OnEvent("Activated")] = back
        }),
        Styling = {
            Character = scope:ModelDisplay({
                Size = UDim2.fromScale(0.5, 1),
                Position = UDim2.fromScale(0, 0),
                AnchorPoint = Vector2.new(0.2, 0.1),
                Model = profileStates.Model,
                CameraDistance = 12.5,
                CameraOffset = Vector3.new(0, 0.75, 0),
                CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return -0.5 + inputPosition.X * -0.75
                end),
                IntroSpring = scope:Intro(12),
                ZIndex = 10000
            })
        }
    }
end
