import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "CharacterSearch.js" as CharacterSearch

Item {
  id: root

  property string omarchyPath: Quickshell.env("OMARCHY_PATH")
  property var shell: null
  property var manifest: null

  property bool opened: false
  property string filterText: ""
  property int selectedIndex: 0
  property var results: []
  property var catalog: null
  property var recents: []
  readonly property int recentLimit: 24
  readonly property string stateDirectory: (Quickshell.env("XDG_STATE_HOME")
    || Quickshell.env("HOME") + "/.local/state") + "/omarchy"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  property color background: Commons.Color.menu.background
  property color foreground: Commons.Color.menu.text
  property color border: Commons.Color.menu.border
  property var borderSpec: Border.surfaceSpec("menu", "border", border, Math.max(1, Style.space(2)))
  property color scrim: Commons.Color.menu.scrim
  property color selectedBackground: Commons.Color.menu.selectedBackground
  property color selectedText: Commons.Color.menu.selectedText
  readonly property int cornerRadius: Style.cornerRadius
  property string fontFamily: Style.font.menuFamily
  property int contentMargin: Style.spacing.panelPadding
  property int headerHeight: Math.max(Style.space(34), Style.font.title + Style.spacing.controlPaddingY * 2)
  property int contentSpacing: Style.spacing.md
  property int cardWidth: Math.min(Style.space(400), panel.width - Style.gapsOut * 2)
  property int cardHeight: Math.min(Style.space(500), panel.height - Style.gapsOut * 2)

  property int cellWidth: Math.max(Style.space(44), Style.font.display + Style.spacing.md)
  property int cellHeight: Math.max(Style.space(44), Style.font.display + Style.spacing.md)
  readonly property int columns: Math.max(1, Math.floor(gridArea.width / cellWidth))

  function open(payloadJson) {
    root.opened = true
    root.filterText = ""
    root.rebuildDisplay()
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide((root.manifest && root.manifest.id) || "nica.character-picker")
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  function rebuildDisplay() {
    pointerGate.reset()
    root.selectedIndex = 0
    root.results = CharacterSearch.search(root.catalog, root.recents, root.filterText)
    resultGrid.positionViewAtBeginning()
  }

  function select(delta, wrap) {
    var count = root.results.length
    if (!count) return
    pointerGate.reset()
    var next = root.selectedIndex + delta
    root.selectedIndex = wrap ? (next + count) % count : Math.max(0, Math.min(count - 1, next))
    resultGrid.positionViewAtIndex(root.selectedIndex, GridView.Contain)
  }

  function selectPage(delta) {
    var visibleRows = Math.max(1, Math.floor(resultGrid.height / cellHeight))
    root.select(delta * root.columns * visibleRows, false)
  }

  function setFilter(nextFilter) {
    root.filterText = nextFilter
    root.rebuildDisplay()
  }

  function activateIndex(index, copyOnly) {
    if (index < 0 || index >= root.results.length) return
    var glyph = root.results[index].glyph
    root.recents = [glyph].concat(root.recents.filter(function(previous) {
      return previous !== glyph
    })).slice(0, root.recentLimit)
    recentFile.setText(JSON.stringify(root.recents) + "\n")
    root.dismiss()
    if (copyOnly) {
      // Pass the value as a literal argument, including glyphs such as "-".
      Quickshell.execDetached(["wl-copy", "--type", "text/plain", "--", glyph])
    } else {
      Quickshell.execDetached([root.omarchyPath + "/bin/omarchy-menu-emoji-insert", glyph])
    }
  }

  PointerMoveGate { id: pointerGate; referenceItem: card }

  FileView {
    path: Qt.resolvedUrl("characters.json")
    onLoaded: {
      root.catalog = CharacterSearch.parseCatalog(text())
      if (root.opened) root.rebuildDisplay()
    }
  }

  FileView {
    id: recentFile
    path: root.stateDirectory + "/character-picker-recents.json"
    atomicWrites: true
    printErrors: false
    onLoaded: {
      root.recents = CharacterSearch.parseRecents(text(), root.recentLimit)
      if (root.opened && !root.filterText) root.rebuildDisplay()
    }
  }

  OverlayWindow {
    id: panel
    shown: root.opened
    // Share the stock emoji picker’s compositor layer rules.
    WlrLayershell.namespace: "omarchy-emojis"

    Rectangle {
      anchors.fill: parent
      color: root.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    BorderSurface {
      id: card
      width: root.cardWidth
      height: root.cardHeight
      radius: root.cornerRadius
      anchors.centerIn: parent
      color: root.background
      borderSpec: root.borderSpec
      padding: root.contentMargin

      MouseArea { anchors.fill: parent; onClicked: {} }

      Item {
        id: keyCatcher
        anchors.fill: parent
        focus: true

        Keys.priority: Keys.BeforeItem
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Escape) {
            if (root.filterText) root.setFilter("")
            else root.dismiss()
            event.accepted = true
          } else if (Util.editsFilter(event, root.filterText)) {
            root.setFilter(Util.editedFilter(event, root.filterText))
            event.accepted = true
          } else if (Util.readingKey(event, false) === Qt.Key_Left) {
            root.select(-1, true)
            event.accepted = true
          } else if (Util.readingKey(event, false) === Qt.Key_Right) {
            root.select(1, true)
            event.accepted = true
          } else if (event.key === Qt.Key_Up) {
            root.select(-root.columns, false)
            event.accepted = true
          } else if (event.key === Qt.Key_Down) {
            root.select(root.columns, false)
            event.accepted = true
          } else if (event.key === Qt.Key_PageUp) {
            root.selectPage(-1)
            event.accepted = true
          } else if (event.key === Qt.Key_PageDown) {
            root.selectPage(1)
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.activateIndex(root.selectedIndex, !!(event.modifiers & Qt.ControlModifier))
            event.accepted = true
          } else if (event.text && !(event.modifiers & (Qt.ControlModifier | Qt.MetaModifier))
                     && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
            root.setFilter(root.filterText + event.text)
            event.accepted = true
          }
        }
      }

      Column {
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        spacing: root.contentSpacing

        Rectangle {
          width: parent.width
          height: root.headerHeight
          radius: root.cornerRadius
          color: "transparent"

          Text {
            textFormat: Text.PlainText
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.filterText || strings.t("search")
            color: root.foreground
            opacity: root.filterText ? 1 : 0.58
            font.family: root.fontFamily
            font.pixelSize: Style.font.heading
            elide: Text.ElideRight
          }
        }

        Item {
          id: gridArea
          width: parent.width
          height: parent.height - root.headerHeight - root.contentSpacing

          GridView {
            id: resultGrid
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, root.columns * root.cellWidth)
            height: parent.height
            model: root.results
            clip: true
            cellWidth: root.cellWidth
            cellHeight: root.cellHeight
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
              id: cell
              required property int index
              required property var modelData

              Accessible.role: Accessible.Button
              Accessible.name: cell.modelData.name
              Accessible.onPressAction: root.activateIndex(index, false)

              readonly property bool hasCursor: index === root.selectedIndex

              width: root.cellWidth
              height: root.cellHeight
              Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                color: cell.hasCursor ? root.selectedBackground : "transparent"
              }

              Text {
                textFormat: Text.PlainText
                text: cell.modelData.glyph
                color: cell.hasCursor ? root.selectedText : root.foreground
                font.family: root.fontFamily
                font.pixelSize: Style.font.display
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
              }

              MouseArea {
                id: mouseArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: function(mouse) {
                  if (pointerGate.moved(mouseArea, mouse)) root.selectedIndex = index
                }
                onClicked: root.activateIndex(index, false)
              }
            }
          }

          Column {
            anchors.centerIn: parent
            width: parent.width - 2 * root.contentMargin
            spacing: Style.space(8)
            visible: root.results.length === 0

            Text {
              text: "󰈉"
              color: root.selectedText
              opacity: 0.8
              font.family: root.fontFamily
              font.pixelSize: Style.font.displayLarge
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
            }

            Text {
              textFormat: Text.PlainText
              text: strings.t("noMatches").arg(root.filterText)
              color: root.foreground
              opacity: 0.7
              font.family: root.fontFamily
              font.pixelSize: Style.font.title
              horizontalAlignment: Text.AlignHCenter
              width: parent.width
              elide: Text.ElideRight
            }
          }
        }
      }
    }
  }
}
