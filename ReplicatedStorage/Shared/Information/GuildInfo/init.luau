local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Images = require(FusionPackage:WaitForChild("Images"))

export type GuildShopProduct = {
    ProductId: string,
    DisplayName: string,
    Description: string?,
    Price: number,
    Currency: string?,
    Stock: number?
}

local GuildInfo = {}
GuildInfo.LevelData = require(script.LevelData)

GuildInfo.CostToCreate = 10000
GuildInfo.CostToCreateCurrency = "Gold"
GuildInfo.CreationLevelRequirement = 20
GuildInfo.JoinLevelRequirement = 10

GuildInfo.Roles = { -- Ordered ranks!
    "Member",
    "Officer",
    "Owner"
}

GuildInfo.RolePermissions = {
    ["Officer"] = {
        CanInvite = true,
        CanKick = false,
        CanBuy = false,
        CanEditRole = false,
        CanAnnounce = true,
        CanManageAnnouncements = false
    }
}

GuildInfo.DefaultMemberSlots = 10
GuildInfo.MemberSlotsPerLevelInterval = 2 -- every N levels
GuildInfo.MemberSlotsPerLevelGain = 2 -- slots gained each interval
GuildInfo.MaximumAnnouncementLength = 100
GuildInfo.MaximumNameLength = 15
GuildInfo.MaximumMottoLength = 25
GuildInfo.MinimumDonationAmount = 1000

GuildInfo.EXP_PER_QUEST_COMPLETE = 3
GuildInfo.MEMBER_EXP_PER_QUEST_COMPLETE = 6

GuildInfo.Products = {
    {
        ProductId = "EditGuildName",
        DisplayName = "Edit Guild Name",
        Icon = Images.Icons_26px.Edit,
        Description = "Customize your guild's name!",
        Price = 1000
    },
    {
        ProductId = "EditGuildColor",
        DisplayName = "Edit Guild Color",
        Icon = Images.Icons_26px.Edit,
        Description = "Customize your guild's color!",
        Price = 1000
    },
    {
        ProductId = "EditGuildMotto",
        DisplayName = "Edit Guild Motto",
        Icon = Images.Icons_26px.Edit,
        Description = "Customize your guild's motto!",
        Price = 1000
    },
    {
        ProductId = "EditGuildIcon",
        DisplayName = "Edit Guild Icon",
        Icon = Images.Icons_26px.Edit,
        Description = "Customize your guild's icon!",
        Price = 1000
    },
    {
        ProductId = "AddMemberSlot",
        DisplayName = "+1 Member Slot",
        Icon = Images.Icons_26px.Upgrade,
        Description = "Expand your guild's maximum member count!",
        Stock = 10
    }
}

function GuildInfo:GetNextLevelExp(level: number)
    return GuildInfo.LevelData:GetTotalLevelEXP(level) --GuildInfo.LevelData:GetLevelEXP(level + 1)
end

function GuildInfo:GetProductInfo(productId: string): GuildShopProduct?
    for _, productInfo in GuildInfo.Products do
        if productInfo.ProductId == productId then
            return productInfo
        end
    end
    return
end

function GuildInfo:GetProductPrice(productId: string, guildData: {}?): number?
    local productInfo = GuildInfo:GetProductInfo(productId)
    local guildData = guildData or {}
    local purchasedProducts = guildData.PurchasedProducts or {}
    local purchaseCount = purchasedProducts[productId] or 0

    if productId == "AddMemberSlot" then
        return 2000 * math.pow(2, purchaseCount)
    end
    return productInfo and productInfo.Price
end

return GuildInfo
