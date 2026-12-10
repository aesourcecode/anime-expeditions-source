local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Menu = require(Package.Components.Base.Menu),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelButton = require(Package.Components.Base.Button.Model),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    PointerOutline = require(Package.Components.Decals.PointerOutline),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    ProductButton = require(Package.Components.Menu.Store.ProductButton),
    StatFiltersPrompt = require(script.StatFilters),
    StatIndexPrompt = require(script.StatIndex),
    DescriptionLabel = require(script.DescriptionLabel),
    StatPotentialLabel = require(script.StatPotentialLabel),
    WorthinessBar = require(script.WorthinessBar)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedUnitId = scope:Value()
    local isUnitSelected = scope:IsValid(selectedUnitId)
    local rerollItem = Dependencies.Information.StatPotential.RerollItem
    local lockItem = Dependencies.Information.StatPotential.LockItem
    local worthinessPerRoll = Dependencies.Information.StatPotential.WorthinessPerRoll
    local maxWorthiness = Dependencies.Information.StatPotential.MaxWorthiness

    local statFilters = scope:Output(
        Utils.Table.Reconcile,
        scope:KeyOf(Dependencies.PlayerData, "Settings", "StatFiltering"),
        Dependencies.Information.Settings.Default.StatFiltering
    )

    local potentialStats = { "Damage", "SPA", "Range" }
    local isRolling = false

    local unitStates: UnitProcessor.State = scope:UnitProcessor({
        ID = selectedUnitId
    })
    local blockRerolls = scope:IsEqual(scope:KeyOf(unitStates.Info, "BlockRerolls"), true)
    local rerollItemStates = scope:ItemProcessor({
        Asset = rerollItem
    })
    local lockItemStates = scope:ItemProcessor({
        Asset = lockItem
    })

    local lockedStats = scope:Value({})
    local requiredLocks = scope:Length(lockedStats)
    local isUsingLocks = scope:IsGreaterThan(requiredLocks, 0)
    local isLockingAll = scope:IsEqual(requiredLocks, #potentialStats)
    local hasInsufficientLocks = scope:IsLessThan(lockItemStates.OwnedAmount, requiredLocks)
    local confirmationPrompt

    local filteredStats = scope:Computed(function(use, scope: typeof(scope))
        local lockedStats = use(lockedStats)
        local statFilters = use(statFilters) or {}
        local unitData = use(unitStates.Data) or {}
        local statPotential = unitData.StatPotential or {}
        local output = {}

        for _, stat in potentialStats do
            if lockedStats[stat] then
                continue
            end

            local potentialData = statPotential[stat]
            local grade = potentialData.Potential
            local gradeFilters = statFilters[stat] or {}
            local isFiltered = gradeFilters[grade]
            if isFiltered then
                output[stat] = true
            end
        end
        return output
    end)
    local filteredCount = scope:Length(filteredStats)

    -- Clear locked stats after changing units
    scope:Observer(selectedUnitId):onChange(function()
        lockedStats:set({})
    end)

    -- Styling
    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local lockGradient = Colors.Gradients.BrightBlue
    local gradient = Colors.Gradients.StatReroll

    local intro = scope:Intro(12)
    local rerollIntro = scope:Intro(12)
    local rerollSpring = scope:Spring(scope:Value(0), 6)
    local modelSpring = scope:Spring(scope:Value(0), 12, 0.5)
    local effectParent = scope:Value()

    -- Reroll Animation
    local statRerollAmount = scope:KeyOf(unitStates.Data, "StatRollAmount")
    local lastUnitId, lastAmount = nil, peek(statRerollAmount) or 0

    local function rerollEffects()
        rerollSpring:addVelocity(20)
        rerollIntro:setPosition(0)
        modelSpring:addVelocity(10)
        scope:DirectionalBurst({
            Size = UDim2.fromScale(1, 1),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            Gradient = gradient,
            Count = 4,
            Lifetime = 1.25,
            Direction = -Vector2.yAxis,
            Parent = effectParent,
            ZIndex = 1000
        })
    end

    scope:Observer(unitStates.Data):onChange(function()
        local newData = peek(unitStates.Data) or {}
        local unitId = peek(selectedUnitId)
        local newAmount = newData.StatRollAmount or 0

        if lastUnitId == unitId and newAmount > lastAmount then
            scope:PlaySound("RerollStat", 0.1)
            Utils.debounceCall(0.25, false, rerollEffects)
        end

        lastUnitId, lastAmount = unitId, newAmount
    end)

    -- Confirmation Prompt
    local lastConfirmationAmount

    local function confirmReroll()
        local thread = coroutine.running()
        local textScope = scope.deriveScope(scope, Fusion, State, Components)
        local promptScope = scope:ConfirmationPrompt({
            Title = "Stat Filter",
            Text = textScope:Computed(function(use, scope: typeof(scope))
                local filteredCount = use(filteredCount)
                local suffix = if filteredCount == 1 then "" else "s"
                return `Are you sure you would like to roll off of the following stat{suffix}?`
            end),
            SubText = textScope:Computed(function(use, scope: typeof(scope))
                local unitData = use(unitStates.Data) or {}
                local statPotential = unitData.StatPotential or {}
                local filteredStats = use(filteredStats)
                local filteredArray = {}

                for stat in filteredStats do
                    local potentialData = statPotential[stat] or {}
                    local grade = potentialData.Potential
                    table.insert(filteredArray, `{grade} {stat}`)
                end
                return Utils.weight(Utils.transparency(table.concat(filteredArray, ", "), 0), "ExtraBold")
            end),
            AcceptText = "Confirm",
            DelayTime = 0.5,
            StackOrder = 2,

            OnClose = function()
                textScope:doCleanup()
            end,
            OnAccept = function()
                local confirmationAmount = lastAmount
                lastConfirmationAmount = confirmationAmount
                coroutine.resume(thread, true)

                task.delay(0.5, function()
                    if lastConfirmationAmount == confirmationAmount then
                        lastConfirmationAmount = nil
                    end
                end)
            end,
            OnCancel = function()
                coroutine.resume(thread, false)
            end
        })

        -- If trait changed to a non filtered one, close prompt
        textScope:Observer(unitStates.Data):onChange(function()
            if peek(filteredCount) <= 0 then
                coroutine.resume(thread)
                promptScope:doCleanup()
                textScope:doCleanup()
            end
        end)

        return coroutine.yield()
    end

    -- Functions
    local function selectUnit()
        scope:UnitSelectionPrompt({
            Title = "Stat Reroll",
            Gradient = gradient,
            OnSelect = function(unitId: string)
                selectedUnitId:set(unitId)
            end
        })
    end
    local function openFilters()
        scope:StatFiltersPrompt({})
    end
    local function openIndex()
        scope:StatIndexPrompt({})
    end
    local function reroll()
        if isRolling then
            return
        end
        if peek(blockRerolls) then
            return
        end
        if lastConfirmationAmount == lastAmount then
            return
        end

        local isSkipping = false
        isRolling = true

        -- Check if any current stat grades are filtered
        if peek(filteredCount) > 0 then
            isSkipping = confirmReroll()

            if not isSkipping then
                isRolling = false
                return
            end
        end

        -- Recheck after the confirmation prompt yields.
        if peek(blockRerolls) then
            isRolling = false
            return
        end

        local lockedStats = peek(lockedStats)
        Actions.RerollStatPotential(peek(selectedUnitId), lockedStats, isSkipping)

        isRolling = false
    end

    return component:set(scope:Menu({
        Size = UDim2.fromOffset(880, 540),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Stat Reroll",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        HeaderHeight = 64,
        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:ForPairs(
                    { rerollItem, lockItem },
                    function(use, scope: typeof(scope), index: number, item: string)
                        return index,
                            scope:CurrencyDisplay({
                                Size = UDim2.new(1, 0, 0, 40),
                                AutomaticSize = Enum.AutomaticSize.None,
                                BackgroundColor3 = Colors.DarkerGray,
                                Currency = item,
                                LayoutOrder = index
                            })
                    end
                )
            }
        }),

        Overlay = {
            Products = scope:Computed(function(use, scope: typeof(scope))
                local intro = scope:Intro(12)
                local displayedProducts = {
                    "StatReroll3",
                    "StatLock3",
                    "StatReroll2",
                    "StatLock2",
                    "StatReroll1",
                    "StatLock1"
                }

                return scope:BlackVirtualScroller({
                    Size = UDim2.new(0, 400, 1, 0),
                    Position = UDim2.new(1, 16, 0.5, 0),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundTransparency = 0.25,
                    ItemCount = #displayedProducts,
                    ItemPadding = 16,
                    ItemHeight = 200,
                    PaddingTop = UDim.new(0, 16),
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 16),
                    PaddingRight = UDim.new(0, 16),

                    RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                        local scope = innerScope(scope, Fusion, State, Components)

                        return scope:ProductButton({
                            Size = UDim2.new(1, 0, 0, 200),
                            Asset = scope:KeyOf(displayedProducts, index),
                            ContentScale = 0.9
                        })
                    end
                })
            end)
        },

        OnClose = function()
            Actions.ToggleMenu("StatReroll")
        end,

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,

            [Children] = {
                Content = scope:StyledBlock({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,

                    Content = {
                        UnitSelected = scope:Computed(function(use, scope: typeof(scope))
                            if use(isUnitSelected) then
                                return scope:Block({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Bottom,

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingRight = UDim.new(0, 32),
                                            PaddingBottom = UDim.new(0, 16)
                                        },
                                        effectParent:set(scope:ModelButton({
                                            Size = UDim2.new(0, 400, 1, 0),
                                            UnitStates = unitStates,
                                            Model = unitStates.Model,
                                            CameraOffset = CFrame.new(0, 0.5, 0),
                                            ModelOffset = unitStates.ViewportOffset,
                                            CameraDistance = scope:Lerp(8, 7, modelSpring),
                                            CameraRotation = scope:Spring(
                                                scope:Computed(function(use, scope: typeof(scope))
                                                    local inputPosition = use(inputPosition) or Vector2.zero
                                                    return -0.5 + inputPosition.X * -0.25
                                                end),
                                                45
                                            ),
                                            -- ImageTransparency = scope:Lerp(0.25, 0,
                                            -- rerollSpring),
                                            TooltipAlignment = Enum.HorizontalAlignment.Left,

                                            [Keys.TooltipPosition] = Vector2.new(0, 0.5),
                                            [OnEvent("Activated")] = selectUnit,

                                            [Children] = {
                                                Overlay = scope:Block({
                                                    Size = UDim2.fromScale(1, 1),
                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                                    Padding = UDim.new(0, 4),
                                                    ZIndex = 10000,

                                                    [Children] = {
                                                        scope:New "UIPadding" {
                                                            PaddingTop = UDim.new(0, 16),
                                                            PaddingLeft = UDim.new(0, 32),
                                                            PaddingRight = UDim.new(0, 32)
                                                        },
                                                        scope:Block({
                                                            Size = UDim2.fromScale(1, 1),
                                                            AutomaticSize = Enum.AutomaticSize.None,
                                                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                                                            Padding = UDim.new(0, -4),
                                                            ZIndex = 10000,

                                                            [Children] = {
                                                                Rarity = scope:FlowLabel({
                                                                    Size = UDim2.fromScale(1.5, 0),
                                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                                    Text = scope:Output(
                                                                        string.format,
                                                                        "%s Unit",
                                                                        unitStates.Rarity
                                                                    ),
                                                                    TextSize = 22,
                                                                    TextGradient = scope:ScrollingGradient({
                                                                        ColorSequence = unitStates.Gradient
                                                                    }),
                                                                    GradientRotation = 0,
                                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                                    FontFace = Font.fromName(
                                                                        "Montserrat",
                                                                        Enum.FontWeight.ExtraBold
                                                                    )
                                                                }),
                                                                Name = scope:StyledTextLabel({
                                                                    Size = UDim2.fromScale(1, 0),
                                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                                    Text = unitStates.Name,
                                                                    TextSize = 32,
                                                                    TextXAlignment = Enum.TextXAlignment.Left,
                                                                    TextWrapped = true,
                                                                    LayoutOrder = 10
                                                                })
                                                            }
                                                        }),
                                                        scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = "Click to change unit",
                                                            TextSize = 20,
                                                            TextTransparency = 0.5,
                                                            TextXAlignment = Enum.TextXAlignment.Left,
                                                            TextWrapped = true,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.Bold
                                                            ),
                                                            LayoutOrder = 20
                                                        })
                                                    }
                                                }),
                                                Effects = scope:Computed(function(use, scope: typeof(scope))
                                                    if use(isUnitSelected) then
                                                        return {
                                                            scope:Shine({
                                                                Size = scope:Lerp(
                                                                    UDim2.fromScale(1.75, 1.75),
                                                                    UDim2.fromScale(2, 2),
                                                                    rerollSpring
                                                                ),
                                                                Position = UDim2.fromScale(0.5, 0.6),
                                                                AnchorPoint = Vector2.new(0.5, 0.5),
                                                                Gradient = gradient,
                                                                Transparency = scope:Lerp(0, 0, rerollSpring),
                                                                GradientRotation = 90,
                                                                StaticGradient = true,
                                                                TransparencyGradient = NumberSequence.new({
                                                                    NumberSequenceKeypoint.new(0, 0),
                                                                    NumberSequenceKeypoint.new(0.7, 1),
                                                                    NumberSequenceKeypoint.new(1, 1)
                                                                }),

                                                                [Children] = {
                                                                    scope:New "UIAspectRatioConstraint" {}
                                                                }
                                                            })
                                                        }
                                                    end
                                                end)
                                            }
                                        })),
                                        StatPotentials = scope:Block({
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Padding = UDim.new(0, 32),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Padding = UDim.new(0, 8),

                                                    [Children] = {
                                                        scope:ForPairs(potentialStats, function(
                                                            use,
                                                            scope: typeof(scope),
                                                            index: number,
                                                            stat: string
                                                        )
                                                            local isLocked =
                                                                scope:IsValid(scope:KeyOf(lockedStats, stat))

                                                            return index,
                                                                scope:Block({
                                                                    Size = UDim2.new(1, 0, 0, 52),
                                                                    AutomaticSize = Enum.AutomaticSize.None,
                                                                    FillDirection = Enum.FillDirection.Horizontal,
                                                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                                                    LayoutOrder = index,
                                                                    Padding = UDim.new(0, 12),

                                                                    [Children] = {
                                                                        scope:StatPotentialLabel({
                                                                            Size = UDim2.fromScale(1, 1),
                                                                            PotentialStates = unitStates.StatPotential[stat],
                                                                            Locked = isLocked,
                                                                            Gradient = lockGradient,

                                                                            Overlay = {
                                                                                Locked = scope:Computed(function(
                                                                                    use,
                                                                                    scope: typeof(scope)
                                                                                )
                                                                                    if use(isLocked) then
                                                                                        return scope:StyledBlock({
                                                                                            Size = UDim2.fromScale(
                                                                                                1,
                                                                                                1
                                                                                            ),
                                                                                            AutomaticSize = Enum.AutomaticSize.None,
                                                                                            FillDirection = Enum.FillDirection.Horizontal,
                                                                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                                                            VerticalAlignment = Enum.VerticalAlignment.Center,

                                                                                            Content = {
                                                                                                scope:Icon_26px({
                                                                                                    Icon = Images.Icons_26px.Locked,

                                                                                                    [Children] = scope:New "UIGradient" {
                                                                                                        Color = lockGradient,
                                                                                                        Rotation = 90
                                                                                                    }
                                                                                                }),
                                                                                                scope:StyledTextLabel({
                                                                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                                                                    Text = "Stat Locked",
                                                                                                    TextSize = 22,
                                                                                                    TextGradient = lockGradient,
                                                                                                    GradientRotation = 0,
                                                                                                    FontFace = Font.fromName(
                                                                                                        "Montserrat",
                                                                                                        Enum.FontWeight.ExtraBold
                                                                                                    ),
                                                                                                    LayoutOrder = 10,

                                                                                                    [Children] = scope:New "UIPadding" {
                                                                                                        PaddingLeft = UDim.new(
                                                                                                            0,
                                                                                                            4
                                                                                                        )
                                                                                                    }
                                                                                                }),
                                                                                                scope:StyledTextLabel({
                                                                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                                                                    Text = " (1x",
                                                                                                    TextSize = 22,
                                                                                                    TextTransparency = 0.25,
                                                                                                    FontFace = Font.fromName(
                                                                                                        "Montserrat",
                                                                                                        Enum.FontWeight.Bold
                                                                                                    ),
                                                                                                    LayoutOrder = 20
                                                                                                }),
                                                                                                scope:AssetIcon({
                                                                                                    Size = UDim2.fromOffset(
                                                                                                        28,
                                                                                                        28
                                                                                                    ),
                                                                                                    Asset = lockItem,
                                                                                                    LayoutOrder = 25
                                                                                                }),
                                                                                                scope:StyledTextLabel({
                                                                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                                                                    Text = " per roll)",
                                                                                                    TextSize = 22,
                                                                                                    TextTransparency = 0.25,
                                                                                                    FontFace = Font.fromName(
                                                                                                        "Montserrat",
                                                                                                        Enum.FontWeight.Bold
                                                                                                    ),
                                                                                                    LayoutOrder = 30
                                                                                                })
                                                                                            },
                                                                                            Styling = scope:New "Frame" {
                                                                                                Size = UDim2.fromScale(
                                                                                                    1,
                                                                                                    1
                                                                                                ),
                                                                                                BackgroundColor3 = Colors.Black,
                                                                                                BackgroundTransparency = 0.25,

                                                                                                [Children] = scope:New "UICorner" {
                                                                                                    CornerRadius = props.CornerRadius
                                                                                                }
                                                                                            }
                                                                                        })
                                                                                    end
                                                                                end)
                                                                            },

                                                                            [Children] = scope:New "UIFlexItem" {
                                                                                FlexMode = Enum.UIFlexMode.Fill
                                                                            }
                                                                        }),
                                                                        scope:PrimaryButton({
                                                                            Size = UDim2.fromScale(1, 1),
                                                                            Icon = scope:Switch(isLocked)({
                                                                                [false] = Images.Icons_26px.Unlocked,
                                                                                [true] = Images.Icons_26px.Locked
                                                                            }),
                                                                            Color = scope:Switch(isLocked)({
                                                                                [false] = Colors.Gray
                                                                            }),
                                                                            Gradient = scope:Switch(isLocked)({
                                                                                [true] = lockGradient
                                                                            }),
                                                                            CornerRadius = UDim.new(0, 6),
                                                                            LayoutOrder = 10,

                                                                            [OnEvent("Activated")] = function()
                                                                                local currentLocked = peek(lockedStats)

                                                                                if currentLocked[stat] then
                                                                                    currentLocked[stat] = nil
                                                                                else
                                                                                    currentLocked[stat] = true
                                                                                end
                                                                                lockedStats:set(currentLocked)
                                                                                scope:PlaySound("LockStat")
                                                                            end,

                                                                            [Children] = scope:New "UIAspectRatioConstraint" {}
                                                                        })
                                                                    }
                                                                })
                                                        end)
                                                    }
                                                }),
                                                scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                                    Padding = UDim.new(0, 8),
                                                    LayoutOrder = 10,

                                                    [Children] = {
                                                        scope:WorthinessBar({
                                                            Size = UDim2.new(1, 0, 0, 16),
                                                            UnitStates = unitStates,
                                                            Gradient = gradient
                                                        }),
                                                        scope:StyledTextLabel({
                                                            Size = UDim2.fromScale(1, 0),
                                                            AutomaticSize = Enum.AutomaticSize.Y,
                                                            Text = "Fill this unit's worthiness to boost their next Stat Potential roll!",
                                                            -- Text = "100% Worthiness per
                                                            -- roll" .. "\nMax 400% (4
                                                            -- rolls)" .. "\nHigher
                                                            -- Worthiness improves stat
                                                            -- rolls",
                                                            TextSize = 20,
                                                            TextTransparency = 0.5,
                                                            TextXAlignment = Enum.TextXAlignment.Center,
                                                            TextWrapped = true,
                                                            FontFace = Font.fromName(
                                                                "Montserrat",
                                                                Enum.FontWeight.Bold
                                                            ),
                                                            LayoutOrder = 20
                                                        })
                                                    }
                                                })
                                            }
                                        })
                                    }
                                })
                            end
                        end),
                        UnitUnselected = scope:Computed(function(use, scope: typeof(scope))
                            if not use(isUnitSelected) then
                                return scope:Block({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 12),

                                    [Children] = {
                                        scope:DescriptionLabel({
                                            Size = UDim2.new(),
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Description = "Select a unit to begin rerolling",
                                            Gradient = gradient
                                        }),
                                        scope:Slot({
                                            Size = UDim2.fromOffset(180, 180),
                                            AssetType = "Unit",
                                            Asset = unitStates.Asset,
                                            Data = unitStates.Data,
                                            [OnEvent("Activated")] = selectUnit,

                                            InnerChildren = {
                                                scope:New "Frame" {
                                                    Size = UDim2.fromScale(1, 1),
                                                    Position = UDim2.fromScale(0.5, 0.5),
                                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                                    BackgroundColor3 = Colors.White,
                                                    BackgroundTransparency = 0.75,
                                                    LayoutOrder = 10,

                                                    [Children] = {
                                                        scope:New "UICorner" {
                                                            CornerRadius = Constants.CornerRadius.Slot
                                                        },
                                                        scope:GradientShine({
                                                            Color = gradient,
                                                            Speed = 0.5,
                                                            Interval = 1,
                                                            Rotation = -90
                                                        }),
                                                        scope:Stroke({
                                                            Thickness = 3,
                                                            Color = Colors.White,
                                                            Transparency = 0.5,
                                                            CornerRadius = Constants.CornerRadius.Slot,

                                                            [Children] = scope:New "UIGradient" {
                                                                Color = scope:ScrollingGradient({
                                                                    ColorSequence = gradient
                                                                }),
                                                                Rotation = 45
                                                            }
                                                        }),
                                                        scope:Stroke({
                                                            Thickness = 3,
                                                            Color = Colors.White,
                                                            Transparency = 0,
                                                            CornerRadius = Constants.CornerRadius.Slot,

                                                            [Children] = scope:GradientShine({
                                                                Color = gradient,
                                                                Speed = 0.5,
                                                                Interval = 1,
                                                                Rotation = -90
                                                            })
                                                        })
                                                    }
                                                }
                                            }
                                        })
                                    }
                                })
                            end
                        end)
                    },
                    Styling = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.9,
                        ClipsDescendants = true,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new({
                                    NumberSequenceKeypoint.new(0, 0),
                                    NumberSequenceKeypoint.new(0.2, 1),
                                    NumberSequenceKeypoint.new(0.8, 1),
                                    NumberSequenceKeypoint.new(1, 0)
                                }),
                                Rotation = 90
                            },
                            scope:Flow({
                                Size = scope:Lerp(UDim2.fromScale(2, 1), UDim2.fromScale(2, 1), rerollIntro),
                                Position = UDim2.fromScale(0.5, 1),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Velocity = 0.04,
                                Length = 0.8,
                                Transparency = scope:Lerp(0.75, 0.7, rerollSpring),
                                Gradient = gradient
                            }),
                            scope:Flow({
                                Size = scope:Lerp(UDim2.fromScale(2, 2), UDim2.fromScale(2, 2), rerollIntro),
                                Position = UDim2.fromScale(0.5, 1),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Velocity = 0.12,
                                Length = 1.6,
                                Transparency = scope:Lerp(0.85, 0.8, rerollSpring),
                                Gradient = gradient
                            }),
                            scope:DirectionalSpecks({
                                Gradient = gradient,
                                Count = 20,
                                Direction = -Vector2.yAxis
                            }),
                            PointerOutline = scope:New "Frame" {
                                Size = UDim2.fromScale(1.1, 1.1),
                                Position = scope:Lerp(
                                    UDim2.fromScale(0.5, 0.5),
                                    scope:Computed(function(use, scope: typeof(scope))
                                        local inputPosition = use(inputPosition) or Vector2.zero
                                        return UDim2.fromScale(0.5 + inputPosition.X * 0.1, 0.5 + inputPosition.Y * 0.1)
                                    end),
                                    intro
                                ),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                ClipsDescendants = true,

                                [Children] = {
                                    scope:PointerOutline({
                                        Position = UDim2.fromScale(0.9, 0.25),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = 0.95,
                                        MirrorXAxis = true,

                                        [Children] = {
                                            scope:New "UIGradient" {
                                                Color = scope:ScrollingGradient({
                                                    ColorSequence = gradient
                                                }),
                                                Rotation = 45
                                            }
                                        }
                                    }),
                                    scope:PointerOutline({
                                        Position = UDim2.fromScale(0.1, 0.25),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        ImageTransparency = 0.95,

                                        [Children] = scope:New "UIGradient" {
                                            Color = scope:ScrollingGradient({
                                                ColorSequence = gradient
                                            }),
                                            Rotation = 45
                                        }
                                    })
                                }
                            },
                            DivinityOutline = scope:New "Frame" {
                                Size = UDim2.fromScale(1.05, 1.05),
                                Position = scope:Lerp(
                                    UDim2.fromScale(0.5, 0.5),
                                    scope:Computed(function(use, scope: typeof(scope))
                                        local inputPosition = use(inputPosition) or Vector2.zero
                                        return UDim2.fromScale(
                                            0.5 + inputPosition.X * 0.05,
                                            0.5 + inputPosition.Y * 0.05
                                        )
                                    end),
                                    intro
                                ),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = 1,
                                ClipsDescendants = true,

                                [Children] = scope:DivinityOutline({
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    ImageTransparency = 0.95,

                                    [Children] = scope:New "UIGradient" {
                                        Color = scope:ScrollingGradient({
                                            ColorSequence = gradient
                                        }),
                                        Rotation = 45
                                    }
                                })
                            }
                        }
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
                    Position = UDim2.fromScale(0, 1),
                    AnchorPoint = Vector2.yAxis,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 12),

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 36),
                            PaddingRight = UDim.new(0, 36)
                        },
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 56),
                            Text = "Index",
                            TextSize = 24,
                            Color = Colors.Gray,

                            [OnEvent("Activated")] = openIndex
                        }),
                        scope:BuyButton({
                            Size = UDim2.fromOffset(320, 72),
                            Currency = rerollItem,
                            Price = 1,
                            BuyText = scope:Computed(function(use)
                                return if use(blockRerolls) then "Blocked" else "Reroll"
                            end),
                            TextSize = 26,
                            RepeatActivationInterval = Dependencies.Information.StatPotential.RerollDebounce,
                            RepeatActivationKey = selectedUnitId,
                            Disabled = scope:Or(
                                scope:Not(isUnitSelected),
                                hasInsufficientLocks,
                                isLockingAll,
                                blockRerolls
                            ),
                            Gradient = scope:Switch(isUsingLocks)({
                                [false] = gradient,
                                [true] = lockGradient
                            }),
                            LayoutOrder = 10,

                            [Keys.Tooltip] = scope:Computed(function(use)
                                return if use(blockRerolls)
                                    then "This unit cannot reroll traits or stats."
                                    else "Hold to Auto Reroll"
                            end),
                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                            [OnEvent("Activated")] = reroll,

                            [Children] = {
                                LockLabel = scope:Computed(function(use, scope: typeof(scope))
                                    if use(isUsingLocks) then
                                        local intro = scope:Intro(12)
                                        local message = scope:Switch(isLockingAll)({
                                            [true] = `You cannot lock all {#potentialStats} stats!`,
                                            [false] = scope:Switch(hasInsufficientLocks)({
                                                [true] = scope:Output(
                                                    string.format,
                                                    "You don't have enough %ss!",
                                                    lockItemStates.Name,
                                                    requiredLocks
                                                ),
                                                [false] = scope:Output(
                                                    string.format,
                                                    `Using {Utils.weight("%ix %s", "ExtraBold")} per reroll!`,
                                                    requiredLocks,
                                                    lockItemStates.Name
                                                )
                                            })
                                        })
                                        scope:Observer(message):onChange(function()
                                            intro:setPosition(0)
                                        end)

                                        return scope:StyledBlock({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Position = scope:Lerp(
                                                UDim2.new(0.5, 0, 0, 16),
                                                UDim2.new(0.5, 0, 0, -16),
                                                intro
                                            ),
                                            AnchorPoint = Vector2.new(0.5, 1),
                                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,

                                            Content = {
                                                scope:New "UIPadding" {
                                                    PaddingLeft = UDim.new(0, 12),
                                                    PaddingRight = UDim.new(0, 12),
                                                    PaddingTop = UDim.new(0, 8),
                                                    PaddingBottom = UDim.new(0, 8)
                                                },
                                                scope:StyledTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = message,
                                                    TextTransparency = scope:Lerp(1, 0.25, intro),
                                                    StrokeTransparency = scope:Lerp(1, 0, intro),
                                                    TextSize = 20,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                                                })
                                            },
                                            Styling = {
                                                scope:New "Frame" {
                                                    Size = UDim2.fromScale(1, 1),
                                                    BackgroundTransparency = scope:Lerp(1, 0.5, intro),
                                                    BackgroundColor3 = Colors.Black,

                                                    [Children] = {
                                                        scope:New "UICorner" {
                                                            CornerRadius = UDim.new(0, 6)
                                                        }
                                                    }
                                                },
                                                scope:Stroke({
                                                    Thickness = 2,
                                                    Inset = 2,
                                                    Color = Colors.Black,
                                                    Transparency = scope:Lerp(1, 0.5, intro),
                                                    CornerRadius = UDim.new(0, 6)
                                                })
                                            }
                                        })
                                    end
                                end)
                            }
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 56),
                            Text = "Filters",
                            TextSize = 24,
                            Color = Colors.Gray,
                            LayoutOrder = 20,

                            [OnEvent("Activated")] = openFilters
                        })
                    },
                    Styling = {
                        scope:RoundFrame({
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            CornerRadius = Constants.CornerRadius.Menu,
                            CornerPosition = Vector2.new(0.5, 1)
                        })
                    }
                })
            }
        })
    }))
end
