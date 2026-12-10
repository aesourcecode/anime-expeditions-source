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

local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    ButtonBase = require(Package.Components.Base.Button),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local shinyUnit = scope:Value()
    local normalUnit = scope:Value()

    local shinyUnitStates = scope:UnitProcessor({
        ID = shinyUnit
    })
    local normalUnitStates = scope:UnitProcessor({
        ID = normalUnit
    })

    local isShinyUnitSelected = scope:IsValid(shinyUnitStates.Data)
    local isNormalUnitSelected = scope:IsValid(normalUnitStates.Data)
    local isTransferAllowed = scope:And(isShinyUnitSelected, isNormalUnitSelected, scope:Not(normalUnitStates.Shiny))

    -- Styling
    local _intro = scope:Intro(12)
    local overlayEffect = scope:Value()
    local backgroundEffect = scope:Value()
    local scaleSpring = scope:Spring(scope:Value(1), 15, 0.5)
    local gradient = Colors.Gradients.Exclusive

    -- Functions
    local function selectUnit(selectingState: Fusion.Value<string>, title: string)
        local blacklistedStates = if selectingState == shinyUnit then normalUnitStates else shinyUnitStates
        local isFilteringShiny = selectingState == shinyUnit
        local isFilteringNonShiny = selectingState ~= shinyUnit

        local unitName = peek(blacklistedStates.Asset)
        local evolutionTree = Actions.GetShinyTransferUnits(unitName)
        local assets = {}
        for _, asset in evolutionTree do
            assets[asset] = true
        end

        local blacklistedId = peek(blacklistedStates.ID)
        local blacklistedIds = if blacklistedId then { [blacklistedId] = true } else nil

        selectingState:set(nil)

        scope:UnitSelectionPrompt({
            Title = title or "Shiny Transfer",
            Filters = {
                Asset = assets,
                Extra = {
                    Shiny = isFilteringShiny,
                    Locked = if isFilteringShiny then false else nil,
                    InTrainingGrounds = false
                },
                Blacklist = {
                    Equipped = if isFilteringShiny then true else nil,
                    ID = blacklistedIds
                }
            },
            Gradient = gradient,
            OnSelect = function(unitId: string)
                selectingState:set(unitId)
            end
        })
    end
    local function confirmTransfer()
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Transfer Confirmation",
            Text = `Are you sure you would like to transfer this shiny unit? The shiny unit will be permanently deleted.`,
            SubText = Utils.transparency(Utils.color("You will NOT be able to undo this deletion!", Colors.Red), 0),
            AcceptText = "Confirm",
            Icon = Images.Icons_26px.Star,
            UnitID = shinyUnit,
            DelayTime = 1,
            StackOrder = 2,

            OnAccept = function()
                coroutine.resume(thread, true)
            end,
            OnCancel = function()
                coroutine.resume(thread, false)
            end
        })
        return coroutine.yield()
    end
    local function transferEffect()
        scaleSpring:addVelocity(5)
        scope:DirectionalBurst({
            Size = UDim2.fromScale(2, 1),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            Gradient = gradient,
            Count = 12,
            Lifetime = 2,
            Direction = Vector2.xAxis,
            Parent = overlayEffect
        })
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 0.9,
            Gradient = gradient,
            Lifetime = 3,
            Rotation = 0,
            Parent = backgroundEffect
        })
    end

    local function transfer()
        if not confirmTransfer() then
            return
        end

        local result = Actions.TransferShinyUnit(peek(shinyUnit), peek(normalUnit))
        if result then
            transferEffect()
            shinyUnit:set(nil)
        end
    end

    return scope:Menu({
        Size = UDim2.fromOffset(1080, 640),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Shiny Transfer",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("ShinyTransfer")
        end,

        HeaderChildren = {},

        [Children] = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 12),

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12)
                },
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Transfer the Shiny status of a unit onto another of the same unit!",
                            TextSize = 24,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "The Shiny unit will be permanently DELETED!",
                            TextSize = 24,
                            TextTransparency = 0.5,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        })
                    }
                }),
                Content = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 32),
                            PaddingRight = UDim.new(0, 32)
                        },
                        ShinyUnit = scope:Block({
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                Header = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8),
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Shiny Unit",
                                            TextSize = 24,
                                            TextWrapped = true,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        }
                                    }
                                }),
                                Content = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 32),
                                            PaddingBottom = UDim.new(0, 32),
                                            PaddingLeft = UDim.new(0, 24),
                                            PaddingRight = UDim.new(0, 24)
                                        },
                                        scope:New "Frame" {
                                            Size = UDim2.fromOffset(200, 200),
                                            BackgroundTransparency = 1,

                                            [Children] = {
                                                scope:Slot({
                                                    Size = UDim2.fromOffset(160, 160),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Asset = shinyUnitStates.Asset,
                                                    Data = shinyUnitStates.Data,
                                                    AssetType = "Unit",
                                                    Outlined = scope:Not(isShinyUnitSelected),
                                                    DisplayType = "Inventory",

                                                    [OnEvent("Activated")] = function()
                                                        selectUnit(shinyUnit, "Shiny Unit")
                                                    end,

                                                    [Children] = scope:New "UIScale" {
                                                        Scale = 200 / 160
                                                    }
                                                })
                                            }
                                        }
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Color = Colors.White,
                                            Transparency = 0.9,
                                            CornerRadius = UDim.new(0, 8)
                                        })
                                    }
                                }),
                                Footer = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),
                                    LayoutOrder = 20,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 12),
                                            PaddingBottom = UDim.new(0, 12),
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = `This unit will be permanently DELETED!`,
                                            TextSize = 22,
                                            TextTransparency = 0.25,
                                            TextWrapped = true,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,
                                            BackgroundTransparency = 0.5,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Color = Colors.DarkerGray,
                                            CornerRadius = UDim.new(0, 8)
                                        })
                                    }
                                })
                            }
                        }),
                        scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(72, 72),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://85387188452863",
                            ImageColor3 = Colors.Gray,
                            LayoutOrder = 5
                        },
                        NormalUnit = scope:Block({
                            AutomaticSize = Enum.AutomaticSize.Y,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                Header = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 8),
                                            PaddingBottom = UDim.new(0, 8),
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Normal Unit",
                                            TextSize = 24,
                                            TextWrapped = true,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        }
                                    }
                                }),
                                Content = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 32),
                                            PaddingBottom = UDim.new(0, 32),
                                            PaddingLeft = UDim.new(0, 24),
                                            PaddingRight = UDim.new(0, 24)
                                        },
                                        scope:New "Frame" {
                                            Size = UDim2.fromOffset(200, 200),
                                            BackgroundTransparency = 1,

                                            [Children] = {
                                                scope:Slot({
                                                    Size = UDim2.fromOffset(160, 160),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Asset = normalUnitStates.Asset,
                                                    Data = normalUnitStates.Data,
                                                    AssetType = "Unit",
                                                    Outlined = scope:Not(isNormalUnitSelected),
                                                    DisplayType = "Inventory",
                                                    LayoutOrder = 10,

                                                    [OnEvent("Activated")] = function()
                                                        selectUnit(normalUnit, "Normal Unit")
                                                    end,

                                                    [Children] = scope:New "UIScale" {
                                                        Scale = 200 / 160
                                                    }
                                                })
                                            }
                                        }
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.Black,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Color = Colors.White,
                                            Transparency = 0.9,
                                            CornerRadius = UDim.new(0, 8)
                                        })
                                    },

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }
                                }),
                                Footer = scope:StyledBlock({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),
                                    LayoutOrder = 20,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingTop = UDim.new(0, 12),
                                            PaddingBottom = UDim.new(0, 12),
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = `This unit will become a Shiny unit!`,
                                            TextSize = 22,
                                            TextTransparency = 0.25,
                                            TextWrapped = true,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,
                                            BackgroundTransparency = 0.5,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 8)
                                                }
                                            }
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Color = Colors.DarkerGray,
                                            CornerRadius = UDim.new(0, 8)
                                        })
                                    }
                                })
                            }
                        })
                    }
                }),
                Footer = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Position = UDim2.fromScale(0, 1),
                    AnchorPoint = Vector2.yAxis,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 100,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12)
                        },
                        scope:BuyButton({
                            Size = UDim2.fromOffset(360, 72),
                            Currency = "Gold",
                            Price = Dependencies.Information.ShinyTransferCost,
                            BuyText = "Transfer Shiny",
                            TextSize = 26,
                            Disabled = scope:Not(isTransferAllowed),
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = transfer
                        })
                    }
                })
            },
            Styling = backgroundEffect:set(scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1
            }),
            Overlay = overlayEffect:set(scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1
            })
        })
    })
end
