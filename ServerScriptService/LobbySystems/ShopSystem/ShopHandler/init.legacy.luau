local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared.Information)
local Nodes = require(ReplicatedStorage.Nodes)
local ShopClass = require(script.ShopClass)
local TableUtils = require(Shared.Utils.Table)
local activeShops = {}

task.defer(function()
    Information:WaitForSync()

    for shopCategory, categoryInfo in Information.Shops do
        local initInfo = TableUtils.Copy(categoryInfo, true)
        local shops = initInfo.Shops or {}

        for shopKey, shopInfo in initInfo do
            if shopInfo.DisableInit then
                initInfo[shopKey] = nil
            end
        end
        if not next(initInfo) then
            continue
        end

        activeShops[shopCategory] = ShopClass.new({
            DataKey = shopCategory,
            Shops = initInfo,
            Replicates = true
        })
    end
end)

Nodes.SHOP_ADD:IgnoreClient()
Nodes.SHOP_ADD:Connect(function(shopCategory: string, categoryInfo: ShopClass.Shops)
    local shopExists = activeShops[shopCategory]
    if shopExists then
        warn(`[SHOPS] Failed to add shop {shopCategory} because it already exists.`)
        return
    end

    activeShops[shopCategory] = ShopClass.new({
        DataKey = shopCategory,
        Shops = categoryInfo,
        Replicates = true
    })
    print(`[SHOPS] Successfully added '{shopCategory}' shop.`)
end)

Nodes.SHOP_REMOVE:IgnoreClient()
Nodes.SHOP_REMOVE:Connect(function(shopCategory: string)
    local shops = activeShops[shopCategory]
    if not shops then
        warn(`[SHOPS] Failed to remove '{shopCategory}'category becuase it doesn't exist.`)
        return
    end

    shops:Destroy()
    print(`[SHOPS] Successfully removed '{shopCategory}' shop.`)
end)
