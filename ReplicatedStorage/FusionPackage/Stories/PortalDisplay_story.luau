local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    PortalDisplay = require(Package.Components.Game.PortalDisplay)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            Dependencies.CreateMockPartyData()

            local portalCFrame = workspace.CurrentCamera.CFrame
                * CFrame.new(0, 0, -8)
                * CFrame.fromOrientation(0, math.pi, 0)
            local portalModel = game.ServerStorage.Assets.Portals.SummerPortal:Clone()
            portalModel:PivotTo(portalCFrame)
            portalModel.Parent = workspace.CurrentCamera
            table.insert(scope, portalModel)

            scope:PortalDisplay({
                Data = {
                    CFrame = portalCFrame,
                    QueueData = {
                        PortalData = {
                            Asset = "SummerPortal",
                            Tier = 5
                        }
                    },
                    StartTime = os.time(),
                    EndTime = os.time() + 30
                },
                Adornee = portalModel,
                Parent = target
            })
            scope:TooltipController({})
        end)
    )

    return function()
        scope:doCleanup()
    end
end
