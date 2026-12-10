local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Confirmation = require(Package.Components.Prompts.Confirmation)
}

export type Properties = {
    OnConfirm: () -> (),
    ConfirmOpen: Fusion.Value<boolean>?,
    ZIndex: Fusion.UsedAs<number>?
}

const TITLE = "Skip Tutorial"
const MESSAGE = "Skip the tutorial? All areas unlock and you won't see these tips again."

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local isOpen = props.ConfirmOpen or scope:Value(false)
    local promptScope: any = nil

    local function close()
        local current = promptScope
        promptScope = nil
        if current then
            current:doCleanup()
        end
    end

    local function open()
        if promptScope then
            return
        end
        promptScope = scope:innerScope()
        promptScope:Confirmation({
            Title = TITLE,
            Text = MESSAGE,
            AcceptText = "Keep Playing",
            DeclineText = "Skip",
            Gradient = Colors.Gradients.Grey,
            NextStackOrder = true,
            OnAccept = function()
                close()
            end,
            OnDecline = function()
                close()
                props.OnConfirm()
            end,
            OnClose = function()
                promptScope = nil
                isOpen:set(false)
            end
        })
    end

    table.insert(
        scope,
        scope:Observer(isOpen):onBind(function()
            if peek(isOpen) then
                open()
            else
                close()
            end
        end)
    )
    table.insert(scope, close)

    return scope:New "Frame" {
        Name = "SkipTutorial",
        Size = UDim2.fromOffset(220, 52),
        Position = UDim2.new(0.5, 0, 0, 16),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        ZIndex = props.ZIndex,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:PrimaryButton({
                Size = UDim2.fromScale(1, 1),
                Gradient = Colors.Gradients.Grey,
                Text = TITLE,
                TextSize = 22,

                [OnEvent("Activated")] = function()
                    isOpen:set(true)
                end
            })
        }
    }
end
