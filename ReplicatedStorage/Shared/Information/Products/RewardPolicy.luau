local RewardPolicy = {}

-- PaidRandomReward comes from Asset Data, including assets without a ModuleScript.
function RewardPolicy.Resolve(products: {}, productKey: string, restricted: boolean, assets: {}, visiting: {}?): {}
    local info = assert(products[productKey], `Unknown product: {productKey}`)
    local visiting = visiting or {}
    assert(not visiting[productKey], `Circular product rewards: {productKey}`)
    visiting[productKey] = true

    local result = {
        ProductKey = productKey,
        Rewards = {},
        GivenProducts = {},
        DisplayRewards = {},
        ContainsRestricted = info.PaidRandomReward == true,
        Filtered = false,
        HasContents = false
    }
    local function addProduct(key: string, amount: number)
        local child = RewardPolicy.Resolve(products, key, restricted, assets, visiting)
        result.ContainsRestricted = result.ContainsRestricted or child.ContainsRestricted
        result.Filtered = result.Filtered or child.Filtered
        if child.HasContents then
            child.Amount = amount
            table.insert(result.GivenProducts, child)
            for _, reward in child.DisplayRewards do
                local display = table.clone(reward)
                display.Amount = (display.Amount or 1) * amount
                table.insert(result.DisplayRewards, display)
            end
        end
    end

    for _, reward in info.Rewards or {} do
        if (assets[reward.Asset] or {}).PaidRandomReward == true then
            result.ContainsRestricted = true
            if restricted then
                result.Filtered = true
                continue
            end
        end
        if products[reward.Asset] then
            addProduct(reward.Asset, reward.Amount or 1)
        else
            table.insert(result.Rewards, reward)
            table.insert(result.DisplayRewards, reward)
        end
    end
    for _, key in info.GivenProducts or {} do
        addProduct(key, 1)
    end

    -- Passes and handler-based products can have value without reward entries.
    local hasIntrinsicContents = info.IsGamepass == true
        or info.Effects ~= nil
        or (info.Rewards == nil and info.GivenProducts == nil)
    result.HasContents = #result.Rewards > 0 or #result.GivenProducts > 0 or hasIntrinsicContents
    if restricted and info.PaidRandomReward == true then
        result.Rewards = {}
        result.GivenProducts = {}
        result.DisplayRewards = {}
        result.Filtered = true
        result.HasContents = false
    elseif hasIntrinsicContents and #result.DisplayRewards == 0 then
        table.insert(result.DisplayRewards, { Asset = productKey, Amount = 1 })
    end
    visiting[productKey] = nil
    return result
end

function RewardPolicy.GetDisplayInfo(info: {}, offer: {}?): {}
    local display = table.clone(info)
    -- No offer yet (policy still loading): keep sheet Rewards/description instead of
    -- wiping them and claiming "rewards shown below".
    if not offer then
        return display
    end

    display.Rewards = {}
    for _, reward in offer.DisplayRewards do
        -- Intrinsic products represent themselves inside bundles, not in their own
        -- tooltips.
        if reward.Asset ~= offer.ProductKey then
            table.insert(display.Rewards, reward)
        end
    end
    if offer.Filtered then
        -- Do not retain full-bundle copy or value claims after changing its contents.
        display.Description = "Includes the rewards shown below."
        display.ShortDescription = ""
        display.Information = nil
        display.OriginalPrice = nil
        display.ShowPriceValue = false
    end
    return display
end

return RewardPolicy
