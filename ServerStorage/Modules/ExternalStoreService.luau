local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local STORE_SERVER = "https://matchmaking.anime-expeditions-matchmaking.com"
local PLACE_ID = game.PlaceId

local API_KEY_SECRET = `d381f18f0296ef120be066f9c121532bcbaceed0f29bf17ba4778dd442d2a506`
local ExternalStoreService = {}
ExternalStoreService.Username = "ExternalStorage"

local function namespaceKey(key: string)
    return `{PLACE_ID}:{key}`
end

local function getRequest(endpoint)
    local success, result = pcall(function()
        return HttpService:GetAsync(STORE_SERVER .. endpoint, false, { ["X-Api-Key"] = API_KEY_SECRET })
    end)

    if success then
        return HttpService:JSONDecode(result)
    else
        warn("GET request failed:", result)
        return nil
    end
end

local function postRequest(endpoint, data)
    data.username = ExternalStoreService.Username

    local success, result = pcall(function()
        return HttpService:PostAsync(
            STORE_SERVER .. endpoint,
            HttpService:JSONEncode(data),
            Enum.HttpContentType.ApplicationJson,
            false,
            { ["X-Api-Key"] = API_KEY_SECRET }
        )
    end)

    if success then
        if result == "OK" then
            return true
        else
            return HttpService:JSONDecode(result)
        end
    else
        warn("POST request failed:", result)
        return nil
    end
end

function ExternalStoreService:Set(key: string, value: any, options: { expire: number?, dontOverwrite: boolean? }?)
    assert(typeof(key) == "string" and #key > 0, `Key must be a non-empty string`)

    local send = TableUtils.Merge({ key = namespaceKey(key), value = value }, options)
    local result = postRequest(`/store/set`, send)
    if not result then
        return false, nil
    end

    return result.ok == true, result
end

-- Atomically increment a numeric value, creates 0 if doesn't exist
function ExternalStoreService:Increment(key: string, options: { amount: number?, expire: number? }?)
    assert(typeof(key) == "string" and #key > 0, "key must be a non-empty string")

    local send = TableUtils.Merge({ key = namespaceKey(key), amount = 1 }, options)
    local result = postRequest(`/store/increment`, send)
    if not result then
        return false, nil
    end
    return result.ok == true, result.value
end

function ExternalStoreService:Get(key: string)
    assert(typeof(key) == "string" and #key > 0, "key must be a non-empty string")

    local encodedKey = HttpService:UrlEncode(namespaceKey(key))
    local result = getRequest(`/store/get/{encodedKey}`)
    if not result then
        return false, nil, nil
    end
    if result.found then
        return true, result.value, result.ttl
    end
    return false, nil, nil
end

function ExternalStoreService:GetMany(keys: { string })
    assert(typeof(keys) == "table" and #keys > 0, "keys must be a non-empty array")

    local namespacedKeys = {}
    local reverseMap = {}
    for i, k in keys do
        local nk = namespaceKey(k)
        namespacedKeys[i] = nk
        reverseMap[nk] = k
    end
    local result = postRequest(`/store/getmany`, { keys = namespacedKeys })
    if not result then
        return false, nil
    end

    local unnamespacedFound = {}
    for nk, v in result.found do
        unnamespacedFound[reverseMap[nk]] = v
    end
    return true, unnamespacedFound
    -- return true, result.found -- { [key]: value }
end

-- Delete key
function ExternalStoreService:Delete(key: string)
    local result = postRequest(`/store/delete`, { key = namespaceKey(key) })
    return result and result.ok == true
end

return ExternalStoreService
