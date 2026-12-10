local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local Shared = require(FusionPackage.Shared)
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    SummonMenu = require(FusionPackage.Components.Menu.Summon)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local viewParameters = scope:Value({})
local areaTeleportedSignal = Nodes.PLAYER_TELEPORTED_TO_AREA:GetSignal()

Nodes.REGISTER_MENU:InvokeSelf("Summon", isEnabled)

scope:ScreenGui({
    Name = "Summon",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            table.insert(scope, function()
                viewParameters:set({})
            end)

            return scope:SummonMenu({
                Banners = scope:KeyOf(viewParameters, "Banners"),
                SelectedBanner = scope:KeyOf(viewParameters, "SelectedBanner")
            })
        end
    end)
})

scope:BindAction("Summon", function(bannerId: string, amount: number)
    Nodes.BANNER_SUMMON:FireServer(bannerId, amount)
end)

scope:BindAction("ToggleAutoSell", function(bannerId: string, rarity: string, isShiny: boolean, newValue: boolean)
    Nodes.CHANGE_AUTOSELL_SETTING:FireServer(bannerId, rarity, isShiny, newValue)
end)

scope:BindAction("ViewSummonBanner", function(banner: string, banners: { string }?)
    if peek(Shared.IsInGame) then
        return
    end

    if string.find(banner, "BossRush") then
        local mapName = string.split(banner, "Banner")[1]
        local mapInfo = Information.Maps:GetMapData("BossRush", mapName, true)
        if not mapInfo then
            return
        end

        Actions.ViewGamemode("BossRush", mapName, nil, nil, "Banner")
        return
    end

    viewParameters:set({
        SelectedBanner = banner,
        Banners = banners
    })
    Nodes.TOGGLE_MENU:FireSelf("Summon", true)
end)

scope:BindAction("Navigation_SummonBanner", function(...)
    if peek(Shared.IsInGame) then
        return
    end

    Nodes.TELEPORT_TO_AREA:FireServer("Summon")

    local teleportedArea = areaTeleportedSignal:Wait()
    if teleportedArea == "Summon" then
        Actions.ViewSummonBanner(...)
    end
end)
