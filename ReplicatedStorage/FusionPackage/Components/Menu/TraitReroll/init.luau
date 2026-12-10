local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Slot = require(Package.Components.Base.Slot),
    Button = require(Package.Components.Base.Button),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    Menu = require(Package.Components.Base.Menu),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    ModelButton = require(Package.Components.Base.Button.Model),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    PointerOutline = require(Package.Components.Decals.PointerOutline),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    CurrencyDisplay = require(Package.Components.Shop.CurrencyDisplay),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Flow = require(Package.Components.Effects.Flow),
    Shine = require(Package.Components.Effects.Shine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    DirectionalBurst = require(Package.Components.Effects.DirectionalBurst),
    TraitProcessor = require(Package.Components.Processors.Trait),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    TraitAnimation = require(Package.Components.Menu.TraitReroll.TraitAnimation),
    ProductButton = require(Package.Components.Menu.Store.ProductButton),
    TraitFiltersPrompt = require(script.TraitFilters),
    DescriptionLabel = require(script.DescriptionLabel),
    TraitRerollLabel = require(script.TraitLabel),
    IndexLabel = require(script.IndexLabel),
    TraitArray = require(script.TraitArray),
    TraitHistory = require(script.TraitHistory)
}

type Properties = {
    UnitID: Fusion.UsedAs<Types.UnitID>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedUnitId = scope:Value(peek(props.UnitID))
    local rerollRevision = scope:Value(0)
    local rerollTarget = scope:Computed(function(use)
        return {
            UnitID = use(selectedUnitId),
            Revision = use(rerollRevision)
        }
    end)
    local isIndexVisible = scope:Value(false)
    local isUnitSelected = scope:IsValid(selectedUnitId)
    local traitArray = scope:TraitArray()
    local currency = Dependencies.Information.Traits.RerollItem
    local isRolling = false

    -- Processors
    local unitStates = scope:UnitProcessor({
        ID = selectedUnitId
    })
    local blockRerolls = scope:IsEqual(scope:KeyOf(unitStates.Info, "BlockRerolls"), true)
    local traitStates = scope:TraitProcessor({
        Trait = unitStates.Trait
    })
    local subTraitStates = scope:TraitProcessor({
        Trait = scope:TKeyOf(unitStates.Data, { "SubTrait" })
    })
    local currencyStates = scope:ItemProcessor({
        Asset = currency
    })

    local traitHideTime = scope:GetState("TraitIconHidden")
    local isTraitHidden = scope:IsValid(traitHideTime)
    local _hasTraitHistory = scope:IsFilled(scope:KeyOf(unitStates.Data, "TraitHistory"))

    -- Styling
    local deviceScale = scope:DeviceScale(nil, 1.1)
    local component = scope:Value()
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = Colors.Gradients.BrightPurple

    local intro = scope:Intro(12)
    local rerollIntro = scope:Intro(12)
    local rerollSpring = scope:Spring(scope:Value(0), 6)
    local modelSpring = scope:Spring(scope:Value(0), 12, 0.5)
    local scaleSpring = scope:Spring(scope:Value(0), 15, 0.5)
    local effectParent = scope:Value()

    local iconAbsoluteSize = scope:Value()
    local iconAbsolutePosition = scope:Value()

    local subTraitIntro = scope:Intro(12)
    local traitLabelButton = scope:Value()
    local traitSwapButton = scope:Value()
    local traitLabelStates = scope:ButtonStates(traitLabelButton, 25, 1)
    local traitSwapStates = scope:ButtonStates(traitSwapButton, 25, 1)
    local subTraitHover = scope:Output(math.max, traitLabelStates.HoverSpring, traitSwapStates.HoverSpring)
    local subTraitPosition = scope:Lerp(UDim2.fromOffset(12, -12), UDim2.fromOffset(12, -12), subTraitHover)
    local subTraitAnchorPoint = scope:Lerp(Vector2.zero, Vector2.yAxis, subTraitHover)

    -- Music
    local currentMusic: Sound?
    local menuMusic = Dependencies.Information.MusicInfo.Pools.TraitReroll
    local musicName = scope:Computed(function(use, scope: typeof(scope))
        local trait = use(unitStates.Trait)
        local traitMusic = `TraitReroll_{trait}`

        if table.find(menuMusic, traitMusic) then
            return traitMusic
        end
        return "TraitReroll_Default"
    end)
    scope:Observer(musicName):onBind(function()
        currentMusic = Actions.SetMusic("Music", peek(musicName))
    end)
    table.insert(scope, Actions.ResetMusic)

    -- Reroll Animation
    local traitRerollAmount = scope:KeyOf(unitStates.Data, "TraitRollAmount")
    local lastUnitId, lastAmount = nil, peek(traitRerollAmount) or 0
    local animationScope

    local function rerollEffects()
        rerollSpring:addVelocity(20)
        modelSpring:addVelocity(10)
        scaleSpring:addVelocity(10)
        rerollIntro:setPosition(0)
        scope:DirectionalBurst({
            Size = UDim2.fromScale(0.5, 1),
            Position = UDim2.fromScale(0.5, 0),
            AnchorPoint = Vector2.new(0.5, 0),
            Gradient = traitStates.Gradient,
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
        local newAmount = newData.TraitRollAmount or 0

        if lastUnitId == unitId and newAmount > lastAmount then
            scope:PlaySound("RerollTrait", 0.1)
            Utils.debounceCall(0.25, false, rerollEffects)

            if peek(traitStates.Rarity) == "Mythic" then
                local newScope = scope:TraitAnimation({
                    Trait = traitStates.Trait,
                    AbsoluteSize = iconAbsoluteSize,
                    AbsolutePosition = iconAbsolutePosition
                })
                animationScope = newScope

                table.insert(newScope, function()
                    if animationScope == newScope then
                        animationScope = nil
                    end
                end)
            elseif animationScope then
                animationScope:doCleanup()
            end
        end

        lastUnitId, lastAmount = unitId, newAmount
    end)

    -- Confirmation Prompt
    local lastConfirmationAmount

    local function confirmReroll()
        local thread = coroutine.running()
        local textScope = scope.deriveScope(scope, Fusion, State, Components)
        local promptScope = scope:ConfirmationPrompt({
            Title = "Trait Filter",
            Text = textScope:Computed(function(use, scope: typeof(scope))
                local unitName = use(traitStates.Name)
                local formattedName = Utils.weight(Utils.transparency(unitName, 0), "ExtraBold")
                return `Are you sure you would like to roll off of {formattedName}?`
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

        return coroutine.yield()
    end

    -- Functions
    local function selectUnit()
        scope:UnitSelectionPrompt({
            Title = "Trait Reroll",
            Gradient = gradient,
            OnSelect = function(unitId: string)
                selectedUnitId:set(unitId)
            end
        })
    end

    local function openFilters()
        scope:TraitFiltersPrompt({})
    end

    local function promptTraitHistory()
        scope:TraitHistory({
            UnitStates = unitStates,
            Gradient = gradient
        })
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
        if peek(isTraitHidden) then
            return
        end

        local isSkipping = false
        isRolling = true

        if peek(traitStates.Filtered) then
            isSkipping = confirmReroll()

            if not isSkipping then
                isRolling = false
                return
            end
        elseif animationScope then
            animationScope:doCleanup()
        end

        -- Recheck after the confirmation prompt yields.
        if peek(blockRerolls) then
            isRolling = false
            return
        end

        Actions.RerollTrait(peek(selectedUnitId), isSkipping)
        isRolling = false
    end

    local function swapSubTrait()
        -- Swapping changes the trait being rolled, so end the current auto-roll session.
        rerollRevision:set(peek(rerollRevision) + 1)
        if animationScope then
            animationScope:doCleanup()
            animationScope = nil
        end

        local success = Actions.RequestNode(scope :: Fusion.Scope, "UNIT_SWAP_TRAIT", peek(unitStates.ID))
        if success then
            subTraitIntro:setPosition(0)
            rerollEffects()
        end
    end

    return component:set(scope:Menu({
        Size = UDim2.fromOffset(880, 540),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Trait Reroll",
        Gradient = gradient,
        DeviceScale = deviceScale,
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
                scope:New "UIPadding" {
                    PaddingLeft = UDim.new(0.5, 0)
                },
                scope:ForPairs({ currency }, function(use, scope: typeof(scope), index: number, item: string)
                    return index,
                        scope:CurrencyDisplay({
                            Size = UDim2.new(0.5, 0, 0, 40),
                            AutomaticSize = Enum.AutomaticSize.None,
                            BackgroundColor3 = Colors.DarkerGray,
                            Currency = item,
                            LayoutOrder = index
                        })
                end)
            }
        }),

        OnClose = function()
            Actions.ToggleMenu("TraitReroll", false)
        end,

        Overlay = {
            Index = scope:Computed(function(use, scope: typeof(scope))
                if not use(isIndexVisible) then
                    return
                end

                local intro = scope:Intro(12)

                return scope:New "ScrollingFrame" {
                    Size = UDim2.new(0, 400, 1, 0),
                    CanvasSize = UDim2.new(0, 400, 0, 0),
                    AutomaticCanvasSize = Enum.AutomaticSize.Y,
                    AnchorPoint = Vector2.xAxis,
                    BackgroundTransparency = 1,
                    ScrollingDirection = Enum.ScrollingDirection.Y,
                    ScrollBarThickness = 0,
                    ScrollBarImageTransparency = 1,
                    HorizontalScrollBarInset = Enum.ScrollBarInset.None,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingTop = scope:Lerp(UDim.new(0, 128), UDim.new(0, 64), intro),
                            PaddingRight = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 4),
                            PaddingBottom = UDim.new(0, 4)
                        },
                        scope:New "UIListLayout" {
                            Padding = scope:Lerp(UDim.new(0, 24), UDim.new(0, 4), intro),
                            SortOrder = Enum.SortOrder.LayoutOrder
                        },
                        scope:ForPairs(traitArray, function(use, scope: typeof(scope), index: number, trait: string)
                            local traitStates = scope:TraitProcessor({
                                Trait = trait
                            })

                            return trait,
                                scope:IndexLabel({
                                    UnitStates = unitStates,
                                    TraitStates = traitStates,
                                    LayoutOrder = index
                                })
                        end)
                    }
                }
            end),
            Products = scope:Computed(function(use, scope: typeof(scope))
                local intro = scope:Intro(12)
                local displayedProducts = {
                    "TraitRerollPack6",
                    "TraitRerollPack5",
                    "TraitRerollPack4",
                    "TraitRerollPack3",
                    "TraitRerollPack2",
                    "TraitRerollPack1"
                }

                return scope:BlackVirtualScroller({
                    Size = UDim2.new(0, 400, 1, 0),
                    Position = UDim2.new(1, 16, 0.5, 0),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundTransparency = 0.25,
                    ItemCount = #displayedProducts,
                    ItemPadding = 16,
                    ItemHeight = 200,
                    UIScale = deviceScale,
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
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    Padding = UDim.new(0, 16),

                                    [Children] = {
                                        scope:New "UIPadding" {
                                            PaddingRight = UDim.new(0, 24),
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
                                        Trait = scope:Block({
                                            Size = UDim2.fromOffset(440, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            FillDirection = Enum.FillDirection.Horizontal,
                                            VerticalAlignment = Enum.VerticalAlignment.Center,
                                            Padding = UDim.new(0, 32),
                                            LayoutOrder = 10,

                                            [Children] = {
                                                scope:New "UIFlexItem" {
                                                    FlexMode = Enum.UIFlexMode.Fill
                                                },
                                                scope:TraitRerollLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    TraitStates = traitStates,
                                                    RerollIntro = rerollIntro,
                                                    ScaleSpring = scaleSpring,
                                                    AbsoluteSize = iconAbsoluteSize,
                                                    AbsolutePosition = iconAbsolutePosition,

                                                    Styling = {
                                                        scope:TraitRerollLabel({
                                                            Size = UDim2.fromScale(1, 1),
                                                            AutomaticSize = Enum.AutomaticSize.None,
                                                            Position = scope:Lerp(
                                                                UDim2.new(),
                                                                subTraitPosition,
                                                                subTraitIntro
                                                            ),
                                                            AnchorPoint = subTraitAnchorPoint,
                                                            TraitStates = subTraitStates,
                                                            IsSubTrait = true,
                                                            ZIndex = -100
                                                        }),
                                                        traitLabelButton:set(scope:Button({
                                                            Size = UDim2.fromScale(1, 1),
                                                            ZIndex = -200
                                                        }))
                                                    },
                                                    Overlay = {
                                                        scope:Computed(function(use, scope: typeof(scope))
                                                            if use(traitStates.HasTrait) then
                                                                return scope:DescriptionLabel({
                                                                    Size = UDim2.fromScale(1, 0),
                                                                    Position = scope:Lerp(
                                                                        UDim2.new(0.5, 0, 1, 0),
                                                                        UDim2.new(0.5, 0, 1, 12),
                                                                        rerollIntro
                                                                    ),
                                                                    AnchorPoint = Vector2.new(0.5, 0),
                                                                    Description = traitStates.Description,
                                                                    Gradient = traitStates.Gradient,
                                                                    RerollIntro = rerollIntro
                                                                })
                                                            end
                                                        end)
                                                    },
                                                    [Children] = {
                                                        scope:New "UIFlexItem" {
                                                            FlexMode = Enum.UIFlexMode.Fill
                                                        }
                                                    }
                                                }),
                                                Actions = scope:Block({
                                                    Padding = UDim.new(0, 16),
                                                    LayoutOrder = 10,

                                                    [Children] = {
                                                        SubTraitSwap = traitSwapButton:set(scope:PrimaryButton({
                                                            Size = UDim2.fromOffset(56, 56),
                                                            Icon = Images.Icons_26px.Swap,
                                                            Gradient = Colors.Gradients.BrightPurple,

                                                            [Keys.Tooltip] = "Swap Trait Slots",
                                                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                            [OnEvent("Activated")] = swapSubTrait
                                                        })),
                                                        History = scope:PrimaryButton({
                                                            Size = UDim2.fromOffset(56, 56),
                                                            Icon = Images.Icons_26px.Stats,
                                                            Gradient = Colors.Gradients.Grey,
                                                            LayoutOrder = 10,

                                                            [Keys.Tooltip] = "Trait History",
                                                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                                            [OnEvent("Activated")] = promptTraitHistory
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
                                            Gradient = traitStates.Gradient
                                        }),
                                        scope:Slot({
                                            Size = UDim2.fromOffset(180, 180),
                                            AssetType = "Unit",
                                            Asset = unitStates.Asset,
                                            Data = unitStates.Data,
                                            DisplayType = "Inventory",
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
                                                            Color = traitStates.Gradient,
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
                                                                    ColorSequence = traitStates.Gradient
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
                                                                Color = traitStates.Gradient,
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

                            [OnEvent("Activated")] = function()
                                isIndexVisible:set(not peek(isIndexVisible))
                            end
                        }),
                        scope:BuyButton({
                            Size = UDim2.fromOffset(320, 72),
                            Currency = currency,
                            Price = 1,
                            BuyText = scope:Computed(function(use)
                                return if use(blockRerolls) then "Blocked" else "Reroll"
                            end),
                            TextSize = 26,
                            RepeatActivationInterval = Dependencies.Information.Traits.RerollDebounce,
                            RepeatActivationKey = rerollTarget,
                            Disabled = scope:Or(scope:Not(isUnitSelected), blockRerolls),
                            LayoutOrder = 10,

                            [Keys.Tooltip] = scope:Computed(function(use)
                                return if use(blockRerolls)
                                    then "This unit cannot reroll traits or stats."
                                    else "Hold to Auto Reroll"
                            end),
                            [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                            [OnEvent("Activated")] = reroll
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
