local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Types = require(Package.Types)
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
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StarIcon = require(Package.Components.Decals.StarIcon),
    AscensionIconLabel = require(Package.Components.Labels.StyledIconLabel.Ascension),
    QuickCraftButton = require(Package.Components.Menu.Evolve.QuickCraftButton),
    Checkered = require(Package.Components.Patterns.Checkered),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    RequirementsProcessor = require(Package.Components.Processors.Requirements),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    AscensionTooltip = require(Package.Components.Tooltips.Base.Ascension)
}

type Properties = {
    UnitID: Fusion.UsedAs<Types.UnitID>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local ascendUnit = scope:Value(peek(props.UnitID))
    local sacrificeUnits = scope:Value({})
    local hasAscendUnit = scope:IsValid(ascendUnit)
    local hasSacrificeUnit = scope:IsFilled(sacrificeUnits)

    local sortedSacrificeUnits = scope:OrderedKeys(sacrificeUnits)
    local sacrificeCount = scope:Length(sacrificeUnits)

    local ascendUnitStates = scope:UnitProcessor({ ID = ascendUnit })
    local sacrificeUnitStates = scope:UnitProcessor({ ID = scope:KeyOf(sortedSacrificeUnits, 1) })
    local sortedSacrificeData = scope:ForValues(
        sortedSacrificeUnits,
        function(use, scope: typeof(scope), unitId: string)
            return scope:KeyOf(Dependencies.UnitData, unitId)
        end
    )
    local evolutionTree = scope:Computed(function(use)
        local unitName = use(ascendUnitStates.Asset)
        if unitName then
            return Actions.GetEvolutionTree(unitName)
        end
    end)

    local maxAscension = Dependencies.Information.Ascensions.MaxLevel

    local ascensionRecipe = scope:Computed(function(use, scope: typeof(scope))
        local unitName = use(ascendUnitStates.Asset)
        if not unitName then
            return
        end

        local currentAscension = use(ascendUnitStates.Ascension) or 0
        local sacrificeCount = math.max(use(sacrificeCount), 1)
        return Dependencies.Information.Ascensions:GetAscensionRecipe(unitName, currentAscension, sacrificeCount)
    end)
    local resultData = scope:Computed(function(use, scope: typeof(scope))
        local unitData = use(ascendUnitStates.Data)
        if not unitData then
            return
        end

        local sacrificeCount = math.max(use(sacrificeCount), 1)
        local output = Utils.deepCopy(unitData)
        local currentAscension = output.Ascension or 0
        output.Ascension = math.clamp(currentAscension + sacrificeCount, 0, maxAscension)
        return output
    end)
    local resultStates = scope:UnitProcessor({ Data = resultData })
    local requirementStates = scope:RequirementsProcessor({
        Requirements = scope:KeyOf(ascensionRecipe, "Requirements")
    })
    local ascensionsLeft = scope:Computed(function(use, scope: typeof(scope))
        local currentAscension = use(ascendUnitStates.Ascension) or 0
        return maxAscension - currentAscension
    end)

    scope:Observer(ascendUnitStates.Ascension):onBind(function()
        local ascension = peek(ascendUnitStates.Ascension) or 0
        if ascension >= maxAscension then
            task.defer(function()
                ascendUnit:set(nil)
                sacrificeUnits:set({})
            end)
        end
    end)
    scope:Observer(ascendUnit):onChange(function()
        sacrificeUnits:set({})
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = Colors.Gradients.UnitAscension

    -- Functions
    local function onSelectAscendUnit()
        scope:UnitSelectionPrompt({
            Title = "Ascension Unit",
            Gradient = gradient,
            Filters = {
                Rarity = { Mythic = true },
                Blacklist = { Ascension = maxAscension }
            },
            OnSelect = function(unitId: Types.UnitID)
                ascendUnit:set(unitId)
            end
        })
    end
    local function onSelectSacrificeUnit()
        local unitName = peek(ascendUnitStates.Asset)
        if not unitName then
            return
        end

        local ascensionsLeft = peek(ascensionsLeft)
        local evolutionTree = Dependencies.Information.Ascensions:GetSacrificeUnits(unitName)
        local assets = {}
        for _, asset in evolutionTree do
            assets[asset] = true
        end

        local blacklistedId = peek(ascendUnit)
        local blacklistedIds = if blacklistedId then { [blacklistedId] = true } else nil

        scope:UnitSelectionPrompt({
            Title = "Sacrifice Unit",
            Gradient = gradient,
            Filters = {
                Asset = assets,
                Extra = {
                    Locked = false,
                    InTrainingGrounds = false
                },
                Blacklist = {
                    Equipped = true,
                    ID = blacklistedIds
                }
            },
            SelectedIDs = sacrificeUnits,
            SelectionCount = ascensionsLeft,
            ClearSelectionsOnClose = false,

            OnSelect = function(selection)
                if ascensionsLeft > 1 then
                    sacrificeUnits:set(selection)
                else
                    sacrificeUnits:set({ [selection] = true })
                end
            end
        })
    end
    local function onConfirm()
        local thread = coroutine.running()

        scope:ConfirmationPrompt({
            Title = "Ascension Confirmation",
            Text = `Are you sure you would like to sacrifice the following unit(s)?`,
            SubText = Utils.transparency(Utils.color("They will be PERMANENTLY deleted!", Colors.Red), 0),
            AcceptText = "Confirm",
            Icon = Images.Icons_26px.Star,
            Assets = sortedSacrificeData,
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

    local function onAscend()
        if not onConfirm() then
            return
        end

        local success = Actions.AscendUnit(peek(ascendUnit), peek(sacrificeUnits))
        if success then
            sacrificeUnits:set({})
        end
    end

    return scope:Menu({
        Size = Constants.Size.Menu - UDim2.fromOffset(120, 0),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Unit Ascension",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = function()
            Actions.ToggleMenu("UnitAscension")
        end,

        HeaderChildren = {},

        [Children] = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, 24),

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12)
                },
                Header = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Ascend Mythic-rarity units to enhance their power!",
                            TextSize = 24,
                            TextTransparency = 0.25,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Ascend by sacrificing duplicates of the same unit or previous evolutions!",
                            TextSize = 24,
                            TextTransparency = 0.5,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                        })
                    }
                }),
                Content = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 48),
                    LayoutOrder = 10,
                    ZIndex = -10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 64),
                            PaddingRight = UDim.new(0, 64)
                        },
                        AscendUnit = scope:Block({
                            Size = UDim2.new(0, 160, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 12),

                            [Children] = {
                                scope:Slot({
                                    Size = UDim2.fromScale(1, 1),
                                    Asset = ascendUnitStates.Asset,
                                    AssetType = "Unit",
                                    UnitStates = ascendUnitStates,
                                    DisplayType = "Inventory",
                                    Outlined = scope:Not(hasAscendUnit),

                                    [OnEvent("Activated")] = onSelectAscendUnit,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:New "UIScale" {
                                            Scale = 140 / 120
                                        }
                                    }
                                }),
                                Ascensions = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = 1.25
                                        },
                                        scope:AscensionIconLabel({
                                            Ascension = ascendUnitStates.Ascension
                                        })
                                    }
                                })
                            }
                        }),
                        Plus = scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(72, 72),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://103622997847868",
                            ImageColor3 = Colors.Gray,
                            LayoutOrder = 10
                        },
                        SacrificeUnit = scope:Block({
                            Size = UDim2.new(0, 160, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 15,

                            [Children] = {
                                scope:Slot({
                                    Size = UDim2.fromScale(1, 1),
                                    Asset = scope:Fallback(sacrificeUnitStates.Asset, scope:KeyOf(evolutionTree, 1)),
                                    ID = sacrificeUnitStates.ID,
                                    Header = scope:Output(string.format, "%i / %i", sacrificeCount, ascensionsLeft),
                                    DisplayType = scope:Switch(hasSacrificeUnit)({
                                        [false] = "Textless",
                                        [true] = "Inventory"
                                    }),
                                    AssetType = "Unit",
                                    Disabled = scope:Not(hasAscendUnit),
                                    Outlined = scope:Not(hasSacrificeUnit),

                                    [OnEvent("Activated")] = onSelectSacrificeUnit,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:New "UIScale" {
                                            Scale = 140 / 120
                                        }
                                    }
                                }),
                                Warning = scope:DarkGrayBlock({
                                    Size = UDim2.fromOffset(0, 40),
                                    AutomaticSize = Enum.AutomaticSize.X,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 24),

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = "Duplicate Units",
                                            TextSize = 22,
                                            TextTransparency = 0.25,
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    }
                                })
                            }
                        }),
                        Arrow = scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(72, 72),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://85387188452863",
                            ImageColor3 = Colors.Gray,
                            LayoutOrder = 20
                        },
                        ResultUnit = scope:Block({
                            Size = UDim2.new(0, 160, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 30,

                            [Children] = {
                                scope:Slot({
                                    Size = UDim2.fromScale(1, 1),
                                    Asset = ascendUnitStates.Asset,
                                    Data = resultData,
                                    AssetType = "Unit",
                                    UnitStates = resultStates,
                                    DisplayType = "Inventory",
                                    Disabled = scope:Not(hasAscendUnit),
                                    Shining = hasAscendUnit,

                                    [Children] = {
                                        scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        },
                                        scope:New "UIScale" {
                                            Scale = 140 / 120
                                        }
                                    }
                                }),
                                Ascensions = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    LayoutOrder = 10,

                                    [Children] = {
                                        scope:New "UIScale" {
                                            Scale = 1.25
                                        },
                                        scope:AscensionIconLabel({
                                            Ascension = resultStates.Ascension
                                        })
                                    }
                                })
                            }
                        })
                    },
                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                }),
                Requirements = scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 6),
                    LayoutOrder = 20,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 64),
                            PaddingRight = UDim.new(0, 64)
                        },
                        Header = scope:DarkGrayBlock({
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
                                    Text = "Ascension Requirements",
                                    TextSize = 22,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                })
                            }
                        }),
                        scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 6),
                            LayoutOrder = 10,
                            ZIndex = 10,

                            [Children] = {
                                scope:DarkGrayVirtualScroller({
                                    BackgroundTransparency = 1,
                                    ScrollingDirection = Enum.ScrollingDirection.X,
                                    SlotSize = 120,
                                    ItemHeight = 110,
                                    RequirementStates = requirementStates,
                                    ScrollingFrameConstructor = Components.RequirementScroller,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                scope:QuickCraftButton({
                                    Size = UDim2.fromOffset(80, 0),
                                    Text = "",
                                    RequirementStates = requirementStates,
                                    LayoutOrder = 10,

                                    [Children] = scope:New "UIFlexItem" {
                                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                    }
                                })
                            }
                        })
                    }
                }),
                Footer = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 100,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(320, 72),
                            Text = scope:Computed(function(use, scope: typeof(scope))
                                if not use(hasAscendUnit) then
                                    return "Select Unit"
                                end
                                if not use(requirementStates.HasSufficient) then
                                    return "Insufficient Items"
                                end
                                if not use(hasSacrificeUnit) then
                                    return "Select Duplicate Unit"
                                end
                                return "Ascend Unit"
                            end),
                            TextSize = 26,
                            Gradient = gradient,
                            Disabled = scope:Not(
                                scope:And(hasAscendUnit, hasSacrificeUnit, requirementStates.HasSufficient)
                            ),
                            LayoutOrder = 100,

                            [OnEvent("Activated")] = onAscend
                        })
                    },

                    Styling = scope:RoundFrame({
                        BackgroundColor3 = Colors.DarkerGray,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(0.5, 1),

                        DirectChildren = {
                            scope:Checkered({
                                ImageColor3 = Colors.DarkerGray
                            })
                        },

                        [Children] = scope:New "UIGradient" {
                            Transparency = NumberSequence.new(0, 1),
                            Rotation = 90
                        }
                    })
                })
            }
        })
    })
end
