local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ViewAssetPrompt = require(Package.Components.Prompts.ViewAsset)
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local function createPrompt()
        scope:ViewAssetPrompt({
            Asset = "SummerPortal",
            Data = {
                Tier = 3,
                Stats = {
                    {
                        Type = 1,
                        Value = 1
                    }
                }
            }
        })
    end
    task.spawn(createPrompt)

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

    local inputContext = game.ServerScriptService.SharedSystems.InputSystem.ServerInputHandler.PlayContext
    for _, inputAction: InputAction in inputContext:GetChildren() do
        local inputName = inputAction.Name

        table.insert(
            scope,
            inputAction.Pressed:Connect(function()
                Actions[`{inputName}InputAction`](true)
            end)
        )
        table.insert(
            scope,
            inputAction.Released:Connect(function()
                Actions[`{inputName}InputAction`](false)
            end)
        )
    end

    return function()
        scope:doCleanup()
    end
end
