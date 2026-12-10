--[[

UnitDialogueChildren

Builds the unit dialogue card's optional child callbacks. Timed lines show a progress bar
and Continue lines show a button. Each callback returns nil in every other mode and
constructs from the computed scope it is given, so Fusion cleans the child up when the
mode changes again.

--]]

const Package = script:FindFirstAncestor("FusionPackage")

const Colors = require(Package.Colors)
const Fusion = require("@packages/Fusion")
const Children = Fusion.Children
const OnEvent = Fusion.OnEvent

type Callback<T> = (use: Fusion.Use, scope: any) -> T?

export type Properties = {
    ContinueText: Fusion.UsedAs<string>?,
    OnContinue: (() -> ())?,
    Progress: Fusion.UsedAs<number>?
}

const UnitDialogueChildren = {}

-- A timed line counts down with a bar that fills from its progress.
function UnitDialogueChildren.timer(
    mode: Fusion.UsedAs<string>,
    props: Properties,
    gradient: Fusion.UsedAs<ColorSequence>
): Callback<Instance>
    assert(type(props) == "table")

    return function(use, scope)
        if use(mode) ~= "Timed" then
            return nil
        end
        return scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 30,

            [Children] = {
                scope:New "UIPadding" {
                    PaddingBottom = UDim.new(0, 16),
                    PaddingLeft = UDim.new(0, 20),
                    PaddingRight = UDim.new(0, 20)
                },
                scope:New "Frame" {
                    Size = UDim2.new(1, 0, 0, 6),
                    BackgroundColor3 = Colors.DarkGray,

                    [Children] = {
                        scope:New "UICorner" { CornerRadius = UDim.new(1, 0) },
                        scope:New "Frame" {
                            Size = scope:Computed(function(use)
                                return UDim2.fromScale(math.clamp(use(props.Progress) or 1, 0, 1), 1)
                            end),
                            BackgroundColor3 = Colors.White,

                            [Children] = {
                                scope:New "UICorner" { CornerRadius = UDim.new(1, 0) },
                                scope:New "UIGradient" { Color = gradient, Rotation = 90 }
                            }
                        }
                    }
                }
            }
        })
    end
end

-- A Continue line waits for its button, which runs the caller's continuation.
function UnitDialogueChildren.footer(mode: Fusion.UsedAs<string>, props: Properties): Callback<Instance>
    assert(type(props) == "table")

    return function(use, scope)
        if use(mode) ~= "Continue" then
            return nil
        end
        return scope:PromptFooter({
            Content = scope:PrimaryButton({
                Name = "Continue",
                Size = UDim2.fromOffset(0, 56),
                Position = UDim2.new(),
                AnchorPoint = Vector2.zero,
                Color = Colors.Green,
                Text = scope:Fallback(props.ContinueText, "Got it!"),
                TextSize = 22,

                [OnEvent("Activated")] = function()
                    if props.OnContinue then
                        props.OnContinue()
                    end
                end
            })
        })
    end
end

return UnitDialogueChildren
