local Info = {}

Info.DisplayName = "Magma Slime"
Info.Rarity = "Exclusive"
Info.Type = "Mount"
Info.Description = "A molten slime that oozes along, carrying its rider in its crater."
Info.Update = 6
Info.MountSpeed = 25
Info.SprintSpeed = 75
Info.AnimationFadeTime = 0.25
-- Lowered with Offset Y so the slime stays grounded while the rider sinks into the
-- crater.
Info.RideHeight = 1.15
Info.Offset = CFrame.new(-0.2557, -0.3062, 1.4931, -1, 0, 0, 0, 1, 0, 0, 0, -1)

return Info
