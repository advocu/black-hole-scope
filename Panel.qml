// Black Hole Scope bar-widget entry point (v1.1.2). Structure mirrors Solar Scope 1.1.0's
// Panel.qml (qs.Ui Panel root + bar button + KeyboardPanel + IpcHandler), plus a
// qs.Ui PanelKeyCatcher around ScopeView.qml.
//
// Keys: ScopeView.qml owns the whole v1.1 key map (1-4 pages, j/k and Up/Down selection,
// arrows/WASD pan, f focus, 0 reset, +/- zoom, g holo, Space names, ? glossary, and Esc =
// close the glossary first if it is open, otherwise close the panel). Omarchy's
// PanelKeyCatcher runs with Keys.priority = Keys.BeforeItem and swallows Esc, j/k,
// Up/Down, Left/Right, h/l and Space before a child can see them, and it reports j and
// Down (k and Up) as the same moveRequested signal, so it cannot tell "Down = select next"
// from "Down = pan the zoomed map". The catcher is therefore kept blocked while the panel
// is open, which makes it pass every key on untouched to the focused ScopeView. The
// handlers below only run as a fallback if something un-blocks the catcher.
//
// Snapshot-only v1.1: all data comes from the bundled blackholes-data.js. No network,
// no subprocess, no cache files; the only writes are this widget's own plugin settings.
// Colours: bar.foreground -> Commons.Color.foreground (current Omarchy theme).
// UNTESTED against a live Omarchy shell (not available on the build box).
import QtQuick
import Quickshell.Wayland
import Quickshell.Io
import qs.Commons as Commons
import qs.Ui
import "." as Local
import "blackholes-data.js" as BHData

