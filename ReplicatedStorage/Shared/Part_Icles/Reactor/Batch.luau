--[[
    Batch  -  what one Force sets off breaks in one frame.

    The engine hands back about two cuts a frame however many are asked of it, so things that
    are cut as a Force reaches them would break two a frame, one after another. A pass is one
    telling: one Force told to the Reactors (Reactor/init), or the copies that Forces reach in
    one frame (Reactor/HandOver). Every cut asked for inside a pass takes a ticket, and what
    the cut owes when it is in (an entry and the Force's strike, a wound that shows) is held
    until the pass's last cut is in. Then all of it is answered in one go. What needs no cut
    waits with the rest (hold). A pass that cuts nothing answers as it ends, inside the call
    that told the Force.
    No batch holds an answer longer than LONGEST: then what is in is answered, and every cut
    still out as it comes.

    Batch.pass(work, ...)        runs work(...) as a pass; a pass begun inside it is part of it
    Batch.take() -> ticket       inside a pass: one cut the pass waits for. nil outside one
    Batch.give(ticket, answer)   the cut is in. With no ticket the answer runs at once
    Batch.hold(answer)           inside a pass: an answer that needs no cut. Outside one it
                                 runs at once
    An answer is called with `late`: true when it waited for a cut, false when it runs as its
    pass ends. Each runs in a thread of its own: one that fails takes none of the others along.

    Logic only: no instance is read. Tested offline (server/reactor-test/run-batch.sh).
]]

local Batch = {}

-- Seconds a batch holds its answers at most, so a cut the engine never hands back holds
-- nothing up for good.
Batch.LONGEST = 3

-- How many passes are running, one inside another, and the batch they share. The batch is
-- made when the first ticket or answer asks for it: a pass that sets nothing off makes
-- none.
local depth = 0
local current = nil

-- Answers everything the batch holds. From here on it holds nothing: what comes in later
-- runs as it comes.
local function release(batch, late)
    if batch.answered then
        return
    end
    batch.answered = true
    local held = batch.held
    batch.held = {}
    for _, answer in ipairs(held) do
        task.spawn(answer, late)
    end
end

local function inPass()
    if depth == 0 then
        return nil
    end
    if not current then
        current = { waits = 0, held = {}, closed = false, answered = false }
    end
    return current
end

function Batch.pass(work, ...)
    depth += 1
    local ok, problem = xpcall(work, debug.traceback, ...)
    depth -= 1
    if depth == 0 then
        local batch = current
        current = nil
        if batch then
            batch.closed = true
            if batch.waits == 0 then
                release(batch, false)
            else
                task.delay(Batch.LONGEST, release, batch, true)
            end
        end
    end
    if not ok then
        error(problem, 0)
    end
end

function Batch.take()
    local batch = inPass()
    if batch then
        batch.waits += 1
    end
    return batch
end

function Batch.give(ticket, answer)
    if not ticket then
        answer(false)
        return
    end
    if ticket.answered then
        answer(true)
        return
    end
    ticket.waits -= 1
    table.insert(ticket.held, answer)
    if ticket.waits == 0 and ticket.closed then
        release(ticket, true)
    end
end

function Batch.hold(answer)
    local batch = inPass()
    if not batch then
        answer(false)
        return
    end
    table.insert(batch.held, answer)
end

return Batch
