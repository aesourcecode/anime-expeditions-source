local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PortalSelectionPrompt = require(Package.Components.Game.PortalSelectionPrompt),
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

    local gameTime = scope:Value(0)
    local isFastModeEnabled = scope:Value(false)

    table.insert(
        scope,
        task.spawn(function()
            local function promptSelection()
                local result = scope:Value()

                scope:PortalSelectionPrompt({
                    Portals = MOCK_PORTALS,
                    Result = result,
                    FastMode = isFastModeEnabled,
                    EndTime = peek(gameTime) + 10,

                    OnResponse = function(response)
                        task.delay(0, function()
                            result:set(response)
                        end)
                    end
                })
            end
            task.spawn(promptSelection)

            table.insert(
                scope,
                task.spawn(function()
                    while true do
                        task.wait(1)
                        gameTime:set(peek(gameTime) + 1)
                    end
                end)
            )

            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 56),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = "Test Cards",
                Parent = target,

                [OnEvent("Activated")] = function()
                    promptSelection()
                end
            })
            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 56),
                Position = UDim2.fromScale(0.5, 0.6),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local isFastModeEnabled = use(isFastModeEnabled)
                    return `Fast Mode: {isFastModeEnabled}`
                end),
                Parent = target,

                [OnEvent("Activated")] = function()
                    isFastModeEnabled:set(not peek(isFastModeEnabled))
                end
            })
        end)
    )

    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
