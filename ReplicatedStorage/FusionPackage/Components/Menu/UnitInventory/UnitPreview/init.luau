local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local UnitPreviewWindow = require(Package.Components.Menu.UnitInventory.UnitPreview.Window)
local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    UpgradeBar = require(Package.Components.Game.UpgradeBar),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Checkered = require(Package.Components.Patterns.Checkered),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    UnitCosmeticProcessor = require(Package.Components.Processors.Asset.UnitCosmetics),
    UnitPassivesProcessor = require(Package.Components.Processors.Asset.UnitPassives),
    UnitAbilitiesProcessor = require(Package.Components.Processors.Asset.UnitAbilities),
    ViewAssetPrompt = require(Package.Components.Prompts.ViewAsset),
    UnitPassivesPrompt = require(Package.Components.Prompts.UnitPassives),
    UnitCosmeticsPrompt = require(Package.Components.Prompts.UnitCosmetics),
    UnitDialoguePrompt = require(Package.Components.Prompts.Dialogue.Unit),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    InventoryStatLabel = require(Package.Components.Menu.UnitInventory.StatLabel),
    ElementLabel = require(Package.Components.Menu.UnitInventory.ElementLabel),
    ArchetypeLabel = require(Package.Components.Menu.UnitInventory.ArchetypeLabel),
    UnitPreviewWindow = require(Package.Components.Menu.UnitInventory.UnitPreview.Window)
}

