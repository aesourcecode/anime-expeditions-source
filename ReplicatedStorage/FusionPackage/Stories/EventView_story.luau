local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require("./ui-labs")
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    EventView = require(Package.Components.Menu.EventView),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    QuickOpenLootboxPrompt = require(Package.Components.Menu.QuickOpenLootbox.Prompt)
}

local Dependencies = require(Package.Dependencies)
local eventList = Utils.Table.Keys(Dependencies.Information.Events)
table.sort(eventList)
local defaultIndex = table.find(eventList, "Summer2026Event")

local story = {}
story.fusion = Fusion

story.controls = {
    Event = UILabs.Choose(eventList, defaultIndex)
}

story.story = function(props)
    local scope = scoped(Fusion, State, Components)

    local events = table.clone(Dependencies.Information.Events)
    local playerData = peek(Dependencies.PlayerData)
    playerData.EventData = {
        TestEvent = {
            Progress = 2
        },
        GuessUnitEvent = {
            ClearHistory = {
                Normal = {
                    ClearTime = os.time(),
                    IsVictory = false
                }
            }
        },
        BossBountyEvent = {
            -- Boss = { Difficulty = 3, Health = 1,

            --  ModelName = "Cell1", Resistances = { Hydro = 60, }, Modifiers = {
            --  "Sprinter" }, }, QueueData = { MapName = "WestCity", ActName = "Act 1",
            --  Gamemode = "Story", },
        },
        BingoEvent = {
            FilledSpots = {}
        }
    }

    Dependencies.EventData = {
        ElementalWeather = {
            Element = "Terra",
            Gradient = Dependencies.Information.Elements.ElementData.Terra.Gradient
        }
    }

    Dependencies.CreateMockShop("EventShop", "SummerShop", {
        { Name = "SummerPortal", Price = 100 }
    })
    Dependencies.CreateMockShop("EventShop", "EventCoin", {
        { Name = "SummerPortal", Price = 100 }
    })
    Dependencies.CreateMockShop("EventShop", "KaijuEvent", {
        { Name = "SummerPortal", Price = 100 }
    })

    playerData.ItemData.SparkleBingoStamp = {
        Amount = 10
    }

    for eventId, eventInfo in events do
        if table.find({ "HeadlinerHunt", "WeekendSurge" }, eventId) then
            eventInfo.Schedule = {
                {
                    StartTime = os.time() + (3 * 24 * 60 * 60),
                    EndTime = os.time() + (4 * 24 * 60 * 60)
                }
            }
            continue
        end

        eventInfo.Schedule = {
            {
                StartTime = os.time() - (3 * 24 * 60 * 60),
                EndTime = os.time() + (2 * 24 * 60 * 60)
            }
        }
    end

    local function setupData()
        local questData = playerData.QuestData.BountyBoard.Quests
        local questOrder = {}
        local count = 0

        for questId in questData do
            if count < 5 then
                count += 1
            else
                questData[questId] = nil
            end
        end
        for questId in questData do
            table.insert(questOrder, questId)
        end

        playerData.QuestData.BountyBoard.QuestOrder = questOrder
        Dependencies.QuestData:set(playerData.QuestData)
        Dependencies.PlayerData:set(playerData)
    end

    scope:BindAction("BountyBoard_RerollQuest", function(questName: string?)
        local questData = playerData.QuestData.BountyBoard.Quests
        local questOrder = playerData.QuestData.BountyBoard.QuestOrder
        local replaceIndex = table.find(questOrder, questName)

        for questId in questData do
            if questId == questName then
                questData[questId] = nil
                questOrder[replaceIndex] = nil
            end
        end

        if not questName then
            Dependencies.QuestData:set(playerData.QuestData)
            Dependencies.PlayerData:set(playerData)
            return
        end

        local quests = table.clone(Dependencies.Information.Quests.Quests.BountyBoard)
        quests[questName] = nil

        for questId in quests do
            if questData[questId] then
                quests[questId] = nil
            end
        end

        local keys = Utils.Table.Keys(quests)
        local randomId = keys[math.random(#keys)]
        questData[randomId] = {}
        questOrder[replaceIndex] = randomId
        Dependencies.QuestData:set(playerData.QuestData)
        Dependencies.PlayerData:set(playerData)
    end)
    scope:BindAction("PinQuest", function(questCategory: string, questName: string)
        local questData = playerData.QuestData[questCategory].Quests

        if questData[questName].Pinned then
            questData[questName].Pinned = nil
        else
            questData[questName].Pinned = os.time()
        end
        Dependencies.QuestData:set(playerData.QuestData)
        Dependencies.PlayerData:set(playerData)
    end)

    local mockEventRequests = {
        BingoEvent = {
            SpendStamps = function()
                local EventInfo = Dependencies.Information.Events.BingoEvent
                local filledSpots = playerData.EventData.BingoEvent.FilledSpots

                local unfilledSpotKeys = {}
                local boardSize = EventInfo.BoardSize
                local spotCount = boardSize * boardSize
                print("here")

                for spotIndex = 1, spotCount do
                    if not EventInfo:IsSpotFilled(filledSpots, spotIndex) then
                        table.insert(unfilledSpotKeys, tostring(spotIndex))
                    end
                end

                local spotKey = unfilledSpotKeys[math.random(1, #unfilledSpotKeys)]
                filledSpots[spotKey] = true
                Dependencies.PlayerData:set(playerData)
            end
        },
        WhoAmIEvent = {
            StartGame = function()
                local hints = require(game.ServerScriptService:FindFirstChild("UnitHints", true))
                local correctUnit = "Gabimaru"
                return { "Gabimaru", "Goku", "Sabo" }, hints[correctUnit]
            end,
            Guess = function(guessedUnit: string)
                local correctUnit = "Gabimaru"
                return correctUnit
            end
        }
    }
    local function handleMockRequest(eventId: string, requestName: string, ...)
        local eventRequests = mockEventRequests[eventId]
        if not eventRequests then
            return
        end

        local requestFunction = eventRequests[requestName]
        if not requestFunction then
            return
        end

        return requestFunction(...)
    end
    scope:BindAction("FireEventReplica", handleMockRequest)
    scope:BindAction("RequestEventReplica", function(scope, ...)
        return handleMockRequest(...)
    end)

    table.insert(
        scope,
        task.spawn(function()
            task.wait()
            scope:New "ScreenGui" {
                ClipToDeviceSafeArea = false,
                ScreenInsets = Enum.ScreenInsets.None,
                Parent = props.target,

                [Children] = scope:EventView({
                    Event = props.controls.Event
                })
            }
            scope:TooltipController({})
            setupData()

            scope:BindAction("PromptQuickOpenLootbox", function(asset, gradient)
                scope:OpenLootboxPrompt({
                    Asset = asset,
                    Gradient = gradient
                })
            end)
        end)
    )

    return function()
        scope:doCleanup()
    end
end

return story
