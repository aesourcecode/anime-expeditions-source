local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember)
local Components = {
    ActionPrompt = require(Package.Components.Prompts.Actions),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation)
}

type Properties = {
    LocalMemberStates: GuildMemberProcessor.State?,
    MemberStates: GuildMemberProcessor.State?,
    OnRoleChange: (role: string) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local localMemberStates = props.LocalMemberStates
    local memberStates = props.MemberStates

    local function promptConfirmation(role: string, promotion: boolean)
        local action = if promotion then "Promote" else "Demote"

        scope:ConfirmationPrompt({
            Title = `{action} Confirmation`,
            Text = scope:Computed(function(use, scope: typeof(scope))
                local username = use(memberStates.Username)
                return `Are you sure you would like to {string.lower(action)} `
                    .. `{Utils.weight(username, "ExtraBold")} to {role}?`
            end),
            SubText = scope:Computed(function(use, scope: typeof(scope))
                local oldRole = use(memberStates.Role)
                return `({oldRole} -> {role})`
            end),
            DelayTime = 1,
            AcceptText = "Confirm",
            OnAccept = function()
                props.OnRoleChange(role)
            end,
            OnCancel = function() end
        })
    end

    -- States
    local _textInput = scope:Value("")
    local actions = scope:Computed(function(use, scope: typeof(scope))
        local localRoleIndex = use(localMemberStates.RoleIndex) or 1
        local orderedRoles = use(memberStates.OrderedRoles) or {}
        local roleIndex = use(memberStates.RoleIndex) or 1
        local isOwner = use(localMemberStates.IsOwner)
        local output = {}

        if roleIndex < #orderedRoles then
            local nextRole = orderedRoles[roleIndex + 1]
            local isNextOwner = nextRole == "Owner"
            local icon = if isNextOwner then Images.Icons_26px.Crown else Images.Icons_26px.Upgrade
            local color = if isNextOwner then Colors.AnniversaryBlue else Colors.Green

            table.insert(output, {
                Text = `Promote to {nextRole}`,
                Icon = icon,
                Color = color,
                Disabled = not isOwner and localRoleIndex <= roleIndex + 1,
                DelayTime = 3,
                OnActivated = function()
                    promptConfirmation(nextRole, true)
                end
            })
        end
        if roleIndex > 1 then
            local previousRole = orderedRoles[roleIndex - 1]
            table.insert(output, {
                Text = `Demote to {previousRole}`,
                Icon = Images.Icons_26px.Upgrade,
                IconMirrorYAxis = true,
                Color = Colors.Red,
                Disabled = localRoleIndex <= roleIndex,
                OnActivated = function()
                    promptConfirmation(previousRole, false)
                end
            })
        end
        return output
    end)

    scope:ActionPrompt({
        Size = UDim2.fromOffset(640, 0),
        Title = "Manage Role",
        Icon = Images.Icons_26px.Settings,
        Text = scope:Computed(function(use, scope: typeof(scope))
            local username = use(memberStates.Username)
            return `What role would you like to give to {Utils.weight(username, "ExtraBold")}?`
        end),
        SubText = scope:Computed(function(use, scope: typeof(scope))
            local role = use(memberStates.Role)
            return `(Current Role: {role})`
        end),
        Actions = actions
    })
    return scope
end
