local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local GameMapProcessor = require(Package.Components.Processors.GameMap)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledVirtualGrid = require(Package.Components.Base.VirtualGrid.StyledBase),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    ThrottledCount = require(Package.Components.Processors.ThrottledCount),
    Card = require(Package.Components.Game.CardSelectionPrompt.Card),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StatAnvilTotals = require(script.StatAnvilTotals)
}

export type Properties = {
    MapStates: GameMapProcessor.State?,
    CardType: Fusion.UsedAs<"All" | "Upgrades" | "StatAnvils">?,
    UpgradeCards: Fusion.UsedAs<{}>?,
    StatAnvilCards: Fusion.UsedAs<{}>?,
    NextStackOrder: boolean?,
    UniqueID: string?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}
local DefaultProperties: Properties = {
    CardType = "All"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    return scope:Prompt({
        BackgroundTransparency = 0.25,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        NextStackOrder = props.NextStackOrder,
        UniqueID = props.UniqueID,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)
            local props = Utils.merge(DefaultProperties, props)

            -- States
            local mapStates: GameMapProcessor.State = props.MapStates or scope:GameMapProcessor()
            local gamemodeUpgrades = Dependencies.Information.GameUpgradesInfo.Cards
            local currentUpgrades = props.UpgradeCards or scope:KeyOf(Dependencies.GameState, "Cards")
            local player = Players.LocalPlayer
            local currentAnvils = props.StatAnvilCards
                or scope:KeyOf(Dependencies.GameState, "StatAnvilCards", tostring(player and player.UserId))

            local sortedUpgrades = scope:Computed(function(use, scope: typeof(scope))
                local output = {}
                local cardType = use(props.CardType)

                if cardType ~= "StatAnvils" then
                    local ownedUpgrades = use(currentUpgrades) or {}
                    local cardKeys = {}
                    for upgradeKey in ownedUpgrades do
                        table.insert(cardKeys, upgradeKey)
                    end
                    table.sort(cardKeys)

                    for _, upgradeKey in cardKeys do
                        local cardInfo = use(scope:KeyOf(gamemodeUpgrades, upgradeKey))
                        local ownedCard = ownedUpgrades[upgradeKey]
                        if cardInfo then
                            table.insert(
                                output,
                                Utils.merge(cardInfo, ownedCard, {
                                    Upgrade = upgradeKey,
                                    Stack = ownedCard.Stack or 1
                                })
                            )
                        end
                    end
                end

                if cardType ~= "Upgrades" then
                    for _, anvilCard in use(currentAnvils) or {} do
                        table.insert(output, anvilCard)
                    end
                end

                return output
            end)

            local upgradeCount = scope:Length(sortedUpgrades)
            local throttledCount = scope:ThrottledCount(upgradeCount)
            local collectionName = scope:Switch(props.CardType)({
                StatAnvils = "Stat Anvils",
                Default = "Upgrades"
            })
            local emptyText = scope:Switch(props.CardType)({
                StatAnvils = "You haven't collected any Stat Anvils yet.",
                Default = "You haven't collected any upgrades yet."
            })

            -- Styling
            local deviceScale = scope:DeviceScale()
            local promptSize = scope:Value(Vector2.zero)
            local bodySize = scope:Value(Vector2.zero)
            local totalsMaxHeight = scope:Computed(function(use)
                return use(bodySize).Y / use(deviceScale) - 64
            end)
            local gradient = props.Gradient or mapStates.GamemodeGradient

            -- Functions
            local function onClose()
                promptScope:doCleanup()
            end

            local function renderCard(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                local scope = innerScope(scope, Fusion, State, Components)
                local cardData = scope:KeyOf(sortedUpgrades, index)
                local hasCard = scope:Computed(function(use)
                    return use(cardData) ~= nil
                end)

                return scope:Block({
                    Size = UDim2.fromOffset(280, 400),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasCard) then
                            return
                        end

                        return scope:Card({
                            Data = cardData,
                            Stack = scope:KeyOf(cardData, "Stack"),
                            DisplayStack = true,
                            Intro = 1,
                            Interactable = false
                        })
                    end)
                })
            end

            -- Collection
            local body = scope:Computed(function(use, scope: typeof(scope))
                local showTotals = use(props.CardType) == "StatAnvils"

                return scope:Block({
                    Size = scope:Computed(function(use)
                        local availableWidth = use(promptSize).X / math.max(use(deviceScale), 0.01)
                        local preferredWidth = if showTotals then 1800 else 1500
                        return UDim2.fromOffset(math.min(preferredWidth, math.max(0, availableWidth - 64)), 0)
                    end),
                    AutomaticSize = Enum.AutomaticSize.None,
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Top,
                    Padding = UDim.new(0, 24),
                    LayoutOrder = 10,

                    [Out("AbsoluteSize")] = bodySize,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill,
                            ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                        },
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, if showTotals then 32 else 0),
                            PaddingBottom = UDim.new(0, if showTotals then 32 else 0),
                            PaddingLeft = UDim.new(0, if showTotals then 32 else 0),
                            PaddingRight = UDim.new(0, if showTotals then 32 else 0)
                        },
                        Collection = scope:Block({
                            Size = UDim2.new(1, if showTotals then -464 else 0, 1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,

                            [Children] = {
                                Cards = scope:StyledVirtualGrid({
                                    Size = UDim2.fromScale(1, 1),
                                    UIScale = deviceScale,
                                    StyledBlockConstructor = if showTotals then Components.ThemedBlock else nil,
                                    Theme = "Black",
                                    CornerRadius = UDim.new(0, 8),
                                    BackgroundTransparency = if showTotals then 0.5 else 1,
                                    ScrollBarImageColor3 = Colors.White,
                                    Visible = scope:IsGreaterThan(upgradeCount, 0),
                                    ItemCount = throttledCount,
                                    ItemWidth = 280,
                                    ItemHeight = 400,
                                    ItemPadding = 24,
                                    PaddingTop = UDim.new(0, if showTotals then 24 else 48),
                                    PaddingBottom = UDim.new(0, if showTotals then 24 else 48),
                                    LayoutOrder = 10,
                                    ZIndex = 10,

                                    RenderItem = renderCard
                                }),

                                Empty = scope:BlackBlock({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    Visible = scope:Not(scope:IsGreaterThan(upgradeCount, 0)),
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:StyledTextLabel({
                                            Size = UDim2.new(1, -48, 0, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = emptyText,
                                            TextSize = 22,
                                            TextWrapped = true,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
                                        })
                                    }
                                })
                            }
                        }),
                        Totals = if showTotals
                            then scope:StatAnvilTotals({
                                Cards = currentAnvils,
                                MaxHeight = totalsMaxHeight,
                                UIScale = deviceScale,
                                Gradient = gradient,
                                LayoutOrder = 20
                            })
                            else nil
                    }
                })
            end)

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                [Out("AbsoluteSize")] = promptSize,

                [Children] = {
                    props[Children],

                    scope:Block({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill,
                                ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                            },
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            Header = scope:BlackBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                CornerRadius = UDim.new(),

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 24),
                                        PaddingBottom = UDim.new(0, 24)
                                    },
                                    Title = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Output(string.format, "Obtained %s", collectionName),
                                        TextSize = 36,
                                        TextGradient = gradient
                                    }),
                                    Text = scope:StyledTextLabel({
                                        AutomaticSize = Enum.AutomaticSize.XY,
                                        Text = scope:Output(
                                            string.format,
                                            "Viewing %i %s",
                                            upgradeCount,
                                            collectionName
                                        ),
                                        TextSize = 22,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 10
                                    })
                                }
                            }),
                            Body = body,

                            Footer = scope:BlackBlock({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                LayoutOrder = 100,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 24),
                                        PaddingBottom = UDim.new(0, 24)
                                    },
                                    scope:PrimaryButton({
                                        Size = UDim2.fromOffset(280, 72),
                                        Position = UDim2.fromScale(0.5, 0.5),
                                        AnchorPoint = Vector2.new(0.5, 0.5),
                                        Text = "Close",
                                        TextSize = 24,
                                        Gradient = Colors.Gradients.Grey,

                                        [OnEvent("Activated")] = onClose
                                    })
                                }
                            })
                        }
                    })
                }
            })
        end
    })
end
