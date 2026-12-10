-- 5.0 Duckiez on Ricky's player, in steps so the live toast can be screenshotted: Start
-- -> Pickup -> Checks -> End. Start adds a temporary "RubberDuckies" folder with
-- placeholder ducks to the LOADED map instance (runtime only, never the map asset). End
-- destroys it, ends the match and restores Ricky's data. StartReal -> NearReal ->
-- PickupReal -> End uses the real placed ducks on Hollow Desert instead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any

const MAP_NAME = "SchoolGrounds"
const REAL_MAP_NAME = "HuecoMundo"

local Steps = {}
local state: any = {}

local function getRoot(H: any): BasePart?
    local character = H.GetPlayer().Character
    return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function makeDuck(name: string, position: Vector3, parent: Instance)
    local duck = Instance.new("Part")
    duck.Name = name
    duck.Size = Vector3.new(1.5, 1.5, 1.5)
    duck.Shape = Enum.PartType.Ball
    duck.Color = Color3.fromRGB(255, 214, 10)
    duck.Anchored = true
    duck.CanCollide = false
    duck.Position = position
    duck.Parent = parent
    return duck
end

-- The character can move after Start (spawn into the map), so place the test ducks around
-- it again before each pickup.
local function placeAroundCharacter(H: any)
    local root = getRoot(H)
    if not root then
        return
    end
    state.Near1.Position = root.Position + Vector3.new(0, 0, 4)
    state.Far.Position = root.Position + Vector3.new(0, 0, 200)
    state.Near3.Position = root.Position + Vector3.new(4, 0, 0)
    state.Bogus.Position = root.Position + Vector3.new(0, 0, -4)
end

local function pickup(H: any, duck: Instance)
    placeAroundCharacter(H)
    task.wait(0.6) -- server debounce
    Nodes.INTERACTABLE_TRIGGERED:FireSelf(H.GetPlayer(), duck)
    task.wait(0.3)
end

local function found(H: any): { string }
    return H.GetData({ "EventData", "CreatorSpotlight", "Duckiez", state.MapName or MAP_NAME }) or {}
end

local function questProgress(H: any, tier: number): (number?, boolean?)
    local data = H.GetData({ "QuestData", "CreatorSpotlight", "Quests", `Duckiez{tier}` })
    return data and data.ObjectiveProgress and data.ObjectiveProgress.CollectDuckiez, data and data.Completed
end

local function forceEvent(H: any)
    local event = Nodes.EVENT_GET:InvokeSelf("CreatorSpotlight")
    -- Live config EVENT_CreatorSpotlight still schedules the old spotlight (Update 2-3).
    -- Force the 5.0 schedule in this playtest server only; End re-applies the config.
    if event and not event:GetActive() then
        state.ForcedEvent = event
        event.EventInfo.Schedule = { { StartUpdate = 5, EndUpdate = 6 } }
        event:UpdateActive()
        task.wait(1)
    end
    H.Check("CreatorSpotlight active (Duckiez)", event ~= nil and event:GetActive() == true)
end

function Steps.Start(H: any)
    H.BeginSession()
    forceEvent(H)
    H.Check("Duckiez content set", Information.Events.CreatorSpotlight.Content == "Duckiez")
    H.Check("quest tiers assigned", H.GetData({ "QuestData", "CreatorSpotlight", "Quests", "Duckiez4" }) ~= nil)
    H.Check("banner reward asset exists", Information.Assets.RuberDuckiezBanner ~= nil)
    H.Check("mute setting default off", Information.Settings.Default.MuteDuckQuacks == false)

    if H.GetData({ "EventData", "CreatorSpotlight" }) ~= nil then
        H.SetData({ "EventData", "CreatorSpotlight", "Duckiez" }, nil)
    end
    pcall(H.StartStage, "Story", MAP_NAME, 1, "Normal")
    local currentGame = H.GetGame()
    H.Check("story match started", currentGame ~= nil and currentGame:GetGamemode() == "Story")
    task.wait(3)
    -- The playtest may already be in another story match, so save against whichever map
    -- is loaded.
    state.MapName = currentGame:GetParameters().MapName

    local map = currentGame.MapClass:GetMap()
    local root = getRoot(H)
    assert(map and root, "map or character missing")
    -- Set the map's real ducks aside (runtime instance only) so the placeholders are the
    -- ones set up; End renames it back.
    local realFolder = map:FindFirstChild("RubberDuckies")
    if realFolder then
        realFolder.Name = "RubberDuckiesReal"
        state.RealFolder = realFolder
    end
    local folder = Instance.new("Folder")
    folder.Name = "RubberDuckies"
    state.Near1 = makeDuck("1", root.Position + Vector3.new(0, 0, 4), folder)
    state.Far = makeDuck("2", root.Position + Vector3.new(0, 0, 200), folder)
    state.Near3 = makeDuck("3", root.Position + Vector3.new(4, 0, 0), folder)
    makeDuck("4", root.Position + Vector3.new(-30, 0, 0), folder)
    state.Bogus = makeDuck("9", root.Position + Vector3.new(0, 0, -4), folder)
    folder.Parent = map
    state.Folder = folder
    Nodes.DUCKIEZ_SETUP_MAP:FireSelf(currentGame)
    task.wait(0.5)
    H.Check("ducks tagged interactable", state.Near1:HasTag("Interactable") and state.Near1:HasTag("Duckiez"))
    H.Check("duck map attribute", state.Near1:GetAttribute("DuckiezMap") == state.MapName)
    return H.Summary()
