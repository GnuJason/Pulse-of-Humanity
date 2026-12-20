import QtQuick
import QtTest

Item {
    id: viewport
    width: 1398
    height: 840

    Loader {
        id: plugin
        anchors.fill: parent
        source: "../package/contents/ui/main.qml"
    }

    TestCase {
        name: "Wallpaper"
        when: windowShown

        SignalSpy {
            id: worldChanges
            signalName: "textChanged"
        }

        function readings() {
            return [
                findChild(plugin.item, "worldPopulation").text,
                findChild(plugin.item, "birthsToday").value,
                findChild(plugin.item, "deathsToday").value,
                findChild(plugin.item, "netToday").value,
            ]
        }

        function initTestCase() {
            tryCompare(plugin, "status", Loader.Ready)
            tryCompare(findChild(plugin.item, "worldMap"), "status", Image.Ready)
            tryVerify(() => readings()[0] !== "\u2014")
            worldChanges.target = findChild(plugin.item, "worldPopulation")
            verify(worldChanges.valid)
        }

        function cleanup() {
            plugin.item.visible = true
        }

        function test_utcRolloverAndBackwardsClock() {
            failOnWarning(/.*/)
            plugin.item.visible = false
            const midnight = Date.parse("2026-07-01T00:00:00Z")
            const previous = ["8,165,088,248", "369,791", "177,983", "+191,807"]

            plugin.item.refreshPopulation(midnight - 1)
            compare(readings(), previous)
            worldChanges.clear()

            plugin.item.refreshPopulation(midnight)
            compare(readings(), [previous[0], "0", "0", "+0"])
            plugin.item.refreshPopulation(midnight - 1)
            compare(readings(), previous)
            compare(worldChanges.count, 0)
        }

        function test_invalidClockAndRecovery() {
            failOnWarning(/.*/)
            plugin.item.visible = false
            ignoreWarning("Pulse of Humanity: Population requires a finite epoch timestamp in milliseconds")
            plugin.item.refreshPopulation(NaN)
            plugin.item.refreshPopulation(NaN)
            compare(readings(), ["\u2014", "\u2014", "\u2014", "\u2014"])

            plugin.item.refreshPopulation(Date.parse("2026-01-01T00:00:00Z"))
            compare(readings(), ["8,130,371,000", "0", "0", "+0"])
        }

        function test_visibleTimerLeavesMapAlone() {
            failOnWarning(/.*/)
            const map = findChild(plugin.item, "worldMap")
            tryCompare(map, "status", Image.Ready)
            const source = map.source
            const sourceSize = map.sourceSize

            plugin.item.visible = false
            plugin.item.refreshPopulation(Date.parse("2026-01-01T00:00:00Z"))
            wait(450)
            compare(readings()[0], "8,130,371,000")

            plugin.item.visible = true
            tryVerify(() => readings()[0] !== "8,130,371,000")
            const lastPopulation = readings()[0]
            tryVerify(() => readings()[0] !== lastPopulation)
            compare(map.source, source)
            compare(map.sourceSize, sourceSize)
            compare(map.status, Image.Ready)
        }

        function test_layout_data() {
            return [
                { tag: "reference", w: 1398, h: 840 },
                { tag: "standard", w: 1920, h: 1080 },
                { tag: "1440p", w: 2560, h: 1440 },
                { tag: "4k", w: 3840, h: 2160 },
                { tag: "ultrawide", w: 3440, h: 1440 },
                { tag: "small", w: 800, h: 600 },
                { tag: "portrait", w: 720, h: 1280 },
                { tag: "narrow portrait", w: 400, h: 900 },
            ]
        }

        function test_layout(row) {
            failOnWarning(/.*/)
            viewport.width = row.w
            viewport.height = row.h
            plugin.item.refreshPopulation(Date.parse("2026-06-30T23:59:59.999Z"))

            const map = findChild(plugin.item, "worldMap")
            tryVerify(() => map.status === Image.Ready && map.width === row.w && map.height === row.h)
            verify(waitForRendering(plugin.item))
            verify(Math.abs(map.paintedWidth / map.paintedHeight - 1398 / 840) < 0.004)
            verify(map.paintedWidth <= row.w + 1 && map.paintedHeight <= row.h + 1)

            const ticker = findChild(plugin.item, "ticker")
            verify(Math.abs(ticker.x + ticker.width / 2 - row.w / 2) < 1)
            verify(ticker.y >= 0 && ticker.y < row.h / 4 && ticker.y + ticker.height <= row.h)

            const labels = ["worldTitle", "worldPopulation", "birthsToday", "deathsToday", "netToday"]
            const bounds = labels.map(name => {
                const item = findChild(plugin.item, name)
                if (item.contentWidth !== undefined)
                    verify(item.contentWidth <= item.width + 1, `${name} text fits`)
                const point = item.mapToItem(viewport, 0, 0)
                verify(point.x >= 0 && point.x + item.width <= row.w, `${name} is horizontally visible`)
                return Qt.rect(point.x, point.y, item.width, item.height)
            })
            for (let i = 0; i < bounds.length; ++i) {
                for (let j = i + 1; j < bounds.length; ++j) {
                    const a = bounds[i]
                    const b = bounds[j]
                    verify(a.x + a.width <= b.x || b.x + b.width <= a.x
                           || a.y + a.height <= b.y || b.y + b.height <= a.y,
                           `${labels[i]} and ${labels[j]} do not overlap`)
                }
            }
        }
    }
}
