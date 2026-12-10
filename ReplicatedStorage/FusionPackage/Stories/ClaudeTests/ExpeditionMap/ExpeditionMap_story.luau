-- Expedition map / stage selector (DEV-165). Selecting: click stages to build a route
-- (clicking a picked stage undoes back to it). Active: the locked route with the current
-- stage. Buttons print instead of firing remotes.
local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local scoped = Fusion.scoped

local Fixture = require(script.Parent.Fixture)
local Components = {
    ExpeditionMap = require(Package.Components.Menu.ExpeditionMap)
}

return {
    fusion = Fusion,
    controls = {
        Run = UILabs.Choose({ "Selecting", "Active" }, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                local runName: Fusion.UsedAs<string> = props.controls.Run
                local run = Fixture.Runs[use(runName)]()

                return scope:ExpeditionMap({
                    Run = run,
                    OnClose = function()
                        print("[ExpeditionMap story] Back")
                    end,
                    OnConfirm = function(path: { number })
                        print("[ExpeditionMap story] Confirm path", table.concat(path, ", "))
                    end,
                    OnOpenPortal = function()
                        print("[ExpeditionMap story] Open portal")
                    end,
                    OnAbandon = function()
                        print("[ExpeditionMap story] Abandon")
                    end
                })
            end)
        }

        return function()
            scope:doCleanup()
        end
    end
}