export type Properties = UnitProcessor.Properties & UnitPreviewWindow.Properties & {
    UnitStates: UnitProcessor.State?,
    Upgrade: Fusion.Value<number>?,
    HideActions: Fusion.UsedAs<boolean>?
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    CornerRadius = UDim.new(0, 8),
    Padding = UDim.new(0, 8),
    ZIndex = -10
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgrade = props.Upgrade or scope:Value(0)
    local stateProps = Utils.merge(props, { Upgrade = upgrade })
    local rawUnitStates = scope:UnitProcessor(stateProps)
    local unitStates = props.UnitStates or Utils.merge(rawUnitStates, scope:UnitStatsProcessor(rawUnitStates))
    local cosmeticStates = scope:UnitCosmeticProcessor(unitStates)
    local isUnitSelected = scope:IsValid(unitStates.Data)
    local isSellModeEnabled = scope:GetState("SellModeEnabled")

    -- Passives/Abilities
    local unitPassives = scope:UnitPassivesProcessor({ UnitStates = unitStates, IgnoreUpgradeRequirements = true })
    local unitAbilities = scope:UnitAbilitiesProcessor({ UnitStates = unitStates, IgnoreUpgradeRequirements = true })

    local hasPassives = scope:IsFilled(unitPassives)
    local hasAbilities = scope:IsFilled(unitAbilities)
    local hasPassiveOrAbility = scope:Or(hasPassives, hasAbilities)

    -- Clamp selected upgrade to selected unit's max upgrade
    table.insert(
        scope,
        scope:Observer(unitStates.MaxUpgrade):onChange(function()
            local maxUpgrade = peek(unitStates.MaxUpgrade)
            if peek(upgrade) > maxUpgrade then
                upgrade:set(maxUpgrade)
            end
        end)
    )

    -- If viewing max upgrade, automatically select new unit's max upgrade when selected
    local lastMaxUpgrade = peek(unitStates.MaxUpgrade) or 0

    table.insert(
        scope,
        scope:Observer(unitStates.MaxUpgrade):onChange(function()
            local maxUpgrade = peek(unitStates.MaxUpgrade)

            if peek(upgrade) == lastMaxUpgrade and lastMaxUpgrade ~= 0 then
                upgrade:set(maxUpgrade)
            end
            lastMaxUpgrade = maxUpgrade
        end)
    )

    -- Functions
    local function promptUnitCosmetics()
        scope:UnitCosmeticsPrompt({
            CosmeticStates = cosmeticStates,
            OnToggle = function(cosmeticType: string, newValue: boolean)
                if newValue then
                    Actions.EquipUnitCosmetic(peek(unitStates.ID), cosmeticType)
                else
                    Actions.UnequipUnitCosmetic(peek(unitStates.ID), cosmeticType)
                end
            end
        })
    end
    local function promptViewUnitPassives()
        scope:UnitPassivesPrompt({
            Passives = unitPassives,
            Abilities = unitAbilities,
            UnitStates = unitStates,
            StackOrder = 20
        })
    end
    local function promptUnitDialogue()
        scope:UnitDialoguePrompt({
            UnitStates = unitStates
        })
    end
    local function promptViewUnit()
        scope:ViewAssetPrompt(unitStates)
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Content = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 8),
                ZIndex = -10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    UpgradeBar = scope:Computed(function(use, scope: typeof(scope))
                        if use(isUnitSelected) then
                            return scope:UpgradeBar({
                                Size = UDim2.new(1, 0, 0, 20),
                                UnitStates = unitStates,
                                Upgrade = upgrade,
                                IncludePlacement = true,

                                OnUpgrade = function(newUpgrade: number)
                                    upgrade:set(newUpgrade)
                                end
                            })
                        end
                    end),
                    scope:UnitPreviewWindow(Utils.merge(props, {
                        Size = UDim2.fromScale(1, 1),
                        UnitStates = unitStates,
                        Passives = unitPassives,
                        Abilities = unitAbilities,
                        HideActions = scope:Not(props.HideActions),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }
                    })),
                    Footer = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.HideActions) then
                            return scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 52),
                                Gradient = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Equipped) then
                                        return Colors.Gradients.Red
                                    end
                                    return Colors.Gradients.Green
                                end),
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Training) then
                                        return "In Training Grounds"
                                    end
                                    if use(unitStates.Equipped) then
                                        return "Unequip"
                                    end
                                    return "Equip"
                                end),
                                TextSize = 22,
                                Disabled = scope:Or(unitStates.Training, isSellModeEnabled),
                                LayoutOrder = 100,

                                [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Equipped) then
                                        return "Unequip Unit"
                                    end
                                    return "Equip Unit"
                                end),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    if peek(unitStates.Equipped) then
                                        Actions.UnequipUnit(peek(unitStates.ID))
                                    else
                                        Actions.Hotbar_EquipUnit(peek(unitStates.ID), peek(unitStates.Asset))
                                    end
                                end
                            })
                        end
                    end)
                }
            }),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if not use(props.HideActions) then
                    return scope:StyledBlock({
                        Size = UDim2.fromScale(0, 1),
                        AutomaticSize = Enum.AutomaticSize.X,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 20,

                        Content = {
                            Upgrade = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(52, 52),
                                Icon = Images.Icons_26px.Upgrade,
                                Gradient = Colors.Gradients.Cyan,
                                Disabled = unitStates.IsMaxLevel,

                                [Keys.Tooltip] = scope:Switch(unitStates.IsMaxLevel)({
                                    [false] = "Upgrade Unit",
                                    [true] = "Max Level"
                                }),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    Actions.UpgradeUnit(peek(unitStates.ID))
                                end,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Cosmetics = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(52, 52),
                                Icon = Images.Icons_26px.Sparkle,
                                Gradient = Colors.Gradients.Purple,
                                Selected = cosmeticStates.Equipped,
                                Disabled = scope:Not(cosmeticStates.All.Available),
                                LayoutOrder = 10,

                                [Keys.Tooltip] = scope:Switch(cosmeticStates.All.Available)({
                                    [true] = "Player Cosmetics",
                                    [false] = "No Cosmetics"
                                }),
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = promptUnitCosmetics,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            Passives = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(52, 52),
                                Icon = Images.Icons_26px.Stats,
                                Disabled = scope:Not(hasPassiveOrAbility),
                                LayoutOrder = 14,

                                [Keys.Tooltip] = "View Passives & Abilities",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = promptViewUnitPassives,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            View = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(52, 52),
                                Icon = Images.Icons_26px.Eye,
                                -- Gradient = Colors.Gradients.Grey,
                                LayoutOrder = 15,

                                [Keys.Tooltip] = "View Unit",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    promptViewUnit()
                                end
                            }),
                            Favorite = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(52, 52),
                                Icon = Images.Icons_26px.Star,
                                Gradient = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Favorited) then
                                        return Colors.Gradients.BrightYellow
                                    end
                                    return Colors.Gradients.White
                                end),
                                Selected = unitStates.Favorited,
                                LayoutOrder = 20,

                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Favorited) then
                                        return "Unfavorite Unit"
                                    end
                                    return "Favorite Unit"
                                end),
                                [OnEvent("Activated")] = function()
                                    Actions.FavoriteUnit(peek(unitStates.ID))
                                end
                            }),
                            Lock = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(52, 52),
                                Icon = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Locked) then
                                        return Images.Icons_26px.Locked
                                    end
                                    return Images.Icons_26px.Unlocked
                                end),
                                Gradient = Colors.Gradients.Green,
                                Selected = unitStates.Locked,
                                LayoutOrder = 30,

                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                [Keys.Tooltip] = scope:Computed(function(use, scope: typeof(scope))
                                    if use(unitStates.Locked) then
                                        return "Unlock Unit"
                                    end
                                    return "Lock Unit"
                                end),
                                [OnEvent("Activated")] = function()
                                    Actions.LockUnit(peek(unitStates.ID))
                                end
                            }),
                            Sell = scope:DarkGrayButton({
                                Size = UDim2.fromOffset(52, 52),
                                Icon = Images.Icons_26px.Trash,
                                Gradient = Colors.Gradients.BrightRed,
                                Disabled = unitStates.Locked,
                                LayoutOrder = 40,

                                [Keys.Tooltip] = "Sell Unit",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    Actions.PromptSellUnit(peek(unitStates.ID))
                                end
                            })
                        }
                    })
                end
            end)
        }
    }))
end
