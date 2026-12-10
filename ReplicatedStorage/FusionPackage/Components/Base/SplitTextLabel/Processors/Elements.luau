local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@game/ReplicatedStorage/Packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local elements = Dependencies.Information.Elements
    local validElements = {}
    for _, element in elements:GetAllValid() do
        validElements[element] = elements.ElementData[element]
    end

    return scope:ForPairs(validElements, function(use, scope: typeof(scope), element: string, elementInfo)
        return `${element}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = Utils.weight(Utils.underline(element), "ExtraBold"),
                        TextGradient = elementInfo.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Keys.Tooltip] = function(scope: typeof(scope))
                            local ElementTooltip = require(Package.Components.Tooltips.Base.Element)
                            local scope = innerScope(scope, Fusion, State, Components)

                            return ElementTooltip(scope, {
                                Size = UDim2.fromOffset(360, 0),
                                Element = element
                            })
                        end
                    })
                }
            end
    end)
end
