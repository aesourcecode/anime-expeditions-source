local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    TraitIcon = require(Package.Components.Icons.Trait),
    TraitAnimation = require(Package.Components.Menu.TraitReroll.TraitAnimation)
}

local Dependencies = require(Package.Dependencies)

local function randomDictValue(dict: { [any]: any }): any
    local n = 0
    for _ in pairs(dict) do
        n += 1
    end
    if n == 0 then
        return nil
    end

    local target = math.random(1, n)
    local i = 0
    for k, v in pairs(dict) do
        i += 1
        if i == target then
            return k
        end
    end

    return nil
end

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local _playerData = peek(Dependencies.PlayerData)
    local parameters = {
        Trait = "Unbound",
        Size = UDim2.fromOffset(64, 64)
    }

    local absolutePos, absoluteSize = scope:Value(), scope:Value()

    local function startAnimation()
        scope:TraitAnimation({
            Trait = parameters.Trait,
            AbsoluteSize = absoluteSize,
            AbsolutePosition = absolutePos
        })
    end

    scope:New "Frame" {
        Size = UDim2.fromScale(1, 1),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Parent = target,

        [Children] = {
            scope:New "UIScale" {
                Scale = scope:DeviceScale()
            },
            scope:PrimaryButton({
                Size = UDim2.fromOffset(240, 64),
                Text = "Test",
                Gradient = Colors.Gradients.Green,
                Position = UDim2.new(0.5, 0, 1, -32),
                AnchorPoint = Vector2.new(0.5, 1),

                [OnEvent("Activated")] = function()
                    startAnimation()
                end
            }),
            scope:TraitIcon({
                Size = parameters.Size,
                Position = UDim2.fromScale(0.25, 0.5),
                AnchorPoint = Vector2.new(0.25, 0.5),
                Trait = parameters.Trait,

                [Fusion.Out("AbsolutePosition")] = absolutePos,
                [Fusion.Out("AbsoluteSize")] = absoluteSize
            })
        }
    }
    scope:TooltipController({})

    task.spawn(startAnimation)

    return function()
        scope:doCleanup()
    end
end
