--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    CopyText  -  a plugin can neither write the clipboard nor open a web page (Plugin:OpenWikiPage opens
    only Roblox's documentation), so a link or an id shows in a read-only text box, selected for Ctrl+C.
      CopyText.select(box)   focuses the box with all its text selected
]]

local CopyText = {}

function CopyText.select(box)
    box:CaptureFocus()
    box.SelectionStart = 1
    box.CursorPosition = #box.Text + 1
end

return CopyText
