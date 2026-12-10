local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Dependencies = require(FusionPackage.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(FusionPackage.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(FusionPackage.Components.Base.ScreenGui),
    Guild = require(FusionPackage.Components.Menu.Guild),
    Guildless = require(FusionPackage.Components.Menu.Guildless)
}

local scope = scoped(Fusion, State, Components)
local isEnabled = scope:Value(false)
local isInGuild = scope:IsValid(Dependencies.GuildData, "table")
Nodes.REGISTER_MENU:InvokeSelf("Guild", isEnabled)

-- scope:Observer(isEnabled):onChange(function() if peek(isEnabled) and
-- Config.Values.DisableGuild then Nodes.CLIENT_WARN:FireSelf("Guilds are temporarily
-- disabled!") isEnabled:set(false) end end)

local screenGui = scope:ScreenGui({
    Name = "Guild",
    DisplayOrder = 10,

    [Children] = {
        Guild = scope:Computed(function(use, scope: typeof(scope))
            if Dependencies.Information.GuildDisabled then
                isEnabled:set(false)
                return
            end

            if use(isEnabled) and use(isInGuild) then
                return scope:Guild({})
            end
        end),
        Guildless = scope:Computed(function(use, scope: typeof(scope))
            if Dependencies.Information.GuildDisabled then
                isEnabled:set(false)
                return
            end

            if use(isEnabled) and not use(isInGuild) then
                return scope:Guildless({})
            end
        end)
    }
})

scope:BindAction(
    "CreateGuild",
    function(name: string, motto: string, image: string, primaryColor: string, isImageColored: boolean)
        Nodes.GUILD_CREATE:FireServer({
            Name = name,
            Motto = motto,
            Image = image,
            ColoredImage = isImageColored,
            ColorPalette = {
                Primary = primaryColor
            }
        })
    end
)
scope:BindAction("LeaveGuild", function()
    Nodes.GUILD_LEAVE:FireServer()
end)
scope:BindAction("DisbandGuild", function()
    Nodes.GUILD_DISBAND:FireServer()
end)
scope:BindAction("AcceptGuildInvite", function(guildId: string)
    Nodes.GUILD_ACCEPT:FireServer(guildId)
end)
scope:BindAction("DeclineGuildInvite", function(guildId: string)
    Nodes.GUILD_DECLINE:FireServer(guildId)
end)

scope:BindAction("SendGuildInvite", function(username: string)
    Nodes.GUILD_INVITE:FireServer(username)
end)
scope:BindAction("KickGuildMember", function(userId: number)
    Nodes.GUILD_KICK:FireServer(userId)
end)
scope:BindAction("ChangeGuildMemberRole", function(userId: number, newRole: string)
    Nodes.GUILD_SETROLE:FireServer(userId, newRole)
end)

scope:BindAction("SendGuildAnnouncement", function(announcement: string)
    Nodes.GUILD_ADDANNOUNCEMENT:FireServer(announcement)
end)
scope:BindAction("PinGuildAnnouncement", function(announcementId: string)
    Nodes.GUILD_PINANNOUNCEMENT:FireServer(announcementId)
end)
scope:BindAction("ClearGuildAnnouncement", function(announcementId: string)
    Nodes.GUILD_REMOVEANNOUNCEMENT:FireServer(announcementId)
end)

scope:BindAction("PurchaseGuildProduct", function(productId: string, ...: any)
    Nodes.GUILD_BUYPRODUCT:FireServer(productId, ...)
end)
scope:BindAction("DonateToGuildVault", function(currency: string, amount: number)
    Nodes.GUILD_DONATEGOLD:FireServer(amount)
end)
scope:BindAction("FetchGuildLeaderboard", function(category: string)
    local categoryKeys = {
        Gold = "GuildGoldDonated",
        Exp = "GuildExp"
    }
    local requestSignal = Nodes.LEADERBOARD_GET:Request(categoryKeys[category])
    requestSignal:Timeout(5)
    return requestSignal:Wait()
end)

Nodes.IS_IN_GUILD:Connect(function()
    return peek(isInGuild)
end)
