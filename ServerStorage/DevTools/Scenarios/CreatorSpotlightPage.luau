-- 5.0 Duckiez Creator Spotlight page on Ricky's player, in steps so the page can be
-- screenshotted: Open -> End. Open checks the creator UserId and opens the event page;
-- End closes the session.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any

const EVENT_NAME = "CreatorSpotlight"
const CREATOR_USER_ID = 5575481229 -- Ruberduckiez

local Steps = {}

function Steps.Open(H: any)
    H.BeginSession()
    local info = Information.Events[EVENT_NAME]
    H.Check("event info loaded", info ~= nil)
    H.Check(
        "creator UserId is Ruberduckiez",
        info ~= nil and info.UserId == CREATOR_USER_ID,
        info and tostring(info.UserId)
    )
    local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, CREATOR_USER_ID)
    H.Check("UserId resolves to Ruberduckiekid2", ok and name == "Ruberduckiekid2", tostring(name))
    Nodes.CLIENT_VIEW_EVENTS:FireClient(H.GetPlayer(), EVENT_NAME)
    return { Summary = H.Summary(), Players = #Players:GetPlayers() }
end

function Steps.End(H: any)
    assert(#Players:GetPlayers() > 0, "Ricky is not in the server")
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
