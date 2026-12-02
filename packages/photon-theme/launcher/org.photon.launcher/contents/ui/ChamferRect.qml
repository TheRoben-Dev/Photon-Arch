/*
    SPDX-FileCopyrightText: 2026 Photon Orchestrator
    SPDX-License-Identifier: GPL-2.0-or-later
*/
// Nightgrid's box: the top left and bottom right corners cut, a hairline.
import QtQuick
import QtQuick.Shapes

Shape {
    id: box

    property color fill: "transparent"
    property color stroke: "transparent"
    property real strokeWidth: 1
    property real cut: 8

    readonly property real h: strokeWidth / 2

    preferredRendererType: Shape.CurveRenderer
    antialiasing: true

    ShapePath {
        fillColor: box.fill
        strokeColor: box.stroke
        strokeWidth: box.stroke.a > 0 ? box.strokeWidth : -1
        joinStyle: ShapePath.MiterJoin
        startX: box.cut + box.h; startY: box.h
        PathLine { x: box.width - box.h; y: box.h }
        PathLine { x: box.width - box.h; y: box.height - box.cut - box.h }
        PathLine { x: box.width - box.cut - box.h; y: box.height - box.h }
        PathLine { x: box.h; y: box.height - box.h }
        PathLine { x: box.h; y: box.cut + box.h }
        PathLine { x: box.cut + box.h; y: box.h }
    }
}
