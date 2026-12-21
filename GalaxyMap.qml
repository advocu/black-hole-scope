pragma ComponentBehavior: Bound
// Top-down vector Milky Way schematic for Black Hole Scope v1.1 (Page 1, confirmed-only).
// Uses QtQuick.Shapes (zero per-frame Canvas repaints). Supports drag-pan, zoom-to-cursor,
// focus on selected BH / Sun, and reset view (0).
import QtQuick
import QtQuick.Shapes
import "blackholes-data.js" as BHData
import "Formatters.js" as Fmt

Item {
    id: root
    clip: true

    // ---- inputs
    property var records: []
    property string selectedId: ""
    property color ink: "#cacccc"
    property color brightInk: "#e4e6e6"
    property color background: "#101315"
    property string fontFamily: "monospace"
    property bool holo: false
    property bool showNames: true
    property bool active: true
    property real zoom: 1.0
    property real panX: 0.0
    property real panY: 0.0
    property int idleTimeoutMs: 20000
    // Verification only: when true, placedMarkers / placedLabels are kept up to date.
    // Off in production so drag / wheel never allocate telemetry objects.
    property bool telemetryEnabled: false

    // ---- outputs
    signal selectRequested(string bhId)
    signal interacted()

    // ---- geometry & projection
    readonly property real r0Ly: BHData.CONSTANTS.r0_ly
    readonly property real discRadiusLy: 50000.0
    readonly property real baseScale: Math.max(1e-6, Math.min(width, height) * 0.435 / discRadiusLy)
    readonly property real scale: baseScale * zoom
    readonly property real cx: width / 2 + panX
    readonly property real cy: height / 2 + panY
    readonly property bool isTransformed: Math.abs(zoom - 1.0) > 0.02 || Math.abs(panX) > 1.5 || Math.abs(panY) > 1.5

    readonly property var sunPos: Fmt.projectGalactic(-r0Ly, 0, cx, cy, scale, 0)
    readonly property real sunPx: sunPos.x
    readonly property real sunPy: sunPos.y

    // Confirmed plotted galactic black holes only (Page 1 stays crisp & uncluttered)
    readonly property var plottedRecords: {
        var out = [];
        var src = root.records || [];
        for (var i = 0; i < src.length; i++) {
            var r = src[i];
            if (!r || !r.plotted || r.status !== "confirmed") continue;
            if (r.x_gc_ly === null || r.x_gc_ly === undefined || r.y_gc_ly === null || r.y_gc_ly === undefined) continue;
            out.push(r);
        }
        return out;
    }

    readonly property var selectedRecord: {
        if (!root.selectedId) return null;
        for (var i = 0; i < plottedRecords.length; i++) {
            if (plottedRecords[i].id === root.selectedId) return plottedRecords[i];
        }
        return null;
    }

    readonly property var selectedPos: selectedRecord
        ? Fmt.projectGalactic(selectedRecord.x_gc_ly, selectedRecord.y_gc_ly, cx, cy, scale, 0)
        : null

    // ---- pan / zoom / focus helpers
    function _clampPan() {
        var maxPan = Math.max(60, discRadiusLy * scale * 1.15);
        panX = Math.max(-maxPan, Math.min(maxPan, panX));
        panY = Math.max(-maxPan, Math.min(maxPan, panY));
    }

    function zoomAt(factor, px, py) {
        var oldScale = scale;
        var nextZoom = Math.max(0.7, Math.min(6.0, zoom * factor));
        var newScale = baseScale * nextZoom;
        if (Math.abs(nextZoom - zoom) < 1e-4) return;
        var k = newScale / oldScale;
        var anchorX = (px !== undefined && isFinite(px)) ? px : width / 2;
        var anchorY = (py !== undefined && isFinite(py)) ? py : height / 2;
        panX = anchorX - width / 2 - (anchorX - (width / 2 + panX)) * k;
        panY = anchorY - height / 2 - (anchorY - (height / 2 + panY)) * k;
        zoom = nextZoom;
        _clampPan();
        wake();
        interacted();
    }

    function stepZoom(factor) {
        zoomAt(factor, width / 2, height / 2);
    }

    function panBy(dx, dy) {
        panX += dx;
        panY += dy;
        _clampPan();
        wake();
        interacted();
    }

    function focusGalactic(x_ly, y_ly, targetZoom) {
        var nextZoom = Math.max(0.7, Math.min(6.0, targetZoom || Math.max(zoom, 2.5)));
        zoom = nextZoom;
        var s = baseScale * zoom;
        panX = -y_ly * s;
        panY = x_ly * s;
        _clampPan();
        wake();
        interacted();
    }

    function focusSelected() {
        if (selectedRecord) {
            focusGalactic(selectedRecord.x_gc_ly, selectedRecord.y_gc_ly, Math.max(zoom, 2.6));
        } else {
            focusSun();
        }
    }

    function focusSun() {
        focusGalactic(-r0Ly, 0, Math.max(zoom, 2.4));
    }

    function resetView() {
        zoom = 1.0;
        panX = 0.0;
        panY = 0.0;
        wake();
        interacted();
    }

    // ---- decorative arm motion (only while open; stops automatically after 20 s idle)
    property real armAngleDeg: 0
    property bool spinAwake: false
    readonly property bool motionRunning: active && spinAwake

    function wake() {
        if (!active) return;
        spinAwake = true;
        idleTimer.restart();
    }

    onActiveChanged: {
        if (active) {
            wake();
        } else {
            idleTimer.stop();
            spinAwake = false;
        }
    }

    Component.onCompleted: {
        if (active) wake();
        _rebuildArms();
        _recomputeTelemetry();
    }

    onScaleChanged: { _rebuildArms(); _recomputeTelemetry(); }
    onPanXChanged: _recomputeTelemetry()
    onPanYChanged: _recomputeTelemetry()
    onWidthChanged: { _rebuildArms(); _recomputeTelemetry(); }
    onHeightChanged: { _rebuildArms(); _recomputeTelemetry(); }
    onPlottedRecordsChanged: _recomputeTelemetry()
    onSelectedIdChanged: _recomputeTelemetry()
    onSelectedPosChanged: _recomputeTelemetry()
    onShowNamesChanged: _recomputeTelemetry()
    onTelemetryEnabledChanged: _recomputeTelemetry()

    Timer {
        id: idleTimer
        interval: root.idleTimeoutMs
        repeat: false
        onTriggered: root.spinAwake = false
    }

    FrameAnimation {
        running: root.motionRunning
        onTriggered: {
            // ~1.2 deg/s => 1 full decorative turn in 5 minutes
            root.armAngleDeg = (root.armAngleDeg + frameTime * 1.2) % 360.0;
        }
    }

    // ---- telemetry arrays for automated coordinate & overlap verification
    property var placedMarkers: []
    // Verification hook: selected callout visibility and bounds (map coordinates).
    readonly property var selCalloutInfo: ({
        visible: selCallout.visible,
        x: selCallout.x, y: selCallout.y, w: selCallout.width, h: selCallout.height,
        text: selLabelText.text
    })
    property var placedLabels: []

    function _rectOverlap(a, b, pad) {
        var p = pad || 2;
        return !(a.x + a.w + p <= b.x || b.x + b.w + p <= a.x || a.y + a.h + p <= b.y || b.y + b.h + p <= a.y);
    }

    function _chooseSelectedLabelRect() {
        if (!selectedPos || !selectedRecord || !showNames) return null;
        var text = selectedRecord.name + " · " + selectedRecord.distance_display;
        var w = Math.max(58, text.length * 7.2 + 16);
        var h = 20;
        var px = selectedPos.x, py = selectedPos.y;
        var obs = [];
        if (showNames) {
            obs.push({ x: sunPx - 40, y: sunPy - 9, w: 32, h: 18 });
            obs.push({ x: cx + 9, y: cy - 9, w: 50, h: 18 });
        }
        var candidates = [
            { x: px + 12, y: py - h - 7 },
            { x: px + 12, y: py + 7 },
            { x: px - w - 12, y: py - h - 7 },
            { x: px - w - 12, y: py + 7 },
            { x: px - w / 2, y: py - h - 13 },
            { x: px - w / 2, y: py + 13 }
        ];
        for (var i = 0; i < candidates.length; i++) {
            var c = candidates[i];
            var box = {
                x: Math.max(4, Math.min(root.width - w - 4, c.x)),
                y: Math.max(4, Math.min(root.height - h - 4, c.y)),
                w: w,
                h: h
            };
            var hit = false;
            for (var j = 0; j < obs.length; j++) {
                if (_rectOverlap(box, obs[j], 3)) { hit = true; break; }
            }
            if (!hit) return box;
        }
        return {
            x: Math.max(4, Math.min(root.width - w - 4, px + 12)),
            y: Math.max(4, Math.min(root.height - h - 4, py - h - 7)),
            w: w,
            h: h
        };
    }

    // Purely declarative so the callout always follows the selection (also after page switches).
    readonly property var selectedLabelBox: _chooseSelectedLabelRect()

    function _recomputeTelemetry() {
        if (!telemetryEnabled) return;
        var ms = [];
        for (var i = 0; i < plottedRecords.length; i++) {
            var r = plottedRecords[i];
            var p = Fmt.projectGalactic(r.x_gc_ly, r.y_gc_ly, cx, cy, scale, 0);
            ms.push({
                id: r.id,
                name: r.name,
                x: Math.round(p.x * 100) / 100,
                y: Math.round(p.y * 100) / 100,
                x_gc_ly: r.x_gc_ly,
                y_gc_ly: r.y_gc_ly,
                status: r.status
            });
        }
        placedMarkers = ms;

        var ls = [];
        if (showNames && width > 0 && height > 0) {
            ls.push({ id: "sgr-a-label", text: "Sgr A*", x: cx + 9, y: cy - 9, w: 48, h: 17 });
            ls.push({ id: "sun-label", text: "Sun", x: sunPx - 38, y: sunPy - 9, w: 29, h: 17 });
            if (selectedLabelBox && selectedRecord) {
                ls.push({
                    id: "selected-label",
                    text: selectedRecord.name + " · " + selectedRecord.distance_display,
                    x: selectedLabelBox.x,
                    y: selectedLabelBox.y,
                    w: selectedLabelBox.w,
                    h: selectedLabelBox.h
                });
            }
        }
        placedLabels = ls;
    }

    // ---- precomputed spiral arm polylines & schematic starlight dust
    property var armPolylines: [[], [], [], []]
    readonly property var dustDots: Fmt.spiralDustDots(4)

    function _rebuildArms() {
        if (width <= 0 || height <= 0) return;
        var out = [];
        for (var a = 0; a < 4; a++) {
            var pts = Fmt.spiralArmPoints(a, 4, 6200, 47500, 56);
            var qpts = [];
            for (var i = 0; i < pts.length; i++) {
                qpts.push(Qt.point(pts[i].x * scale, pts[i].y * scale));
            }
            out.push(qpts);
        }
        armPolylines = out;
    }

    // ---- Drag-to-pan MouseArea behind markers
    MouseArea {
        id: panArea
        anchors.fill: parent
        z: 1
        property real lastX: 0
        property real lastY: 0
        cursorShape: pressed ? Qt.ClosedHandCursor : (root.isTransformed ? Qt.OpenHandCursor : Qt.ArrowCursor)
        onPressed: function(m) {
            lastX = m.x;
            lastY = m.y;
            root.wake();
        }
        onPositionChanged: function(m) {
            if (!pressed) return;
            var dx = m.x - lastX;
            var dy = m.y - lastY;
            lastX = m.x;
            lastY = m.y;
            root.panBy(dx, dy);
        }
        onDoubleClicked: function(m) {
            root.zoomAt(1.6, m.x, m.y);
        }
    }

    // ---- Layer 1: Rotating schematic Milky Way spiral arms, galactic bar & starlight dust
    Item {
        id: armLayer
        x: root.cx
        y: root.cy
        width: 1
        height: 1
        z: 2
        rotation: root.armAngleDeg

        // Outer galactic bar / bulge halo
        Rectangle {
            readonly property real bw: Math.max(24, 19500 * root.scale * 2)
            readonly property real bh: Math.max(10, 8200 * root.scale * 2)
            width: bw; height: bh
            x: -bw / 2; y: -bh / 2
            radius: bh / 2
            rotation: -27
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.08 : 0.045)
            border.width: 1
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.24 : 0.16)
        }

        // Inner dense galactic core ellipse
        Rectangle {
            readonly property real cw: Math.max(12, 9000 * root.scale * 2)
            readonly property real ch: Math.max(7, 4600 * root.scale * 2)
            width: cw; height: ch
            x: -cw / 2; y: -ch / 2
            radius: ch / 2
            rotation: -27
            color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.11 : 0.07)
            border.width: 0
        }

        // 4 logarithmic spiral arms (2 major + 2 minor) via QtQuick.Shapes
        Shape {
            id: armsShape
            preferredRendererType: Shape.CurveRenderer

            // Soft galactic arm glow band
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.08 : 0.035)
                strokeWidth: 5.5
                capStyle: ShapePath.RoundCap
                PathPolyline { path: root.armPolylines[0] }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.08 : 0.035)
                strokeWidth: 5.5
                capStyle: ShapePath.RoundCap
                PathPolyline { path: root.armPolylines[2] }
            }

            // Crisp thin arm curves
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.26 : 0.18)
                strokeWidth: 1.15
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                PathPolyline { path: root.armPolylines[0] }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.16 : 0.12)
                strokeWidth: 0.95
                strokeStyle: ShapePath.DashLine
                dashPattern: [2, 5]
                PathPolyline { path: root.armPolylines[1] }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.26 : 0.18)
                strokeWidth: 1.15
                strokeStyle: ShapePath.DashLine
                dashPattern: [4, 3]
                PathPolyline { path: root.armPolylines[2] }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.16 : 0.12)
                strokeWidth: 0.95
                strokeStyle: ShapePath.DashLine
                dashPattern: [2, 5]
                PathPolyline { path: root.armPolylines[3] }
            }
        }

        // Subtle schematic starlight dust dots along spiral arms
        Repeater {
            model: root.dustDots
            delegate: Rectangle {
                required property var modelData
                x: modelData.x * root.scale - modelData.sz / 2
                y: modelData.y * root.scale - modelData.sz / 2
                width: modelData.sz
                height: modelData.sz
                radius: modelData.sz / 2
                color: root.ink
                opacity: root.holo ? modelData.op * 1.3 : modelData.op
            }
        }
    }

    // ---- Layer 2: Static galactic disc edge (~50,000 ly) + Sun-centred distance rings
    Shape {
        id: ringsShape
        anchors.fill: parent
        z: 3
        preferredRendererType: Shape.CurveRenderer

        // Outer galactic disc edge circle (~50,000 ly)
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.30 : 0.22)
            strokeWidth: 1.05
            PathAngleArc {
                centerX: root.cx
                centerY: root.cy
                radiusX: root.discRadiusLy * root.scale
                radiusY: root.discRadiusLy * root.scale
                startAngle: 0
                sweepAngle: 360
            }
        }

        // Sun-centred 1,000 ly ring (shown when radius >= 7 px)
        ShapePath {
            fillColor: "transparent"
            strokeColor: (1000 * root.scale >= 7) ? Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.20) : "transparent"
            strokeWidth: 0.95
            strokeStyle: ShapePath.DashLine
            dashPattern: [2, 3]
            PathAngleArc {
                centerX: root.sunPx
                centerY: root.sunPy
                radiusX: 1000 * root.scale
                radiusY: 1000 * root.scale
                startAngle: 0
                sweepAngle: 360
            }
        }

        // Sun-centred 5,000 ly ring
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.18)
            strokeWidth: 0.95
            strokeStyle: ShapePath.DashLine
            dashPattern: [2, 4]
            PathAngleArc {
                centerX: root.sunPx
                centerY: root.sunPy
                radiusX: 5000 * root.scale
                radiusY: 5000 * root.scale
                startAngle: 0
                sweepAngle: 360
            }
        }

        // Sun-centred 10,000 ly ring
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.17)
            strokeWidth: 0.95
            strokeStyle: ShapePath.DashLine
            dashPattern: [2, 4]
            PathAngleArc {
                centerX: root.sunPx
                centerY: root.sunPy
                radiusX: 10000 * root.scale
                radiusY: 10000 * root.scale
                startAngle: 0
                sweepAngle: 360
            }
        }

        // Sun-centred 20,000 ly ring
        ShapePath {
            fillColor: "transparent"
            strokeColor: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.15)
            strokeWidth: 0.95
            strokeStyle: ShapePath.DashLine
            dashPattern: [2, 4]
            PathAngleArc {
                centerX: root.sunPx
                centerY: root.sunPy
                radiusX: 20000 * root.scale
                radiusY: 20000 * root.scale
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    // Distance ring labels (legible 10px monospace)
    Repeater {
        model: [
            { r: 1000,  txt: "1k",     minPx: 14 },
            { r: 5000,  txt: "5k",     minPx: 22 },
            { r: 10000, txt: "10k",    minPx: 24 },
            { r: 20000, txt: "20k ly", minPx: 38 }
        ]
        delegate: Text {
            required property var modelData
            readonly property real rad: modelData.r * root.scale
            readonly property real lx: root.sunPx + rad * 0.92 + 4
            readonly property real ly: root.sunPy + rad * 0.38 - 6
            z: 4
            visible: root.showNames && rad >= modelData.minPx && lx > 4 && lx + implicitWidth < root.width - 4 && ly > 4 && ly + implicitHeight < root.height - 4
            x: lx
            y: ly
            text: modelData.txt
            color: root.ink
            opacity: 0.56
            font { family: root.fontFamily; pixelSize: 10 }
        }
    }

    // Outer disc rim label (legible 10px)
    Text {
        z: 4
        readonly property real rx: root.cx + root.discRadiusLy * root.scale * 0.72
        readonly property real ry: root.cy - root.discRadiusLy * root.scale * 0.72 - 14
        // Hidden (not pinned to a corner) once its spot on the rim leaves the viewport.
        visible: root.showNames && root.width > 340
                 && rx > 4 && rx + implicitWidth < root.width - 4
                 && ry > 4 && ry + implicitHeight < root.height - 4
        x: rx
        y: ry
        text: "50k ly disc"
        color: root.ink
        opacity: 0.52
        font { family: root.fontFamily; pixelSize: 10 }
    }

    // ---- Layer 3: Sgr A* (Galactic Centre) small ring + crosshair at (0, 0)
    Item {
        id: sgrAMarker
        x: root.cx
        y: root.cy
        z: 9

        Rectangle {
            visible: root.holo
            width: 18; height: 18; radius: 9
            x: -9; y: -9
            color: "transparent"
            border.width: 2
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.18)
        }
        Rectangle {
            width: 10; height: 10; radius: 5
            x: -5; y: -5
            color: "transparent"
            border.width: 1.2
            border.color: root.brightInk
        }
        Rectangle { width: 16; height: 1; x: -8; y: -0.5; color: root.brightInk; opacity: 0.8 }
        Rectangle { width: 1; height: 16; x: -0.5; y: -8; color: root.brightInk; opacity: 0.8 }

        Rectangle {
            visible: root.showNames
            x: 9; y: -9
            width: sgrLabel.implicitWidth + 6; height: 17; radius: 3
            color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.82)
            Text {
                id: sgrLabel
                anchors.centerIn: parent
                text: "Sgr A*"
                color: root.brightInk
                opacity: 0.94
                font { family: root.fontFamily; pixelSize: 11; bold: root.selectedId === "sgr-a-star" }
            }
        }
    }

    // ---- Layer 4: Solar System ("Sun") marker at (-R0, 0)
    Item {
        id: sunMarker
        x: root.sunPx
        y: root.sunPy
        z: 9

        Rectangle {
            visible: root.holo
            width: 20; height: 20; radius: 10
            x: -10; y: -10
            color: "transparent"
            border.width: 2
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.20)
        }
        Rectangle {
            width: 12; height: 12; radius: 6
            x: -6; y: -6
            color: "transparent"
            border.width: 1.2
            border.color: root.brightInk
        }
        Rectangle {
            width: 4; height: 4; radius: 2
            x: -2; y: -2
            color: root.brightInk
        }
        Rectangle {
            visible: root.showNames
            x: -width - 9; y: -9
            width: sunLabel.implicitWidth + 6; height: 17; radius: 3
            color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.85)
            Text {
                id: sunLabel
                anchors.centerIn: parent
                text: "Sun"
                color: root.brightInk
                opacity: 0.96
                font { family: root.fontFamily; pixelSize: 11; bold: true }
            }
        }
    }

    // ---- Layer 5: Confirmed Galactic Black Hole dots at exact (x_gc_ly, y_gc_ly)
    Repeater {
        model: root.plottedRecords
        delegate: Item {
            id: dotItem
            required property var modelData
            readonly property bool isSel: modelData.id === root.selectedId
            readonly property var pos: Fmt.projectGalactic(modelData.x_gc_ly, modelData.y_gc_ly, root.cx, root.cy, root.scale, 0)
            x: pos.x
            y: pos.y
            z: isSel ? 8 : 5

            // Holo soft glow on selected dot
            Rectangle {
                visible: dotItem.isSel && root.holo
                width: 24; height: 24; radius: 12
                x: -12; y: -12
                color: "transparent"
                border.width: 2.2
                border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.24)
            }

            // Selection thin ring
            Rectangle {
                visible: dotItem.isSel
                width: 16; height: 16; radius: 8
                x: -8; y: -8
                color: "transparent"
                border.width: 1.3
                border.color: root.brightInk
            }

            // Confirmed filled dot
            Rectangle {
                readonly property real d: dotItem.isSel ? 6 : 5
                width: d; height: d; radius: d / 2
                x: -d / 2; y: -d / 2
                color: dotItem.isSel ? root.brightInk : root.ink
                opacity: dotItem.isSel ? 1.0 : 0.82
            }

            MouseArea {
                width: 16; height: 16
                x: -8; y: -8
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.wake();
                    root.interacted();
                    root.selectRequested(dotItem.modelData.id);
                }
                onDoubleClicked: {
                    root.selectRequested(dotItem.modelData.id);
                    root.focusGalactic(dotItem.modelData.x_gc_ly, dotItem.modelData.y_gc_ly, Math.max(root.zoom, 2.6));
                }
            }
        }
    }

    // ---- Layer 6: Selected object callout label (name + distance, collision-avoided)
    Rectangle {
        id: selCallout
        visible: root.selectedLabelBox !== null && root.selectedRecord !== null && root.showNames
        x: root.selectedLabelBox ? root.selectedLabelBox.x : 0
        y: root.selectedLabelBox ? root.selectedLabelBox.y : 0
        width: selLabelText.implicitWidth + 12
        height: 20
        radius: 3
        z: 10
        color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.88)
        border.width: 1
        border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, root.holo ? 0.50 : 0.32)

        Text {
            id: selLabelText
            anchors.centerIn: parent
            text: root.selectedRecord ? (root.selectedRecord.name + " · " + root.selectedRecord.distance_display) : ""
            color: root.brightInk
            font { family: root.fontFamily; pixelSize: 11; bold: true }
        }
    }

    // ---- Compact map navigation pills (bottom-right: Focus, Sun, Reset when zoomed/panned)
    Row {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 6; bottomMargin: 6 }
        spacing: 5
        z: 12

        Rectangle {
            width: focusTxt.implicitWidth + 12; height: 20; radius: 4
            color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.82)
            border.width: 1
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.28)
            Text {
                id: focusTxt; anchors.centerIn: parent
                text: "Focus"
                color: root.ink; opacity: 0.85
                font { family: root.fontFamily; pixelSize: 10 }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: root.focusSelected()
            }
        }

        Rectangle {
            width: sunBtnTxt.implicitWidth + 12; height: 20; radius: 4
            color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.82)
            border.width: 1
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.28)
            Text {
                id: sunBtnTxt; anchors.centerIn: parent
                text: "Sun"
                color: root.ink; opacity: 0.85
                font { family: root.fontFamily; pixelSize: 10 }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: root.focusSun()
            }
        }

        Rectangle {
            visible: root.isTransformed
            width: resetTxt.implicitWidth + 12; height: 20; radius: 4
            color: Qt.rgba(root.background.r, root.background.g, root.background.b, 0.88)
            border.width: 1
            border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.48)
            Text {
                id: resetTxt; anchors.centerIn: parent
                text: "Reset"
                color: root.brightInk
                font { family: root.fontFamily; pixelSize: 10; bold: true }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                onClicked: root.resetView()
            }
        }
    }

    // ---- Wheel zoom toward cursor
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: function(ev) {
            var dy = ev.angleDelta.y;
            var pt = point.position;
            if (dy > 0) root.zoomAt(1.22, pt.x, pt.y);
            else if (dy < 0) root.zoomAt(1 / 1.22, pt.x, pt.y);
            ev.accepted = true;
        }
    }
}
