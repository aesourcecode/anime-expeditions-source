local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember)
}

type Properties = {
    GuildStates: GuildProcessor.State,
    AnnouncementData: Fusion.UsedAs<{
        Id: string,
        Message: string,
        AuthorId: number,
        CreatedAt: number,
        PinnedAt: number?
    }>?,
    [any]: any
}

local function processor(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    local id = scope:KeyOf(props.AnnouncementData, "Id")
    local message = scope:KeyOf(props.AnnouncementData, "Message")
    local userId = scope:KeyOf(props.AnnouncementData, "AuthorId")
    local sendTime = scope:KeyOf(props.AnnouncementData, "CreatedAt")
    local pinTime = scope:KeyOf(props.AnnouncementData, "PinnedAt")
    local isPinned = scope:IsValid(pinTime)
    local formattedTime = scope:Output(os.date, "%b %d, %Y (%I:%M %p)", sendTime)

    local memberStates = scope:GuildMemberProcessor({
        GuildData = guildStates.Data,
        UserID = userId
    })

    return Utils.merge(memberStates, {
        ID = id,
        Message = message,
        UserId = userId,
        Time = sendTime,
        PinTime = pinTime,
        Pinned = isPinned,
        Gradient = guildStates.BrightGradient,
        FormattedTime = formattedTime,
        FormattedInfo = scope:Computed(function(use, scope: typeof(scope))
            local username = use(memberStates.Username)
            local formattedTime = use(formattedTime)
            return `@{username} at {formattedTime}`
        end)
    })
end

export type State = typeof(processor())
return processor
