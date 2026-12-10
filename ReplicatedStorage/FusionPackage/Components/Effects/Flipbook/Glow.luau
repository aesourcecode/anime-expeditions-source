local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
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

    local gradient = scope:Computed(function(use, scope: typeof(scope))
        local imageColor3 = use(props.ImageColor3) or Colors.White
        local h, s, v = imageColor3:ToHSV()
        return ColorSequence.new(Color3.fromHSV(h, 1, v))
    end)

    props[Children] = children
    props.ImageTransparency = scope:Lerp(-1, 1, scale)
    props.Gradient = props.Gradient or gradient
    -- The spring fades this single-cell glow out within one second.
    props.Framerate = 1
    props.ImageData = {
        Id = Images.SoftGlow,
        Width = 320,
        Height = 320,
        CellSize = Vector2.new(320, 320),
        CellCount = 1,
        CellStart = 0
    }

    table.insert(
        scope,
        task.delay(props.Delay or 0, function()
            scaleGoal:set(1)
        end)
    )
    table.insert(
        children,
        scope:New "UIScale" {
            Scale = scope:Lerp(0, 2.5, scale)
        }
    )
    scope:Observer(props.StartTime):onBind(function()
        scale:setPosition(0)
    end)

    return scope:Flipbook(props)
end
