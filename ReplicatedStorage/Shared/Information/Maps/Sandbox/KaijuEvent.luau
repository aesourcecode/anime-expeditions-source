local EventMap = require(script.Parent.Parent.Event.KaijuEvent)

local Map = table.clone(EventMap)

-- Sandbox repeats wave groups; the event supplies one finite wave list.
Map.Waves = { EventMap.Waves }

return Map
