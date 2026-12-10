local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    QuestsRemake = require(script.Parent.QuestsRemake),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

return {
    fusion = Fusion,
    controls = {
        Category = UILabs.Choose({ "Daily", "Weekly", "Unit", "Expedition_Weekly" }, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                return scope:QuestsRemake({
                    SelectedCategory = use(props.controls.Category),
                    OnClose = function() end
                })
            end)
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
