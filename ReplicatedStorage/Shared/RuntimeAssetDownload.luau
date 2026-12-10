--[[

RuntimeAssetDownload

Connects the asset retry orchestration to Roblox asset loading, scheduling, and warnings.

--]]

const AssetDownload = require("./AssetDownload")
const InsertService = game:GetService("InsertService")

return AssetDownload.create({
    LoadAsset = function(assetId: number): Instance
        return InsertService:LoadAsset(assetId)
    end,
    Wait = task.wait,
    Warn = warn
})
