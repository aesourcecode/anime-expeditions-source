local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    EvolutionCutscenePrompt = require(Package.Components.Prompts.EvolutionCutscene)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local function createPrompt()
        scope:EvolutionCutscenePrompt({
            InitialData = {
                Asset = "Sabo"
            },
            ResultData = {
                Asset = "HinataEVO"
            }
        })
    end
    task.delay(0.1, createPrompt)

    scope:TooltipController({})

    scope:New "Frame" {
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.new(0, 16, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:New "UIListLayout" {
                Padding = UDim.new(0, 4),
                VerticalAlignment = Enum.VerticalAlignment.Center,
                SortOrder = Enum.SortOrder.LayoutOrder
            },
            scope:PrimaryButton({
                Size = UDim2.fromOffset(160, 48),
                Text = "Test",

                [OnEvent("Activated")] = function()
                    task.spawn(createPrompt)
                end
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end