Panel {
    id: root
    moduleName: "blackholescope"
    ipcTarget: "blackholescope"
    manageIpc: false

    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight

    // Same click contract as Solar Scope: the bar slot calls triggerPress(button).
    function triggerPress(b) { if (b === Qt.LeftButton) root.toggle() }

    readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
    readonly property string fontFamily: bar ? bar.fontFamily : Commons.Style.font.family

    // ---- settings (manifest barWidget.defaults / schema: showNames, hologram)
    function _bool(v, fallback) {
        if (v === true || v === false) return v
        var s = String(v).trim().toLowerCase()
        if (["true", "1", "on", "yes"].indexOf(s) >= 0) return true
        if (["false", "0", "off", "no"].indexOf(s) >= 0) return false
        return fallback
    }
    readonly property bool settingNames: _bool(setting("showNames", true), true)
    readonly property bool settingHolo: _bool(setting("hologram", false), false)

    // Live values shown by the view. They start from the settings; Space / G (or IPC)
    // change them and save the change to this widget's plugin settings.
    property bool showNames: settingNames
    property bool holo: settingHolo
    onSettingNamesChanged: showNames = settingNames
    onSettingHoloChanged: holo = settingHolo

    // Written back to this widget's shell.json entry (pattern from Omarchy's elsewhen panel).
    // A leftover "showCandidates" from v1.0 settings is dropped: candidates have their own
    // "4 Candidates" tab in v1.1.
    function persistSettings(values) {
        var entry = { id: root.moduleName }
        for (var existing in root.settings) if (existing !== "id" && existing !== "showCandidates") entry[existing] = root.settings[existing]
        for (var key in values) {
            if (values[key] === undefined) delete entry[key]
            else entry[key] = values[key]
        }
        root.settings = entry
        if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
            root.bar.shell.updateEntryInline(root.moduleName, entry)
    }

    readonly property var scope: panelContent.scope

    // The panel is the single owner of holo / showNames. ScopeView's G / HOLO button and
    // Space flip the view's own copy first (which drops a plain binding) and then ask the
    // panel through holoToggleRequested / namesToggleRequested. The panel takes the view's
    // new value, saves it, and re-binds the view to the panel's value.
    function _bindView() {
        var s = root.scope
        if (!s) return
        s.holo = Qt.binding(function() { return root.holo })
        s.showNames = Qt.binding(function() { return root.showNames })
    }
    function _onViewToggle() {
        var s = root.scope
        if (!s) return
        if (s.holo !== root.holo) root.setHolo(s.holo)
        if (s.showNames !== root.showNames) root.setNames(s.showNames)
        root._bindView()
    }
    function setHolo(on) { if (on !== root.holo) { root.holo = on; root.persistSettings({ hologram: on }) } }
    function setNames(on) { if (on !== root.showNames) { root.showNames = on; root.persistSettings({ showNames: on }) } }

    // Always open fresh: page 1, glossary closed, default sorts, full map overview.
    // ScopeView.resetToStart() does all of that (and ScopeView also calls it when its
    // "active" turns true); calling it here keeps it true even if the view was not reloaded.
    onOpenedChanged: if (opened) root.resetToStart()
    function resetToStart() {
        if (root.scope) root.scope.resetToStart()
    }

    function select(id) {
        var s = root.scope
        if (!s) return false
        s.selectById(String(id))
        return s.selectedId === String(id)
    }

    IpcHandler {
        target: root.ipcTarget
        function open(): void { root.open() }
        function close(): void { if (root.scope) root.scope.glossaryOpen = false; root.close() }
        function toggle(): void { root.toggle() }
        // Pages 1 Closest, 2 Latest, 3 Supermassives, 4 Candidates. Anything else is rejected.
        function setPage(n: string): string {
            if (!root.scope) return "no view"
            var p = parseInt(String(n).trim(), 10)
            if (!(p === 1 || p === 2 || p === 3 || p === 4) || String(n).trim() !== String(p))
                return "invalid page: " + n + " (use 1, 2, 3 or 4)"
            if (!root.opened) root.open()
            root.scope.setPage(p)
            return String(root.scope.page)
        }
        function select(id: string): string { return root.select(id) ? root.scope.selectedId : "not found on this page: " + id }
        // Snapshot-only: nothing to download. Reports the bundled snapshot.
        function refresh(): string { return "snapshot-only: bundled " + root.snapshotText }
        // Strict: only true / false / "true" / "false" / "1" / "0". Anything else is an error
        // and changes nothing.
        function setHolo(on: string): string {
            var v = root._ipcBool(on)
            if (v === null) return root._badBool("holo", on)
            root.setHolo(v); return root.holo ? "holo" : "plain"
        }
        function setNames(on: string): string {
            var v = root._ipcBool(on)
            if (v === null) return root._badBool("names", on)
            root.setNames(v); return String(root.showNames)
        }
        function status(): string {
            var s = root.scope
            return JSON.stringify({ opened: root.opened, page: s ? s.page : 1, selectedId: s ? s.selectedId : "",
                glossaryOpen: s ? s.glossaryOpen : false,
                holo: root.holo, showNames: root.showNames,
                snapshot: root.snapshotText, network: "none (snapshot-only)" })
        }
    }
    function _ipcBool(s) {
        if (s === true || s === false) return s
        var t = String(s).trim().toLowerCase()
        if (t === "true" || t === "1") return true
        if (t === "false" || t === "0") return false
        return null
    }
    function _badBool(what, s) { return "invalid " + what + " value: " + JSON.stringify(String(s)) + " (use true, false, 1 or 0)" }
    readonly property string snapshotText: "snapshot " + BHData.SNAPSHOT_DATE

    // Full bar height, like Omarchy's own bar widgets (Ui/WidgetButton.qml: bar ? bar.barSize : Style.bar.sizeHorizontal).
    // The bar's GridLayout top-aligns plugin slots, so a slot shorter than the bar (the old statusSlot = 21 px)
    // put the icon above the bar's centre line.
    readonly property int barThickness: root.bar ? root.bar.barSize : Commons.Style.bar.sizeHorizontal

    // Icon-only Gargantua Disc bar mark (BarWidget.qml draws no text). It fills the slot and
    // scales with the slot, so it is drawn at ~85% of the bar thickness and centred in the bar.
    Item {
        id: button
        anchors.fill: parent
        implicitWidth: Math.max(root.barThickness, pill.implicitWidth + 8)
        implicitHeight: root.barThickness
        Local.BarWidget {
            id: pill
            anchors.fill: parent
            foreground: root.foreground
            fontFamily: root.fontFamily
            onPressed: function(b) { if (b === Qt.LeftButton) root.toggle() }
        }
    }

    KeyboardPanel {
        id: panel
        WlrLayershell.namespace: "io.github.advocu.black-hole-scope"
        anchorItem: button
        owner: root
        bar: root.bar
        open: root.opened
        focusTarget: panelContent.scope
        // v1.1 comfortable layout: ScopeView.qml implicitWidth/implicitHeight = 700 x 800.
        contentWidth: panel.fittedContentWidth(Commons.Style.space(700))
        contentHeight: panel.fittedContentHeight(Commons.Style.space(800), Commons.Style.space(800))

        Item {
            id: panelContent
            property alias scope: keyCatcher.scope
            anchors.fill: parent

            PanelKeyCatcher {
                id: keyCatcher
                property alias scope: body
                anchors.fill: parent
                // Pass every key to ScopeView untouched (see header comment).
                blocked: true

                // ---- fallback handlers (only reached if the catcher is not blocked)
                onCloseRequested: { if (body.glossaryOpen) body.glossaryOpen = false; else root.close() }
                onMoveRequested: function(dx, dy) {
                    if (body.glossaryOpen) return
                    if (dy !== 0) {
                        if (body.page === 1 && body.galaxyMap.isTransformed) body.galaxyMap.panBy(0, dy > 0 ? -32 : 32)
                        else body.stepSelection(dy > 0 ? 1 : -1)
                    } else if (dx !== 0 && body.page === 1 && body.galaxyMap.isTransformed) {
                        body.galaxyMap.panBy(dx > 0 ? -32 : 32, 0)
                    }
                }
                onActivateRequested: function(modifiers) { if (!body.glossaryOpen) root.setNames(!root.showNames) }

                Local.ScopeView {
                    id: body
                    anchors.fill: parent
                    fg: root.foreground
                    background: (Commons.Color.popups && Commons.Color.popups.background) || Commons.Color.background
                    fontFamily: root.fontFamily
                    active: root.opened
                    holo: root.holo
                    showNames: root.showNames
                    onHoloToggleRequested: root._onViewToggle()
                    onNamesToggleRequested: root._onViewToggle()
                    onCloseRequested: root.close()
                    Component.onCompleted: { root._bindView(); if (root.opened) root.resetToStart() }
                }
            }
        }
    }
}
