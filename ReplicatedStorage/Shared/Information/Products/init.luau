local ReplicatedStorage = game:GetService("ReplicatedStorage")
local AssetDirectory = ReplicatedStorage.Assets.Products

export type ProductData = {
    Count: number?,
    StartTime: number?,
    ExpireTime: number?
}

local Products = {}
Products.List = {}

function Products:GetProductInfo(assetName: string): {}?
    local assetInfo = Products.List[assetName]
    return assetInfo
end

function Products:GetDataKey(assetName: string): string
    local assetInfo = Products:GetProductInfo(assetName)
    local resetKey = assetInfo and assetInfo.PurchaseResetKey or ""
    return assetName .. resetKey
end

function Products:GetTimedProducts(): { [string]: {} }
    local output = {}

    for assetName, assetInfo in Products.List do
        if not assetInfo.Timer and not assetInfo.StartTime and not assetInfo.TimedOnJoin then
            continue
        end
        output[assetName] = assetInfo
    end
    return output
end

function Products:GetProductData(assetName: string, playerProductData: {}?): ProductData
    if not playerProductData then
        return {}
    end
    local dataKey = Products:GetDataKey(assetName)
    return playerProductData[dataKey] or {}
end

function Products:HasStock(assetName: string, playerProductData: {}?): boolean
    local productInfo = Products:GetProductInfo(assetName)
    if not productInfo then
        return false
    end

    local productData = Products:GetProductData(assetName, playerProductData)
    local maxPurchases = productInfo.MaxPurchases or math.huge
    local purchaseCount = productData.Count or 0
    return purchaseCount < maxPurchases
end

function Products:IsTimedProductActive(assetName: string, playerProductData: {}?, now: number?): boolean
    local productData = Products:GetProductData(assetName, playerProductData)
    if not productData then
        return false
    end

    local startTime = productData.StartTime
    local expireTime = productData.ExpireTime
    if not startTime or not expireTime then
        return false
    end
    local now = now or os.time()
    return now >= startTime and now < expireTime
end

function Products:GetActiveTimedProducts(playerProductData: {}?, now: number?): { string }
    local timedProducts = Products:GetTimedProducts()
    local output = {}

    if not playerProductData then
        return output
    end

    for assetName, assetInfo in timedProducts do
        local isActive = Products:IsTimedProductActive(assetName, playerProductData, now)
        if not isActive then
            continue
        end

        local hasStock = Products:HasStock(assetName, playerProductData)
        if not hasStock then
            continue
        end

        table.insert(output, assetName)
    end
    table.sort(output, function(a, b)
        local productDataA = Products:GetProductData(a, playerProductData)
        local productDataB = Products:GetProductData(b, playerProductData)
        local endTimeA = productDataA.ExpireTime
        local endTimeB = productDataB.ExpireTime
        if endTimeA ~= endTimeB then
            return endTimeA < endTimeB
        end
        return a < b
    end)
    return output
end

local function loadChild(child: Instance)
    if child:IsA("ModuleScript") then
        local success, result = pcall(require, child)
        if success and result then
            result.Object = child
            Products.List[child.Name] = result
        end
    else
        Products.List[child.Name] = child
    end
end
for _, child in AssetDirectory:GetChildren() do
    loadChild(child)
end
AssetDirectory.ChildAdded:Connect(loadChild)

return Products
