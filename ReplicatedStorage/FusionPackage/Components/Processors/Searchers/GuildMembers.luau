local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {}

type Properties = {
    GuildStates: GuildProcessor.State,
    Text: Fusion.UsedAs<string>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    return scope:Computed(function(use, scope: typeof(scope))
        local memberStates = use(guildStates.MemberStates)
        local text = use(props.Text) or ""

        if text ~= "" then
            local lowerText = string.lower(text)
            local output = {}

            for userId, states in memberStates do
                local username = use(states.Username)
                local displayName = use(states.DisplayName)

                local lowerUser = string.lower(username)
                local lowerDisplay = string.lower(displayName)

                if string.find(lowerUser, lowerText) or string.find(lowerDisplay, lowerText) then
                    output[userId] = states
                end
            end
            return output
        end
        return memberStates
    end)
end
