local CollectionService = game:GetService("CollectionService")

local Fusion = require("@packages/Fusion")
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek
local innerScope = Fusion.innerScope

return function(scope: Fusion.Scope, tagName: Fusion.UsedAs<string?>)
    local output = scope:Value({})
    local tagScope

    local function updateTagName()
        local tagName = peek(tagName)

        if tagScope then
            tagScope:doCleanup()
            tagScope = nil
        end

        if type(tagName) == "string" then
            tagScope = innerScope(scope, Fusion)

            local function updateOutput()
                output:set(CollectionService:GetTagged(tagName))
            end
            table.insert(tagScope, CollectionService:GetInstanceAddedSignal(tagName):Connect(updateOutput))
            table.insert(tagScope, CollectionService:GetInstanceRemovedSignal(tagName):Connect(updateOutput))
            updateOutput()
        else
            output:set({})
        end
    end
    if xtypeof(tagName) == "State" then
        table.insert(scope, scope:Observer(tagName):onBind(updateTagName))
    else
        updateTagName()
    end

    return output
end
