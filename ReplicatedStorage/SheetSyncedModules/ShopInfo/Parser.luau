return function(data: { [string]: {} })
    local info = {}

    local currentKey = nil
    local currentShop = nil

    for _, value in data do
        currentKey = value["Shop Key"] or currentKey
        currentShop = value["Internal Name"] or currentShop

        if not info[currentKey] then
            info[currentKey] = {}
        end

        if not info[currentKey][currentShop] then
            info[currentKey][currentShop] = {
                Name = value["Display Name"],
                Update = value["Update"],
                Currency = value["Currency"],
                RestockTime = value["Restock Time (sec)"],
                FeaturedAsset = value["Featured Asset"],
                Gradient = value["Gradient"],
                DisableInit = value["Disable Initialization"],
                Items = {}
            }
        end

        if value["Item Name"] then
            table.insert(info[currentKey][currentShop].Items, {
                Amount = value["Item Amount"],
                Name = value["Item Name"],
                Price = value["Item Price"],
                Restocks = value["Item Restocks"],
                Stock = value["Item Stock"],
                Currency = value["Currency"]
            })
        end
    end
    return info
end
