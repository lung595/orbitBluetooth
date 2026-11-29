import QtQuick

// Pulls the detail card down to close it (CardSlide.pullable). FocusCard puts
// one on its top strip and NameBox one on the name, the only places it
// starts, so the card's content still scrolls and its buttons still click: a
// press reaches them, the pull takes over only once the pointer moves.
DragHandler {
    required property var slide
    target: null
    xAxis.enabled: false
    enabled: slide?.pullable ?? false
    cursorShape: Qt.ClosedHandCursor
    onActiveTranslationChanged: {
        if (active)
            slide.pullBy(activeTranslation.y);
    }
    onActiveChanged: {
        if (!active)
            slide.letGo(centroid.velocity.y);
    }
}
