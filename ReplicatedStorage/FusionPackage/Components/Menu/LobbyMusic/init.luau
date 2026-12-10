local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Menu = require(Package.Components.Base.Menu)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    FeaturedAsset = require(Package.Components.Shop.FeaturedAsset),
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    ShopItemProcessor = require(Package.Components.Processors.ShopItem),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    MusicButton = require(Package.Components.Menu.LobbyMusic.MusicButton)
}

type Properties = Menu.Properties & {
    OnSelect: ((queueData: Types.QueueData) -> ())?,
    OnClose: (() -> ())?,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = Constants.Size.Menu,
    Title = "Lobby Music",
    CornerRadius = Constants.CornerRadius.Menu
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local music = Dependencies.Information.Music
    local orderedMusic = scope:Computed(function(use, scope: typeof(scope))
        local music = use(music) or {}
        local output = {}

        for musicName in music do
            table.insert(output, musicName)
        end
        table.sort(output, function(a, b)
            local infoA, infoB = music[a], music[b]
            local displayNameA, displayNameB = infoA.DisplayName, infoB.DisplayName
            if displayNameA ~= displayNameB then
                return displayNameA < displayNameB
            end
            return a < b
        end)
        return output
    end)
    local shopStates = scope:ShopDataProcessor({
        DataKey = "MusicShop",
        ShopKey = "MusicShop"
    })

    -- Styling
    local gradient = Colors.Gradients.BrightYellow

    -- Functions
    local function onEquipMusic(musicName: string)
        Actions.LobbyMusic_Equip(musicName)
    end
    local function onPurchaseMusic(index: number)
        Actions.ShopPurchaseItem(peek(shopStates.DataKey), peek(shopStates.ShopKey), index)
    end

    return scope:Menu(Utils.merge(props, {
        Gradient = gradient,

        [Children] = {
            scope:New "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal
            },
            Content = scope:Block({
                Size = UDim2.fromScale(0, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    Buttons = scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        ItemCount = scope:Length(orderedMusic),
                        ItemHeight = 120,
                        ItemPadding = 8,

                        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                            local scope = innerScope(scope, Fusion, State, Components)
                            local musicName = scope:KeyOf(orderedMusic, index)

                            local shopIndex = scope:Computed(function(use, scope: typeof(scope))
                                local shopItems = use(shopStates.Items) or {}
                                local musicName = use(musicName)

                                for index, shopItemInfo in shopItems do
                                    if shopItemInfo.Name == musicName then
                                        return index
                                    end
                                end
                            end)

                            return scope:MusicButton({
                                Size = UDim2.new(1, 0, 0, 120),
                                Asset = musicName,
                                ItemStates = scope:ShopItemProcessor({
                                    ShopStates = shopStates,
                                    Info = scope:KeyOf(shopStates.Items, shopIndex)
                                }),

                                OnEquip = function()
                                    onEquipMusic(peek(musicName))
                                end,
                                OnPurchase = function()
                                    onPurchaseMusic(peek(shopIndex))
                                end
                            })
                        end
                    })
                }
            }),
            Right = scope:FeaturedAsset({
                Size = UDim2.new(0, 400, 1, 0),
                Asset = shopStates.FeaturedAsset,
                Currencies = shopStates.Currencies,
                Gradient = gradient,
                LayoutOrder = 10,
                ZIndex = -10,

                Content = {},
                Styling = {
                    scope:RoundFrame({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 0.5,
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.one,

                        [Children] = {
                            scope:New "UIGradient" {
                                Color = gradient,
                                Transparency = NumberSequence.new(1, 0),
                                Rotation = 90
                            }
                        }
                    })
                }
            })
        }
    }))
end
