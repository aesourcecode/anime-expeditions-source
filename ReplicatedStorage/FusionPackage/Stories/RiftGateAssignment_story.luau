local RunService = game:GetService("RunService")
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
    GateAssignment = require(Package.Components.Game.RiftGateAssignment),
    GateMarker = require(Package.Components.Game.RiftGateMarker)
}
return function(target, parentScope: Fusion.Scope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)
    -- Isolated fixtures; this story never writes player data or invokes game actions.
    local assignment = scope:Value({
        Status = "Available",
        CloseSeconds = 20,
        RelocateCharges = 1,
        RelocateChargeCap = 1
    })
    local sessionTime = scope:Value(0)
    local placing = scope:Value(false)
    local opened = scope:Value(true)
    local canRelocate = scope:Computed(function(use)
        local data = use(assignment)
        if not data or data.Status == "Sealing" then
            return false
        end
        return (data.RelocateCharges or 0) > 0
    end)
    -- Fixture controls
    local function show(status)
        placing:set(false)
        sessionTime:set(0)
        opened:set(true)
        local current = peek(assignment)
        assignment:set(if status == "Empty"
            then nil
            else {
                Status = status,
                PathIndex = 2,
                CloseSeconds = 20,
                CloseStartedAt = 0,
                RelocateCharges = if current then current.RelocateCharges or 1 else 1,
                RelocateChargeCap = 1
            })
    end
    local accumulator = 0
    table.insert(
        scope,
        RunService.Heartbeat:Connect(function(dt)
            local data = peek(assignment)
            if not data or data.Status ~= "Sealing" then
                return
            end
            accumulator += dt
            if accumulator < 0.1 then
                return
            end
            local nextTime = peek(sessionTime) + accumulator
            accumulator = 0
            sessionTime:set(nextTime)
            if nextTime >= 20 then
                show("Return")
            end
        end)
    )
    local root = scope:Block({
        Name = "RiftGateStory",
        Size = UDim2.fromOffset(600, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Padding = UDim.new(0, 20),
        Parent = target,
        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Rift Gates • UI Preview",
                TextSize = 32,
                LayoutOrder = 1
            }),
            scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,
                [Children] = scope:ForPairs(
                    { "Available", "Sealing", "Return", "Idle", "Empty" },
                    function(use, scope: typeof(scope), index, status)
                        return index,
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(0, 44),
                                Text = status,
                                TextSize = 20,
                                Gradient = Colors.Gradients.Orange,
                                LayoutOrder = index,
                                [OnEvent("Activated")] = function()
                                    show(status)
                                end
                            })
                    end
                )
            }),
            Preview = scope:Computed(function(use, scope: typeof(scope))
                if not use(opened) then
                    return
                end
                if not use(assignment) then
                    return scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = "No gate assignment: the production panel is hidden.",
                        TextSize = 20,
                        TextWrapped = true,
                        LayoutOrder = 20
                    })
                end
                return scope:GateAssignment({
                    Assignment = assignment,
                    SessionTime = sessionTime,
                    CanRelocate = canRelocate,
                    IsPlacing = placing,
                    LayoutOrder = 20,
                    OnRelocate = function()
                        placing:set(true)
                    end
                })
            end),
            Controls = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalFlex = Enum.UIFlexAlignment.Fill,
                Padding = UDim.new(0, 8),
                LayoutOrder = 30,
                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 44),
                        Text = "Confirm Placement",
                        TextSize = 20,
                        Gradient = Colors.Gradients.Green,
                        Disabled = scope:Not(placing),
                        LayoutOrder = 10,
                        [OnEvent("Activated")] = function()
                            if not peek(placing) then
                                return
                            end
                            show(if peek(assignment).Status == "Return" then "Empty" else "Sealing")
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 44),
                        Text = "Cancel",
                        TextSize = 20,
                        LayoutOrder = 20,
                        [OnEvent("Activated")] = function()
                            placing:set(false)
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 44),
                        Text = "Close / Reopen",
                        TextSize = 20,
                        LayoutOrder = 30,
                        [OnEvent("Activated")] = function()
                            opened:set(not peek(opened))
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 44),
                        Text = "Toggle 0/1",
                        TextSize = 20,
                        LayoutOrder = 40,

                        [OnEvent("Activated")] = function()
                            local current = peek(assignment)
                            if not current then
                                return
                            end
                            local nextCharges = if (current.RelocateCharges or 1) > 0 then 0 else 1
                            local updated = table.clone(current)
                            updated.RelocateCharges = nextCharges
                            updated.RelocateChargeCap = 1
                            assignment:set(updated)
                        end
                    })
                }
            }),
            Marker = scope:Block({
                Size = UDim2.fromOffset(250, 106),
                AutomaticSize = Enum.AutomaticSize.None,
                LayoutOrder = 40,
                [Children] = scope:GateMarker({
                    PathIndex = 2,
                    IsSealing = true,
                    Remaining = 12,
                    Progress = 0.4
                })
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Preview controls simulate the server. No units are moved.",
                TextSize = 18,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                LayoutOrder = 50
            })
        }
    })
    return function()
        scope:doCleanup()
    end
end
