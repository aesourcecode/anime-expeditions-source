-- Placeholder: Hollow Desert Act 3, then its last five waves repeated past the captain's
-- thaw
local Waves = table.clone(require(script.Parent.Parent.Parent.Story.HuecoMundo["Act 3"]).Waves)

for wave = #Waves + 1, 40 do
    Waves[wave] = Waves[wave - 5]
end

return Waves
