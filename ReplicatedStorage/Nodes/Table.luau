-- Table Stephen Leitnick September 13, 2017

--[=[
    @class Table

    A collection of helpful table utility functions. Many of these functions are carried over from JavaScript or
    Python that are not present in Lua.

    Tables that only work specifically with arrays or dictionaries are marked as such in the documentation.


    :::info Immutability
    All functions (_except_ `SwapRemove`, `SwapRemoveFirstValue`, and `Lock`) treat tables as immutable and will return
    copies of the given table(s) with the operations performed on the copies.
]=]
local Table = {}

local HttpService = game:GetService("HttpService")
local rng = Random.new()

--[=[
    @within Table
    @function Copy
    @param tbl table -- Table to copy
    @param deep boolean? -- Whether or not to perform a deep copy
    @return table

    Creates a copy of the given table. By default, a shallow copy is
    performed. For deep copies, a second boolean argument must be
    passed to the function.

    :::caution No cyclical references
    Deep copies are _not_ protected against cyclical references. Passing
    a table with cyclical references _and_ the `deep` parameter set to
    `true` will result in a stack-overflow.
]=]
local function Copy<T>(t: T, deep: boolean?): T
    if not deep then
        return (table.clone(t :: any) :: any) :: T
    end
    local function DeepCopy(tbl: { any })
        local tCopy = table.clone(tbl)
        for k, v in tCopy do
            if type(v) == "table" then
                tCopy[k] = DeepCopy(v)
            end
        end
        return tCopy
    end
    return DeepCopy(t :: any) :: T
end

--[=[
    @within Table
    @function CopyArray
    @param tbl table -- Array to copy
    @param deep boolean? -- Whether or not to perform a deep copy
    @return table

    Creates a copy of the given array. By default, a shallow copy is
    performed. For deep copies, a second boolean argument must be
    passed to the function.

    Unlike `Copy`, this function correctly handles sparse arrays by explicitly
    iterating over all key-value pairs and ensuring the output is a valid Lua array.
]=]
local function CopyArray<T>(t: T, deep: boolean?): T
    if not deep then
        local tCopy = {}
        for k, v in t do
            table.insert(tCopy, v)
        end
        return tCopy :: T
    end

    local function DeepCopy(tbl: { [any]: any })
        local tCopy = {}
        for k, v in tbl do
            if type(v) == "table" then
                table.insert(tCopy, DeepCopy(v))
            else
                table.insert(tCopy, v)
            end
        end
        return tCopy
    end

    return DeepCopy(t :: any) :: T
end

--[=[
    @within Table
    @function Sync
    @param srcTbl table -- Source table
    @param templateTbl table -- Template table
    @return table

    Synchronizes the `srcTbl` based on the `templateTbl`. This will make
    sure that `srcTbl` has all of the same keys as `templateTbl`, including
    removing keys in `srcTbl` that are not present in `templateTbl`. This
    is a _deep_ operation, so any nested tables will be synchronized as
    well.

    ```lua
    local template = {kills = 0, deaths = 0, xp = 0}
    local data = {kills = 10, experience = 12}
    data = Table.Sync(data, template)
    print(data) --> {kills = 10, deaths = 0, xp = 0}
    ```

    :::caution Data Loss Warning
    This is a two-way sync, so the source table will have data
    _removed_ that isn't found in the template table. This can
    be problematic if used for player data, where there might
    be dynamic data added that isn't in the template.

    For player data, use `Table.Reconcile` instead.
]=]
local function Sync<S, T>(srcTbl: S, templateTbl: T): T
    assert(type(srcTbl) == "table", "First argument must be a table")
    assert(type(templateTbl) == "table", "Second argument must be a table")

    local tbl = table.clone(srcTbl)

    -- If 'tbl' has something 'templateTbl' doesn't, then remove it from 'tbl' If 'tbl'
    -- has something of a different type than 'templateTbl', copy from 'templateTbl' If
    -- 'templateTbl' has something 'tbl' doesn't, then add it to 'tbl'
    for k, v in pairs(tbl) do
        local vTemplate = templateTbl[k]

        -- Remove keys not within template:
        if vTemplate == nil then
            tbl[k] = nil

            -- Synchronize data types:
        elseif type(v) ~= type(vTemplate) then
            if type(vTemplate) == "table" then
                tbl[k] = Copy(vTemplate, true)
            else
                tbl[k] = vTemplate
            end

            -- Synchronize sub-tables:
        elseif type(v) == "table" then
            tbl[k] = Sync(v, vTemplate)
        end
    end

    -- Add any missing keys:
    for k, vTemplate in pairs(templateTbl) do
        local v = tbl[k]

        if v == nil then
            if type(vTemplate) == "table" then
                tbl[k] = Copy(vTemplate, true)
            else
                tbl[k] = vTemplate
            end
        end
    end

    return (tbl :: any) :: T
