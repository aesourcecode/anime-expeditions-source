-- 5.0 HalloweenEvent event page on Ricky's player, in steps so the page can be
-- screenshotted: Start -> Access -> Open -> Queue -> End. Access forces the event
-- inactive in this playtest server only (in-memory Schedule), then re-applies the real
-- schedule. Open also installs DevTools.EventActionProbe in Ricky's PlayerGui so the
-- client can call the same Actions as the page buttons; End removes it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any
local PartyClass = require(ServerStorage.Modules.PartyClass) :: any

const EVENT_NAME = "HalloweenEvent"
const PROBE_NAME = "EventActionProbe"
const UNITS = { "Perona", "Brook", "Unohana", "Alucard" }

local Steps = {}
local state: any = {}

local function getEvent(): any
    return Nodes.EVENT_GET:InvokeSelf(EVENT_NAME)
end

local function getHalloweenShop(): any
    local eventShop = Nodes.SHOP_GET:InvokeSelf("EventShop")
    return eventShop and eventShop:GetShopInfo("Halloween")
end

-- Runs Gamemodes.SoulFurnace.VerifyAccess as a live server would see it: a fake `game`
-- global whose PlaceId isn't Testing skips the Studio dev access, so only the event check
-- decides. The real env is put back after.
local function verifyAsLive(): (boolean, string?)
    local verifyAccess = Information.Gamemodes.SoulFurnace.VerifyAccess
    local env = getfenv(verifyAccess)
    setfenv(verifyAccess, setmetatable({ game = { PlaceId = 0 } }, { __index = env }) :: any)
    local ok, allowed, reason = pcall(verifyAccess, {}, nil)
    setfenv(verifyAccess, env)
    assert(ok, allowed)
    return allowed, reason
end

function Steps.Start(H: any)
    H.BeginSession()
    local deadline = os.clock() + 90
    while not workspace:GetAttribute("1stSynced") and os.clock() < deadline do
        task.wait(1)
    end
    local event = getEvent()
    H.Check("Information.Events.HalloweenEvent loaded", Information.Events[EVENT_NAME] ~= nil)
    H.Check("server EventClass exists", event ~= nil)
    H.Check("Update is 5", Information.Update == 5, tostring(Information.Update))
    H.Check("event active at Update 5", event ~= nil and event:GetActive() == true)
    H.Check("no live config override", event ~= nil and next(event:GetConfig()) == nil)
    H.Check("ShopKey is Halloween", event ~= nil and event:GetShopKey() == "Halloween")
    H.Check("Information.Shops.EventShop.Halloween exists", Information.Shops.EventShop.Halloween ~= nil)
    state.ShopAtBoot = getHalloweenShop() ~= nil
    H.Check("EventShop serves Halloween (registered by the event)", state.ShopAtBoot)
    for _, unit in UNITS do
        local info = Information.Assets[unit]
        H.Check(`unit asset {unit}`, info ~= nil and info.Type == "Unit", info and tostring(info.Type) or "missing")
    end
    local gamemodeInfo = Information.Maps.GamemodeTypes.SoulFurnace
    H.Check("SoulFurnace gamemode registered", gamemodeInfo ~= nil and gamemodeInfo.VerifyAccess ~= nil)
    return {
        Summary = H.Summary(),
        Config = event and event:GetConfig(),
        Schedule = event and event.EventInfo.Schedule
    }
end

function Steps.Access(H: any)
    local event = getEvent()
    local allowed, reason = verifyAsLive()
    H.Check("live access passes while the event is active", allowed == true, reason)

    -- Force inactive in this test server only.
    event.EventInfo.Schedule = { { StartUpdate = 99 } }
    event:UpdateActive()
    H.Check("event forced inactive", event:GetActive() == false)
    allowed, reason = verifyAsLive()
    H.Check("live access refused while the event is inactive", allowed == false, reason)
    H.Check(
        "refusal message uses DisplayName",
        reason == "Soul Furnace is only open during the Halloween Event.",
        reason
    )
    local devAllowed = Information.Gamemodes.SoulFurnace.VerifyAccess({}, nil)
    H.Check("Testing Studio dev access still passes while inactive", devAllowed == true)
    local player = H.GetPlayer()
    local partyAllowed, partyReason =
        PartyClass.VerifyAccess(player, { player }, Information.Events[EVENT_NAME].QueueData)
    H.Check("Party.VerifyAccess passes in Testing Studio", partyAllowed == true, partyReason)
    H.Check("shop removed while inactive", getHalloweenShop() == nil)

    -- Re-apply the real schedule.
    event:UpdateInfo()
    event:UpdateActive()
    H.Check("event active again after restore", event:GetActive() == true)
    H.Check(
        "schedule restored",
        event.EventInfo.Schedule[1].StartUpdate == 5 and event.EventInfo.Schedule[1].EndUpdate == 6
    )
    H.Check("shop registered again", getHalloweenShop() ~= nil)
    allowed = verifyAsLive()
    H.Check("live access passes again", allowed == true)
    H.Check("VerifyAccess env restored", getfenv(Information.Gamemodes.SoulFurnace.VerifyAccess).game == game)
    return H.Summary()
end

function Steps.Open(H: any)
    local player = H.GetPlayer()
    local party = PartyClass.GetParty(player)
    state.QueueBefore = party and party:GetQueueData()
    local playerGui = player:WaitForChild("PlayerGui")
    local existing = playerGui:FindFirstChild(PROBE_NAME)
    if existing then
        existing:Destroy()
    end
    ServerStorage.DevTools[PROBE_NAME]:Clone().Parent = playerGui
    Nodes.CLIENT_VIEW_EVENTS:FireClient(player, EVENT_NAME)
    return { Players = #Players:GetPlayers(), QueueBefore = state.QueueBefore }
end

function Steps.Queue(H: any)
    local player = H.GetPlayer()
    local party = PartyClass.GetParty(player)
    local queueData = party and party:GetQueueData()
    H.Check(
        "party queue set to Soul Furnace",
        queueData ~= nil and queueData.Gamemode == "SoulFurnace" and queueData.MapName == "SoulFurnace",
        queueData and `{queueData.Gamemode}/{queueData.MapName}/{queueData.Difficulty}` or "no party"
    )
    return { Summary = H.Summary(), QueueData = queueData }
end

function Steps.End(H: any)
    assert(#Players:GetPlayers() > 0, "Ricky is not in the server")
    local player = H.GetPlayer()
    local party = PartyClass.GetParty(player)
    if party then
        pcall(party.SetQueueData, party, state.QueueBefore or {})
    end
    local probe = player:WaitForChild("PlayerGui"):FindFirstChild(PROBE_NAME)
    if probe then
        probe:Destroy()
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
