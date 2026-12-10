local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {

    [any]: any
}

local TWEEN_INFO = TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local MAX_GROUP_TIME = 4

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local sendSignal = scope:GetSignal("SendMessage")
    local messageRemoving = scope:GetSignal("MessageRemoving")

    local yen = scope:KeyOf(Dependencies.GamePlayerState, "Yen")
    local oldYen = peek(yen) or 0
    local groupedYen = scope:Value()
    local groupedYenTween = scope:Value()
    local maxGroupTime = os.clock()
    local groupedScope

    table.insert(
        scope,
        scope:Observer(yen):onChange(function()
            local newYen = peek(yen) or 0

            if newYen > oldYen then
                local currentGroupedYen = peek(groupedYen)
                local yenGained = newYen - oldYen

                if currentGroupedYen and os.clock() < maxGroupTime then
                    groupedYen:set(currentGroupedYen + yenGained)
                else
                    if groupedScope then
                        groupedScope:doCleanup()
                    end

                    scope:PlaySound("YenGain")

                    groupedScope = innerScope(scope)
                    groupedYen:set(yenGained)
                    groupedYenTween:set(groupedScope:Tween(groupedScope:Fallback(groupedYen, 0), TWEEN_INFO))
                    maxGroupTime = os.clock() + MAX_GROUP_TIME

                    local groupedYenMessage = groupedScope:Computed(function(use, scope: typeof(scope))
                        const groupedYenTween: number? = use(use(groupedYenTween))
                        if groupedYenTween then
                            return `+{Constants.Yen}{Utils.formatNumber(math.round(groupedYenTween))}`
                        end
                        return ""
                    end)
                    local messageProps = {
                        Type = "Yen",
                        Lifetime = 2,
                        Scope = groupedScope
                    }

                    sendSignal:Fire(groupedYenMessage, messageProps)
                    table.insert(
                        groupedScope,
                        messageRemoving:Connect(function(removingProps)
                            if messageProps == removingProps then
                                groupedYen:set(nil)
                                groupedYenTween:set(nil)
                                groupedScope = nil
                            end
                        end)
                    )
                end
            end
            oldYen = newYen
        end)
    )

    return
end

-- WaveCash = scope:Block { Position = UDim2.new(1, 96, 0.5), AnchorPoint = Vector2.new(1,
-- 0.5), BackgroundTransparency = 0.5, BackgroundColor3 = Colors.Black,

--  [Children] = { scope:New "UIGradient" { Transparency = NumberSequence.new({
--  NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0),
--  NumberSequenceKeypoint.new(0.95, 1), NumberSequenceKeypoint.new(1, 1), }) }, scope:New
--  "UICorner" { CornerRadius = UDim.new(1, 0), }, scope:New "Folder" { [Children] = {
--  scope:Stroke { Thickness = 3, Inset = 3, Transparency = 0.5, CornerRadius =
--  UDim.new(1, 0),

--                  [Children] = scope:New "UIGradient" {
--                      Transparency = NumberSequence.new({
--                          NumberSequenceKeypoint.new(0, 0),
--                          NumberSequenceKeypoint.new(0.5, 0),
--                          NumberSequenceKeypoint.new(0.95, 1),
--                          NumberSequenceKeypoint.new(1, 1),
--                      })
--                  },
--              },
--          }
--      },
--      scope:Block {
--          FillDirection = Enum.FillDirection.Horizontal,
--          VerticalAlignment = Enum.VerticalAlignment.Center,
--          Padding = UDim.new(0, 4),

--          [Children] = {
--              scope:New "UIPadding" {
--                  PaddingTop = UDim.new(0, 8),
--                  PaddingBottom = UDim.new(0, 8),
--                  PaddingLeft = UDim.new(0, 8),
--                  PaddingRight = UDim.new(0, 64),
--              },
--              scope:New "ImageLabel" {
--                  Size = UDim2.fromOffset(32, 32),
--                  BackgroundTransparency = 1,
--                  Image = Images.Icons_26px.Money,
--                  ScaleType = Enum.ScaleType.Fit,
--                  LayoutOrder = 1,

--                  [Children] = scope:New "UIGradient" {
--                      Color = Colors.Gradients.Cash,
--                      Rotation = 90,
--                  }
--              },
--              scope:StyledTextLabel {
--                  AutomaticSize = Enum.AutomaticSize.XY,
--                  Text = "+$1,000 (+$100,000 Farm)",
--                  TextGradient = Colors.Gradients.Cash,
--                  StrokeThickness = 2,
--                  TextSize = 24,
--                  LayoutOrder = 2,
--              },
--          }
--      },
--  } },
