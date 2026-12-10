local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require("./ui-labs")
local Components = {
    EntryMenu = require(Package.Components.Menu.MapSelection.EntryMenu)
}
local Cases = { "Act 1", "Act 2", "Act 3", "Reward Pending", "Inactive", "Completed" }

return {
    fusion = Fusion,
    controls = {
        Gate = UILabs.Choose(Cases, 2),
        Map = UILabs.Choose({ "HuecoMundo", "KarakuraTown" }, 1),
        Difficulty = UILabs.Choose({ "Normal", "Hard" }, 1)
    },
    story = function(props)
        local scope = Fusion.scoped(Fusion, State, Components)
        local saved = {}
        local initial = {
            SelectedGamemode = "Story",
            SelectedMap = props.controls.Map,
            SelectedAct = "Act 1",
            SelectedDifficulty = props.controls.Difficulty
        }
        for name, value in initial do
            local state = scope:GetState(name)
            saved[name] = { State = state, Value = Fusion.peek(state) }
            state:set(value)
        end

        local stage = table.find(Cases, props.controls.Gate)
        local active = stage <= 4
        local clears = {}
        for index = 1, math.min(stage - 1, 3) do
            clears[tostring(index)] = true
        end
        local run = if active then { Id = "preview", Clears = clears } else nil
        local screen = scope:New "ScreenGui" {
            Name = "FourthGateActSelectionPreview",
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            DisplayOrder = 100,
            Parent = props.target
        }
        scope:EntryMenu({
            Parent = screen,
            Gamemode = "Story",
            FourthGateStates = {
                Run = run,
                IsActive = active,
                NextStage = if stage <= 3 then stage else nil,
                ClearCount = math.min(stage - 1, 3)
            },
            OnSelect = function(queueData)
                screen:SetAttribute("SelectedQueue", game.HttpService:JSONEncode(queueData))
            end,
            OnClose = function()
                screen.Enabled = false
            end
        })
        return function()
            scope:doCleanup()
            for _, snapshot in saved do
                snapshot.State:set(snapshot.Value)
            end
        end
    end
}
