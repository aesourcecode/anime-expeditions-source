local RunService = game:GetService("RunService")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    AttackWarning = require(Package.Components.Game.AttackWarning),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PrimaryButton = require(Package.Components.Base.PrimaryButton)
}

local Cases = {
    { Label = "ERUPTION", Title = "Eruption", Duration = 2.5 },
    { Label = "ROAR", Title = "Roar", Duration = 1.5 },
    { Label = "BREAK GAZE", Title = "Break Gaze", Duration = 5 },
    { Label = "A Longer Attack Warning", Title = "Long Name", Duration = 5 }
}

return function(target, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Isolated preview state
    local selected = scope:Value(1)
    local elapsed = scope:Value(0.8)
    local running = scope:Value(false)
    local compact = scope:Value(false)
    local current = scope:Computed(function(use)
        return Cases[use(selected)]
    end)
    local remaining = scope:Computed(function(use)
        return math.max(0, use(current).Duration - use(elapsed))
    end)
    local impact = scope:Computed(function(use)
        return use(elapsed) >= use(current).Duration
    end)
    local transparency = scope:Computed(function(use)
        return math.clamp((use(elapsed) - use(current).Duration) / 0.45, 0, 1)
    end)

    -- Layout
    local targetSize = scope:PropertyOf(target, "AbsoluteSize")
    local previewScale = scope:Computed(function(use)
        local size = use(targetSize) or Vector2.new(900, 600)
        return math.min(1, size.X / 760, size.Y / 480)
    end)

    -- Callbacks
    local function selectCase(index)
        selected:set(index)
        elapsed:set(0)
        running:set(false)
    end

    local function replay()
        elapsed:set(0)
        running:set(true)
    end

    table.insert(
        scope,
        RunService.Heartbeat:Connect(function(deltaTime)
            if not peek(running) then
                return
            end
            local finish = peek(current).Duration + 0.45
            local time = math.min(finish, peek(elapsed) + deltaTime)
            elapsed:set(time)
            if time >= finish then
                running:set(false)
            end
        end)
    )

    scope:Block({
        Name = "AttackWarningStory",
        Size = UDim2.fromOffset(700, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        Padding = UDim.new(0, 16),
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = previewScale
            },
            scope:StyledTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = "Ancient One Attack Warnings",
                TextSize = 32,
                LayoutOrder = 10
            }),
            scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 10),
                LayoutOrder = 20,

                [Children] = scope:ForPairs(Cases, function(use, scope, index, case)
                    return index,
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(160, 48),
                            Text = case.Title,
                            TextSize = 22,
                            Gradient = scope:Computed(function(use)
                                return if use(selected) == index then Colors.Gradients.Green else Colors.Gradients.Gray
                            end),
                            LayoutOrder = index,

                            [OnEvent("Activated")] = function()
                                selectCase(index)
                            end
                        })
                end)
            }),
            scope:New "Frame" {
                Name = "PreviewCanvas",
                Size = UDim2.fromOffset(700, 172),
                BackgroundColor3 = Color3.fromRGB(56, 68, 60),
                BorderSizePixel = 0,
                LayoutOrder = 30,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 8)
                    },
                    scope:AttackWarning({
                        Label = scope:Computed(function(use)
                            return use(current).Label
                        end),
                        Remaining = remaining,
                        Impact = impact,
                        Transparency = transparency,
                        Color = Color3.fromRGB(120, 244, 170),
                        UIScale = scope:Computed(function(use)
                            return if use(compact) then 0.85 else 1
                        end),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5)
                    })
                }
            },
            scope:Block({
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 10),
                LayoutOrder = 40,

                [Children] = {
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Replay",
                        TextSize = 22,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = replay
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = scope:Computed(function(use)
                            return if use(running) then "Pause" else "Resume"
                        end),
                        TextSize = 22,
                        Gradient = Colors.Gradients.Gray,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = function()
                            running:set(not peek(running))
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = "Impact",
                        TextSize = 22,
                        Gradient = Colors.Gradients.Gray,
                        LayoutOrder = 30,

                        [OnEvent("Activated")] = function()
                            running:set(false)
                            elapsed:set(peek(current).Duration)
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(160, 48),
                        Text = scope:Computed(function(use)
                            return if use(compact) then "Scale: 85%" else "Scale: 100%"
                        end),
                        TextSize = 22,
                        Gradient = Colors.Gradients.Gray,
                        LayoutOrder = 40,

                        [OnEvent("Activated")] = function()
                            compact:set(not peek(compact))
                        end
                    })
                }
            }),
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = "Preview only. Replay checks the countdown, impact, and complete fade.",
                TextSize = 20,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                TextWrapped = true,
                LayoutOrder = 50
            })
        }
    })

    return function()
        scope:doCleanup()
    end
end
