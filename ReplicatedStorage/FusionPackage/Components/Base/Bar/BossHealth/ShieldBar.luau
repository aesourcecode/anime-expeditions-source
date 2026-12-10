local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Sparkle = require(Package.Components.Effects.Flipbook.Sparkle)
}
local Parameters = {
    ShieldImage = "rbxassetid://134972281307212"
}

type Properties = {
    Shield: Fusion.UsedAs<number>,
    ShieldColor: Fusion.UsedAs<Color3>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local spring = scope:Spring(scope:Value(0), 15)
    local lastShield = peek(props.Shield) or 0
    local component = scope:Value()
    local effectScope: typeof(scope)

    local hasShield = scope:Computed(function(use, scope: typeof(scope))
        local shield = use(props.Shield) or 0
        return shield > 0
    end)

    table.insert(
        scope,
        scope:Observer(props.Shield):onChange(function()
            local newShield = peek(props.Shield) or 0
            if newShield > lastShield then
                spring:setPosition(1)
            else
                spring:setPosition(-1)
            end
            lastShield = newShield
        end)
    )
    table.insert(
        scope,
        scope:Observer(hasShield):onChange(function()
            if not peek(hasShield) then
                if effectScope then
                    effectScope:doCleanup()
                end

                effectScope = innerScope(scope, Fusion, State, Components)

                local intro = effectScope:Intro(8)
                effectScope:New "Frame" {
                    Size = effectScope:Lerp(UDim2.fromScale(1, 1), UDim2.new(1, 24, 1, 24), intro),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = props.ShieldColor,
                    BackgroundTransparency = intro,
                    Parent = component,

                    [Children] = effectScope:New "UICorner" {
                        CornerRadius = UDim.new(1, 0)
                    }
                }
                table.insert(
                    effectScope,
                    task.delay(0.75, function()
                        effectScope:doCleanup()
                        effectScope = nil
                    end)
                )
            end
        end)
    )

    return component:set(scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = props.ShieldColor,
        BackgroundTransparency = scope:Switch(hasShield)({
            [false] = 1,
            [true] = 0
        }),
        ZIndex = props.ZIndex,

        [Children] = scope:New "UICorner" {
            CornerRadius = UDim.new(1, 0)
        }
    })
end
