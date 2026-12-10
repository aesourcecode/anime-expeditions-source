local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ItemLabel = require(Package.Components.Labels.ItemLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MemberIcon = require(Package.Components.Menu.Guild.Pages.Members.MemberIcon),
    MemberCount = require(Package.Components.Menu.Guild.MemberCount),
    StyledFrame = require(Package.Components.Menu.Guild.Frame)
}

type Properties = {
    SelectedSorter: Fusion.UsedAs<string>,
    Reversed: Fusion.UsedAs<boolean>?,
    Management: Fusion.UsedAs<boolean>?,
    OnSorterActivated: (sorter: string) -> (),
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(props, DefaultProperties)

    local isNameSelected = scope:IsEqual(props.SelectedSorter, "Name")
    local isRoleSelected = scope:IsEqual(props.SelectedSorter, "Role")
    local isGoldSelected = scope:IsEqual(props.SelectedSorter, "Gold")

    local nameTransparency = scope:Switch(isNameSelected)({
        [false] = 0.75,
        [true] = 0.5
    })
    local roleTransparency = scope:Switch(isRoleSelected)({
        [false] = 0.75,
        [true] = 0.5
    })
    local goldTransparency = scope:Switch(isGoldSelected)({
        [false] = 0.75,
        [true] = 0.5
    })

    return scope:StyledBlock({
        Size = UDim2.new(1, 0, 0, 28),
        AutomaticSize = Enum.AutomaticSize.None,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 8),
                PaddingBottom = UDim.new(0, 8),
                PaddingLeft = UDim.new(0, 14),
                PaddingRight = UDim.new(0, 24)
            },
            Padding = scope:New "Frame" {
                Size = UDim2.fromOffset(40, 0),
                BackgroundTransparency = 1
            },
            Name = scope:StyledBlock({
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 10,

                Content = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Name",
                        TextSize = 16,
                        TextTransparency = nameTransparency,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(24, 24),
                        Icon = Images.Icons_26px.DownArrow,
                        ImageTransparency = nameTransparency,
                        MirrorYAxis = scope:Switch(isNameSelected)({
                            [true] = props.Reversed,
                            [false] = false
                        }),
                        LayoutOrder = 10
                    })
                },
                Styling = scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    TextTransparency = 1,

                    [OnEvent("Activated")] = function()
                        props.OnSorterActivated("Name")
                    end
                },
                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }
            }),
            Role = scope:StyledBlock({
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 20,

                Content = {
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = "Role",
                        TextSize = 16,
                        TextTransparency = roleTransparency,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                    }),
                    scope:Icon_26px({
                        Size = UDim2.fromOffset(24, 24),
                        Icon = Images.Icons_26px.DownArrow,
                        ImageTransparency = roleTransparency,
                        MirrorYAxis = scope:Switch(isRoleSelected)({
                            [true] = props.Reversed,
                            [false] = false
                        }),
                        LayoutOrder = 10
                    })
                },
                Styling = scope:New "TextButton" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    TextTransparency = 1,

                    [OnEvent("Activated")] = function()
                        props.OnSorterActivated("Role")
                    end
                }
            }),
            Content = scope:StyledBlock({
                Size = UDim2.fromOffset(160, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 4),
                LayoutOrder = 30,

                Content = {
                    Gold = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.Management) then
                            return {
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Gold Donated",
                                    TextSize = 16,
                                    TextTransparency = goldTransparency,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                }),
                                scope:Icon_26px({
                                    Size = UDim2.fromOffset(24, 24),
                                    Icon = Images.Icons_26px.DownArrow,
                                    ImageTransparency = goldTransparency,
                                    MirrorYAxis = scope:Switch(isGoldSelected)({
                                        [true] = props.Reversed,
                                        [false] = false
                                    }),
                                    LayoutOrder = 10
                                })
                            }
                        end
                    end),
                    Management = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Management) then
                            return {
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = "Management",
                                    TextSize = 16,
                                    TextTransparency = goldTransparency,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                })
                            }
                        end
                    end)
                },
                Styling = scope:Computed(function(use, scope: typeof(scope))
                    if not use(props.Management) then
                        return scope:New "TextButton" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundTransparency = 1,
                            TextTransparency = 1,

                            [OnEvent("Activated")] = function()
                                props.OnSorterActivated("Gold")
                            end
                        }
                    end
                end)
            })
        },
        Styling = scope:New "Frame" {
            Size = UDim2.new(1, -4, 1, 0),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundColor3 = Colors.Black,

            [Children] = {
                scope:New "UIGradient" {
                    Transparency = NumberSequence.new(0, 1),
                    Rotation = 90
                },
                scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    })
end