end

--[=[
    @within Table
    @function Reconcile
    @param source table
    @param template table
    @return table

    Performs a one-way sync on the `source` table against the
    `template` table. Any keys found in `template` that are
    not found in `source` will be added to `source`. This is
    useful for syncing player data against data template tables
    to ensure players have all the necessary keys, while
    maintaining existing keys that may no longer be in the
    template.

    This is a deep operation, so nested tables will also be
    properly reconciled.

    ```lua
    local template = {kills = 0, deaths = 0, xp = 0}
    local data = {kills = 10, abc = 20}
    local correctedData = Table.Reconcile(data, template)

    print(correctedData) --> {kills = 10, deaths = 0, xp = 0, abc = 20}
    ```
]=]
local function Reconcile<S, T>(src: S, template: T): S & T
    assert(type(src) == "table", "First argument must be a table")
    assert(type(template) == "table", "Second argument must be a table")

    local tbl = table.clone(src)

    for k, v in template do
        local sv = src[k]
        if sv == nil then
            if type(v) == "table" then
                tbl[k] = Copy(v, true)
            else
                tbl[k] = v
            end
        elseif type(sv) == "table" then
            if type(v) == "table" then
                tbl[k] = Reconcile(sv, v)
            else
                tbl[k] = Copy(sv, true)
            end
        end
    end

    return (tbl :: any) :: S & T
end

