local RunService = game:GetService("RunService")
local Fusion = require("@packages/Fusion")
local Timeline = require(script.Parent.Timeline)
local Children = Fusion.Children
local peek = Fusion.peek

export type Properties = {
    State: Fusion.UsedAs<{}?>,
    Now: (() -> number)?,
    OnBlackout: (({}) -> ())?,
    OnReveal: (({}) -> ())?,
    Parent: Instance?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion)
    local now = props.Now or function()
        return workspace:GetServerTimeNow()
    end
    local blackout = scope:Value(1)
    local flash = scope:Value(1)
    local visible = scope:Value(false)
    local attemptID = nil
    local heard = false
    local revealed = false
    local connection = nil

    local function disconnect()
        if connection then
            connection:Disconnect()
            connection = nil
        end
    end

    local function draw()
        local state = peek(props.State)
        local blackAlpha, flashAlpha, active = Timeline.Evaluate(state, now())
        blackout:set(blackAlpha)
        flash:set(flashAlpha)
        visible:set(active)
        if not active then
            disconnect()
        end
    end

    local function changed()
        disconnect()
        local state = peek(props.State)
        if not state or state.Phase == "AwaitingDefeat" or state.AttemptID ~= attemptID then
            attemptID = state and state.AttemptID
            heard = false
            revealed = false
        end
        if state and Timeline.IsFresh(state, now()) then
            if state.Phase == "Blackout" and not heard then
                heard = true
                if props.OnBlackout then
                    props.OnBlackout(state)
                end
            elseif (state.Phase == "Transforming" or state.Phase == "Reveal") and not revealed then
                revealed = true
                if props.OnReveal then
                    props.OnReveal(state)
                end
            end
        end
        draw()
        if peek(visible) then
            connection = RunService.Heartbeat:Connect(draw)
        end
    end

    table.insert(scope, disconnect)
    scope:Observer(props.State):onChange(changed)
    changed()

    return scope:New "Frame" {
        Name = "MoonbladeResurrection",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = visible,
        Active = false,
        Parent = props.Parent,
        [Children] = {
            scope:New "Frame" {
                Name = "Blackout",
                Size = UDim2.fromScale(1, 1),
                BorderSizePixel = 0,
                BackgroundColor3 = Color3.new(0, 0, 0),
                BackgroundTransparency = blackout,
                Active = false
            },
            scope:New "Frame" {
                Name = "Reveal",
                Size = UDim2.fromScale(1, 1),
                BorderSizePixel = 0,
                BackgroundColor3 = Color3.fromRGB(255, 238, 235),
                BackgroundTransparency = flash,
                Active = false
            }
        }
    }
end
