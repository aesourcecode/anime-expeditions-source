local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local PartyTeamPreview = require(game.ReplicatedStorage.Shared.PartyTeamPreview)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    MemberCard = require(script.Parent.MemberCard)
}

export type Properties = {
    Player: Fusion.UsedAs<Player?>,
    MemberTeams: Fusion.UsedAs<{ [string]: PartyTeamPreview.Team }>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Resolve the same live team for character and player-label tooltips.
    local team = scope:Computed(function(use)
        local player = use(props.Player)
        if not player then
            return
        end

        if player == Players.LocalPlayer then
            local playerData = use(Dependencies.PlayerData)
            if not playerData then
                return
            end
            return PartyTeamPreview.Build(playerData, Dependencies.Information.MaxHotbarSlots)
        end

        local teams = use(props.MemberTeams) or {}
        return use(teams[tostring(player.UserId)])
    end)
    local viewport = scope:ViewportSize()
    local columns = scope:Computed(function(use)
        local size = use(viewport) or Vector2.new(1920, 1080)
        return if size.X / size.Y >= 1.45 then 6 else 3
    end)

    return scope:MemberCard({
        DisplayName = scope:Computed(function(use)
            local player = use(props.Player)
            return if player then player.DisplayName else ""
        end),
        Username = scope:Computed(function(use)
            local player = use(props.Player)
            return if player then player.Name else ""
        end),
        Team = team,
        Columns = columns
    })
end