--[=[
    @within Table
    @function SwapRemove
    @param tbl table -- Array
    @param i number -- Index

    Removes index `i` in the table by swapping the value at `i` with
    the last value in the array, and then trimming off the last
    value from the array.

    This allows removal of the value at `i` in `O(1)` time, but does
    not preserve array ordering. If a value needs to be removed from
    an array, but ordering of the array does not matter, using
    `SwapRemove` is always preferred over `table.remove`.

    In the following example, we remove "B" at index 2. SwapRemove does
    this by moving the last value "E" over top of "B", and then trimming
    off "E" at the end of the array:
    ```lua
    local t = {"A", "B", "C", "D", "E"}
    Table.SwapRemove(t, 2) -- Remove "B"
    print(t) --> {"A", "E", "C", "D"}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function SwapRemove<T>(t: { T }, i: number)
    local n = #t
    t[i] = t[n]
    t[n] = nil
end

--[=[
    @within Table
    @function SwapRemoveFirstValue
    @param tbl table -- Array
    @param v any -- Value to find
    @return number?

    Performs `table.find(tbl, v)` to find the index of the given
    value, and then performs `Table.SwapRemove` on that index.

    ```lua
    local t = {"A", "B", "C", "D", "E"}
    Table.SwapRemoveFirstValue(t, "C")
    print(t) --> {"A", "B", "E", "D"}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function SwapRemoveFirstValue<T>(t: { T }, v: T): number?
    local index: number? = table.find(t, v)
    if index then
        SwapRemove(t, index)
    end
    return index
end

--[=[
    @within Table
    @function Map
    @param tbl table
    @param predicate (value: any, key: any, tbl: table) -> newValue: any
    @return table

    Performs a map operation against the given table, which can be used to
    map new values based on the old values at given keys/indices.

    For example:

    ```lua
    local t = {A = 10, B = 20, C = 30}
    local t2 = Table.Map(t, function(value)
        return value * 2
    end)
    print(t2) --> {A = 20, B = 40, C = 60}
    ```
]=]
local function Map<T, M>(t: { T }, f: (T, number, { T }) -> M): { M }
    assert(type(t) == "table", "First argument must be a table")
    assert(type(f) == "function", "Second argument must be a function")
    local newT = table.create(#t)
    for k, v in t do
        newT[k] = f(v, k, t)
    end
    return newT
end

--[=[
    @within Table
    @function Filter
    @param tbl table
    @param predicate (value: any, key: any, tbl: table) -> keep: boolean
    @return table

    Performs a filter operation against the given table, which can be used to
    filter out unwanted values from the table.

    For example:

    ```lua
    local t = {A = 10, B = 20, C = 30}
    local t2 = Table.Filter(t, function(value, key)
        return value > 15
    end)
    print(t2) --> {B = 40, C = 60}
    ```
]=]
local function Filter<T>(t: { T }, predicate: (T, any, { T }) -> boolean): { T }
    assert(type(t) == "table", "First argument must be a table")
    assert(type(predicate) == "function", "Second argument must be a function")
    local newT = {}
    for k, v in t do
        if predicate(v, k, t) then
            if #t > 0 then
                table.insert(newT, v)
            else
                newT[k] = v
            end
        end
    end
    return newT
end

--[=[
    @within Table
    @function Reduce
    @param tbl table
    @param predicate (accumulator: any, value: any, index: any, tbl: table) -> result: any
    @return table

    Performs a reduce operation against the given table, which can be used to
    reduce the table into a single value. This could be used to sum up a table
    or transform all the values into a compound value of any kind.

    For example:

    ```lua
    local t = {10, 20, 30, 40}
    local result = Table.Reduce(t, function(accum, value)
        return accum + value
    end)
    print(result) --> 100
    ```
]=]
local function Reduce<T, R>(t: { T }, predicate: (R, T, any, { T }) -> R, init: R): R
    assert(type(t) == "table", "First argument must be a table")
    assert(type(predicate) == "function", "Second argument must be a function")
    local result = init :: R
    if #t > 0 then
        local start = 1
        if init == nil then
            result = (t[1] :: any) :: R
            start = 2
        end
        for i = start, #t do
            result = predicate(result, t[i], i, t)
        end
    else
        local start = nil
        if init == nil then
            result = (next(t) :: any) :: R
            start = result
        end
        for k, v in next, t, start :: any? do
            result = predicate(result, v, k, t)
        end
    end
    return result
end

--[=[
    @within Table
    @function Assign
    @param target table
    @param ... table
    @return table

    Copies all values of the given tables into the `target` table.

    ```lua
    local t = {A = 10}
    local t2 = {B = 20}
    local t3 = {C = 30, D = 40}
    local newT = Table.Assign(t, t2, t3)
    print(newT) --> {A = 10, B = 20, C = 30, D = 40}
    ```
]=]
local function Assign<T>(target: { T }, ...: { any }): { T } & { any }
    local tbl = table.clone(target)
    for _, src in { ... } do
        for k, v in src do
            tbl[k] = v
        end
    end
    return tbl
end

--[=[
    @within Table
    @function Extend
    @param target table
    @param extension table
    @return table

    Extends the target array with the extension array.

    ```lua
    local t = {10, 20, 30}
    local t2 = {30, 40, 50}
    local tNew = Table.Extend(t, t2)
    print(tNew) --> {10, 20, 30, 30, 40, 50}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function Extend<T, E>(target: { T }, extension: { E }): { T } & { E }
    local tbl = table.clone(target) :: { any }
    for _, v in extension do
        table.insert(tbl, v)
    end
    return tbl
end

local function ExtendSparse<T, E>(target: { T }, extension: { E }): { T } & { E }
    local tbl = {}

    -- Copy all elements from target
    for _, v in target do
        table.insert(tbl, v)
    end

    -- Copy all elements from extension
    for _, v in extension do
        table.insert(tbl, v)
    end

    return tbl
end

--[=[
    @within Table
    @function Reverse
    @param tbl table
    @return table

    Reverses the array.

    ```lua
    local t = {1, 5, 10}
    local tReverse = Table.Reverse(t)
    print(tReverse) --> {10, 5, 1}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function Reverse<T>(tbl: { T }): { T }
    local n = #tbl
    local tblRev = table.create(n)
    for i = 1, n do
        tblRev[i] = tbl[n - i + 1]
    end
    return tblRev
end

--[=[
    @within Table
    @function Shuffle
    @param tbl table
    @param rngOverride Random?
    @return table

    Shuffles the table.

    ```lua
    local t = {1, 2, 3, 4, 5, 6, 7, 8, 9}
    local shuffled = Table.Shuffle(t)
    print(shuffled) --> e.g. {9, 4, 6, 7, 3, 1, 5, 8, 2}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function Shuffle<T>(tbl: { T }, rngOverride: Random?): { T }
    assert(type(tbl) == "table", "First argument must be a table")
    local shuffled = table.clone(tbl)
    local random = if typeof(rngOverride) == "Random" then rngOverride else rng
    for i = #tbl, 2, -1 do
        local j = random:NextInteger(1, i)
        shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
    end
    return shuffled
end

--[=[
    @within Table
    @function Sample
    @param tbl table
    @param sampleSize number
    @param rngOverride Random?
    @return table

    Returns a random sample of the table.

    ```lua
    local t = {1, 2, 3, 4, 5, 6, 7, 8, 9}
    local sample = Table.Sample(t, 3)
    print(sample) --> e.g. {6, 2, 5}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function Sample<T>(tbl: { T }, size: number, rngOverride: Random?): { T }
    assert(type(tbl) == "table", "First argument must be a table")
    assert(type(size) == "number", "Second argument must be a number")
    local shuffled = table.clone(tbl)
    local sample = table.create(size)
    local random = if typeof(rngOverride) == "Random" then rngOverride else rng
    local len = #tbl
    size = math.clamp(size, 1, len)
    for i = 1, size do
        local j = random:NextInteger(i, len)
        shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
    end
    table.move(shuffled, 1, size, 1, sample)
    return sample
end

local function SampleSparse<T>(tbl: { T }, size: number, rngOverride: Random?): { T }
    local indices = {}
    for i in tbl do
        table.insert(indices, i)
    end

    local len = #indices
    if len == 0 then
        return {}
    end

    local sample = table.create(size)
    local random = if typeof(rngOverride) == "Random" then rngOverride else rng

    -- Clamp sample size to be no larger than the available indices
    size = math.clamp(size, 1, len)

    -- Shuffle indices using Fisher-Yates algorithm
    for i = 1, size do
        local j = random:NextInteger(i, len)
        indices[i], indices[j] = indices[j], indices[i]
    end

    -- Collect sampled elements
    for i = 1, size do
        sample[i] = tbl[indices[i]]
    end

    return sample
end

--[=[
    @within Table
    @function Flat
    @param tbl table
    @param depth number?
    @return table

    Returns a new table where all sub-arrays have been
    bubbled up to the top. The depth at which the scan
    is performed is dictated by the `depth` parameter,
    which is set to `1` by default.

    ```lua
    local t = {{10, 20}, {90, 100}, {30, 15}}
    local flat = Table.Flat(t)
    print(flat) --> {10, 20, 90, 100, 30, 15}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function Flat<T>(tbl: { T }, depth: number?): { T }
    local maxDepth: number = if type(depth) == "number" then depth else 1
    local flatTbl = table.create(#tbl)
    local function Scan(t: { any }, d: number)
        for _, v in t do
            if type(v) == "table" and d < maxDepth then
                Scan(v, d + 1)
            else
                table.insert(flatTbl, v)
            end
        end
    end
    Scan(tbl, 0)
    return flatTbl
end

--[=[
    @within Table
    @function FlatMap
    @param tbl table
    @param predicate (key: any, value: any, tbl: table) -> newValue: any
    @return table

    Calls `Table.Map` on the given table and predicate, and then
    calls `Table.Flat` on the result from the map operation.

    ```lua
    local t = {10, 20, 30}
    local result = Table.FlatMap(t, function(value)
        return {value, value * 2}
    end)
    print(result) --> {10, 20, 20, 40, 30, 60}
    ```

    :::note Arrays only
    This function works on arrays, but not dictionaries.
]=]
local function FlatMap<T, M>(tbl: { T }, callback: (T, number, { T }) -> M): { M }
    return Flat(Map(tbl, callback))
end

--[=[
    @within Table
    @function Keys
    @param tbl table
    @return table

    Returns an array with all the keys in the table.

    ```lua
    local t = {A = 10, B = 20, C = 30}
    local keys = Table.Keys(t)
    print(keys) --> {"A", "B", "C"}
    ```

    :::caution Ordering
    The ordering of the keys is never guaranteed. If order is imperative, call
    `table.sort` on the resulting `keys` array.
    ```lua
    local keys = Table.Keys(t)
    table.sort(keys)
    ```
]=]
local function Keys<K, V>(tbl: { [K]: V }): { K }
    local keys = table.create(#tbl)
    for k in tbl do
        table.insert(keys, k)
    end
    return keys
end

--[=[
    @within Table
    @function Values
    @param tbl table
    @return table

    Returns an array with all the values in the table.

    ```lua
    local t = {A = 10, B = 20, C = 30}
    local values = Table.Values(t)
    print(values) --> {10, 20, 30}
    ```

    :::caution Ordering
    The ordering of the values is never guaranteed. If order is imperative, call
    `table.sort` on the resulting `values` array.
    ```lua
    local values = Table.Values(t)
    table.sort(values)
    ```
]=]
local function Values<K, V>(tbl: { [K]: V }): { V }
    local values = table.create(#tbl)
    for _, v in tbl do
        table.insert(values, v)
    end
    return values
end

--[=[
    @within Table
    @function Find
    @param tbl table
    @param callback (value: any, index: any, tbl: table) -> boolean
    @return (value: any?, key: any?)

    Performs a linear scan across the table and calls `callback` on
    each item in the array. Returns the value and key of the first
    pair in which the callback returns `true`.

    ```lua
    local t = {
        {Name = "Bob", Age = 20};
        {Name = "Jill", Age = 30};
        {Name = "Ann", Age = 25};
    }

    -- Find first person who has a name starting with J:
    local firstPersonWithJ = Table.Find(t, function(person)
        return person.Name:sub(1, 1):lower() == "j"
    end)

    print(firstPersonWithJ) --> {Name = "Jill", Age = 30}
    ```

    :::caution Dictionary Ordering
    While `Find` can also be used with dictionaries, dictionary ordering is never
    guaranteed, and thus the result could be different if there are more
    than one possible matches given the data and callback function.
]=]
local function Find<K, V>(tbl: { [K]: V }, callback: (V, K, { [K]: V }) -> boolean): (V?, K?)
    for k, v in tbl do
        if callback(v, k, tbl) then
            return v, k
        end
    end
    return nil, nil
end

--[=[
    @within Table
    @function Every
    @param tbl table
    @param callback (value: any, index: any, tbl: table) -> boolean
    @return boolean

    Returns `true` if the `callback` also returns `true` for _every_
    item in the table.

    ```lua
    local t = {10, 20, 40, 50, 60}

    local allAboveZero = Table.Every(t, function(value)
        return value > 0
    end)

    print("All above zero:", allAboveZero) --> All above zero: true
    ```
]=]
local function Every<K, V>(tbl: { [K]: V }, callback: (V, K, { [K]: V }) -> boolean): boolean
    for k, v in tbl do
        if not callback(v, k, tbl) then
            return false
        end
    end
    return true
end

--[=[
    @within Table
    @function Some
    @param tbl table
    @param callback (value: any, index: any, tbl: table) -> boolean
    @return boolean

    Returns `true` if the `callback` also returns `true` for _at least
    one_ of the items in the table.

    ```lua
    local t = {10, 20, 40, 50, 60}

    local someBelowTwenty = Table.Some(t, function(value)
        return value < 20
    end)

    print("Some below twenty:", someBelowTwenty) --> Some below twenty: true
    ```
]=]
local function Some<K, V>(tbl: { [K]: V }, callback: (V, K, { [K]: V }) -> boolean): boolean
    for k, v in tbl do
        if callback(v, k, tbl) then
            return true
        end
    end
    return false
end

--[=[
    @within Table
    @function Truncate
    @param tbl table
    @param length number
    @return table

    Returns a new table truncated to the length of `length`. Any length
    equal or greater than the current length will simply return a
    shallow copy of the table.

    ```lua
    local t = {10, 20, 30, 40, 50, 60, 70, 80}
    local tTruncated = Table.Truncate(t, 3)
    print(tTruncated) --> {10, 20, 30}
    ```
]=]
local function Truncate<T>(tbl: { T }, len: number): { T }
    local n = #tbl
    len = math.clamp(len, 1, n)
    return if len == n then table.clone(tbl) else table.move(tbl, 1, len, 1, table.create(len))
end

--[=[
    @within Table
    @function Zip
    @param ... table
    @return (iter: (t: table, k: any) -> (key: any?, values: table?), tbl: table, startIndex: any?)

    Returns an iterator that can scan through multiple tables at the same time side-by-side, matching
    against shared keys/indices.

    ```lua
    local t1 = {10, 20, 30, 40, 50}
    local t2 = {60, 70, 80, 90, 100}

    for key,values in Table.Zip(t1, t2) do
        print(key, values)
    end

    --[[
        Outputs:
        1 {10, 60}
        2 {20, 70}
        3 {30, 80}
        4 {40, 90}
        5 {50, 100}
    --]]
    ```
]=]
local function Zip(...: { [any]: any }): ((t: { any }, k: any) -> (any, any), { any }, any)
    assert(select("#", ...) > 0, "Must supply at least 1 table")
    local function ZipIteratorArray(all: { any }, k: number): (number?, { any }?)
        k += 1
        local values = {}
        for i, t in all do
            local v = t[k]
            if v ~= nil then
                values[i] = v
            else
                return nil, nil
            end
        end
        return k, values
    end
    local function ZipIteratorMap(all: { [any]: any }, k: any): (number?, { any }?)
        local values = {}
        for i, t in all do
            local v = next(t, k)
            if v ~= nil then
                values[i] = v
            else
                return nil, nil
            end
        end
        return k, values
    end
    local all = { ... }
    if #all[1] > 0 then
        return ZipIteratorArray, all, 0
    else
        return ZipIteratorMap, all, nil
    end
end

--[=[
    @within Table
    @function Lock
    @param tbl table
    @return table

    Locks the table using `table.freeze`, as well as any
    nested tables within the given table. This will lock
    the whole deep structure of the table, disallowing any
    further modifications.

    ```lua
    local tbl = {xyz = {abc = 32}}
    tbl.xyz.abc = 28 -- Works fine
    Table.Lock(tbl)
    tbl.xyz.abc = 64 -- Will throw an error (cannot modify readonly table)
    ```
]=]
local function Lock<T>(tbl: T): T
    local function Freeze(t: { [any]: any })
        for k, v in pairs(t) do
            if type(v) == "table" then
                t[k] = Freeze(v)
            end
        end
        return table.freeze(t)
    end
    return Freeze(tbl :: any)
end
--[=[
    @within Table
    @function IsEmpty
    @param tbl table
    @return boolean

    Returns `true` if the given table is empty. This is
    simply performed by checking if `next(tbl)` is `nil`
    and works for both arrays and dictionaries. This is
    useful when needing to check if a table is empty but
    not knowing if it is an array or dictionary.

    ```lua
    Table.IsEmpty({}) -- true
    Table.IsEmpty({"abc"}) -- false
    Table.IsEmpty({abc = 32}) -- false
    ```
]=]
local function IsEmpty(tbl: { any }): boolean
    return next(tbl) == nil
end

--[=[
    @within Table
    @function EncodeJSON
    @param value any
    @return string

    Proxy for [`HttpService:JSONEncode`](https://developer.roblox.com/en-us/api-reference/function/HttpService/JSONEncode).
]=]
local function EncodeJSON(value: any): string
    return HttpService:JSONEncode(value)
end

--[=[
    @within Table
    @function DecodeJSON
    @param value any
    @return string

    Proxy for [`HttpService:JSONDecode`](https://developer.roblox.com/en-us/api-reference/function/HttpService/JSONDecode).
]=]
local function DecodeJSON(str: string): any
    return HttpService:JSONDecode(str)
end

--[=[
    @within Table
    @function Count
    @param tbl table
    @return number

    Counts the number of elements in a table.
]=]
local function Count(tbl: {}): number
    local count = 0
    for _, _ in tbl do
        count += 1
    end
    return count
end

--[=[
    @within Table
    @function Clear
    @param tbl table
    @return nil

    Recursively sets all of the keys in the table to nil, returns nil.
]=]
local function Clear(tbl: {}): nil
    if typeof(tbl) ~= "table" then
        return nil
    end
    for key, value in tbl do
        tbl[key] = Clear(value)
    end
    return nil
end

--[=[
    @within Table
    @function GetWrappedIndex
    @param tbl table
    @param index number
    @param prev boolean
    @return (number, number?)

    Gets the wrapped index in a table, and the previous index if 'prev' is true.
]=]
local function GetWrappedIndex(tbl: {}, index: number, prev: boolean?): (number, number?)
    local length = #tbl
    index = (index % length) + 1
    if prev then
        -- -2 since lua is 1-based indexing
        local prevIndex = ((index - 2) % length) + 1
        return index, prevIndex
    end
    return index
end

--[=[
    @within Table
    @function WrapIndexToTable
    @param tbl table
    @param index number

   Wraps the index to the table.
]=]
local function WrapIndexToTable(tbl: {}, index: number): number?
    local length = #tbl
    if length == 0 then
        return
    end
    return ((index - 1) % length) + 1
end

--[=[
    @within Table
    @function Sort
    @param tbl table
    @param sorter function
    Just uses table.sort, but returns the table for convenience.
]=]
local function Sort(tbl: {}, sorter: (a: any, b: any) -> boolean): {}
    table.sort(tbl, sorter)
    return tbl
end

--[=[
    @within Table
    @function Apply
    @param tbl table
    @param callback function
    Calls a function on every element in the table.
]=]
local function Apply(tbl: {}, callback: (value: any, key: any) -> ())
    for key, value in tbl do
        callback(value, key)
    end
end

local function ApplyBackwards(tbl: { any }, callback: (value: any, key: any) -> ())
    for i = #tbl, 1, -1 do
        local value = tbl[i]
        callback(value, i)
    end
end

local function ApplyOnChildren(parent: Instance, callback: (value: Instance, index: number) -> (), deep: boolean?)
    local t = deep and parent:GetDescendants() or parent:GetChildren()
    Apply(t, callback)
    table.clear(t)
end

local function DeepCompare(t1: {}, t2: {}): boolean
    if type(t1) ~= "table" or type(t2) ~= "table" then
        return t1 == t2
    end

    for key, value in t1 do
        if type(value) == "table" then
            if not DeepCompare(value, t2[key]) then
                return false
            end
        elseif value ~= t2[key] then
            return false
        end
    end

    for key in t2 do
        if t1[key] == nil then
            return false
        end
    end
    return true
end

local function DeepDiff(t1: {}, t2: {}): {}
    local changes = {}

    local function compareRecursive(t1, t2, changes)
        for key, value in t2 do
            if typeof(value) == "table" then
                if typeof(t1[key]) ~= "table" then
                    changes[key] = value
                else
                    changes[key] = compareRecursive(t1[key], value, {})
                    if next(changes[key]) == nil then
                        changes[key] = nil
                    end
                end
            elseif t1[key] ~= value then
                changes[key] = value
            end
        end

        for key, _ in t1 do
            local numericKey = typeof(key) == "number" and tonumber(key) or key
            if t2[numericKey] == nil then
                changes[numericKey] = "nil"
            end
        end
        return changes
    end

    compareRecursive(t1, t2, changes)

    return changes
end

--[=[
    @within Table
    @function CopySerializable
    @param tbl table
    @return table

    Creates a shallow copy of the given table, skipping any values that
    cannot be serialized (functions, metamethods). Useful for copying
    tables with metatables before passing to remote events or replication.
]=]
local function CopySerializable(tbl: {}): {}
    local copy = {}
    for k, v in tbl do
        if type(v) == "function" then
            continue
        end
        if type(k) == "string" and k:sub(1, 2) == "__" then
            continue
        end
        copy[k] = v
    end
    return copy
end

Table.CopySerializable = CopySerializable
Table.CopyArray = CopyArray
Table.ExtendSparse = ExtendSparse
Table.SampleSparse = SampleSparse
Table.DeepDiff = DeepDiff
Table.DeepCompare = DeepCompare
Table.ApplyOnChildren = ApplyOnChildren
Table.ApplyBackwards = ApplyBackwards
Table.Apply = Apply
Table.Sort = Sort
Table.WrapIndexToTable = WrapIndexToTable
Table.GetWrappedIndex = GetWrappedIndex
Table.Clear = Clear
Table.Count = Count
Table.Copy = Copy
Table.Sync = Sync
Table.Reconcile = Reconcile
Table.SwapRemove = SwapRemove
Table.SwapRemoveFirstValue = SwapRemoveFirstValue
Table.Map = Map
Table.Filter = Filter
Table.Reduce = Reduce
Table.Assign = Assign
Table.Extend = Extend
Table.Reverse = Reverse
Table.Shuffle = Shuffle
Table.Sample = Sample
Table.Flat = Flat
Table.FlatMap = FlatMap
Table.Keys = Keys
Table.Values = Values
Table.Find = Find
Table.Every = Every
Table.Some = Some
Table.Truncate = Truncate
Table.Zip = Zip
Table.Lock = Lock
Table.IsEmpty = IsEmpty
Table.EncodeJSON = EncodeJSON
Table.DecodeJSON = DecodeJSON

return Table
