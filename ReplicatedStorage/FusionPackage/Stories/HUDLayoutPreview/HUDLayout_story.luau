local Package = script:FindFirstAncestor("FusionPackage")
local Editor = require(script.Parent.Editor)
local Fusion = require("@packages/Fusion")
local Information = require(game.ReplicatedStorage.Shared.Information)
local LayoutModel = require(script.Parent.LayoutModel)
local Maps = require(game.ReplicatedStorage.Shared.Information.Maps)
local Overrides = require(script.Parent.Overrides)
local SettingsCodec = require(script.Parent.SettingsCodec)
local State = require(Package.State)

return function(target: Instance, parentScope: Fusion.Scope?)
    local scope = if parentScope then Fusion.innerScope(parentScope, Fusion, State) else Fusion.scoped(Fusion, State)

    -- A fresh fixture on each mount. Saving only changes this local variable.
    local savedPreview = LayoutModel.Create()
    local preview
    preview = Editor(scope, {
        Parent = target,
        InitialLayout = savedPreview,
        AutoPlayBlacklist = Information.AutoPlayUtils.BlacklistedGamemodes,
        MatchImage = Maps.PreviewInfo.SchoolGrounds.PreviewImage,
        OnSave = function(snapshot)
            local encoded = SettingsCodec.Encode(snapshot)
            savedPreview = Overrides.ToSnapshot(SettingsCodec.Decode(encoded))
            preview:SetAttribute("SavedSetting", encoded)
        end,
        OnAction = function(_id, _context)
            -- The editor displays the request. No production actions are invoked.
        end
    })
    preview:SetAttribute("PreviewOnly", true)
    preview:SetAttribute("SavedSetting", "")

    return function()
        scope:doCleanup()
    end
end
