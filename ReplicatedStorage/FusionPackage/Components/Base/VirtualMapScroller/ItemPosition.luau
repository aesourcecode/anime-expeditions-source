local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local innerScope = Fusion.innerScope

type Properties = {
    ItemIndex: Fusion.UsedAs<number>,
    ItemKeys: Fusion.UsedAs<{ any }>,
    ItemMap: Fusion.UsedAs<{ [any]: { read ItemHeight: Fusion.UsedAs<number>? } }>,
    ItemPadding: Fusion.UsedAs<number>,
    UIScale: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope<typeof(Fusion)>, props: Properties)
    local scope = innerScope(scope, State)
    local deviceScale = props.UIScale or scope:DeviceScale()

    return scope:Computed(function(use, scope: typeof(scope))
        local itemKeys = use(props.ItemKeys)
        local itemMap = use(props.ItemMap)
        local itemPadding = use(props.ItemPadding) or 0
        local itemIndex = use(props.ItemIndex) or 1
        local deviceScale = use(deviceScale)
        local totalHeight = 0

        for index = 1, itemIndex - 1 do
            local itemKey = itemKeys[index]
            if not itemKey then
                continue
            end

            local itemInfo = itemMap[itemKey] or {}
            local itemHeight = use(itemInfo.ItemHeight) or 0

            totalHeight += itemHeight + itemPadding
        end
        return totalHeight * deviceScale
    end)
end
