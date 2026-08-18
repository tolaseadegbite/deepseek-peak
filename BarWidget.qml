import QtQuick 2.15
import QtQuick.Layouts 1.15
import Quickshell
import qs.Commons
import qs.Ui
import "PeakChecker.js" as Logic

BarWidget {
    id: root

    property bool popupOpen: false
    property bool pressable: true
    property var registeredBar: null

    function close() { popupOpen = false }

    function triggerPress(button) {
        if (button === Qt.LeftButton) root.popupOpen = !root.popupOpen
    }

    function syncClickRegistration() {
        if (registeredBar && registeredBar.unregisterClickTarget) registeredBar.unregisterClickTarget(root)
        registeredBar = root.bar
        if (registeredBar && registeredBar.registerClickTarget) registeredBar.registerClickTarget(root)
    }

    onBarChanged: syncClickRegistration()
    Component.onCompleted: syncClickRegistration()
    Component.onDestruction: if (registeredBar && registeredBar.unregisterClickTarget) registeredBar.unregisterClickTarget(root)

    // Theme helpers
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property color peakColor: bar ? bar.urgent : Color.urgent
    readonly property color stateAccent: root.stateData.isPeak ? root.peakColor : Color.accent
    readonly property color dim: Qt.darker(root.fg, 1.45)
    readonly property color soft: Qt.darker(root.fg, 1.3)
    readonly property string family: bar ? bar.fontFamily : Style.font.family

    // Price helpers
    function fmt(v) {
        var s = (v < 0.1) ? v.toFixed(3) : v.toFixed(2)
        return "$" + s
    }
    function rateText(model) {
        var state = root.stateData.isPeak ? "peak" : "offPeak"
        return root.fmt(model.cacheMiss[state]) + " / " + root.fmt(model.output[state])
    }
    function nextRateText(model) {
        var state = root.stateData.isPeak ? "offPeak" : "peak"
        return root.fmt(model.cacheMiss[state]) + " / " + root.fmt(model.output[state])
    }
    function modelTooltip(model) {
        return model.name + "  ·  per 1M tokens\n"
            + "Input (cache hit):   " + root.fmt(model.cacheHit.offPeak) + " off-peak / " + root.fmt(model.cacheHit.peak) + " peak\n"
            + "Input (cache miss):  " + root.fmt(model.cacheMiss.offPeak) + " off-peak / " + root.fmt(model.cacheMiss.peak) + " peak\n"
            + "Output:              " + root.fmt(model.output.offPeak) + " off-peak / " + root.fmt(model.output.peak) + " peak"
    }
    function countdownTooltip() {
        return (root.stateData.isPeak ? "PEAK PRICING ACTIVE" : "OFF-PEAK PRICING") + "\n"
            + "Next transition at " + root.stateData.nextTime + " " + root.stateData.tzString + "\n"
            + "Peak hours (local): " + root.stateData.peakWindowLabel
    }
    function footnoteTooltip() {
        return "Prices per 1M tokens · input (cache miss) / output\n"
            + "Cache hit = repeating previously-seen input\n"
            + "Cache miss = fresh input\n"
            + "Peak hours: " + root.stateData.peakWindowLabel
    }
    function timelineTooltip() {
        return "Peak pricing windows (local time): " + root.stateData.peakWindowLabel + "\n"
            + "The pin marks the current time."
    }

    implicitWidth: root.vertical ? root.barSize : layout.implicitWidth + Style.space(12)
    implicitHeight: root.vertical ? layout.implicitHeight + Style.space(12) : root.barSize

    // Reactive State
    property var stateData: Logic.getDetails()

    Timer {
        interval: 1000 // Tick every second for countdown update
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.stateData = Logic.getDetails()
    }

    // --- BAR WIDGET BUTTON ---
    RowLayout {
        id: layout
        anchors.centerIn: parent
        spacing: Style.spacing.md

        Rectangle {
            width: 8
            height: 8
            radius: height / 2
            color: root.stateAccent

            SequentialAnimation on opacity {
                running: root.stateData.isPeak
                loops: Animation.Infinite
                PropertyAnimation { to: 0.3; duration: 800 }
                PropertyAnimation { to: 1.0; duration: 800 }
            }
        }

        Text {
            visible: !root.vertical
            text: "DS PEAK"
            color: root.fg
            font.family: root.family
            font.pixelSize: Style.font.body
            font.bold: root.stateData.isPeak
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.pressable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onEntered: if (bar) bar.showTooltip(root, (root.stateData.isPeak ? "PEAK · " : "OFF-PEAK · ") + root.stateData.subtext)
        onExited: if (bar) bar.hideTooltip(root)
        onClicked: if (root.pressable) root.triggerPress(mouse.button)
    }

    // --- DROP-DOWN POPUP CARD ---
    PopupCard {
        id: dropCard
        anchorItem: root
        bar: root.bar
        owner: root
        open: root.popupOpen
        contentWidth: dropCard.fittedContentWidth(Style.space(430))
        contentHeight: dropCard.fittedContentHeight(content.implicitHeight, Style.space(520))

        ColumnLayout {
            id: content
            anchors.fill: parent
            spacing: Style.space(12)

            // Header Countdown
            Item {
                Layout.fillWidth: true
                implicitHeight: headerCol.implicitHeight

                ColumnLayout {
                    id: headerCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: Style.spacing.md

                    Row {
                        spacing: Style.spacing.sm
                        Text {
                            text: "●"
                            color: root.stateAccent
                            font.family: root.family
                            font.pixelSize: Style.font.caption
                        }
                        Text {
                            text: root.stateData.isPeak ? "PEAK PRICING ACTIVE" : "OFF-PEAK PRICING"
                            color: root.fg
                            font.family: root.family
                            font.pixelSize: Style.font.bodySmall
                            font.bold: true
                        }
                    }

                    Text {
                        text: root.stateData.countdown
                        color: root.stateAccent
                        font.pixelSize: Style.font.displayLarge
                        font.bold: true
                        font.family: root.family
                    }

                    Text {
                        text: root.stateData.subtext
                        color: root.soft
                        font.family: root.family
                        font.pixelSize: Style.font.bodySmall
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.ArrowCursor
                    PanelToolTip {
                        visible: parent.containsMouse
                        text: root.countdownTooltip()
                        fontFamily: root.family
                    }
                }
            }

            // Pricing Matrix
            ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.spacing.md

                // Column Headers
                Item {
                    Layout.fillWidth: true
                    implicitHeight: headerRow.implicitHeight

                    RowLayout {
                        id: headerRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        Text { text: "MODEL"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.dim; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Text { text: "NOW (" + (root.stateData.isPeak ? "PEAK" : "OFF-PEAK") + ")"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.dim; font.bold: true }
                        Item { implicitWidth: Style.space(12) }
                        Text { text: "NEXT STATE"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.dim; font.bold: true }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.ArrowCursor
                        PanelToolTip {
                            visible: parent.containsMouse
                            text: "NOW = current rate (off-peak is half of peak)\nNEXT STATE = rate after the next transition"
                            fontFamily: root.family
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    height: 1
                    color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.12)
                }

                // DeepSeek V4 Flash Row
                Item {
                    Layout.fillWidth: true
                    implicitHeight: flashRow.implicitHeight

                    RowLayout {
                        id: flashRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        Text { text: root.stateData.pricing.flash.name; font.family: root.family; font.pixelSize: Style.font.body; color: root.fg; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.rateText(root.stateData.pricing.flash)
                            font.family: root.family; font.pixelSize: Style.font.body; color: root.stateAccent; font.bold: true
                        }
                        Item { implicitWidth: Style.space(12) }
                        Text {
                            text: root.nextRateText(root.stateData.pricing.flash)
                            font.family: root.family; font.pixelSize: Style.font.body; color: root.dim
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.ArrowCursor
                        PanelToolTip {
                            visible: parent.containsMouse
                            text: root.modelTooltip(root.stateData.pricing.flash)
                            fontFamily: root.family
                        }
                    }
                }

                // DeepSeek V4 Pro Row
                Item {
                    Layout.fillWidth: true
                    implicitHeight: proRow.implicitHeight

                    RowLayout {
                        id: proRow
                        anchors.left: parent.left
                        anchors.right: parent.right
                        Text { text: root.stateData.pricing.pro.name; font.family: root.family; font.pixelSize: Style.font.body; color: root.fg; font.bold: true }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: root.rateText(root.stateData.pricing.pro)
                            font.family: root.family; font.pixelSize: Style.font.body; color: root.stateAccent; font.bold: true
                        }
                        Item { implicitWidth: Style.space(12) }
                        Text {
                            text: root.nextRateText(root.stateData.pricing.pro)
                            font.family: root.family; font.pixelSize: Style.font.body; color: root.dim
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.ArrowCursor
                        PanelToolTip {
                            visible: parent.containsMouse
                            text: root.modelTooltip(root.stateData.pricing.pro)
                            fontFamily: root.family
                        }
                    }
                }

                // Footnote
                Item {
                    Layout.fillWidth: true
                    implicitHeight: footText.implicitHeight

                    Text {
                        id: footText
                        anchors.left: parent.left
                        anchors.right: parent.right
                        text: "Per 1M tokens · input (cache miss) / output"
                        font.family: root.family
                        font.pixelSize: Style.font.bodySmall
                        color: root.soft
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.ArrowCursor
                        PanelToolTip {
                            visible: parent.containsMouse
                            text: root.footnoteTooltip()
                            fontFamily: root.family
                        }
                    }
                }
            }

            // 24-Hour Timeline Bar
            Item {
                Layout.fillWidth: true
                implicitHeight: timelineCol.implicitHeight

                ColumnLayout {
                    id: timelineCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    spacing: Style.spacing.sm

                    Rectangle {
                        id: timelineTrack
                        Layout.fillWidth: true
                        height: 10
                        radius: Math.min(height / 2, Style.cornerRadius)
                        color: Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.22)

                        // Peak Window Segments (local time)
                        Repeater {
                            model: root.stateData.peakWindows
                            Rectangle {
                                required property var modelData
                                x: timelineTrack.width * modelData.start
                                width: Math.max(2, timelineTrack.width * (modelData.end - modelData.start))
                                height: timelineTrack.height
                                radius: Math.min(height / 2, Style.cornerRadius)
                                color: Util.alpha(root.peakColor, root.stateData.isPeak ? 0.45 : 0.26)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }

                        // Current Time Pin Indicator
                        Rectangle {
                            width: 2
                            height: 16
                            color: root.fg
                            anchors.verticalCenter: parent.verticalCenter
                            x: Math.max(0, Math.min(timelineTrack.width - 2, (timelineTrack.width * root.stateData.localDayProgress)))

                            Rectangle {
                                width: 6
                                height: 6
                                radius: height / 2
                                color: root.fg
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.bottom
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "00"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.soft }
                        Item { Layout.fillWidth: true }
                        Text { text: "06"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.soft }
                        Item { Layout.fillWidth: true }
                        Text { text: "12"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.soft }
                        Item { Layout.fillWidth: true }
                        Text { text: "18"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.soft }
                        Item { Layout.fillWidth: true }
                        Text { text: "24"; font.family: root.family; font.pixelSize: Style.font.caption; color: root.soft }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.ArrowCursor
                    PanelToolTip {
                        visible: parent.containsMouse
                        text: root.timelineTooltip()
                        fontFamily: root.family
                    }
                }
            }
        }
    }
}