local MarketplaceService = game:GetService("MarketplaceService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Information = require(ReplicatedStorage.Shared.Information)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GeneralUtils = require(ReplicatedStorage.Shared.Utils)
local Products = Information.Products.List

-- Gifting handling
local PendingGifts = {}
local PreparedOffers = {}

Players.PlayerRemoving:Connect(function(player)
    PreparedOffers[player] = nil
    PendingGifts[player.UserId] = nil
end)
local function addPendingGift(player: Player, giftingUserId: number, productKey: string, productInfo: {})
    PendingGifts[player.UserId] = {
        ProductKey = productKey,
        ProductId = productInfo.GiftingProductId or productInfo.ProductId,
        GiftingUserId = giftingUserId
    }
end

local function removePendingGift(player: Player)
    PendingGifts[player.UserId] = nil
end

-- Store handling
local function canPlayerBuyProduct(player: Player, productKey: string, isGifted: boolean): (boolean, string)
    local playerClass = PlayerClasses[player]
    local productInfo = Products[productKey]

    if not productInfo or not productInfo.ProductId then
        return false, `Could not find product`
    end

    if isGifted and (productInfo.GiftingDisabled or (productInfo.IsGamepass and not productInfo.GiftingProductId)) then
        return false, `This product can not be gifted!`
    end

    local canPurchase, message = Information:CanPurchaseProduct(player, productKey)
    if not canPurchase then
        return false, message
    end

    local isExpired = playerClass:IsProductExpired(productKey)
    if isExpired then
        return false, `This product has expired and you can no longer buy it!`
    end

    local maxPurchases = productInfo.IsGamepass and 1 or productInfo.MaxPurchases
    if maxPurchases then
        local purchaseAmount = playerClass:GetProductPurchaseAmount(productKey)
        warn(purchaseAmount, maxPurchases)
        if purchaseAmount >= maxPurchases then
            return false,
                (isGifted and `The player you're gifting has ` or `You have `)
                    .. `purchased the maximum amount of this product!`
        end
    end

    local success, reason = Nodes.PRODUCT_CAN_PURCHASE:InvokeSelf(player, productKey)
    if not success then
        return false, reason
    end
    return true
end

local function promptPurchase(player: Player, productKey: string, productInfo: {}, isGifting: boolean?)
    local productId = isGifting and productInfo.GiftingProductId or productInfo.ProductId
    if productInfo.IsGamepass and not isGifting then
        MarketplaceService:PromptGamePassPurchase(player, productId)
    else
        MarketplaceService:PromptProductPurchase(player, productId)
    end
end

-- Request purchasing/gifting a product
local function buyProduct(
    player: Player,
    productKey: string,
    giftingUserId: number?,
    action: string?,
    offerToken: string?
)
    local playerClass = PlayerClasses[player]
    local productInfo = Products[productKey]
    if not playerClass or not productInfo or not productInfo.ProductId then
        return false
    end

    local buyerOffer, offerMessage = Information:GetProductOffer(player, productKey)
    if not buyerOffer then
        playerClass:SendWarning(offerMessage)
        return false
    end
    local recipient = if giftingUserId then Players:GetPlayerByUserId(giftingUserId) else player
    if not recipient or not PlayerClasses[recipient] then
        return false
    end
    local offer = buyerOffer
    if giftingUserId then
        offer, offerMessage = Information:GetProductOffer(recipient, productKey, buyerOffer.Restricted)
        if not offer then
            playerClass:SendWarning(offerMessage)
            return false
        end
    end

    -- Bind the recipient and exact reward plan shown before opening the Roblox prompt.
    if action == "Preview" then
        local allowed, message = canPlayerBuyProduct(recipient, productKey, giftingUserId ~= nil)
        if not allowed then
            playerClass:SendWarning(message)
            return false
        end
        local token = HttpService:GenerateGUID(false)
        PreparedOffers[player] = {
            Token = token,
            Expires = os.clock() + 120,
            RecipientId = recipient.UserId,
            Offer = TableUtils.Copy(offer, true)
        }
        return { Token = token, Rewards = offer.DisplayRewards, DisplayName = productInfo.DisplayName }
    end
    if offer.ContainsRestricted then
        local prepared = PreparedOffers[player]
        if
            not prepared
            or prepared.Token ~= offerToken
            or prepared.Expires < os.clock()
            or prepared.RecipientId ~= recipient.UserId
            or prepared.Offer.ProductKey ~= productKey
            or prepared.Offer.Restricted ~= offer.Restricted
        then
            playerClass:SendWarning("Please reopen this product and review its contents.")
            return false
        end
        offer = prepared.Offer
    end
    local purchaseId = if giftingUserId
        then (productInfo.GiftingProductId or productInfo.ProductId)
        else productInfo.ProductId
    if offer.ContainsRestricted and playerClass:Get({ "PendingStorePurchases", tostring(purchaseId) }) then
        playerClass:SendWarning("Your previous purchase is still being processed.")
        return false
    end
    local function rememberOffer()
        if not offer.ContainsRestricted then
            return
        end
        local id = if giftingUserId
            then (productInfo.GiftingProductId or productInfo.ProductId)
            else productInfo.ProductId
        playerClass:ReconcileSet({ "PendingStorePurchases", tostring(id) }, {
            ProductKey = productKey,
            GiftingUserId = giftingUserId,
            Offer = offer
        })
        PreparedOffers[player] = nil
    end

    if not giftingUserId then
        removePendingGift(player)
        local canPurchase, msg = canPlayerBuyProduct(player, productKey)
        if canPurchase then
            rememberOffer()
            promptPurchase(player, productKey, productInfo)
            return true
        else
            playerClass:SendWarning(msg or `Purchase request failed!`)
        end
        return false
    end

    -- Check the buyer's policy without applying their ownership or purchase limits to the
    -- gift.
    local buyerEligible, buyerMessage = Information:CanPurchaseProduct(player, productKey)
    if not buyerEligible then
        playerClass:SendWarning(buyerMessage or "This product is unavailable for your account.")
        return false
    end

    -- Gifting
    local giftingPlayer = Players:GetPlayerByUserId(giftingUserId)
    if not giftingPlayer then
        playerClass:SendWarning(`Could not find the player you're gifting!`)
        return false
    end

    local canPurchase, msg = canPlayerBuyProduct(giftingPlayer, productKey, true)
    if canPurchase then
        rememberOffer()
        addPendingGift(player, giftingUserId, productKey, productInfo)
        promptPurchase(player, productKey, productInfo, true)
        return true
    else
        playerClass:SendWarning(msg or `Purchase request failed!`)
    end
    return false
end

-- Get product key name from a product Id
local function getProductKeyFromId(productId: number)
    for productKey, productInfo in Products do
        if productInfo.ProductId == productId then
            return productKey
        end
        if productInfo.GiftingProductId == productId then
            return productKey
        end
    end
end

-- Resolve once before granting anything, including nested products.
local function grantOffer(player: Player, offer: {})
    local playerClass = PlayerClasses[player]
    if #offer.Rewards > 0 then
        playerClass:AddRewardEntries(offer.Rewards, false, true, true)
    end
    for _, child in offer.GivenProducts do
        for _ = 1, child.Amount or 1 do
            grantOffer(player, child)
        end
    end
    playerClass:ApplyProductPurchase(offer.ProductKey)
    Nodes.PRODUCT_HANDLE_PURCHASE:FireSelf(player, offer.ProductKey)
end

local function rewardProduct(player: Player, productKey: string, params: {}?)
    local savedOffer = params and params.Offer
    local offer, message = Information:GetProductOffer(player, productKey, savedOffer and savedOffer.Restricted)
    assert(offer, message)
    if savedOffer then
        assert(savedOffer.ProductKey == productKey, "Product offer mismatch")
        assert(not offer.Restricted or savedOffer.Restricted, "Purchase eligibility changed; delivery deferred")
        offer = savedOffer
    end
    grantOffer(player, offer)
    return true
end

-- Send product to player that is offline
local function sendProductOffline(userId: number, productKey: string, offer: {}?)
    local sent = Nodes.SEND_DATA_MESSAGE:InvokeSelf(tostring(userId), {
        Type = "StoreProduct",
        ProductKey = productKey,
        Offer = offer
    })
    assert(sent == true, "Could not queue gift delivery")
end

-- Process purchase
MarketplaceService.ProcessReceipt = function(receiptInfo)
    local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
    if not player then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local productId = receiptInfo.ProductId
    local productKey = getProductKeyFromId(productId)
    local productInfo = Products[productKey]

    if not productInfo then
        warn("Process receipt, unknown ProductId", productId)
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local playerClass = PlayerClasses[player]
    local pendingGift = if playerClass then playerClass:Get({ "PendingStorePurchases", tostring(productId) }) else nil
    pendingGift = pendingGift or PendingGifts[player.UserId]

    if not playerClass then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local success, err = pcall(function()
        if pendingGift and (pendingGift.ProductKey == productKey) and pendingGift.GiftingUserId then
            local target = Players:GetPlayerByUserId(pendingGift.GiftingUserId)
            if target then
                rewardProduct(target, productKey, { Offer = pendingGift.Offer })
            else
                sendProductOffline(pendingGift.GiftingUserId, productKey, pendingGift.Offer)
            end
            playerClass:SendSuccess(`You gifted {productInfo.DisplayName}!`)
            playerClass:AddGiftedProduct(productKey, pendingGift.GiftingUserId)
        else
            rewardProduct(player, productKey, { Offer = pendingGift and pendingGift.Offer })
            playerClass:SendSuccess(`You bought {productInfo.DisplayName}!`)
        end
        removePendingGift(player)
        playerClass:ReconcileSet({ "PendingStorePurchases", tostring(productId) }, nil)
    end)

    if not success then
        warn("Process receipt failed for ", player.Name, "product:", productKey, "error", err)
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    return Enum.ProductPurchaseDecision.PurchaseGranted
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(
    userId: number,
    productId: number,
    wasPurchased: boolean
)
    if wasPurchased then
        return
    end
    local player = Players:GetPlayerByUserId(userId)
    local playerClass = player and PlayerClasses[player]
    if not playerClass then
        return
    end
    playerClass:ReconcileSet({ "PendingStorePurchases", tostring(productId) }, nil)
    removePendingGift(player)
end)

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(
    player: Player,
    gamePassId: number,
    wasPurchased: boolean
)
    if not wasPurchased then
        return
    end

    local isOwned = MarketplaceService:UserOwnsGamePassAsync(player.UserId, gamePassId)
    if not isOwned then
        return
    end

    local playerClass = PlayerClasses[player]
    local productKey = getProductKeyFromId(gamePassId)

    if not productKey then
        return
    end

    local amount = playerClass:GetProductPurchaseAmount(productKey)
    if amount <= 0 then
        rewardProduct(player, productKey)
    end
