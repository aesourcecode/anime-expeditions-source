--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    SheetFrame  -  one frame of a columns x rows spritesheet inside a host, whatever the sheet's
    resolution: the sheet is drawn that many times the host's size in a clipping window and moved by
    whole frames. ImageRectSize would need the sheet's pixel size, which a plugin cannot read.
      SheetFrame.new(host) -> view      host: an ImageLabel or ImageButton; the view fills it, under
                                        the host's other children
      view.show(image, columns, rows)   image: a content link; clears the host's own image. No rows:
                                        a square sheet
      view.setFrame(index)              0-based, row by row; wraps past the last frame
      view.hide()
      view.shown                        true from show until hide
    The host draws its own image or a frame, never both: giving it an image hides the view. A frame
    is stretched to the host's shape, as a flipbook particle's is.
]]

local SheetFrame = {}

function SheetFrame.new(host)
    local window = Instance.new("Frame")
    window.Name = "SheetFrame"
    window.BackgroundTransparency = 1
    window.BorderSizePixel = 0
    window.Size = UDim2.fromScale(1, 1)
    window.ClipsDescendants = true
    window.Visible = false
    window.Parent = host

    local sheet = Instance.new("ImageLabel")
    sheet.Name = "Sheet"
    sheet.BackgroundTransparency = 1
    sheet.BorderSizePixel = 0
    sheet.ScaleType = Enum.ScaleType.Stretch
    sheet.Parent = window

    local view = { shown = false }
    local columns = 1
    local rows = 1

    function view.setFrame(index)
        local frame = index % (columns * rows)
        local column = frame % columns
        local row = math.floor(frame / columns)
        sheet.Position = UDim2.fromScale(-column, -row)
    end

    function view.show(image, sheetColumns, sheetRows)
        columns = math.max(math.floor(sheetColumns), 1)
        rows = math.max(math.floor(sheetRows or sheetColumns), 1)
        view.shown = true
        host.Image = ""
        sheet.Size = UDim2.fromScale(columns, rows)
        if sheet.Image ~= image then
            sheet.Image = image
        end
        view.setFrame(0)
        window.Visible = true
    end

    function view.hide()
        view.shown = false
        window.Visible = false
    end

    host:GetPropertyChangedSignal("Image"):Connect(function()
        if host.Image ~= "" then
            view.hide()
        end
    end)

    return view
end

return SheetFrame
