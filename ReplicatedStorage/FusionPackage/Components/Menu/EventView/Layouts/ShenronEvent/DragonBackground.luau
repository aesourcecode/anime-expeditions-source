local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Out = Fusion.Out
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Frame = require(Package.Components.Base.Frame)
local Image = require(Package.Components.Base.Image)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Image = require(Package.Components.Base.Image),
    Stroke = require(Package.Components.Base.Stroke)
}

local DefaultProperties: Frame.Properties = {
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(255, 118, 20),
    ClipsDescendants = true
}

local function LayeredStar(scope: Fusion.Scope, props: Image.Properties?)
    local scope = innerScope(scope, Fusion, State, Components)
    local props: Image.Properties = props or {}
    local colors = props.Colors

    return scope:Image(Utils.merge(props, {
        Name = "LayeredStar",
        Image = "rbxassetid://80698095313086",
        ImageColor3 = colors.Highlight,
        ScaleType = Enum.ScaleType.Fit,

        [Children] = scope:Image({
            Size = UDim2.new(1, -24, 1, -24),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = "rbxassetid://80698095313086",
            ImageColor3 = colors.Shadow,
            ScaleType = Enum.ScaleType.Fit,

            [Children] = scope:Image({
                Size = UDim2.new(1, -24, 1, -24),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Image = "rbxassetid://80698095313086",
                ImageColor3 = colors.Highlight,
                ScaleType = Enum.ScaleType.Fit
            })
        })
    }))
end