end)

-- Update Session Boosts when player purchased premium
Players.PlayerMembershipChanged:Connect(function(player: Player)
    local playerClass = PlayerClasses[player]
    if not playerClass then
        return
    end

    playerClass:UpdateSessionBoosts()
end)

-- Verify gamepasses bought by player are stored in their product data (in case they buy
-- pass while not in game from store)
local function handlePlayerPasses(player: Player, playerClass: PlayerClasses.Class)
    for productKey, productInfo in Products do
        if not productInfo.IsGamepass then
            continue
        end
        if not productInfo.ProductId then
            continue
        end

        if GeneralUtils:CheckUserGamepass(player, productInfo.ProductId) then
            if not playerClass then
                continue
            end
            local amount = playerClass:GetProductPurchaseAmount(productKey)
            if amount <= 0 then
                rewardProduct(player, productKey)
            end
        end
    end
end

-- Handle any products with a timer assigned
local function handleTimedProducts(player: Player, playerClass: PlayerClasses.Class)
    Information:WaitForSync()
    for productKey, productInfo in Products do
        local resetProductKey = playerClass:GetProductKey(productKey)

        local timer: number? = productInfo.Timer
        local startTime: number? = productInfo.StartTime
        local timedOnJoin: boolean? = productInfo.TimedOnJoin

        local productData: {} = playerClass:GetProductData(productKey)
        local currentTime: number = os.time()

        if not timer then
            continue
        end

        if not productData or not productData.StartTime then
            local startTime = startTime or currentTime
            local expireTime = startTime + timer

            playerClass:ReconcileSet({ "Products", resetProductKey, "StartTime" }, startTime)
            playerClass:ReconcileSet({ "Products", resetProductKey, "ExpireTime" }, expireTime)
        end
    end
end

local function bindPlayerClass(player: Player, playerClass: PlayerClasses.Class)
    task.spawn(handlePlayerPasses, player, playerClass)
    task.spawn(handleTimedProducts, player, playerClass)
end
Nodes.BIND_TO_PLAYER_CLASSES:InvokeSelf(bindPlayerClass)

-- Server
Nodes.REWARD_STORE_PRODUCT:IgnoreClient()
Nodes.REWARD_STORE_PRODUCT:Connect(rewardProduct)

Nodes.SEND_OFFLINE_PRODUCT:IgnoreClient()
Nodes.SEND_OFFLINE_PRODUCT:Connect(sendProductOffline)

-- Server & Client
Nodes.STORE_PURCHASE_PRODUCT:HandleRequest(buyProduct)
