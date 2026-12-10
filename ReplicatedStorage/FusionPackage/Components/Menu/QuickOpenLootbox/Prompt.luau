local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local ParentMenu = require(script.Parent)
local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    ParentMenu = require(script.Parent)
}

type Properties = Prompt.Properties & ParentMenu.Properties & {}
local DefaultProperties: Properties = {
    NextStackOrder = true
}

return function(parentScope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(parentScope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)

            return scope:ParentMenu(Utils.merge(props, {
                OnClose = function()
                    promptScope:doCleanup()

                    if props.OnClose then
                        props.OnClose()
                    end
                end
            }))
        end
    }))
    return promptScope
end
