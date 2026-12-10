local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local xtypeof = require("@packages/Fusion").xtypeof
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Container = require(Package.Components.Base.Container)
local Components = {
    Block = require(Package.Components.Base.Block),
    Container = require(Package.Components.Base.Container),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = Container.Properties & {
    Whitelist: Fusion.UsedAs<{ string }>?,
    Blacklist: Fusion.UsedAs<{ string }>?,
    VerticalAlignment: Fusion.UsedAs<Enum.VerticalAlignment>?
}
type MessageProperties = {
    Type: ("Default" | "Yen")?,
    Lifetime: number?,
    Scope: Fusion.Scope?
}

local MESSAGE_TYPES = {
    Default = {
        TextGradient = Colors.Gradients.SolidWhite,
        FillColor = Colors.Blue,
        HighlightColor = Colors.White,
        TextSize = 24
    },
    Yen = {
        TextGradient = Colors.Gradients.Yen,
        FillColor = Colors.Gradients.Yen.Keypoints[3].Value,
        HighlightColor = Colors.LightYellow,
        TextSize = 32
    },
    Warning = {
        TextGradient = Colors.Gradients.SolidWhite,
        FillColor = Colors.DeepRed,
        HighlightColor = Colors.White,
        Sound = "Error",
        TextSize = 24
    },
    Error = {
        TextGradient = Colors.Gradients.SolidWhite,
        FillColor = Colors.DeepRed,
        HighlightColor = Colors.White,
        Sound = "Error",
        TextSize = 24
    },
    Success = {
        TextGradient = Colors.Gradients.SolidWhite,
        FillColor = Colors.DeepGreen,
        HighlightColor = Colors.White,
        TextSize = 24
    }
}

local TWEEN_INFO = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local labels = scope:Value({})
    local sendSignal = scope:GetSignal("SendMessage")
    local messageRemoving = scope:GetSignal("MessageRemoving")

    local whitelist = props.Whitelist
    local blacklist = props.Blacklist or {}

    sendSignal:Connect(function(text: Fusion.UsedAs<string>, messageProps: MessageProperties?)
        local messageProps: MessageProperties = messageProps or {}
        local currentLabels = peek(labels)
        local whitelist = peek(whitelist)
        local blacklist = peek(blacklist)

        local messageType = messageProps.Type or "Default"
        if table.find(blacklist, messageType) then
            return
        end
        if whitelist and not table.find(whitelist, messageType) then
            return
        end

        local scope = messageProps.Scope or innerScope(scope, Fusion, State, Components)
        local typeInfo = MESSAGE_TYPES[messageType]
        local intro = scope:Intro(4)
        local scaleGoal = scope:Value(0)
        local scaleSpring = scope:Tween(scaleGoal, TWEEN_INFO)
        local introSpring = scope:Spring(scope:Value(1), 15)
        local rotation = scope:Spring(scope:Value(0), 20, 0.4)
        rotation:addVelocity((1 - math.random(0, 1) * 2) * 180)

        if typeInfo.Sound then
            scope:PlaySound(typeInfo.Sound, 0.1)
        end

        local label = scope:New "Frame" {
            Size = UDim2.fromOffset(0, 40),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = typeInfo.FillColor,
            BackgroundTransparency = scope:Lerp(0, 0.5, intro),
            LayoutOrder = os.clock() * 100,

            [Children] = {
                scope:New "UIScale" {
                    Scale = scaleSpring
                },
                scope:New "UIGradient" {
                    Transparency = NumberSequence.new({
                        NumberSequenceKeypoint.new(0, 1),
                        NumberSequenceKeypoint.new(0.5, 0),
                        NumberSequenceKeypoint.new(1, 1)
                    })
                },
                Content = scope:New "Frame" {
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.X,
                    Position = UDim2.fromScale(0, 0.5),
                    AnchorPoint = Vector2.new(0, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 180),
                            PaddingRight = UDim.new(0, 180)
                        },
                        scope:StyledTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Position = UDim2.fromScale(0, 0.5),
                            AnchorPoint = Vector2.new(0, 0.5),
                            Rotation = rotation,
                            Text = text,
                            TextSize = typeInfo.TextSize,
                            TextGradient = typeInfo.TextGradient,
                            StrokeThickness = 2,
                            RichText = true,

                            [Children] = {
                                scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Text = text,
                                    TextColor3 = typeInfo.HighlightColor,
                                    TextSize = typeInfo.TextSize,
                                    TextTransparency = introSpring,
                                    StrokeThickness = 0,
                                    RichText = true
                                })
                            }
                        })
                    }
                },
                Styling = scope:Sizeless({
                    ZIndex = -100,

                    [Children] = {
                        scope:New "Frame" {
                            Size = UDim2.new(1, 0, 1, -6),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 0.85,
                            BackgroundColor3 = Colors.Black,

                            [Children] = {
                                scope:New "UIGradient" {
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.5, 0),
                                        NumberSequenceKeypoint.new(1, 1)
                                    })
                                }
                            }
                        }
                    }
                })
            }
        }

        scaleGoal:set(1)
        introSpring:setVelocity(-200)

        local cleanupThread, removeThread
        local willUpdate

        if xtypeof(text) == "State" then
            table.insert(
                scope,
                scope:Observer(text):onChange(function()
                    if willUpdate then
                        return
                    end
                    if peek(scaleGoal) == 0 then
                        return
                    end

                    willUpdate = true

                    task.defer(function()
                        pcall(task.cancel, cleanupThread)
                        introSpring:setPosition(0)
                        willUpdate = false

                        cleanupThread = task.delay(messageProps.Lifetime or 3, function()
                            scaleGoal:set(0)

                            cleanupThread = task.delay(0.2, function()
                                local currentLabels = peek(labels)
                                table.remove(currentLabels, table.find(currentLabels, label))
                                labels:set(currentLabels)
                                scope:doCleanup()
                                cleanupThread = nil
                            end)
                        end)
                    end)
                end)
            )
        end

        removeThread = task.delay(messageProps.Lifetime or 2, function()
            messageRemoving:Fire(messageProps)
            scaleGoal:set(0)
            removeThread = nil

            cleanupThread = task.delay(0.2, function()
                local currentLabels = peek(labels)
                table.remove(currentLabels, table.find(currentLabels, label))
                labels:set(currentLabels)
                scope:doCleanup()
                cleanupThread = nil
            end)
        end)
        table.insert(scope, function()
            if removeThread then
                messageRemoving:Fire(messageProps)
                pcall(task.cancel, removeThread)
            end
            if cleanupThread then
                pcall(task.cancel, cleanupThread)
            end
        end)

        table.insert(currentLabels, label)
        labels:set(currentLabels)
    end)

    return scope:Container(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope, content: Fusion.Child)
            return scope:Block({
                Size = UDim2.new(1, 0, 0, 40),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = props.VerticalAlignment or Enum.VerticalAlignment.Bottom,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 2),

                [Children] = content
            })
        end,
        Content = labels
    }))
end
