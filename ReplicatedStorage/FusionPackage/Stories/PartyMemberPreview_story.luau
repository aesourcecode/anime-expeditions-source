local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local PartyView = Package.Components.Menu.PartyView
local getCameraCFrame = require(PartyView.getCameraCFrame)
local Components = {
    MemberPreview = require(PartyView.MemberPreview),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    ScreenGui = require(Package.Components.Base.ScreenGui),
    MouseCamera = require(Package.Components.Camera.MouseCamera),
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

return function(target, parentScope)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Use the same tooltip controller and the game's native Edit-mode hover fixture.
    scope:TooltipController({})
    if not game:GetService("RunService"):IsRunning() then
        Dependencies.SetupMockHoverable(scope)
    end

    -- Isolated fixtures; no player data or production party actions are changed.
    local members = {}
    local models = {}
    local assets = { "BenimaruEVO", "Enel", "MegumiEVO", "KafkaEVO", "SkullKnightEVO", "Sanji" }
    for index = 1, 4 do
        local member = {
            Name = `PreviewMember{index}`,
            DisplayName = if index == 2 then "A Very Long Party Member Name" else `Party Member {index}`,
            UserId = -1000 - index
        }
        members[index] = member

        local model = PartyView.Character.Model:Clone()
        model.Name = `PartyPreviewCharacter{index}`
        model:PivotTo(PartyView.Character.ModelCFrames[tostring(index)].Value)
        scope:Hydrate(model) {
            Parent = workspace
        }
        models[index] = model
    end

    local function createTeams()
        local teams = {}
        for memberIndex, member in members do
            local slots = {}
            for index, asset in assets do
                slots[tostring(index)] = {
                    Asset = asset,
                    Level = 10 + index * memberIndex,
                    Shiny = index == memberIndex
                }
            end
            teams[tostring(member.UserId)] = { MaxSlots = 6, Slots = slots }
        end
        return teams
    end

    local partyMembers = scope:Value(table.clone(members))
    local teams = scope:Value(createTeams())
    local enabled = scope:Value(true)
    local viewport = scope:ViewportSize()
    local focus = PartyView.FocusCFrame.Value
    local offset = focus:ToObjectSpace(PartyView.CameraCFrame.Value)
    local cameraCFrame = scope:Computed(function(use)
        return getCameraCFrame(focus, offset, 70, use(viewport), 0.225)
    end)
    if game:GetService("RunService"):IsRunning() then
        scope:MouseCamera(cameraCFrame)
    else
        local camera = workspace.CurrentCamera
        local originalCFrame, originalFieldOfView = camera.CFrame, camera.FieldOfView
        camera.FieldOfView = 70
        table.insert(
            scope,
            scope:Observer(cameraCFrame):onBind(function()
                camera.CFrame = peek(cameraCFrame)
            end)
        )
        table.insert(scope, function()
            camera.CFrame = originalCFrame
            camera.FieldOfView = originalFieldOfView
        end)
    end

    local function swapTeams()
        local nextTeams = table.clone(peek(teams))
        local first, second = tostring(members[1].UserId), tostring(members[2].UserId)
        nextTeams[first], nextTeams[second] = nextTeams[second], nextTeams[first]
        teams:set(nextTeams)
    end

    local function emptyTeams()
        local nextTeams = {}
        for _, member in members do
            nextTeams[tostring(member.UserId)] = { MaxSlots = 6, Slots = {} }
        end
        teams:set(nextTeams)
    end

    local function reset()
        teams:set(createTeams())
        partyMembers:set(table.clone(members))
        enabled:set(true)
    end

    local controls = {
        { Text = "Swap Teams", Callback = swapTeams },
        { Text = "Empty Teams", Callback = emptyTeams },
        {
            Text = "Remove Member",
            Callback = function()
                local nextMembers = table.clone(peek(partyMembers))
                table.remove(nextMembers, 1)
                partyMembers:set(nextMembers)
            end
        },
        {
            Text = "Hide / Show",
            Callback = function()
                enabled:set(not peek(enabled))
            end
        },
        { Text = "Reset", Callback = reset }
    }

    scope:ScreenGui({
        Name = "PartyMemberPreviewStory",
        ScreenInsets = Enum.ScreenInsets.None,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 9,

        [Children] = {
            scope:MemberPreview({
                Models = models,
                Players = partyMembers,
                MemberTeams = teams,
                Enabled = enabled
            }),
            scope:Block({
                Position = UDim2.fromScale(0.7, 0.2),
                AnchorPoint = Vector2.new(0.5, 0),
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    scope:StyledTextLabel({
                        Text = "Hover a character to view their team",
                        TextSize = 24,
                        LayoutOrder = 0
                    }),
                    scope:ForPairs(controls, function(use, scope: typeof(scope), index, control)
                        return index,
                            scope:PrimaryButton({
                                Size = UDim2.fromOffset(240, 48),
                                Text = control.Text,
                                TextSize = 22,
                                Gradient = Colors.Gradients.Grey,
                                LayoutOrder = index,

                                [OnEvent("Activated")] = control.Callback
                            })
                    end)
                }
            })
        }
    })

    return function()
        scope:doCleanup()
    end
end
