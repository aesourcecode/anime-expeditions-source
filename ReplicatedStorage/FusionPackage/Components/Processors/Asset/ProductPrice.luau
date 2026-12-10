local MarketplaceService = game:GetService("MarketplaceService")

local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local cache = {}

local function cacheResults(key: any, value: any)
    cache[key] = value

    task.delay(5 * 60, function()
        cache[key] = nil
    end)
end

return function(scope: Fusion.Scope, productId: Fusion.UsedAs<number>, productType: Fusion.UsedAs<Enum.InfoType>?)
    local scope = innerScope(scope, Fusion, State)
    local context = RenderContext.get(scope)

    local price = scope:Value()
    local fetchThread
    local requestVersion = 0
    local disposed = false

    local function cancelFetch()
        requestVersion += 1
        local thread = fetchThread
        fetchThread = nil
        if thread then
            pcall(task.cancel, thread)
        end
    end

    local function isCurrentRequest(version)
        return not disposed and version == requestVersion and (context == nil or peek(context.Active))
    end

    local function fetchPrice()
        if disposed then
            return
        end
        cancelFetch()
        if context and not peek(context.Active) then
            price:set(nil)
            return
        end

        local productType = peek(productType) or Enum.InfoType.Product
        local productId = peek(productId)

        if cache[productId] then
            price:set(cache[productId])
            return
        end

        price:set(nil)
        if not productId then
            return
        end

        local version = requestVersion
        -- Publish the handle before running: a synchronous completion must not leave a
        -- finished coroutine in fetchThread.
        fetchThread = coroutine.create(function()
            local success, result
            local attempts = 0

            repeat
                attempts += 1
                success, result = pcall(MarketplaceService.GetProductInfo, MarketplaceService, productId, productType)
                -- Cancellation may fail for a coroutine currently in an API call. A
                -- monotonically changing token also handles A -> B -> A.
                if not isCurrentRequest(version) then
                    return
                end
            until attempts >= 5 or (success and result and result.PriceInRobux)

            if success and result then
                cacheResults(productId, result.PriceInRobux)
                price:set(result.PriceInRobux)
            end

            if version == requestVersion then
                fetchThread = nil
            end
        end)
        task.spawn(fetchThread)
    end

    scope:Observer(productType):onChange(fetchPrice)
    if context then
        scope:Observer(context.Active):onChange(fetchPrice)
        scope:Observer(context.Generation):onChange(fetchPrice)
    end
    scope:Observer(productId):onBind(fetchPrice)

    table.insert(scope, function()
        disposed = true
        cancelFetch()
    end)

    return price
end
