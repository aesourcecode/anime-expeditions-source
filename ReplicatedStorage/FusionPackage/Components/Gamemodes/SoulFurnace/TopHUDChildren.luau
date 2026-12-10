--[[

TopHUDChildren

Formats the Soul Furnace top HUD's heat bonuses and builds its optional next-bonus child.
The callback returns nil while no next bonus exists and constructs from the computed scope
it is given, so Fusion cleans the child up when it hides again.

--]]

const Package = script:FindFirstAncestor("FusionPackage")

const Fusion = require("@packages/Fusion")
const Images = require(Package.Images)
const Utils = require(Package.Utils)
const Children = Fusion.Children

type Callback<T> = (use: Fusion.Use, scope: any) -> T?

const TopHUDChildren = {}

-- Total bonus from completed bars, e.g. 1.12 -> "+12%".
function TopHUDChildren.formatBonus(multiplier: number): string
    return `+{Utils.formatNumber(math.round((multiplier - 1) * 100))}%`
end

-- The bonus after the next bar fills, shown beside the current one.
function TopHUDChildren.nextBonus(nextBonus: Fusion.UsedAs<number?>): Callback<Instance>
    return function(use, scope)
        const nextValue = use(nextBonus)
        if not nextValue then
            return nil
        end

        return scope:Block({
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 4),
            LayoutOrder = 10,

            [Children] = {
                scope:Icon_26px({
                    Size = UDim2.fromOffset(16, 16),
                    Icon = Images.Icons_26px.RightArrow,
                    ImageTransparency = 0.35
                }),
                scope:StyledTextLabel({
                    Size = UDim2.fromOffset(0, 22),
                    AutomaticSize = Enum.AutomaticSize.X,
                    Text = TopHUDChildren.formatBonus(nextValue),
                    TextSize = 22,
                    TextTransparency = 0.35,
                    StrokeTransparency = 0.35,
                    LayoutOrder = 1
                })
            }
        })
    end
end

return TopHUDChildren
