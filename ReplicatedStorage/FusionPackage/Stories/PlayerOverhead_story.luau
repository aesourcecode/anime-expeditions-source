local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Children = Fusion.Children
local peek = Fusion.peek
local scoped = Fusion.scoped
local innerScope = Fusion.innerScope

local Components = {
    PlayerOverhead = require(Package.Components.HUD.PlayerOverhead)
}

local Dependencies = require(Package.Dependencies)
local id = 0

local function createMockMessage()
    id += 1

    return table.freeze({
        Text = `Hello! {id}`,
        MessageId = id,
        Timestamp = {
            UnixTimestamp = os.clock()
        }
    })
end

return function(target, scope: Fusion.Scope)
    local scope = if scope then innerScope(scope, Fusion, State, Components) else scoped(Fusion, State, Components)

    local character = Actions.GetAssetModel("Sabo"):Clone()
    character:PivotTo(
        CFrame.lookAt(
            workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -8).Position,
            workspace.CurrentCamera.CFrame.Position
        )
    )
    character.Parent = workspace
    table.insert(scope, character)

    local messages = scope:Value({})
    local mockPlayer = {
        Name = "Cadaful",
        DisplayName = "Cada",
        Character = character,
        UserId = Players.LocalPlayer.UserId,

        GetPropertyChangedSignal = function()
            return {
                Connect = function()
                    return {}
                end
            }
        end,
        Destroying = {
            Connect = function()
                return {}
            end
        }
    }

    Dependencies.PlayerOverheadData = {
        [mockPlayer] = {
            Level = 10,
            GuildName = "Test Guild",
            GuildColor = "000000",
            GuildImage = string.gsub(Images.MenuIcons.Guild, "rbxassetid://", ""),
            TitleData = {
                Asset = "TournamentConquerorTitle"
            }
        }
    }

    Dependencies.PlayerChatMessages = {
        [mockPlayer] = messages
    }

    table.insert(
        scope,
        task.spawn(function()
            scope:New "Frame" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Parent = target,

                [Children] = {
                    scope:PlayerOverhead({})
                }
            }
        end)
    )

    table.insert(
        scope,
        task.spawn(function()
            while true do
                local rawMessages = peek(messages)
                local newMessage = createMockMessage()
                table.insert(rawMessages, newMessage)
                messages:set(rawMessages)

                table.insert(
                    scope,
                    task.delay(15, function()
                        local index = table.find(rawMessages, newMessage)
                        table.remove(rawMessages, index)
                        messages:set(rawMessages)
                    end)
                )

                task.wait(5)
            end
        end)
    )

    return function()
        scope:doCleanup()
    end
end
