local Info = {}

-- Only ViewportOffset is read from here; everything else comes from the sheet. A skin's
-- offset replaces the unit's, so Alucard's own offset doesn't apply while it's equipped
Info.ViewportOffset = CFrame.new(0, 0.4, 0)

return Info
