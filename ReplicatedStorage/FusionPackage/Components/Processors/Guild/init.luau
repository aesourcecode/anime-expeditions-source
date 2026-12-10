local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember)
local Components = {
    UserInfoFromUserID = require(Package.Components.Processors.UserInfoFromUserID),
    GuildColorProcessor = require(Package.Components.Processors.Guild.GuildColor),
    GuildMemberProcessor = GuildMemberProcessor
}

type Properties = {
    GuildData: Fusion.UsedAs<{}?>,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local guildInfo = Dependencies.Information.GuildInfo

    local level = scope:KeyOf(props.GuildData, "Level")
    local maxExp = scope:Output(guildInfo.GetNextLevelExp, guildInfo, level)

    -- Members
    local localPlayer = Players.LocalPlayer or {}
    local interval = guildInfo.MemberSlotsPerLevelInterval
    local gain = guildInfo.MemberSlotsPerLevelGain
    local defaultMemberSlots = guildInfo.DefaultMemberSlots

    local members = scope:Fallback(scope:KeyOf(props.GuildData, "Members"), {})
    local extraMemberSlots = scope:KeyOf(props.GuildData, "ExtraMemberSlots")
    local maxMemberSlots = scope:Computed(function(use, scope: typeof(scope))
        local defaultMemberSlots = use(defaultMemberSlots) or 10
        local extraMemberSlots = use(extraMemberSlots) or 0
        local level = use(level) or 1
        return defaultMemberSlots + (math.floor(level / interval) * gain) + extraMemberSlots
    end)

    local ownerUserId = scope:Computed(function(use, scope: typeof(scope))
        local members = use(members)

        for userId, memberData in members do
            if type(memberData) ~= "table" then
                continue
            end

            if memberData.Role == "Owner" then
                return userId
            end
        end
    end)
    local ownerUserInfo = scope:UserInfoFromUserID(ownerUserId)

    local memberStates = scope:ForPairs(members, function(use, scope: typeof(scope), userId: string, memberData)
        return userId,
            scope:GuildMemberProcessor({
                UserID = userId,
                MemberData = memberData
            })
    end)

    -- Icon
    local imageAssetId = scope:KeyOf(props.GuildData, "Image")
    local image = scope:Computed(function(use, scope: typeof(scope))
        local imageAssetId = use(imageAssetId)
        return `rbxassetid://{imageAssetId}`
    end)
    local isImageColored = scope:KeyOf(props.GuildData, "ColoredImage")

    -- Colors
    local colorPalette = scope:KeyOf(props.GuildData, "ColorPalette")
    local primaryColorHex = scope:Fallback(scope:KeyOf(colorPalette, "Primary"), Colors.Blue:ToHex())
    local primaryColor = scope:Output(Color3.fromHex, primaryColorHex)
    local colorStates = scope:GuildColorProcessor({
        Color = primaryColor
    })

    -- Announcements
    local announcements = scope:KeyOf(props.GuildData, "Announcements")
    local orderedAnnouncements = scope:Computed(function(use, scope: typeof(scope))
        local announcements = use(announcements) or {}
        local output = {}

        for _, announcementData in announcements do
            table.insert(output, announcementData)
        end
        table.sort(output, function(a, b)
            local pinTimeA, pinTimeB = a.PinnedAt, b.PinnedAt
            if (pinTimeA or pinTimeB) and pinTimeA ~= pinTimeB then
                if not pinTimeA or not pinTimeB then
                    return pinTimeA ~= nil
                end
                return pinTimeA > pinTimeB
            end
            local timeA, timeB = a.CreatedAt, b.CreatedAt
            if timeA ~= timeB then
                return timeA > timeB
            end
            return a.AuthorId < b.AuthorId
        end)
        return output
    end)

    return Utils.merge(colorStates, {
        Data = props.GuildData,
        HasGuild = scope:IsFilled(props.GuildData),
        ID = scope:KeyOf(props.GuildData, "Id"),
        Name = scope:KeyOf(props.GuildData, "Name"),
        Motto = scope:KeyOf(props.GuildData, "Motto"),
        Level = level,
        Exp = scope:KeyOf(props.GuildData, "Exp"),
        MaxExp = maxExp,
        Stats = scope:KeyOf(props.GuildData, "Stats"),
        Image = image,
        ColoredImage = isImageColored,
        Announcements = announcements,
        OrderedAnnouncements = orderedAnnouncements,

        VaultGold = scope:KeyOf(props.GuildData, "GoldVault"),
        MinimumDonationAmount = guildInfo.MinimumDonationAmount,
        MaximumAnnouncementLength = guildInfo.MaximumAnnouncementLength,
        MaximumMottoLength = guildInfo.MaximumMottoLength,
        MaximumNameLength = guildInfo.MaximumNameLength,

        Members = members,
        MemberStates = memberStates,
        MemberCount = scope:Length(members),
        MaxMemberCount = maxMemberSlots,
        LocalMemberStates = scope:GuildMemberProcessor({
            UserID = scope:ToString(localPlayer.UserId),
            GuildData = props.GuildData
        }),
        OwnerUserID = ownerUserId,
        OwnerDisplayName = scope:KeyOf(ownerUserInfo, "DisplayName"),
        OwnerUsername = scope:KeyOf(ownerUserInfo, "Username"),

        ColorPalette = colorPalette,

        -- Info
        CostToCreate = scope:KeyOf(guildInfo, "CostToCreate"),
        CostToCreateCurrency = scope:KeyOf(guildInfo, "CostToCreateCurrency")
    })
end

export type State = typeof(processor())
export type MemberState = GuildMemberProcessor.State
return processor
