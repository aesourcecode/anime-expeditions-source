--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    Migrate/Natives  -  the native Beams and Lights of an item's RenderTemplate. One that is on and
    unmarked shines at the source while nothing plays (an older transform, or a Beam added by hand).
      needs(item)    true while its RenderTemplate holds such a one
      migrate(item)  turns them off and marks them (Part/AtRest) so every copy keeps them; true when
                     anything changed
    Called by Migrate.getIssues and Migrate.fix. Mutates the item's LIVE RenderTemplate, inside the
    undo step of whoever runs Fix. Requires Part/AtRest only.
]]

local AtRest = require(script.Parent.Parent.Part.AtRest)

local Natives = {}

local function templateOf(item)
    return item:FindFirstChild("RenderTemplate")
end

function Natives.needs(item)
    return AtRest.needs(templateOf(item))
end

function Natives.migrate(item)
    return AtRest.silence(templateOf(item))
end

return Natives
