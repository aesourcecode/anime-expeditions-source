-- Soul Furnace forge menu: the souls shop. Items, prices and gates come from the server
-- forge shop.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Menu = require(Package.Components.Base.Menu),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    ForgeItem = require(script.Parent.ForgeItem),
    Processor = require(Package.Components.Gamemodes.SoulFurnace.Processor)
}

export type Properties = {
    Furnace: any?,
    OnForge: ((recipeId: string) -> ())?,
    OnClose: (() -> ())?,
    Parent: Instance?
}

const GRADIENT = Colors.Gradients.FireGradient
const CURRENCY = "HalloweenSouls"
const TIER_NAMES = { "I", "II", "III" }
const SECTIONS = { "Forge", "Permanent" }

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local furnace = props.Furnace or scope:Processor()
    local currencyStates = scope:AssetInfoProcessor(CURRENCY)
    -- Shop item indexes per section, in the server's recipe order. Equipment is a
    -- permanent unlock.
    local sectionIndexes = scope:Computed(function(use)
        local output = { Forge = {}, Permanent = {} }
        for index, item in use(furnace.Items) or {} do
            local section = if Dependencies.Information:GetAssetType(item.Name) == "Equipment"
                then "Permanent"
                else "Forge"
            table.insert(output[section], index)
        end
        for _, indexes in output do
            table.sort(indexes)
        end
        return output
    end)

    -- Styling
    local brightGradient = Utils.overlay(GRADIENT)

    -- Functions
    local function renderItems(scope: typeof(scope), section: string, layoutOrder: number)
        return scope:New "Frame" {
            Name = section,
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = layoutOrder,

            [Children] = {
                scope:New "UIGridLayout" {
                    CellSize = UDim2.fromOffset(230, 320),
                    CellPadding = UDim2.fromOffset(16, 24),
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    SortOrder = Enum.SortOrder.LayoutOrder
                },
                scope:ForPairs(
                    scope:KeyOf(sectionIndexes, section),
                    function(use, scope: typeof(scope), order: number, index: number)
                        return order,
                            scope:ForgeItem({
                                ShopStates = furnace.Shop,
                                Info = scope:KeyOf(furnace.Items, index),
                                Index = index,
                                HeatLevel = furnace.HeatLevel,
                                Forge = furnace.Forge,
                                GameTime = furnace.GameTime,
                                OnForge = props.OnForge,
                                LayoutOrder = index
                            })
                    end
                )
            }
        }
    end

    return scope:Menu({
        Size = Constants.Size.Menu,
        Title = "Soul Forge",
        Gradient = GRADIENT,
        HeaderHeight = 60,
        Parent = props.Parent,
        OnClose = props.OnClose,

        HeaderChildren = scope:Block({
            Size = UDim2.new(1, 0, 0, 60),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),

            [Children] = {
                Tiers = scope:Block({
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 6),

                    [Children] = scope:ForPairs(
                        TIER_NAMES,
                        function(use, scope: typeof(scope), tier: number, tierName: string)
                            local gate = scope:Computed(function(use)
                                return use(furnace.TierGates)[tier]
                            end)
                            local isUnlocked = scope:Computed(function(use)
                                return use(furnace.ForgeTier) >= tier
                            end)

                            return tier,
                                scope:Block({
                                    Name = `Tier{tierName}`,
                                    LayoutOrder = tier,

                                    [Keys.Tooltip] = scope:Computed(function(use)
                                        local gate = use(gate)
                                        if use(isUnlocked) then
                                            return "Unlocked"
                                        elseif gate then
                                            return `Unlocks after completing {gate} bars`
                                        end
                                        return "Locked"
                                    end),
                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                    [Children] = scope:DarkTag({
                                        Text = `Tier {tierName}`,
                                        TextSize = 18,
                                        TextGradient = scope:Switch(isUnlocked)({
                                            [true] = brightGradient,
                                            [false] = Colors.Gradients.Grey
                                        }),
                                        TextTransparency = scope:Switch(isUnlocked)({
                                            [true] = 0,
                                            [false] = 0.4
                                        }),
                                        BackgroundTransparency = scope:Switch(isUnlocked)({
                                            [true] = 0,
                                            [false] = 0.5
                                        })
                                    })
                                })
                        end
                    )
                }),
                scope:IconLabel({
                    Icon = currencyStates.Icon,
                    Label = "Souls",
                    Text = scope:Output(Utils.formatNumber, furnace.Souls),
                    Gradient = GRADIENT,
                    LayoutOrder = 10
                })
            }
        }),

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            LayoutOrder = 10,

            [Children] = {
                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                },
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 8),
                    PaddingBottom = UDim.new(0, 8),
                    PaddingLeft = UDim.new(0, 8),
                    PaddingRight = UDim.new(0, 8)
                },
                scope:DarkGrayScrollingFrame({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    Padding = UDim.new(0, 24),
                    -- Room for the status tags that sit on each card's top edge.
                    PaddingTop = UDim.new(0, 28),

                    Content = {
                        Forge = renderItems(scope, SECTIONS[1], 10),
                        PermanentHeader = scope:FlowLabel({
                            Text = "Permanent Unlock",
                            TextSize = 28,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            Icon = Images.Icons_26px.Unlocked,
                            TextGradient = Utils.overlay(Colors.Gradients.Secret),
                            LayoutOrder = 20
                        }),
                        Permanent = renderItems(scope, SECTIONS[2], 30)
                    },

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                })
            }
        })
    })
end
