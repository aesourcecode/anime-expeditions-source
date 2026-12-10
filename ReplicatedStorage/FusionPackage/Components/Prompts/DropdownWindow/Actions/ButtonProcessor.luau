local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = PrimaryButton
}

export type Properties = PrimaryButton.Properties & {
    DisableIntro: boolean?,
    Constructor: ((scope: Fusion.Scope, props: any) -> GuiObject)?,
    OnCleanup: (() -> ())?,

    Actions: Fusion.UsedAs<{
        [number]: PrimaryButton.Properties & {
            DelayTime: Fusion.UsedAs<number>?,
            OnActivated: (() -> ())?
        }
    }>?
}
local DefaultProperties = {
    Size = UDim2.new(1, 0, 0, 48),
    TextSize = 22
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local start = os.clock()
    local osClock = scope:OsClock()
    local actions = scope:Fallback(props.Actions, {})

    return scope:ForPairs(actions, function(use, scope: typeof(scope), index: number, buttonProps)
        local props = Utils.merge(props, buttonProps)

        -- States
        local constructor = props.Constructor or Components.PrimaryButton
        local timeLeft = scope:Computed(function(use, scope: typeof(scope))
            local delayTime = use(props.DelayTime) or 0
            local osClock = use(osClock)
            return math.max(start + delayTime - osClock, 0)
        end)
        local isDisabled = scope:Computed(function(use, scope: typeof(scope))
            local timeLeft = use(timeLeft)
            return timeLeft > 0
        end)

        -- Styling
        local intro = if props.DisableIntro then 1 else scope:Intro(25, nil, (index - 1) * 0.025)

        return index,
            constructor(
                scope,
                Utils.merge(props, {
                    Text = scope:Computed(function(use, scope: typeof(scope))
                        local timeLeft = use(timeLeft)
                        if timeLeft > 0 then
                            return `{math.round(timeLeft * 10) / 10}s`
                        end
                        return use(props.Text)
                    end),
                    Disabled = scope:Or(isDisabled, props.Disabled),
                    LayoutOrder = index,

                    [OnEvent("Activated")] = function()
                        if props.OnActivated then
                            props.OnActivated()
                        end
                        if props.OnActionActivated then
                            props.OnActionActivated(index)
                        end
                        if props.OnCleanup then
                            props.OnCleanup()
                        end
                    end,

                    [Children] = {
                        props[Children],

                        scope:New "UIScale" {
                            Scale = intro
                        }
                    }
                })
            )
    end)
end
