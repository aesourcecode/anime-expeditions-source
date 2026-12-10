local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu)
local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    Prompt = require(Package.Components.Base.Prompt),
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

export type Properties = Prompt.Properties & EntryMenu.Properties & {}
local DefaultProperties: Properties = {}

return function(parentScope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(parentScope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)
            local mapStates = scope:QueueDataProcessor(props.QueueData)

            return scope:EntryMenu(Utils.merge(props, {
                MapStates = mapStates,

                OnSelect = function(...)
                    if props.OnSelect then
                        props.OnSelect(...)
                    end
                    promptScope:doCleanup()
                end,
                OnClose = function()
                    if props.OnClose then
                        props.OnClose()
                    end
                    promptScope:doCleanup()
                end
            }))
        end
    }))
    return promptScope
end
