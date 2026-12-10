local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local PlayerSelectionPrompt = require(Package.Components.Prompts.PlayerSelection)
local Components = {
    PlayerSelectionPrompt = require(Package.Components.Prompts.PlayerSelection)
}

type Properties = PlayerSelectionPrompt.Properties & {
    OnInvite: (player: Player) -> ()
}
local DefaultProperties = {
    Title = "Invite Players",
    Icon = Images.Icons_26px.Friend
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    scope:PlayerSelectionPrompt(props)

    return scope
end
