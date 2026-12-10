local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local UpdateLogProcessor = require(Package.Components.Processors.UpdateLog)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    Offset = require(Package.Components.Base.Offset),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    LogoVector = require(Package.Components.Decals.LogoVector),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    LogStates: UpdateLogProcessor.State,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 110,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local layoutItem = scope:KeyOf(props.Layout, index)
            local rowSlots = scope:KeyOf(layoutItem, "Slots")

            -- Styling
            local _intro = scope:Intro(12)

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 110),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = scope:ForPairs(
                    scope:StableKeys(rowSlots),
                    function(use, scope: typeof(scope), index: number)
                        local slotParameters = scope:KeyOf(rowSlots, index)
                        local hasSlot = scope:IsValid(slotParameters)

                        return index,
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(hasSlot) then
                                    return scope:Slot({
                                        Size = UDim2.fromOffset(110, 110),
                                        Asset = scope:KeyOf(slotParameters, "Asset"),
                                        Data = scope:KeyOf(slotParameters, "Data"),
                                        PreviewRange = scope:IsEqual(
                                            scope:KeyOf(
                                                Dependencies.Information.Assets,
                                                scope:KeyOf(slotParameters, "Asset"),
                                                "Type"
                                            ),
                                            "Equipment"
                                        ),
                                        LayoutOrder = index
                                    })
                                end
                            end)
                    end
                )
            })
        end
    }
end
