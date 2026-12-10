local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(script.Parent.Types)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    BundleCard = require(script.Parent.BundleCard)
}

export type Properties = Types.Actions & {
    Section: Types.Section,
    Columns: Fusion.UsedAs<number>,
    UIScale: Fusion.UsedAs<number>?,
    LayoutOrder: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local section = props.Section

    -- Rows grow with their tallest card, including wrapped descriptions.
    local rows = scope:Computed(function(use)
        local rows = {}
        local count = math.clamp(math.floor(use(props.Columns)), 1, 2)
        for index, offer in use(section.Offers) do
            local rowIndex = math.ceil(index / count)
            rows[rowIndex] = rows[rowIndex] or {}
            table.insert(rows[rowIndex], offer)
        end
        return rows
    end)
    local cardSize = scope:Computed(function(use)
        local columns = math.clamp(math.floor(use(props.Columns)), 1, 2)
        return UDim2.new(1 / columns, -20 * (columns - 1) / columns, 0, 0)
    end)

    local function bundleRow(rowScope, index, offers)
        return rowScope:Block({
            Name = "BundleRow",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 20),
            LayoutOrder = index,

            [Children] = rowScope:ForPairs(offers, function(use, scope: typeof(scope), index, offer)
                return offer.Key,
                    scope:BundleCard({
                        Offer = offer,
                        Size = cardSize,
                        Now = props.Now,
                        Busy = props.Busy,
                        UIScale = props.UIScale,
                        OnPurchase = props.OnPurchase,
                        OnGift = props.OnGift,
                        OnPreview = props.OnPreview,
                        LayoutOrder = index
                    })
            end)
        })
    end

    return scope:Block({
        Name = "Section_" .. section.Key,
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 16),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            scope:ThemedBlock({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Theme = "DarkGray",
                CornerRadius = UDim.new(0, 8),

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 14),
                        PaddingRight = UDim.new(0, 14),
                        PaddingTop = UDim.new(0, 8),
                        PaddingBottom = UDim.new(0, 8)
                    },
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = section.Title,
                        TextSize = 24,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                    })
                }
            }),
            scope:ForPairs(rows, function(use, rowScope, index, offers)
                return index, bundleRow(rowScope, index, offers)
            end),
            Empty = scope:Computed(function(use, scope: typeof(scope))
                if #use(section.Offers) > 0 then
                    return
                end
                return scope:StyledTextLabel({
                    Size = UDim2.new(1, 0, 0, 64),
                    Text = "No bundles are available right now.",
                    TextSize = 22,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                    LayoutOrder = 10
                })
            end)
        }
    })
end
