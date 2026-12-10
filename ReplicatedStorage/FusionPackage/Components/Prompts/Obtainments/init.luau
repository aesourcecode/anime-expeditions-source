local HttpService = game:GetService("HttpService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    Shine = require(Package.Components.Effects.Shine),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    ObtainmentLabel = require(Package.Components.Prompts.Obtainments.ObtainmentLabel),
    PromptWindow = require(Package.Components.Base.Prompt.Window),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer)
}
export type Properties = PromptWindow.Properties & AssetDataProcessor.Properties & {
    OnClose: (() -> ())?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(560, 640),
    AutomaticSize = Enum.AutomaticSize.None,
    Padding = UDim.new(0, 12),
    HideCloseButton = true,
    StackOrder = 100,
    UniqueID = "Obtainments"
}

-- Fetches the passed asset's obtainments, filtering duplicate entries
local function getUniqueObtainments(asset: string, data: {})
    local obtainments = Actions.GetObtainments(asset, data)
    if typeof(obtainments) ~= "table" then
        return {
            { Type = "Text", Text = "Unable to load obtainment methods. Please reopen this window to try again." }
        }
    end
    if #obtainments == 0 then
        return { { Type = "Text", Text = "No current obtainment methods available." } }
    end
    local encoded, output = {}, {}

    for _, obtainmentInfo in obtainments do
        local encodedInfo = HttpService:JSONEncode(obtainmentInfo)
        if not encoded[encodedInfo] then
            table.insert(output, obtainmentInfo)
            encoded[encodedInfo] = true
        end
    end
    return output
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local assetStates: AssetDataProcessor.State = scope:AssetDataProcessor(props)
    local obtainments = scope:Value()
    local fetchThread

    scope:Observer(assetStates.Asset):onBind(function()
        if fetchThread then
            task.cancel(fetchThread)
            fetchThread = nil
        end

        obtainments:set(nil)
        fetchThread = task.spawn(function()
            local asset = peek(assetStates.Asset)
            local data = peek(assetStates.Data)
            local result = getUniqueObtainments(asset, data)
            obtainments:set(result)
            fetchThread = nil
        end)
    end)
    table.insert(scope, function()
        if fetchThread then
            task.cancel(fetchThread)
            fetchThread = nil
        end
    end)

    return scope:PromptWindow(Utils.merge(props, {
        [Children] = {
            props[Children],

            Header = scope:PromptHeader({
                Text = scope:Output(string.format, "%s Obtainments", assetStates.Name),
                Icon = Images.Icons_26px.Search
            }),
            Asset = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 10,

                [Children] = {
                    scope:Slot({
                        Size = UDim2.fromOffset(120, 120),
                        AssetStates = assetStates,
                        ShowObtainments = false,
                        Header = "",
                        LayoutOrder = 10,

                        [Children] = scope:New "UIScale" {
                            Scale = 160 / 120
                        }
                    })
                }
            }),
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                LayoutOrder = 20,
                ZIndex = 10,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ItemCount = scope:Length(obtainments),
                        ItemHeight = 64,
                        ItemPadding = 8,

                        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                            local scope = innerScope(scope, Fusion, State, Components)

                            return scope:ObtainmentLabel({
                                ObtainmentInfo = scope:KeyOf(obtainments, index)
                            })
                        end
                    })
                }
            }),
            Footer = scope:PromptFooter({
                Content = {
                    Close = scope:PrimaryButton({
                        Size = UDim2.fromOffset(0, 64),
                        Text = "Close",
                        Color = Colors.Gray,
                        TextSize = 24,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            scope:doCleanup()
                        end
                    })
                }
            })
        }
    }))
end
