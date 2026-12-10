local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    Profile = require(Package.Components.Menu.Profile),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local Dependencies = require(Package.Dependencies)

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local playerData = peek(Dependencies.PlayerData)
    playerData.TitleData = {}

    peek(playerData.UnitData)["71"].Skin = "1"

    playerData.ProfileData = {
        EquippedBanner = "DefaultBanner",
        UnitShowcase = {
            ["1"] = "71"
        },
        TitleBadges = {},
        EquippedEmote = "TransformationEmote"
    }

    playerData.SkinData = {
        ["1"] = {
            Asset = "KenpachiThugSkin"
        }
    }
    playerData.Banners = {}
    playerData.Stats = {
        TotalPlaytime = 100,
        TotalTakedowns = 0,
        GamesPlayed = 0,
        GamesWon = 0,
        TraitsRerolled = 0,
        GemsSpent = 0,
        HighestInfWave = 0
    }

    -- local unlockedBanner = next(Dependencies.Information.ProfileBanners) if
    -- unlockedBanner then playerData.ProfileData.Banners[unlockedBanner] = { Amount = 1,
    -- } end

    for banner in Dependencies.Information.ProfileBanners do
        playerData.Banners[banner] = {
            Amount = 1
        }
    end
    for title in Dependencies.Information.Titles do
        playerData.TitleData[title] = {
            Asset = title,
            Amount = 1
        }
    end

    -- local unlockedTitle = next(Dependencies.Information.Titles) if unlockedTitle then
    -- playerData.TitleData[unlockedTitle] = { Asset = unlockedTitle, Amount = 1, } end
    -- local username = scope:GetState("ProfileUsername") local fetchedData =
    -- scope:GetState("ProfileFetchedData")

    -- username:set("ghouldiary") fetchedData:set({ PlayerData = playerData, })

    scope:BindAction("FetchProfileData", function()
        task.wait(1)
        return playerData
    end)

    scope:Profile({
        -- Username = "SnejhokEP",
        Parent = target
    })
    scope:TooltipController({})

    scope:BindAction("ProfileEquipBanner", function(banner: string)
        if playerData.ProfileData.EquippedBanner == banner then
            playerData.ProfileData.EquippedBanner = nil
        else
            playerData.ProfileData.EquippedBanner = banner
        end
        Dependencies.PlayerData:set(playerData)
    end)
    scope:BindAction("ProfileEquipTitle", function(title: string)
        if playerData.ProfileData.EquippedTitle == title then
            playerData.ProfileData.EquippedTitle = nil
        else
            playerData.ProfileData.EquippedTitle = title
        end
        Dependencies.PlayerData:set(playerData)
    end)
    scope:BindAction("ProfileAddTitleBadge", function(title: string)
        table.insert(playerData.ProfileData.TitleBadges, title)
        Dependencies.PlayerData:set(playerData)
    end)
    scope:BindAction("ProfileRemoveTitleBadge", function(title: string)
        local index = table.find(playerData.ProfileData.TitleBadges, title)
        table.remove(playerData.ProfileData.TitleBadges, index)
        Dependencies.PlayerData:set(playerData)
    end)

    return function()
        scope:doCleanup()
    end
end
