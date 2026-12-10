local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {}

type Properties = {
    Players: Fusion.UsedAs<{ Player }>,
    Text: Fusion.UsedAs<string>,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:Computed(function(use, scope: typeof(scope))
        local players = use(props.Players) or {}
        local text = use(props.Text) or ""

        if text ~= "" then
            local lowerText = string.lower(text)
            local output = {}

            for _, player: Player in players do
                local username = string.lower(player.Name)
                local displayName = string.lower(player.DisplayName)

                local isSearched = string.find(username, lowerText) or string.find(displayName, lowerText)
                if isSearched then
                    table.insert(output, player)
                end
            end
            return output
        end
        return players
    end)
end
