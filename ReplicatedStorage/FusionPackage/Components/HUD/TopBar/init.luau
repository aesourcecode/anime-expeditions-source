local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    BarContainer = require(Package.Components.HUD.TopBar.Container),
    BarButton = require(Package.Components.HUD.TopBar.Button)
}
type Properties = Block.Properties & {}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    BackgroundTransparency = 0.08,
    BackgroundColor3 = Colors.RobloxBlack,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8)
}
local DefaultLayoutOrders = {
    Left = 0,
    Right = 200
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local component = scope:Value()
    local freeTopBarSize = scope:GetState("FreeTopBarSize")
    local freeTopBarPosition = scope:GetState("FreeTopBarPosition")
    local containers = {}

    local function registerContainer(containerId: string, layoutOrder: number?)
        local containerStates = containers[containerId]
        if not containerStates then
            local scope = innerScope(scope, Fusion, State, Components)

            local children = scope:Value({})
            local layoutOrder = layoutOrder or DefaultLayoutOrders[containerId]
            local container = scope:BarContainer({
                Content = children,
                LayoutOrder = layoutOrder,
                Parent = component
            })

            scope:Observer(children):onChange(function()
                local children = peek(children)
                if #children <= 0 then
                    scope:doCleanup()
                end
            end)
            table.insert(scope, function()
                containers[containerId] = nil
            end)

            containerStates = {
                Scope = scope,
                Children = children
            }
            containers[containerId] = containerStates

            table.insert(scope, function()
                containers[containerId] = nil
            end)
        end
        return containerStates
    end

    local function addToContainer(containerId: string, button: GuiObject)
        local containerStates = registerContainer(containerId)
        local children = peek(containerStates.Children)
        table.insert(children, button)
        containerStates.Children:set(children)

        table.insert(
            containerStates.Scope,
            button.Destroying:Once(function()
                local children = peek(containerStates.Children) or {}
                local index = table.find(children, button)
                if index then
                    table.remove(children, index)
                end
                if next(children) then
                    containerStates.Children:set(children)
                else
                    containerStates.Scope:doCleanup()
                end
            end)
        )
    end
    scope:BindAction("_AddTopBarButton", addToContainer)
    scope:BindAction("AddTopBarContainer", registerContainer)

    table.insert(scope, function()
        for _, states in containers do
            states.Scope:doCleanup()
        end
        table.clear(containers)
    end)

    return component:set(scope:Block(Utils.merge(props, {
        BackgroundTransparency = 1,

        [Children] = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 8),
                PaddingRight = UDim.new(0, 16),
                PaddingBottom = UDim.new(0, 2)
            },
            props[Children],

            scope:New "Frame" {
                Size = UDim2.fromOffset(0, 44),
                BackgroundTransparency = 1,
                LayoutOrder = 100,

                [Out("AbsoluteSize")] = freeTopBarSize,
                [Out("AbsolutePosition")] = freeTopBarPosition,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            }
        }
    })))
end
