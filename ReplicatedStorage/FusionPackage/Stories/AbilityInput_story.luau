local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TopHUD = require(Package.Components.HUD.Game.TopHUD),
    RightHUD = require(Package.Components.HUD.Game.RightHUD),
    IntermissionDisplay = require(Package.Components.HUD.Game.TopHUD.IntermissionDisplay),
    LeftHUD = require(Package.Components.HUD.LeftHUD),
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    AbilityInput = require(Package.Components.Game.AbilityInput),
    PlacementControls = require(Package.Components.Game.PlacementControls),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local sendMessage = scope:GetSignal("SendMessage")
    Dependencies.CreateMockGame(scope)
    Dependencies.CreateMockGameUnit(scope, "Ichiraku", function(model, data)
        Shared.AbilityInput:set({
            InputType = "FreePlacement",
            Title = "Free Placement",
            Description = "Select empty location to place!",
            GameUnitID = data.ID,
            UnitData = data,
            EndTime = 10
        })
    end)

    table.insert(
        scope,
        task.spawn(function()
            scope:PlacementControls({})
            scope:TopHUD({
                Parent = target
            })
            scope:RightHUD({
                Parent = target
            })
            scope:BottomHUD({
                Parent = target
            })
            scope:LeftHUD({
                Parent = target
            })
            scope:TooltipController({})

            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Parent = target,

                [Children] = {
                    scope:AbilityInput({
                        Parameters = Shared.AbilityInput,
                        OnInput = print,
                        OnCancel = print
                    })
                }
            }

            table.insert(
                scope,
                task.spawn(function()
                    for i = 1, 5 do
                        sendMessage:Fire("+100", { Type = "Yen" })
                        task.wait(0.5)
                    end
                end)
            )
        end)
    )

    return function()
        scope:doCleanup()
    end
end
