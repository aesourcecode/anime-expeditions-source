local Package = script:FindFirstAncestor("FusionPackage")
local Players = game:GetService("Players")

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

local Components = {
    Slot = require(Package.Components.Base.Slot),
    Stroke = require(Package.Components.Base.Stroke),
    Button = require(Package.Components.Base.Button),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GamemodeProcessor = require(Package.Components.Processors.Gamemode),
    GroupRank = require(Package.Components.Processors.GroupRank)
}

type Properties = {
    Gamemode: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>,
    [any]: any
}
local DefaultProperties: Properties = {
    DisableScaling = true,
    CornerRadius = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gamemodeStates = scope:GamemodeProcessor(props)
    local playerLevel = scope:KeyOf(Dependencies.PlayerData, "Level")
    local localRank = scope:GroupRank(Players.LocalPlayer, Dependencies.Information.GroupId)

    local requiredRank = scope:Computed(function(use)
        local role = use(gamemodeStates.RequiredRole)
        return (role and Dependencies.Information.RoleRanks[role]) or 0
    end)

    local isLevelLocked = scope:IsLessThan(playerLevel, gamemodeStates.RequiredLevel)
    local isRankLocked = scope:IsLessThan(localRank, requiredRank)

    local isLocked = scope:Computed(function(use)
        return use(isLevelLocked) or use(isRankLocked)
    end)

    local moduleScript = scope:Fallback(scope:ChildOf(script, props.Gamemode), scope:ChildOf(script, "Default"))
    local content = scope:Computed(function(use, scope: typeof(scope))
        local moduleScript = use(moduleScript)
        if not moduleScript then
            return
        end

        local success, result = pcall(require, moduleScript)
        if not success then
            warn(result)
            return
        end

        local constructor = result
        local success, result = pcall(constructor, scope, props)
        if success then
            return result
        else
            warn(result)
        end
    end)
    local hasRewards = scope:IsFilled(gamemodeStates.Rewards)

    -- Styling
    local button = scope:Value()
    local buttonStates = scope:ButtonStates(button, 25, 0.5)
    local primaryColor = scope:KeyOf(gamemodeStates.Gradient, "Keypoints", 1, "Value")

    return button:set(scope:Button(Utils.merge(props, {
        [OnEvent("Activated")] = function()
            if peek(isLocked) then
                return
            end
            props[OnEvent("Activated")]()
        end,

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.new(1, -120, 1, -32), UDim2.fromScale(1, 1), buttonStates.UIScale),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Padding = UDim.new(0, 12),

                Content = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16)
                    },
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, -2),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 24),
                                PaddingRight = UDim.new(0, 24)
                            },
                            Gamemode = scope:FlowLabel({
                                Size = UDim2.fromScale(2, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:TKeyOf(content, { "DisplayName" }, gamemodeStates.DisplayName),
                                TextSize = 36,
                                TextGradient = scope:ScrollingGradient({
                                    ColorSequence = gamemodeStates.Gradient,
                                    Keypoints = 3
                                }),
                                TextXAlignment = Enum.TextXAlignment.Left
                            }),
                            Label = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:TKeyOf(
                                    content,
                                    { "Label" },
                                    scope:Computed(function(use, scope: typeof(scope))
                                        local label = use(gamemodeStates.Label)
                                        return `{label} Gamemode`
                                    end)
                                ),
                                TextSize = 18,
                                TextColor3 = Colors.LightGray,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                ZIndex = -10
                            })
                        }
                    }),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 16),
                                PaddingRight = UDim.new(0, 16)
                            },
                            Text = scope:Block({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                FillDirection = Enum.FillDirection.Vertical,
                                Padding = UDim.new(0, 4),

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 8),
                                        PaddingRight = UDim.new(0, 8),
                                        PaddingTop = UDim.new(0, 8),
                                        PaddingBottom = UDim.new(0, 8)
                                    },
                                    scope:Block({
                                        Padding = UDim.new(0, 0),

                                        [Children] = {
                                            Header = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:KeyOf(content, "Header"),
                                                TextSize = 18,
                                                TextGradient = gamemodeStates.Gradient,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                                TextXAlignment = Enum.TextXAlignment.Left
                                            }),
                                            Title = scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = scope:KeyOf(content, "Title"),
                                                TextSize = 24,
                                                TextXAlignment = Enum.TextXAlignment.Left
                                            })
                                        }
                                    }),
                                    Subtitle = scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:KeyOf(content, "Subtitle"),
                                        TextSize = 18,
                                        TextColor3 = Colors.LightGray,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        LayoutOrder = 10
                                    })
                                }
                            }),

                            RewardPreview = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasRewards) then
                                    return scope:Block({
                                        BackgroundTransparency = 0.25,
                                        BackgroundColor3 = Colors.Black,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 8),
                                        Active = true,
                                        LayoutOrder = 10,

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = UDim.new(0, 8)
                                            },
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 8),
                                                PaddingRight = UDim.new(0, 8),
                                                PaddingTop = UDim.new(0, 8),
                                                PaddingBottom = UDim.new(0, 8)
                                            },
                                            scope:ForPairs(scope:Fallback(gamemodeStates.Rewards, {}), function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                reward: string
                                            )
                                                return index,
                                                    scope:Slot({
                                                        Asset = reward,
                                                        DisplayType = "Textless",

                                                        LayoutOrder = index,

                                                        [Children] = scope:New "UIScale" {
                                                            Scale = 56 / 100
                                                        }
                                                    })
                                            end)
                                        }
                                    })
                                end
                            end)
                        }
                    }),
                    Footer = scope:RoundFrame({
                        Size = UDim2.new(1, 0, 0, 44),
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0.5, 1),
                        LayoutOrder = 20,

                        DirectChildren = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                Labels = scope:Block({
                                    Size = UDim2.fromScale(0, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 12),

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:ForPairs(scope:Fallback(scope:KeyOf(content, "Labels"), {}), function(
                                            use,
                                            scope: typeof(scope),
                                            index: number,
                                            text: Fusion.UsedAs<
                                                string
                                            >
                                        )
                                            local hasText = scope:IsValid(text)

                                            return index,
                                                scope:Computed(function(use, scope: typeof(scope))
                                                    if use(hasText) then
                                                        return scope:Block({
                                                            Size = UDim2.fromOffset(0, 28),
                                                            AutomaticSize = Enum.AutomaticSize.X,
                                                            BackgroundColor3 = Colors.DarkerGray,
                                                            BackgroundTransparency = 0,
                                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                                            LayoutOrder = index,

                                                            [Children] = {
                                                                scope:New "UICorner" {
                                                                    CornerRadius = UDim.new(0, 4)
                                                                },
                                                                scope:New "UIPadding" {
                                                                    PaddingLeft = UDim.new(0, 8),
                                                                    PaddingRight = UDim.new(0, 8)
                                                                },
                                                                scope:StyledTextLabel({
                                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                                    Text = text,
                                                                    TextSize = 18,
                                                                    TextColor3 = Colors.LightGray,
                                                                    FontFace = Font.fromName(
                                                                        "Montserrat",
                                                                        Enum.FontWeight.Bold
                                                                    )
                                                                })
                                                            }
                                                        })
                                                    end
                                                end)
                                        end)
                                    }
                                }),
                                Control = scope:Block({
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 8),
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 8),
                                            PaddingRight = UDim.new(0, 8)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Click to view",
                                            TextSize = 18,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                        }),
                                        scope:Icon_26px({
                                            Icon = Images.Icons_26px.LeftMouseButton,
                                            LayoutOrder = 10
                                        })
                                    }
                                })
                            }
                        })
                    })
                },
                Styling = {
                    MapPreview = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,
                        Image = scope:Fallback(scope:KeyOf(content, "PreviewImage"), ""),
                        ImageTransparency = scope:Lerp(0.5, 0.8, buttonStates.HoverSpring),
                        ZIndex = -100,

                        [Children] = scope:New "UICorner" {
                            CornerRadius = props.CornerRadius
                        }
                    },
                    BackgroundGradient = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.5,
                        ZIndex = -90,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = props.CornerRadius
                            },
                            scope:New "UIGradient" {
                                Color = gamemodeStates.Gradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    }
                },
                Overlay = {
                    Locked = scope:Computed(function(use, scope: typeof(scope))
                        if use(isLocked) then
                            local LockedText = scope:Computed(function(use)
                                if use(isRankLocked) then
                                    local primaryColor = use(primaryColor) or Colors.White
                                    local requiredRole = use(gamemodeStates.RequiredRole)
                                    return Utils.weight(
                                        Utils.color(Utils.transparency(requiredRole, 0), primaryColor),
                                        "ExtraBold"
                                    )
                                end
                                if use(isLevelLocked) then
                                    local primaryColor = use(primaryColor) or Colors.White
                                    local requiredLevel = use(gamemodeStates.RequiredLevel) or 0
                                    return Utils.weight(
                                        Utils.color(Utils.transparency(`Level {requiredLevel}`, 0), primaryColor),
                                        "ExtraBold"
                                    )
                                end
                            end)

                            return scope:StyledBlock({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                ZIndex = -10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 16),
                                        PaddingRight = UDim.new(0, 16)
                                    },
                                    scope:Icon_26px({
                                        Icon = Images.Icons_26px.Locked,
                                        ImageGradient = gamemodeStates.Gradient
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = "Locked",
                                        TextSize = 24,
                                        LayoutOrder = 10
                                    }),
                                    scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Output(
                                            string.format,
                                            `You must be %s to play this gamemode!`,
                                            LockedText
                                        ),
                                        TextSize = 20,
                                        TextTransparency = 0.25,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true,
                                        LayoutOrder = 20
                                    })
                                },
                                Styling = scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.5),
                                    BackgroundTransparency = 0.25,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = props.CornerRadius
                                    }
                                }
                            })
                        end
                    end),
                    scope:Stroke({
                        Inset = 3,
                        Thickness = 3,
                        CornerRadius = props.CornerRadius,
                        ZIndex = 10
                    }),
                    scope:Stroke({
                        Inset = 5,
                        Thickness = 2,
                        Color = Colors.White,
                        Transparency = scope:Lerp(0.9, 0.5, buttonStates.HoverSpring),
                        CornerRadius = props.CornerRadius,
                        ZIndex = 20,

                        [Children] = scope:New "UIGradient" {
                            Color = gamemodeStates.Gradient,
                            Transparency = NumberSequence.new(0, 1),
                            Rotation = 90
                        }
                    }),
                    Hovering = scope:Computed(function(use, scope: typeof(scope))
                        if use(buttonStates.Hovering) then
                            return scope:Stroke({
                                Thickness = 2,
                                Inset = 0,
                                Color = Colors.White,
                                Transparency = 0.25,
                                CornerRadius = props.CornerRadius
                            })
                        end
                    end)
                }
            })
        }
    })))
end
