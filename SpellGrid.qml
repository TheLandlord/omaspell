import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Phonetic.js" as Phonetic

// Words of { symbol, word, notes, kind } characters as tiles, short words sharing a
// row. The tile at `place`, counted across all words, is highlighted.
Column {
  id: grid

  property var words: []
  property int place: -1
  property bool selectable: false
  property color foreground: Commons.Color.popups.text
  property string fontFamily: Style.font.family
  // Colors by kind for typed letters; the reference alphabet keeps the accent.
  property var inks: ({})

  property Item currentTile: null
  signal picked(int index)

  readonly property int columns: 7
  readonly property int gap: Style.spacing.md
  readonly property int wordGap: Style.space(28)
  // What is typed leaves room for two gaps, so a full row can hold three words.
  readonly property real spare: selectable ? 2 * (wordGap - gap) : 0
  readonly property real tileWidth: Math.floor((width - spare - gap * (columns - 1)) / columns)
  // Words this long get numbered tiles: they are codes and addresses more than
  // names.
  readonly property int numberedLength: 8

  spacing: Style.spacing.panelGap

  FontMetrics {
    id: captionMetrics
    font.family: grid.fontFamily
    font.pixelSize: Style.font.title
  }

  FontMetrics {
    id: noteMetrics
    font.family: grid.fontFamily
    font.pixelSize: Style.font.caption
  }

  Repeater {
    model: Phonetic.pack(grid.words, grid.width, grid.tileWidth, grid.gap, grid.wordGap)

    Row {
      id: wordRow
      required property var modelData

      // The tallest tile's text, a name too wide for one line or the most
      // notes, sets the height of its whole row, to keep it even.
      readonly property real textHeight: {
        // advanceWidth does not register the font as a dependency.
        var _ = captionMetrics.font.family + captionMetrics.font.pixelSize
        var tallest = 0
        modelData.forEach(function(word) {
          word.characters.forEach(function(c) {
            var lines = captionMetrics.advanceWidth(c.word) > grid.tileWidth - 2 * Style.spacing.xxs ? 2 : 1
            tallest = Math.max(tallest, lines * captionMetrics.height + c.notes.length * noteMetrics.height)
          })
        })
        return tallest
      }

      spacing: grid.wordGap

      Repeater {
        model: wordRow.modelData

        Flow {
          id: wordFlow
          required property var modelData

          width: Math.min(grid.width, modelData.characters.length * (grid.tileWidth + grid.gap) - grid.gap)
          spacing: grid.gap

        Repeater {
          model: wordFlow.modelData.characters

          Rectangle {
            id: tile
            required property var modelData
            required property int index
            readonly property bool current: grid.selectable && wordFlow.modelData.offset + index === grid.place

            function noteCurrent() {
              if (current) grid.currentTile = tile
              else if (grid.currentTile === tile) grid.currentTile = null
            }
            onCurrentChanged: noteCurrent()
            Component.onCompleted: noteCurrent()
            Component.onDestruction: if (grid.currentTile === tile) grid.currentTile = null

            width: grid.tileWidth
            height: Style.spacing.lg * 2 + letter.height + wordRow.textHeight
            radius: Style.cornerRadius
            color: current ? Util.alpha(Commons.Color.accent, 0.25) : Style.normalFillFor(grid.foreground, Commons.Color.accent)
            border.width: current ? Math.max(2, Style.space(2)) : 0
            border.color: Commons.Color.accent

            Text {
              id: letter
              anchors.top: parent.top
              anchors.topMargin: Style.spacing.lg
              anchors.horizontalCenter: parent.horizontalCenter
              textFormat: Text.PlainText
              text: tile.modelData.symbol
              color: grid.selectable && grid.inks[tile.modelData.kind] ? grid.inks[tile.modelData.kind]
                : tile.current ? grid.foreground : Commons.Color.accent
              font.family: grid.fontFamily
              font.pixelSize: Style.font.displayLarge
              font.bold: true
            }

            Text {
              id: caption
              anchors.top: letter.bottom
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.leftMargin: Style.spacing.xxs
              anchors.rightMargin: Style.spacing.xxs
              horizontalAlignment: Text.AlignHCenter
              textFormat: Text.PlainText
              text: tile.modelData.word
              color: grid.foreground
              font.family: grid.fontFamily
              font.pixelSize: Style.font.title
              wrapMode: Text.WordWrap
              maximumLineCount: 2
              elide: Text.ElideRight
            }

            Text {
              anchors.top: caption.bottom
              anchors.left: parent.left
              anchors.right: parent.right
              visible: text !== ""
              horizontalAlignment: Text.AlignHCenter
              textFormat: Text.PlainText
              text: tile.modelData.notes.join("\n")
              color: tile.current ? grid.foreground : Qt.darker(grid.foreground, 1.4)
              font.family: grid.fontFamily
              font.pixelSize: Style.font.caption
              elide: Text.ElideRight
            }

            Text {
              anchors.top: parent.top
              anchors.left: parent.left
              anchors.margins: Style.spacing.sm
              visible: grid.selectable && wordFlow.modelData.characters.length >= grid.numberedLength
              textFormat: Text.PlainText
              text: Commons.I18n.formatNumber(tile.index + 1)
              color: tile.current ? grid.foreground : Qt.darker(grid.foreground, 1.4)
              font.family: grid.fontFamily
              font.pixelSize: Style.font.caption
            }

            MouseArea {
              anchors.fill: parent
              enabled: grid.selectable
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: grid.picked(wordFlow.modelData.offset + tile.index)
            }
          }
        }
        }
      }
    }
  }
}
