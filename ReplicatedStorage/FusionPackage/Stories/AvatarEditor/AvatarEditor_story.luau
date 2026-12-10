local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Players = game:GetService("Players")
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fixtures = require(script.Parent.Fixtures)
local Fusion = require("@packages/Fusion")
local Information = require(ReplicatedStorage.Shared.Information)
local PreviewModel = require(script.Parent.PreviewModel)
local Reducer = require(script.Parent.Reducer)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek

local Components = {
    AvatarEditor = require(Package.Components.Menu.AvatarEditor),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

local SCENARIOS = { "Default", "Empty", "Busy", "Long Content" }
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then Fusion.innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Fixture State
    local scenario = scope:Value("Default")
    local snapshot = scope:Value(Fixtures.Create(Information, "Default"))
    local visible = scope:Value(true)
    local busy = scope:Value(false)
    local smallViewport = scope:Value(false)
    local status = scope:Value("Preview · Equip items to try the editor. Changes stay in this story.")
    local rootSize = scope:Value(Vector2.new(1440, 900))
    local slots = scope:Computed(function(use)
        return use(snapshot).Slots
    end)
    local inventory = scope:Computed(function(use)
        return use(snapshot).Inventory
    end)
    local equipped = scope:Computed(function(use)
        return use(snapshot).Equipped
    end)
    local playerName = scope:Computed(function(use)
        return use(snapshot).PlayerName
    end)
    local overheadData = scope:Computed(function(use)
        local current = use(snapshot)
        local title = current.Inventory[current.Equipped.Title]
        local data = table.clone((use(Dependencies.PlayerOverheadData) or {})[Players.LocalPlayer] or { Level = 1 })
        data.TitleData = title
        return data
    end)

    -- Preview Composition
    local preview = scope:Computed(function(use, scope: typeof(scope))
        if not use(visible) then
            return nil
        end
        return PreviewModel.Build(scope)
    end)
    local avatarModel = scope:Computed(function(use)
        local current = use(preview)
        return current and use(current.Model)
    end)
    local animation = scope:Computed(function(use)
        local current = use(preview)
        return current and use(current.Animation)
    end)
    local toolbarScale = scope:Computed(function(use)
        return math.max(0.1, math.min(1, (use(rootSize).X - 24) / 1016))
    end)

    -- Functions
    local function reset()
        local currentScenario = peek(scenario)
        snapshot:set(Fixtures.Create(Information, currentScenario))
        busy:set(currentScenario == "Busy")
        visible:set(true)
        status:set(if currentScenario == "Empty"
            then "Preview · Empty inventory. Choose Default to restore the real catalog fixtures."
            elseif currentScenario == "Busy" then "Preview · Request pending. Equip and remove actions are disabled."
            else "Preview · Fresh local fixture. Equip, remove, search, rotate, and zoom.")
    end

    local function equip(slotId: string, itemId: string)
        local nextSnapshot, message, changed = Reducer.Equip(peek(snapshot), slotId, itemId, peek(busy))
        if changed then
            snapshot:set(nextSnapshot)
        end
        status:set(message)
    end

    local function unequip(slotId: string)
        local nextSnapshot, message, changed = Reducer.Unequip(peek(snapshot), slotId, peek(busy))
        if changed then
            snapshot:set(nextSnapshot)
        end
        status:set(message)
    end

    local function close()
        visible:set(false)
        status:set("Preview · Editor closed. Reopen keeps the current outfit; Reset restores the fixture.")
    end

    local function reopen()
        visible:set(true)
        status:set("Preview · Editor reopened with the current local outfit.")
    end

    -- Story Controls
    local scenarioButtons = {}
    for index, name in SCENARIOS do
        scenarioButtons[index] = scope:PrimaryButton({
            Name = name .. "Scenario",
            Size = UDim2.fromOffset(146, 38),
            Position = UDim2.fromOffset(0, 0),
            AnchorPoint = Vector2.zero,
            LayoutOrder = index,
            Text = name,
            TextSize = 18,
            Gradient = scope:Computed(function(use)
                return if use(scenario) == name then Colors.Gradients.Blue else Colors.Gradients.DarkGrey
            end),

            [OnEvent("Activated")] = function()
                scenario:set(name)
                reset()
            end
        })
    end

    local root = scope:New "Frame" {
        Name = "AvatarEditorStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(14, 16, 21),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = target,

        [Fusion.Out("AbsoluteSize")] = rootSize,

        [Children] = {
            Toolbar = scope:Block({
                Name = "StoryToolbar",
                Size = UDim2.fromOffset(1016, 38),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.new(0.5, 0, 0, 10),
                AnchorPoint = Vector2.new(0.5, 0),
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),
                ZIndex = 2000,

                [Children] = {
                    scenarioButtons,
                    scope:New "UIScale" {
                        Scale = toolbarScale
                    },
                    scope:PrimaryButton({
                        Name = "ResetPreview",
                        Size = UDim2.fromOffset(108, 38),
                        AnchorPoint = Vector2.zero,
                        LayoutOrder = 10,
                        Text = "Reset",
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,

                        [OnEvent("Activated")] = reset
                    }),
                    scope:PrimaryButton({
                        Name = "ReopenPreview",
                        Size = UDim2.fromOffset(120, 38),
                        AnchorPoint = Vector2.zero,
                        LayoutOrder = 11,
                        Text = "Reopen",
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,

                        [OnEvent("Activated")] = reopen
                    }),
                    scope:PrimaryButton({
                        Name = "ResizePreview",
                        Size = UDim2.fromOffset(156, 38),
                        AnchorPoint = Vector2.zero,
                        LayoutOrder = 12,
                        Text = scope:Computed(function(use)
                            return if use(smallViewport) then "Normal View" else "Small View"
                        end),
                        TextSize = 18,
                        Gradient = Colors.Gradients.DarkGrey,

                        [OnEvent("Activated")] = function()
                            smallViewport:set(not peek(smallViewport))
                        end
                    })
                }
            }),
            PreviewRegion = scope:New "Frame" {
                Name = "PreviewRegion",
                Size = UDim2.new(1, 0, 1, -100),
                Position = UDim2.fromOffset(0, 58),
                BackgroundTransparency = 1,

                [Children] = scope:New "Frame" {
                    Name = "PreviewCanvas",
                    Size = scope:Computed(function(use)
                        return if use(smallViewport) then UDim2.fromScale(0.72, 0.72) else UDim2.fromScale(1, 1)
                    end),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundColor3 = Color3.fromRGB(8, 12, 18),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ClipsDescendants = true,

                    [Children] = scope:Computed(function(use, scope: typeof(scope))
                        if not use(visible) then
                            return nil
                        end
                        return scope:AvatarEditor({
                            Slots = slots,
                            Inventory = inventory,
                            Equipped = equipped,
                            AvatarModel = avatarModel,
                            Animation = animation,
                            EmoteExtraData = scope:Computed(function(use)
                                local data = use(Dependencies.PlayerData)
                                return {
                                    OwnerStats = if data then data.Stats else { TraitsRerolled = 1234 }
                                }
                            end),
                            PlayerName = playerName,
                            OverheadData = overheadData,
                            PreviewPlayer = Players.LocalPlayer,
                            Busy = busy,
                            Status = "Preview",
                            OnEquip = equip,
                            OnUnequip = unequip,
                            OnClose = close
                        })
                    end)
                }
            },
            Status = scope:StyledTextLabel({
                Name = "PreviewStatus",
                Size = UDim2.new(1, -24, 0, 34),
                Position = UDim2.new(0, 12, 1, -38),
                Text = status,
                TextSize = 14,
                TextWrapped = true,
                FontFace = BODY_FONT,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = Color3.fromRGB(198, 209, 223),
                ZIndex = 2000
            })
        }
    }

    scope:Observer(scenario):onBind(function()
        root:SetAttribute("PreviewScenario", peek(scenario))
    end)
    scope:Observer(status):onBind(function()
        root:SetAttribute("PreviewStatus", peek(status))
    end)

    return function()
        scope:doCleanup()
    end
end
