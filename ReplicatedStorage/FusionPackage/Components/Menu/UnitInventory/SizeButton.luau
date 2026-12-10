local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit)
local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    InventoryLimitProcessor = require(Package.Components.Processors.InventoryLimit),
    InventoryExpansionPrompt = require(Package.Components.Prompts.InventoryExpansion)
}

type Properties = PrimaryButton.Properties & {
    InventoryType: Fusion.UsedAs<string>?,
    LimitStates: InventoryLimitProcessor.State?,
    StackOrder: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(48, 48),
    Icon = Images.Icons_26px.Add,
    Gradient = Colors.Gradients.Grey,
    InventoryType = "Unit",
    CornerRadius = UDim.new(0, 8),
    StackOrder = 1,

    [Keys.Tooltip] = "Expand Inventory",
    [Keys.TooltipPosition] = Vector2.new(0.5, 0)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local limitStates: InventoryLimitProcessor.State = props.LimitStates
        or scope:InventoryLimitProcessor(props.InventoryType)

    local isDisabled = scope:Computed(function(use, scope: typeof(scope))
        local maxInventoryLimit = use(limitStates.MaxLimit) or 1
        local inventoryLimit = use(limitStates.ExpandedLimit) or 0
        return inventoryLimit >= maxInventoryLimit
    end)

    -- Functions
    local function promptInventoryExpansion()
        scope:InventoryExpansionPrompt({
            InventoryType = limitStates.InventoryType,
            StackOrder = props.StackOrder + 5,
            OnConfirm = function(...)
                Actions.ExpandInventory(peek(limitStates.InventoryType), ...)
            end
        })
    end

    return scope:PrimaryButton(Utils.merge(props, {
        Disabled = isDisabled,

        [OnEvent("Activated")] = promptInventoryExpansion,

        [Children] = {
            props[Children],

            scope:Block({
                Size = UDim2.fromOffset(0, 44),
                AutomaticSize = Enum.AutomaticSize.X,
                Position = UDim2.new(1, -props.CornerRadius.Offset, 0.5),
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundTransparency = 0.15,
                BackgroundColor3 = Colors.Black,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                ZIndex = -100,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = props.CornerRadius
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16 + props.CornerRadius.Offset),
                        PaddingRight = UDim.new(0, 16)
                    },
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local inventoryLimit = use(limitStates.Limit) or 0
                            local usedLimit = use(limitStates.UsedLimit)
                            return `{usedLimit}/{inventoryLimit}`
                        end),
                        TextSize = 22
                    })
                }
            })
        }
    }))
end
