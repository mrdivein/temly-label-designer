import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import "../theme"
import "../components"

// Settings of the automatic fields: the serial counter, the print / use-by dates and the questions asked when
// printing. Every change shows at once in the sample at the top; nothing changes on the label until "Lưu".
AppDialog {
    id: d
    objectName: "autoFieldsDlg"
    title: qsTr("Trường tự động")
    subtitle: qsTr("Số thứ tự, ngày in và hạn dùng tự điền mỗi lần in")
    contentPadding: 0
    property int page: 0
    property var counter: ({})
    property var dates: ({})
    property var prompts: []
    property var formats: []
    property var sample: ({})
    property int printed: 0

    function openAt(p) {
        var s = Doc.autoSettings()
        counter = s.counter; dates = s.dates; prompts = s.prompts; formats = s.formats; printed = s.printed
        page = p || 0
        refresh()
        open()
    }
    function setC(k, v) { var c = Object.assign({}, counter); c[k] = v; counter = c; refresh() }
    function setD(k, v) { var x = Object.assign({}, dates); x[k] = v; dates = x; refresh() }
    function refresh() { sample = Doc.autoSample({counter: counter, dates: dates}) }
    function setPrompt(i, k, v) { var a = prompts.slice(); a[i] = Object.assign({}, a[i]); a[i][k] = v; prompts = a }
    function addPrompt() {
        var a = prompts.slice(); var n = a.length + 1
        a.push({name: n === 1 ? "SoLo" : "Hoi" + n, label: n === 1 ? qsTr("Số lô") : "", default: "", hint: ""})
        prompts = a
    }
    function removePrompt(i) { var a = prompts.slice(); a.splice(i, 1); prompts = a }
    function insertPrompt(i) { var n = prompts[i].name; save(); if (n) Doc.insertPromptField(n) }
    function save() { Doc.setAutoSettings({counter: counter, dates: dates, prompts: prompts}); close() }
    // the sample date for a format pill (same rules as the app: dd, MM, MMM, yyyy, yy)
    function fmtToday(f) {
        var t = new Date(), m = ["Th1","Th2","Th3","Th4","Th5","Th6","Th7","Th8","Th9","Th10","Th11","Th12"]
        function two(n) { return (n < 10 ? "0" : "") + n }
        return f.replace(/yyyy|yy|MMM|MM|dd/g, function(k) {
            return k === "yyyy" ? t.getFullYear() : k === "yy" ? two(t.getFullYear() % 100) : k === "MMM" ? m[t.getMonth()]
                 : k === "MM" ? two(t.getMonth() + 1) : two(t.getDate()) })
    }

    body: [
        ColumnLayout {
            Layout.preferredWidth: 560
            spacing: 0

            SegmentBar {
                Layout.fillWidth: true; Layout.margins: Theme.s5; Layout.bottomMargin: Theme.s4
                model: [{text: qsTr("Số thứ tự"), icon: "hash"}, {text: qsTr("Ngày & hạn dùng"), icon: "calendar"},
                        {text: qsTr("Hỏi khi in"), icon: "keyboard"}]
                currentIndex: d.page
                onActivated: (i) => d.page = i
            }

            StackLayout {
                Layout.fillWidth: true; Layout.leftMargin: Theme.s5; Layout.rightMargin: Theme.s5; Layout.bottomMargin: Theme.s5
                currentIndex: d.page

                // ---------------- counter ----------------
                ColumnLayout {
                    spacing: Theme.s4
                    Hero {
                        Layout.fillWidth: true
                        Column {
                            anchors.centerIn: parent; spacing: Theme.s3
                            Row {
                                anchors.horizontalCenter: parent.horizontalCenter; spacing: Theme.s2
                                Repeater {
                                    model: d.sample.numbers || []
                                    Row {
                                        required property string modelData
                                        required property int index
                                        spacing: Theme.s2
                                        LabelChip { text: modelData; emphasis: index === 0 }
                                        Text { text: "›"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.fsXl; color: Theme.textFaint }
                                    }
                                }
                                Text { text: "…"; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: Theme.fsLg; color: Theme.textFaint }
                                LabelChip { text: d.sample.last || ""; dim: true }
                            }
                            Text { anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("Lần in %1 tem: ").arg(d.sample.total || 1) + qsTr("Thùng ") + (d.sample.numbers ? d.sample.numbers[0] : "") + "/" + (d.sample.total || 1)
                                    + "  …  " + qsTr("Thùng ") + (d.sample.last || "") + "/" + (d.sample.total || 1)
                                font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
                        }
                    }
                    GridLayout {
                        Layout.fillWidth: true; columns: 3; columnSpacing: Theme.s3; rowSpacing: Theme.s1
                        FieldCaption { text: qsTr("Bắt đầu từ") }
                        FieldCaption { text: qsTr("Mỗi tem tăng") }
                        FieldCaption { text: qsTr("Số chữ số") }
                        NumberField { Layout.fillWidth: true; value: d.counter.start || 1; step: 1; decimals: 0; from: -999999; to: 99999999
                            onEdited: (v) => d.setC("start", Math.round(v)) }
                        NumberField { Layout.fillWidth: true; value: d.counter.step || 1; step: 1; decimals: 0; from: -1000; to: 1000
                            onEdited: (v) => d.setC("step", Math.round(v) || 1) }
                        NumberField { Layout.fillWidth: true; value: d.counter.digits === undefined ? 3 : d.counter.digits; step: 1; decimals: 0; from: 0; to: 12
                            onEdited: (v) => d.setC("digits", Math.round(v)) }
                    }
                    FieldCaption { text: qsTr("Đánh số"); Layout.topMargin: Theme.s1 }
                    RowLayout {
                        Layout.fillWidth: true; spacing: Theme.s3
                        ChoiceCard { Layout.fillWidth: true; Layout.preferredWidth: 1; tint: Theme.auto
                            text: qsTr("Mỗi lần in bắt đầu lại"); detail: qsTr("Hợp cho tem thùng: 1/20 … 20/20 của từng lô.")
                            selected: d.counter.mode !== "continue"; onClicked: d.setC("mode", "job") }
                        ChoiceCard { Layout.fillWidth: true; Layout.preferredWidth: 1; tint: Theme.auto
                            text: qsTr("Nối tiếp lần trước"); detail: qsTr("Không bao giờ trùng số, kể cả khi tắt app.")
                            selected: d.counter.mode === "continue"; onClicked: d.setC("mode", "continue") }
                    }
                    RowLayout {
                        visible: d.counter.mode === "continue"
                        Layout.fillWidth: true; spacing: Theme.s2
                        Icon { name: "hash"; size: 14; color: Theme.textFaint }
                        Text { Layout.fillWidth: true; text: qsTr("Mẫu này đã đánh số %1 tem.").arg(d.printed)
                            font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
                        AppButton { text: qsTr("Đặt lại về số đầu"); kind: "ghost"; compact: true; enabled: d.printed > 0
                            onClicked: { Doc.resetCounter(); d.printed = 0; d.refresh() } }
                    }
                    Usage { text: qsTr("Trên tem: {{@STT}} là số thứ tự, {{@TONG}} là tổng số tem của lần in.") }
                }

                // ---------------- dates ----------------
                ColumnLayout {
                    spacing: Theme.s4
                    Hero {
                        Layout.fillWidth: true
                        Row {
                            anchors.centerIn: parent; spacing: Theme.s4
                            DateBlock { caption: qsTr("Ngày in"); value: d.sample.today || "" }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                                Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: plusT.implicitWidth + 14; height: 22; radius: 11
                                    color: Theme.autoSoft
                                    Text { id: plusT; anchors.centerIn: parent
                                        text: "+" + (d.dates.shelf || 0) + " " + (d.dates.shelf_unit === "months" ? qsTr("tháng") : qsTr("ngày"))
                                        font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; font.weight: Font.DemiBold; color: Theme.auto } }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "⟶"; font.pixelSize: Theme.fsXl; color: Theme.textFaint }
                            }
                            DateBlock { caption: qsTr("Hạn dùng"); value: d.sample.expiry || ""; strong: true }
                        }
                    }
                    FieldCaption { text: qsTr("Cách viết ngày") }
                    Flow {
                        Layout.fillWidth: true; spacing: Theme.s2
                        Repeater {
                            model: d.formats
                            Pill { required property string modelData; text: d.fmtToday(modelData); sub: modelData
                                selected: d.dates.format === modelData; onClicked: d.setD("format", modelData) }
                        }
                    }
                    FieldCaption { text: qsTr("Hạn dùng tính từ ngày in"); Layout.topMargin: Theme.s1 }
                    RowLayout {
                        Layout.fillWidth: true; spacing: Theme.s3
                        NumberField { Layout.preferredWidth: 140; value: d.dates.shelf || 0; step: 1; decimals: 0; from: 0; to: 3650
                            onEdited: (v) => d.setD("shelf", Math.round(v)) }
                        SegmentBar { Layout.preferredWidth: 180; model: [qsTr("Ngày"), qsTr("Tháng")]
                            currentIndex: d.dates.shelf_unit === "months" ? 1 : 0
                            onActivated: (i) => d.setD("shelf_unit", i === 1 ? "months" : "days") }
                        Item { Layout.fillWidth: true }
                    }
                    Usage { text: qsTr("Trên tem: {{@NGAY}} ngày in, {{@HSD}} hạn dùng, {{@GIO}} giờ in.") }
                }

                // ---------------- questions asked when printing ----------------
                ColumnLayout {
                    spacing: Theme.s3
                    Text { Layout.fillWidth: true; wrapMode: Text.Wrap
                        text: qsTr("Mỗi lần bấm In, app hỏi các ô dưới đây (gõ tay hoặc quét mã) rồi điền vào tem. Hợp cho số lô, ca sản xuất, người kiểm.")
                        font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textMuted }
                    Rectangle {
                        visible: d.prompts.length === 0
                        Layout.fillWidth: true; Layout.preferredHeight: 96; radius: Theme.radiusLg
                        color: "transparent"; border.width: 1; border.color: Theme.borderStrong
                        Column { anchors.centerIn: parent; spacing: Theme.s2
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "keyboard"; size: 24; color: Theme.textFaint }
                            Text { text: qsTr("Chưa có câu hỏi nào"); font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; color: Theme.textMuted } }
                    }
                    Repeater {
                        model: d.prompts
                        Rectangle {
                            id: pr
                            required property var modelData
                            required property int index
                            Layout.fillWidth: true; implicitHeight: prCol.implicitHeight + Theme.s3 * 2
                            radius: Theme.radiusLg; color: Theme.surfaceAlt; border.width: 1; border.color: Theme.border
                            ColumnLayout {
                                id: prCol
                                anchors.fill: parent; anchors.margins: Theme.s3; spacing: Theme.s1
                                RowLayout {
                                    spacing: Theme.s2
                                    Rectangle { width: 22; height: 22; radius: 11; color: Theme.autoSoft
                                        Text { anchors.centerIn: parent; text: String(pr.index + 1); font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fsXs; font.weight: Font.Bold; color: Theme.auto } }
                                    Text { Layout.fillWidth: true; text: "{{" + (pr.modelData.name || "") + "}}"; elide: Text.ElideRight
                                        font.family: "monospace"; font.pixelSize: Theme.fsSm; color: Theme.data }
                                    AppButton { text: qsTr("Chèn lên tem"); iconName: "plus"; kind: "ghost"; compact: true
                                        enabled: (pr.modelData.name || "").length > 0; onClicked: d.insertPrompt(pr.index) }
                                    IconButton { iconName: "trash"; danger: true; tip: qsTr("Xoá câu hỏi"); implicitWidth: 28; implicitHeight: 28
                                        onClicked: d.removePrompt(pr.index) }
                                }
                                GridLayout {
                                    Layout.fillWidth: true; columns: 3; columnSpacing: Theme.s2; rowSpacing: 2
                                    FieldCaption { text: qsTr("Câu hỏi") }
                                    FieldCaption { text: qsTr("Tên trường") }
                                    FieldCaption { text: qsTr("Mặc định") }
                                    AppTextField { Layout.fillWidth: true; Layout.preferredWidth: 3; text: pr.modelData.label || ""
                                        placeholderText: qsTr("vd. Số lô"); onEditingFinished: d.setPrompt(pr.index, "label", text) }
                                    AppTextField { Layout.fillWidth: true; Layout.preferredWidth: 2; text: pr.modelData.name || ""
                                        validator: RegularExpressionValidator { regularExpression: /[^{}@:]+/ }
                                        onEditingFinished: d.setPrompt(pr.index, "name", text.trim()) }
                                    AppTextField { Layout.fillWidth: true; Layout.preferredWidth: 2; text: pr.modelData.default || ""
                                        placeholderText: qsTr("(trống)"); onEditingFinished: d.setPrompt(pr.index, "default", text) }
                                }
                            }
                        }
                    }
                    AppButton { text: qsTr("Thêm câu hỏi"); iconName: "plus"; kind: "secondary"; onClicked: d.addPrompt() }
                }
            }
        }
    ]
    buttons: [
        AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: d.close() },
        AppButton { objectName: "autoSave"; text: qsTr("Lưu cài đặt"); kind: "primary"; onClicked: d.save() }
    ]

    // ---- pieces ----
    component FieldCaption: Text {
        font.family: Theme.fontFamily; font.pixelSize: Theme.fsXs; font.weight: Font.DemiBold; font.letterSpacing: 0.4
        color: Theme.textMuted
    }
    component Usage: Text {
        Layout.fillWidth: true; wrapMode: Text.Wrap; textFormat: Text.PlainText
        font.family: Theme.fontFamily; font.pixelSize: Theme.fsSm; color: Theme.textFaint
    }
    component Hero: Rectangle {
        implicitHeight: 112; radius: Theme.radiusLg
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Theme.autoSoft }
            GradientStop { position: 1; color: Theme.dark ? Theme.surfaceAlt : "#f4fbfa" }
        }
        border.width: 1; border.color: Qt.alpha(Theme.auto, 0.25)
    }
    component LabelChip: Rectangle {
        property string text: ""
        property bool emphasis: false
        property bool dim: false
        width: Math.max(54, ct.implicitWidth + 22); height: 40; radius: Theme.radiusMd
        color: "#ffffff"; border.width: emphasis ? 2 : 1; border.color: emphasis ? Theme.auto : "#d0d5dd"
        opacity: dim ? 0.75 : 1
        Rectangle { z: -1; anchors.fill: parent; anchors.topMargin: 2; anchors.bottomMargin: -2; radius: parent.radius; color: Theme.shadowSoft }
        Text { id: ct; anchors.centerIn: parent; text: parent.text; font.family: "monospace"; font.pixelSize: 17; font.weight: Font.Bold; color: "#101828" }
    }
    component DateBlock: Column {
        property string caption: ""
        property string value: ""
        property bool strong: false
        spacing: 3
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: caption.toUpperCase(); font.family: Theme.fontFamily
            font.pixelSize: 10; font.weight: Font.Bold; font.letterSpacing: 1; color: strong ? Theme.auto : Theme.textMuted }
        Rectangle {
            width: dv.implicitWidth + 26; height: 42; radius: Theme.radiusMd
            color: "#ffffff"; border.width: strong ? 2 : 1; border.color: strong ? Theme.auto : "#d0d5dd"
            Rectangle { z: -1; anchors.fill: parent; anchors.topMargin: 2; anchors.bottomMargin: -2; radius: parent.radius; color: Theme.shadowSoft }
            Text { id: dv; anchors.centerIn: parent; text: value; font.family: Theme.fontFamily; font.pixelSize: 17; font.weight: Font.DemiBold; color: "#101828" }
        }
    }
    component Pill: C.AbstractButton {
        id: pl
        property string sub: ""
        property bool selected: false
        hoverEnabled: true
        implicitHeight: 46; implicitWidth: Math.max(96, pc.implicitWidth + 24)
        background: Rectangle { radius: Theme.radiusMd
            color: pl.selected ? Theme.autoSoft : pl.hovered ? Theme.hover : Theme.surface
            border.width: pl.selected ? 2 : 1; border.color: pl.selected ? Theme.auto : Theme.border
            Behavior on color { ColorAnimation { duration: Theme.dFast } } }
        contentItem: Column { id: pc; topPadding: 6; spacing: 1
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: pl.text; font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase
                font.weight: Font.DemiBold; color: Theme.text }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: pl.sub; font.family: "monospace"; font.pixelSize: 10; color: Theme.textFaint } }
    }
}