return function(scope: Fusion.Scope, props: Frame.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Styling
    local intros = {
        scope:Intro(4),
        scope:Intro(6),
        scope:Intro(8),
        scope:Intro(10),
        scope:Intro(12)
    }

    local aspectRatio = 1920 / 1080
    local absoluteSize = scope:Value()

    local size = scope:Computed(function(use)
        local absoluteSize = use(absoluteSize) or Vector2.one
        local absoluteRatio = absoluteSize.X / absoluteSize.Y

        if absoluteRatio > aspectRatio then
            return UDim2.fromScale(1, 10)
        end
        return UDim2.fromScale(10, 1)
    end)

    -- Colors
    local color = props.BackgroundColor3
    local colors = {
        Fill = color,
        Crescent = scope:Output(Utils.overlay, color, Colors.White, 0.75),
        Highlight = scope:Output(Utils.overlay, color, Colors.White, 0.25),
        Shadow = scope:Lerp(color, Colors.Black, 0.2)
    }

    return scope:Frame(Utils.merge(props, {
        [Out("AbsoluteSize")] = absoluteSize,

        [Children] = {
            props[Children],

            scope:Frame({
                Size = size,
                BackgroundColor3 = colors.Fill,
                BackgroundTransparency = 0,

                [Children] = {
                    scope:New "UIAspectRatioConstraint" {
                        AspectRatio = 1920 / 1080
                    },

                    Crescent = scope:Frame({
                        Size = UDim2.new(1, 16, 1, 16),

                        [Keys.Parallax] = true,
                        [Children] = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            Position = scope:Lerp(UDim2.fromScale(0, 0.25), UDim2.new(), intros[1]),

                            [Children] = {
                                scope:Frame({
                                    Size = UDim2.fromScale(1933 / 1920, 1933 / 1080),
                                    Position = UDim2.fromScale(-89 / 1920, -790 / 1080),
                                    BackgroundColor3 = colors.Crescent,
                                    BackgroundTransparency = 0,
                                    ZIndex = 10,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(1581 / 1920, 1581 / 1080),
                                    Position = UDim2.fromScale(109 / 1920, -463 / 1080),
                                    BackgroundColor3 = colors.Fill,
                                    BackgroundTransparency = 0,
                                    ZIndex = 20,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                })
                            }
                        })
                    }),

                    Rings = scope:Frame({
                        Size = UDim2.new(1, 32, 1, 32),
                        ZIndex = 50,

                        [Keys.Parallax] = true,
                        [Children] = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            Position = scope:Lerp(UDim2.fromScale(0, 0.25), UDim2.new(), intros[3]),

                            [Children] = {
                                scope:Stroke({
                                    Size = UDim2.fromScale(640 / 1920, 640 / 1080),
                                    Position = UDim2.fromScale(-441 / 1920, -170 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(560 / 1920, 560 / 1080),
                                    Position = UDim2.fromScale(415 / 1920, -280 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(400 / 1920, 400 / 1080),
                                    Position = UDim2.fromScale(455 / 1920, -160 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(400 / 1920, 400 / 1080),
                                    Position = UDim2.fromScale(455 / 1920, -160 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(800 / 1920, 800 / 1080),
                                    Position = UDim2.fromScale(377 / 1920, 445 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(560 / 1920, 560 / 1080),
                                    Position = UDim2.fromScale(497 / 1920, 565 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(560 / 1920, 560 / 1080),
                                    Position = UDim2.fromScale(1364 / 1920, -127 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(400 / 1920, 400 / 1080),
                                    Position = UDim2.fromScale(1484 / 1920, -7 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                }),
                                scope:Stroke({
                                    Size = UDim2.fromScale(640 / 1920, 640 / 1080),
                                    Position = UDim2.fromScale(1371 / 1920, 645 / 1080),
                                    AnchorPoint = Vector2.zero,
                                    Thickness = 8,
                                    Inset = 8,
                                    Color = colors.Highlight,
                                    CornerRadius = UDim.new(1, 0)
                                })
                            }
                        })
                    }),

                    SmallDots = scope:Frame({
                        Size = UDim2.new(1, 64, 1, 64),

                        [Keys.Parallax] = true,
                        [Children] = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            Position = scope:Lerp(UDim2.fromScale(0, 0.25), UDim2.new(), intros[5]),

                            [Children] = {
                                scope:Frame({
                                    Size = UDim2.fromScale(80 / 1920, 80 / 1080),
                                    Position = UDim2.fromScale(-10 / 1920, 833 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(64 / 1920, 64 / 1080),
                                    Position = UDim2.fromScale(55 / 1920, 894 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(80 / 1920, 80 / 1080),
                                    Position = UDim2.fromScale(387 / 1920, 40 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(80 / 1920, 80 / 1080),
                                    Position = UDim2.fromScale(777 / 1920, 200 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(64 / 1920, 64 / 1080),
                                    Position = UDim2.fromScale(514 / 1920, 958 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(80 / 1920, 80 / 1080),
                                    Position = UDim2.fromScale(1097 / 1920, 645 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(80 / 1920, 80 / 1080),
                                    Position = UDim2.fromScale(1221 / 1920, 17 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(80 / 1920, 80 / 1080),
                                    Position = UDim2.fromScale(1444 / 1920, 333 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(80 / 1920, 80 / 1080),
                                    Position = UDim2.fromScale(1779 / 1920, 565 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(64 / 1920, 64 / 1080),
                                    Position = UDim2.fromScale(1844 / 1920, 520 / 1080),
                                    BackgroundColor3 = colors.Highlight,
                                    BackgroundTransparency = 0,
                                    ZIndex = 40,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                })
                            }
                        })
                    }),

                    LargeDots = scope:Frame({
                        Size = UDim2.new(1, 32, 1, 32),
                        ZIndex = 60,

                        [Keys.Parallax] = true,
                        [Children] = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            Position = scope:Lerp(UDim2.fromScale(0, 0.25), UDim2.new(), intros[4]),

                            [Children] = {
                                scope:Frame({
                                    Size = UDim2.fromScale(240 / 1920, 240 / 1080),
                                    Position = UDim2.fromScale(535 / 1920, -80 / 1080),
                                    BackgroundColor3 = colors.Shadow,
                                    BackgroundTransparency = 0,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(320 / 1920, 320 / 1080),
                                    Position = UDim2.fromScale(617 / 1920, 685 / 1080),
                                    BackgroundColor3 = colors.Shadow,
                                    BackgroundTransparency = 0,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(1, 0)
                                        },
                                        scope:Image({
                                            Size = UDim2.fromScale(240 / 320, 240 / 320),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Image = "rbxassetid://80698095313086",
                                            ImageColor3 = colors.Highlight
                                        })
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(240 / 1920, 240 / 1080),
                                    Position = UDim2.fromScale(1564 / 1920, 85 / 1080),
                                    BackgroundColor3 = colors.Shadow,
                                    BackgroundTransparency = 0,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = UDim.new(1, 0)
                                        },
                                        scope:Image({
                                            Size = UDim2.fromScale(160 / 240, 160 / 240),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Rotation = -30,
                                            Image = "rbxassetid://80698095313086",
                                            ImageColor3 = colors.Highlight
                                        })
                                    }
                                }),
                                scope:Frame({
                                    Size = UDim2.fromScale(320 / 1920, 320 / 1080),
                                    Position = UDim2.fromScale(1544 / 1920, 805 / 1080),
                                    BackgroundColor3 = colors.Shadow,
                                    BackgroundTransparency = 0,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(1, 0)
                                    }
                                })
                            }
                        })
                    }),

                    Stars = scope:Frame({
                        Size = UDim2.new(1, 48, 1, 48),
                        ZIndex = 80,

                        [Keys.Parallax] = true,
                        [Children] = scope:Frame({
                            Size = UDim2.fromScale(1, 1),
                            Position = scope:Lerp(UDim2.fromScale(0, 0.25), UDim2.new(), intros[2]),

                            [Children] = {
                                LayeredStar(scope, {
                                    Size = UDim2.fromScale(240 / 1920, 240 / 1080),
                                    Position = UDim2.fromScale(169 / 1920, 120 / 1080),
                                    Rotation = 30,
                                    Colors = colors
                                }),
                                LayeredStar(scope, {
                                    Size = UDim2.fromScale(128 / 1920, 128 / 1080),
                                    Position = UDim2.fromScale(655 / 1920, 488 / 1080),
                                    Rotation = 15,
                                    Colors = colors
                                }),
                                LayeredStar(scope, {
                                    Size = UDim2.fromScale(240 / 1920, 240 / 1080),
                                    Position = UDim2.fromScale(1107 / 1920, 317 / 1080),
                                    Rotation = -30,
                                    Colors = colors
                                })
                            }
                        })
                    })
                }
            })
        }
    }))
end
