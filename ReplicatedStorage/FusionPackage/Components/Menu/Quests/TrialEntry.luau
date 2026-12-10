local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local TrialEntryOptions = require(script.Parent.TrialEntryOptions)
local TrialOptions = require(script.Parent.TrialOptions)
local Components = {
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}

export type Properties = {
    TrialUnit: Fusion.UsedAs<string>,
    Options: Fusion.UsedAs<{ TrialOptions.Option }>?,
    MapStates: any?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnEnter: (TrialOptions.Option) -> (),
    OnClose: (() -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local selection = props.TrialUnit
    local gradient = props.Gradient or Colors.Gradients.Yellow

    local candidateOptions = props.Options or TrialEntryOptions(scope, props.TrialUnit)

    -- Each grid entry owns its preview; never fall back to a sibling trial.
    local options = scope:Computed(function(use)
        local trialUnit = use(selection)
        for _, option in use(candidateOptions) do
            if option.TrialUnit == trialUnit then
                return { option }
            end
        end
        return {}
    end)
    local selectedOption = scope:KeyOf(options, 1)
    local selectedTrialUnit = scope:KeyOf(selectedOption, "TrialUnit")
    local queueData = {
        Gamemode = scope:TKeyOf(selectedOption, { "Gamemode" }, "Trial"),
        TrialUnit = selectedTrialUnit
    }
    local baseMapStates = props.MapStates or scope:QueueDataProcessor(queueData)
    local isAvailable = scope:Computed(function(use)
        local option = use(selectedOption)
        return option ~= nil and option.Available ~= false
    end)
    local mapStates = Utils.merge(baseMapStates, {
        Label = scope:KeyOf(selectedOption, "DisplayName"),
        EntryAllowed = scope:And(baseMapStates.EntryAllowed, isAvailable),
        Unlocked = scope:And(baseMapStates.Unlocked, isAvailable)
    })

    return scope:EntryMenu(Utils.merge(props, {
        MapStates = mapStates,
        QueueData = nil,
        Gradient = gradient,
        Rewards = props.Rewards
            or scope:Computed(function(use)
                local rewards = table.clone(use(baseMapStates.Rewards) or {})
                local info = use(Dependencies.Quests):GetQuestInfo("Unit", use(selectedTrialUnit)) or {}
                for _, reward in info.Rewards or {} do
                    table.insert(rewards, reward)
                end
                return rewards
            end),
        HideActs = true,
        OnSelect = function()
            local option = peek(selectedOption)
            if not option or not peek(mapStates.EntryAllowed) then
                return
            end
            props.OnEnter(option)
        end
    }))
end
