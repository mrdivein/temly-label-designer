import QtQuick
import QtQuick.Controls.Basic as C
import QtQuick.Layouts
import QtQuick.Dialogs
import "theme"
import "components"
import "panels"
import "dialogs"

C.ApplicationWindow {
    id: win
    // never larger than the screen it opens on (laptops, or a smaller screen than last time)
    width: Math.min(App.windowState.w || 1480, Screen.desktopAvailableWidth)
    height: Math.min(App.windowState.h || 900, Screen.desktopAvailableHeight - 30)
    x: App.windowState.x !== undefined ? App.windowState.x : Math.min(80, Math.max(0, (Screen.desktopAvailableWidth - width) / 2))
    y: App.windowState.y !== undefined ? App.windowState.y : 60
    minimumWidth: Math.min(1060, Screen.desktopAvailableWidth)
    minimumHeight: 600
    visible: true
    title: App.appName + (Doc.templateName.length ? "  —  " + Doc.templateName.replace(/\.json$/i, "") : "") + (Doc.dirty ? "  •" : "")
    color: Theme.bg
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fsBase

    Binding { target: Theme; property: "dark"; value: App.darkMode }
    Component.onCompleted: if (App.windowState.maximized) win.visibility = Window.Maximized
    onClosing: App.saveWindow(win.x, win.y, win.width, win.height, win.visibility === Window.Maximized)

    readonly property bool typing: activeFocusItem !== null && activeFocusItem !== undefined && activeFocusItem.hasOwnProperty("cursorPosition")
    readonly property bool multiSel: Doc.selectionCount > 1 && !Doc.selectionIsGroup

    // ------------------------------------------------------------------ layout
    // Header: menu bar (File, Edit, …), app bar (template · data · printer + print), tool bar (insert · history).
    // Tools for the selection float over it on the canvas.
    header: Column {
        // Classic menu bar (File, Edit, …): every command in one place, with its shortcut beside it.
        C.MenuBar {
            id: menuBar
            objectName: "menuBar"
            width: parent.width
            leftPadding: Theme.s2; topPadding: 2; bottomPadding: 2
            font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase
            background: Rectangle { implicitHeight: 30; color: Theme.surface
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.border; opacity: 0.6 } }
            delegate: C.MenuBarItem {
                id: mbi
                implicitHeight: 26
                leftPadding: Theme.s2 + 2; rightPadding: Theme.s2 + 2; topPadding: 0; bottomPadding: 0
                font: menuBar.font
                contentItem: Text { text: mbi.text; font: mbi.font; color: mbi.highlighted ? Theme.text : Theme.textMuted
                    verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter }
                background: Rectangle { radius: Theme.radiusSm; color: mbi.highlighted ? Theme.hover : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.dFast } } }
            }
            AppMenu {
                title: qsTr("Tệp")
                AppMenuItem { text: qsTr("Tạo mẫu mới…"); onTriggered: newTpl.open() }
                AppMenuItem { text: qsTr("Mẫu có sẵn…"); onTriggered: gallery.open() }
                AppMenuItem { text: qsTr("Quản lý thư viện mẫu…"); onTriggered: library.open() }
                AppMenuItem { text: qsTr("Nhập mẫu…"); onTriggered: importDialog.open() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Lưu"); hint: "Ctrl+S"; onTriggered: top.save() }
                AppMenuItem { text: qsTr("Lưu thành…"); hint: "Ctrl+Shift+S"; onTriggered: top.saveAs() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("In tem hiện tại"); hint: "Ctrl+P"; onTriggered: win.doPrint("current") }
                AppMenuItem { text: qsTr("PDF kiểm tra (không in)"); onTriggered: Printing.pdfProof() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Thoát"); hint: "Alt+F4"; onTriggered: win.close() }
            }
            AppMenu {
                title: qsTr("Sửa")
                AppMenuItem { text: qsTr("Hoàn tác"); hint: "Ctrl+Z"; enabled: Doc.canUndo; onTriggered: Doc.undo() }
                AppMenuItem { text: qsTr("Làm lại"); hint: "Ctrl+Y"; enabled: Doc.canRedo; onTriggered: Doc.redo() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Sao chép"); hint: "Ctrl+C"; enabled: Doc.selectionCount > 0; onTriggered: Doc.copySelected() }
                AppMenuItem { text: qsTr("Dán"); hint: "Ctrl+V"; onTriggered: Doc.paste() }
                AppMenuItem { text: qsTr("Nhân bản"); hint: "Ctrl+D"; enabled: Doc.selectionCount > 0; onTriggered: Doc.duplicateSelected() }
                AppMenuItem { text: qsTr("Xoá"); hint: "Del"; enabled: Doc.selectionCount > 0 && !Doc.selectionLocked; onTriggered: Doc.deleteSelected() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Chọn tất cả"); hint: "Ctrl+A"; onTriggered: Doc.selectAll() }
                AppMenuItem { text: qsTr("Bỏ chọn"); hint: "Esc"; enabled: Doc.selectionCount > 0; onTriggered: Doc.clearSelection() }
            }
            AppMenu {
                title: qsTr("Chèn")
                AppMenuItem { text: qsTr("Chữ…"); onTriggered: tools.addTextRequested() }
                AppMenuItem { text: qsTr("Trường dữ liệu…"); enabled: Data.hasData; onTriggered: fieldPicker.open() }
                AppMenuItem { text: qsTr("Mã vạch"); onTriggered: Doc.addSpecial("barcode") }
                AppMenuItem { text: qsTr("Mã QR"); onTriggered: Doc.addSpecial("qr") }
                AppMenuItem { text: qsTr("Mã vạch GS1-128…"); onTriggered: left.openGs1(false) }
                AppMenuItem { text: qsTr("Ảnh / logo…"); onTriggered: { imageDialog.forProperty = false; imageDialog.open() } }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Đường kẻ"); onTriggered: Doc.addShape("line") }
                AppMenuItem { text: qsTr("Khung"); onTriggered: Doc.addShape("box") }
                AppMenuItem { text: qsTr("Khối tô"); onTriggered: Doc.addShape("fill_box") }
                AppMenuItem { text: qsTr("Elip / tròn"); onTriggered: Doc.addShape("ellipse") }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Đường gập"); onTriggered: Doc.ensureFoldLine() }
                AppMenuItem { text: qsTr("Vùng in"); onTriggered: Doc.showVirtualArea() }
                AppMenuItem { text: qsTr("Biểu tượng…"); onTriggered: left.showSymbols() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Số thứ tự"); onTriggered: Doc.insertAutoField("serial") }
                AppMenuItem { text: qsTr("Thùng x/y"); onTriggered: Doc.insertAutoField("box") }
                AppMenuItem { text: qsTr("Ngày in"); onTriggered: Doc.insertAutoField("today") }
                AppMenuItem { text: qsTr("Hạn dùng"); onTriggered: Doc.insertAutoField("expiry") }
            }
            AppMenu {
                title: qsTr("Sắp xếp")
                AppMenuItem { text: qsTr("Xoay −90°"); enabled: canvas.selEditable; onTriggered: Doc.rotateBy(-90) }
                AppMenuItem { text: qsTr("Xoay 90°"); enabled: canvas.selEditable; onTriggered: Doc.rotateBy(90) }
                AppMenuItem { text: qsTr("Căn giữa theo chiều ngang của tem"); enabled: canvas.selEditable; onTriggered: Doc.centerOnLabel("h") }
                AppMenuItem { text: qsTr("Căn giữa theo chiều dọc của tem"); enabled: canvas.selEditable; onTriggered: Doc.centerOnLabel("v") }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Căn trái"); enabled: win.multiSel; onTriggered: Doc.align("left") }
                AppMenuItem { text: qsTr("Căn giữa ngang"); enabled: win.multiSel; onTriggered: Doc.align("hcenter") }
                AppMenuItem { text: qsTr("Căn phải"); enabled: win.multiSel; onTriggered: Doc.align("right") }
                AppMenuItem { text: qsTr("Căn trên"); enabled: win.multiSel; onTriggered: Doc.align("top") }
                AppMenuItem { text: qsTr("Căn giữa dọc"); enabled: win.multiSel; onTriggered: Doc.align("vcenter") }
                AppMenuItem { text: qsTr("Căn dưới"); enabled: win.multiSel; onTriggered: Doc.align("bottom") }
                AppMenuItem { text: qsTr("Giãn đều ngang"); enabled: win.multiSel && Doc.selectionCount > 2; onTriggered: Doc.align("distribute_h") }
                AppMenuItem { text: qsTr("Giãn đều dọc"); enabled: win.multiSel && Doc.selectionCount > 2; onTriggered: Doc.align("distribute_v") }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Đưa lớp lên"); enabled: Doc.selectionCount === 1; onTriggered: Doc.reorder(-1) }
                AppMenuItem { text: qsTr("Đưa lớp xuống"); enabled: Doc.selectionCount === 1; onTriggered: Doc.reorder(1) }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Nhóm"); hint: "Ctrl+G"; enabled: Doc.canGroup; onTriggered: Doc.groupSelected() }
                AppMenuItem { text: qsTr("Bỏ nhóm"); hint: "Ctrl+Shift+G"; enabled: Doc.canUngroup; onTriggered: Doc.ungroupSelected() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Khoá vị trí"); checkable: true; checked: Doc.selectionCount > 0 && Doc.selectionLocked
                    enabled: Doc.selectionCount > 0; onTriggered: Doc.setLocked(!Doc.selectionLocked) }
                AppMenuItem { text: qsTr("Không in phần đã chọn"); checkable: true; checked: Doc.selectionCount > 0 && !Doc.selectionPrinted
                    enabled: Doc.selectionCount > 0; onTriggered: Doc.setPrinted(!Doc.selectionPrinted) }
            }
            AppMenu {
                title: qsTr("Xem")
                AppMenuItem { text: qsTr("Phóng to"); hint: "Ctrl+="; onTriggered: canvas.zoomBy(1.25) }
                AppMenuItem { text: qsTr("Thu nhỏ"); hint: "Ctrl+−"; onTriggered: canvas.zoomBy(1 / 1.25) }
                AppMenuItem { text: qsTr("Vừa khung"); hint: "Ctrl+0"; onTriggered: canvas.fitAnimated() }
                AppMenuItem { text: qsTr("Kích thước thật"); hint: "Ctrl+1"; onTriggered: canvas.actualSize() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Thước đo"); checkable: true; checked: canvas.showRulers; onTriggered: canvas.showRulers = !canvas.showRulers }
                AppMenuItem { text: qsTr("Khung bao các phần tử"); checkable: true; checked: canvas.showBounds; onTriggered: canvas.showBounds = !canvas.showBounds }
                AppMenuItem { text: qsTr("Xoay góc nhìn 90°"); onTriggered: canvas.rotateView() }
                AppMenuItem { text: qsTr("Đường gióng thông minh"); checkable: true; checked: Doc.smartGuides; onTriggered: Doc.smartGuides = !Doc.smartGuides }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Giao diện tối"); checkable: true; checked: App.darkMode; onTriggered: App.darkMode = !App.darkMode }
            }
            AppMenu {
                title: qsTr("Dữ liệu")
                AppMenuItem { text: qsTr("Mở tệp Excel…"); hint: "Ctrl+O"; onTriggered: excelDialog.open() }
                AppMenuItem { text: qsTr("Mở tệp JSON…"); onTriggered: jsonDialog.open() }
                AppMenuItem { text: "Google Sheet…"; onTriggered: googleDlg.openNew() }
                AppMenuItem { text: qsTr("Quản lý bộ dữ liệu…"); onTriggered: sourcesDlg.open() }
                AppMenuItem { text: qsTr("Tải lại dữ liệu"); hint: "F5"; enabled: Data.hasData; onTriggered: Data.reload() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Dòng trước"); hint: "PgUp"; enabled: Data.hasData; onTriggered: Data.step(-1) }
                AppMenuItem { text: qsTr("Dòng sau"); hint: "PgDn"; enabled: Data.hasData; onTriggered: Data.step(1) }
                AppMenuItem { text: qsTr("Hàng đợi quét mã…"); hint: "F8"; enabled: Data.hasData; onTriggered: batchScan.open() }
                AppMenuSeparator {}
                AppMenuItem { text: qsTr("Số thứ tự & ngày tự động…"); onTriggered: left.openAutoFields(0) }
                AppMenuItem { text: qsTr("Câu hỏi khi in…"); onTriggered: left.openAutoFields(2) }
            }
            AppMenu {
                title: qsTr("In")
                AppMenuItem { text: qsTr("In tem hiện tại"); hint: "Ctrl+P"; onTriggered: win.doPrint("current") }
                AppMenuItem { text: qsTr("In các dòng đã chọn…"); enabled: Data.hasData; onTriggered: win.openQueue("selected") }
                AppMenuItem { text: qsTr("In tất cả các dòng…"); enabled: Data.hasData; onTriggered: win.openQueue("all") }
                AppMenuItem { text: qsTr("In PDF vector qua driver máy in…"); onTriggered: win.doPrint("driver") }
                AppMenuSeparator {}
                AppMenu {
                    title: qsTr("Cách in của máy này")
                    AppMenuItem { text: qsTr("ZPL, cho máy in tem"); checkable: true; checked: Printing.routeKind === "zpl"
                        enabled: Printing.printer.length > 0 && !Printing.isVirtualPrinter; onTriggered: { Printing.routeKind = "zpl"; checked = Qt.binding(() => Printing.routeKind === "zpl") } }
                    AppMenuItem { text: qsTr("Driver máy in, cho máy in khác"); checkable: true; checked: Printing.routeKind === "driver"
                        enabled: Printing.printer.length > 0 && !Printing.isVirtualPrinter; onTriggered: { Printing.routeKind = "driver"; checked = Qt.binding(() => Printing.routeKind === "driver") } }
                }
                AppMenuItem { text: qsTr("Hồ sơ máy in…"); onTriggered: profilesDlg.open() }
                AppMenuItem { visible: App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Hàng đợi in…"); enabled: Printing.printer.length > 0; onTriggered: Printing.openPrinterWindow("queue") }
                AppMenuItem { visible: App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Cài đặt máy in của macOS…"); onTriggered: Printing.openPrinterWindow("list") }
                AppMenuItem { visible: !App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Thuộc tính máy in (Windows)…"); enabled: Printing.printer.length > 0; onTriggered: Printing.openPrinterWindow("properties") }
                AppMenuItem { visible: !App.isMac; height: visible ? implicitHeight : 0; text: qsTr("Hàng đợi in (Windows)…"); enabled: Printing.printer.length > 0; onTriggered: Printing.openPrinterWindow("queue") }
                AppMenuItem { text: qsTr("Thông tin máy in…"); onTriggered: msg.show(qsTr("Thông tin máy in"), Printing.printerSummary()) }
                AppMenuItem { text: qsTr("Đo && áp dụng bù sai số…"); onTriggered: compDlg.open() }
            }
        }
        TopBar {
            id: top
            width: parent.width
            onSaveAs: textPrompt.openFor(qsTr("Lưu mẫu thành"), Doc.templateName.replace(/\.json$/i, "") || "Tem", function(n) {
                var e = Doc.saveTemplateAs(n); if (e.length) msg.show(qsTr("Lưu mẫu"), e); else Lib.refresh() }, qsTr("Lưu"), qsTr("Mẫu được lưu vào thư viện mẫu."))
            onOpenLibrary: library.open()
            onOpenExcel: excelDialog.open()
            onOpenGoogle: googleDlg.openNew()
            onOpenJson: jsonDialog.open()
            onOpenSources: sourcesDlg.open()
            onAddField: fieldPicker.open()
            onNewTemplate: newTpl.open()
            onOpenGallery: gallery.open()
            onPrintRequested: win.doPrint("current")
            onPrintSelected: win.openQueue("selected")
            onPrintAll: win.openQueue("all")
            onBatchScanRequested: batchScan.open()
            onProofRequested: Printing.pdfProof()
            onDriverRequested: win.doPrint("driver")
            onTestRequested: (kind) => win.doPrint("test:" + kind)
            onCompensationRequested: compDlg.open()
            onProfilesRequested: profilesDlg.open()
            onPrinterInfoRequested: msg.show(qsTr("Thông tin máy in"), Printing.printerSummary())
        }
        ToolStrip {
            id: tools
            objectName: "tools"
            width: parent.width
            onAddFieldRequested: fieldPicker.open()
            onAddImageRequested: { imageDialog.forProperty = false; imageDialog.open() }
            onAddTextRequested: textPrompt.openFor(qsTr("Thêm chữ"), qsTr("Chữ mới"), function(t) { Doc.addText(t) }, qsTr("Thêm"), qsTr("Dùng {{TênCột}} để chèn dữ liệu."))
            onShowSymbols: left.showSymbols()
        }
    }
    footer: BottomBar {}

    C.SplitView {
        anchors.fill: parent
        orientation: Qt.Horizontal
        // 1 px hairline that thickens into an accent grip on hover (the hit area stays wide)
        handle: Rectangle {
            implicitWidth: 1
            color: C.SplitHandle.pressed ? Theme.accent : C.SplitHandle.hovered ? Qt.alpha(Theme.accent, 0.6) : Theme.border
            Behavior on color { ColorAnimation { duration: Theme.dFast } }
            containmentMask: Item { x: -3; width: 7; height: parent ? parent.height : 0 }
        }

        LeftPanel {
            id: left
            objectName: "left"
            C.SplitView.preferredWidth: 312
            C.SplitView.minimumWidth: 270
            C.SplitView.maximumWidth: 560
            onOpenExcel: excelDialog.open()
            onOpenGoogle: googleDlg.openNew()
            onOpenJson: jsonDialog.open()
            onOpenSources: sourcesDlg.open()
            onAddFieldRequested: fieldPicker.open()
            onAddImageRequested: { imageDialog.forProperty = false; imageDialog.open() }
            onPrintQueue: (scope) => win.openQueue(scope)
            onOpenBatchScan: batchScan.open()
            onOpenTemplateRequested: (n) => top.switchTo(n)
            onNewTemplateRequested: newTpl.open()
            onOpenLibraryRequested: library.open()
            onOpenGalleryRequested: gallery.open()
        }
        CanvasView {
            id: canvas
            objectName: "canvas"
            C.SplitView.fillWidth: true
            C.SplitView.minimumWidth: 360
            focus: true
            onEditTextRequested: (i) => textPrompt.openFor(qsTr("Sửa chữ"), Doc.elementText(i), function(t) { Doc.setElementText(i, t) }, qsTr("Áp dụng"), qsTr("Dùng {{TênCột}} để chèn dữ liệu."))
        }
        InspectorPanel {
            C.SplitView.preferredWidth: 330
            C.SplitView.minimumWidth: 290
            C.SplitView.maximumWidth: 520
            onPickImage: { imageDialog.forProperty = true; imageDialog.open() }
            onEditGs1: left.openGs1(true)
        }
    }

    // ------------------------------------------------------------------ actions
    function doPrint(mode) {
        if (mode.indexOf("test:") === 0) { printConfirm.show(Printing.prepareTest(mode.substring(5)), mode); return }
        // questions asked at print time (batch number, …) come first, so the confirmation shows the filled label
        printInputs.ask(function() { printConfirm.show(Printing.preparePrint(), mode) }, qsTr("Tiếp tục"))
    }
    function openQueue(scope) { printInputs.ask(function() { if (Printing.openQueue(scope)) queueDlg.open() }, qsTr("Tiếp tục")) }

    // ------------------------------------------------------------------ shortcuts
    Shortcut { sequences: ["Ctrl+S"]; onActivated: top.save() }
    Shortcut { sequences: ["Ctrl+Shift+S"]; onActivated: top.saveAs() }
    Shortcut { sequences: ["Ctrl+P"]; onActivated: win.doPrint("current") }
    Shortcut { sequences: ["Ctrl+O"]; onActivated: excelDialog.open() }
    Shortcut { sequences: ["F8"]; onActivated: batchScan.open() }
    Shortcut { sequences: ["Ctrl+L"]; onActivated: left.focusScan() }
    Shortcut { sequences: ["F5"]; onActivated: Data.reload() }
    Shortcut { sequences: ["Ctrl+Z"]; enabled: !win.typing; onActivated: Doc.undo() }
    Shortcut { sequences: ["Ctrl+Y", "Ctrl+Shift+Z"]; enabled: !win.typing; onActivated: Doc.redo() }
    Shortcut { sequences: ["Ctrl+C"]; enabled: !win.typing; onActivated: Doc.copySelected() }
    Shortcut { sequences: ["Ctrl+V"]; enabled: !win.typing; onActivated: Doc.paste() }
    Shortcut { sequences: ["Ctrl+A"]; enabled: !win.typing; onActivated: Doc.selectAll() }
    Shortcut { sequences: ["Ctrl+D"]; enabled: !win.typing; onActivated: Doc.duplicateSelected() }
    Shortcut { sequences: ["Ctrl+G"]; enabled: !win.typing; onActivated: Doc.groupSelected() }
    Shortcut { sequences: ["Ctrl+Shift+G"]; enabled: !win.typing; onActivated: Doc.ungroupSelected() }
    Shortcut { sequences: ["Delete"]; enabled: !win.typing; onActivated: Doc.deleteSelected() }
    Shortcut { sequences: ["Escape"]; enabled: !win.typing; onActivated: Doc.clearSelection() }
    Shortcut { sequences: ["Left"]; enabled: !win.typing; onActivated: Doc.nudge(-1, 0, false) }
    Shortcut { sequences: ["Right"]; enabled: !win.typing; onActivated: Doc.nudge(1, 0, false) }
    Shortcut { sequences: ["Up"]; enabled: !win.typing && left.tab !== left.tabData; onActivated: Doc.nudge(0, -1, false) }
    Shortcut { sequences: ["Down"]; enabled: !win.typing && left.tab !== left.tabData; onActivated: Doc.nudge(0, 1, false) }
    Shortcut { sequences: ["Shift+Left"]; enabled: !win.typing; onActivated: Doc.nudge(-1, 0, true) }
    Shortcut { sequences: ["Shift+Right"]; enabled: !win.typing; onActivated: Doc.nudge(1, 0, true) }
    Shortcut { sequences: ["Shift+Up"]; enabled: !win.typing; onActivated: Doc.nudge(0, -1, true) }
    Shortcut { sequences: ["Shift+Down"]; enabled: !win.typing; onActivated: Doc.nudge(0, 1, true) }
    Shortcut { sequences: ["Ctrl+0"]; onActivated: canvas.fitAnimated() }
    Shortcut { sequences: ["Ctrl+1"]; onActivated: canvas.actualSize() }
    Shortcut { sequences: ["Ctrl+=", "Ctrl++"]; onActivated: canvas.zoomBy(1.25) }
    Shortcut { sequences: ["Ctrl+-"]; onActivated: canvas.zoomBy(1 / 1.25) }
    Shortcut { sequences: ["PgDown"]; enabled: !win.typing; onActivated: Data.step(1) }
    Shortcut { sequences: ["PgUp"]; enabled: !win.typing; onActivated: Data.step(-1) }

    // ------------------------------------------------------------------ dialogs
    MessageDialog { id: msg }
    TextPromptDialog { id: textPrompt }
    ConfirmPrintDialog { id: printConfirm; objectName: "printConfirm" }
    PrintInputsDialog { id: printInputs }
    ProfilesDialog { id: profilesDlg }
    CompensationDialog { id: compDlg; onVerifyRequested: win.doPrint("test:compare_comp") }
    PrintQueueDialog { id: queueDlg; objectName: "queueDlg"; onExportRequested: pdfDialog.open() }
    BatchScanDialog { id: batchScan; objectName: "batchScan" }
    BatchDialog { id: batch; objectName: "batch" }
    GoogleSheetDialog { id: googleDlg; objectName: "googleDlg" }
    DataSourcesDialog {
        id: sourcesDlg; objectName: "sourcesDlg"
        onAddExcel: { close(); excelDialog.open() }
        onAddGoogle: { close(); googleDlg.openNew() }
        onAddJson: { close(); jsonDialog.open() }
        onEditGoogle: (s) => { close(); googleDlg.openEdit(s) }
        onRenameRequested: (s) => textPrompt.openFor(qsTr("Tên bộ dữ liệu"), s.name, function(n) { Data.renameSource(s.id, n) }, qsTr("Lưu"))
    }
    FieldPickerDialog { id: fieldPicker; objectName: "fieldPicker" }
    NewTemplateDialog { id: newTpl; objectName: "newTpl"; onCreated: left.tab = 1 }
    TemplateLibraryDialog {
        id: library
        objectName: "library"
        onImportRequested: importDialog.open()
        onShareRequested: (name) => shareDlg.openFor(name)
        onGalleryRequested: { library.close(); gallery.open() }
        onExportRequested: (name) => { exportDialog.templateName = name; exportDialog.currentFile = "file:///" + name; exportDialog.open() }
        onPromptRequested: (ttl, initial, action, name) => textPrompt.openFor(ttl, initial, function(n) {
            var e = action === "rename" ? Lib.rename(name, n) : Lib.duplicate(name, n)
            library.finish(e); if (!e.length) library.select(n.toLowerCase().endsWith(".json") ? n : n + ".json") }, "OK")
    }
    GalleryDialog { id: gallery; objectName: "gallery" }
    ShareCheckDialog {
        id: shareDlg; objectName: "shareDlg"
        onExportRequested: { shareExport.currentFile = "file:///" + Lib.shareName.replace(/\.json$/i, "") + "_share.json"; shareExport.open() }
    }
    FileDialog {
        id: shareExport
        title: qsTr("Xuất bản chia sẻ")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: [qsTr("Mẫu JSON (*.json)")]
        onAccepted: { var e = Lib.exportShared(selectedFile); if (e.length) msg.show(qsTr("Xuất bản chia sẻ"), e); else shareDlg.close() }
    }
    AppDialog {
        id: existsDlg
        property string srcUrl: ""
        title: qsTr("Mẫu đã tồn tại")
        body: [ Text { text: qsTr("Thư viện đã có một mẫu trùng tên."); Layout.preferredWidth: 380; wrapMode: Text.Wrap
            font.family: Theme.fontFamily; font.pixelSize: Theme.fsBase; color: Theme.text } ]
        buttons: [
            AppButton { text: qsTr("Huỷ"); kind: "ghost"; onClicked: existsDlg.close() },
            AppButton { text: qsTr("Lưu với tên khác…"); onClicked: { existsDlg.close(); textPrompt.openFor(qsTr("Nhập với tên"), "Mau_nhap", function(n) {
                var e = Lib.importTemplate(existsDlg.srcUrl, n, false); if (e.length && e.indexOf("exists:") !== 0) msg.show(qsTr("Nhập mẫu"), e) }, qsTr("Nhập")) } },
            AppButton { text: qsTr("Thay thế"); kind: "danger"; onClicked: { existsDlg.close(); var e = Lib.importTemplate(existsDlg.srcUrl, "", true); if (e.length) msg.show(qsTr("Nhập mẫu"), e) } }
        ]
    }

    FileDialog {
        id: excelDialog
        title: qsTr("Mở tệp Excel")
        nameFilters: [qsTr("Tệp Excel (*.xlsx *.xlsm)"), qsTr("Tất cả tệp (*)")]
        onAccepted: Data.loadExcel(App.toLocalPath(selectedFile))
    }
    FileDialog {
        id: jsonDialog
        title: qsTr("Mở tệp JSON")
        nameFilters: [qsTr("Dữ liệu JSON (*.json *.jsonl)"), qsTr("Tất cả tệp (*)")]
        onAccepted: Data.loadJson(App.toLocalPath(selectedFile))
    }
    FileDialog {
        id: importDialog
        title: qsTr("Mở mẫu từ tệp")
        nameFilters: [qsTr("Mẫu JSON (*.json)"), qsTr("Tất cả tệp (*)")]
        onAccepted: { var e = Lib.importTemplate(selectedFile, "", false)
            if (e.indexOf("exists:") === 0) { existsDlg.srcUrl = selectedFile; existsDlg.open() }
            else if (e.length) { msg.show(qsTr("Mở mẫu"), e) }
            else { library.close() } }
    }
    FileDialog {
        id: exportDialog
        property string templateName: ""
        title: qsTr("Xuất mẫu")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "json"
        nameFilters: [qsTr("Mẫu JSON (*.json)")]
        onAccepted: { var e = Lib.exportTemplate(templateName, selectedFile); if (e.length) msg.show(qsTr("Xuất mẫu"), e) }
    }
    FileDialog {
        id: imageDialog
        property bool forProperty: false
        title: qsTr("Chọn ảnh / logo")
        nameFilters: [qsTr("Ảnh (*.png *.jpg *.jpeg *.bmp *.gif)"), qsTr("Tất cả tệp (*)")]
        onAccepted: { var p = App.toLocalPath(selectedFile); if (forProperty) Doc.setProp("path", p); else Doc.addImage(p) }
    }
    FileDialog {
        id: pdfDialog
        title: qsTr("Xuất tem ra PDF")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "pdf"
        nameFilters: ["PDF (*.pdf)"]
        onAccepted: { var e = Printing.exportQueuePdf(selectedFile); msg.show(qsTr("Xuất PDF"), e.length ? e : qsTr("Đã lưu ") + (I18n.language, I18n.tr(Printing.queueSummary)).split("·").pop().trim() + qsTr(" thành các trang PDF.")) }
    }

    Connections { target: App; function onErrorRaised(t, m) { msg.show(t, m) } }
    Connections { target: Updates; function onQuitRequested() { win.close() } }   // window state is saved, then the installer restarts the app
}
