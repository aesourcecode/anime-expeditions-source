-- Soul Furnace forge queue: a HUD chip beside the forge button. The forging item fills
-- with fire as it forges, next to its name and time left; queued items follow, then the
-- queue count. Click an item to cancel it.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ButtonBase = require(Package.Components.Base.Button),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DarkTag = require(Package.Components.Labels.DarkTag),
    AssetInfoProcessor = require(Package.Components.Processors.Asset.AssetInfo),
    ForgeProgress = require(Package.Components.Gamemodes.SoulFurnace.ForgeProgress)
}

export type Properties = {
    Furnace: any,
    LayoutOrder: number?
}

const GRADIENT = Utils.overlay(Colors.Gradients.FireGradient)
const CORNER_RADIUS = UDim.new(1, 0)
const ACTIVE_SIZE = 40
const QUEUED_SIZE = 32
const FILL_TRANSPARENCY = 0.25

-- Fire rises from the bottom of the item as it forges.
local function getFillTransparency(progress: number): NumberSequence
    if progress <= 0.001 then
        return NumberSequence.new(1)
    elseif progress >= 0.999 then
        return NumberSequence.new(FILL_TRANSPARENCY)
    end
    return NumberSequence.new({
        NumberSequenceKeypoint.new(0, FILL_TRANSPARENCY),
        NumberSequenceKeypoint.new(progress, FILL_TRANSPARENCY),
        NumberSequenceKeypoint.new(progress + 0.001, 1),
        NumberSequenceKeypoint.new(1, 1)
    })
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local furnace = props.Furnace
    -- The forge table is re-sent on every furnace update; rebuild the active item only
    -- when the job changes.
    local forgeId = scope:Computed(function(use): number?
        local forge = use(furnace.Forge)
        return forge and forge.Id
    end)
    local endsIn = scope:Computed(function(use): number?
        local forge = use(furnace.Forge)
        return forge and forge.SecondsLeft
    end)
    local forgeDuration = scope:Computed(function(use): number?
        local forge = use(furnace.Forge)
        return forge and forge.ReadyAt - forge.StartedAt
    end)
    local activeRecipe = scope:Computed(function(use): string?
        local forge = use(furnace.Forge)
        return forge and forge.RecipeId
    end)
    -- Queued job ids in forge order; tiles are keyed by id so they survive the queue
    -- shifting.
    local queuedIds = scope:Computed(function(use)
        local output = {}
        for _, job in use(furnace.ForgeQueue) do
            table.insert(output, job.Id)
        end
        return output
    end)
    local jobRecipes = scope:Computed(function(use)
        local output = {}
        local id = use(forgeId)
        if id then
            output[id] = use(activeRecipe)
        end
        for _, job in use(furnace.ForgeQueue) do
            output[job.Id] = job.RecipeId
        end
        return output
    end)
    local jobCount = scope:Computed(function(use)
        return #use(queuedIds) + (if use(forgeId) then 1 else 0)
    end)

    -- Styling
    local intro = scope:Intro(12)

    -- Functions
    local function renderItem(scope: typeof(scope), jobId: number, isActive: boolean, progress: Fusion.UsedAs<number>?)
        local recipe = scope:Computed(function(use)
            return use(furnace.Recipes)[use(jobRecipes)[jobId]]
        end)
        local assetStates = scope:AssetInfoProcessor(scope:KeyOf(recipe, "Asset"))
        local size = if isActive then ACTIVE_SIZE else QUEUED_SIZE

        return scope:ButtonBase({
            Size = UDim2.fromOffset(size, size),
            ScaleFactor = 2,
            LayoutOrder = scope:Computed(function(use)
                return table.find(use(queuedIds), jobId) or 0
            end),

            [Keys.Tooltip] = scope:Computed(function(use)
                local name = use(assetStates.DisplayName) or (use(recipe) or {}).Name
                return name and `Cancel {name}`
            end),
            [Keys.TooltipPosition] = Vector2.new(0.5, 0),

            [OnEvent("Activated")] = function()
                furnace.CancelForge(jobId)
            end,

            Content = scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = 0.35,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = CORNER_RADIUS
                    },
                    Fill = if progress
                        then scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.White,

                            [Children] = {
                                scope:New "UICorner" {
                                    CornerRadius = CORNER_RADIUS
                                },
                                scope:New "UIGradient" {
                                    Color = Colors.Gradients.FireGradient,
                                    Transparency = scope:Computed(function(use)
                                        return getFillTransparency(use(progress))
                                    end),
                                    Rotation = -90
                                }
                            }
                        }
                        else nil,
                    Icon = scope:New "ImageLabel" {
                        Size = UDim2.fromScale(0.8, 0.8),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = assetStates.Icon,
                        ImageTransparency = if isActive then 0 else 0.35,
                        ZIndex = 5
                    },
                    Ring = scope:Stroke({
                        Thickness = 2,
                        CornerRadius = CORNER_RADIUS,
                        Color = Colors.White,
                        Transparency = if isActive then 0 else 0.4,
                        ZIndex = 10,

                        -- Fire while forging, rarity colours while queued.
                        [Children] = scope:New "UIGradient" {
                            Color = if isActive then Colors.Gradients.FireGradient else assetStates.Gradient,
                            Rotation = 90
                        }
                    })
                }
            }
        })
    end

    return scope:StyledBlock({
        Size = UDim2.fromOffset(0, 48),
        AutomaticSize = Enum.AutomaticSize.X,
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 8),
        LayoutOrder = props.LayoutOrder,

        Content = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 4),
                PaddingLeft = UDim.new(0, 4),
                PaddingRight = UDim.new(0, 12)
            },
            Active = scope:Computed(function(use, scope: typeof(scope)): { Details: Instance, Item: Instance }?
                local id = use(forgeId)
                if not id then
                    return nil
                end

                local progress = scope:ForgeProgress(endsIn, forgeDuration)
                local recipe = scope:Computed(function(use)
                    return use(furnace.Recipes)[use(activeRecipe)]
                end)
                local assetStates = scope:AssetInfoProcessor(scope:KeyOf(recipe, "Asset"))

                return {
                    Item = renderItem(scope, id, true, progress),
                    Details = scope:Block({
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        LayoutOrder = 1,

                        [Children] = {
                            Name = scope:StyledTextLabel({
                                Size = UDim2.fromOffset(0, 16),
                                AutomaticSize = Enum.AutomaticSize.X,
                                Text = scope:Computed(function(use)
                                    return use(assetStates.DisplayName) or (use(recipe) or {}).Name or ""
                                end),
                                TextSize = 16,
                                TextTransparency = scope:Lerp(1, 0, intro),
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = Enum.TextXAlignment.Left
                            }),
                            Timer = scope:StyledTextLabel({
                                Size = UDim2.fromOffset(0, 20),
                                AutomaticSize = Enum.AutomaticSize.X,
                                Text = scope:Computed(function(use)
                                    local seconds = use(endsIn) or 0
                                    return string.format("%d:%02d", seconds // 60, seconds % 60)
                                end),
                                TextSize = 20,
                                TextGradient = GRADIENT,
                                TextTransparency = scope:Lerp(1, 0, intro),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                LayoutOrder = 10
                            })
                        }
                    })
                }
            end),
            Queued = scope:Computed(function(use, scope: typeof(scope)): Instance?
                if #use(queuedIds) == 0 then
                    return nil
                end

                return scope:Block({
                    FillDirection = Enum.FillDirection.Horizontal,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 10,

                    [Children] = scope:ForValues(queuedIds, function(use, scope: typeof(scope), jobId: number)
                        return renderItem(scope, jobId, false)
                    end)
                })
            end),
            Count = scope:DarkTag({
                Text = scope:Computed(function(use)
                    return `{use(jobCount)}/{use(furnace.ForgeQueueSize)}`
                end),
                TextSize = 16,
                BackgroundTransparency = 0.5,
                LayoutOrder = 20,

                [Keys.Tooltip] = "Forge queue",
                [Keys.TooltipPosition] = Vector2.new(0.5, 0)
            })
        },
        Styling = {
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = scope:Lerp(1, 0.65, intro),

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = CORNER_RADIUS
                    }
                }
            },
            scope:New "Frame" {
                Size = UDim2.new(1, -10, 1, -10),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = Colors.Black,
                BackgroundTransparency = scope:Lerp(1, 0.55, intro),
                ZIndex = 10,

                [Children] = {
                    scope:New "UICorner" {
                        CornerRadius = CORNER_RADIUS
                    },
                    scope:New "UIGradient" {
                        Transparency = NumberSequence.new(0, 1)
                    }
                }
            },
            scope:New "ImageLabel" {
                Size = UDim2.new(1, 240, 1, 80),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                Image = Images.SoftGlow,
                ImageColor3 = Colors.Black,
                ImageTransparency = scope:Lerp(1, 0.5, intro),
                ZIndex = -100
            },
            scope:Stroke({
                Thickness = 2,
                Inset = 2,
                CornerRadius = CORNER_RADIUS,
                Transparency = scope:Lerp(1, 0.55, intro),
                ZIndex = 10
            })
        }
    })
end
