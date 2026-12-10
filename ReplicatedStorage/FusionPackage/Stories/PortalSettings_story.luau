local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PortalSettingsPrompt = require(Package.Components.Prompts.PortalSettings),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

const MOCK_PORTAL = {
    ["ArchetypeValues"] = {
        [1] = 0.007765362967618297
    },
    ["Archetypes"] = {
        [1] = 1
    },
    ["Asset"] = "SummerPortal",
    ["ElementValues"] = {
        [1] = 0.07228441485318764,
        [2] = 0.7415952004055314
    },
    ["Elements"] = {
        [1] = 7,
        [2] = 1
    },
    ["Losses"] = 0,
    ["MapIndex"] = 1,
    ["Modifiers"] = {
        [1] = 1,
        [2] = 5
    },
    ["ObtainedAt"] = 1787320294,
    ["Tier"] = 3
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local function init()
                scope:PortalSettingsPrompt({
                    Data = MOCK_PORTAL
                })
            end
            task.spawn(init)

            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 56),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = "Test",
                Parent = target,

                [OnEvent("Activated")] = function()
                    init()
                end
            })
            scope:TooltipController({})

            Actions.BindMockNode("PORTAL_SET_SETTING", function(portalName: string, key: string, value: any)
                Dependencies.ReconcileSet({ "Settings", "PortalSettings", portalName, key }, value)
            end)
        end)
    )

    return function()
        scope:doCleanup()
    end
end
