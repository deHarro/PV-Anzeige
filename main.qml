import QtQuick 2.15
import QtQuick.Window 2.15
import PowerNodeModel 1.0

// Anwendungsfenster; grafische Bearbeitung in MainContent.qml.
Window {
    id: window
    width: 404
    height: 560
    minimumWidth: width                         // prevent resizing
    maximumWidth: width
    minimumHeight: height
    maximumHeight: height
    opacity: 1
    visible: true
    color: PowerNodeModel.backgroundColor       // sehr helles Grau oder helles Rosa (bei Fehler) für Fensterhintergrund
    title: PowerNodeModel.windowTitle
    //    title: qsTr("PV-Anzeige")

    // Bestehende Aliase auch am Anwendungsfenster erhalten.
    property alias rectangle1: mainContent.rectangle1
    property alias rectangle4: mainContent.rectangle4
    property alias rectangle3: mainContent.rectangle3
    property alias rectangle2: mainContent.rectangle2
    property alias rectangle5: mainContent.rectangle5

    MainContent {
        id: mainContent
        anchors.fill: parent
    }
}
