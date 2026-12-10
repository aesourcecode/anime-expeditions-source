local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local Components = {
    TextPrompt = require(Package.Components.Prompts.Text)
}

type Properties = {
    GuildStates: GuildProcessor.State?,
    OnConfirm: (text: string) -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local guildStates = props.GuildStates

    -- States
    local textInput = scope:Value("")

    local textLength = scope:Length(textInput)
    local charactersLeft = scope:Computed(function(use, scope: typeof(scope))
        local maxLength = use(guildStates.MaximumAnnouncementLength)
        local textLength = use(textLength)
        return maxLength - textLength
    end)
    local isLengthAllowed = scope:Computed(function(use, scope: typeof(scope))
        local charactersLeft = use(charactersLeft)
        return charactersLeft >= 0
    end)
    local isEmpty = scope:Computed(function(use, scope: typeof(scope))
        local textInput = use(textInput) or ""
        local toCheck = string.gsub(textInput, " ", "")
        return toCheck == ""
    end)

    scope:TextPrompt({
        Input = textInput,

        Title = "Guild Announcement",
        Icon = Images.Icons_26px.Chat,
        Text = "What would you like to announce to your guild?",
        SubText = scope:Switch(isLengthAllowed)({
            [true] = scope:Computed(function(use, scope: typeof(scope))
                local charactersLeft = use(charactersLeft)
                local suffix = if charactersLeft ~= 1 then "s" else ""
                return `{charactersLeft} Character{suffix} Left`
            end),
            [false] = Utils.transparency(Utils.color("Exceeding Character Limit", Colors.Red), 0)
        }),
        PlaceholderText = "Announcement...",
        Disabled = scope:Or(isEmpty, scope:Not(isLengthAllowed)),
        AutoFocus = true,

        AcceptText = "Announce",
        OnAccept = function()
            props.OnConfirm(peek(textInput))
        end,
        OnCancel = function() end
    })
    return scope
end
