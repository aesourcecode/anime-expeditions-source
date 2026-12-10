local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local EventProcessor = require(Package.Components.Processors.Event)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    Stroke = require(Package.Components.Base.Stroke),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    Shine = require(Package.Components.Effects.Shine),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks)
}

type Properties = PrimaryButton.Properties & {
    Difficulty: Fusion.UsedAs<"Normal" | "Hard">?,
    EventStates: EventProcessor.State,

    OnRetry: () -> ()
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(280, 64),
    TextSize = 24
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local eventStates = props.EventStates
    local _rewards = scope:TKeyOf(eventStates.Info, { "Rewards" }, {})

    local osTime = scope:ServerTime()
    local resetInterval = scope:KeyOf(eventStates.Info, "ResetInterval")

    local isAvailable = scope:Computed(function(use)
        local eventInfo = use(eventStates.Info) or {}
        if eventInfo.IsAvailable then
            local playerData = use(Dependencies.PlayerData)
            local osTime = use(osTime)
            return eventInfo:IsAvailable(playerData, osTime)
        end
    end)
    local canRetry = scope:Computed(function(use)
        local eventInfo = use(eventStates.Info) or {}
        if eventInfo.CanRetry then
            local playerData = use(Dependencies.PlayerData)
            local osTime = use(osTime)
            return eventInfo:CanRetry(playerData, osTime)
        end
    end)

    local retryCost = scope:TKeyOf(eventStates.Info, { "RetryCost", 1 })
    local currency = scope:TKeyOf(retryCost, { "Asset" }, "Gold")
    local amount = scope:TKeyOf(retryCost, { "Amount" }, 1)

    -- Styling
    local _intro = scope:Intro(6)
    local gradient = eventStates.Gradient

    return {
        Play = scope:Computed(function(use, scope: typeof(scope))
            if use(canRetry) then
                return
            end

            return scope:PrimaryButton(Utils.merge(props, {
                Text = "Play Minigame",
                Gradient = gradient,
                Label = scope:Computed(function(use)
                    local resetInterval = use(resetInterval) or 0
                    local osTime = use(osTime)
                    local timeUntilReset = resetInterval - (osTime % resetInterval)
                    local formattedTime = Utils.formatTime(timeUntilReset, 2, "Short")
                    return `Resets in {formattedTime}`
                end),
                Disabled = scope:Not(isAvailable)
            }))
        end),
        Retry = scope:Computed(function(use, scope: typeof(scope))
            if not use(canRetry) then
                return
            end

            return scope:BuyButton(Utils.merge(props, {
                BuyText = "Retry",
                Currency = currency,
                Price = amount,
                Gradient = gradient,

                [OnEvent("Activated")] = props.OnRetry
            }))
        end)
    }
end
