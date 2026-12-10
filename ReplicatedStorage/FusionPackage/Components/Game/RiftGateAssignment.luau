local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Bar = require(Package.Components.Base.Bar)
}

export type Assignment = {
    Status: "Available" | "Sealing" | "Return" | "Idle",
    CloseSeconds: number?,
    CloseStartedAt: number?,
    PathIndex: number?,
    GateNumber: number?,
    RelocateCharges: number?,
    RelocateChargeCap: number?
}

export type Properties = {
    Assignment: Fusion.UsedAs<Assignment>,
    SessionTime: Fusion.UsedAs<number>?,
    CanRelocate: Fusion.UsedAs<boolean>?,
    IsPlacing: Fusion.UsedAs<boolean>?,
    OnRelocate: () -> (),
    LayoutOrder: number?,
    Parent: Instance?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Assignment state
    local status = scope:KeyOf(props.Assignment, "Status")
    local duration = scope:KeyOf(props.Assignment, "CloseSeconds")
    local startedAt = scope:KeyOf(props.Assignment, "CloseStartedAt")
    local pathIndex = scope:KeyOf(props.Assignment, "PathIndex")
    local gateNumber = scope:KeyOf(props.Assignment, "GateNumber")
    local relocateCharges = scope:KeyOf(props.Assignment, "RelocateCharges")
    local relocateChargeCap = scope:KeyOf(props.Assignment, "RelocateChargeCap")
    local chargeText = scope:Computed(function(use)
        local charges = use(relocateCharges) or 0
        local cap = use(relocateChargeCap) or 1
        return `Relocations: {charges}/{cap}`
    end)
    local isSealing = scope:IsEqual(status, "Sealing")
    local isReturn = scope:IsEqual(status, "Return")
    local isIdle = scope:IsEqual(status, "Idle")
    local showTiming = isSealing
    local showButton = scope:Computed(function(use)
        if use(isSealing) then
            return false
        end
        if use(isIdle) and (use(relocateCharges) or 0) <= 0 then
            return false
        end
        return true
    end)
    local remaining = scope:Computed(function(use)
        local seconds = use(duration) or 0
        if not use(isSealing) then
            return seconds
        end
        local closeStartedAt = use(startedAt)
        if typeof(closeStartedAt) ~= "number" then
            return seconds
        end
        local elapsed = math.max(0, (use(props.SessionTime) or 0) - closeStartedAt)
        return math.max(0, seconds - elapsed)
    end)
    local progress = scope:Computed(function(use)
        local seconds = use(duration) or 0
        if seconds <= 0 then
            return 0
        end
        return math.clamp(1 - use(remaining) / seconds, 0, 1)
    end)
    local disabled = scope:Computed(function(use)
        return use(isSealing) or use(props.CanRelocate) ~= true or use(props.IsPlacing) == true
    end)
    local title = scope:Computed(function(use)
        if use(isIdle) then
            return use(chargeText)
        end
        if use(isReturn) then
            return "Gate Closed"
        end
        if use(isSealing) then
            return `Sealing Gate {use(gateNumber) or math.max(1, (use(pathIndex) or 2) - 1)}`
        end
        return `~{math.ceil(use(remaining))}s to Seal Gate`
    end)
    local timing = scope:Computed(function(use)
        local seconds = math.ceil(use(remaining))
        if typeof(use(startedAt)) ~= "number" then
            return "Moving to gate"
        end
        return if seconds > 0 then `{seconds}s Remaining` else "Finishing..."
    end)
    local buttonText = scope:Computed(function(use)
        if use(props.IsPlacing) then
            return if use(status) == "Available" then "Choose a Gate..." else "Choose a Position..."
        end
        return if use(status) == "Available" then "Move to Gate" else "Move Unit"
    end)

    -- Styling
    local gradient = scope:Computed(function(use)
        return if use(isReturn) then Colors.Gradients.Green else Colors.Gradients.Orange
    end)

    -- Callbacks
    local function onRelocate()
        if peek(disabled) then
            return
        end
        props.OnRelocate()
    end

    return scope:Block({
        Name = "RiftGateAssignment",
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,
        Parent = props.Parent,

        [Children] = {
            Summary = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                [Children] = {
                    Identity = scope:Block({
                        Size = UDim2.fromOffset(0, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 2),

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = title,
                                TextSize = 22,
                                TextGradient = gradient,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                RichText = false
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = timing,
                                Visible = showTiming,
                                TextSize = 18,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                LayoutOrder = 10
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = chargeText,
                                Visible = scope:Not(isIdle),
                                TextSize = 18,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                LayoutOrder = 20
                            })
                        }
                    }),
                    Action = scope:Computed(function(use, scope: typeof(scope))
                        if not use(showButton) then
                            return
                        end
                        return scope:PrimaryButton({
                            Name = "GateAction",
                            Size = UDim2.new(0.46, 0, 0, 52),
                            Text = buttonText,
                            TextSize = 22,
                            Icon = Images.Icons_26px.Move,
                            Gradient = gradient,
                            Disabled = disabled,
                            LayoutOrder = 20,

                            [Keys.Tooltip] = scope:Computed(function(use)
                                if use(status) ~= "Available" then
                                    return nil
                                end
                                return "Higher placement cost seals gates faster."
                            end),
                            [OnEvent("Activated")] = onRelocate
                        })
                    end)
                }
            }),
            Progress = scope:Computed(function(use, scope: typeof(scope))
                if not use(isSealing) or typeof(use(startedAt)) ~= "number" then
                    return
                end
                return scope:Bar({
                    Size = UDim2.new(1, 0, 0, 12),
                    Progress = progress,
                    Gradient = gradient,
                    Divisions = 0,
                    IdleShine = false,
                    ShineOnProgress = false,
                    LayoutOrder = 20
                })
            end)
        }
    })
end
