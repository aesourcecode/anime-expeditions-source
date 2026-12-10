local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    UnitTrialList = require(Package.Components.Menu.Quests.UnitTrialList),
    QuestCategory = require(Package.Components.Processors.QuestCategory)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local locked = scope:Value(true)
    local empty = scope:Value(false)
    local showNew = scope:Value(true)
    local newTrials = scope:Computed(function(use)
        return if use(showNew) then { IchigoResurrection = true } else {}
    end)
    local selection = scope:Value({})
    local status = scope:Computed(function(use)
        local selected = use(selection) or {}
        return if selected.TrialUnit then "Selected: " .. selected.TrialUnit else "Select a trial"
    end)
    local categoryStates = scope:QuestCategory({ Category = "Unit", Menu = true })
    local options = scope:Computed(function(use)
        if use(empty) then
            return {}
        end
        return {
            {
                TrialUnit = "IchigoResurrection",
                DisplayName = "Resurrection of the False Moonblade",
                ParentName = "Moon Blade",
                PortraitAsset = "IchigoVastoEquipment",
                FeaturedEquipment = "IchigoVastoEquipment",
                Ordinal = 2,
                Available = not use(locked),
                UnavailableMessage = if use(locked) then "Requires Moon Blade" else nil
            }
        }
    end)
    scope:Menu({
        Title = "Trials",
        Size = UDim2.fromOffset(1140, 680),
        Gradient = Colors.Gradients.Yellow,
        Parent = target,
        OnClose = function()
            scope:doCleanup()
        end,
        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 12),
            [Children] = {
                scope:PrimaryButton({
                    Size = UDim2.fromOffset(160, 40),
                    Text = "Toggle Locked",
                    TextSize = 18,
                    Gradient = Colors.Gradients.Grey,
                    [OnEvent("Activated")] = function()
                        locked:set(not Fusion.peek(locked))
                    end
                }),
                scope:PrimaryButton({
                    Size = UDim2.fromOffset(160, 40),
                    Text = "Toggle Empty",
                    TextSize = 18,
                    Gradient = Colors.Gradients.Grey,
                    LayoutOrder = 10,
                    [OnEvent("Activated")] = function()
                        empty:set(not Fusion.peek(empty))
                    end
                }),
                scope:PrimaryButton({
                    Size = UDim2.fromOffset(160, 40),
                    Text = "Toggle New",
                    TextSize = 18,
                    Gradient = Colors.Gradients.Grey,
                    LayoutOrder = 20,

                    [OnEvent("Activated")] = function()
                        showNew:set(not Fusion.peek(showNew))
                    end
                })
            }
        }),
        [Children] = {
            scope:UnitTrialList({
                Size = UDim2.fromScale(0.6, 1),
                CategoryStates = categoryStates,
                AdditionalTrials = options,
                NewTrials = newTrials,
                OnTrialViewed = function()
                    showNew:set(false)
                end,
                Gradient = Colors.Gradients.Yellow,
                Selection = selection
            }),
            scope:StyledTextLabel({
                Position = UDim2.fromScale(0.62, 0.5),
                Size = UDim2.fromScale(0.36, 0.3),
                Text = status,
                TextSize = 20,
                TextWrapped = true
            })
        }
    })
    return function()
        scope:doCleanup()
    end
end
