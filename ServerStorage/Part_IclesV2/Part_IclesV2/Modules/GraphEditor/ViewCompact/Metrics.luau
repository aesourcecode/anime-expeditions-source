--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    ViewCompact/Metrics: sizes of the compact graph window, offsets at UI scale 1. Controls and menu
    are caption-sized at both text sizes, so the plot keeps the room.
    Width x Height is the window with its tab; MinWidth x MinHeight, the least it resizes to, still
    fits the bottom row's controls side by side.
      FramePad              between the frame's edge and the plot, in every mode: the border the
                            window is held by, wide enough to press on
      TabHeight             the tab on the frame's top edge, as wide as what it holds
      TabPad, Grip          the tab's side padding, and the control-free room at its left end with
                            the grip dots, where the tab is picked up
      Switch, SwitchHeight  the Curve | Presets switch
      Header                the band along the top of the plot's surface, for the property's name
      MenuWidth, MenuRow    the "..." menu and one row of it; MenuField is a number row's field
      SmoothSlider          the bottom row's Smooth slider with its readout; SmoothValue the readout
]]

local Metrics = {
    Width = 488,
    Height = 288,
    MinWidth = 478,
    MinHeight = 210,
    FramePad = 10,
    TabHeight = 25,
    TabPad = 4,
    Grip = 28,
    Switch = 116,
    SwitchHeight = 20,
    Header = 18,
    BottomRow = 22,
    RangeField = 40,
    FooterButton = 52,
    SmoothSlider = 84,
    SmoothValue = 32,
    Tile = 60,
    TileGap = 6,
    Caption = 14,
    MenuWidth = 160,
    MenuRow = 20,
    MenuField = 44
}

return Metrics
