local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Shared = require(Package.Shared)
local State = require(Package.State)
local Children = Fusion.Children
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    ScreenGui = require(Package.Components.Base.ScreenGui),
    Production = require(script.Parent.Production)
}

local registered

-- Register once per client session, using the same router as the other menus. The enabled
-- Computed owns and cleans every preview, input, and UI connection.
return function()
    assert(RunService:IsClient(), "AvatarEditor.Register must run on the client")
    if registered then
        return registered
    end

    local scope = scoped(Fusion, State, Components)
    local isEnabled = scope:Value(false)
    Nodes.REGISTER_MENU:InvokeSelf("AvatarEditor", isEnabled)

    local function open()
        if peek(Shared.IsInGame) then
            return
        end
        Nodes.TOGGLE_MENU:FireSelf("AvatarEditor", true)
    end

    local function close()
        Nodes.TOGGLE_MENU:FireSelf("AvatarEditor", false)
    end

    local screenGui = scope:ScreenGui({
        Name = "AvatarEditor",
        DisplayOrder = 20,
        -- The editor applies InsetPadding once around its content, leaving scenery
        -- full-screen.
        ScreenInsets = Enum.ScreenInsets.None,
        SafeAreaCompatibility = Enum.SafeAreaCompatibility.None,
        ClipToDeviceSafeArea = false,

        [Children] = scope:Computed(function(use, scope: typeof(scope))
            if not use(isEnabled) or use(Shared.IsInGame) then
                return
            end

            -- Scene owns and restores its camera; the menu owns gameplay controls.
            table.insert(scope, Actions.ToggleControls(false))

            local restoreHUD = Nodes.HIDE_HUD:InvokeSelf()
            if restoreHUD then
                table.insert(scope, restoreHUD)
            end
            return scope:Production({
                OnClose = close
            })
        end)
    })

    -- The native dropdown renders unknown actions with their supplied text and default
    -- navigation icon, so this adds a labeled entry without shared edits.
    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if not use(Shared.IsInGame) then
                table.insert(scope, Actions.AddTopBarDropdownAction("Avatar Editor", open))
            end
        end))
        :onChange(function() end)
    scope:BindAction("OpenAvatarEditor", open)
    scope:BindAction("CloseAvatarEditor", close)

    registered = {
        Open = open,
        Close = close,
        Enabled = isEnabled,
        ScreenGui = screenGui
    }
    return registered
end
