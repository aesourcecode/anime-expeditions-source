local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UI = require(script.Parent.Parent.UI)
local Utils = require(Package.Utils)

local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    PreviewWindow = require(Package.Components.Base.AssetPreview.PreviewWindow),
    LootboxRewardsProcessor = require(Package.Components.Processors.LootboxRewards),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    Slot = require(Package.Components.Base.Slot),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards)
}

export type Properties = {
    Data: any,
    Gradient: Fusion.UsedAs<ColorSequence>,
    UIScale: Fusion.UsedAs<number>,
    Request: (string, (() -> ())?) -> ()
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, UI, Components)

    -- Capsule and selected reward
    local data = props.Data
    local capsule = scope:AssetDataProcessor({ Asset = data.Capsule })
    local rewards = scope:LootboxRewardsProcessor({
        Asset = data.Capsule,
        Rewards = data.CapsuleRewards
    })
    local units = scope:Computed(function(use)
        local entries, seen = {}, {}
        local assets = use(Dependencies.Assets) or {}
        for _, reward in use(rewards) do
            local asset = reward.Asset
            local info = assets[asset] or Dependencies.Information.Assets[asset]
            if info and info.Type == "Unit" and not seen[asset] then
                table.insert(entries, asset)
                seen[asset] = true
            end
        end
        return entries
    end)
    local selected = scope:Value(nil)
    scope:Observer(units):onBind(function()
        local entries = peek(units)
        if not table.find(entries, peek(selected)) then
            selected:set(entries[1])
        end
    end)
    local isEmpty = scope:Computed(function(use)
        return (use(data.CapsuleAmount) or 0) < 1
    end)
    local hasArt = scope:Computed(function(use)
        local image = use(capsule.Image)
        return type(image) == "string" and image ~= "" and image ~= "rbxassetid://0"
    end)

    -- Callbacks
    local function openCapsules()
        if peek(isEmpty) then
            return
        end
        props.Request("PromptQuickOpenLootbox", function()
            Actions.PromptQuickOpenLootbox(data.Capsule, props.Gradient)
        end)
    end

    return scope:New "Frame" {
        Name = "Capsules",
        Size = UDim2.fromOffset(1280, 700),
        BackgroundTransparency = 1,

        [Children] = {
            Showcase = scope:Block({
                Size = UDim2.fromOffset(712, 670),
                Position = UDim2.fromOffset(32, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 16),

                [Children] = {
                    Unit = scope:Computed(function(use, scope: typeof(scope))
                        if not use(selected) then
                            return
                        end
                        return scope:UnitPreview({
                            Name = "FeaturedCapsuleUnit",
                            Size = UDim2.fromOffset(712, 504),
                            Asset = selected,
                            Rotation = math.rad(-8)
                        })
                    end),
                    Selection = scope:Tray({
                        Name = "CapsuleUnitSelection",
                        LayoutOrder = 10,
                        Size = UDim2.fromOffset(712, 150),
                        Neutral = true,
                        Content = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 24),

                            [Children] = scope:ForPairs(units, function(use, scope: typeof(scope), index, asset)
                                local isSelected = scope:IsEqual(selected, asset)
                                return index,
                                    scope:Slot({
                                        Size = UDim2.fromOffset(112, 112),
                                        Asset = asset,
                                        DisplayType = "Inventory",
                                        Selected = isSelected,
                                        Outlined = isSelected,
                                        LayoutOrder = index,

                                        [OnEvent("Activated")] = function()
                                            selected:set(asset)
                                        end
                                    })
                            end)
                        })
                    })
                }
            }),
            Capsule = scope:Block({
                Size = UDim2.fromOffset(480, 670),
                Position = UDim2.fromOffset(768, 18),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),

                [Children] = {
                    Preview = scope:PreviewWindow({
                        Size = scope:Computed(function(use)
                            return UDim2.new(1, 0, 0, if use(hasArt) then 282 else 96)
                        end),
                        HidePreview = scope:Not(hasArt),
                        HeaderText = capsule.Name,
                        SubHeaderText = scope:Computed(function(use)
                            return `{use(capsule.Rarity) or ""} Capsule`
                        end),
                        Gradient = capsule.Gradient,

                        Content = scope:Computed(function(use, scope: typeof(scope))
                            if not use(hasArt) then
                                return
                            end
                            return scope:Block({
                                Size = UDim2.fromScale(1, 1),
                                AutomaticSize = Enum.AutomaticSize.None,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                                    scope:AssetIcon({
                                        AssetStates = capsule,
                                        Size = UDim2.fromOffset(150, 150),
                                        HasTooltip = true
                                    })
                                }
                            })
                        end)
                    }),
                    Owned = scope:DarkGrayLabel({
                        Size = UDim2.new(1, 0, 0, 36),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Label = "Owned",
                        Text = scope:Computed(function(use)
                            return `{Utils.formatNumber(use(data.CapsuleAmount) or 0)}x`
                        end),
                        LayoutOrder = 10
                    }),
                    Open = scope:Action({
                        Name = "OpenCapsules",
                        TextSize = 24,
                        Size = UDim2.new(1, 0, 0, 56),
                        Text = scope:Computed(function(use)
                            return if use(isEmpty) then "No Capsules Owned" else "Open Capsules"
                        end),
                        Gradient = Colors.Gradients.Green,
                        Disabled = isEmpty,
                        LayoutOrder = 20,
                        OnActivated = openCapsules
                    }),
                    Rewards = scope:Tray({
                        Name = "CapsuleRewards",
                        Size = scope:Computed(function(use)
                            return UDim2.new(1, 0, 0, if use(hasArt) then 260 else 446)
                        end),
                        LayoutOrder = 30,
                        Neutral = true,
                        Content = scope:Block({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 8),

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16),
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                scope:Copy({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Possible Rewards",
                                    TextSize = 20,
                                    Body = true,
                                    Weight = Enum.FontWeight.Bold
                                }),
                                scope:Copy({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Open a capsule for one random reward.",
                                    TextSize = 20,
                                    Body = true,
                                    TextWrapped = true,
                                    LayoutOrder = 10
                                }),
                                scope:RewardScroller({
                                    Size = UDim2.fromScale(1, 0),
                                    Rewards = rewards,
                                    HideChance = scope:KeyOf(capsule.Info, "ChancesHidden"),
                                    ScrollingDirection = Enum.ScrollingDirection.X,
                                    ItemHeight = 100,
                                    SlotSize = 100,
                                    ItemPadding = 16,
                                    UIScale = props.UIScale,
                                    Unmerged = true,
                                    ScrollBarThickness = 5,
                                    ScrollBarImageColor3 = scope:KeyOf(props.Gradient, "Keypoints", 1, "Value"),
                                    LayoutOrder = 20,

                                    [Children] = {
                                        scope:New "UIFlexItem" { FlexMode = Enum.UIFlexMode.Fill },
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 10),
                                            PaddingRight = UDim.new(0, 10),
                                            PaddingTop = UDim.new(0, 14),
                                            PaddingBottom = UDim.new(0, 12)
                                        }
                                    }
                                })
                            }
                        })
                    })
                }
            })
        }
    }
end
