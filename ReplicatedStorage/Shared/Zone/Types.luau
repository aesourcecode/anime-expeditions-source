local main = script.Parent

local Zone = require(main.SimpleZone)

type LessSimpleZoneInternal<ZoneStructure, T...> = {
    UpdateVolume: typeof( --[[
            Updates the volume of this <code>Zone</code>.
        ]]
        function(self: LessSimpleZoneInternal<ZoneStructure, T...>, ...: T...) end
    ),
    GetRandomPoint: typeof( --[[
            Gets a random point within this <code>Zone</code>.
        ]]
        function(self: LessSimpleZoneInternal<ZoneStructure, T...>): vector end
    ),
    IsPointWithinZone: typeof( --[[
            Checks if <code>point</code> is located within this <code>Zone</code>.
        ]]
        function(self: LessSimpleZoneInternal<ZoneStructure, T...>, point: vector): (boolean, ZoneStructure?) end
    ),
    IsBoxWithinZone: typeof( --[[
            Checks if <code>box</code> is within this <code>Zone</code>.
        ]]
        function(
            self: LessSimpleZoneInternal<ZoneStructure, T...>,
            cframe: CFrame,
            size: vector
        ): (boolean, ZoneStructure?)
        end
    ),
    CombineWith: typeof( --[[
            Combines this <code>Zone</code>s volume with <code>other</code>.
        ]]
        function(
            self: LessSimpleZoneInternal<ZoneStructure, T...>,
            other: LessSimpleZoneInternal<ZoneStructure, T...>
        )
        end
    ),

    ZoneType: string,
    Volume: any
}

export type Box = Zone.Box
export type LessSimpleZone<U, T...> = Zone.Zone & LessSimpleZoneInternal<U, T...>

return nil
