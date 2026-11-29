import QtQuick

// One icon+label tile in BrowseHome.qml's "Recently Played"/"Favourites"/
// "Your Services" sections -- a compact icon-on-top, label-below shape
// (unlike MusicServiceRow.qml's full-width icon+name+chevron row), laid
// out 4-per-row in a wrapping GridLayout by the caller. Same
// RoundedImage handles clipping natively; Qt Quick's shader masks were too
// brittle for these small service/track icons.
Item {
    id: root

    property string title: ""
    property string imageUrl: ""
    // Circular for service logos (brand marks read better round, matching
    // MusicServiceRow.qml's own root-services-list default); off for
    // favourites/recently-played, whose art is usually rectangular album/
    // playlist covers.
    property bool circularIcon: true

    signal clicked()

    implicitWidth: 76
    implicitHeight: 112
    readonly property int hoverHorizontalPadding: BrowseGrid.tileHoverOutset

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Rectangle {
        anchors.top: parent.top
        anchors.topMargin: -8
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width + root.hoverHorizontalPadding * 2
        height: Math.min(parent.height - anchors.topMargin, iconArea.height + titleLabel.anchors.topMargin
                         + Math.ceil(titleLabel.font.pixelSize * 1.25) * 2 + 16)
        radius: 12
        antialiasing: true
        color: mouseArea.pressed ? Theme.tilePressed : Theme.tileBackground
        visible: mouseArea.containsMouse || mouseArea.pressed
    }

    Item {
        id: iconArea
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: 56
        height: 56

        Rectangle {
            anchors.fill: parent
            radius: root.circularIcon ? width / 2 : 8
            antialiasing: true
            layer.enabled: true
            layer.textureSize: UiScale.layerSize(width, height)
            layer.samples: 4
            color: Theme.placeholderBackground
            visible: iconImage.status !== RoundedImage.Ready
        }

        RoundedImage {
            id: iconImage
            anchors.fill: parent
            source: root.imageUrl ? Qt.resolvedUrl(root.imageUrl) : ""
            radius: root.circularIcon ? width / 2 : 8
            visible: status === RoundedImage.Ready
        }

        Text {
            anchors.centerIn: parent
            visible: iconImage.status !== RoundedImage.Ready
            text: "♪"
            font.pixelSize: 18
            color: Theme.placeholderForeground
        }
    }

    Text {
        id: titleLabel
        anchors.top: iconArea.bottom
        anchors.topMargin: 6
        anchors.left: parent.left
        anchors.right: parent.right
        text: root.title
        font.pixelSize: 12
        color: Theme.textPrimary
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        maximumLineCount: 2
        wrapMode: Text.WordWrap
    }
}
