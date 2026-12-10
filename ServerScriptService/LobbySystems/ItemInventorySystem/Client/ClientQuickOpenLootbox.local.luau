local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local scoped = Fusion.scoped

local Components = {
    QuickOpenLootboxPrompt = require(FusionPackage.Components.Menu.QuickOpenLootbox.Prompt)
}

local scope = scoped(Fusion, State, Components)
local registeredItems = {}

local function promptQuickOpenLootbox(lootbox: Fusion.UsedAs<string>, gradient: Fusion.UsedAs<ColorSequence>?)
    -- Ensure item inventory is closed (rapid updates from lootbox rewards can lag)
    Nodes.TOGGLE_MENU:FireSelf("ItemInventory", false)

    return scope:QuickOpenLootboxPrompt({
        Asset = lootbox,
        Gradient = gradient
    })
end

-- If asset is a valid consumable item with set rewards, bind lootbox opening menu
local function registerAsset(assetName: string)
    if registeredItems[assetName] then
        return
    end

    local assetInfo = Information.Assets[assetName]
    if not assetInfo or assetInfo.Type ~= "Item" or assetInfo.SubType ~= "Lootbox" then
        return
    end
    if not assetInfo.Rewards or assetInfo.DirectOpenDisabled or not assetInfo.QuickOpenAllowed then
        return
    end

    registeredItems[assetName] = Nodes.ADD_ITEM_USE_CALLBACK:InvokeSelf(assetName, function()
        promptQuickOpenLootbox(assetName)
    end)
end

-- Register all current and future loaded assets
for assetName, assetInfo in Information.Assets do
    registerAsset(assetName)
end
Nodes.ASSET_INFO_LOADED:Connect(registerAsset)

scope:BindAction("PromptQuickOpenLootbox", promptQuickOpenLootbox)

scope:BindAction("QuickOpenLootbox", function(lootboxName: string, playerLimitConfirmed: boolean)
    local requestSignal = Nodes.QUICK_OPEN_LOOTBOX:Request(lootboxName, playerLimitConfirmed)
    requestSignal:Timeout(10)
    return requestSignal:Wait()
end)
