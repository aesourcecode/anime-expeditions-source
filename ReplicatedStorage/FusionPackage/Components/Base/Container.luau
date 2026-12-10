local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local xtypeof = require("@packages/Fusion").xtypeof
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {}

export type Properties = {
    Content: Fusion.Child?,
    HasContent: Fusion.Value<boolean>?,
    Constructor: ((scope: Fusion.Scope, content: Fusion.Child) -> Fusion.Child)?
}

local function deepUse(use, input: any)
    if xtypeof(input) == "State" then
        repeat
            input = use(input)
        until xtypeof(input) ~= "State"
    end
    return input
end

local function hasGuiObject(use, input: {} | GuiObject): boolean
    local input = deepUse(use, input)
    local inputType = typeof(input)

    if inputType == "Instance" and input:IsA("GuiObject") then
        return true
    end
    if inputType == "table" then
        for _, value in input do
            if hasGuiObject(use, value) then
                return true
            end
        end
    end
    return false
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local content = props.Content
    local hasContent = scope:Computed(function(use, scope: typeof(scope))
        return hasGuiObject(use, content)
    end)

    local component = scope:Computed(function(use, scope: typeof(scope))
        local hasContent = use(hasContent)
        local constructor = use(props.Constructor)
        if hasContent and constructor then
            return constructor(scope, content)
        end
    end)

    if props.HasContent then
        scope:Observer(component):onBind(function()
            local component = peek(component)
            props.HasContent:set(component ~= nil)
        end)
    end
    return component
end
