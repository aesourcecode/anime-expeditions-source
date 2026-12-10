local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Menu = require(Package.Components.Base.Menu)
local Prompt = require(Package.Components.Base.Prompt)
local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Prompt = require(Package.Components.Base.Prompt),
    Sizeless = require(Package.Components.Base.Sizeless),
    Menu = require(Package.Components.Base.Menu),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Checkered = require(Package.Components.Patterns.Checkered)
}

export type Properties = Menu.Properties & Prompt.Properties & {
    HideCloseButton: boolean?,
    DirectChildren: Fusion.Child?,
    ContentConstructor: ((scope: Fusion.Scope) -> Fusion.Child)?
}

return function(parentScope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(parentScope, Fusion, State, Components)

    promptScope:Prompt(Utils.merge(props, {
        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)
            local intro = scope:Intro(12)

            return {
                scope:Menu({
                    Size = props.Size,
                    AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
                    Position = scope:Lerp(UDim2.fromScale(0.5, 0.6), UDim2.fromScale(0.5, 0.5), intro),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Title = props.Title,
                    HeaderIcon = props.HeaderIcon,
                    HeaderChildren = props.HeaderChildren,
                    HeaderFooter = props.HeaderFooter,
                    HeaderHeight = props.HeaderHeight,
                    Gradient = props.Gradient,
                    HideCloseButton = props.HideCloseButton,
                    UniqueID = props.UniqueID,
                    CornerRadius = props.CornerRadius or Constants.CornerRadius.Prompt,
                    OnClose = function()
                        if props.OnClose then
                            props.OnClose()
                        end
                        parentScope:doCleanup()
                    end,

                    [Children] = scope:Block(Utils.merge(props, {
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,

                        [Children] = {
                            props[Children],

                            scope:Computed(function(use, scope: typeof(scope))
                                local constructor = use(props.ContentConstructor)
                                if constructor then
                                    local success, result = pcall(constructor, scope)
                                    if not success then
                                        warn(result)
                                        return
                                    end
                                    return result
                                end
                            end)
                        }
                    }))
                })
            }
        end
    }))
    return promptScope
end
