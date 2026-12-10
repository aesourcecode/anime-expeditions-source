local ViewportAssetManifest = {
    Enabled = true,
    -- Protocol revision; models are prepared from the current source on request.
    Revision = 2
}

function ViewportAssetManifest.GetRequestKey(assetName, assetType, representation, extraData)
    if not ViewportAssetManifest.Enabled or representation ~= "Viewport" or assetType ~= "Unit" then
        return nil
    end
    if type(assetName) ~= "string" or assetName == "" then
        return nil
    end
    if extraData ~= nil then
        if
            type(extraData) ~= "table"
            or extraData.Shiny
            or extraData.Skin
            or extraData.Transformation
            or extraData.Accessory
            or extraData.CopyPlayerAppearance
        then
            return nil
        end
    end
    return `__Viewport_{ViewportAssetManifest.Revision}_Unit_{assetName}`
end

return ViewportAssetManifest
