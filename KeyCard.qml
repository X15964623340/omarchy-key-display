import QtQuick
import qs.Commons
import qs.Commons as Commons

// The card body: the last few key combinations as keycaps, each followed by
// what that shortcut does when Omarchy has it bound. The bar widget wraps it in
// a PopupCard; keeping it separate lets it be rendered on its own.
Column {
  id: card

  property var chips: []          // newest first: [{ keys, text, desc }]
  property bool armed: true

  width: Style.space(340)
  spacing: Style.space(10)

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  Item {
    width: card.width
    height: Math.max(headerRow.implicitHeight, status.implicitHeight)

    Row {
      id: headerRow
      anchors.verticalCenter: parent.verticalCenter
      spacing: Style.space(8)

      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "\u{F030C}"
        textFormat: Text.PlainText
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.title
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: strings.t("title")
        textFormat: Text.PlainText
        color: Commons.Color.popups.text
        font.family: Style.font.family
        font.pixelSize: Style.font.subtitle
        font.bold: true
      }
    }

    Text {
      id: status
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      text: card.armed ? strings.t("live") : strings.t("paused")
      textFormat: Text.PlainText
      color: card.armed ? Commons.Color.popups.text : Qt.alpha(Commons.Color.popups.text, 0.45)
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }

  Text {
    width: card.width
    visible: card.chips.length === 0
    text: card.armed ? strings.t("empty") : strings.t("pausedEmpty")
    textFormat: Text.PlainText
    color: Qt.alpha(Commons.Color.popups.text, 0.55)
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    elide: Text.ElideRight
  }

  Repeater {
    model: card.chips

    Column {
      id: entry

      property var chip: modelData
      readonly property bool newest: index === 0

      // Newest reads first; older combinations step back.
      opacity: newest ? 1 : Math.max(0.4, 0.85 - index * 0.12)
      spacing: Style.space(4)

      Row {
        spacing: Style.space(6)

        Repeater {
          model: entry.chip ? entry.chip.keys : []

          Rectangle {
            width: Math.max(Style.space(entry.newest ? 32 : 27), keyText.implicitWidth + Style.space(16))
            height: Style.space(entry.newest ? 30 : 24)
            radius: Style.space(5)
            color: Qt.alpha(Commons.Color.popups.text, 0.07)
            border.width: Math.max(1, Style.space(1))
            border.color: Qt.alpha(Commons.Color.popups.text, 0.28)

            Text {
              id: keyText
              anchors.centerIn: parent
              text: modelData
              textFormat: Text.PlainText
              color: Commons.Color.popups.text
              font.family: Style.font.family
              font.pixelSize: entry.newest ? Style.font.subtitle : Style.font.body
              font.bold: true
            }
          }
        }
      }

      Text {
        width: card.width
        visible: text !== ""
        text: entry.chip ? (entry.chip.desc || "") : ""
        textFormat: Text.PlainText
        color: entry.newest ? Commons.Color.accent : Qt.alpha(Commons.Color.popups.text, 0.6)
        font.family: Style.font.family
        font.pixelSize: entry.newest ? Style.font.body : Style.font.caption
        elide: Text.ElideRight
      }
    }
  }

  Text {
    width: card.width
    text: strings.t("hint")
    textFormat: Text.PlainText
    color: Qt.alpha(Commons.Color.popups.text, 0.5)
    font.family: Style.font.family
    font.pixelSize: Style.font.caption
    elide: Text.ElideRight
  }
}
