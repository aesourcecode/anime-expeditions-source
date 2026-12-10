local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local ClientDataMock = require(Package.ClientData.Mock)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require("./ui-labs")
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    StageInfo = require(Package.Components.Menu.StageInfo),
    TopHUD = require(Package.Components.HUD.Game.TopHUD),
    AssetTooltip = require(Package.Components.Tooltips.AssetTooltip),
    MapPreview = require(Package.Components.Menu.MapSelection.MapPreview),
    MapProcessor = require(Package.Components.Processors.Map),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Cases = {
    "Stage Info: Stage 2/3",
    "Stage Info: No Encounter",
    "Top HUD: Stage 2/3",
    "Top HUD: No Encounter",
    "Tooltip: No Run",
    "Tooltip: Act 1 Cleared",
    "Tooltip: Reward Pending",
    "Map Preview: Counts",
    "Map Preview: Wrong Stage",
    "Map Preview: No Run"
}

local Runs = {
    OneCleared = { Id = "story-run", Clears = { ["1"] = true }, ActivatedAt = 0 },
    Pending = { Id = "story-run", Clears = { ["1"] = true, ["2"] = true, ["3"] = true }, ActivatedAt = 0 }
}

local Encounter = {
    EncounterName = "4th Gate",
    EncounterStage = 2,
    EncounterStageCount = 3,
    EncounterEnemyTypes = {
        ["Boss 2"] = { ModelName = "Ulquiorra Transformed (Boss)", DisplayName = "Ulquiorra (Transformed)" }
    }
}

-- Game state for an Act 2 match, with or without the 4th Gate encounter.
local function getGameState(withEncounter: boolean)
    local gameState = {
        Parameters = {
            MapName = "HuecoMundo",
            ActName = "Act 2",
            Difficulty = "Hard",
            Gamemode = "FourthGate"
        },
        Wave = 12,
        MaxWave = 15,
        BaseHealth = 100,
        SessionTime = 125,
        SessionStats = {
            MatchesPlayed = 3,
            MatchesWon = 2
        }
    }
    if withEncounter then
        for key, value in Encounter do
            gameState[key] = value
        end
    end
    return gameState
end

local function getPlayerData(run: {}?)
    return {
        ItemData = {
            FourthGate = { Amount = 1 }
        },
        ItemActivations = {
            FourthGate = run
        }
    }
end

local story = {}
story.fusion = Fusion

story.controls = {
    Case = UILabs.Choose(Cases, 1)
}

story.story = function(props)
    local scope = scoped(Fusion, State, Components)
    local case = props.controls.Case

    -- Fixtures
    local run = if string.find(case, "Act 1 Cleared")
            or string.find(case, "Counts")
            or string.find(case, "Wrong Stage")
        then Runs.OneCleared
        elseif string.find(case, "Reward Pending") then Runs.Pending
        else nil
    Dependencies.GameState:set(getGameState(not string.find(case, "No Encounter")))
    ClientDataMock.Bind(scope, ClientData.Player, getPlayerData(run))
    ClientDataMock.Bind(scope, ClientData.Game, getGameState(not string.find(case, "No Encounter")))

    -- Cases
    if string.find(case, "Stage Info") then
        scope:New "ScreenGui" {
            ClipToDeviceSafeArea = false,
            ScreenInsets = Enum.ScreenInsets.None,
            Parent = props.target,

            [Children] = scope:StageInfo({})
        }
    elseif string.find(case, "Top HUD") then
        scope:TopHUD({
            Parent = props.target
        })
    elseif string.find(case, "Tooltip") then
        -- AssetTooltip returns a Computed, so it has to be placed as Children to render.
        scope:New "Frame" {
            Size = UDim2.fromOffset(360, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:AssetTooltip({
                AssetType = "Item",
                Asset = "FourthGate"
            })
        }
    else
        -- Next stage is Act 2; "Counts" previews Act 2 and the other cases preview Act 1.
        local actName = if string.find(case, "Counts") then "Act 2" else "Act 1"

        scope:MapPreview({
            Size = UDim2.fromOffset(640, 560),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            MapStates = scope:MapProcessor({
                MapName = "HuecoMundo",
                Gamemode = "FourthGate",
                ActName = actName,
                Difficulty = "Hard"
            }),
            Parent = props.target
        })
    end
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end

return story
