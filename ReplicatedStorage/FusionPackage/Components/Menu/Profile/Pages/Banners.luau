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
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    CanScroll = require(Package.Components.Processors.CanScroll),
    ProfileProcessor = require(Package.Components.Processors.Profile),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    MinorStatLabel = require(Package.Components.Menu.UnitInventory.MinorStatLabel),
    BannerButton = require(Package.Components.Menu.Profile.BannerButton),
    ProfilePage = require(Package.Components.Menu.Profile.Pages.Profile)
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
    local previewBanner = scope:GetState("ProfileBannerPreview")
    local isPreviewingBanner = scope:IsValid(previewBanner)
    local isPreviewingProfile = scope:Value(false)

    local bannerStates = scope:ProfileBannerProcessor({
        Asset = scope:Fallback(previewBanner, profileStates.EquippedBanner)
    })

    local banners = Dependencies.Information.ProfileBanners
    local playerBannerData = Dependencies.ProfileBannerData

    local visibleBanners = scope:Computed(function(use, scope: typeof(scope))
        local playerBannerData = use(playerBannerData) or {}
        local output = {}

        for banner, bannerInfo in banners do
            if bannerInfo.Hidden then
                continue
            end
            output[banner] = bannerInfo
        end
        for banner, bannerData in playerBannerData do
            local bannerData = use(bannerData) or {}
            output[banner] = bannerData
        end
        return output
    end)
    local searchedBanners = scope:AssetSearcher({
        Assets = visibleBanners,
        Text = searchText
    })
    local orderedBanners = scope:OrderedKeys(searchedBanners)
    local _bannerKeys = scope:StableKeys(orderedBanners)

    -- Preview Content
    local previewContent = scope:Computed(function(use, scope: typeof(scope))
        if use(isPreviewingProfile) then
            return scope:ProfilePage(Utils.merge(props, {
                Gradient = bannerStates.AssetGradient
            }))
        end
    end)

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
    local function clearPreview()
        previewBanner:set(nil)
        isPreviewingProfile:set(false)
    end
    local function togglePreviewProfile()
        isPreviewingProfile:set(not peek(isPreviewingProfile))
    end

    table.insert(scope, clearPreview)

    return {
        Title = "Banners",
        Background = bannerStates.Image,
        Gradient = bannerStates.AssetGradient,

        Content = {
            Preview = scope:KeyOf(previewContent, "Content"),
            Banners = scope:Computed(function(use, scope: typeof(scope))
                if not use(isPreviewingProfile) then
                    return {
                        scope:New "UIListLayout" {
                            SortOrder = Enum.SortOrder.LayoutOrder,
                            Padding = UDim.new(0, 0)
                        },
                        Body = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,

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
                                            Text = scope:Switch(isPreviewingBanner)({
                                                [false] = "Equipped Banner",
                                                [true] = "Previewing Banner"
                                            }),
                                            TextSize = 22,
                                            TextTransparency = 0.25,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextWrapped = true
                                        }),
                                        scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Fallback(bannerStates.DisplayName, "No Banner"),
                                            TextSize = 32,
                                            TextGradient = scope:ScrollingGradient({
                                                ColorSequence = bannerStates.AssetGradient
                                            }),
                                            GradientRotation = 0,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextWrapped = true,
                                            LayoutOrder = 10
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
                                            Visible = scope:Not(isPreviewingBanner),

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
                                            Visible = scope:Not(isPreviewingBanner),
                                            LayoutOrder = 10,

                                            ItemCount = scope:Length(orderedBanners),
                                            ItemHeight = 120,
                                            ItemPadding = 4,
                                            RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                                                local scope = innerScope(scope, Fusion, State, Components)
                                                local banner = scope:KeyOf(orderedBanners, index)

                                                return scope:BannerButton({
                                                    Banner = banner,

                                                    OnEquip = function()
                                                        Actions.ProfileEquipBanner(peek(banner))
                                                    end,
                                                    OnUnequip = function()
                                                        Actions.ProfileUnequipBanner(peek(banner))
                                                    end,
                                                    OnPreview = function(image: string)
                                                        if peek(previewBanner) == image then
                                                            previewBanner:set(nil)
                                                        else
                                                            previewBanner:set(image)
                                                        end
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
                    }
                end
            end)
        },
        Footer = {
            Back = scope:Computed(function(use, scope: typeof(scope))
                if not use(isPreviewingBanner) then
                    return scope:PrimaryButton({
                        Size = UDim2.fromScale(0, 1),
                        Text = "Back",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Grey,

                        [OnEvent("Activated")] = back
                    })
                end
            end),
            EndPreview = scope:Computed(function(use, scope: typeof(scope))
                if use(isPreviewingBanner) then
                    return {
                        scope:PrimaryButton({
                            Size = UDim2.fromScale(0, 1),
                            Text = "Stop Previewing",
                            TextSize = 24,
                            Gradient = Colors.Gradients.Red,

                            [OnEvent("Activated")] = clearPreview
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromScale(0, 1),
                            Text = scope:Switch(isPreviewingProfile)({
                                Default = "View Profile",
                                [true] = "Hide Profile"
                            }),
                            TextSize = 24,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = togglePreviewProfile
                        })
                    }
                end
            end)
        },
        Styling = {
            Preview = scope:KeyOf(previewContent, "Styling"),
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
                Visible = scope:Not(isPreviewingBanner),
                ZIndex = 10000
            })
        }
    }
end
