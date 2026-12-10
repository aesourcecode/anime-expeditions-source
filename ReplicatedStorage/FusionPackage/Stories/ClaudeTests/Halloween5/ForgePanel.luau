-- Soul Furnace forge panel (5.0 preview). Same shell as ShopPrompt: Prompt.Menu +
-- DarkGray virtual grid.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Mock = require(script.Parent.Mock)
local Components = {
    Block = require(Package.Components.Base.Block),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    IconLabel = require(Package.Components.HUD.Game.TopHUD.IconLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ForgeItem = require(script.Parent.ForgeItem)
}

type Properties = {
    Bars: Fusion.UsedAs<number>,
    Souls: Fusion.UsedAs<number>,
    Queue: Fusion.UsedAs<{ [string]: { EndsIn: number } }>,
    OnClose: (() -> ())?,
    [any]: any
}

const GRADIENT = Colors.Gradients.FireGradient

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local items = Mock.ForgeItems
    local tierText = scope:Computed(function(use)
        local bars = use(props.Bars)
        return if bars >= 8 then "Forge Tier III" elseif bars >= 4 then "Forge Tier II" else "Forge Tier I"
    end)

    scope:PromptMenu({
        Size = Constants.Size.Menu,
        AutomaticSize = Enum.AutomaticSize.None,
        Title = "Soul Forge",
        Gradient = GRADIENT,
        HeaderHeight = 60,
        SinkInput = false,
        UniqueID = "SoulForge",
        OnClose = props.OnClose,

        HeaderChildren = scope:Block({
            Size = UDim2.new(1, 0, 0, 60),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalAlignment = Enum.HorizontalAlignment.Right,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 8),

            [Children] = {
                scope:DarkTag({
                    Text = tierText,
                    TextSize = 18,
                    Gradient = GRADIENT
                }),
                scope:IconLabel({
                    Icon = Images.Icons_26px.Flame,
                    Label = "Souls",
                    Text = scope:Output(Utils.formatNumber, props.Souls),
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
                scope:DarkGrayVirtualGrid({
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.Black,
                    ItemWidth = 230,
                    ItemHeight = 300,
                    ItemPadding = 16,
                    ItemCount = #items,

                    RenderItem = function(scope: typeof(scope), index)
                        local info = scope:KeyOf(items, index)
                        return scope:ForgeItem({
                            Info = info,
                            Bars = props.Bars,
                            Souls = props.Souls,
                            EndsIn = scope:Computed(function(use)
                                local entry = use(props.Queue)[use(info).Name]
                                return entry and entry.EndsIn
                            end),
                            OnForge = function() end
                        })
                    end,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    }
                })
            }
        })
    })
    return scope
end
