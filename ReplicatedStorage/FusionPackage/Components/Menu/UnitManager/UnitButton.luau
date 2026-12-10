local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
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

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    ScrollingFrame = require(Package.Components.Base.ScrollingFrame),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    UpgradeBarTooltip = require(Package.Components.Game.UpgradeBar.Tooltip),
    GameUnitTooltip = require(Package.Components.Tooltips.GameUnit),
    SellButton = require(Package.Components.Game.GameUnitView.SellButton),
    UpgradeButton = require(Package.Components.Game.GameUnitView.UpgradeButton),
    TargetingButton = require(Package.Components.Game.GameUnitView.TargetingButton),
    AbilityButton = require(Package.Components.Game.GameUnitView.AbilityButton),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions),
    GameUnitTargetingPrompt = require(Package.Components.Prompts.DropdownWindow.GameUnitTargeting),
    GameUnitUpgradesPrompt = require(Package.Components.Prompts.DropdownWindow.GameUnitUpgrades),
    GameUnitAutoUpgradesPrompt = require(Package.Components.Prompts.DropdownWindow.GameUnitAutoUpgrades)
}

type Properties = {
    UnitStates: GameUnitProcessor.State & GameUnitStatsProcessor.State,
    UnitModel: Fusion.UsedAs<Model?>,
    [any]: any
}
local Parameters = {
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local unitStates = props.UnitStates

    -- States
    local slot = scope:Value()
    local hoveringUpgradeStates = scope:GetState("UpgradeBar_HoveringUpgradeStates")
    local _isVFXHidden = scope:KeyOf(Dependencies.PlayerData, "HiddenUnitVFX", unitStates.Asset)
    local isSelected = scope:IsEqual(Dependencies.SelectedInstance, props.UnitModel)
    local hasAbilities = scope:IsFilled(unitStates.Abilities)
    local promptScope

    -- Styling
    local effectStart = scope:Value()
    local shineParent = scope:Value()
    local upgradeSpring = scope:Spring(scope:Value(0), 15, 0.5)
    local lastUnitId = peek(unitStates.GameUnitID)

    -- Upgrade VFX
    local function playUpgradeEffect()
        upgradeSpring:setPosition(0)
        upgradeSpring:addVelocity(10)
        effectStart:set(os.clock())
    end
    scope:Observer(unitStates.Upgrade):onChange(function()
        local newUnitId = peek(unitStates.GameUnitID)
        if newUnitId == lastUnitId then
            Utils.debounceCall(0.25, false, playUpgradeEffect)
        end
        lastUnitId = newUnitId
    end)

    -- Functions
    local function promptTargetingDropdown()
        scope:GameUnitTargetingPrompt(unitStates)
    end
    local function promptUpgradesDropdown()
        promptScope = scope:GameUnitUpgradesPrompt(unitStates)
    end
    local function promptAutoUpgradesDropdown()
        promptScope = scope:GameUnitAutoUpgradesPrompt(unitStates)
    end

    local function activateAbility(ability: string)
        Actions.UnitManager_ActivateAbility(peek(unitStates.GameUnitID), ability)
    end
    local function toggleAutoAbility(ability: string)
        Actions.UnitManager_ToggleAutoAbility(peek(unitStates.GameUnitID), ability)
    end

    scope:Observer(unitStates.IsUpgradeable):onChange(function()
        if promptScope and not peek(unitStates.IsUpgradeable) then
            pcall(scope.doCleanup, promptScope)
        end
    end)

    return scope:StyledBlock({
        Size = UDim2.new(0, 192, 0, 360),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 12),
        LayoutOrder = props.LayoutOrder,

        Content = {
            Top = scope:Block({
                Size = UDim2.new(1, 0, 0, 96),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    Slot = slot:set(scope:New "Frame" {
                        Size = UDim2.fromOffset(96, 96),
                        BackgroundTransparency = 1,

                        [Children] = {
                            scope:New "UIAspectRatioConstraint" {},
                            scope:SparkleRing({
                                Size = UDim2.fromScale(1.75, 1.75),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                ImageColor3 = Colors.BrightYellow,
                                ImageTransparency = 0,
                                StartTime = effectStart,
                                Delay = 0.1,
                                Cleanup = false,
                                ZIndex = 100
                            }),
                            scope:Slot({
                                Size = UDim2.new(1, 6, 1, 6),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                DisplayType = "Labeled",
                                Asset = unitStates.Asset,
                                Data = unitStates.Data,
                                UnitStates = unitStates,
                                Outlined = isSelected,
                                TooltipAlignment = Enum.HorizontalAlignment.Left,
                                HidePreview = true,
                                -- HasTooltip = false,

                                [Keys.TooltipPosition] = Vector2.new(0, 0.5),
                                [Keys.Tooltip] = scope:Switch(isSelected)({
                                    [true] = false,
                                    [false] = function(scope: typeof(scope))
                                        local scope = innerScope(scope, Fusion, State, Components)

                                        return scope:GameUnitTooltip({
                                            UnitStates = unitStates,
                                            TooltipAlignment = Enum.HorizontalAlignment.Left,
                                            HidePreview = true,

                                            Inputs = {
                                                MouseLeftButton = {
                                                    Text = "Select Unit"
                                                }
                                            }
                                        })
                                    end
                                }),
                                [OnEvent("Activated")] = function()
                                    Actions.UnitManagerSelectUnit(peek(unitStates.GameUnitID))
                                end,
                                [OnEvent("MouseEnter")] = function()
                                    local currentUpgrade = peek(unitStates.Upgrade) or 0
                                    hoveringUpgradeStates:set({
                                        UnitStates = unitStates
                                    })
                                end,
                                [OnEvent("MouseLeave")] = function()
                                    local hoveringStates = peek(hoveringUpgradeStates) or {}
                                    if hoveringStates.UnitStates == unitStates then
                                        hoveringUpgradeStates:set(nil)
                                    end
                                end,

                                [Children] = scope:New "UIScale" {
                                    Scale = scope:Lerp(1, 2, upgradeSpring)
                                }
                            })
                        }
                    }),

                    Controls = scope:Block({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Vertical,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,
                        ZIndex = 5,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Lock = scope:PrimaryButton({
                                Size = UDim2.fromScale(1, 0),
                                Icon = scope:Switch(unitStates.Locked)({
                                    [true] = Images.Icons_26px.Locked,
                                    Default = Images.Icons_26px.Unlocked
                                }),
                                Color = scope:Switch(unitStates.Locked)({
                                    [true] = Colors.Yellow,
                                    Default = Colors.Gray
                                }),

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 0.5
                                },

                                [OnEvent("Activated")] = function()
                                    Actions.UnitManagerToggleLock(peek(unitStates.GameUnitID))
                                end
                            }),
                            Upgrades = scope:PrimaryButton({
                                Size = UDim2.fromScale(1, 0),
                                Icon = Images.Icons_26px.More,
                                TextSize = 20,
                                Color = Colors.Gray,
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = promptUpgradesDropdown,

                                [Keys.Tooltip] = "More...",

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 0.5
                                }
                            })
                        }
                    })
                }
            }),
            Actions = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,
                ZIndex = 10,

                [Children] = {
                    Upgrade = scope:Block({
                        Size = UDim2.new(1, 0, 0, 48),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:UpgradeButton({
                                Size = UDim2.fromScale(0, 1),
                                UnitStates = unitStates,
                                TextSize = 20,
                                HideKeybind = true,

                                [Keys.TooltipPosition] = Vector2.new(0, 0.5),
                                [OnEvent("Activated")] = function()
                                    Actions.UnitManagerUpgrade(peek(unitStates.GameUnitID))
                                end,
                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 1
                                }
                            })
                        }
                    }),
                    Controls = scope:Block({
                        Size = UDim2.new(1, 0, 0, 48),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,
                        ZIndex = -5,

                        [Children] = {
                            Targeting = scope:TargetingButton({
                                Size = UDim2.fromScale(0, 1),
                                UnitStates = unitStates,
                                TextSize = 20,
                                DisplayType = "UnitManager",
                                HideKeybind = true,

                                [OnEvent("Activated")] = promptTargetingDropdown,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 1
                                }
                            }),

                            Sell = scope:SellButton({
                                Size = UDim2.fromScale(0, 1),
                                UnitStates = unitStates,
                                TextSize = 20,
                                DisplayType = "UnitManager",
                                HideKeybind = true,
                                LayoutOrder = 10,

                                [OnEvent("Activated")] = function()
                                    Actions.UnitManagerSell(peek(unitStates.GameUnitID))
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Custom,
                                    GrowRatio = 0.5
                                }
                            })
                        }
                    }),
                    AutoUpgrade = scope:Block({
                        Size = UDim2.new(1, 0, 0, 40),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 35,
                        ZIndex = -10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Custom,
                                GrowRatio = 0.8
                            },
                            Toggle = scope:DarkGrayButton({
                                Size = UDim2.fromScale(0, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                Text = "Auto Upgrade",
                                TextTransparency = scope:Switch(unitStates.IsAutoUpgradeEnabled)({
                                    [false] = 0.25,
                                    [true] = 0
                                }),
                                TextSize = 18,
                                Gradient = scope:Switch(unitStates.IsAutoUpgradeEnabled)({
                                    [true] = Colors.Gradients.Cyan,
                                    [false] = Colors.Gradients.Grey
                                }),
                                Selected = true,
                                Disabled = scope:Or(scope:Not(unitStates.HasUpgrade), unitStates.IsUnupgradeable),
                                TextTruncate = Enum.TextTruncate.SplitWord,
                                TextWrapped = false,

                                [OnEvent("Activated")] = function()
                                    if peek(unitStates.IsAutoUpgradeEnabled) then
                                        Actions.UnitManagerDisableAutoUpgrade(peek(unitStates.GameUnitID))
                                    else
                                        Actions.UnitManagerToggleAutoUpgrade(peek(unitStates.GameUnitID))
                                    end
                                end,
                                [OnEvent("MouseButton2Click")] = promptAutoUpgradesDropdown,

                                [Keys.Tooltip] = scope:Switch(unitStates.IsAutoUpgradeEnabled)({
                                    [false] = "Enable",
                                    [true] = "Disable"
                                }),

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Priority = scope:Computed(function(use, scope: typeof(scope))
                                if use(unitStates.IsAutoUpgradeEnabled) then
                                    return scope:DarkGrayButton({
                                        Size = UDim2.fromScale(1, 1),
                                        AutomaticSize = Enum.AutomaticSize.None,
                                        Text = unitStates.AutoUpgradePriority,
                                        TextSize = 18,
                                        Gradient = Colors.Gradients.Cyan,
                                        Disabled = scope:Or(
                                            scope:Not(unitStates.HasUpgrade),
                                            unitStates.IsUnupgradeable
                                        ),
                                        LayoutOrder = 10,

                                        [Keys.TooltipPosition] = Vector2.new(0.5, 1),
                                        [Keys.Tooltip] = "Change Priority",

                                        [OnEvent("Activated")] = function()
                                            Actions.UnitManagerToggleAutoUpgrade(peek(unitStates.GameUnitID))
                                        end,
                                        [OnEvent("MouseButton2Click")] = promptAutoUpgradesDropdown,

                                        [Children] = scope:New "UIAspectRatioConstraint" {}
                                    })
                                end
                            end)
                        }
                    })
                }
            }),
            Abilities = scope:Computed(function(use, scope: typeof(scope))
                if use(hasAbilities) then
                    return scope:DarkGrayVirtualScroller({
                        CanvasSize = UDim2.fromScale(0, 1),
                        AutomaticCanvasSize = Enum.AutomaticSize.X,
                        BackgroundTransparency = 0.5,
                        ItemHeight = 56,
                        ScrollingDirection = Enum.ScrollingDirection.X,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8),
                        Intro = 1,
                        ScrollingFrameConstructor = Components.ScrollingFrame,
                        LayoutOrder = 100,

                        Content = {
                            scope:ForPairs(
                                unitStates.Abilities,
                                function(use, scope: typeof(scope), index: number, abilityStates)
                                    return index,
                                        scope:AbilityButton({
                                            Size = UDim2.fromOffset(56, 56),
                                            AbilityStates = abilityStates,
                                            UnitStates = unitStates,
                                            ParentID = unitStates.GameUnitID,
                                            HideLabel = true,
                                            HideAuto = true,
                                            Detailed = false,
                                            LayoutOrder = index,

                                            [Keys.TooltipPosition] = Vector2.new(0, 0.5),

                                            [OnEvent("Activated")] = function()
                                                activateAbility(peek(abilityStates.Ability))
                                            end,
                                            [OnEvent("MouseButton2Click")] = function()
                                                toggleAutoAbility(peek(abilityStates.Ability))
                                            end
                                        })
                                end
                            )
                        }
                    })
                end
            end)
        },

        Styling = shineParent:set(scope:New "Frame" {
            Size = scope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 32, 1, 48), upgradeSpring),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1, --0.25,
            BackgroundColor3 = Colors.LightBlack,

            [Children] = {
                scope:New "UICorner" {
                    CornerRadius = Parameters.CornerRadius
                }
                -- scope:Stroke { Thickness = 2, Inset = 2, Transparency = scope:Lerp(0.5,
                -- 0.25, upgradeSpring), CornerRadius = Parameters.CornerRadius, },
            }
        })
    })
end
