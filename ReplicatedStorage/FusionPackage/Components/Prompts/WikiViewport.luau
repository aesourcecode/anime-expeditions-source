local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local SlotContentDirectory = Package.Components.Base.Slot
local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    Prompt = require(Package.Components.Base.Prompt),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
}

export type Properties = AssetDataProcessor.Properties & {
    ViewportSize: Fusion.UsedAs<number>,
    BackgroundColor3: Fusion.UsedAs<Color3>,
    AssetStates: AssetDataProcessor.State?
}
local DefaultProperties: Properties = {
    ViewportSize = 1,
    BackgroundColor3 = Colors.Black
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope = innerScope(scope, Fusion, State, Components)

    promptScope:Prompt({
        BackgroundTransparency = 1,
        SinkInput = false,
        StackOrder = 10000,

        Constructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)
            local props = Utils.merge(DefaultProperties, props)

            -- States
            local assetStates: AssetDataProcessor.State = props.AssetStates or scope:AssetDataProcessor(props)
            local contentConstructor = scope:Computed(function(use, scope: typeof(scope))
                local assetType = use(assetStates.Type) or "Default"
                return SlotContentDirectory:FindFirstChild(assetType) or SlotContentDirectory.Default
            end)
            local slotContent = scope:Construct(
                contentConstructor,
                Utils.merge(props, {
                    AssetStates = assetStates,

                    OnModelCreated = props.AnimationSpeed
                        and function(scope: Fusion.Scope, model: Model)
                            for _, tagged in model:QueryDescendants(".RotateWeld, .RotatePart, .RotateModel") do
                                local initialSpeed = tagged:GetAttribute("RotationSpeed") or 20

                                scope:Observer(props.AnimationSpeed):onBind(function()
                                    local animationSpeed = peek(props.AnimationSpeed) or 1
                                    tagged:SetAttribute("RotationSpeed", initialSpeed * animationSpeed)
                                end)
                            end
                        end
                })
            )

            -- Styling
            local _deviceScale = scope:DeviceScale()
            local guiInset = scope:GuiInset()

            return {
                scope:New "UIPadding" {
                    PaddingTop = scope:Computed(function(use, scope: typeof(scope))
                        local guiInset = use(guiInset) or Vector2.zero
                        return UDim.new(0, guiInset.Y)
                    end)
                },
                scope:Frame({
                    Size = scope:Computed(function(use, scope: typeof(scope))
                        local viewportSize = use(props.ViewportSize) or DefaultProperties.ViewportSize
                        return UDim2.fromOffset(viewportSize, viewportSize)
                    end),
                    BackgroundColor3 = props.BackgroundColor3,
                    BackgroundTransparency = 0,

                    [Children] = {
                        Viewport = scope:KeyOf(slotContent, "Content", "Viewport")
                    }
                })
            }
        end
    })

    return promptScope
end
