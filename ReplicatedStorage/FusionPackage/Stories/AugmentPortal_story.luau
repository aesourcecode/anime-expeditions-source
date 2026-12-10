local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    AugmentPortalPrompt = require(Package.Components.Prompts.AugmentPortal),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

const MOCK_PORTALS = {
    {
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
    },
    {
        ["ArchetypeValues"] = {
            [1] = 0.4797646309114884
        },
        ["Archetypes"] = {
            [1] = 2
        },
        ["Asset"] = "SummerPortal",
        ["ElementValues"] = {
            [1] = 0.03498052830748213,
            [2] = 0.2442297200777972
        },
        ["Elements"] = {
            [1] = 3,
            [2] = 1
        },
        ["Losses"] = 0,
        ["MapIndex"] = 1,
        ["Modifiers"] = {
            [1] = 5,
            [2] = 2
        },
        ["ObtainedAt"] = 1787320294,
        ["Tier"] = 3
    },
    {
        ["ArchetypeValues"] = {
            [1] = 0.9889976888226103
        },
        ["Archetypes"] = {
            [1] = 2
        },
        ["Asset"] = "SummerPortal",
        ["ElementValues"] = {
            [1] = 0.4468935177936648,
            [2] = 0.6334977434182263
        },
        ["Elements"] = {
            [1] = 1,
            [2] = 3
        },
        ["Losses"] = 0,
        ["MapIndex"] = 1,
        ["Modifiers"] = {
            [1] = 3,
            [2] = 2
        },
        ["ObtainedAt"] = 1787320294,
        ["Tier"] = 3
    }
}

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    table.insert(
        scope,
        task.spawn(function()
            local function init()
                local _result = scope:Value()

                scope:AugmentPortalPrompt({
                    Data = MOCK_PORTALS[1]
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
        end)
    )

    return function()
        scope:doCleanup()
    end
end
