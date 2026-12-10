local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    IsFriend = require(Package.Components.Processors.IsFriend),
    UserInfoFromUserID = require(Package.Components.Processors.UserInfoFromUserID),
    UserThumbnailFromUserID = require(Package.Components.Processors.UserThumbnailFromUserID)
}

type Properties = {
    UserID: Fusion.UsedAs<number>?,
    MemberData: Fusion.UsedAs<{}>?,
    GuildData: Fusion.UsedAs<{}>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local userInfo = scope:UserInfoFromUserID(props.UserID)
    local thumbnail = scope:UserThumbnailFromUserID(props.UserID)
    local data = scope:Fallback(props.MemberData, scope:KeyOf(props.GuildData, "Members", props.UserID))
    local role = scope:KeyOf(data, "Role")
    local orderedRoles = Dependencies.Information.GuildInfo.Roles

    local nameLabel = scope:Computed(function(use, scope: typeof(scope))
        local username = use(userInfo.Username) or ""
        local displayName = use(userInfo.DisplayName) or ""

        if username ~= displayName then
            return `{displayName} (@{username})`
        end
        return username
    end)

    -- Permissions
    local isOwner = scope:IsEqual(role, "Owner")
    local rolePermissions = scope:KeyOf(Dependencies.Information.GuildInfo.RolePermissions, role)
    local canAnnounce = scope:Or(isOwner, scope:KeyOf(rolePermissions, "CanAnnounce"))
    local canInvite = scope:Or(isOwner, scope:KeyOf(rolePermissions, "CanInvite"))
    local canKick = scope:Or(isOwner, scope:KeyOf(rolePermissions, "CanKick"))
    local canBuy = scope:Or(isOwner, scope:KeyOf(rolePermissions, "CanBuy"))
    local canEditRole = scope:Or(isOwner, scope:KeyOf(rolePermissions, "CanEditRole"))
    local canManageAnnouncements = scope:Or(isOwner, scope:KeyOf(rolePermissions, "CanManageAnnouncements"))

    return {
        UserId = props.UserID,
        Role = role,
        OrderedRoles = orderedRoles,
        RoleIndex = scope:Output(table.find, orderedRoles, role),
        IsOwner = scope:IsEqual(role, "Owner"),
        Level = scope:KeyOf(data, "Level"),
        Exp = scope:KeyOf(data, "Exp"),
        Gold = scope:KeyOf(data, "DonatedGold"),

        Username = userInfo.Username,
        DisplayName = userInfo.DisplayName,
        NameLabel = nameLabel,
        Thumbnail = thumbnail,
        Friend = scope:IsFriend(props.UserID),

        RolePermissions = rolePermissions,
        CanAnnounce = canAnnounce,
        CanInvite = canInvite,
        CanKick = canKick,
        CanBuy = canBuy,
        CanEditRole = canEditRole,
        CanManageAnnouncements = canManageAnnouncements
    }
end

export type State = typeof(processor())
return processor
