local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Flipbook = require(Package.Components.Effects.Flipbook)
local Components = {
    Flipbook = require(Package.Components.Effects.Flipbook)
}

return function(scope: Fusion.Scope, props: Flipbook.Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local children = props[Children] or {}
    local scaleGoal = scope:Value(0)
    local scale = scope:Spring(scaleGoal, 12)

    props[Children] = children
    props.Framerate = 1 / 15
    props.ImageData = {
        Id = "rbxassetid://14152113700",
        Width = 1024,
        Height = 1024,
        CellSize = Vector2.new(256, 256),
        CellCount = 16
    }

    table.insert(
        scope,
        task.delay(props.Delay or 0, function()
            scaleGoal:set(1.25)
        end)
    )
    table.insert(
        children,
        scope:New "UIScale" {
            Scale = scale
        }
    )
    scope:Observer(props.StartTime):onBind(function()
        scale:setPosition(0)
    end)

    return scope:Flipbook(props)
end