end

function Steps.Pickup(H: any)
    pickup(H, state.Near1)
    H.Check("near duck collected", table.find(found(H), "1") ~= nil)
    local progress = questProgress(H, 1)
    H.Check("quest progress 1", progress == 1, tostring(progress))
    return H.Summary()
end

function Steps.Checks(H: any)
    pickup(H, state.Near1)
    H.Check("duplicate pickup ignored", #found(H) == 1)
    pickup(H, state.Far)
    H.Check("far duck refused", table.find(found(H), "2") == nil)
    pickup(H, state.Bogus)
    H.Check("duck named 9 refused", table.find(found(H), "9") == nil)

    -- 13 ducks from other maps + duck 1 + duck 3 here = 15
    local duckiez = H.GetData({ "EventData", "CreatorSpotlight", "Duckiez" })
    duckiez = table.clone(duckiez)
    for index = 1, 3 do
        duckiez[`TestMap{index}`] = { "1", "2", "3", "4", "5" }
    end
    duckiez.TestMap3 = { "1", "2", "3" }
    H.SetData({ "EventData", "CreatorSpotlight", "Duckiez" }, duckiez)
    pickup(H, state.Near3)
    local progress, completed = questProgress(H, 1)
    H.Check("15 ducks completes Duck Hunt #1", progress == 15 and completed == true, `progress {tostring(progress)}`)
    local progress2 = questProgress(H, 2)
    H.Check("Duck Hunt #2 shows 15", progress2 == 15, tostring(progress2))
    return H.Summary()
end

-- Real placements: MapClass swaps Hollow Desert's RubberDuckies markers for the
-- RubberDucky mesh when the map loads.
function Steps.StartReal(H: any)
    H.BeginSession()
    forceEvent(H)
    state.MapName = REAL_MAP_NAME
    if H.GetData({ "EventData", "CreatorSpotlight" }) ~= nil then
        H.SetData({ "EventData", "CreatorSpotlight", "Duckiez" }, nil)
    end
    pcall(H.StartStage, "Story", REAL_MAP_NAME, 1, "Normal")
    local currentGame = H.GetGame()
    H.Check("Hollow Desert story started", currentGame ~= nil and currentGame:GetGamemode() == "Story")
    task.wait(3)

    local map = currentGame.MapClass:GetMap()
    local folder = map and map:FindFirstChild("RubberDuckies")
    local ducks = folder and folder:GetChildren() or {}
    local ready = 0
    for _, duck in ducks do
        local range = duck:GetAttribute("MaxActivationDistance")
        if
            duck:IsA("MeshPart")
            and duck:HasTag("Interactable")
            and duck:HasTag("Duckiez")
            and range == Information.Events.CreatorSpotlight.Duckiez.PickupRange
        then
            ready += 1
        end
    end
    H.Check("5 real ducks loaded with the pickup prompt", #ducks == 5 and ready == 5, `{#ducks} ducks, {ready} ready`)
    state.RealDuck = folder and folder:FindFirstChild("1")
    return H.Summary()
end

-- Stands Ricky's character just above real duck 1 so the client prompt shows.
function Steps.NearReal(H: any)
    local duck = state.RealDuck
    local character = H.GetPlayer().Character
    assert(duck and character, "duck or character missing")
    character:PivotTo(duck.CFrame + Vector3.new(0, 5, 0))
    return { Duck = tostring(duck.Position) }
end

function Steps.PickupReal(H: any)
    local duck = state.RealDuck
    assert(duck, "duck missing")
    task.wait(0.6) -- server debounce
    Nodes.INTERACTABLE_TRIGGERED:FireSelf(H.GetPlayer(), duck)
    task.wait(0.3)
    H.Check("real duck collected", table.find(found(H), "1") ~= nil)
    local progress = questProgress(H, 1)
    H.Check("quest progress 1", progress == 1, tostring(progress))
    return H.Summary()
end

-- Read-only: the event's effective schedule and live config override.
function Steps.Probe(H: any)
    local event = Nodes.EVENT_GET:InvokeSelf("CreatorSpotlight")
    return {
        Active = event and event:GetActive(),
        Schedule = event and event.EventInfo.Schedule,
        Config = event and event:GetConfig(),
        Update = Information.Update
    }
end

function Steps.End(H: any)
    if state.Folder then
        state.Folder:Destroy()
    end
    if state.RealFolder then
        state.RealFolder.Name = "RubberDuckies"
    end
    if state.ForcedEvent then
        state.ForcedEvent:UpdateInfo()
        state.ForcedEvent:UpdateActive()
    end
    state = {}
    local result = H.EndSession()
    H.Check("data restored to the snapshot", #result.Remaining == 0, table.concat(result.Remaining, ", "))
    return { Summary = H.Summary(), Restored = result.Restored }
end

return function(H: any, step: string)
    local callback = Steps[step]
    assert(callback, `unknown step {step}`)
    local ok, result = pcall(callback, H)
    if not ok then
        H.Check(`{step} ran without throwing: {tostring(result)}`, false)
        return H.Summary()
    end
    return result
end
