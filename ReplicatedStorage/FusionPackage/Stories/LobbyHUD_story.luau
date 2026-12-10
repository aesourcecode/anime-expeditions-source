local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    LeftHUD = require(Package.Components.HUD.LeftHUD),
    RightHUD = require(Package.Components.HUD.Lobby.RightHUD),
    BottomHUD = require(Package.Components.HUD.BottomHUD),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    HotbarCurrencySelectionPrompt = require(Package.Components.Prompts.HotbarCurrencySelection)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.Settings = {
        HotbarCurrencies = scope:Value({ "Gem", "Gold", "TraitReroll", "StatReroll" })
    }
    playerData.QuestData = {
        Daily = {
            Quests = {}
        },
        Weekly = {
            Quests = {}
        }
    }
    playerData.ItemData.TraitReroll = {
        Amount = 1000
    }
    playerData.ItemData.StatReroll = {
        Amount = 1000
    }
    Dependencies.Information.Quests = {
        Quests = {
            Daily = {},
            Weekly = {}
        },
        Categories = {}
    }

    local mockQuestInfo = {
        DisplayName = "Quest Name 3",
        Description = "Complete Act 1 of Dressrosa (Story Mode) with at least 2 players. Random filler text here to make this very very long. Woah. This is an extra long description for a very cool quest.",
        Repeatable = false,

        Objectives = {
            FinishMap = {
                Type = "FinishMap",
                Description = "Complete Act 1 of Dressrosa (Story Mode) this is an extra long objective description",

                Gamemode = "Story",
                MapName = "Dressrosa",
                ActName = "Act 1",

                MaxPlayers = 1,
                MinPlayers = 1,

                Goal = 1
            },
            FinishMap2 = {
                Type = "FinishMap",
                Description = "Complete Act 1 of Dressrosa (Story Mode)",

                Gamemode = "Story",
                MapName = "Dressrosa",
                ActName = "Act 1",

                MaxPlayers = 1,
                MinPlayers = 1,

                Goal = 1
            }
        },

        Rewards = {
            { Asset = "Gold", Amount = 100 },
            { Asset = "Luffy" }
        }
    }

    for index = 1, 10 do
        playerData.QuestData.Daily.Quests[tostring(index)] = {
            Completed = false,
            Claimed = false,
            Pinned = os.time() - index,

            ObjectiveProgress = {
                Test = 25
            }
        }
        playerData.QuestData.Weekly.Quests[tostring(index)] = {
            Completed = false,
            Claimed = false,
            Pinned = os.time() + index,

            ObjectiveProgress = {
                Test = 25
            }
        }
        Dependencies.Information.Quests.Quests.Daily[tostring(index)] = mockQuestInfo
        Dependencies.Information.Quests.Quests.Weekly[tostring(index)] = mockQuestInfo
    end
    Dependencies.PlayerData:set(playerData)

    scope:BottomHUD({
        Parent = target
    })
    scope:LeftHUD({
        Parent = target
    })
    scope:RightHUD({
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("ToggleHotbarCurrency", function(itemName: string)
        local currencies = peek(playerData.Settings.HotbarCurrencies)
        local index = table.find(currencies, itemName)
        if index then
            table.remove(currencies, index)
        else
            table.insert(currencies, itemName)
        end
        playerData.Settings.HotbarCurrencies:set(currencies)
    end)
    scope:BindAction("ToggleMenu", function(menu: string)
        if menu ~= "HotbarCurrencySelection" then
            return
        end

        scope:HotbarCurrencySelectionPrompt({})
    end)

    return function()
        scope:doCleanup()
    end
end
