pragma ComponentBehavior: Bound

import QtQuick
import org.kde.plasma.plasmoid
import "../code/population-math.mjs" as Population

WallpaperItem {
    id: wallpaper

    readonly property color navy: "#02040a"
    readonly property real designScale: Math.min(width / 1398, height / 840)
    readonly property int titleSize: Math.max(12, Math.round(22 * designScale))
    readonly property int worldSize: Math.max(34, Math.round(112 * designScale))
    readonly property int metricSize: Math.max(14, Math.round(27 * designScale))
    readonly property string unavailable: "\u2014"

    property string worldText: unavailable
    property string birthsText: unavailable
    property string deathsText: unavailable
    property string netText: unavailable
    property bool invalidClock: false

    function refreshPopulation(timestampMs: real): void {
        let reading
        try {
            reading = Population.calculate(timestampMs)
        } catch (error) {
            if (!(error instanceof RangeError))
                throw error
            if (!wallpaper.invalidClock)
                console.warn("Pulse of Humanity: " + error.message)
            wallpaper.invalidClock = true
            return
        }

        const next = Population.format(reading)
        if (wallpaper.worldText !== next.population)
            wallpaper.worldText = next.population
        if (wallpaper.birthsText !== next.birthsToday)
            wallpaper.birthsText = next.birthsToday
        if (wallpaper.deathsText !== next.deathsToday)
            wallpaper.deathsText = next.deathsToday
        if (wallpaper.netText !== next.netToday)
            wallpaper.netText = next.netToday
        wallpaper.invalidClock = false
    }

    Timer {
        interval: 200
        repeat: true
        running: wallpaper.visible
        triggeredOnStart: true
        onTriggered: wallpaper.refreshPopulation(Date.now())
    }

    Rectangle {
        anchors.fill: parent
        color: wallpaper.navy
    }

    Image {
        objectName: "worldMap"
        anchors.fill: parent
        source: "../images/world-map.svg"
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(width, height)
        asynchronous: true
    }

    Rectangle {
        width: wallpaper.width
        height: Math.min(wallpaper.height, ticker.y + ticker.height + 48 * wallpaper.designScale)
        gradient: Gradient {
            GradientStop { position: 0; color: "#1002040a" }
            GradientStop { position: 0.42; color: "#6602040a" }
            GradientStop { position: 0.73; color: "#7002040a" }
            GradientStop { position: 1; color: "#0002040a" }
        }
    }

    Column {
        id: ticker
        objectName: "ticker"
        anchors.top: parent.top
        // In portrait, use some of the space above the aspect-fitted map.
        anchors.topMargin: Math.round(Math.max(16, 59 * wallpaper.designScale,
                                               Math.min(wallpaper.height * 0.20,
                                                        (wallpaper.height - wallpaper.width) * 0.35)))
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width * 0.92
        spacing: Math.max(6, Math.round(14 * wallpaper.designScale))

        Text {
            objectName: "worldTitle"
            width: ticker.width
            text: qsTr("World population, now")
            textFormat: Text.PlainText
            color: "#a6adb3"
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
            font.pixelSize: wallpaper.titleSize
            font.capitalization: Font.AllUppercase
            font.letterSpacing: wallpaper.titleSize * 0.30
        }

        Text {
            objectName: "worldPopulation"
            width: ticker.width
            text: wallpaper.invalidClock ? wallpaper.unavailable : wallpaper.worldText
            color: "#f2f0ea"
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 20
            font.pixelSize: wallpaper.worldSize
            font.weight: Font.ExtraLight
            font.letterSpacing: wallpaper.worldSize * -0.018
            font.features: { "tnum": 1 }
        }

        Grid {
            id: daily
            anchors.horizontalCenter: parent.horizontalCenter
            columns: births.implicitWidth + deaths.implicitWidth + net.implicitWidth
                     + 2 * daily.columnSpacing <= ticker.width ? 3 : 1
            horizontalItemAlignment: Grid.AlignHCenter
            columnSpacing: Math.round(36 * wallpaper.designScale)
            rowSpacing: Math.max(4, Math.round(6 * wallpaper.designScale))

            DailyMetric {
                id: births
                objectName: "birthsToday"
                value: wallpaper.invalidClock ? wallpaper.unavailable : wallpaper.birthsText
                caption: qsTr("births today")
                accent: "#a8d4a3"
            }
            DailyMetric {
                id: deaths
                objectName: "deathsToday"
                value: wallpaper.invalidClock ? wallpaper.unavailable : wallpaper.deathsText
                caption: qsTr("deaths today")
                accent: "#e0b680"
            }
            DailyMetric {
                id: net
                objectName: "netToday"
                value: wallpaper.invalidClock ? wallpaper.unavailable : wallpaper.netText
                caption: qsTr("net change")
                accent: "#9ec6c7"
            }
        }
    }

    component DailyMetric: Row {
        id: metric
        required property string value
        required property string caption
        required property color accent
        spacing: Math.max(5, Math.round(8 * wallpaper.designScale))

        Text {
            text: metric.value
            color: metric.accent
            style: Text.Outline
            styleColor: "#b002040a"
            font.pixelSize: wallpaper.metricSize
            font.weight: Font.DemiBold
            font.features: { "tnum": 1 }
        }
        Text {
            text: metric.caption
            textFormat: Text.PlainText
            color: "#c2c3be"
            style: Text.Outline
            styleColor: "#b002040a"
            font.pixelSize: wallpaper.metricSize
        }
    }
}
