local Package = script:FindFirstAncestor("FusionPackage")
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RiftStatus = require(Package.Components.Menu.PartyView.RiftStatus),
    RiftStatusProcessor = require(Package.Components.Processors.RiftStatus)
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    local now = scope:Value(7201)
    local count = scope:Value(0)
    local hourStart = scope:Value(7200)
    local inProgress = scope:Value(nil)
    local amount = scope:Value(1)
    local ready = scope:Value(true)
    local opened = scope:Value(true)
    local narrow = scope:Value(false)
    local status = scope:RiftStatusProcessor({
        Now = now,
        Fixture = {
            Ready = ready,
            HourStart = hourStart,
            Count = count,
            InProgress = inProgress,
            StoneAmount = amount,
            StoneName = "Wolf Prayer Stone",
            RewardName = "Wolf"
        }
    })
    local function reset()
        now:set(7201)
        count:set(0)
        hourStart:set(7200)
        inProgress:set(nil)
        amount:set(1)
        ready:set(true)
        opened:set(true)
    end
    local controls = {
        { "Reset", reset },
        {
            "Clear Once",
            function()
                count:set(math.min(2, peek(count) + 1))
            end
        },
        {
            "At Limit",
            function()
                count:set(2)
            end
        },
        {
            "Before Reset",
            function()
                now:set(10799)
                count:set(2)
            end
        },
        {
            "Next Hour",
            function()
                now:set(10800)
            end
        },
        {
            "Stone On / Off",
            function()
                amount:set(if peek(amount) > 0 then 0 else 1)
            end
        },
        {
            "Loading",
            function()
                ready:set(not peek(ready))
            end
        },
        {
            "In Progress",
            function()
                inProgress:set(if peek(inProgress) then nil else peek(hourStart))
            end
        },
        {
            "Narrow",
            function()
                narrow:set(not peek(narrow))
            end
        },
        {
            "Close / Reopen",
            function()
                opened:set(not peek(opened))
            end
        }
    }
    scope:New "Frame" {
        Name = "RiftStatusStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.LightBlack,
        Parent = target,
        [Children] = {
            scope:Block({
                Size = UDim2.new(1, -32, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromOffset(16, 16),
                FillDirection = Enum.FillDirection.Horizontal,
                Wraps = true,
                Padding = UDim.new(0, 8),
                [Children] = scope:ForPairs(controls, function(use, scope, index, control)
                    return index,
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(146, 36),
                            Text = control[1],
                            TextSize = 16,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = index,
                            [OnEvent("Activated")] = control[2]
                        })
                end)
            }),
            scope:Block({
                Name = "Canvas",
                Size = scope:Computed(function(use)
                    return UDim2.fromOffset(if use(narrow) then 360 else 720, 0)
                end),
                AutomaticSize = Enum.AutomaticSize.Y,
                Position = UDim2.fromScale(0.5, 0.55),
                AnchorPoint = Vector2.new(0.5, 0.5),
                Padding = UDim.new(0, 12),
                [Children] = {
                    scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "Rift Progress",
                        TextSize = 26
                    }),
                    Preview = scope:Computed(function(use, scope)
                        if not use(opened) then
                            return
                        end
                        return scope:RiftStatus({ Status = status, LayoutOrder = 2 })
                    end)
                }
            }),
            scope:StyledTextLabel({
                Size = UDim2.new(1, -32, 0, 40),
                Position = UDim2.new(0, 16, 1, -48),
                Text = "Isolated preview. Controls never change player data or spend items.",
                TextSize = 16,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium)
            })
        }
    }
    return function()
        scope:doCleanup()
    end, {
        Status = status,
        Now = now,
        Count = count,
        HourStart = hourStart,
        Amount = amount,
        Ready = ready,
        Opened = opened,
        Narrow = narrow,
        Reset = reset
    }
end
