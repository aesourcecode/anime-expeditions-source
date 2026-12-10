--[[

AssetDownload

Retries asset downloads through supplied I/O boundaries. Preserves the initial attempt,
wait after every retry, and legacy container unpacking behavior without engine access.

--]]

const t = require("../Packages/t")

export type Boundaries = {
    LoadAsset: (assetId: number) -> Instance,
    Wait: (delay: number) -> (),
    Warn: (message: any) -> ()
}

const checkBoundaries = t.interface({
    LoadAsset = t.callback,
    Wait = t.callback,
    Warn = t.callback
})
const AssetDownload = {}

function AssetDownload.create(boundaries: Boundaries): (number, boolean?, number, number) -> Instance?
    assert(checkBoundaries(boundaries))

    return function(assetId: number, unpackAsset: boolean?, maxRetries: number, delay: number): Instance?
        assert(t.number(assetId))
        assert(t.optional(t.boolean)(unpackAsset))
        assert(t.number(maxRetries))
        assert(t.number(delay))

        local attempt = 0
        local success, result = pcall(function()
            return boundaries.LoadAsset(assetId)
        end)

        while not success and attempt < maxRetries do
            attempt += 1
            success, result = pcall(function()
                return boundaries.LoadAsset(assetId)
            end)
            boundaries.Wait(delay)
        end

        if not success then
            boundaries.Warn(result)
            return
        end

        return unpackAsset and result:GetChildren()[1] or result
    end
end

return AssetDownload
