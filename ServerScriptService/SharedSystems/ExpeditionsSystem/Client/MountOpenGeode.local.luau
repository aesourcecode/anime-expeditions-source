local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage:WaitForChild("Dependencies"))
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage:WaitForChild("State"))
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    QuickOpenLootbox = require(FusionPackage.Components.Menu.QuickOpenLootbox)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
Nodes.REGISTER_MENU:InvokeSelf("OpenGeode", isEnabled)

local function openGeode(assetName: string, playerLimitConfirmed: boolean)
    local requestSignal = Nodes.RESOURCEDRILL_OPEN_GEODE:Request(assetName, playerLimitConfirmed)
    requestSignal:Timeout(10)
    return requestSignal:Wait()
end

local function getAvailableGeodes(playerData: {}): { string }?
    local itemData = playerData.ItemData or {}
    local output = {}

    for itemName in itemData do
        if not string.find(itemName, "ExpeditionGeode") then
            continue
        end
        table.insert(output, itemName)
    end
    table.sort(output)

    if #output > 0 then
        return output
    end
    return { "ExpeditionGeode" }
end

scope:ScreenGui({
    Name = "OpenGeode",
    DisplayOrder = 10,

    [Children] = {
        scope:Computed(function(use, scope: typeof(scope))
            if not use(isEnabled) then
                return
            end

            local playerData = peek(Dependencies.PlayerData) or {}
            local availableGeodes = getAvailableGeodes(playerData)

            return scope:QuickOpenLootbox({
                Assets = availableGeodes,
                OnLootboxOpen = openGeode,

                OnClose = function()
                    Nodes.TOGGLE_MENU:FireSelf("OpenGeode", false)
                end
            })
        end)
    }
})
