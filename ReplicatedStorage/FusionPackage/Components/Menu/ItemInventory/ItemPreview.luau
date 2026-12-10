local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    ActUnlockProcessor = require(Package.Components.Processors.ActUnlock),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    LootboxRewardsProcessor = require(Package.Components.Processors.LootboxRewards),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Sizeless = require(Package.Components.Base.Sizeless),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    EquipButton = require(Package.Components.Base.AssetPreview.EquipButton),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SparkleBackground = require(Package.Components.Effects.SparkleBackground),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    Checkered = require(Package.Components.Patterns.Checkered),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    EquipmentProcessor = require(Package.Components.Processors.Asset.Equipment),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    HighlightInput = require(Package.Components.Effects.HighlightInput),
    FeedUnitPrompt = require(Package.Components.Prompts.FeedUnit)
}

export type Properties = StyledBlock.Properties & {
    ID: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    HideActions: Fusion.UsedAs<boolean>?,
    EquippingUnitID: Fusion.UsedAs<string>?,
    OnSelectUnit: ((unitId: string) -> ())?,
    [any]: any
}
local DefaultProperties = {
    AutomaticSize = Enum.AutomaticSize.None,
    CornerRadius = UDim.new(0, 8),
    Padding = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local itemStates = scope:ItemProcessor({
        Asset = props.ID
    })
    local rewards = scope:LootboxRewardsProcessor({
        Asset = itemStates.Asset,
        Rewards = scope:KeyOf(itemStates.Info, "Rewards")
    })
    local isDirectUseDisabled = scope:KeyOf(itemStates.Info, "DirectUseDisabled")

    local isItemSelected = scope:IsValid(props.ID)
    local _hasExp = scope:IsValid(itemStates.Exp)
    local unlockStates = scope:ActUnlockProcessor({ Item = itemStates.Asset })
    local description = scope:Fallback(unlockStates.Description, itemStates.Description)
    local hasDescription = scope:IsValid(description)
    local confirmingUnlock = scope:Value(false)
    local hasRewards = scope:IsFilled(rewards)

    local hasUniqueUse = scope:Switch(itemStates.SubType)({
        AOEColor = true,
        Food = true,
        Default = false
    })

    -- Styling
    local intro = scope:Intro(8)
    local component = scope:Value()
    local _inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = scope:Switch(isItemSelected)({
        [false] = props.Gradient,
        [true] = itemStates.Gradient
    })

    scope:Observer(itemStates.Asset):onChange(function()
        intro:setPosition(0)
    end)

    -- Functions
    local maxUnitLevel = Dependencies.Information.UnitLevelInfo.MaxLevel

    local function getMaxLevelBlacklist()
        local maxUnitLevel = peek(maxUnitLevel) or 1
        local playerData = peek(Dependencies.PlayerData)
        local blacklist = {}

        for unitId, unitData in playerData.UnitData do
            if unitData.Level >= maxUnitLevel then
                table.insert(blacklist, unitId)
            end
        end
    end
    local function promptUseFood()
        local unitId = Actions.PromptUnitSelection("Feed Unit", {
            Blacklist = {
                Level = Dependencies.Information.UnitLevelInfo.MaxLevel
            }
        }, peek(Shared.UINavigation) == "FeedUnit")
        if not unitId then
            return
        end

        scope:FeedUnitPrompt({
            UnitID = unitId,

            OnConfirm = function(...)
                Actions.FeedUnit(unitId, ...)
            end
        })
    end
    local function promptUnitEquipment(category: string)
        local unitId = Actions.PromptUnitSelection("Unit Selection")
        if not unitId then
            return
        end

        local UnitEquipmentPrompt = require(Package.Components.Prompts.UnitEquipment :: any)
        UnitEquipmentPrompt(scope, {
            UnitID = unitId,
            SelectedID = peek(itemStates.Asset),
            SelectedCategory = category
        })
    end
    local function useItem(...)
        local asset = peek(itemStates.Asset)
        if peek(unlockStates.HasUnlock) then
            if peek(confirmingUnlock) or not peek(unlockStates.CanUse) then
                return
            end
            confirmingUnlock:set(true)
            local accepted = false
            scope:ConfirmationPrompt({
                Title = "Unlock Stage",
                Text = peek(unlockStates.Confirmation),
                AcceptText = "Unlock Permanently",
                Assets = { { Asset = asset, Amount = 1 } },
                OnAccept = function()
                    if accepted then
                        return
                    end
                    accepted = true
                    Actions.UseItem(asset)
                end,
                OnCancel = function() end,
                OnClose = function()
                    confirmingUnlock:set(false)
                end
            })
            return
        end
        Actions.UseItem(asset, ...)
    end

    return component:set(scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PreviewWindow({
                SubHeaderText = scope:Switch(itemStates.HasAsset)({
                    [true] = scope:Output(string.format, "%s %s", itemStates.Rarity, itemStates.DisplaySubType)
                }),
                HeaderText = itemStates.Name,
                Gradient = gradient,
                ZIndex = -10,

                Styling = {
                    props.Styling,

                    Icon = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ClipsDescendants = true,

                        [Children] = {
                            scope:AssetIcon({
                                Size = UDim2.new(1, -24, 1, -24),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Asset = itemStates.Asset,
                                ImageTransparency = scope:Lerp(1, props.ImageTransparency or 0, intro),
                                ZIndex = 10,

                                [Children] = scope:New "UISizeConstraint" {
                                    MaxSize = Vector2.new(160, 160)
                                }
                            })
                        }
                    }
                },
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }),
            Labels = scope:Computed(function(use, scope: typeof(scope))
                if not use(isItemSelected) then
                    return
                end

                return scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 24,

                    [Children] = {
                        Amount = scope:DarkGrayLabel({
                            Label = "Owned",
                            Text = scope:Output(
                                string.format,
                                "%sx",
                                scope:Output(Utils.formatNumber, itemStates.OwnedAmount)
                            ),

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        Exp = scope:Computed(function(use, scope: typeof(scope))
                            if use(itemStates.SubType) ~= "Food" then
                                return
                            end

                            return scope:DarkGrayLabel({
                                Label = "Unit EXP",
                                Text = scope:Output(
                                    string.format,
                                    "%s",
                                    scope:Output(Utils.formatNumber, itemStates.Exp)
                                ),

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        end)
                    }
                })
            end),
            Rewards = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasRewards) then
                    return
                end

                local isChanceHidden = scope:TKeyOf(itemStates.Info, { "ChancesHidden" })
                local pityData = scope:TKeyOf(Dependencies.PlayerData, { "LootboxData", itemStates.Asset, "Pity" })

                return scope:DarkGrayVirtualScroller({
                    Size = UDim2.fromScale(1, 0),
                    BackgroundTransparency = 0.5,
                    Rewards = rewards,
                    Unmerged = true,
                    HideChance = isChanceHidden,
                    PityData = pityData,
                    ScrollingDirection = Enum.ScrollingDirection.X,
                    ScrollingFrameConstructor = Components.RewardScroller,
                    ItemHeight = 80,
                    SlotSize = 96,
                    Intro = intro,
                    LayoutOrder = 25
                })
            end),
            Description = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasDescription) or use(hasRewards) then
                    return
                end

                return scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 25,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12)
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = description,
                            TextSize = 18,
                            TextTransparency = 0.25,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextWrapped = true
                        })
                    },
                    Styling = {
                        scope:Stroke({
                            Thickness = 2,
                            Inset = 2,
                            Color = Colors.DarkGray,
                            Transparency = 0.5,
                            CornerRadius = props.CornerRadius - UDim.new(0, 2)
                        })
                    }
                })
            end),
            Actions = scope:Computed(function(use, scope: typeof(scope))
                if use(props.HideActions) then
                    return
                end

                return scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 30,

                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 30,

                        [Children] = {
                            Use = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasUniqueUse) then
                                    return
                                end

                                return scope:PrimaryButton({
                                    Size = UDim2.fromOffset(0, 56),
                                    Gradient = Colors.Gradients.Green,
                                    Text = scope:Switch(itemStates.HasAsset)({
                                        Default = scope:Switch(unlockStates.HasUnlock)({
                                            [false] = "Use Item",
                                            [true] = scope:Switch(unlockStates.Unlocked)({
                                                [true] = "Already Unlocked",
                                                [false] = "Unlock Stage"
                                            })
                                        }),
                                        [false] = "No Selection"
                                    }),
                                    TextSize = 22,
                                    Disabled = scope:Or(
                                        scope:Not(itemStates.Usable),
                                        isDirectUseDisabled,
                                        confirmingUnlock,
                                        scope:And(unlockStates.HasUnlock, scope:Not(unlockStates.CanUse))
                                    ),
                                    LayoutOrder = 10,

                                    [OnEvent("Activated")] = useItem,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            end),
                            AOEColor = scope:Computed(function(use, scope: typeof(scope))
                                if use(itemStates.SubType) ~= "AOEColor" then
                                    return
                                end

                                local unitStates = scope:UnitProcessor({ ID = props.EquippingUnitID })
                                local isEquipped = scope:IsEqual(unitStates.AoEColor, itemStates.Asset)

                                return scope:PrimaryButton({
                                    Size = UDim2.fromOffset(0, 56),
                                    Gradient = scope:Switch(isEquipped)({
                                        [false] = Colors.Gradients.Green,
                                        [true] = Colors.Gradients.Red
                                    }),
                                    Text = scope:Switch(isEquipped)({
                                        [false] = "Equip",
                                        [true] = "Unequip"
                                    }),
                                    TextSize = 22,
                                    LayoutOrder = 10,

                                    [OnEvent("Activated")] = function()
                                        local unitId = peek(props.EquippingUnitID)
                                        if unitId then
                                            useItem(unitId)
                                        else
                                            promptUnitEquipment("AOEColor")
                                        end
                                    end,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                })
                            end),
                            Feed = scope:Computed(function(use, scope: typeof(scope))
                                if use(itemStates.SubType) ~= "Food" then
                                    return
                                end

                                local navigationButton = scope:Value()

                                return {
                                    Navigation = scope:Computed(function(use, scope: typeof(scope))
                                        if use(Shared.UINavigation) ~= "FeedUnit" then
                                            return
                                        end

                                        scope:HighlightInput({
                                            GuiObjects = { navigationButton }
                                        })
                                    end),
                                    navigationButton:set(scope:PrimaryButton({
                                        Size = UDim2.fromOffset(0, 56),
                                        Gradient = Colors.Gradients.Green,
                                        Text = "Feed Item",
                                        TextSize = 22,
                                        LayoutOrder = 10,

                                        [OnEvent("Activated")] = promptUseFood,

                                        [Children] = scope:New "UIFlexItem" {
                                            FlexMode = Enum.UIFlexMode.Fill
                                        }
                                    }))
                                }
                            end)
                        }
                    }),
                    Styling = scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0,
                        BackgroundColor3 = Colors.Black,
                        CornerRadius = Constants.CornerRadius.Menu,
                        CornerPosition = Vector2.new(1, 1)
                    })
                })
            end)
        }
    })))
end
