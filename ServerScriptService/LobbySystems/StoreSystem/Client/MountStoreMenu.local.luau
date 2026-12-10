local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Actions = require(FusionPackage.Actions)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Store = require(FusionPackage.Components.Menu.Store),
    ConfirmationPrompt = require(FusionPackage.Components.Prompts.Confirmation),
    PlayerSelectionPrompt = require(FusionPackage.Components.Prompts.PlayerSelection)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)

Nodes.REGISTER_MENU:InvokeSelf("Shop", isEnabled)

local screenGui = scope:ScreenGui({
    Name = "Shop",
    DisplayOrder = 10,

    [Children] = scope:Computed(function(use, scope: typeof(scope))
        if use(isEnabled) then
            return scope:Store({})
        end
    end)
})

local function promptGiftPlayerSelection(): Player?
    local thread = coroutine.running()

    scope:PlayerSelectionPrompt({
        Title = "Gift Recipient",
        OnSelect = function(player: Player)
            coroutine.resume(thread, player)
        end,
        OnCancel = function()
            coroutine.resume(thread)
        end
    })
    return coroutine.yield(thread)
end

scope:BindAction("StoreGiftProduct", function(product: string, productId: number)
    local player = promptGiftPlayerSelection()
    if not player then
        return
    end

    Actions.StorePurchaseProduct(product, productId, player.UserId)
end)
scope:BindAction("StorePurchaseProduct", function(product: string, productId: number, giftingUserId: number?)
    local offer, message = Information:GetProductOffer(Players.LocalPlayer, product)
    if not offer then
        return false
    end
    local token
    if offer.ContainsRestricted then
        local previewRequest = Nodes.STORE_PURCHASE_PRODUCT:Request(product, giftingUserId, "Preview")
        previewRequest:Timeout(10)
        local preview = previewRequest:Wait()
        if typeof(preview) ~= "table" or not preview.Token then
            return false
        end
        token = preview.Token
        if giftingUserId then
            local recipient = Players:GetPlayerByUserId(giftingUserId)
            if not recipient then
                return false
            end
            local lines = {}
            for _, reward in preview.Rewards do
                local name = Information:GetAssetDisplayName(reward.Asset) or reward.Asset
                table.insert(lines, `{reward.Amount or 1}x {name}`)
            end
            local thread = coroutine.running()
            local answered = false
            local function respond(accepted)
                if answered then
                    return
                end
                answered = true
                task.spawn(thread, accepted)
            end
            scope:ConfirmationPrompt({
                Title = "Gift Contents",
                Text = `{recipient.DisplayName} will receive:\n{table.concat(lines, "\n")}`,
                AcceptText = "Continue",
                OnAccept = function()
                    respond(true)
                end,
                OnCancel = function()
                    respond(false)
                end
            })
            if not coroutine.yield() then
                return false
            end
        end
    end
    local requestSignal = Nodes.STORE_PURCHASE_PRODUCT:Request(product, giftingUserId, "Purchase", token)
    requestSignal:Timeout(10)
    return requestSignal:Wait()
end)
scope:BindAction("StorePreviewProduct", function(product: string, productId: number)
    local offer = Information:GetProductOffer(Players.LocalPlayer, product)
    if not offer then
        return
    end
    Actions.PromptObtainedRewards(offer.DisplayRewards, true)
end)
