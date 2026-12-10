local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local Processor = require(Package.Components.Processors.RiftStatus)
local Rules = require(ReplicatedStorage.Shared.RiftRules)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Components = {
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    Status: Processor.State,
    LayoutOrder: number?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local status = props.Status
    local clearText = scope:Computed(function(use)
        if not use(status.Ready) then
            return "Loading Rift Progress..."
        end
        local remaining = use(status.Remaining)
        return `{remaining}/{Rules.MaxClears} Clears Left`
    end)
    local resetText = scope:Computed(function(use)
        if not use(status.Ready) then
            return nil
        end
        local seconds = use(status.ResetSeconds) or 0
        local text = string.format("Resets in %d:%02d", math.floor(seconds / 60), seconds % 60)
        if use(status.InProgress) then
            return text .. " · Run in progress"
        end
        return text
    end)
    local stoneText = scope:Computed(function(use)
        if not use(status.Ready) or not use(status.StoneName) then
            return nil
        end
        if (use(status.StoneAmount) or 0) < 1 then
            return nil
        end
        if use(status.Remaining) == 0 then
            return "Prayer Stone Saved"
        end
        return `Next Win: {use(status.RewardName)} Guaranteed`
    end)
    local stoneExplanation = scope:Computed(function(use)
        if not use(status.StoneName) then
            return nil
        end
        return `Uses one {use(status.StoneName)} on your next eligible win. Kept on losses; pity is preserved.`
    end)

    return scope:DarkGrayBlock({
        Name = "RiftProgress",
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 6),
        CornerRadius = UDim.new(0, 6),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16),
                PaddingTop = UDim.new(0, 12),
                PaddingBottom = UDim.new(0, 12)
            },
            scope:StyledTextLabel({
                Name = "Clears",
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = clearText,
                TextSize = 20,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                TextColor3 = scope:Computed(function(use)
                    return if use(status.Ready) and use(status.Remaining) == 0 then Colors.LightYellow else Colors.White
                end),
                LayoutOrder = 1
            }),
            Reset = scope:Computed(function(use, scope: typeof(scope))
                if not use(resetText) then
                    return
                end
                return scope:StyledTextLabel({
                    Name = "Reset",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = resetText,
                    TextSize = 16,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium),
                    TextTransparency = 0.2,
                    LayoutOrder = 2
                })
            end),
            PrayerStone = scope:Computed(function(use, scope: typeof(scope))
                if not use(stoneText) then
                    return
                end
                return scope:StyledTextLabel({
                    Name = "PrayerStone",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = stoneText,
                    TextSize = 18,
                    TextWrapped = true,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                    TextColor3 = scope:Computed(function(use)
                        return if (use(status.StoneAmount) or 0) > 0 then Colors.LightYellow else Colors.White
                    end),
                    LayoutOrder = 3,
                    [Keys.Tooltip] = stoneExplanation
                })
            end)
        }
    })
end
