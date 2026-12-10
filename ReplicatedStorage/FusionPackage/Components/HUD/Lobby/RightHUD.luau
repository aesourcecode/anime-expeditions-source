local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    MenuButton = require(Package.Components.Base.Button.MenuButton),
    PinnedObjectives = require(Package.Components.HUD.PinnedObjectives),
    EventProcessor = require(Package.Components.Processors.Event),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local preferredInput = scope:PreferredInput()
    local halloweenStates = scope:EventProcessor({
        EventId = "HalloweenEvent"
    })
    local tutorialStep = scope:TutorialStep()

    local menuButtons = scope:Computed(function(use, scope: typeof(scope))
        if not use(Shared.IsInGame) then
            local tutorialStep = use(tutorialStep)
            local menus = if use(halloweenStates.IsActive)
                then { "Battlepass", "HalloweenBattlepass", "Guild", "Profile", "Calendar" }
                else { "Battlepass", "Guild", "Profile", "Calendar" }
            local output = {}

            for _, menu in menus do
                if TutorialHUD.IsRevealed(tutorialStep, menu) then
                    table.insert(output, menu)
                end
            end
            return output
        end
        return {}
    end)

    return scope:Block({
        Size = UDim2.fromScale(0, 1),
        AutomaticSize = Enum.AutomaticSize.X,
        Position = UDim2.fromScale(1, 1),
        AnchorPoint = Vector2.new(1, 1),
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 24),
        Parent = props.Parent,

        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 120)
            },
            MenuButtons = scope:Block({
                Size = UDim2.fromOffset(240 + 8, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Right,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    scope:New "UIPadding" {
                        PaddingRight = UDim.new(0, 16),
                        PaddingBottom = scope:Switch(preferredInput)({
                            [Enum.PreferredInput.Touch] = UDim.new(0, 180),
                            Default = UDim.new()
                        })
                    },
                    PinnedObjectives = scope:Sizeless({
                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                            if use(Shared.IsInGame) then
                                return
                            end

                            return scope:PinnedObjectives({
                                Name = "PinnedObjectives",
                                -- Beside the menu buttons, or at the edge while the
                                -- tutorial hides them.
                                Position = scope:Computed(function(use)
                                    return UDim2.new(1, if #use(menuButtons) > 0 then -118 else 0, 0.5, 0)
                                end),
                                AnchorPoint = Vector2.new(1, 0.5),
                                HorizontalAlignment = Enum.HorizontalAlignment.Right
                            })
                        end)
                    }),
                    scope:ForPairs(menuButtons, function(use, scope: typeof(scope), index: number, menu: string)
                        return index,
                            scope:MenuButton({
                                Menu = menu,
                                LayoutOrder = index,

                                OnActivated = function()
                                    if menu == "Summon" then
                                        Actions.TeleportToArea(menu)
                                    elseif menu == "HalloweenBattlepass" then
                                        Actions.ViewEvents("HalloweenEvent", "Battlepass")
                                    else
                                        Actions.ToggleMenu(menu)
                                    end
                                end
                            })
                    end)
                }
            })
        }
    })
end
