--[[

ForgeQueueChildren

Builds the Soul Furnace forge queue's optional child callbacks. The active forge returns a
record of its item and details, and the queued row returns one block. Each returns nil
while its child is hidden and constructs from the computed scope it is given, so Fusion
cleans the child up when it hides again.

--]]

const Fusion = require("@packages/Fusion")
const Children = Fusion.Children

type Callback<T> = (use: Fusion.Use, scope: any) -> T?
type RenderItem = (scope: any, jobId: number, isActive: boolean, progress: Fusion.UsedAs<number>?) -> Instance

export type ActiveStates = {
    ActiveRecipe: Fusion.UsedAs<string?>,
    EndsIn: Fusion.UsedAs<number?>,
    ForgeDuration: Fusion.UsedAs<number?>,
    ForgeId: Fusion.UsedAs<number?>,
    Furnace: { Recipes: Fusion.UsedAs<{ [string]: any }> },
    Gradient: ColorSequence,
    Intro: Fusion.UsedAs<number>
}

const ForgeQueueChildren = {}

-- The job being forged shows its item, name and remaining time.
function ForgeQueueChildren.active(
    states: ActiveStates,
    renderItem: RenderItem
): Callback<{ Details: Instance, Item: Instance }>
    assert(type(states) == "table")
    assert(type(renderItem) == "function")

    return function(use, scope)
        const id = use(states.ForgeId)
        if not id then
            return nil
        end

        const progress = scope:ForgeProgress(states.EndsIn, states.ForgeDuration)
        const recipe = scope:Computed(function(use)
            return use(states.Furnace.Recipes)[use(states.ActiveRecipe)]
        end)
        const assetStates = scope:AssetInfoProcessor(scope:KeyOf(recipe, "Asset"))

        return {
            Item = renderItem(scope, id, true, progress),
            Details = scope:Block({
                VerticalAlignment = Enum.VerticalAlignment.Center,
                LayoutOrder = 1,

                [Children] = {
                    Name = scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 16),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = scope:Computed(function(use)
                            return use(assetStates.DisplayName) or (use(recipe) or {}).Name or ""
                        end),
                        TextSize = 16,
                        TextTransparency = scope:Lerp(1, 0, states.Intro),
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                        TextXAlignment = Enum.TextXAlignment.Left
                    }),
                    Timer = scope:StyledTextLabel({
                        Size = UDim2.fromOffset(0, 20),
                        AutomaticSize = Enum.AutomaticSize.X,
                        Text = scope:Computed(function(use)
                            const seconds = use(states.EndsIn) or 0
                            return string.format("%d:%02d", seconds // 60, seconds % 60)
                        end),
                        TextSize = 20,
                        TextGradient = states.Gradient,
                        TextTransparency = scope:Lerp(1, 0, states.Intro),
                        TextXAlignment = Enum.TextXAlignment.Left,
                        LayoutOrder = 10
                    })
                }
            })
        }
    end
end

-- Queued jobs line up after the active one, rebuilding whenever the queue changes.
function ForgeQueueChildren.queued(queuedIds: Fusion.UsedAs<{ number }>, renderItem: RenderItem): Callback<Instance>
    assert(type(renderItem) == "function")

    return function(use, scope)
        if #use(queuedIds) == 0 then
            return nil
        end

        return scope:Block({
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 4),
            LayoutOrder = 10,

            [Children] = scope:ForValues(queuedIds, function(use, scope: any, jobId: number)
                return renderItem(scope, jobId, false)
            end)
        })
    end
end

return ForgeQueueChildren
