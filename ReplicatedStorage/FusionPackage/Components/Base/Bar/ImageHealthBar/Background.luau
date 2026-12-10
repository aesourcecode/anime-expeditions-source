local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Image = require(Package.Components.Base.Image)
local Components = {
    Image = require(Package.Components.Base.Image)
}
type Properties = Image.Properties & {
    Value: Fusion.UsedAs<number>?,
    Detailed: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(240, 24),
    BackgroundTransparency = 1,
    Image = "rbxassetid://103680021546783",
    ImageColor3 = Colors.LightGray,
    ImageRectSize = Vector2.new(960, 96),
    ScaleType = Enum.ScaleType.Fit,
    Value = 1
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Decrease visual
    local decreaseValue = scope:Value(peek(props.Value) or 0)
    local oldValue = peek(props.Value) or 0

    local isVisible = scope:Value(false)
    local delayThread

    scope:Observer(props.Value):onChange(function()
        local newValue = peek(props.Value) or 0
        local change = newValue - oldValue

        if change < 0 then
            isVisible:set(true)

            if delayThread then
                pcall(task.cancel, delayThread)
                delayThread = nil
            end

            decreaseValue:set(peek(props.Value))
            delayThread = task.delay(1, function()
                isVisible:set(false)
                delayThread = nil
            end)
        else
            decreaseValue:set(newValue)
            isVisible:set(false)
        end
        oldValue = newValue
    end)

    table.insert(scope, function()
        if delayThread then
            pcall(task.cancel, delayThread)
            delayThread = nil
        end
    end)

    return scope:Image(Utils.merge(props, {
        ImageColor3 = scope:Computed(function(use, scope: typeof(scope))
            if use(isVisible) and use(props.Detailed) then
                return use(props.ImageColor3)
            end
            return Colors.Black
        end),

        [Children] = {
            props[Children],

            Decrease = scope:Computed(function(use, scope: typeof(scope))
                if use(props.Detailed) and use(isVisible) then
                    return scope:New "UIGradient" {
                        Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0, Colors.White),
                            ColorSequenceKeypoint.new(0.999, Colors.White),
                            ColorSequenceKeypoint.new(1, Colors.Black)
                        }),
                        Offset = scope:Spring(
                            scope:Computed(function(use, scope: typeof(scope))
                                local value = use(decreaseValue) or 0
                                return Vector2.new(math.clamp(value - 1, -1, 0), 0)
                            end),
                            12
                        )
                    }
                end
            end)
        }
    }))
end
