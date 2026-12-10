local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    ProductPrice = require(Package.Components.Processors.Asset.ProductPrice),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    AssetStates: AssetDataProcessor.State?
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
    local resetKey = scope:KeyOf(assetStates.Info, "PurchaseResetKey")
    local productKey = scope:Computed(function(use)
        local asset = use(assetStates.Asset) or ""
        local resetKey = use(resetKey) or ""
        return asset .. resetKey
    end)

    local productData = scope:TKeyOf(Dependencies.PlayerData, { "Products", productKey })
    local timerStart = scope:TKeyOf(productData, { "StartTime" })
    local timerEnd = scope:TKeyOf(productData, { "ExpireTime" }, math.huge)
    local timerDuration = scope:Computed(function(use)
        local timerStart = use(timerStart)
        local timerEnd = use(timerEnd)
        if not timerStart or math.isinf(timerEnd) then
            return math.huge
        end
        return timerEnd - timerStart
    end)
    local timeLeft = scope:Computed(function(use)
        local timerEnd = use(timerEnd)
        local osTime = use(Shared.ServerTime)
        return math.max(timerEnd - osTime, 0)
    end)
    local isActive = scope:Computed(function(use)
        local timeLeft = use(timeLeft)
        return timeLeft and math.isfinite(timeLeft) and timeLeft > 0
    end)

    return {
        TimerStart = timerStart,
        TimerEnd = timerEnd,
        TimerDuration = timerDuration,
        TimeLeft = timeLeft,
        IsActive = isActive
    }
end

export type State = typeof(processor())
return processor
