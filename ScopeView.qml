pragma ComponentBehavior: Bound
// Black Hole Scope v1.1 main panel view: header (? glossary, HOLO), 4 flippable tabs
// (1 Closest, 2 Latest, 3 Supermassives, 4 Candidates), interactive Milky Way map,
// Excel-style sortable tables, plain-English detail card, and glossary overlay.
import QtQuick
import "blackholes-data.js" as BHData
import "Formatters.js" as Fmt

Item {
    id: root
    implicitWidth: 700
    implicitHeight: 800
    focus: true

    // ---- theme & settings inputs
    property color fg: "#cacccc"
    property color background: "#101315"
    property color accent: "#4cb4ff"
    property string fontFamily: "monospace"
    property bool holo: false
    property bool showNames: true
    property bool active: true
    property int page: 1                  // 1=Closest (confirmed), 2=Latest, 3=Supermassives, 4=Candidates
    property string selectedId: ""
    property bool glossaryOpen: false
    property int idleTimeoutMs: 20000

    // ---- per-page Excel-style sort state
    property var sortState: ({
        1: { key: "distance_ly", asc: true },
        2: { key: "discovery_date", asc: false },
        3: { key: "distance_ly", asc: true },
        4: { key: "distance_ly", asc: true }
    })

    // ---- signals
    signal holoToggleRequested()
    signal namesToggleRequested()
    signal closeRequested()
    signal pageChangedByUser(int pageNumber)

    // ---- aliases for harness / Panel.qml integration
    property alias galaxyMap: mapView
    // Read-only hooks for verification scripts
    readonly property alias hintLineCount: hintText.lineCount
    readonly property alias hintLineText: hintText.text
    readonly property alias tableContentY: tableView.contentY
    readonly property alias tableHeight: tableView.height

    // ---- theme-aware monochrome / holo palette (dark & light themes)
    readonly property bool isLight: (background.r * 0.299 + background.g * 0.587 + background.b * 0.114) > 0.5
    readonly property color holoInk: isLight ? "#0b6bcb" : "#4cb4ff"
    readonly property color holoBright: isLight ? "#064a8f" : "#8eeeff"
    readonly property color ink: holo ? holoInk : fg
    readonly property color brightInk: holo ? holoBright : (isLight ? Qt.darker(fg, 1.2) : Qt.lighter(fg, 1.14))
    readonly property int pad: width < 690 ? 12 : 18
    readonly property bool narrow: width < 690
    readonly property real tableW: Math.max(120, width - 2 * pad)

    // ---- base filtered lists (never modifies blackholes-data.js)
    readonly property var closestConfirmedBase: {
        var out = [];
        var src = BHData.CLOSEST || [];
        for (var i = 0; i < src.length; i++) {
            if (src[i].status === "confirmed") out.push(src[i]);
        }
        return out;
    }

    readonly property var candidatesBase: {
        var out = [];
        var src = BHData.CLOSEST || [];
        for (var i = 0; i < src.length; i++) {
            if (src[i].status === "candidate") out.push(src[i]);
        }
        return out;
    }

    readonly property var latestBase: {
        var out = [];
        var src = BHData.LATEST || [];
        for (var i = 0; i < src.length; i++) {
            if (src[i].status === "confirmed") out.push(src[i]);
        }
        return out;
    }

    readonly property var supermassiveBase: BHData.SUPERMASSIVE || []

    readonly property var activeSort: sortState[page] || { key: "distance_ly", asc: true }

    readonly property var currentRows: {
        var base = page === 1 ? closestConfirmedBase
                 : (page === 2 ? latestBase
                 : (page === 3 ? supermassiveBase : candidatesBase));
        return Fmt.sortRecords(base, activeSort.key, activeSort.asc);
    }

    readonly property var smbhRange: {
        var lo = 1e30, hi = 0;
        var src = BHData.SUPERMASSIVE || [];
        for (var i = 0; i < src.length; i++) {
            var d = src[i].horizon_diameter_km;
            if (d && d > 0) {
                if (d < lo) lo = d;
                if (d > hi) hi = d;
            }
        }
        return { min: lo < 1e29 ? lo : 1e6, max: hi > 0 ? hi : 1e10 };
    }

    readonly property int latestMergerCount: {
        var n = 0;
        for (var i = 0; i < latestBase.length; i++) if (Fmt.isMerger(latestBase[i])) n++;
        return n;
    }

    readonly property var selectedRecord: {
        var rows = currentRows;
        for (var i = 0; i < rows.length; i++) {
            if (rows[i].id === selectedId) return rows[i];
        }
        return rows.length > 0 ? rows[0] : null;
    }

    function toggleSort(colKey) {
        if (!colKey) return;
        var cur = sortState[page] || { key: "distance_ly", asc: true };
        var nextAsc = (cur.key === colKey) ? !cur.asc : (colKey === "discovery_date" ? false : true);
        var nextState = {
            1: sortState[1],
            2: sortState[2],
            3: sortState[3],
            4: sortState[4]
        };
        nextState[page] = { key: colKey, asc: nextAsc };
        sortState = nextState;
        _ensureSelection();
    }

    // Keeps the current selection if it is still on this page, otherwise selects the first row,
    // and always scrolls so the selected row is visible.
    function _ensureSelection() {
        var rows = currentRows;
        if (!rows || rows.length === 0) {
            selectedId = "";
            return;
        }
        var idx = 0;
        for (var i = 0; i < rows.length; i++) {
            if (rows[i].id === selectedId) { idx = i; break; }
        }
        selectedId = rows[idx].id;
        tableView.currentIndex = idx;
        tableView.positionViewAtIndex(idx, ListView.Contain);
    }

    function setPage(n) {
        if (n !== 1 && n !== 2 && n !== 3 && n !== 4) return;
        if (page !== n) {
            page = n;
            pageChangedByUser(n);
        }
        _ensureSelection();
        if (n === 1) mapView.wake();
    }

    function selectById(bhId) {
        var rows = currentRows;
        for (var i = 0; i < rows.length; i++) {
            if (rows[i].id === bhId) {
                selectedId = bhId;
                tableView.currentIndex = i;
                tableView.positionViewAtIndex(i, ListView.Contain);
                if (page === 1) mapView.wake();
                return;
            }
        }
    }

    function stepSelection(delta) {
        var rows = currentRows;
        if (!rows || rows.length === 0) return;
        var idx = -1;
        for (var i = 0; i < rows.length; i++) {
            if (rows[i].id === selectedId) { idx = i; break; }
        }
        var next = idx < 0 ? 0 : Math.max(0, Math.min(rows.length - 1, idx + delta));
        selectedId = rows[next].id;
        tableView.currentIndex = next;
        tableView.positionViewAtIndex(next, ListView.Contain);
        if (page === 1) mapView.wake();
    }

    // Fresh start on every open: page 1, glossary closed, default sorts, full map overview.
    function resetToStart() {
        glossaryOpen = false;
        sortState = ({
            1: { key: "distance_ly", asc: true },
            2: { key: "discovery_date", asc: false },
            3: { key: "distance_ly", asc: true },
            4: { key: "distance_ly", asc: true }
        });
        mapView.resetView();
        selectedId = "";   // reopen selects the top row, not a stale off-screen object
        setPage(1);
        tableView.positionViewAtBeginning();
        mapView.wake();
    }

    onActiveChanged: {
        if (active) resetToStart();
    }
    Component.onCompleted: _ensureSelection()

    // ---- keyboard controls
    Keys.onPressed: function(e) {
        if (e.key === Qt.Key_Question || e.text === "?" || (e.key === Qt.Key_Slash && (e.modifiers & Qt.ShiftModifier))) {
            glossaryOpen = !glossaryOpen;
            e.accepted = true;
            return;
        }
        if (glossaryOpen) {
            if (e.key === Qt.Key_Escape) {
                glossaryOpen = false;
                e.accepted = true;
            }
            return;
        }
        switch (e.key) {
        case Qt.Key_1: setPage(1); break;
        case Qt.Key_2: setPage(2); break;
        case Qt.Key_3: setPage(3); break;
        case Qt.Key_4: setPage(4); break;
        case Qt.Key_J:
            stepSelection(1); break;
        case Qt.Key_K:
            stepSelection(-1); break;
        case Qt.Key_Down:
            if (page === 1 && mapView.isTransformed) mapView.panBy(0, -32);
            else stepSelection(1);
            break;
        case Qt.Key_Up:
            if (page === 1 && mapView.isTransformed) mapView.panBy(0, 32);
            else stepSelection(-1);
            break;
        case Qt.Key_Left:
            if (page === 1 && mapView.isTransformed) mapView.panBy(32, 0);
            break;
        case Qt.Key_Right:
            if (page === 1 && mapView.isTransformed) mapView.panBy(-32, 0);
            break;
        case Qt.Key_W:
            if (page === 1 && mapView.isTransformed) mapView.panBy(0, 32);
            break;
        case Qt.Key_S:
            if (page === 1 && mapView.isTransformed) mapView.panBy(0, -32);
            break;
        case Qt.Key_A:
            if (page === 1 && mapView.isTransformed) mapView.panBy(32, 0);
            break;
        case Qt.Key_D:
            if (page === 1 && mapView.isTransformed) mapView.panBy(-32, 0);
            break;
        case Qt.Key_F:
            if (page === 1) mapView.focusSelected();
            break;
        case Qt.Key_0:
            if (page === 1) mapView.resetView();
            break;
        case Qt.Key_Plus:
        case Qt.Key_Equal:
            if (page === 1) mapView.stepZoom(1.22);
            break;
        case Qt.Key_Minus:
            if (page === 1) mapView.stepZoom(1 / 1.22);
            break;
        case Qt.Key_G:
            holo = !holo;
            holoToggleRequested();
            break;
        case Qt.Key_Space:
            showNames = !showNames;
            namesToggleRequested();
            break;
        case Qt.Key_Escape:
            closeRequested();
            break;
        default:
            return;
        }
        e.accepted = true;
    }

    // ---- Background fill
    Rectangle {
        anchors.fill: parent
        color: root.background
    }

    // ---- Header (uncluttered: title left, ? glossary + HOLO right; no snapshot text)
    Item {
        id: header
        anchors {
            left: parent.left; right: parent.right; top: parent.top
            leftMargin: root.pad; rightMargin: root.pad; topMargin: 14
        }
        height: 26

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.narrow ? "BH SCOPE" : "BLACK HOLE SCOPE"
            color: root.brightInk
            font { family: root.fontFamily; pixelSize: root.narrow ? 16 : 19; bold: true; letterSpacing: 2.0 }
        }

        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 8

            // ? Glossary button
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 22
                radius: 11
                color: root.glossaryOpen ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.16) : "transparent"
                border.width: 1
                border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.glossaryOpen ? 0.78 : 0.36)

                Text {
                    anchors.centerIn: parent
                    text: "?"
                    color: root.glossaryOpen ? root.brightInk : root.ink
                    opacity: root.glossaryOpen ? 1.0 : 0.80
                    font { family: root.fontFamily; pixelSize: 12; bold: true }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.glossaryOpen = !root.glossaryOpen;
                        root.forceActiveFocus();
                    }
                }
            }

            // HOLO toggle button
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: holoBtnText.implicitWidth + 16
                height: 22
                radius: 11
                color: root.holo ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.15) : "transparent"
                border.width: 1
                border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.78 : 0.36)

                Text {
                    id: holoBtnText
                    anchors.centerIn: parent
                    text: "HOLO"
                    color: root.holo ? root.brightInk : root.ink
                    opacity: root.holo ? 1.0 : 0.78
                    font { family: root.fontFamily; pixelSize: 11; bold: root.holo; letterSpacing: 0.9 }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.holo = !root.holo;
                        root.holoToggleRequested();
                        root.forceActiveFocus();
                    }
                }
            }
        }
    }

    // ---- 4 Page Tabs (1 Closest · 2 Latest · 3 Supermassives · 4 Candidates)
    Row {
        id: tabBar
        anchors {
            left: parent.left; right: parent.right; top: header.bottom
            leftMargin: root.pad; rightMargin: root.pad; topMargin: 10
        }
        height: 26
        spacing: root.narrow ? 5 : 8

        Repeater {
            model: [
                { num: 1, label: "1 Closest",       shortLabel: "1 Closest" },
                { num: 2, label: "2 Latest",        shortLabel: "2 Latest" },
                { num: 3, label: "3 Supermassives", shortLabel: "3 SMBH" },
                { num: 4, label: "4 Candidates",    shortLabel: "4 Cand" }
            ]
            delegate: Rectangle {
                id: tabItem
                required property var modelData
                readonly property bool isCur: root.page === modelData.num
                width: tabLabel.implicitWidth + (root.narrow ? 12 : 16)
                height: 24
                radius: 4
                color: tabItem.isCur ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.13) : "transparent"
                border.width: 1
                border.color: tabItem.isCur ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.58)
                                            : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.18)

                Text {
                    id: tabLabel
                    anchors.centerIn: parent
                    text: root.narrow ? tabItem.modelData.shortLabel : tabItem.modelData.label
                    color: tabItem.isCur ? root.brightInk : root.ink
                    opacity: tabItem.isCur ? 1.0 : 0.68
                    font { family: root.fontFamily; pixelSize: root.narrow ? 11 : 12; bold: tabItem.isCur; letterSpacing: 0.3 }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.setPage(tabItem.modelData.num);
                        root.forceActiveFocus();
                    }
                }
            }
        }
    }

    // ---- Top Visual Area: Page 1 shows GalaxyMap; Pages 2, 3, 4 show compact header strip
    Item {
        id: topArea
        anchors {
            left: parent.left; right: parent.right; top: tabBar.bottom
            leftMargin: root.pad; rightMargin: root.pad; topMargin: 8
        }
        height: root.page === 1 ? (root.narrow ? 230 : 300) : 48

        GalaxyMap {
            id: mapView
            anchors.fill: parent
            visible: root.page === 1
            records: root.closestConfirmedBase
            selectedId: root.selectedId
            ink: root.ink
            brightInk: root.brightInk
            background: root.background
            fontFamily: root.fontFamily
            holo: root.holo
            showNames: root.showNames
            active: root.active && root.page === 1
            idleTimeoutMs: root.idleTimeoutMs
            onSelectRequested: function(bhId) {
                root.selectById(bhId);
                root.forceActiveFocus();
            }
        }

        // Compact header for Pages 2, 3, 4
        Rectangle {
            anchors.fill: parent
            visible: root.page !== 1
            radius: 4
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.04)
            border.width: 1
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.16)

            Column {
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
                spacing: 3
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.page === 2 ? "LATEST DISCOVERIES · NEWEST FIRST"
                        : (root.page === 3 ? "NEAREST SUPERMASSIVE BLACK HOLES"
                        : "UNCONFIRMED CANDIDATE BLACK HOLES")
                    color: root.brightInk
                    font { family: root.fontFamily; pixelSize: 12; bold: true; letterSpacing: 0.7 }
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: root.page === 2
                        ? (root.latestBase.length + " records · " + root.latestMergerCount + " gravitational-wave mergers · click any column to sort")
                        : (root.page === 3
                            ? (root.supermassiveBase.length + " galaxies · log-scale event-horizon diameter bars (assuming no spin)")
                            : (root.candidatesBase.length + " unconfirmed X-ray binary candidates awaiting mass confirmation"))
                    color: root.ink
                    opacity: 0.75
                    font { family: root.fontFamily; pixelSize: 11 }
                }
            }
        }
    }

    // ---- Separator
    Rectangle {
        id: sep
        anchors {
            left: parent.left; right: parent.right; top: topArea.bottom
            leftMargin: root.pad; rightMargin: root.pad; topMargin: 8
        }
        height: 1
        color: root.ink
        opacity: 0.18
    }

    // ---- Column definitions per page (with Excel-style sort keys & comfortable widths)
    readonly property real innerW: Math.max(120, root.tableW - 12)
    readonly property var p1Cols: root.narrow
        ? [innerW * 0.42, innerW * 0.22, innerW * 0.18, innerW * 0.18, 0, 0, 0]
        : [innerW * 0.25, innerW * 0.14, innerW * 0.11, innerW * 0.125, innerW * 0.145, innerW * 0.15, innerW * 0.08]
    readonly property var p2Cols: root.narrow
        ? [innerW * 0.37, innerW * 0.23, innerW * 0.22, innerW * 0.18, 0, 0]
        : [innerW * 0.25, innerW * 0.15, innerW * 0.16, innerW * 0.11, innerW * 0.11, innerW * 0.22]
    readonly property var p3Cols: root.narrow
        ? [innerW * 0.36, 0, innerW * 0.21, innerW * 0.21, innerW * 0.22]
        : [innerW * 0.20, innerW * 0.225, innerW * 0.135, innerW * 0.22, innerW * 0.22]
    readonly property var p4Cols: root.narrow
        ? [innerW * 0.46, innerW * 0.28, innerW * 0.12, innerW * 0.14, 0, 0, 0]
        : [innerW * 0.30, innerW * 0.15, innerW * 0.09, innerW * 0.09, innerW * 0.14, innerW * 0.15, innerW * 0.08]

    readonly property var activeCols: root.page === 1 ? p1Cols : (root.page === 2 ? p2Cols : (root.page === 3 ? p3Cols : p4Cols))
    readonly property var activeHeaders: (root.page === 1 || root.page === 4)
        ? ["NAME", "DIST", "MASS", "HORIZON", "TYPE", "CONST", "YEAR"]
        : (root.page === 2
            ? ["NAME", "DISCOVERED", "DIST", "MASS", "HORIZON", "FOUND BY"]
            : ["NAME", "HOST GALAXY", "DIST", "MASS", "HORIZON"])
    readonly property var activeSortKeys: (root.page === 1 || root.page === 4)
        ? ["name", "distance_ly", "mass_msun", "horizon_diameter_km", "type", "constellation", "discovery_year"]
        : (root.page === 2
            ? ["name", "discovery_date", "distance_ly", "mass_msun", "horizon_diameter_km", "found_by"]
            : ["name", "host", "distance_ly", "mass_msun", "horizon_diameter_km"])

    function _isLeftAligned(colIdx) {
        if (colIdx === 0) return true;
        if (root.page === 3 && colIdx === 1) return true;
        if ((root.page === 1 || root.page === 4) && (colIdx === 4 || colIdx === 5)) return true;
        if (root.page === 2 && colIdx === 5) return true;
        return false;
    }

    // ---- Clickable Excel-Style Sortable Table Header Row
    Row {
        id: tableHead
        anchors {
            left: parent.left; right: parent.right; top: sep.bottom
            leftMargin: root.pad + 6; rightMargin: root.pad + 6; topMargin: 7
        }
        height: 20

        Repeater {
            model: root.activeHeaders.length
            delegate: Item {
                id: hdrCell
                required property int index
                // Guarded: while switching pages the Repeater briefly keeps delegates whose
                // index is past the end of the new page's arrays (avoids [undefined] warnings).
                readonly property bool inRange: index < root.activeSortKeys.length && index < root.activeCols.length && index < root.activeHeaders.length
                readonly property string colKey: inRange ? root.activeSortKeys[index] : ""
                readonly property bool isSorted: inRange && root.activeSort.key === colKey
                width: index < root.activeCols.length ? root.activeCols[index] : 0
                visible: width > 0
                height: parent.height

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: root._isLeftAligned(hdrCell.index) ? Text.AlignLeft : Text.AlignRight
                    leftPadding: (hdrCell.index > 0 && root._isLeftAligned(hdrCell.index)) ? (hdrCell.index === 4 || (root.page === 2 && hdrCell.index === 5) ? 12 : 8) : 0
                    rightPadding: (root.page === 2 && hdrCell.index === 1) ? 8 : 0
                    text: (hdrCell.inRange ? root.activeHeaders[hdrCell.index] : "") + (hdrCell.isSorted ? (root.activeSort.asc ? " ▲" : " ▼") : "")
                    elide: Text.ElideRight
                    color: hdrCell.isSorted ? root.brightInk : root.ink
                    opacity: hdrCell.isSorted ? 0.95 : 0.60
                    font { family: root.fontFamily; pixelSize: root.narrow ? 10 : 11; bold: hdrCell.isSorted; letterSpacing: 0.5 }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.toggleSort(hdrCell.colKey);
                        root.forceActiveFocus();
                    }
                }
            }
        }
    }

    // ---- Scrollable ListView Table
    ListView {
        id: tableView
        anchors {
            left: parent.left; right: parent.right; top: tableHead.bottom; bottom: detailCard.top
            leftMargin: root.pad; rightMargin: root.pad; topMargin: 4; bottomMargin: 8
        }
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.currentRows

        delegate: Item {
            id: rowItem
            required property var modelData
            required property int index
            readonly property bool isSel: modelData.id === root.selectedId
            readonly property bool isMergerRow: root.page === 2 && Fmt.isMerger(modelData)
            readonly property bool isUnplotted: (root.page === 1 || root.page === 4) && !modelData.plotted
            width: tableView.width
            height: root.page === 3 ? (root.narrow ? 32 : 34) : (root.narrow ? 24 : 26)

            // Selected row highlight
            Rectangle {
                anchors.fill: parent
                radius: 4
                visible: rowItem.isSel
                color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.14 : 0.10)
            }

            Row {
                id: cellRow
                anchors {
                    left: parent.left; right: parent.right; top: parent.top
                    leftMargin: 6; rightMargin: 6; topMargin: root.page === 3 ? 3 : 0
                }
                height: root.page === 3 ? 20 : parent.height

                // Col 0: Name
                Item {
                    width: root.activeCols[0]
                    height: parent.height
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 4
                        elide: Text.ElideRight
                        text: {
                            var nm = Fmt.dash(rowItem.modelData.name);
                            if (rowItem.isMergerRow && root.narrow) return nm + " [M]";
                            if (rowItem.isUnplotted && root.page === 1) return nm + " *";
                            return nm;
                        }
                        color: rowItem.isSel ? root.brightInk : root.ink
                        opacity: rowItem.isSel ? 1.0 : 0.94
                        font { family: root.fontFamily; pixelSize: (root.narrow || root.page === 3) ? 12 : 13; bold: rowItem.isSel }
                    }
                }

                // Col 1
                Text {
                    width: root.activeCols[1]
                    visible: width > 0
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: root.page === 3 ? Text.AlignLeft : Text.AlignRight
                    leftPadding: root.page === 3 ? 8 : 6
                    rightPadding: root.page === 2 ? 8 : 0
                    elide: Text.ElideRight
                    text: (root.page === 1 || root.page === 4)
                        ? Fmt.dash(rowItem.modelData.distance_display)
                        : (root.page === 2 ? Fmt.dash(rowItem.modelData.discovery_date) : Fmt.shortHost(rowItem.modelData.host))
                    color: rowItem.isSel ? root.brightInk : root.ink
                    opacity: rowItem.isSel ? 1.0 : 0.85
                    font { family: root.fontFamily; pixelSize: (root.narrow || root.page === 3) ? 12 : 13 }
                }

                // Col 2
                Text {
                    width: root.activeCols[2]
                    visible: width > 0
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignRight
                    leftPadding: 6
                    elide: Text.ElideRight
                    text: (root.page === 1 || root.page === 4)
                        ? Fmt.compactBig(rowItem.modelData.mass_display)
                        : Fmt.dash(rowItem.modelData.distance_display)
                    color: rowItem.isSel ? root.brightInk : root.ink
                    opacity: rowItem.isSel ? 1.0 : 0.85
                    font { family: root.fontFamily; pixelSize: (root.narrow || root.page === 3) ? 12 : 13 }
                }

                // Col 3
                Text {
                    width: root.activeCols[3]
                    visible: width > 0
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignRight
                    leftPadding: 6
                    elide: Text.ElideRight
                    text: (root.page === 1 || root.page === 4)
                        ? Fmt.compactBig(rowItem.modelData.horizon_diameter_display)
                        : (root.page === 3 && root.narrow ? Fmt.compactBig(rowItem.modelData.mass_display) : Fmt.dash(rowItem.modelData.mass_display))
                    color: rowItem.isSel ? root.brightInk : root.ink
                    opacity: rowItem.isSel ? 1.0 : 0.82
                    font { family: root.fontFamily; pixelSize: (root.narrow || root.page === 3) ? 12 : 13 }
                }

                // Col 4
                Text {
                    width: root.activeCols[4]
                    visible: width > 0
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: (root.page === 1 || root.page === 4) ? Text.AlignLeft : Text.AlignRight
                    leftPadding: (root.page === 1 || root.page === 4) ? 12 : 0
                    elide: Text.ElideRight
                    text: (root.page === 1 || root.page === 4)
                        ? Fmt.shortType(rowItem.modelData, width < 106 && rowItem.modelData.type === "Sgr A*")
                        : (root.page === 3 && root.narrow ? Fmt.compactBig(rowItem.modelData.horizon_diameter_display) : Fmt.dash(rowItem.modelData.horizon_diameter_display))
                    color: rowItem.isSel ? root.brightInk : root.ink
                    opacity: rowItem.isSel ? 1.0 : 0.76
                    font { family: root.fontFamily; pixelSize: 12 }
                }

                // Col 5 (Pages 1 & 4: constellation; Page 2: found by)
                Text {
                    width: root.activeCols.length > 5 ? root.activeCols[5] : 0
                    visible: width > 0
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignLeft
                    leftPadding: root.page === 2 ? 12 : 8
                    elide: Text.ElideRight
                    text: (root.page === 1 || root.page === 4)
                        ? Fmt.constellationLabel(rowItem.modelData.constellation, width, 12)
                        : (root.page === 2 ? Fmt.shortFoundBy(rowItem.modelData) : "")
                    color: rowItem.isSel ? root.brightInk : root.ink
                    opacity: rowItem.isSel ? 1.0 : 0.74
                    font { family: root.fontFamily; pixelSize: 12 }
                }

                // Col 6 (Pages 1 & 4: discovery year)
                Text {
                    width: root.activeCols.length > 6 ? root.activeCols[6] : 0
                    visible: width > 0
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                    text: (root.page === 1 || root.page === 4) ? Fmt.dash(rowItem.modelData.discovery_year) : ""
                    color: rowItem.isSel ? root.brightInk : root.ink
                    opacity: rowItem.isSel ? 1.0 : 0.72
                    font { family: root.fontFamily; pixelSize: 12 }
                }
            }

            // Page 3 minimalist log-scale horizon diameter bar per row
            Item {
                visible: root.page === 3
                anchors {
                    left: parent.left; right: parent.right; bottom: parent.bottom
                    leftMargin: 6; rightMargin: 6; bottomMargin: 4
                }
                height: 4

                Rectangle {
                    anchors.fill: parent
                    radius: 2
                    color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.11)
                }
                Rectangle {
                    height: parent.height
                    radius: 2
                    width: Math.max(4, parent.width * Fmt.logHorizonFraction(
                        rowItem.modelData.horizon_diameter_km,
                        root.smbhRange.min,
                        root.smbhRange.max
                    ))
                    color: rowItem.isSel ? root.brightInk : root.ink
                    opacity: rowItem.isSel ? 0.92 : 0.48
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.selectById(rowItem.modelData.id);
                    root.forceActiveFocus();
                }
                onDoubleClicked: {
                    root.selectById(rowItem.modelData.id);
                    if (root.page === 1 && rowItem.modelData.plotted) {
                        mapView.focusSelected();
                    }
                    root.forceActiveFocus();
                }
            }
        }
    }

    // ---- Detail Card (clean plain-English source, zero "src:" or raw table strings)
    Rectangle {
        id: detailCard
        anchors {
            left: parent.left; right: parent.right; bottom: hintText.top
            leftMargin: root.pad; rightMargin: root.pad; bottomMargin: 10
        }
        height: root.narrow ? 82 : 76
        radius: 5
        color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.065 : 0.045)
        border.width: 1
        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.36 : 0.22)

        Column {
            anchors {
                left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter
                leftMargin: 12; rightMargin: 12
            }
            spacing: 4

            // Line 1: Name · status · type · constellation/host
            Text {
                width: parent.width
                elide: Text.ElideRight
                color: root.brightInk
                font { family: root.fontFamily; pixelSize: 12; bold: true }
                text: {
                    var r = root.selectedRecord;
                    if (!r) return "No object selected";
                    var parts = [r.name];
                    if (r.status) parts.push(r.status);
                    if (Fmt.isMerger(r)) parts.push("merger" + (r.catalog ? " (" + r.catalog + ")" : ""));
                    else if (r.type) parts.push(Fmt.shortType(r, false));
                    if (r.host && r.host !== "Milky Way") parts.push(r.host);
                    else if (r.constellation) parts.push(r.constellation);
                    if (root.page === 1 && !r.plotted) parts.push("distance limit (not plotted on map)");
                    else if (root.page === 4 && !r.plotted) parts.push("distance limit");
                    return parts.join(" · ");
                }
            }

            // Line 2: Method / instrument + uncertainties
            Text {
                width: parent.width
                elide: Text.ElideRight
                color: root.ink
                opacity: 0.88
                font { family: root.fontFamily; pixelSize: 11 }
                text: {
                    var r = root.selectedRecord;
                    if (!r) return "";
                    var parts = [];
                    if (r.method) parts.push(r.method);
                    var du = Fmt.formatDistanceUncertainty(r);
                    var mu = Fmt.formatMassUncertainty(r);
                    if (du) parts.push("dist " + du);
                    if (mu) parts.push("mass " + mu);
                    if (r.distance_note === "limit") parts.push("distance limit");
                    return parts.join(" · ");
                }
            }

            // Line 3: Clean plain-English source (zero "src:" prefix or raw catalog notations)
            Text {
                width: parent.width
                elide: Text.ElideRight
                color: root.ink
                opacity: 0.68
                font { family: root.fontFamily; pixelSize: 11 }
                text: root.selectedRecord ? Fmt.plainSource(root.selectedRecord.source_title) : ""
            }
        }
    }

    // ---- Hint Line (aligned with real active v1.1 controls)
    Text {
        id: hintText
        anchors {
            horizontalCenter: parent.horizontalCenter
            bottom: parent.bottom
            bottomMargin: 12
        }
        width: parent.width - 2 * root.pad
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.NoWrap
        color: root.ink
        opacity: 0.72
        font { family: root.fontFamily; pixelSize: 11; letterSpacing: 0.2 }
        text: root.page === 1
            ? (root.narrow
                ? "1–4 page · j/k sel · drag/wheel map · 0 reset · g holo · ?"
                : "1–4 page · j/k select · drag/wheel map · f focus · 0 reset · g holo · ? · esc")
            : (root.narrow
                ? "1–4 page · j/k sel · click header sort · g holo · ?"
                : "1–4 page · j/k select · click header sort · g holo · ? glossary · esc close")
    }

    // ---- Built-in Unit & Term Glossary Overlay (?)
    Rectangle {
        id: glossaryOverlay
        anchors.fill: parent
        z: 150
        visible: root.glossaryOpen
        color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.86)

        MouseArea {
            anchors.fill: parent
            onClicked: {
                root.glossaryOpen = false;
                root.forceActiveFocus();
            }
        }

        Rectangle {
            id: glossaryCard
            objectName: "glossaryCard"
            anchors.centerIn: parent
            width: Math.min(root.width - 2 * root.pad, 560)
            height: glossaryCol.implicitHeight + 36
            radius: 8
            color: root.background
            border.width: 1
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.55 : 0.34)

            // Block backdrop click-through inside card
            MouseArea { anchors.fill: parent }

            Column {
                id: glossaryCol
                anchors {
                    left: parent.left; right: parent.right; top: parent.top
                    leftMargin: 18; rightMargin: 18; topMargin: 16
                }
                spacing: 12

                Item {
                    width: parent.width
                    height: 24
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "GLOSSARY · UNITS & TERMS"
                        color: root.brightInk
                        font { family: root.fontFamily; pixelSize: 13; bold: true; letterSpacing: 1.2 }
                    }
                    Rectangle {
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                        width: closeLbl.implicitWidth + 14; height: 22; radius: 4
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.35)
                        Text {
                            id: closeLbl; anchors.centerIn: parent
                            text: "Close"
                            color: root.ink
                            font { family: root.fontFamily; pixelSize: 11 }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.glossaryOpen = false;
                                root.forceActiveFocus();
                            }
                        }
                    }
                }

                Rectangle {
                    width: parent.width; height: 1
                    color: root.ink; opacity: 0.18
                }

                Repeater {
                    model: Fmt.GLOSSARY_ITEMS
                    delegate: Row {
                        id: glossRow
                        required property var modelData
                        width: glossaryCol.width
                        spacing: 12

                        Text {
                            width: root.narrow ? 96 : 118
                            text: glossRow.modelData.term
                            color: root.brightInk
                            font { family: root.fontFamily; pixelSize: 12; bold: true }
                        }
                        Text {
                            width: parent.width - (root.narrow ? 108 : 130)
                            text: glossRow.modelData.desc
                            wrapMode: Text.WordWrap
                            color: root.ink
                            opacity: 0.88
                            font { family: root.fontFamily; pixelSize: 12 }
                        }
                    }
                }

                // ---- v1.1.2: data sources & updates (below the 8 glossary terms)
                Rectangle {
                    id: sourcesDivider
                    objectName: "glossarySourcesDivider"
                    width: parent.width; height: 1
                    color: root.ink; opacity: 0.18
                }

                Text {
                    objectName: "glossarySourcesTitle"
                    width: parent.width
                    text: "DATA SOURCES & UPDATES"
                    color: root.brightInk
                    font { family: root.fontFamily; pixelSize: 11; bold: true; letterSpacing: 1.2 }
                }

                Repeater {
                    model: Fmt.DATA_SOURCES_INFO
                    delegate: Row {
                        id: srcRow
                        required property var modelData
                        width: glossaryCol.width
                        spacing: 12

                        Text {
                            width: root.narrow ? 96 : 118
                            text: srcRow.modelData.term
                            color: root.brightInk
                            font { family: root.fontFamily; pixelSize: 11; bold: true }
                        }
                        Text {
                            objectName: "glossarySourcesDesc"
                            width: parent.width - (root.narrow ? 108 : 130)
                            text: srcRow.modelData.desc
                            wrapMode: Text.WordWrap
                            color: root.ink
                            opacity: 0.88
                            font { family: root.fontFamily; pixelSize: 11 }
                        }
                    }
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignRight
                    text: "Press ? or Esc to close"
                    color: root.ink; opacity: 0.55
                    font { family: root.fontFamily; pixelSize: 10 }
                }
            }
        }
    }

    // ---- Holo scanlines overlay (static, painted once on size/holo change, never animated)
    Canvas {
        id: scanlines
        objectName: "scanlines"
        anchors.fill: parent
        z: 100
        visible: root.holo
        enabled: false
        renderStrategy: Canvas.Cooperative
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        Connections {
            target: root
            function onInkChanged() { scanlines.requestPaint() }
            function onHoloChanged() { scanlines.requestPaint() }
        }
        onPaint: {
            var c = getContext("2d");
            c.reset();
            if (!root.holo) return;
            c.fillStyle = root.ink;
            c.globalAlpha = root.isLight ? 0.035 : 0.045;
            for (var y = 1; y < height; y += 3) {
                c.fillRect(0, y, width, 1);
            }
        }
    }
}
