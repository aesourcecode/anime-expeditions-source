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
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    StatPotentialButton = require(Package.Components.Menu.StatTransfer.StatPotentialButton)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local sacrificeUnit = scope:Value()
    local keepUnit = scope:Value()

    local potentialStats = { "Damage", "SPA", "Range" }
    local selectedStats = scope:Value({}) -- Damage = true, SPA = true, Range = true,
    local selectedArray = scope:Computed(function(use, scope: typeof(scope))
        local selectedStats = use(selectedStats)
        local output = {}

        for stat in selectedStats do
            table.insert(output, stat)
        end
        return output
    end)

    local sacrificeUnitStates = scope:UnitProcessor({
        ID = sacrificeUnit
    })
    local keepUnitStates = scope:UnitProcessor({
        ID = keepUnit
    })
    local resultUnitData = scope:Computed(function(use, scope: typeof(scope))
        local sacrificeData = use(sacrificeUnitStates.Data)
        local keepData = use(keepUnitStates.Data)
        if not sacrificeData or not keepData then
            return keepData
        end

        local selectedStats = use(selectedStats)
        local resultData = Utils.deepCopy(keepData)

        for stat in selectedStats do
            resultData.StatPotential[stat] = sacrificeData.StatPotential[stat]
        end
        return resultData
    end)
    local resultUnitStates = scope:UnitProcessor({
        Data = resultUnitData
    })

    local isSacrificeUnitSelected = scope:IsValid(sacrificeUnitStates.Data)
    local isKeepUnitSelected = scope:IsValid(keepUnitStates.Data)
    local isNoStatSelected = scope:IsEqual(scope:Length(selectedStats), 0)
    local isTransferAllowed = scope:And(isSacrificeUnitSelected, isKeepUnitSelected, scope:Not(isNoStatSelected))

    -- Styling
    local _intro = scope:Intro(12)
    local overlayEffect = scope:Value()
    local backgroundEffect = scope:Value()
    local scaleSpring = scope:Spring(scope:Value(1), 15, 0.5)
    local gradient = Colors.Gradients.StatReroll

    -- Functions
    local function getAllowedRarities(isSacrificeUnit: boolean)
        local StatPotential = Dependencies.Information.StatPotential
        local orderedRarities = Dependencies.Information.OrderedRarities
        local transferAnyRarity = StatPotential.TransferAnyRarity
        local minimumTransferRarity = StatPotential.MinimumTransferRarity

        local sacrificeRarity = peek(sacrificeUnitStates.Rarity)
        local keepRarity = peek(keepUnitStates.Rarity)
        local allowedRarities = {}

        for index = 1, #orderedRarities do
            local rarity = orderedRarities[index]
            if isSacrificeUnit then
                sacrificeRarity = rarity
            else
                keepRarity = rarity
            end
            if
                Dependencies.Information.StatPotential:IsTransferAllowed(orderedRarities, sacrificeRarity, keepRarity)
            then
                allowedRarities[rarity] = true
            end
        end
        return allowedRarities
    end
    local function selectUnit(selectingState: Fusion.Value<string>, title: string)
        local isSacrificeUnit = selectingState == sacrificeUnit
        local isLockedBlacklisted = if isSacrificeUnit then false else nil
        local blacklisted = if isSacrificeUnit then keepUnit else sacrificeUnit
        local allowedRarities = getAllowedRarities(isSacrificeUnit)

        local blacklistedId = peek(blacklisted)
        local blacklistedIds = if blacklistedId then { [blacklistedId] = true } else nil

        scope:UnitSelectionPrompt({
            Title = title or "Stat Transfer",
            Filters = {
                Rarity = allowedRarities,
                Extra = {
                    Locked = isLockedBlacklisted,
                    InTrainingGrounds = false
                },
                Blacklist = {
                    ID = blacklistedIds
                }
            },
            Gradient = gradient,
            OnSelect = function(unitId: string)
                selectingState:set(unitId)
            end
        })
    end
    local function toggleStat(stat: string)
        local currentStats = peek(selectedStats)
        if currentStats[stat] then
            currentStats[stat] = nil
        else
            currentStats[stat] = true
        end
        selectedStats:set(currentStats)
    end
    local function confirmStats()
        local thread = coroutine.running()
        local selectedArray = peek(selectedArray)
        local concat = Utils.weight(Utils.transparency(table.concat(selectedArray, ", "), 0), "ExtraBold")
        local suffix = if #selectedArray == 1 then "" else "s"

        scope:ConfirmationPrompt({
            Title = "Transfer Confirmation",
            Text = `Are you sure you would like to replace this unit's {concat} stat potential{suffix}?`,
            SubText = Utils.transparency(Utils.color("You will NOT be able to undo this replacement!", Colors.Red), 0),
            AcceptText = "Confirm",
            Icon = Images.Icons_26px.Change,
            UnitID = keepUnit,
            DelayTime = 0.5,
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
    local function confirmReset()
        local thread = coroutine.running()
        local concat = Utils.weight(Utils.transparency("Trait, Level, Stat Potentials", 0), "ExtraBold")

        scope:ConfirmationPrompt({
            Title = "Reset Confirmation",
            Text = `Are you sure you would like to reset this unit's {concat}?`,
            SubText = Utils.transparency(Utils.color("You will NOT be able to undo this reset!", Colors.Red), 0),
            AcceptText = "Confirm",
            Icon = Images.Icons_26px.Change,
            UnitID = sacrificeUnit,
            DelayTime = 0.5,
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
        if not confirmStats() then
            return
        end
        if not confirmReset() then
            return
        end

        local result = Actions.TransferStatPotential(peek(sacrificeUnit), peek(keepUnit), peek(selectedStats))
        if result then
            transferEffect()
            sacrificeUnit:set(nil)
            selectedStats:set({})
        end
    end

    return scope:Menu({
        Size = UDim2.fromOffset(1080, 640),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Stat Transfer",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("StatTransfer")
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
                            Text = "Transfer a unit's stat potentials onto another unit!",
                            TextSize = 24,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Click on a stat to enable/disable its transfer!",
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
                        SacrificeUnit = scope:Block({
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
                                            Text = "To Sacrifice:",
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
                                            Size = UDim2.fromOffset(128, 128),
                                            BackgroundTransparency = 1,

                                            [Children] = {
                                                scope:Slot({
                                                    Size = UDim2.fromOffset(128, 128),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Asset = sacrificeUnitStates.Asset,
                                                    Data = sacrificeUnitStates.Data,
                                                    AssetType = "Unit",
                                                    Outlined = scope:Not(isSacrificeUnitSelected),
                                                    DisplayType = "Inventory",

                                                    [OnEvent("Activated")] = function()
                                                        selectUnit(sacrificeUnit, "Sacrifice Unit")
                                                    end,

                                                    [Children] = scope:New "UIScale" {
                                                        Scale = scaleSpring
                                                    }
                                                })
                                            }
                                        },
                                        StatPotentials = scope:Block({
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                scope:ForPairs(potentialStats, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    stat: string
                                                )
                                                    local isEnabled = scope:KeyOf(selectedStats, stat)
                                                    return index,
                                                        scope:StatPotentialButton({
                                                            Size = UDim2.new(1, 0, 0, 48),
                                                            PotentialStates = sacrificeUnitStates.StatPotential[stat],
                                                            Enabled = isEnabled,
                                                            Gradient = Colors.Gradients.Green,
                                                            Abbreviated = true,
                                                            TextSize = 20,
                                                            LayoutOrder = index,

                                                            OnToggle = function()
                                                                toggleStat(stat)
                                                            end
                                                        })
                                                end)
                                            }
                                        })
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
                                            Text = `This unit's {Utils.weight(
                                                Utils.transparency("Trait", 0),
                                                "ExtraBold"
                                            )}, `
                                                .. `{Utils.weight(Utils.transparency("Stat Potentials", 0), "ExtraBold")}, `
                                                .. `and {Utils.weight(Utils.transparency("Level", 0), "ExtraBold")} will be `
                                                .. `completely {Utils.weight(
                                                    Utils.transparency("reset", 0),
                                                    "ExtraBold"
                                                )}!`,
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
                        KeepUnit = scope:Block({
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
                                            Text = "To Keep:",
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
                                            Size = UDim2.fromOffset(128, 128),
                                            BackgroundTransparency = 1,

                                            [Children] = {
                                                scope:Slot({
                                                    Size = UDim2.fromOffset(128, 128),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    Asset = keepUnitStates.Asset,
                                                    Data = keepUnitStates.Data,
                                                    AssetType = "Unit",
                                                    Outlined = scope:Not(isKeepUnitSelected),
                                                    DisplayType = "Inventory",
                                                    LayoutOrder = 10,

                                                    [OnEvent("Activated")] = function()
                                                        selectUnit(keepUnit, "Keep Unit")
                                                    end,

                                                    [Children] = scope:New "UIScale" {
                                                        Scale = scaleSpring
                                                    }
                                                })
                                            }
                                        },
                                        StatPotentials = scope:Block({
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Padding = UDim.new(0, 8),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                scope:ForPairs(potentialStats, function(
                                                    use,
                                                    scope: typeof(scope),
                                                    index: number,
                                                    stat: string
                                                )
                                                    local isEnabled = scope:Or(
                                                        scope:And(
                                                            isKeepUnitSelected,
                                                            scope:Not(isSacrificeUnitSelected)
                                                        ),
                                                        scope:KeyOf(selectedStats, stat)
                                                    )

                                                    return index,
                                                        scope:StatPotentialButton({
                                                            Size = UDim2.new(1, 0, 0, 48),
                                                            PotentialStates = resultUnitStates.StatPotential[stat],
                                                            Enabled = isEnabled,
                                                            Gradient = Colors.Gradients.Green,
                                                            Abbreviated = true,
                                                            Result = true,
                                                            TextSize = 20,
                                                            LayoutOrder = index,

                                                            OnToggle = function()
                                                                toggleStat(stat)
                                                            end
                                                        })
                                                end)
                                            }
                                        })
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
                                            Text = scope:Computed(function(use, scope: typeof(scope))
                                                local selectedArray = use(selectedArray)
                                                local concat = table.concat(selectedArray, ", ")
                                                if concat ~= "" then
                                                    concat ..= " "
                                                end
                                                return `This unit's {concat}{Utils.weight(
                                                    Utils.transparency("Stat Potentials", 0),
                                                    "ExtraBold"
                                                )} ` .. `will be {Utils.weight(
                                                    Utils.transparency("replaced", 0),
                                                    "ExtraBold"
                                                )}!`
                                            end),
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
                            Price = scope:Fallback(
                                scope:Output(
                                    Actions.GetStatTransferCost,
                                    sacrificeUnitStates.Data,
                                    keepUnitStates.Data,
                                    selectedStats
                                ),
                                0
                            ),
                            BuyText = "Transfer Stats",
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
