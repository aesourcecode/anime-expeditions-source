local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Button = require(Package.Components.Base.Button)
local Components = {
    Button = Button,
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    UserInfoFromUserID = require(Package.Components.Processors.UserInfoFromUserID),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions)
}

export type Properties = Button.Properties & {
    Key: Fusion.UsedAs<string | number>?,
    Value: Fusion.UsedAs<number>?,
    OnViewProfile: ((username: string) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Recycled leaderboard rows own a fresh control and dropdown for each key.
    return scope:Computed(function(use, scope: typeof(scope))
        local key = use(props.Key)
        local members = {}
        local seen = {}

        if type(key) ~= "string" and type(key) ~= "number" then
            key = ""
        end

        for _, token in string.split(tostring(key), ",") do
            local digits = string.match(token, "^%s*(%d+)%s*$")
            local userId = digits and tonumber(digits)

            if userId and userId > 0 and userId < math.huge and userId % 1 == 0 and not seen[userId] then
                seen[userId] = true
                local userInfo = scope:UserInfoFromUserID(userId)

                table.insert(members, {
                    Info = userInfo,
                    Username = scope:Fallback(userInfo.Username, "Unavailable"),
                    Disabled = scope:Not(userInfo.IsLoaded)
                })
            end
        end

        local usernames = scope:Computed(function(use)
            local names = {}

            for _, member in members do
                table.insert(names, use(member.Username))
            end

            return if #names > 0 then table.concat(names, ", ") else "Unavailable"
        end)
        local isInteractive = scope:Computed(function(use)
            if #members == 1 then
                return use(members[1].Info.IsLoaded)
            end

            return #members > 1
        end)

        -- Styling
        local isHovering = scope:Value(false)
        local tooltipText = scope:Computed(function(use)
            local hint = if #members > 1 then "Choose a Player" else "View Profile"
            if not use(isInteractive) then
                hint = "Player information unavailable or loading"
            end

            return use(usernames) .. "\n" .. Utils.transparency(`Score: {use(props.Value) or 0}`, 0.25) .. "\n" .. hint
        end)

        -- Functions
        local function viewProfile(member)
            local username = peek(member.Info.Username)
            if not peek(member.Info.IsLoaded) or type(username) ~= "string" or username == "" then
                return
            end

            local onViewProfile = props.OnViewProfile or Actions.OpenProfile
            onViewProfile(username)
        end

        local dropdownScope
        local function closeDropdown()
            if dropdownScope then
                local currentScope = dropdownScope
                dropdownScope = nil
                currentScope:doCleanup()
            end
        end

        local function activate()
            closeDropdown()

            if #members == 1 then
                viewProfile(members[1])
                return
            end
            if #members == 0 then
                return
            end

            local actions = {}
            for _, member in members do
                table.insert(actions, {
                    Size = UDim2.new(1, 0, 0, 40),
                    Text = member.Username,
                    TextSize = 18,
                    Color = Colors.Gray,
                    Disabled = member.Disabled,
                    OnActivated = function()
                        viewProfile(member)
                    end
                })
            end

            dropdownScope = scope:DropdownActionsPrompt({
                UniqueID = "LeaderboardPlayerSelection",
                Size = UDim2.fromOffset(280, 0),
                Actions = actions,

                OnClose = function()
                    dropdownScope = nil
                end
            })
        end

        return scope:Button({
            Name = "PlayerName",
            Size = UDim2.fromScale(0, 1),
            DisableScaling = true,
            Interactable = isInteractive,
            LayoutOrder = props.LayoutOrder,
            Parent = props.Parent,

            [Keys.Tooltip] = tooltipText,
            [Keys.TooltipPosition] = Vector2.new(0.5, 0),

            [OnEvent("Activated")] = activate,
            [OnEvent("MouseEnter")] = function()
                isHovering:set(true)
            end,
            [OnEvent("MouseLeave")] = function()
                isHovering:set(false)
            end,

            Content = scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 1),
                Text = usernames,
                TextSize = 18,
                TextTransparency = scope:Switch(isHovering)({
                    [true] = 0,
                    Default = 0.25
                }),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.SplitWord
            }),

            [Children] = {
                props[Children],

                scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }
        })
    end)
end
