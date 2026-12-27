import QtQuick
import Quickshell

Region {
    id: mask
    required property Item sidebar
    required property var rightPanel
    required property var leftPanel
    required property var topPanel
    required property var bottomPanel
    property var hubPanel: null
    property var powerMenu: null
    property var pagerPreview: null

    item: mask.powerMenu?.expanded ? mask.powerMenu : mask.sidebar
    Region {
        intersection: Intersection.Combine
        x: mask.rightPanel.x
        y: mask.rightPanel.y
        width: mask.rightPanel.visible ? mask.rightPanel.width : 0
        height: Math.round(mask.rightPanel.height)
        topLeftRadius: mask.rightPanel.radius
        bottomLeftRadius: mask.rightPanel.radius
    }
    Region {
        intersection: Intersection.Combine
        x: mask.sidebar.width + Math.round(mask.bottomPanel.x)
        y: Math.round(mask.bottomPanel.y)
        width: Math.round(mask.bottomPanel.width)
        height: Math.round(mask.bottomPanel.height)
        topLeftRadius: mask.bottomPanel.corner
        topRightRadius: mask.bottomPanel.corner
    }
    Region {
        intersection: Intersection.Combine
        x: mask.sidebar.width
        y: mask.leftPanel.y
        width: Math.round(mask.leftPanel.width)
        height: mask.leftPanel.height
        topRightRadius: mask.leftPanel.radius
        bottomRightRadius: mask.leftPanel.radius
    }
    Region {
        intersection: Intersection.Combine
        x: mask.sidebar.width + Math.round(mask.topPanel.x)
        width: mask.topPanel.visible ? mask.topPanel.width : 0
        height: mask.topPanel.height
        bottomLeftRadius: mask.topPanel.corner
        bottomRightRadius: mask.topPanel.corner
    }
    Region {
        intersection: Intersection.Combine
        x: mask.sidebar.width
        y: mask.pagerPreview ? Math.round(mask.pagerPreview.y) : 0
        width: mask.pagerPreview ? Math.round(mask.pagerPreview.width) : 0
        height: mask.pagerPreview ? Math.round(mask.pagerPreview.height) : 0
        topRightRadius: mask.pagerPreview ? mask.pagerPreview.radius : 0
        bottomRightRadius: mask.pagerPreview ? mask.pagerPreview.radius : 0
    }
    Region {
        intersection: Intersection.Combine
        x: mask.hubPanel ? Math.round(mask.hubPanel.x) : 0
        y: mask.hubPanel ? Math.round(mask.hubPanel.y) : 0
        width: mask.hubPanel ? Math.round(mask.hubPanel.width) : 0
        height: mask.hubPanel ? Math.round(mask.hubPanel.height) : 0
        bottomLeftRadius: mask.hubPanel?.radius ?? 0
        bottomRightRadius: mask.hubPanel?.radius ?? 0
    }
}
