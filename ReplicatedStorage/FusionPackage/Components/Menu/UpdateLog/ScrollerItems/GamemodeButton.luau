local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local UpdateLogProcessor = require(Package.Components.Processors.UpdateLog)
local VirtualMapScroller = require(Package.Components.Base.VirtualMapScroller)
local Components = {
    Offset = require(Package.Components.Base.Offset),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    GamemodeButton = require(Package.Components.Menu.PartyView.GamemodeBanner.Button),
    QueueDataProcessor = require(Package.Components.Processors.QueueData)
}
type Properties = {
    Layout: VirtualMapScroller.Layout,
    LogStates: UpdateLogProcessor.State,
    [any]: any
}

return function(props: Properties)
    return {
        ItemHeight = 120,
        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local layoutItem = scope:KeyOf(props.Layout, index)
            local queueData = scope:KeyOf(layoutItem, "QueueData")
            local mapStates = scope:QueueDataProcessor(queueData)

            -- Styling
            local intro = scope:Intro(8)

            return scope:Block({
                Size = UDim2.new(1, 0, 0, 120),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 32),
                        PaddingRight = UDim.new(0, 32)
                    },
                    scope:GamemodeButton({
                        Size = scope:Lerp(UDim2.fromScale(0.9, 1), UDim2.fromScale(1, 1), intro),
                        AutomaticSize = Enum.AutomaticSize.None,
                        MapStates = mapStates,
                        DisableIntro = true,

                        [OnEvent("Activated")] = function()
                            Actions.ViewGamemode(
                                peek(mapStates.Gamemode),
                                peek(mapStates.MapName),
                                peek(mapStates.ActName)
                            )
                        end
                    })
                }
            })
        end
    }
end
