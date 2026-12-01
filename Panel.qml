import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Phonetic.js" as Phonetic

Panel {
  id: root
  moduleName: "ofrancisco.omaspell"
  // Summoned by id through the shell (omarchy-shell shell toggle
  // ofrancisco.omaspell), which picks the focused monitor's copy.
  manageIpc: false

  readonly property color foreground: Commons.Color.popups.text
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  property var alphabets: []
  property string text: ""
  // The character being read out, counted across all words; -1 is none.
  property int place: -1
  property var characters: []
  // Language on screen. Every open starts on the favorite.
  property string languageId: favorite

  // A single id, so there can only ever be one favorite. A missing or unknown
  // one falls back to the first alphabet.
  readonly property string favorite: {
    var wanted = String(setting("favorite", ""))
    if (Phonetic.find(alphabets, wanted)) return wanted
    return alphabets.length > 0 ? alphabets[0].id : ""
  }
  readonly property bool favoriteShown: languageId === favorite
  readonly property var alphabet: Phonetic.find(alphabets, languageId)
  readonly property var words: {
    var spelled = Phonetic.spell(alphabet, text)
    return spelled.length > 0 ? spelled : Phonetic.reference(alphabet)
  }
  readonly property string natoNames: alphabets.filter(function(a) { return a.standard === "nato" })
    .map(function(a) { return a.name }).join(", ")
  readonly property var options: alphabets.map(function(a) {
    return { value: a.id, label: (a.id === root.favorite ? root.starIcon : root.starOutlineIcon) + "  " + a.name }
  })

  readonly property string barIcon: "󰀬"          // nf-md-alphabetical
  readonly property string starIcon: "󰓎"         // nf-md-star
  readonly property string starOutlineIcon: "󰓒"  // nf-md-star_outline

  // Hides with the indicators beside the clock, showing while the pointer is on
  // the bar before it. Open, the panel covers the bar and ends that hover, so
  // the icon stays for as long as the panel does.
  readonly property bool hideUntilHover: setting("hideUntilHover", true) !== false
  readonly property bool revealed: !hideUntilHover || opened
    || (!!bar && bar.centerSectionRevealHeld === true && bar.centerHoverRevealSuppressed !== true)

  // Colors for what is typed, by kind. Each setting takes "#hex" or a color
  // name from the theme's colors.toml; empty follows the theme. The shell's
  // own accent and foreground stay live across theme switches.
  property var themePalette: ({})
  readonly property var palette: {
    var p = {}
    for (var key in themePalette) p[key] = themePalette[key]
    p.accent = Commons.Color.accent.toString()
    p.foreground = root.foreground.toString()
    return p
  }
  // An accent that matches the text would hide the capitals.
  readonly property color themeUpper: Qt.colorEqual(Commons.Color.accent, root.foreground)
    ? Phonetic.resolveColor("blue", palette, Commons.Color.accent) : Commons.Color.accent
  // Symbols share the numbers' color unless given their own.
  readonly property var inks: {
    var digit = Phonetic.resolveColor(setting("colorDigit", ""), palette, Phonetic.resolveColor("yellow", palette, "#e0af68"))
    return {
      upper: Phonetic.resolveColor(setting("colorUpper", ""), palette, themeUpper),
      lower: Phonetic.resolveColor(setting("colorLower", ""), palette, root.foreground),
      digit: digit,
      symbol: Phonetic.resolveColor(setting("colorSymbol", ""), palette, digit),
      space: root.foreground
    }
  }

  FileView {
    path: Commons.Color.currentThemePath + "/colors.toml"
    watchChanges: true
    printErrors: false
    onLoaded: root.themePalette = Phonetic.parsePalette(text())
    onFileChanged: reload()
  }

  onTextChanged: {
    var next = Phonetic.characters(text)
    place = Phonetic.keepPlace(characters, next, place)
    characters = next
  }

  function movePlace(delta) { place = Phonetic.step(place, characters.length, delta) }

  function makeFavorite() {
    if (favoriteShown || !alphabet) return
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    entry.favorite = languageId
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  // What was typed may be private, so it goes when the panel does, once the
  // card has faded and emptying it cannot be seen.
  onOpenedChanged: {
    if (opened) {
      clearTimer.stop()
      text = ""
      place = -1
      languageId = favorite
    } else {
      clearTimer.restart()
    }
  }

  Timer {
    id: clearTimer
    interval: 200
    onTriggered: root.text = ""
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Read as a whole so the dropdown keeps the order of alphabetIds.
  function loadAlphabets() {
    var loaded = []
    for (var i = 0; i < alphabetFiles.count; i++) {
      var file = alphabetFiles.objectAt(i)
      var parsed = file ? Phonetic.parse(file.text()) : null
      if (parsed) loaded.push(parsed)
      else console.warn("omaspell: could not read alphabet", Phonetic.alphabetIds[i])
    }
    alphabets = loaded
    languageId = favorite
  }

  Instantiator {
    id: alphabetFiles
    model: Phonetic.alphabetIds
    delegate: FileView {
      required property string modelData
      path: Qt.resolvedUrl("alphabets/" + modelData + ".json").toString().replace(/^file:\/\//, "")
      blockLoading: true
    }
  }

  // The footer's version, so it always matches the release.
  readonly property string version: {
    try { return String(JSON.parse(manifestFile.text()).version || "") } catch (e) { return "" }
  }

  FileView {
    id: manifestFile
    path: Qt.resolvedUrl("manifest.json").toString().replace(/^file:\/\//, "")
    blockLoading: true
  }

  Component.onCompleted: loadAlphabets()

  // Folded away by size rather than by visible, so that a shortcut can still
  // open the panel.
  implicitWidth: revealed || button.vertical ? button.implicitWidth : 0
  implicitHeight: revealed || !button.vertical ? button.implicitHeight : 0
  clip: true

  BarIconButton {
    id: button
    width: implicitWidth
    height: implicitHeight
    bar: root.bar
    text: root.barIcon
    slotSize: root.hideUntilHover ? Style.bar.statusSlot : Style.bar.iconSlot
    dimmed: root.hideUntilHover && !root.opened
    concealed: !root.revealed
    interactive: root.revealed
    onPressed: root.toggle()
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    // The indicators fold as the panel opens, moving the icon, and a panel
    // hung from it would move too.
    centerOnBar: root.hideUntilHover
    focusTarget: panel.loadedContent ? panel.loadedContent.input : null
    contentWidth: panel.fittedContentWidth(Style.space(850))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(640))

    content: Component {
      Item {
        id: content
        readonly property alias input: input

        implicitHeight: header.height + (legend.visible ? legend.height + Style.spacing.sm : 0)
          + grid.implicitHeight + footer.height + 2 * Style.spacing.panelGap

        // The field and buttons leave Escape alone; an open dropdown takes it.
        Keys.onEscapePressed: root.close()
        Keys.onPressed: function(event) {
          if (event.key !== Qt.Key_L || event.modifiers !== Qt.ControlModifier) return
          root.languageId = Phonetic.nextId(root.alphabets, root.languageId)
          event.accepted = true
        }

        // The content is built by the first open, after the panel has already
        // asked for focus.
        Component.onCompleted: Qt.callLater(function() { if (root.opened) input.forceActiveFocus() })

        Item {
          id: header
          width: parent.width
          height: Math.max(input.implicitHeight, languages.implicitHeight)

          TextField {
            id: input
            anchors.left: parent.left
            anchors.right: languages.left
            anchors.rightMargin: Style.spacing.controlGap
            anchors.verticalCenter: parent.verticalCenter
            foreground: root.foreground
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            placeholderText: strings.t("panel.placeholder")
            maximumLength: 80
            onTextEdited: root.text = text
            // The field's own text is hidden under the colored copy below,
            // except while an input method composes, which the copy can't show.
            color: inputMethodComposing ? root.foreground : "transparent"
            selectedTextColor: color

            // What is typed, redrawn in runs of one color, each placed where
            // the field puts its first character so they line up when it scrolls.
            Item {
              id: inked
              x: input.leftPadding
              width: input.width - input.leftPadding - input.rightPadding
              height: input.height
              clip: true
              visible: !input.inputMethodComposing

              readonly property var placed: {
                // The scroll shows in the cursor rectangle, which positionToRectangle
                // does not register as a dependency. It also carries the padding,
                // which positionToRectangle leaves out, so the two give the shift.
                var cursor = input.cursorRectangle
                var _ = input.width + input.contentWidth
                var own = input.positionToRectangle(input.cursorPosition)
                var dx = cursor.x - own.x - input.leftPadding, dy = cursor.y - own.y
                return Phonetic.runs(input.text).map(function(run) {
                  var at = input.positionToRectangle(run.start)
                  return { text: run.text, kind: run.kind, x: at.x + dx, y: at.y + dy }
                })
              }

              Repeater {
                model: inked.placed
                Text {
                  required property var modelData
                  x: modelData.x
                  y: modelData.y
                  textFormat: Text.PlainText
                  text: modelData.text
                  color: root.inks[modelData.kind]
                  font: input.font
                  renderType: input.renderType
                }
              }
            }

            // Enter follows along with the reading, Shift+Enter goes back.
            function follow(event) { root.movePlace(event.modifiers & Qt.ShiftModifier ? -1 : 1) }
            Keys.onReturnPressed: function(event) { follow(event) }
            Keys.onEnterPressed: function(event) { follow(event) }

            // Assigning text, unlike clear(), drops the undo history too.
            Connections {
              target: root
              function onTextChanged() { if (input.text !== root.text) input.text = root.text }
            }
          }

          Dropdown {
            id: languages
            anchors.right: star.left
            anchors.rightMargin: Style.spacing.sm
            anchors.verticalCenter: parent.verticalCenter
            width: Style.space(210)
            rowHeight: Math.max(Style.spacing.controlHeight, input.implicitHeight)
            showLabel: false
            foreground: root.foreground
            fontFamily: root.fontFamily
            options: root.options
            onChanged: function(value) {
              root.languageId = value
              Qt.callLater(function() { input.forceActiveFocus() })
            }

            // The dropdown assigns its own value on a pick, which would undo a
            // plain binding.
            Binding {
              target: languages
              property: "value"
              value: root.languageId
              restoreMode: Binding.RestoreNone
            }
          }

          PanelActionButton {
            id: star
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            focusable: true
            size: languages.rowHeight
            iconText: root.favoriteShown ? root.starIcon : root.starOutlineIcon
            fontSize: Style.font.iconLarge
            fontFamily: root.fontFamily
            foreground: root.favoriteShown ? Commons.Color.accent : root.foreground
            hoverColor: foreground
            tooltipText: root.favoriteShown ? strings.t("favorite.current") : strings.t("favorite.set")
            onClicked: {
              root.makeFavorite()
              input.forceActiveFocus()
            }
          }
        }

        // What the colors mean, once there is something typed to color.
        Row {
          id: legend
          anchors.top: header.bottom
          anchors.topMargin: Style.spacing.sm
          anchors.horizontalCenter: parent.horizontalCenter
          visible: root.text !== ""
          spacing: Style.spacing.lg

          Repeater {
            model: ["upper", "lower", "digit", "symbol"]

            Row {
              id: entry
              required property string modelData
              spacing: Style.spacing.xs

              Text {
                id: sample
                textFormat: Text.PlainText
                text: strings.t("legend." + entry.modelData + ".sample")
                color: root.inks[entry.modelData]
                font.family: root.fontFamily
                font.pixelSize: Style.font.body
                font.bold: true
              }
              Text {
                anchors.baseline: sample.baseline
                textFormat: Text.PlainText
                text: strings.t("legend." + entry.modelData)
                color: Qt.darker(root.foreground, 1.3)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
          }
        }

        Flickable {
          id: flick
          anchors.top: legend.visible ? legend.bottom : header.bottom
          anchors.topMargin: Style.spacing.panelGap
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: footer.top
          anchors.bottomMargin: Style.spacing.panelGap
          contentWidth: width
          contentHeight: grid.implicitHeight
          boundsBehavior: Flickable.StopAtBounds
          clip: true
          onContentHeightChanged: settle()
          onHeightChanged: settle()

          // Once the tiles outgrow the panel, keep in view the one being read,
          // or else the end of what is being typed.
          function settle() {
            var end = Math.max(0, contentHeight - height)
            var tile = grid.currentTile
            if (!tile) {
              contentY = root.text === "" ? 0 : end
              return
            }
            var top = tile.mapToItem(contentItem, 0, 0).y
            if (top < contentY) contentY = top
            else if (top + tile.height > contentY + height) contentY = Math.min(end, top + tile.height - height)
          }

          SpellGrid {
            id: grid
            width: parent.width
            words: root.words
            place: root.place
            selectable: root.characters.length > 0
            onPicked: function(index) { root.place = root.place === index ? -1 : index }
            // Later: a tile just built is not laid out yet.
            onCurrentTileChanged: if (currentTile) Qt.callLater(flick.settle)
            foreground: root.foreground
            fontFamily: root.fontFamily
            inks: root.inks
          }
        }

        Column {
          id: footer
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: parent.bottom
          spacing: Style.spacing.xxs

          FooterText { text: strings.t("footer.brand").arg(root.version) }

          // On an alphabet of other words, names the ones it is true of.
          FooterText {
            visible: root.natoNames !== ""
            text: root.alphabet && root.alphabet.standard === "nato"
              ? strings.t("footer.nato") : strings.t("footer.natoIn").arg(root.natoNames)
          }

          FooterText { text: strings.t("footer.keys") }
        }
      }
    }
  }

  component FooterText: Text {
    width: parent ? parent.width : 0
    horizontalAlignment: Text.AlignHCenter
    textFormat: Text.PlainText
    color: Qt.darker(root.foreground, 1.55)
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    elide: Text.ElideRight
  }
}
