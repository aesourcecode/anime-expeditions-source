local RunService = game:GetService("RunService")
local Fusion = require("@packages/Fusion")
local Timeline = require(script.Parent.Timeline)
local Children = Fusion.Children
local peek = Fusion.peek

export type Properties = {
    State: Fusion.UsedAs<{}?>,
    SlotIndex: number,
    OwnerUserId: number?,
    Now: (() -> number)?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion)
    local now = props.Now or function()
        return workspace:GetServerTimeNow()
    end
    local opacity = scope:Value(1)
    local fillOpacity = scope:Value(1)
    local pulseStartedAt = nil
    local connection = nil

    local function disconnect()
        if connection then
            connection:Disconnect()
            connection = nil
        end
    end

    local function clear()
        disconnect()
        opacity:set(1)
        fillOpacity:set(1)
        pulseStartedAt = nil
    end

    local function draw()
        local elapsed = now() - (pulseStartedAt or 0)
        local progress = math.clamp(elapsed / 0.55, 0, 1)
        opacity:set(progress)
        fillOpacity:set(0.76 + 0.24 * progress)
        if progress >= 1 then
            disconnect()
        end
    end

    local function changed()
        local state = peek(props.State)
        if not state or state.Phase == "AwaitingDefeat" or state.Phase == "Failed" then
            clear()
            return
        end
        if
            state.Phase ~= "Transforming"
            or state.SlotIndex ~= props.SlotIndex
            or props.OwnerUserId == nil
            or state.OwnerUserId ~= props.OwnerUserId
            or not Timeline.IsFresh(state, now())
        then
            return
        end
        disconnect()
        pulseStartedAt = state.StartedAt
        draw()
        connection = RunService.Heartbeat:Connect(draw)
    end

    table.insert(scope, clear)
    scope:Observer(props.State):onChange(changed)
    changed()

    return scope:New "Frame" {
        Name = "ResurrectionPulse",
        Size = UDim2.fromScale(1, 1),
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.fromRGB(255, 235, 230),
        BackgroundTransparency = fillOpacity,
        Active = false,
        ZIndex = 110,
        [Children] = {
            scope:New "UICorner" { CornerRadius = UDim.new(0.1, 0) },
            scope:New "UIStroke" {
                Color = Color3.fromRGB(232, 40, 57),
                Thickness = 3,
                Transparency = opacity
            }
        }
    }
end
