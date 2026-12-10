--[[

LessonCleanup

Releases lesson-owned state before calling hold, guide and dialogue boundaries. Typed
adapters retain the original rich receivers without widening writable state fields.

--]]

const t = require("@packages/t")

export type HideGuideConsumer<Player> = {
    Token: string?,
    read Player: Player
}

export type ReleaseConsumer<Hold> = {
    ActionLine: boolean,
    Hold: Hold?
}

export type ReleaseOutput<Hold> = {
    read ClearDialogue: () -> ...unknown,
    read DestroyHold: (Hold) -> ...unknown,
    read HideGuide: () -> ...unknown
}

const LessonCleanup = {}

function LessonCleanup.hideGuide<Player>(self: HideGuideConsumer<Player>, output: (Player, string) -> ())
    assert(t.table(self))
    assert(self.Token == nil or t.string(self.Token))
    assert(t.callback(output))

    const token = self.Token
    self.Token = nil
    if token then
        output(self.Player, token)
    end
end

function LessonCleanup.release<Hold>(self: ReleaseConsumer<Hold>, output: ReleaseOutput<Hold>)
    assert(t.table(self))
    assert(t.boolean(self.ActionLine))
    assert(t.table(output))
    assert(t.callback(output.ClearDialogue))
    assert(t.callback(output.DestroyHold))
    assert(t.callback(output.HideGuide))

    const hold = self.Hold
    self.Hold = nil
    if hold then
        output.DestroyHold(hold)
    end
    output.HideGuide()
    if self.ActionLine then
        self.ActionLine = false
        output.ClearDialogue()
    end
end

return LessonCleanup
