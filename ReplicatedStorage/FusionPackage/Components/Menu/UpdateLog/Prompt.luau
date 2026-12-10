local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    UpdateLog = require(Package.Components.Menu.UpdateLog)
}

type Properties = Prompt.Properties & {}
local DefaultProperties: Properties = {
    SinkInput = false
}

return function(parentScope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(parentScope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            return scope:UpdateLog({
                OnClose = function()
                    if props.OnClose then
                        props.OnClose()
                    end
                    promptScope:doCleanup()
                end
            })
        end
    }))
    return promptScope
end
