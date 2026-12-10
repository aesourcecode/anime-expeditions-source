--[[

OptionalChildren

Builds the expedition map's optional child callbacks. Each callback returns nil while its
child is hidden and constructs the child from the computed scope it is given, so Fusion
cleans the child up when it hides again.

--]]

const Package = script:FindFirstAncestor("FusionPackage")

const Colors = require(Package.Colors)
const Fusion = require("@packages/Fusion")

type Callback<T> = (use: Fusion.Use, scope: any) -> T?

const OptionalChildren = {}

-- A chosen route connection gains its gradient and outline.
function OptionalChildren.connectionDecorations(
    connectionState: Fusion.UsedAs<string>,
    gradient: ColorSequence
): Callback<{ Instance }>
    assert(typeof(gradient) == "ColorSequence")

    return function(use, scope)
        if use(connectionState) ~= "Path" then
            return nil
        end

        return {
            scope:New "UIGradient" {
                Color = gradient,
                Rotation = 90
            },
            scope:New "UIStroke" {
                Thickness = 2,
                Color = Colors.Black
            }
        }
    end
end

-- An unlocked stage card names its map.
function OptionalChildren.mapName(
    isLocked: Fusion.UsedAs<boolean>,
    stageName: Fusion.UsedAs<string>,
    textSize: number
): Callback<Instance>
    assert(type(textSize) == "number")

    return function(use, scope)
        if use(isLocked) then
            return nil
        end

        return scope:StyledTextLabel({
            Size = UDim2.fromOffset(0, textSize),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = stageName,
            TextSize = textSize,
            FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
            LayoutOrder = 20
        })
    end
end

-- A chosen or current stage glows, more strongly while it has focus.
function OptionalChildren.stageGlow(
    stageState: Fusion.UsedAs<string>,
    isFocus: Fusion.UsedAs<boolean>,
    gradient: ColorSequence?
): Callback<Instance>
    return function(use, scope)
        const state = use(stageState)
        if state ~= "Chosen" and state ~= "Current" then
            return nil
        end

        return scope:SoftGlow({
            Size = UDim2.fromScale(1.7, 1.4),
            Position = UDim2.fromScale(0.5, 0.55),
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageGradient = gradient,
            ImageTransparency = if use(isFocus) then 0.2 else 0.45,
            ZIndex = -5
        })
    end
end

return OptionalChildren
