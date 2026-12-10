local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local TextProcessors = require(Package.TextProcessors)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    CloseButton = require(Package.Components.Base.PrimaryButton.Close),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Background = require(Package.Components.Base.Menu.Background),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PromptMenu = require(Package.Components.Base.Prompt.Menu)
}

type Properties = {
    Pages: Fusion.UsedAs<{
        [number]: {
            Image: string,
            Text: string
        }
    }>,
    OnClose: (() -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local promptScope = scope

    local intro = scope:Intro(12)
    local positionIntro = scope:Intro(12)
    local lastPage = 1

    local page = scope:Value(1)
    local pageContent = scope:KeyOf(props.Pages, page)

    local pageCount = scope:Computed(function(use, scope: typeof(scope))
        local pages = use(props.Pages) or {}
        return #pages
    end)
    local hasPages = scope:Computed(function(use, scope: typeof(scope))
        return use(pageCount) > 1
    end)
    local isFirstPage = scope:Computed(function(use, scope: typeof(scope))
        return use(page) == 1
    end)
    local isLastPage = scope:Computed(function(use, scope: typeof(scope))
        return use(page) == use(pageCount)
    end)

    scope:Observer(page):onChange(function()
        local page = peek(page)

        intro:setPosition(0)
        positionIntro:setPosition(if page > lastPage then 0 else 2)
        lastPage = page
    end)

    scope:PromptMenu({
        Size = UDim2.fromOffset(1080, 0),
        Title = "Tutorial",
        Gradient = props.Gradient or Colors.Gradients.Blue,
        Padding = UDim.new(0, 12),
        SinkInput = false,
        HideUI = true,
        OnClose = props.OnClose,

        [Children] = {
            scope:New "UIPadding" {
                PaddingBottom = UDim.new(0, 12)
            },
            PageContent = scope:New "Frame" {
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ClipsDescendants = true,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 12),
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Position = scope:Lerp(UDim2.fromOffset(64, 0), UDim2.new(), positionIntro),
                        Padding = UDim.new(0, 12),

                        [Children] = {
                            scope:New "ImageLabel" {
                                Size = UDim2.new(1, 0, 0, 400),
                                BackgroundTransparency = 1,
                                Image = scope:Fallback(scope:KeyOf(pageContent, "Image"), ""),
                                ImageTransparency = scope:Lerp(1, 0, intro),
                                ScaleType = Enum.ScaleType.Crop,

                                [Children] = {
                                    scope:New "UICorner" {
                                        CornerRadius = UDim.new(0, 6)
                                    },
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = 2,
                                        Color = Colors.DarkGray,
                                        Transparency = scope:Lerp(1, 0.5, intro),
                                        CornerRadius = UDim.new(0, 6)
                                    })
                                }
                            },
                            Text = scope:StyledBlock({
                                Size = UDim2.new(1, 0, 0, 80),
                                AutomaticSize = Enum.AutomaticSize.None,
                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                LayoutOrder = 10,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingTop = UDim.new(0, 12),
                                        PaddingBottom = UDim.new(0, 12),
                                        PaddingLeft = UDim.new(0, 12),
                                        PaddingRight = UDim.new(0, 12)
                                    },
                                    scope:SplitTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:KeyOf(pageContent, "Text"),
                                        TextSize = 22,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                        TextWrapped = true,
                                        TextXAlignment = Enum.TextXAlignment.Center,
                                        TextTransparency = scope:Lerp(1, 0, intro),
                                        Processors = TextProcessors.Quest
                                    })
                                },
                                Styling = {
                                    scope:New "Frame" {
                                        Size = UDim2.fromScale(1, 1),
                                        BackgroundColor3 = Colors.DarkerGray,
                                        BackgroundTransparency = scope:Lerp(1, 0, intro),

                                        [Children] = {
                                            scope:New "UICorner" {
                                                CornerRadius = UDim.new(0, 6)
                                            }
                                        }
                                    },
                                    scope:Stroke({
                                        Thickness = 2,
                                        Inset = 2,
                                        Color = Colors.DarkGray,
                                        Transparency = scope:Lerp(1, 0.5, intro),
                                        CornerRadius = UDim.new(0, 6)
                                    })
                                }
                            })
                        }
                    })
                }
            },
            Footer = scope:Block({
                Size = UDim2.new(1, 0, 0, 56),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 16),
                LayoutOrder = 10,

                [Children] = {
                    Pages = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasPages) then
                            return {
                                Back = scope:PrimaryButton({
                                    Size = UDim2.fromOffset(72, 56),
                                    Color = scope:Switch(isFirstPage)({
                                        [false] = Colors.Gray,
                                        [true] = Colors.DarkGray
                                    }),
                                    Icon = Images.Icons_26px.RightArrow,
                                    IconMirrorXAxis = true,
                                    Interactable = scope:Switch(isFirstPage)({
                                        [false] = true,
                                        [true] = false
                                    }),

                                    [OnEvent("Activated")] = function()
                                        page:set(math.clamp(peek(page) - 1, 1, peek(pageCount)))
                                    end
                                }),
                                Page = scope:StyledBlock({
                                    Size = UDim2.fromOffset(80, 36),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Computed(function(use, scope: typeof(scope))
                                                local page = use(page)
                                                local pageCount = use(pageCount) or 1
                                                return `{page} / {pageCount}`
                                            end),
                                            TextTransparency = 0.25,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        })
                                    },
                                    Styling = {
                                        scope:New "Frame" {
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,

                                            [Children] = {
                                                scope:New "UICorner" {
                                                    CornerRadius = UDim.new(0, 6)
                                                }
                                            }
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Color = Colors.DarkGray,
                                            Transparency = 0.5,
                                            CornerRadius = UDim.new(0, 6)
                                        })
                                    }
                                }),
                                Next = scope:Computed(function(use, scope: typeof(scope))
                                    if not use(isLastPage) then
                                        return scope:PrimaryButton({
                                            Size = UDim2.fromOffset(72, 56),
                                            Color = Colors.Gray,
                                            Icon = Images.Icons_26px.RightArrow,
                                            LayoutOrder = 20,

                                            [OnEvent("Activated")] = function()
                                                page:set(math.clamp(peek(page) + 1, 1, peek(pageCount)))
                                            end
                                        })
                                    end
                                end)
                            }
                        end
                    end),
                    Close = scope:Computed(function(use, scope: typeof(scope))
                        if use(isLastPage) or not use(hasPages) then
                            return scope:PrimaryButton({
                                Size = scope:Switch(hasPages)({
                                    [false] = UDim2.fromOffset(128, 56),
                                    [true] = UDim2.fromOffset(72, 56)
                                }),
                                Color = Colors.Green,
                                Icon = Images.Icons_26px.Check,
                                LayoutOrder = 20,

                                [OnEvent("Activated")] = function()
                                    if props.OnClose then
                                        props.OnClose()
                                    end
                                    promptScope:doCleanup()
                                end
                            })
                        end
                    end)
                }
            })
        }
    })
    return scope
end
