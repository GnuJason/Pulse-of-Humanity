import QtTest
import "../package/contents/code/population-math.mjs" as Population
import "web-reference.mjs" as Web

TestCase {
    name: "Population"

    function verifyReading(row) {
        const actual = Population.calculate(row.timestampMs)
        const formatted = Population.format(actual)

        for (const key of Object.keys(row.raw)) {
            const expected = row.raw[key]
            const tolerance = Number.EPSILON * Math.max(1, Math.abs(expected))
            verify(Math.abs(actual[key] - expected) <= tolerance,
                   `${row.tag}: ${key}: expected ${expected}, got ${actual[key]}`)
            verify(formatted[key] === row.formatted[key],
                   `${row.tag}: ${key}: expected '${row.formatted[key]}', got '${formatted[key]}'`)
        }
    }

    function test_parity_data() {
        return Web.rows
    }

    function test_parity(row) {
        verifyReading(row)
    }

    function test_clockChanges() {
        for (const row of Web.clockChanges)
            verifyReading(row)
    }

    function test_invalidTimestamp() {
        let caught
        try {
            Population.calculate(NaN)
        } catch (error) {
            caught = error
        }
        verify(caught instanceof RangeError)
    }
}
