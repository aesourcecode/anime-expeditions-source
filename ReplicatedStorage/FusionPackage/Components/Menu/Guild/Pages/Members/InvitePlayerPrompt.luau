local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    TextPrompt = require(Package.Components.Prompts.Text)
}

type Properties = {
    GuildStates: GuildProcessor.State?,
    OnConfirm: (username: string) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    -- States
    local textInput = scope:Value("")

    scope:TextPrompt({
        Input = textInput,

        Title = "Invite Player",
        Icon = Images.Icons_26px.Friend,
        Text = "Who would you like to invite?",
        SubText = "Enter their username below",
        PlaceholderText = "Username",

        AcceptText = "Send Invite",
        OnAccept = function()
            props.OnConfirm(peek(textInput))
        end,
        OnCancel = function() end
    })
    return scope
end
