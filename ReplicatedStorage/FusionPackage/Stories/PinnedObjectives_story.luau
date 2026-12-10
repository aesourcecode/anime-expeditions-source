local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Mock = require(Package.ClientData.Mock)
local RecipePins = require(ReplicatedStorage.Shared.RecipePins)
local ReplicaStore = require(Package.Utils.ReplicaStore)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    PinnedObjectives = require(Package.Components.HUD.PinnedObjectives),
    PinRecipeButton = require(Package.Components.Menu.Crafting.PinButton)
}

local QUESTS = {
    { Category = "Daily", Quest = "ClearStages", Progress = 3 },
    { Category = "Weekly", Quest = "CompleteChallenge", Progress = 2 }
}
local CRAFT = {
    Kind = "Crafting",
    Asset = "SpriteRainbow",
    CraftingStation = "Crafting",
    RecipeIndex = 2,
    Amount = 2
}
local EVOLUTION = {
    Kind = "Evolution",
    Asset = "KenpachiEVO",
    UnitID = "PreviewUnit",
    Amount = 1
}

return function(target, parentScope)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Private fixtures use the same replica paths as the live HUD.
    local store = ReplicaStore.new(scope)
    local player = store:Singleton("Player")
    local gamePlayer = store:Singleton("GamePlayer")
    local data = scope:Value({})
    Mock.Bind(scope, player, data)
    Mock.Bind(scope, gamePlayer, {})
    local preset = scope:Value("Quests")
    local expanded = scope:Value(true)
    local status = scope:Value("Preview data only")
    local questDefinitions = Dependencies.Information.Quests.Quests

    -- Functions
    local function makeQuest(fixture, pinTime)
        local definition = questDefinitions[fixture.Category][fixture.Quest]
        local progress = {}
        for key, objective in definition.Objectives do
            progress[key] = math.min(fixture.Progress, objective.Goal)
        end
        return {
            Pinned = pinTime,
            Completed = false,
            Claimed = false,
            ObjectiveProgress = progress
        }
    end

    local function setPreset(name)
        local output = {
            PinnedRecipes = {},
            QuestData = {},
            ItemData = {},
            UnitData = { PreviewUnit = { Asset = "Kenpachi", Locked = true } }
        }
        if name == "Quests" or name == "Mixed" then
            for index, fixture in QUESTS do
                output.QuestData[fixture.Category] = {
                    Quests = { [fixture.Quest] = makeQuest(fixture, index) }
                }
            end
        end
        if name == "Recipes" or name == "Mixed" then
            for index, recipe in { CRAFT, EVOLUTION } do
                output.PinnedRecipes = RecipePins.Update(
                    output.PinnedRecipes,
                    recipe,
                    true,
                    Dependencies.Information,
                    output.UnitData,
                    index
                ) or output.PinnedRecipes
            end
        end
        data:set(output)
        preset:set(name)
        expanded:set(true)
        status:set(`{name} preview · quest clicks and pins only affect these fixtures`)
    end

    local function editQuests(edit, includeMissing)
        local output = table.clone(peek(data))
        output.QuestData = table.clone(output.QuestData)
        for index, fixture in QUESTS do
            local category = table.clone(output.QuestData[fixture.Category] or {})
            category.Quests = table.clone(category.Quests or {})
            if not category.Quests[fixture.Quest] and not includeMissing then
                continue
            end
            local record = table.clone(category.Quests[fixture.Quest] or makeQuest(fixture, index))
            record.ObjectiveProgress = table.clone(record.ObjectiveProgress)
            edit(record, questDefinitions[fixture.Category][fixture.Quest], index)
            category.Quests[fixture.Quest] = record
            output.QuestData[fixture.Category] = category
        end
        data:set(output)
    end

    local function advanceQuests(complete)
        editQuests(function(record, definition)
            local completed = true
            for key, objective in definition.Objectives do
                local amount = if complete then objective.Goal else (record.ObjectiveProgress[key] or 0) + 1
                record.ObjectiveProgress[key] = math.min(amount, objective.Goal)
                completed = completed and amount >= objective.Goal
            end
            record.Completed = completed
        end)
        status:set(if complete then "Preview quests completed" else "Preview quest progress advanced")
    end

    local function onPinQuest(category, quest)
        local output = table.clone(peek(data))
        output.QuestData = table.clone(output.QuestData)
        local categoryData = table.clone(output.QuestData[category])
        categoryData.Quests = table.clone(categoryData.Quests)
        local record = table.clone(categoryData.Quests[quest])
        record.Pinned = if record.Pinned then nil else os.time()
        categoryData.Quests[quest] = record
        output.QuestData[category] = categoryData
        data:set(output)
        status:set(`{category} quest {if record.Pinned then "pinned" else "unpinned"}`)
    end

    local function onPinRecipe(recipe, pinned)
        local current = peek(data)
        local pins, message = RecipePins.Update(
            current.PinnedRecipes,
            recipe,
            pinned,
            Dependencies.Information,
            current.UnitData,
            os.time()
        )
        if not pins then
            status:set(message or "Already up to date")
            return
        end
        local output = table.clone(current)
        output.PinnedRecipes = pins
        data:set(output)
        expanded:set(true)
        status:set(if pinned then "Preview recipe pinned" else "Preview recipe unpinned")
    end

    local function setMaterials(amount)
        local output = table.clone(peek(data))
        local items = {}
        for _, pin in { CRAFT, EVOLUTION } do
            local recipe = RecipePins.Resolve(pin, Dependencies.Information)
            for _, requirement in recipe.Requirements do
                if Dependencies.Information:GetAssetType(requirement.Asset) ~= "Unit" then
                    items[requirement.Asset] = { Amount = amount }
                end
            end
        end
        output.ItemData = items
        data:set(output)
        status:set(if amount > 0 then "Preview materials filled" else "Preview materials cleared")
    end

    local function reset()
        setPreset(peek(preset))
    end

    local function toggle()
        expanded:set(not peek(expanded))
    end

    local questControls = {
        {
            Text = "Advance Quests",
            Action = function()
                advanceQuests(false)
            end
        },
        {
            Text = "Complete Quests",
            Action = function()
                advanceQuests(true)
            end
        },
        {
            Text = "Claim Completed",
            Action = function()
                editQuests(function(record)
                    if record.Completed then
                        record.Claimed = true
                    end
                end)
                status:set("Completed preview quests removed from the tracker")
            end
        },
        {
            Text = "Pin Quests",
            Action = function()
                editQuests(function(record, definition, index)
                    record.Pinned = index
                    record.Claimed = false
                end, true)
                expanded:set(true)
                status:set("Preview quests pinned")
            end
        }
    }
    setPreset("Quests")

    -- Layout
    scope:Block({
        Name = "PinnedObjectivesStory",
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        BackgroundColor3 = Color3.fromRGB(23, 22, 28),
        BackgroundTransparency = 0,
        Padding = UDim.new(0, 12),
        Parent = target,

        [Children] = {
            scope:New "UIPadding" {
                PaddingTop = UDim.new(0, 20),
                PaddingBottom = UDim.new(0, 20),
                PaddingLeft = UDim.new(0, 20),
                PaddingRight = UDim.new(0, 20)
            },
            scope:StyledTextLabel({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = status,
                TextSize = 16,
                TextWrapped = true
            }),
            Presets = scope:Block({
                Size = UDim2.fromScale(1, 0),
                FillDirection = Enum.FillDirection.Horizontal,
                Wraps = true,
                Padding = UDim.new(0, 8),
                LayoutOrder = 10,

                [Children] = {
                    scope:ForPairs({ "Quests", "Recipes", "Mixed", "Empty" }, function(use, scope, index, name)
                        return index,
                            scope:PrimaryButton({
                                Name = name,
                                Size = UDim2.fromOffset(112, 36),
                                Text = name,
                                TextSize = 18,
                                Gradient = scope:Switch(scope:IsEqual(preset, name))({
                                    [true] = Colors.Gradients.Cyan,
                                    [false] = Colors.Gradients.Grey
                                }),
                                LayoutOrder = index,

                                [OnEvent("Activated")] = function()
                                    setPreset(name)
                                end
                            })
                    end),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(100, 36),
                        Text = "Reset",
                        TextSize = 18,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = reset
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(100, 36),
                        Text = "Toggle",
                        TextSize = 18,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = toggle
                    })
                }
            }),
            QuestControls = scope:Block({
                Size = UDim2.fromScale(1, 0),
                FillDirection = Enum.FillDirection.Horizontal,
                Wraps = true,
                Padding = UDim.new(0, 8),
                LayoutOrder = 20,

                [Children] = scope:ForPairs(questControls, function(use, scope, index, control)
                    return index,
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(160, 36),
                            Text = control.Text,
                            TextSize = 18,
                            LayoutOrder = index,

                            [OnEvent("Activated")] = control.Action
                        })
                end)
            }),
            RecipeControls = scope:Block({
                Size = UDim2.fromScale(1, 0),
                FillDirection = Enum.FillDirection.Horizontal,
                Wraps = true,
                Padding = UDim.new(0, 8),
                LayoutOrder = 30,

                [Children] = {
                    scope:PinRecipeButton({
                        Size = UDim2.fromOffset(36, 36),
                        Recipe = CRAFT,
                        PlayerSource = player,
                        OnPin = onPinRecipe
                    }),
                    scope:PinRecipeButton({
                        Size = UDim2.fromOffset(36, 36),
                        Recipe = EVOLUTION,
                        PlayerSource = player,
                        OnPin = onPinRecipe,
                        LayoutOrder = 10
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(150, 36),
                        Text = "Add Materials",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = function()
                            setMaterials(100000)
                        end
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.fromOffset(150, 36),
                        Text = "Use Materials",
                        TextSize = 18,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 30,

                        [OnEvent("Activated")] = function()
                            setMaterials(0)
                        end
                    })
                }
            }),
            Tracker = scope:New "Frame" {
                Name = "Tracker",
                Size = UDim2.new(1, 0, 0, 440),
                BackgroundTransparency = 1,
                LayoutOrder = 40,

                [Children] = scope:PinnedObjectives({
                    Position = UDim2.fromScale(1, 0),
                    AnchorPoint = Vector2.xAxis,
                    HorizontalAlignment = Enum.HorizontalAlignment.Right,
                    UIScale = 1,
                    PlayerSource = player,
                    GamePlayerSource = gamePlayer,
                    QuestData = scope:KeyOf(data, "QuestData"),
                    Expanded = expanded,
                    OnToggle = toggle,
                    OnPinRecipe = onPinRecipe,
                    OnPinQuest = onPinQuest,
                    OnViewQuest = function(category, quest)
                        status:set(`Preview: open {category} / {quest}`)
                    end
                })
            }
        }
    })

    return function()
        scope:doCleanup()
    end
end
