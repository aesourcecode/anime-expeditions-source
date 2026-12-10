local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local PartyTeamPreview = require(game.ReplicatedStorage.Shared.PartyTeamPreview)
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    MemberTooltip = require(script.Parent.MemberTooltip)
}

export type Properties = {
    Models: Fusion.UsedAs<{ [number]: Fusion.UsedAs<Model> }>,
    Players: Fusion.UsedAs<{ Player }>,
    MemberTeams: Fusion.UsedAs<{ [string]: PartyTeamPreview.Team }>?,
    Enabled: Fusion.UsedAs<boolean>?
}

local bodyParts = table.freeze({
    Head = true,
    Torso = true,
    UpperTorso = true,
    LowerTorso = true,
    ["Left Arm"] = true,
    ["Right Arm"] = true,
    ["Left Leg"] = true,
    ["Right Leg"] = true,
    LeftUpperArm = true,
    LeftLowerArm = true,
    LeftHand = true,
    RightUpperArm = true,
    RightLowerArm = true,
    RightHand = true,
    LeftUpperLeg = true,
    LeftLowerLeg = true,
    LeftFoot = true,
    RightUpperLeg = true,
    RightLowerLeg = true,
    RightFoot = true
})

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Register only while this party view is active.
    local context = RenderContext.get(scope)
    local enabled = scope:Computed(function(use)
        return use(props.Enabled) ~= false and (not context or use(context.Active))
    end)

    -- The shared tooltip controller constructs one card, on demand.
    local registrations = scope:ForPairs(props.Models, function(use, scope: typeof(scope), index, modelState)
        local model = use(modelState)
        local member = use(scope:KeyOf(props.Players, index))
        if not use(enabled) or not model or not member then
            return index
        end

        local function tooltip(tooltipScope: Fusion.Scope)
            return Components.MemberTooltip(tooltipScope, {
                Player = member,
                MemberTeams = props.MemberTeams
            })
        end

        -- Mirrored bodies are non-queryable by default. Expose only their body parts to
        -- the native raycast, leaving accessories and effects out.
        local targets = scope:ForValues(scope:ChildrenOf(model), function(use, scope: typeof(scope), part)
            if not part:IsA("BasePart") or not bodyParts[part.Name] then
                return
            end

            local originalCanQuery = part.CanQuery
            local wasHoverable = part:HasTag("Hoverable")
            local transparency = scope:PropertyOf(part, "Transparency")
            local localTransparency = scope:PropertyOf(part, "LocalTransparencyModifier")
            local visible = scope:Computed(function(use)
                return (use(transparency) or 1) < 1 and (use(localTransparency) or 1) < 1
            end)

            table.insert(
                scope,
                scope:Observer(visible):onBind(function()
                    part.CanQuery = peek(visible)
                end)
            )
            part:AddTag("Hoverable")

            -- Apply the native key without Hydrate taking ownership of the body.
            Keys.Tooltip:apply(scope, tooltip, part)
            table.insert(scope, function()
                if not wasHoverable then
                    part:RemoveTag("Hoverable")
                end
                part.CanQuery = originalCanQuery
            end)
            return part
        end)
        table.insert(scope, scope:Observer(targets):onBind(function() end))
        return index, model
    end)
    table.insert(scope, scope:Observer(registrations):onBind(function() end))
end
