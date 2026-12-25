import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"
import "../dialogs"

// App bar (first row of the header): template · data source · printer + "In tem" · app settings.
// Narrow windows drop the captions of the secondary buttons (icons + tooltips stay) so nothing is pushed off-screen.
Toolbar {
    id: bar
    implicitHeight: Theme.appBarH
    readonly property bool roomy: width >= 1320

    signal saveAs()
    signal openLibrary()
    signal openExcel()
    signal openGoogle()
    signal openJson()
    signal openSources()
    signal importTemplate()
    signal newTemplate()
    signal openGallery()
    signal addField()
    // printing (moved up from the old bottom bar)
    signal printRequested()
    signal printSelected()
    signal printAll()
    signal batchScanRequested()
    signal proofRequested()
    signal driverRequested()
    signal printerInfoRequested()
    signal testRequested(string kind)
    signal compensationRequested()
    signal profilesRequested()

    // Open a library template, asking first when the current layout has unsaved changes.
    function switchTo(n) {
        if (n === Doc.templateName) return
        if (Doc.dirty) confirmSwitch.openFor(n); else Doc.openTemplate(n)
    }

    // ---------------------------------------------------------------- brand + template
    Image {
        source: Qt.resolvedUrl("../../resources/app.svg")
        sourceSize: Qt.size(28, 28); Layout.preferredWidth: 28; Layout.preferredHeight: 28
        smooth: true; mipmap: true
    }
    Text {
        visible: bar.roomy
        text: App.appName
        font.family: Theme.fontFamily; font.pixelSize: Theme.fsLg; font.weight: Font.Bold; color: Theme.text
        Layout.rightMargin: Theme.s1
    }
    Separator { vertical: true; Layout.leftMargin: Theme.s1; Layout.rightMargin: Theme.s1 }

    ComboField {
        id: tpl
        // the two lists give way first when the bar is full, so nothing is pushed off the right edge
        Layout.fillWidth: true; Layout.preferredWidth: bar.roomy ? 250 : 180; Layout.maximumWidth: bar.roomy ? 250 : 180
        Layout.minimumWidth: 110
        model: Lib.names
        currentIndex: Math.max(0, Lib.names.indexOf(Doc.templateName))
        displayText: Doc.templateName.length ? Doc.templateName.replace(/\.json$/i, "") : qsTr("Chưa có mẫu")
        onActivated: (i) => { var n = Lib.names[i]; if (n === Doc.templateName) return
            if (Doc.dirty) confirmSwitch.openFor(n); else Doc.openTemplate(n) }
        C.ToolTip.visible: hovered && !popup.visible; C.ToolTip.text: qsTr("Mẫu đang mở"); C.ToolTip.delay: 700
    }
    // unsaved-changes chip (amber): visible and readable, not just a dot; shrinks to the dot when the bar is narrow
    Rectangle {
        visible: Doc.dirty
        Layout.preferredHeight: 24; Layout.preferredWidth: bar.roomy ? dirtyText.implicitWidth + 22 : 24
        radius: 12; color: Theme.warningSoft; border.width: 1; border.color: Qt.alpha(Theme.warning, 0.45)
        Rectangle { width: 6; height: 6; radius: 3; color: Theme.warning; anchors.left: parent.left; anchors.leftMargin: bar.roomy ? 8 : 9; anchors.verticalCenter: parent.verticalCenter
            SequentialAnimation on opacity { running: Doc.dirty; loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine } NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine } } }
        Text { id: dirtyText; visible: bar.roomy; text: qsTr("Chưa lưu"); anchors.left: parent.left; anchors.leftMargin: 18; anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; font.weight: Font.DemiBold; color: Theme.warning }
        C.ToolTip.visible: dirtyHover.hovered; C.ToolTip.text: qsTr("Có thay đổi chưa lưu (vẫn được dùng khi in)")
        HoverHandler { id: dirtyHover }
    }
    AppButton { text: bar.roomy ? qsTr("Lưu") : ""; iconName: "save"; kind: Doc.dirty ? "primary" : "secondary"; onClicked: bar.save()
        implicitWidth: bar.roomy ? implicitContentWidth + Theme.s3 * 2 + 4 : Theme.controlH
        C.ToolTip.visible: hovered; C.ToolTip.text: Theme.keys(qsTr("Lưu mẫu (Ctrl+S)")); C.ToolTip.delay: 500 }
    // everything else about templates lives in one menu (and in the "Mẫu" tab on the left)
    ToolButton2 {
        text: qsTr("Mẫu"); iconName: "template"; showLabel: bar.roomy; dropDown: true
        tip: bar.roomy ? "" : qsTr("Mẫu")
        onClicked: tplMenu.popup(0, height + 4)
        AppMenu {
            id: tplMenu
            AppMenuItem { text: qsTr("＋ Tạo mới"); onTriggered: bar.newTemplate() }
            AppMenuItem { text: qsTr("Mẫu có sẵn…"); onTriggered: bar.openGallery() }
            AppMenuItem { text: qsTr("Quản lý thư viện mẫu…"); onTriggered: bar.openLibrary() }
            AppMenuSeparator {}
            AppMenuItem { text: qsTr("Lưu thành…"); hint: "Ctrl+Shift+S"; onTriggered: bar.saveAs() }
        }
    }

    Item { Layout.fillWidth: true }

    // ---------------------------------------------------------------- data source
    ToolButton2 {
        text: Data.hasData ? qsTr("Dữ liệu") : qsTr("Mở dữ liệu")
        iconName: "data"; tint: Theme.data; dropDown: true; showLabel: bar.roomy || !Data.hasData
        tip: qsTr("Mở Excel, Google Sheet hoặc JSON")
        onClicked: dataMenu.popup(0, height + 4)
        AppMenu {
            id: dataMenu
            // the sources used last; the rest are in the manager. (An Instantiator with insertItem keeps them on top:
            // a Repeater inside a menu puts its items in the wrong place when the list changes.)
            Instantiator { model: Data.sources.filter(s => !s.missing).slice(0, 8)
                onObjectAdded: (i, item) => dataMenu.insertItem(i, item)
                onObjectRemoved: (i, item) => dataMenu.removeItem(item)
                delegate: AppMenuItem { required property var modelData
                    text: modelData.name; checkable: true; checked: modelData.active
                    hint: ({ google: "Google Sheet", excel: "Excel", json: "JSON" })[modelData.kind]
                    onTriggered: { checked = Qt.binding(() => modelData.active); Data.openSource(modelData.id) } } }
            AppMenuSeparator { visible: Data.sources.some(s => !s.missing); height: visible ? implicitHeight : 0 }
            AppMenuItem { text: qsTr("Quản lý bộ dữ liệu…"); onTriggered: bar.openSources() }
            AppMenuItem { text: qsTr("Mở tệp Excel…"); hint: "Ctrl+O"; onTriggered: bar.openExcel() }
            AppMenuItem { text: qsTr("Mở tệp JSON…"); onTriggered: bar.openJson() }
            AppMenuItem { text: "Google Sheet…"; onTriggered: bar.openGoogle() }
            AppMenuSeparator {}
            AppMenuItem { text: qsTr("Tải lại dữ liệu"); hint: "F5"; enabled: Data.hasData; onTriggered: Data.reload() }
            AppMenuItem { text: qsTr("Chèn trường dữ liệu vào tem…"); enabled: Data.hasData; onTriggered: bar.addField() }
            AppMenuSeparator { visible: App.legacyAvailable }
            AppMenuItem { visible: App.legacyAvailable; height: visible ? implicitHeight : 0; text: qsTr("Mở ứng dụng cũ (quét hàng loạt, lịch sử)…"); onTriggered: App.launchLegacy() }
        }
    }
    // row navigator: which data row the preview (and "In tem") uses
    Rectangle {
        visible: Data.hasData
        Layout.preferredHeight: Theme.controlH; Layout.preferredWidth: navRow.implicitWidth + 4
        radius: Theme.radiusMd; color: Theme.dataSoft
        Row {
            id: navRow; anchors.centerIn: parent; spacing: 0
            IconButton { iconName: "prev"; width: 28; height: 28; tip: qsTr("Dòng trước") + " (PgUp)"; onClicked: Data.step(-1) }
            Text { text: (I18n.language, I18n.tr(Data.rowLabel)); anchors.verticalCenter: parent.verticalCenter; leftPadding: 2; rightPadding: 2
                font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; font.weight: Font.DemiBold; color: Theme.data }
            IconButton { iconName: "next"; width: 28; height: 28; tip: qsTr("Dòng sau") + " (PgDn)"; onClicked: Data.step(1) }
        }
    }
    Separator { vertical: true; Layout.leftMargin: Theme.s1; Layout.rightMargin: Theme.s1 }

    // ---------------------------------------------------------------- printer + print (one group)
    Rectangle {
        Layout.preferredHeight: Theme.controlH + 4
        Layout.preferredWidth: printCfg.implicitWidth + Theme.s2 * 2
        Layout.minimumWidth: 230
        Layout.fillWidth: false
        radius: Theme.radiusMd; color: Theme.surfaceAlt; border.width: 1; border.color: Theme.border
        RowLayout {
            id: printCfg
            anchors.fill: parent; anchors.leftMargin: Theme.s2; anchors.rightMargin: Theme.s2
            spacing: Theme.s1
            Item {
                Layout.preferredWidth: 22; Layout.preferredHeight: 22
                Icon { anchors.centerIn: parent; name: "printer"; size: 17; color: Theme.textMuted }
                Rectangle { width: 8; height: 8; radius: 4; anchors.right: parent.right; anchors.bottom: parent.bottom
                    border.width: 1.5; border.color: Theme.surfaceAlt
                    color: Printing.printer.length ? Theme.printColor : Theme.warning }
                C.ToolTip.visible: pHover.hovered; C.ToolTip.text: Printing.route.length ? qsTr("Đường in: ") + (I18n.language, I18n.tr(Printing.route)) : qsTr("Chưa chọn máy in")
                HoverHandler { id: pHover }
            }
            ComboField {
                Layout.preferredWidth: bar.roomy ? 210 : 150
                Layout.minimumWidth: 110
                model: Printing.printers
                currentIndex: Math.max(0, Printing.printers.indexOf(Printing.printer))
                displayText: Printing.printer.length ? Printing.printer : (Printing.printersLoading ? qsTr("Đang tìm máy in…") : qsTr("Chưa có máy in"))
                onActivated: (i) => Printing.printer = Printing.printers[i]
                C.ToolTip.visible: hovered && !popup.visible; C.ToolTip.text: Printing.route.length ? qsTr("Đường in: ") + (I18n.language, I18n.tr(Printing.route)) : qsTr("Chưa chọn máy in"); C.ToolTip.delay: 600
            }
            IconButton { iconName: "gear"; width: 28; height: 28; tip: qsTr("Quản lý máy in"); onClicked: printerMenu.popup(0, height + 4)
                AppMenu {
                    id: printerMenu
                    AppMenuItem { visible: App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Hàng đợi in…"); enabled: Printing.printer.length > 0; onTriggered: Printing.openPrinterWindow("queue") }
                    AppMenuItem { visible: App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Cài đặt máy in của macOS…"); onTriggered: Printing.openPrinterWindow("list") }
                    AppMenuItem { visible: !App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Thuộc tính máy in (Windows)…"); enabled: Printing.printer.length > 0; onTriggered: Printing.openPrinterWindow("properties") }
                    AppMenuItem { visible: !App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Hàng đợi in (Windows)…"); enabled: Printing.printer.length > 0; onTriggered: Printing.openPrinterWindow("queue") }
                    AppMenuItem { visible: !App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Tuỳ chọn in (Windows)…"); enabled: Printing.printer.length > 0; onTriggered: Printing.openPrinterWindow("preferences") }
                    AppMenuItem { visible: !App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Mọi máy in trong Windows…"); onTriggered: Printing.openPrinterWindow("list") }
                    AppMenuSeparator {}
                    AppMenuItem { text: qsTr("Tìm lại máy in"); onTriggered: Printing.refreshPrinters() }
                }
            }
            Text { visible: bar.roomy; text: qsTr("Số bản"); font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; font.weight: Font.DemiBold; color: Theme.textMuted
                Layout.leftMargin: Theme.s1 }
            NumberField {
                Layout.preferredWidth: 64
                value: Printing.copies; step: 1; decimals: 0; from: 1; to: 999
                onEdited: (v) => Printing.copies = v
                C.ToolTip.visible: copiesHover.hovered && !bar.roomy; C.ToolTip.text: qsTr("Số bản"); C.ToolTip.delay: 500
                HoverHandler { id: copiesHover }
            }
        }
    }
    // split print button: main action + menu of every other way to print
    RowLayout {
        spacing: 1
        AppButton {
            text: qsTr("In tem"); iconName: "printer"; kind: "print"; implicitWidth: 112
            enabled: !Printing.busy
            onClicked: bar.printRequested()
            C.ToolTip.visible: hovered; C.ToolTip.text: Theme.keys(qsTr("In tem hiện tại") + " (Ctrl+P)"); C.ToolTip.delay: 600
        }
        AppButton {
            iconName: "chevron"; kind: "print"; implicitWidth: 30; enabled: !Printing.busy
            onClicked: printMenu.popup(width - printMenu.implicitWidth, height + 4)
            AppMenu {
                id: printMenu
                AppMenuItem { text: qsTr("In tem hiện tại"); hint: "Ctrl+P"; onTriggered: bar.printRequested() }
                AppMenuItem { text: qsTr("In các dòng đã chọn…"); enabled: Data.hasData; onTriggered: bar.printSelected() }
                AppMenuItem { text: qsTr("In tất cả các dòng…"); enabled: Data.hasData; onTriggered: bar.printAll() }
                AppMenuItem { text: qsTr("Hàng đợi quét mã…"); hint: "F8"; enabled: Data.hasData; onTriggered: bar.batchScanRequested() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("PDF kiểm tra (không in)"); onTriggered: bar.proofRequested() }
                AppMenuItem { text: qsTr("In PDF vector qua driver máy in…"); onTriggered: bar.driverRequested() }
                AppMenuSeparator {}
                AppMenu {
                    title: qsTr("In thử")
                    AppMenuItem { text: qsTr("In thử tem hiện tại (1 bản)"); onTriggered: bar.testRequested("current") }
                    AppMenuItem { text: qsTr("Lưới hiệu chỉnh"); onTriggered: bar.testRequested("calibration") }
                    AppMenuItem { text: qsTr("Tem kèm thước mm"); onTriggered: bar.testRequested("ruler") }
                    AppMenuItem { text: qsTr("Chất lượng chữ"); onTriggered: bar.testRequested("text_quality") }
                    AppMenuItem { text: qsTr("Chất lượng mã vạch"); onTriggered: bar.testRequested("barcode_quality") }
                    AppMenuSeparator {}
                    AppMenuItem { text: qsTr("Tờ so sánh — gốc"); onTriggered: bar.testRequested("compare_raw") }
                    AppMenuItem { text: qsTr("Tờ so sánh — có bù"); onTriggered: bar.testRequested("compare_comp") }
                    AppMenuItem { text: qsTr("Đo && áp dụng bù sai số…"); onTriggered: bar.compensationRequested() }
                }
                AppMenuItem { text: qsTr("Hồ sơ máy in…"); onTriggered: bar.profilesRequested() }
                AppMenuItem { text: qsTr("Thông tin máy in…"); onTriggered: bar.printerInfoRequested() }
            }
        }
    }
    Separator { vertical: true; Layout.leftMargin: Theme.s1; Layout.rightMargin: Theme.s1 }

    // ---------------------------------------------------------------- app: update · language · theme
    // OTA update: progress while downloading, a "Restart to update" button once the new version is ready
    Text { visible: Updates.state === "downloading" || Updates.state === "error"; text: Updates.text
        Layout.maximumWidth: bar.roomy ? 220 : 120; elide: Text.ElideRight
        font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Updates.state === "error" ? Theme.warning : Theme.textMuted
        C.ToolTip.visible: updHover.hovered; C.ToolTip.text: Updates.text; HoverHandler { id: updHover } }
    AppButton { visible: Updates.state === "ready"; text: qsTr("Khởi động lại để cập nhật ") + Updates.newVersion; kind: "primary"; iconName: "update"
        Layout.maximumWidth: 260
        onClicked: Updates.installNow() }
    IconButton { iconName: "update"; visible: Updates.supported && Updates.state !== "ready"; enabled: Updates.state !== "checking" && Updates.state !== "downloading"
        tip: qsTr("Kiểm tra cập nhật · phiên bản ") + Updates.currentVersion + (Updates.text.length ? "\n" + Updates.text : "")
        onClicked: Updates.check() }
    AppButton {
        objectName: "langButton"
        text: I18n.language === "en" ? "EN" : "VI"; compact: true; kind: "ghost"
        onClicked: langMenu.popup(0, height + 4)
        C.ToolTip.visible: hovered && !langMenu.visible; C.ToolTip.text: qsTr("Đổi ngôn ngữ giao diện (Tiếng Việt / English)"); C.ToolTip.delay: 500
        AppMenu {
            id: langMenu
            Repeater { model: I18n.languages
                AppMenuItem { required property var modelData
                    text: (I18n.language === modelData.code ? "✓  " : "     ") + modelData.name
                    onTriggered: I18n.setLanguage(modelData.code) } }
        }
    }
    IconButton { iconName: App.darkMode ? "sun" : "moon"; tip: qsTr("Đổi giao diện sáng / tối"); onClicked: App.darkMode = !App.darkMode }

    function save() {
        var r = Doc.saveTemplate()
        if (r === "needs_name") bar.saveAs()
        else if (r.length) App.errorRaised(qsTr("Lưu mẫu"), r)
    }

    AppDialog {
        id: confirmSwitch
        property string target: ""
        function openFor(n) { target = n; open() }
        title: qsTr("Bỏ các thay đổi chưa lưu?")
        body: [ Text { text: qsTr("Bố cục hiện tại có thay đổi đang được dùng khi in nhưng chưa lưu vào tệp mẫu.\n\nChuyển sang mẫu khác sẽ bỏ các thay đổi này.")
            Layout.preferredWidth: 380; wrapMode: Text.Wrap; font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; color: Theme.text } ]
        buttons: [
            AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: { confirmSwitch.close(); tpl.currentIndex = Math.max(0, Lib.names.indexOf(Doc.templateName)) } },
            AppButton { text: qsTr("Lưu rồi chuyển"); onClicked: { bar.save(); Doc.openTemplate(confirmSwitch.target); confirmSwitch.close() } },
            AppButton { text: qsTr("Bỏ thay đổi"); kind: "danger"; onClicked: { Doc.openTemplate(confirmSwitch.target); confirmSwitch.close() } }
        ]
    }
}
