// Monochrome icon-only Black Hole Scope bar widget (Gargantua lensing ring + tilted accretion disc).
// Pure QtQuick.Shapes (transparent background, theme foreground token only). v1.1.2: larger, bolder mark.
//
// Sizing: the icon scales with the widget's own height. Omarchy's bar sizes a plugin slot to the
// plugin root's implicitHeight and top-aligns slots in its GridLayout, so the plugin root
// (plugin/Panel.qml, Builder-owned) must report the full bar height (bar.barSize). When it does,
// this widget should fill that slot (anchors.fill) and the mark is drawn at ~85% of the bar
// height, matching neighbouring bar icons. With no explicit size it falls back to 'size'.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property color foreground: "#cacccc"
    property int size: 22
    property string fontFamily: "monospace"
    signal pressed(int button)

    implicitWidth: size
    implicitHeight: size

    // Dead-center square canvas: ~85% of the slot, never below 10 px.
    Item {
        id: iconBox
        objectName: "barIconBox"
        anchors.centerIn: parent
        readonly property real slot: Math.max(10, Math.min(root.width > 0 ? root.width : root.size, root.height > 0 ? root.height : root.size))
        readonly property real box: Math.max(10, Math.min(24, Math.round(slot * 0.85)))
        readonly property real s: box / 16.0
        width: box
        height: box

        // Gravitational lensing photon ring (circular)
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.92)
                strokeWidth: Math.max(1.25, 1.35 * iconBox.s)
                PathAngleArc {
                    centerX: 8 * iconBox.s
                    centerY: 8 * iconBox.s
                    radiusX: 4.3 * iconBox.s
                    radiusY: 4.3 * iconBox.s
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        // Tilted elliptical accretion disc (front bright sweep + subtle back arc)
        Item {
            anchors.fill: parent
            rotation: -20

            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                // Subtle back-top arc
                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.40)
                    strokeWidth: Math.max(1.0, 1.1 * iconBox.s)
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 8 * iconBox.s
                        centerY: 8 * iconBox.s
                        radiusX: 7.0 * iconBox.s
                        radiusY: 2.15 * iconBox.s
                        startAngle: 195
                        sweepAngle: 150
                    }
                }

                // Crisp front-bottom accretion sweep crossing event horizon
                ShapePath {
                    fillColor: "transparent"
                    strokeColor: root.foreground
                    strokeWidth: Math.max(1.4, 1.6 * iconBox.s)
                    capStyle: ShapePath.RoundCap
                    PathAngleArc {
                        centerX: 8 * iconBox.s
                        centerY: 8 * iconBox.s
                        radiusX: 7.0 * iconBox.s
                        radiusY: 2.15 * iconBox.s
                        startAngle: 5
                        sweepAngle: 170
                    }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: function(m) { root.pressed(m.button) }
    }
}
