local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Nodes = require(ReplicatedStorage.Nodes)
local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local CalendarClass = require(script.CalendarClass)

local calendars = {} :: { [string]: CalendarClass.Class }
for calendarName, calendarInfo in Information.Calendars do
    local calendarClass = CalendarClass.new({
        CalendarKey = calendarName,
        Calendar = calendarInfo,
        Replicates = true
    })
    calendarClass.Replica:Replicate()
    calendarClass:UpdateAllPlayers()
    calendars[calendarName] = calendarClass
end

local function claimCalendar(player: Player, calendarKey: string, rewardIndex: number)
    assert(calendars[calendarKey], `Calendar not found for {player} {calendarKey}`)
    assert(rewardIndex, `rewardIndex needs to be set to be claimed`)
    return calendars[calendarKey]:ClaimReward(player, rewardIndex)
end
Nodes.CLAIM_CALENDAR:Connect(claimCalendar)

-- Non-blocking bind: BIND_TO_PLAYER_CLASSES:InvokeSelf can yield at boot until the binder
-- registers, which would delay every node registration below this line. Connect for
-- future class loads and sweep already-loaded classes instead (no yield between the two,
-- so a player cannot be double-handled).
local handledCalendarPlayers = {} -- [Player] = true

local function onPlayerClassLoaded(player: Player, playerClass: PlayerClasses.Class)
    if handledCalendarPlayers[player] then
        return
    end
    handledCalendarPlayers[player] = true

    for calendarName, calendarClass in calendars do
        if not calendarClass:IsActive() then
            continue
        end

        if calendarClass:HasRewardInvervalPassed(player) then
            calendarClass:IncrementRewardIndex(player)
        end
    end
end

Nodes.PLAYER_CLASS_LOADED:Connect(onPlayerClassLoaded)
for player, playerClass in PlayerClasses do
    task.spawn(onPlayerClassLoaded, player, playerClass)
end

Players.PlayerRemoving:Connect(function(player: Player)
    handledCalendarPlayers[player] = nil
end)
