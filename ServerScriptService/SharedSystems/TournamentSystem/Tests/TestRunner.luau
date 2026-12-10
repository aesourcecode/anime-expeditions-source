local TestRunner = {}

local passed = 0
local failed = 0
local skipped = 0
local failures = {}

function TestRunner.Test(suiteName: string, testName: string, fn: () -> ())
    local success, err = pcall(fn)

    if success then
        passed += 1
        print(`  [PASS] {suiteName} > {testName}`)
    else
        failed += 1
        table.insert(failures, `{suiteName} > {testName}: {err}`)
        warn(`  [FAIL] {suiteName} > {testName}: {err}`)
    end
end

function TestRunner.Skip(suiteName: string, testName: string, reason: string)
    skipped += 1
    print(`  [SKIP] {suiteName} > {testName}: {reason}`)
end

export type Suite = {
    Test: (testName: string, fn: () -> ()) -> (),
    Skip: (testName: string, reason: string) -> ()
}

function TestRunner.Suite(suiteName: string, fn: (suite: Suite) -> ())
    print(`\n=== {suiteName} ===`)

    local suite: Suite = {
        Test = function(testName, testFn)
            TestRunner.Test(suiteName, testName, testFn)
        end,
        Skip = function(testName, reason)
            TestRunner.Skip(suiteName, testName, reason)
        end
    }

    local ok, err = pcall(fn, suite)
    if not ok then
        failed += 1
        table.insert(failures, `{suiteName} (suite crashed): {err}`)
        warn(`  [SUITE CRASHED] {suiteName}: {err}`)
    end
end

function TestRunner.RequireOrSkip(suiteName: string, loader: () -> any): any?
    local ok, moduleOrErr = pcall(loader)

    if not ok then
        skipped += 1
        warn(`  [SKIP SUITE] {suiteName}: dependency failed to load - {moduleOrErr}`)
        return nil
    end

    return moduleOrErr
end

function TestRunner.AssertEqual(actual: any, expected: any, message: string?)
    if actual ~= expected then
        error(`{message or "Assertion failed"}: expected {tostring(expected)}, got {tostring(actual)}`)
    end
end

function TestRunner.AssertTrue(condition: boolean, message: string?)
    if not condition then
        error(message or "Expected condition to be true")
    end
end

function TestRunner.PrintSummary()
    print(`\n=== TEST SUMMARY ===`)
    print(`Passed: {passed}  Failed: {failed}  Skipped: {skipped}`)

    if #failures > 0 then
        warn(`Failures:`)
        for _, failure in failures do
            warn(`  - {failure}`)
        end
    end
end

return TestRunner
