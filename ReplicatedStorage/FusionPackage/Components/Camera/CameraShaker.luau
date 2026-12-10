local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local CameraShaker = Dependencies.CameraShaker
local Components = {}

export type Properties = {
    RenderPriority: Enum.RenderPriority?,
    Output: Fusion.Value<CFrame>
}
local DefaultProperties: Properties = {
    RenderPriority = Enum.RenderPriority.Camera.Value + 20
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local cameraShaker = CameraShaker.new(props.RenderPriority, function(newOffset: CFrame)
        local currentCFrame = peek(props.Output)
        props.Output:set(currentCFrame * newOffset)
    end)
    cameraShaker:Start()

    table.insert(scope, function()
        cameraShaker:Stop()
    end)

    return cameraShaker
end
