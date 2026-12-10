local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local DropdownWindowPrompt = require(Package.Components.Prompts.DropdownWindow)
local PrimaryButtonProcessor = require(Package.Components.Prompts.DropdownWindow.Actions.ButtonProcessor)
local Components = {
    DropdownWindowPrompt = require(Package.Components.Prompts.DropdownWindow),
    PrimaryButtonProcessor = require(Package.Components.Prompts.DropdownWindow.Actions.ButtonProcessor)
}

export type Properties = DropdownWindowPrompt.Properties & PrimaryButtonProcessor.Properties
local DefaultProperties: Properties = {
    CornerRadius = UDim.new(0, 8),
    MouseOffset = Vector2.new(12, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope
    promptScope = DropdownWindowPrompt(
        scope,
        Utils.merge(
            props,
            {
                MaxSize = scope:Computed(function(use, scope: typeof(scope))
                    local actions = use(props.Actions) or {}
                    if #actions > 6 then
                        return Vector2.new(0, 360)
                    end
                end),

                Constructor = function(scope: typeof(scope))
                    local props = Utils.merge(DefaultProperties, props)
                    local scope = innerScope(scope, Fusion, State, Components)

                    return {
                        Content = {
                            props.Content,

                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 12),
                                PaddingBottom = UDim.new(0, 12)
                            },
                            scope:PrimaryButtonProcessor(Utils.merge(props, {
                                OnCleanup = function()
                                    promptScope:doCleanup()
                                end
                            }))
                        }
                    }
                end
            } :: Properties
        )
    )

    return promptScope
end
