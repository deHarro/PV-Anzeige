import QtQuick 2.15
import QtQuick.Controls 2.15

//import QtQuick
//import QtQuick.Controls

import QtGraphicalEffects 1.0                   // use this line when working with Qt 5
//  import Qt5Compat.GraphicalEffects               // use this line when working with Qt 6

import PowerNodeModel 1.0                       // Pointer to the code model

// Eigenstaendige GUI-Komponente fuer den Qt Quick Designer und die Anwendung.
Rectangle {
    id: root
    width: 404
    height: 560
    color: PowerNodeModel.backgroundColor

    property alias rectangle1: boxWallbox
    property alias rectangle4: boxGrid
    property alias rectangle3: boxHouseBackground
    property alias rectangle2: boxBattery
    property alias rectangle5: boxPV

    property real coordHouseX: 157
    property real coordHouseY: 140
    property real coordHouseW: 90
    property real coordHouseH: 270

    property real captionTextSize: 12           // Überschriften in allen Boxen
    property real faktor: 1                     // Faktor für die Darstellung der Wattzahl basierend auf 1-/3-phasig
    property real xval: 218                     // x-Offset für die Leistungswerte der WR
    property real yval: 8                       // y-Offset für die Leistungswerte der WR
    property real ydist: 5                      // y-Abstand für die Leistungswerte der WR

    property int controlHeight: 20

    // Gemeinsame Unterkante der Lade-Drawer, innerhalb des Fensters.
    property real chargeDrawerBottom: Math.min(root.height - 7,
                                         boxWallbox.y - 12 + Math.max(130, 0.205 * root.height))
    property int chargeDrawerStatusMargin: 5

    // Derselbe HA-Countdown wie bisher; nur die Darstellung in Sekunden.
    // Keine eigene Zeitbasis, keine Aenderung der HA-Umschaltlogik.
    property var haPauseMatch: /^Pause: ([0-9]+):([0-9]{2})$/.exec(PowerNodeModel.haControlStatus)
    property string haPauseSecondsText: haPauseMatch
                                       ? (Number(haPauseMatch[1]) * 60 + Number(haPauseMatch[2])) + " s"
                                       : ""
    property string haDrawerStatus: haPauseSecondsText.length > 0
                                    ? haPauseSecondsText : PowerNodeModel.haControlStatus

    // Elektrische WP-Momentanleistung in W; -1 = noch kein Messwert verfügbar.
    // Bis zur C++-Anbindung liefert nur das Designer-Dummymodell einen Wert.
    property real heatPumpPowerW: typeof PowerNodeModel.heatPumpPowerW === "number"
                                 ? PowerNodeModel.heatPumpPowerW : -1


    // Ford-Fahrzeugdaten aus evcc /api/state.
    // -1 steht fuer unbekannt, 0 ist ein gueltiger SoC.
    property real evSoc: typeof PowerNodeModel.evSoc === "number" ? PowerNodeModel.evSoc : -1
    property bool evSocValid: isFinite(evSoc) && evSoc >= 0 && evSoc <= 100
    property string evSocText: evSocValid ? Math.round(evSoc) + " %" : "-- %"
    property real evRange: PowerNodeModel.evRange
    property real evOdometer: PowerNodeModel.evOdometer
    function formatEVkm(value) {
        return isFinite(value) && value >= 0
                ? Number(value).toLocaleString(Qt.locale("de_DE"), "f", 0) + " km"
                : "-- km"
    }

    // Überlagerte Farben in der Haus-Box mit Texten und Bild
    Item {
        id: boxHouse
        x: coordHouseX
        y: coordHouseY
        width: coordHouseW
        height: coordHouseH

        Rectangle {
            id: outerBackground
            anchors.fill: parent
            radius: 15
            color: "Whitesmoke"

            Rectangle {
                id: innerFillArea
                anchors.fill: parent
                anchors.margins: 0
                radius:  15
                color: "Yellow"                 // wird nie angezeigt
                Item {
                    id: innerMaskSource
                    anchors.fill: parent
                    layer.enabled: true
                }
            }
        }

        Rectangle {
            objectName: "House"
            id: boxHouseBackground
            x: 0
            y: 0
            width: 90
            height: 270
            color: PowerNodeModel.homeColor
            //color: "#b3b3b3"                  // hellgrau, keine QML Basic/SVG color
            //color: "limegreen"                // Hellgrün
            radius: 15
            border.width: 0
            opacity: 1
            clip: false

        }

        Item {
            id: indicatorContainer
            anchors.fill: parent
            anchors.margins: 0

            layer.enabled: true
            layer.effect: OpacityMask {
                maskSource: innerFillArea
            }

            Item {
                anchors.fill: parent

                Rectangle {
                    id: rectangleGreen
                    anchors.left: parent.left
                    //                    anchors.top: parent.top
                    anchors.margins: 0
                    height: PowerNodeModel.homeTopGreenH
                    x: coordHouseX              // 157
                    y: 270 - PowerNodeModel.homeBotRedH - PowerNodeModel.homeTopGreenH
                    //                    y: coordHouseY              // 140
                    width: coordHouseW          //  90
                    visible: true
                    color: "FORESTGREEN"
                    opacity: 1
                    radius: 0
                    border.width: 0
                    clip: true
                }


                Rectangle {
                    id: rectangleRed
                    anchors.left: parent.left
                    y:  270 - PowerNodeModel.homeBotRedH
                    width: 90
                    height: PowerNodeModel.homeBotRedH
                    anchors.margins: 0
                    visible: true
                    color: "FIREBRICK"
                    opacity: 1
                    radius: 0
                    clip: true
                }

                Item {
                    id: textimage
                    x: 0
                    y: 0
                    Text {
                        id: text3
                        x: 1
                        y: 6
                        width: 88
                        height: 33
                        color: "#ffffff"
                        text: qsTr("Haus-verbrauch")
                        font.pixelSize: captionTextSize
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.WordWrap
                        font.bold: true
                    }

                    Image {
                        id: image1
                        x: 20
                        y: 105
                        width: 50
                        height: 48
                        scale: 1.2

                        source: "Icons/Haus2_weiss_transparent.png"
                        fillMode: Image.PreserveAspectFit
                    }

                    Text {
                        id: text9
                        x: 36
                        y: 78
                        color: "#ffffff"
                        text: qsTr("kW")
                        font.pixelSize: 12
                        horizontalAlignment: Text.AlignHCenter
                        minimumPixelSize: 14
                        font.bold: true
                    }

                    Text {
                        id: text13
                        x: 7
                        y: 46
                        width: 77
                        height: 26
                        // consumptionPower hängt an EDLD _und_ MBMD, 2022-05-26
                        color: PowerNodeModel.consumptionPowerfigures
                        //                        color: "#ffffff"
                        text: PowerNodeModel.consumptionPower
                        font.pixelSize: 23
                        horizontalAlignment: Text.AlignHCenter
                        font.family: "Arial"
                    }

                    // Wärmepumpe: elektrische Momentanleistung als Teil des Gesamtverbrauchs
                    Item {
                        id: heatPumpSection
                        x: 0
                        y: 150
                        width: 90
                        height: 120

                        // Stilisierte Außeneinheit (native QML-Elemente, ohne Bildressource)
                        Item {
                            id: heatPumpIcon
                            x: 18
                            y: 22
                            width: 54
                            height: 40
                            scale: 0.80

                            Rectangle {
                                x: 0; y: 0; width: 54; height: 35
                                radius: 4
                                color: "transparent"
                                border.color: "white"
                                border.width: 2
                            }
                            Rectangle {
                                x: 6; y: 4; width: 27; height: 27
                                radius: width / 2
                                color: "transparent"
                                border.color: "white"
                                border.width: 1

                                Rectangle {
                                    x: 13; y: 11; width: 10; height: 4
                                    radius: 2; color: "white"
                                    transformOrigin: Item.Left
                                    rotation: 0
                                }
                                Rectangle {
                                    x: 13; y: 11; width: 10; height: 4
                                    radius: 2; color: "white"
                                    transformOrigin: Item.Left
                                    rotation: 120
                                }
                                Rectangle {
                                    x: 13; y: 11; width: 10; height: 4
                                    radius: 2; color: "white"
                                    transformOrigin: Item.Left
                                    rotation: 240
                                }
                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 5; height: 5; radius: 2.5
                                    color: "white"
                                }
                            }
                            Rectangle { x: 39; y: 9; width: 9; height: 2; color: "white" }
                            Rectangle { x: 39; y: 16; width: 9; height: 2; color: "white" }
                            Rectangle { x: 39; y: 23; width: 9; height: 2; color: "white" }
                            Rectangle { x: 6; y: 35; width: 8; height: 4; radius: 1; color: "white" }
                            Rectangle { x: 40; y: 35; width: 8; height: 4; radius: 1; color: "white" }
                        }

                        Text {
                            id: heatPumpPowerText
                            x: 7
                            y: 65
                            width: 77
                            height: 26
                            color: "#ffffff"
                            text: isFinite(root.heatPumpPowerW) && root.heatPumpPowerW >= 0
                                  ? (root.heatPumpPowerW / 1000).toFixed(2) : "—"
                            font.pixelSize: 23
                            font.family: "Arial"
                            horizontalAlignment: Text.AlignHCenter
                        }
                        Text {
                            id: heatPumpPowerUnit
                            x: 1
                            y: 96
                            width: 88
                            color: "#ffffff"
                            text: qsTr("kW")
                            font.pixelSize: 12
                            font.bold: true
                            horizontalAlignment: Text.AlignHCenter
                        }
                    }

                }

            }

        }

    }



    Rectangle {
        objectName: "PV-Generators"
        id: boxPV
        x: 42
        y: 25
        width: 320
        height: 90
        opacity: 1
        visible: true
        color: PowerNodeModel.generatorColor
        //color: "#b3b3b3"                  // hellgrau, keine QML Basic/SVG color
        //color: "limegreen"                // Hellgrün
        radius: 15
        border.color: "#00000000"
        border.width: 0
        clip: false

        Rectangle {
            id: rectangleHintergrundSonne
            x: 9
            y: 7
            width: 74
            height: 74
            radius: 37
            color: PowerNodeModel.sunBGColor
            z: -0
            clip: false
        }

        Text {
            id: text1
            x: 114
            y: 6
            width: 92
            height: 23
            color: "#ffffff"
            text: "PV-Erzeugung"
            font.pixelSize: captionTextSize
            horizontalAlignment: Text.AlignHCenter
            font.bold: true
            textFormat: Text.RichText
        }
        Text {
            id: text7
            x: 151
            y: 67
            color: "#ffffff"
            text: qsTr("kW")
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            minimumPixelSize: 14
            font.bold: true
        }
        Text {
            id: text11
            x: 114
            y: 32
            width: 92
            height: 26
            color: typeof PowerNodeModel.MBMDfigures !== "undefined" ? PowerNodeModel.MBMDfigures : "white"
            //            color: "#ffffff"
//            text: (PowerNodeModel.generatorPowerTotal / 1000).toFixed(2)
            text: PowerNodeModel.generatorPowerTotal
            font.pixelSize: 23
            horizontalAlignment: Text.AlignHCenter
            font.family: "Arial"
        }
        Image {
            id: image3
            x: 4
            y: 6
            width: 83
            height: 78
            //            source: "Icons/Sonne_weiss_transparent.png"
            source: PowerNodeModel.sunColor
            fillMode: Image.PreserveAspectFit
            //            rotation: 22.5    // Startwert
            rotation: PowerNodeModel.sunAngle

            RoundButton {
                width: 70
                height: 70
                text: ""
                anchors.verticalCenter: parent.verticalCenter
                z: 1
                flat: true
                anchors.horizontalCenter: parent.horizontalCenter
                activeFocusOnTab: false
                hoverEnabled: true
                visible: true
                opacity: 0

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                }

                ToolTip{
                    // ToolTip anzeigen, wenn die Maus über der MouseArea ist
                    visible: mouseArea.containsMouse
                    delay: 500                                // Optional: waits 0.5s before showing
                    text: PowerNodeModel.openVersionInfoMsg()
                    width: 180
                    padding: 20
                    // topPadding: 0
                    x: mouseArea.mouseX + 15
                    y: mouseArea.mouseY + 15
                }
            }
        }

        Button {    // Button auf den WR-Momentanwerten, startet PopUp MsgBox mit den Erträgen
            x: 216
            y: 6
            width: 94
            height: 78
            text: ""
            z: 1
            flat: true
            onClicked: PowerNodeModel.openPopUpMsg()
            opacity: 0
        }

        Item {                          // Zusammenfassung der WR-Angaben
            x: xval
            Column {                                        // PV-Flächen
                y: yval
                spacing: ydist
                Text {
                    id: text22
                    color: "#ffffff"
                    text: qsTr("Dach N")
                    font.pixelSize: 12
                }
                Text {
                    id: text52
                    color: "#ffffff"
                    text: qsTr("Dach S")
                    font.pixelSize: 12
                }
                Text {
                    id: text23
                    color: "#ffffff"
                    text: qsTr("Gaube")
                    font.pixelSize: 12
                }
                Text {
                    id: text24
                    color: "#ffffff"
                    text: qsTr("Garage")
                    font.pixelSize: 12
                }
            }
            Column {                                        // Werte
                y: yval
                spacing: ydist
                x: 48
                Text {
                    id: text25
                    color: typeof PowerNodeModel.MBMDfigures !== "undefined" ? PowerNodeModel.MBMDfigures : "white"
                    text: PowerNodeModel.generatorPowerDachN
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignRight
                }
                Text {
                    id: text53
                    color: typeof PowerNodeModel.MBMDfigures !== "undefined" ? PowerNodeModel.MBMDfigures : "white"
                    text: PowerNodeModel.generatorPowerDachS
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignRight
                }
                Text {
                    id: text27
                    color: typeof PowerNodeModel.MBMDfigures !== "undefined" ? PowerNodeModel.MBMDfigures : "white"
                    text: PowerNodeModel.generatorPowerGaube
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignRight
                }
                Text {
                    id: text30
                    color: typeof PowerNodeModel.MBMDfigures !== "undefined" ? PowerNodeModel.MBMDfigures : "white"
                    text: PowerNodeModel.generatorPowerGarage
                    font.pixelSize: 12
                    horizontalAlignment: Text.AlignRight
                }
            }
            Column {                                        // Einheiten
                y: yval
                spacing: ydist
                x: 76
                Text {
                    id: text26
                    color: "#ffffff"
                    text: qsTr("kW")
                    font.pixelSize: 12
                }

                Text {
                    id: text54
                    color: "#ffffff"
                    text: qsTr("kW")
                    font.pixelSize: 12
                }

                Text {
                    id: text29
                    width: 17
                    color: "#ffffff"
                    text: qsTr("kW")
                    font.pixelSize: 12
                }

                Text {
                    id: text32
                    color: "#ffffff"
                    text: qsTr("kW")
                    font.pixelSize: 12
                }
            }
        }

        // Drawer 1 für die Ertragswerte
        // kleiner grauer Punkt als Hint wo mit der Maus gezogen werden muss, damit der Drawer aufgeht
        Rectangle {
            x: 339
            y: 45 - width*0.5
            width: 10
            height: width
            color: "#d4d4d4"
            radius: width*0.5
        }

        // kleiner Kreis als Hint wo mit der Maus geklickt werden muss, damit der Drawer aufgeht
        RoundButton {
            width: 50
            height: width
            x: 339 - width*0.5
            y: 45 - width*0.5
            z: 1
            flat: true
            opacity: 0
            onClicked: drawerPVEnergy.open()
        }

        // Mit Mausklick die Ertragswerte einblenden
        Drawer {
            id: drawerPVEnergy
            y: boxPV.y - 12                // -- das muss zu root.height passen -> auf SonnenBox zentriert
            width: 0.66 * root.width
            height: 0.205 * root.height       // -- root.height -> und der Abstand zu den Markierungen passt
            dragMargin: 0       // 0.1 * root.width   // prevent drawer from being dragged
            edge: Qt.RightEdge
            interactive: true
            dim: false                          // enable closing by clicking outside of drawer area

            background: Button {                // enable closing by clicking inside of drawer area
                Rectangle {
                    x: 1
                    width: parent.width - 2
                    y: 1
                    height: parent.height - 2
                    color: "#00ac00"            // LIMEGREEN
                }
                onClicked: drawerPVEnergy.close()
            }
            // <pre> bewirkt, dass mehrere Leerzeichen nicht zu Einem zusammengefasst werden -> Formatierung der Zeilen
            Label {
                color: "white"
                width: parent.width - 20        // kleiner Rand um den Text herum
                height: parent.height - 20
                minimumPointSize: 10
                font.pointSize: 60
                fontSizeMode: Text.Fit          // formatfüllend anzeigen
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter

                text: "<pre><b>" +
                     "Ertragswerte der Wechselrichter" + "<br>" +
                     "Dach Nord: " + PowerNodeModel.generatorDachNEnergy  + " kWh<br>" +
                     "Dach Süd:  " + PowerNodeModel.generatorDachSEnergy  + " kWh<br>" +
                     "Gaube:     " + PowerNodeModel.generatorGaubeEnergy  + " kWh<br>" +
                     "Garage:    " + PowerNodeModel.generatorGarageEnergy + " kWh<br>" +
                     "Gesamt:    " + PowerNodeModel.genTotalEnergy + " MWh" +
                     "</b></pre>";
            }
        }
    }


    Rectangle {     // Wallbox
        objectName: "Wallbox"
        id: boxWallbox              // WallBox
        x: 42
        y: 435
        width: 320
        height: 90
        color: PowerNodeModel.wallboxColor
        //color: "#b3b3b3"          // hellgrau, keine QML Basic/SVG color
        //color: "dodgerblue"       // #1e90ff
        //color: "#0A7CEB"          // um -20 dunkleres "dogerblue"
        radius: 15
        border.width: 0

        Text {
            id: text5
            x: 120
            y: 6
            width: 81
            height: 33
            color: "#ffffff"
            text: qsTr("Ladeleistung")
            font.pixelSize: captionTextSize
            wrapMode: Text.WordWrap
            font.bold: true
        }

        Text {          // ChargeMode (OFF, SURPLUS, QUICK, MANUAL)
            id: text51
            x: 220      // war 220
            y: 8
            width: 70
            color: "#ffffff"
            text: PowerNodeModel.chargeMode
            font.pixelSize: 11
            horizontalAlignment: Text.AlignHCenter
        }

        Text {          // usedPhases (1, 3)
            id: text56
//            x: 180
            x: PowerNodeModel.activeDataProvider == "EVCC" ? 22 : 180   // bei EVCC Phasen links anzeigen
            y: 8
            width: 70
            color: "#ffffff"
            text: PowerNodeModel.usedPhases
            //text: "P"
            font.pixelSize: PowerNodeModel.activeDataProvider == "EVCC" ? 12 : 11 // bei EVCC 12 Pix hoch
            horizontalAlignment: Text.AlignHLeft
        }

        // Countdown-Anzeige: HA-Phasenumschaltpause am bisherigen Countdown-Platz
        Text {
            id: text56a
            x: 75
            y: 8
            width: 35
            color: "#ffffff"
            text: root.haPauseSecondsText
            font.pixelSize: PowerNodeModel.activeDataProvider == "EVCC" ? 12 : 11 // bei EVCC 12 Pix hoch
            horizontalAlignment: Text.AlignHCenter
            visible: root.haPauseSecondsText.length > 0
        }

        Image {
            id: image14a
            x: 83
            y: 24
            width: 20
            height: 20
            source: PowerNodeModel.visibleSun ? "Icons/PV_rising_green_big.png" : "Icons/PV_falling_red_big.png"
            visible: false // Altes evcc-Sonnensymbol bleibt deaktiviert
            fillMode: Image.PreserveAspectFit
            //visible: PowerNodeModel.activeDataProvider == "EVCC" ? PowerNodeModel.CountdownRunning : false
            //visible: PowerNodeModel.visibleSun
            //visible: false
        }
        // Ende Countdown-Anzeige

        Text {
            id: text6
            x: 149
            y: 68
            color: "#ffffff"
            text: qsTr("kW")
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            minimumPixelSize: 14
            font.bold: true
        }
        Text {
            id: text15
            x: 7
            y: 32
            width: 77
            height: 26
            color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
            //            color: "#ffffff"
            text: PowerNodeModel.chargingPower
            font.pixelSize: 23
            horizontalAlignment: Text.AlignHCenter
            anchors.horizontalCenterOffset: -1
            font.family: "Arial"
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Image {
            id: image5
            x: 207
            y: 21
            width: 104
            height: 49
            //            source: "Icons/electric-car-icon_steckt_weiss_transparent.png"
            source: PowerNodeModel.wallboxCar
            fillMode: Image.PreserveAspectFit
            mirror: true
        }

        // SoC-Strasse unter der Karosserie (ohne Stecker); Position je nach Bilddatei.
        // Die Angaben beziehen sich auf die gespiegelte Darstellung in image5.
        Item {
            id: evSocOverlay
            x: image5.x
            y: image5.y
            width: image5.width
            height: image5.height
            property string carSource: image5.source.toString()
            property bool realCar: carSource.indexOf("_real_") !== -1
            property bool unplugged: carSource.indexOf("_steckt_") === -1
            property real bodyCenterX: realCar ? 42 : (unplugged ? 48 : 40)

            // Ladezustand als duenne zweifarbige Strasse unter dem Fahrzeug.
            Rectangle {
                id: evSocRoad
                width: evSocOverlay.realCar ? 82 : 59
                height: 3
                x: Math.round(evSocOverlay.bodyCenterX - width / 2)
                y: 45
                color: "#a0a0a0"
                Rectangle {
                    width: parent.width * (root.evSocValid ? root.evSoc / 100 : 0)
                    height: parent.height
                    color: PowerNodeModel.evSocStale ? "#8abf8d" : "#00ff21"
                }
            }
        }

        Image {
            id: image4
            x: 8
            y: 32
            width: 76
            height: 33
            //            source: "Icons/electric-scooter_icon_steckt_weiss_transparent_rad.png"
            source: PowerNodeModel.wallboxScoot
            fillMode: Image.PreserveAspectFit
        }

        Text {
            id: text16
            x: 12
            y: 71
            color: "#ffffff"
            text: qsTr("Zuletzt:")
            font.pixelSize: 12
        }
        Text {
            id: text17
            x: 51
            y: 71
            width: 40
            height: 14
            color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
            //            color: "#ffffff"
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
//            text: (PowerNodeModel.sessionEnergy / 1000).toFixed(3)
            text: PowerNodeModel.sessionEnergy
        }
        Text {
            id: text18
            x: 96
            y: 71
            color: "#ffffff"
            text: qsTr("kWh")
            font.pixelSize: 12
        }
        Text {
            id: text19
            x: 190
            y: 71
            color: "#ffffff"
            text: qsTr("Gesamt:")
            font.pixelSize: 12
        }
        Text {
            id: text20
            x: 236
            y: 71
            width: 50
            height: 14
            color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
            //            color: "#ffffff"
//            text: (PowerNodeModel.chargedEnergy / 1000).toFixed(2)
            text: PowerNodeModel.chargedEnergy
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
        }
        Text {
            id: text21
            x: 288
            y: 71
            color: "#ffffff"
            text: qsTr("kWh")
            font.pixelSize: 12
        }

        Text {
            id: text43
            x: 12
            y: 6
            color: "#ffffff"
            visible: PowerNodeModel.activeDataProvider == "EVCC" ? false : true
            text: qsTr("Eval.Pts:")
            font.pixelSize: 12
        }

        Text {
            id: text44
            x: 60
            y: 6
            width: 16
            height: 14
            color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
            visible: PowerNodeModel.activeDataProvider == "EVCC" ? false : true
            //            color: "#ffffff"
            text: PowerNodeModel.evalPoints.toFixed(0)
            font.pixelSize: 12
            horizontalAlignment: Text.AlignLeft
        }

        Image {
            id: image14
            x: 292
            y: 4
            width: 20
            height: 18
            source: "Icons/WLAN_weiss_transparent.png"
            fillMode: Image.PreserveAspectFit
            visible: PowerNodeModel.visibleComm
        }

        Button {        // change picture of car/scooter (real/icon)
            x: 12
            y: 5
            width: 298
            height: 34
            text: ""
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 0
            anchors.horizontalCenterOffset: 3
            z: 1
            flat: true
            anchors.horizontalCenter: parent.horizontalCenter
            activeFocusOnTab: false
            hoverEnabled: false
            visible: true
            onClicked: PowerNodeModel.switchEVIcons()
            opacity: 0
        }   // \drawerPVEnergy
        // \Drawer für Ertragswerte


        // Drawer 2 für Auswahl ChargeMode
            // kleiner grauer Punkt als Hint wo mit der Maus geklickt werden muss, damit der Drawer aufgeht
            Rectangle {
                x: 339
                y: 45 - width*0.5
                width: 10
                height: width
                color: "#d4d4d4"
                radius: width*0.5
            }

        // unsichtbarer Kreis für Mausklick damit der Drawer aufgeht
            RoundButton {
                width: 50
                height: width
                x: 339 - width*0.5
                y: 45 - width*0.5
                z: 1
                flat: true
                opacity: 0
                onClicked: drawerChargeMode.open()
            }

            // Mit Mausklick die ChargeMode Alternativen einblenden
            Drawer {
                id: drawerChargeMode
                padding: 0
                x: 50
                y: root.chargeDrawerBottom - height // Gemeinsame Unterkante
                width: 0.66 * root.width
                height: Math.max(143, 0.214 * root.height)        // -- Höhe leicht erhöht für die zusätzlichen Buttons
                dragMargin: 0       // 0.1 * root.width   // prevent drawer from being dragged
                edge: Qt.RightEdge
                interactive: true
                dim: false                        // enable closing by clicking outside of drawer area

                background: Button {                // enable closing by clicking inside of drawer area
                    Rectangle {
                        x: 1
                        width: parent.width - 2
                        y: 1
                        height: parent.height - 2
                        color: "#00ac00"            // LIMEGREEN
                    }
                    onHoveredChanged: PowerNodeModel.showChargeMode()   // Buttontext bei open drawer aktualisieren
                    onClicked: drawerChargeMode.close()
                }

                // 1. OFF
                Button {
                    x: 20
                    y: 10
                    width: 100
                    height: 16
                    text: "OFF"
                    z: 1
                    flat: false
                    activeFocusOnTab: false
                    hoverEnabled: true
                    visible: true
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.changeChargeMode("OFF")
                }
                // 2. QUICK
                Button {
                    x: 20
                    y: 30
                    width: 100
                    height: 16
                    text: "QUICK"
                    z: 1
                    flat: false
                    activeFocusOnTab: false
                    hoverEnabled: true
                    visible: true
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.changeChargeMode("QUICK")
                }
                // 3. SURPLUS
                Button {
                    x: 20
                    y: 50
                    width: 100
                    height: 16
                    text: "SURPLUS"
                    z: 1
                    flat: false
                    activeFocusOnTab: false
                    hoverEnabled: true
                    visible: true
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.changeChargeMode("SURPLUS")
                }

                // 4. Überschrift für Always Charge
                Text {
                    x: 20
                    y: 74
                    width: 100
                    height: 16
                    text: "Always Charge"
                    color: "white"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    verticalAlignment: Text.AlignVCenter
                }
                // 5. Die drei Always-Charge Optionen (ON, OFF, ONCE) nebeneinander
                Button {
                    x: 20
                    y: 94
                    width: 45
                    height: 16
                    text: "OFF"
                    z: 1
                    flat: false
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.changeAlwaysCharge("off")
                }
                Button {
                    x: 70
                    y: 94
                    width: 45
                    height: 16
                    text: "ON"
                    z: 1
                    flat: false
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.changeAlwaysCharge("on")
                }
                Button {
                    x: 120
                    y: 94
                    width: 45
                    height: 16
                    text: "ONCE"
                    z: 1
                    flat: false
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.changeAlwaysCharge("once")
                }

                Text {          // Überschrift
                    id: text51drawer
                    x: 160
                    y: 10
                    width: 70
                    color: "white"
                    text: "Charge Mode"
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                }
                Text {          // ChargeMode Anzeige
                    id: text51drawer1
                    x: 160
                    y: 40
                    width: 70
                    color: "white"
                    text: PowerNodeModel.chargeMode
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                }
                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 5
                    anchors.rightMargin: 5
                    anchors.bottomMargin: root.chargeDrawerStatusMargin
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 11
                    color: "#fff0a0"
                    text: root.haDrawerStatus
                    visible: text.length > 0
                    elide: Text.ElideRight
                }
            }   // \drawerChargeMode
        // \Drawer für Auswahl ChargeMode

        // Drawer 3 für Auswahl Manual ChargeCurrent und Phasenanzahl
            // kleiner grauer Punkt als Hint wo mit der Maus gezogen werden muss, damit der Drawer aufgeht
            Rectangle {
                x: -27
                y: 45 - width*0.5
                width: 10
                height: width
                color: "#d4d4d4"
                radius: width*0.5
            }

            // kleiner Kreis als Hint wo mit der Maus geklickt werden muss, damit der Drawer aufgeht
            RoundButton {
                width: 50
                height: width
                x: -27 - width*0.5
                y: 45 - width*0.5
                z: 1
                flat: true
                opacity: 0
                onClicked: drawerChargeCurrent.open()
            }

            // Mit Mausklick die ManualCurrent Alternativen einblenden
            Drawer {
                id: drawerChargeCurrent
                padding: 0
                y: root.chargeDrawerBottom - height // Gemeinsame Unterkante
                width: 0.66 * root.width
                height: Math.max(130, 0.205 * root.height)       // -- root.height -> und der Abstand zu den Markierungen passt
                dragMargin: 0       // 0.1 * root.width   // prevent drawer from being dragged
                edge: Qt.LeftEdge
                interactive: true
                dim: false                          // enable closing by clicking outside of drawer area

                background: Button {                // enable closing by clicking inside of drawer area
                    Rectangle {
                        x: 1
                        width: parent.width - 2
                        y: 1
                        height: parent.height - 2
                        color: "#00ac00"            // LIMEGREEN
                    }
                    onClicked: drawerChargeCurrent.close()
                }

        // Festlegung des Manual Charge Current in 3 Stufen (6, 12, 18 A), 2025-06-18 - in 4 Stufen (32 A -> 11 kW)
                Button {        // change ManualCurrent der Wallbox
                    x: 20
                    y: 10
                    width: 100
                    height: 16
                    //text: "6A = " + 1380 * faktor + " W"
                    text: "6A"
                    z: 1
                    flat: false
                    activeFocusOnTab: false
                    hoverEnabled: true
                    onHoveredChanged: PowerNodeModel.showManualCurrent()    // set to 6A = 1380 W
                    visible: true
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.setManualCurrent(6000)
                }
                Button {        // change ManualCurrent der Wallbox
                    x: 20
                    y: 30
                    width: 100
                    height: 16
                    //text: "12A = " + 2760 * faktor + " W"
                    text: "12A"
                    z: 1
                    flat: false
                    activeFocusOnTab: false
                    hoverEnabled: true
                    onHoveredChanged: PowerNodeModel.showManualCurrent()    // set to 12A = 2760 W
                    visible: true
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.setManualCurrent(12000)
                }
                Button {        // change ManualCurrent der Wallbox
                    x: 20
                    y: 50
                    width: 100
                    height: 16
                    //text: "18A = " + PowerNodeModel.manualCurrentS + " W"
                    text: "18A"
                    z: 1
                    flat: false
                    activeFocusOnTab: false
                    hoverEnabled: true
                    onHoveredChanged: PowerNodeModel.showManualCurrent()    // set to 18A = 4140 W
                    visible: true
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.setManualCurrent(18000)
                }

                Button {        // change ManualCurrent der Wallbox
                    x: 20
                    y: 70
                    width: 100
                    height: 16
                    //text: "32A = " + 7360 * faktor + " W"
                    text: "32A"
                    z: 1
                    flat: false
                    activeFocusOnTab: false
                    hoverEnabled: true
                    onHoveredChanged: PowerNodeModel.showManualCurrent()    // set to 18A = 4140 W
                    visible: true
                    enabled: PowerNodeModel.haControlAllowed
                    onClicked: PowerNodeModel.setManualCurrent(32000)
                }

                Text {          // Überschrift
                    id: text51drawer3
                    x: 160
                    y: 10
                    width: 70
                    color: "white"
                    text: "Manual Current"
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                }
                Text {          // manual Power (1380 W, 2760 W, 4140 W), 7360 W, bzw. jeweils das dreifache bei 3-phasiger Ladung
                    id: text55drawer3
                    x: 160
                    y: 35
                    width: 70
                    color: "white"
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                  text: PowerNodeModel.manualCurrentS
                    // Die Berechnung für die Anzeige in der GUI passiert hier in QML.
                    // Der eigentliche Wert wird, basierend auf den Übergaben von PV-Anzeige, von SmartCharger bestimmt.
//                    text: (PowerNodeModel.manualCurrent  / 1000 * 230 / 1000 * faktor).toFixed(2) + " kW max."
                    horizontalAlignment: Text.AlignHCenter
                }

        // Festlegung der Phasenanzahl mit der geladen wird
                Item {                  // group of radio buttons
                    x: 124
                    y: 49
                    RadioButton {       // automatisch
                        x: 0
                        y: 0
                        scale: 0.4
                        autoExclusive: false
                        enabled: PowerNodeModel.haControlAllowed && PowerNodeModel.haAutoEnabled
                        checked: PowerNodeModel.haPhaseSelection === 0
                        Text {
                            x: 60
                            font.pixelSize: 32
                            font.weight: Font.DemiBold
                            color: "white"
                            text: qsTr("automatisch")
                        }
                        onClicked: {
                            checked = Qt.binding(function() { return PowerNodeModel.haPhaseSelection === 0; });
                            PowerNodeModel.setChargerPhases(0);
                        }
                    }
                    RadioButton {       // 1-phasig
                        x: 0
                        y: 15
                        scale: 0.4
                        autoExclusive: false
                        enabled: PowerNodeModel.haControlAllowed
                        checked: PowerNodeModel.haPhaseSelection === 1
                        Text {
                            x: 60
                            font.pixelSize: 32
                            font.weight: Font.DemiBold
                            color: "white"
                            text: qsTr("1-phasig")
                        }
                        onClicked: {
                            checked = Qt.binding(function() { return PowerNodeModel.haPhaseSelection === 1; });
                            PowerNodeModel.setChargerPhases(1);
                        }
                    }
                    RadioButton {       // 3-phasig
                        x: 0
                        y: 30
                        scale: 0.4
                        autoExclusive: false
                        enabled: PowerNodeModel.haControlAllowed
                        checked: PowerNodeModel.haPhaseSelection === 3
                        Text {
                            x: 60
                            color: "white"
                            font.pixelSize: 32
                            font.weight: Font.DemiBold
                            text: qsTr("3-phasig")
                        }
                        onClicked: {
                            checked = Qt.binding(function() { return PowerNodeModel.haPhaseSelection === 3; });
                            PowerNodeModel.setChargerPhases(3);
                        }
                    }
                }
                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 5
                    anchors.rightMargin: 5
                    anchors.bottomMargin: root.chargeDrawerStatusMargin
                    horizontalAlignment: Text.AlignHCenter
                    font.pixelSize: 11
                    color: "#fff0a0"
                    text: root.haDrawerStatus
                    visible: text.length > 0
                    elide: Text.ElideRight
                }
            }   // \drawerChargeCurrent
        // \Drawer für Auswahl Manual ChargeCurrent und Phasenanzahl

//        Text {
//            id: text50
//            x: 75
//            y: 6
//            width: 25
//            height: 14
//            text: PowerNodeModel.evalCountDown.toFixed(0)
//            font.pixelSize: 12
//            horizontalAlignment: Text.AlignRight
//        }
    }   // \Rectangle Wallbox

    // Drawer 5: Ford-Fahrzeugdetails. Trigger unter dem Fahrzeug, nicht neben
    // dem Trigger fuer den Lademodus. Relative Randposition wie rechts (24/42).
    Rectangle {
        id: evDetailsHint
        width: 10
        height: width
        radius: width / 2
        color: "#d4d4d4"
        x: Math.round(boxWallbox.x + image5.x + 43 - width / 2)
        y: Math.round(boxWallbox.y + boxWallbox.height
                      + (root.height - boxWallbox.y - boxWallbox.height) * 24 / 42
                      - height / 2)
    }

    // Unsichtbarer Rechteck-Button: SoC-Balken und grauer Punkt.
    Button {
        id: evDetailsButton
        x: boxWallbox.x + evSocOverlay.x + evSocRoad.x - 4
        y: boxWallbox.y + evSocOverlay.y + evSocRoad.y - 3
        width: evSocRoad.width + 8
        height: root.height - y
        z: 2
        flat: true
        activeFocusOnTab: false
        hoverEnabled: true
        background: Item {}
        contentItem: Item {}
        onClicked: drawerEVDetails.open()

        ToolTip.visible: evDetailsButton.hovered && !drawerEVDetails.visible
        ToolTip.delay: 350
        ToolTip.timeout: -1
        ToolTip.text: root.evSocText
    }

    // Mit Mausklick die Fahrzeugdetails einblenden.
    Drawer {
        id: drawerEVDetails
        // Feste Koordinaten im Fenster, unabhaengig vom Zustand anderer Drawer.
        // Unterkante wie bei den beiden Lade-Drawern.
        parent: root
        y: Math.max(0, root.chargeDrawerBottom - height)
        width: 0.66 * root.width
        height: 484
        dragMargin: 0       // prevent drawer from being dragged
        edge: Qt.RightEdge
        interactive: true
        dim: false                          // enable closing by clicking outside of drawer area
        padding: 0

        background: Button {                // enable closing by clicking inside of drawer area
            Rectangle {
                x: 1
                width: parent.width - 2
                y: 1
                height: parent.height - 2
                color: "#1675bc"
            }
            onClicked: drawerEVDetails.close()
        }

        // SoC bevorzugt aus evcc, Fahrzeugzustand aus dem lokalen HA-Cache.
        Column {
            id: evDetailsColumn
            anchors.fill: parent
            anchors.margins: 14
            spacing: 7
            property var details: PowerNodeModel.evHaDetails || ({})
            property bool stale: PowerNodeModel.evHaStale
            property color good: "#00ff21"
            property color bad: "#ff746d"
            property color unknown: "#b3c5d3"
            property color old: "#ffd36a"

            function element(list, i) {
                return list && i < list.length ? list[i] : null
            }
            function statusColor(value, ok, wrong) {
                if (value !== ok && wrong.indexOf(value) < 0) return unknown
                if (stale) return old
                return value === ok ? good : bad
            }
            function openingColor(value) {
                return statusColor(value, "CLOSED", ["OPEN", "AJAR"])
            }
            function windowColor(value) {
                return statusColor(value, 0, [1])
            }
            function allEqual(list, expected) {
                if (!list || list.length !== 4) return false
                for (var i = 0; i < 4; ++i)
                    if (list[i] !== expected) return false
                return true
            }
            function lockText() {
                if (details.lock === "LOCKED" && allEqual(details.locks, "LOCKED") && details.tailgateLock === "LOCKED")
                    return "Fahrzeug verriegelt"
                if (details.lock === "UNLOCKED" || details.tailgateLock === "UNLOCKED" || (details.locks && details.locks.indexOf("UNLOCKED") >= 0))
                    return "Nicht vollständig verriegelt"
                return "Verriegelung unbekannt"
            }
            function openingsText() {
                var d = details.doors, w = details.windows
                if (allEqual(d, "CLOSED") && allEqual(w, 0) && details.hood === "CLOSED" && details.tailgate === "CLOSED")
                    return "Türen, Fenster und Klappen zu"
                if ((d && (d.indexOf("OPEN") >= 0 || d.indexOf("AJAR") >= 0)) || (w && w.indexOf(1) >= 0)
                        || details.hood === "OPEN" || details.hood === "AJAR" || details.tailgate === "OPEN" || details.tailgate === "AJAR")
                    return "Tür, Fenster oder Klappe offen"
                return "Öffnungszustand unbekannt"
            }
            function tireText(i) {
                var v = element(details.tires, i)
                // Einheit muss von HA stammen; keine implizite Umrechnung.
                return typeof v === "string" && v.indexOf("bar") >= 0 ? v : ""
            }
            Text {
                text: "Ford Capri"
                color: "white"
                font.pixelSize: 16
                font.bold: true
            }
            Item {
                width: parent.width
                height: 36
                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.evSocText
                    color: PowerNodeModel.evSocStale ? evDetailsColumn.old : "white"
                    font.pixelSize: 30
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.formatEVkm(root.evRange)
                    color: PowerNodeModel.evRangeStale ? evDetailsColumn.old : "white"
                    font.pixelSize: 30
                    horizontalAlignment: Text.AlignRight
                }
            }
            // SoC und Ladelimit sind bewusst getrennt: Der gruene Balken
            // zeigt weiterhin den Ist-SoC, nur der weisse Marker ist bedienbar.
            Item {
                id: evLimitBar
                width: parent.width
                height: 38
                property int draft: -1
                property int confirmed: PowerNodeModel.evLimitSoc
                property int requested: PowerNodeModel.evLimitRequested
                property int shown: limitMouse.pressed && draft >= 0 ? draft
                                    : requested >= 0 ? requested : confirmed
                property bool canEdit: PowerNodeModel.evLimitAllowed
                function limitAt(px) {
                    return Math.max(5, Math.min(100,
                           5 * Math.round(20 * (px - limitTrack.x) / limitTrack.width)))
                }

                Rectangle {
                    id: limitTrack
                    x: 8; y: 10
                    width: parent.width - 16; height: 8
                    radius: 2
                    color: "#a0a0a0"
                    Rectangle {
                        height: parent.height
                        x: parent.width * (root.evSocValid ? root.evSoc / 100 : 0)
                        width: root.evSocValid && evLimitBar.shown >= 0
                               ? Math.max(0, parent.width * (evLimitBar.shown - root.evSoc) / 100) : 0
                        color: "#6eae79"
                    }
                    Rectangle {
                        height: parent.height
                        width: parent.width * (root.evSocValid ? root.evSoc / 100 : 0)
                        color: PowerNodeModel.evSocStale ? "#8abf8d" : "#00ff21"
                    }
                }
                Rectangle {
                    visible: evLimitBar.shown >= 0
                    x: limitTrack.x + limitTrack.width * Math.max(0, evLimitBar.shown) / 100 - width / 2
                    y: 2; width: 5; height: 23; radius: 2
                    color: evLimitBar.requested >= 0 ? evDetailsColumn.old
                           : evLimitBar.canEdit ? "white" : "#d1e5f5"
                    border.color: "#263646"; border.width: 1
                }
                MouseArea {
                    id: limitMouse
                    anchors.left: parent.left; anchors.right: parent.right
                    y: 0; height: 27
                    enabled: evLimitBar.canEdit
                    hoverEnabled: true
                    preventStealing: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: evLimitBar.draft = evLimitBar.limitAt(mouse.x)
                    onPositionChanged: if (pressed) evLimitBar.draft = evLimitBar.limitAt(mouse.x)
                    onReleased: {
                        var target = evLimitBar.limitAt(mouse.x)
                        evLimitBar.draft = -1
                        if (evLimitBar.canEdit && target !== evLimitBar.confirmed)
                            PowerNodeModel.setEVLimitSoc(target)
                    }
                    onCanceled: evLimitBar.draft = -1
                }
                Text {
                    anchors.left: parent.left; anchors.bottom: parent.bottom
                    font.pixelSize: 11; font.bold: true
                    color: evLimitBar.requested >= 0 ? evDetailsColumn.old : "white"
                    text: "Limit: " + (evLimitBar.shown >= 0 ? evLimitBar.shown + " %" : "-- %")
                }
                Text {
                    anchors.right: parent.right; anchors.bottom: parent.bottom
                    font.pixelSize: 10
                    color: PowerNodeModel.evLimitError.length > 0 || evLimitBar.shown > 80
                           ? evDetailsColumn.old : "#d1e5f5"
                    text: evLimitBar.requested >= 0 ? "Warte auf evcc..."
                          : PowerNodeModel.evLimitError.length > 0 ? "Nicht bestätigt"
                          : !evLimitBar.canEdit ? (evLimitBar.confirmed < 0 ? "Capri / evcc nicht bereit" : "evcc nicht bereit")
                          : evLimitBar.shown > 80 ? "EV-Limit beachten" : "evcc"
                }
                ToolTip.visible: limitMouse.containsMouse && !limitMouse.pressed
                ToolTip.delay: 700
                ToolTip.text: "Ladelimit für diese Ladesitzung (5-%-Schritte).\n"
                              + "Über 80 % ggf. Ladelimit im Capri erhöhen."
                              + (PowerNodeModel.evLimitError.length > 0 ? "\n" + PowerNodeModel.evLimitError : "")
            }
            Text {
                text: "Kilometerstand: " + root.formatEVkm(root.evOdometer)
                color: PowerNodeModel.evOdometerStale ? evDetailsColumn.old : "white"
                font.pixelSize: 12
            }
            Rectangle { width: parent.width; height: 1; color: "#6699c4" }
            // Draufsicht: schlankere Karosserie, Fahrtrichtung nach oben.
            // Karosserie und Scheiben sind eine statische PNG-Grafik, die Statusmarker
            // bleiben eigenstaendige, dynamisch gebundene QML-Elemente.
            Item {
                id: carDiagram
                width: parent.width
                height: 184
                Item {
                    id: carTopView
                    width: 82; height: 178
                    anchors.centerIn: parent
                    Rectangle { // Rad VL
                        x: 0
                        y: 26
                        width: 12; height: 30; radius: 4
                        color: "#263646"
                    }
                    Rectangle { // Rad VR
                        x: 70
                        y: 26
                        width: 12; height: 30; radius: 4
                        color: "#263646"
                    }
                    Rectangle { // Rad HL
                        x: 0
                        y: 127
                        width: 12; height: 30; radius: 4
                        color: "#263646"
                    }
                    Rectangle { // Rad HR
                        x: 70
                        y: 127
                        width: 12; height: 30; radius: 4
                        color: "#263646"
                    }
                    Image {
                        anchors.fill: parent
                        source: "Icons/EV_CarTopView.png"
                        fillMode: Image.Stretch
                    }
                    Rectangle { x: 25; y: 12; width: 32; height: 4; radius: 2; color: evDetailsColumn.openingColor(evDetailsColumn.details.hood) }
                    Rectangle { x: 25; y: 167; width: 32; height: 4; radius: 2; color: evDetailsColumn.openingColor(evDetailsColumn.details.tailgate) }
                    Item { // Tueren/Fenster VL
                        x: 9
                        y: 65
                        width: 12; height: 25
                        Rectangle {
                            x: 0
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 0))
                        }
                        Rectangle {
                            x: 7
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.windowColor(evDetailsColumn.element(evDetailsColumn.details.windows, 0))
                        }
                    }
                    Item { // Tueren/Fenster VR
                        x: 61
                        y: 65
                        width: 12; height: 25
                        Rectangle {
                            x: 7
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 1))
                        }
                        Rectangle {
                            x: 0
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.windowColor(evDetailsColumn.element(evDetailsColumn.details.windows, 1))
                        }
                    }
                    Item { // Tueren/Fenster HL
                        x: 9
                        y: 94
                        width: 12; height: 25
                        Rectangle {
                            x: 0
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 2))
                        }
                        Rectangle {
                            x: 7
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.windowColor(evDetailsColumn.element(evDetailsColumn.details.windows, 2))
                        }
                    }
                    Item { // Tueren/Fenster HR
                        x: 61
                        y: 94
                        width: 12; height: 25
                        Rectangle {
                            x: 7
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 3))
                        }
                        Rectangle {
                            x: 0
                            width: 5; height: parent.height; radius: 2
                            color: evDetailsColumn.windowColor(evDetailsColumn.element(evDetailsColumn.details.windows, 3))
                        }
                    }
                }
                Item { // Radbeschriftung VL
                    width: (carDiagram.width - carTopView.width) / 2
                    height: 17
                    x: 0
                    y: carTopView.y + 77.5 - height / 2
                    Text {
                        id: evWheelLabelVL
                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        text: "VL"
                              + (evDetailsColumn.tireText(0) ? "  " + evDetailsColumn.tireText(0) : "")
                        font.pixelSize: 12
                        color: "white"
                    }
                    Rectangle {
                        x: evWheelLabelVL.width + 4
                        width: Math.max(0, parent.width - evWheelLabelVL.width - 4)
                        height: 1
                        anchors.verticalCenter: parent.verticalCenter
                        color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 0))
                    }
                }
                Item { // Radbeschriftung VR
                    width: (carDiagram.width - carTopView.width) / 2
                    height: 17
                    x: carDiagram.width - width
                    y: carTopView.y + 77.5 - height / 2
                    Text {
                        id: evWheelLabelVR
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width - width
                        text: "VR"
                              + (evDetailsColumn.tireText(1) ? "  " + evDetailsColumn.tireText(1) : "")
                        font.pixelSize: 12
                        color: "white"
                    }
                    Rectangle {
                        x: 0
                        width: Math.max(0, parent.width - evWheelLabelVR.width - 4)
                        height: 1
                        anchors.verticalCenter: parent.verticalCenter
                        color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 1))
                    }
                }
                Item { // Radbeschriftung HL
                    width: (carDiagram.width - carTopView.width) / 2
                    height: 17
                    x: 0
                    y: carTopView.y + 106.5 - height / 2
                    Text {
                        id: evWheelLabelHL
                        anchors.verticalCenter: parent.verticalCenter
                        x: 0
                        text: "HL"
                              + (evDetailsColumn.tireText(2) ? "  " + evDetailsColumn.tireText(2) : "")
                        font.pixelSize: 12
                        color: "white"
                    }
                    Rectangle {
                        x: evWheelLabelHL.width + 4
                        width: Math.max(0, parent.width - evWheelLabelHL.width - 4)
                        height: 1
                        anchors.verticalCenter: parent.verticalCenter
                        color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 2))
                    }
                }
                Item { // Radbeschriftung HR
                    width: (carDiagram.width - carTopView.width) / 2
                    height: 17
                    x: carDiagram.width - width
                    y: carTopView.y + 106.5 - height / 2
                    Text {
                        id: evWheelLabelHR
                        anchors.verticalCenter: parent.verticalCenter
                        x: parent.width - width
                        text: "HR"
                              + (evDetailsColumn.tireText(3) ? "  " + evDetailsColumn.tireText(3) : "")
                        font.pixelSize: 12
                        color: "white"
                    }
                    Rectangle {
                        x: 0
                        width: Math.max(0, parent.width - evWheelLabelHR.width - 4)
                        height: 1
                        anchors.verticalCenter: parent.verticalCenter
                        color: evDetailsColumn.openingColor(evDetailsColumn.element(evDetailsColumn.details.doors, 3))
                    }
                }
            }
            // Statussymbole als PNG-Grafiken, ohne Abhaengigkeit von Symbolfonts.
            // stateCode: 0 = unbekannt, 1 = OK, 2 = Warnung; alte Daten mit Uhr.
            Item { // Status: Verriegelung
                id: evStatusLockRow
                width: evDetailsColumn.width
                height: 16
                property string statusText: evDetailsColumn.lockText()
                property int stateCode: (statusText === "Fahrzeug verriegelt" ? 1 : statusText === "Nicht vollständig verriegelt" ? 2 : 0)
                property bool outdated: stateCode !== 0 && evDetailsColumn.stale
                Image {
                    id: evStatusLockIcon
                    width: 16; height: 16
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    property string kind: evStatusLockRow.stateCode === 0 ? "unknown"
                                          : evStatusLockRow.outdated ? "clock"
                                          : evStatusLockRow.stateCode === 2 ? "cross"
                                          : "lock"
                    source: "Icons/EV_Status_" + kind + ".png"
                    fillMode: Image.Stretch
                }
                Text {
                    anchors.left: evStatusLockIcon.right
                    anchors.leftMargin: 5
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: (evStatusLockRow.outdated ? "Zuletzt: " : "") + evStatusLockRow.statusText
                    color: evStatusLockRow.stateCode === 0 ? evDetailsColumn.unknown
                           : evStatusLockRow.outdated ? evDetailsColumn.old
                           : evStatusLockRow.stateCode === 2 ? evDetailsColumn.bad : "white"
                    font.pixelSize: 12
                    font.bold: true
                    elide: Text.ElideRight
                }
            }
            Item { // Status: Tueren, Fenster, Klappen
                id: evStatusOpeningsRow
                width: evDetailsColumn.width
                height: 16
                property string statusText: evDetailsColumn.openingsText()
                property int stateCode: (statusText === "Türen, Fenster und Klappen zu" ? 1 : statusText === "Tür, Fenster oder Klappe offen" ? 2 : 0)
                property bool outdated: stateCode !== 0 && evDetailsColumn.stale
                Image {
                    id: evStatusOpeningsIcon
                    width: 16; height: 16
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    property string kind: evStatusOpeningsRow.stateCode === 0 ? "unknown"
                                          : evStatusOpeningsRow.outdated ? "clock"
                                          : evStatusOpeningsRow.stateCode === 2 ? "cross"
                                          : "check"
                    source: "Icons/EV_Status_" + kind + ".png"
                    fillMode: Image.Stretch
                }
                Text {
                    anchors.left: evStatusOpeningsIcon.right
                    anchors.leftMargin: 5
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: evStatusOpeningsRow.statusText
                    color: evStatusOpeningsRow.stateCode === 0 ? evDetailsColumn.unknown
                           : evStatusOpeningsRow.outdated ? evDetailsColumn.old
                           : evStatusOpeningsRow.stateCode === 2 ? evDetailsColumn.bad : "white"
                    font.pixelSize: 12
                    font.bold: false
                    elide: Text.ElideRight
                }
            }
            Item { // Status: Warnmeldungen
                id: evStatusWarningsRow
                width: evDetailsColumn.width
                height: 16
                property string statusText: (typeof evDetailsColumn.details.warnings === "number" && evDetailsColumn.details.warnings >= 0
                                     ? (evDetailsColumn.details.warnings === 0 ? "Keine Warnmeldungen" : "Warnmeldungen: " + evDetailsColumn.details.warnings)
                                     : "Warnmeldungen unbekannt")
                property int stateCode: (typeof evDetailsColumn.details.warnings === "number" && evDetailsColumn.details.warnings >= 0 ? (evDetailsColumn.details.warnings === 0 ? 1 : 2) : 0)
                property bool outdated: stateCode !== 0 && evDetailsColumn.stale
                Image {
                    id: evStatusWarningsIcon
                    width: 16; height: 16
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    property string kind: evStatusWarningsRow.stateCode === 0 ? "unknown"
                                          : evStatusWarningsRow.outdated ? "clock"
                                          : evStatusWarningsRow.stateCode === 2 ? "cross"
                                          : "check"
                    source: "Icons/EV_Status_" + kind + ".png"
                    fillMode: Image.Stretch
                }
                Text {
                    anchors.left: evStatusWarningsIcon.right
                    anchors.leftMargin: 5
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: evStatusWarningsRow.statusText
                    color: evStatusWarningsRow.stateCode === 0 ? evDetailsColumn.unknown
                           : evStatusWarningsRow.outdated ? evDetailsColumn.old
                           : evStatusWarningsRow.stateCode === 2 ? evDetailsColumn.bad : "white"
                    font.pixelSize: 12
                    font.bold: false
                    elide: Text.ElideRight
                }
            }
            Rectangle { width: parent.width; height: 1; color: "#6699c4" }
            Text {
                text: "HA-Daten: " + PowerNodeModel.evHaTime + (evDetailsColumn.stale && PowerNodeModel.evHaTime !== "--" ? " (alt)" : "")
                color: evDetailsColumn.stale ? evDetailsColumn.old : "white"
                font.pixelSize: 12
            }
            Text {
                text: "SoC: " + PowerNodeModel.evSource + " | Zustand: HA"
                color: "#d1e5f5"; font.pixelSize: 11
                width: parent.width; elide: Text.ElideRight
            }
        }
    }

    Rectangle {
        objectName: "Battery"
        id: boxBattery              // Battery
        x: 42
        y: 140
        width: 90
        height: 270
        color: PowerNodeModel.batteryColor
        //color: "#b3b3b3"          // hellgrau, keine QML Basic/SVG color
        //color: "forestgreen"      // Dunkelgrün
        //color: "limegreen"        // Hellgrün
        radius: 15
        border.width: 0

        Text {
            id: text2
            x: 1
            y: 6
            width: 88
            height: 33
            color: "#ffffff"
            text: PowerNodeModel.batteryText
            font.pixelSize: captionTextSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.bold: true
        }
        Text {
            id: text8
            x: 36
            y: 78
            color: "#ffffff"
            text: qsTr("kW")
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            minimumPixelSize: 14
            font.bold: true
        }
        Text {
            id: text12
            x: 7
            y: 46
            width: 77
            height: 26
            color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
            //            color: "#ffffff"
//            text: (PowerNodeModel.batteryPower / 1000).toFixed(2)
            text: PowerNodeModel.batteryPower
            font.pixelSize: 23
            horizontalAlignment: Text.AlignHCenter
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: "Arial"
        }
        Image {
            id: batteryOutline
            x: 7
            y: 115
            width: 77
            height: 43
            visible: true
            source: "qrc:/Icons/Akku_weiss_transparent00.png"
            activeFocusOnTab: false
            focus: false
            enabled: false
            sourceSize.height: 32
            sourceSize.width: 58
            fillMode: Image.PreserveAspectFit

            Rectangle {
                id: batteryFill
                x: 12.5
                y: 11
                width: (PowerNodeModel.batteryFill / 100) * 45.5
                height: 19
                color: "White"
            }
        }

        Text {
            id: text33
            x: 7
            y: 216
            width: 45
            height: 26
            color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
            //            color: "#ffffff"
            // ohne Nachkommastellen, rechtsbündig
            text: (PowerNodeModel.batteryPercentage).toFixed(0)
            font.pixelSize: 23
            horizontalAlignment: Text.AlignRight
            font.family: "Arial"
        }

        Text {
            id: text34
            x: 1
            y: 177
            width: 88
            height: 33
            color: "#ffffff"
            text: qsTr("Batterie-ladezustand")
            font.pixelSize: captionTextSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.bold: true
        }

        Text {
            id: text35
            x: -2
            y: 216
            width: 26
            height: 26
            color: "#ffffff"
            text: qsTr("%")
            font.pixelSize: 23
            horizontalAlignment: Text.AlignLeft
            anchors.horizontalCenterOffset: 24
            anchors.horizontalCenter: parent.horizontalCenter
            font.family: "Arial"
        }

        // Temperatur der Batterie/des Batterie-Wechselrichters
        Item {
            id: battTemperatur
            visible: PowerNodeModel.battTemp == 0 ? false : true    // EVCC liefert keine Temperatur -> 0°
            Text {
                id: text45
                x: 11
                y: 153
                width: 33
                color: "#ffffff"
                text: qsTr("Temp.")
                font.pixelSize: 12
            }

            Text {
                id: text46
                x: 56
                y: 153
                width: 16
                height: 14
                color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
                //            color: "#ffffff"
                text: PowerNodeModel.battTemp.toFixed(1)
                font.pixelSize: 12
                horizontalAlignment: Text.AlignRight
            }

            Text {
                id: text47
                x: 73
                y: 152
                width: 6
                height: 14
                color: "#ffffff"
                text: qsTr("°")
                font.pixelSize: 12
            }
        }

    // Drawer 4 für Auswahl Manual ChargeCurrent und Phasenanzahl
        // kleiner grauer Punkt als Hint wo mit der Maus gezogen werden muss, damit der Drawer aufgeht
        Rectangle {
            x: -27
            y: 135 - width*0.5
            width: 10
            height: width
            color: "#d4d4d4"
            radius: width*0.5
        }

        // kleiner Kreis als Hint wo mit der Maus geklickt werden muss, damit der Drawer aufgeht
        RoundButton {
            width: 50
            height: width
            x: -27 - width*0.5
            y: 135 - width*0.5
            z: 1
            flat: true
            opacity: 0
            onClicked: drawerBatterySettings.open()
        }

        // Mit Mausklick die Batterielade Alternativen einblenden
    Drawer {
        id: drawerBatterySettings
        y: boxBattery.y - 12                // -- das muss zu root.height passen -> auf BatteryBox zentriert
        width: 0.64 * root.width
        height: 0.525 * root.height       // -- root.height -> und der Abstand zu den Markierungen passt
        dragMargin: 0       // 0.1 * root.width   // prevent drawer from being dragged
        edge: Qt.LeftEdge
        interactive: true
        dim: false                          // enable closing by clicking outside of drawer area

        background: Button {                // enable closing by clicking inside of drawer area
            Rectangle {
                x: 1
                width: parent.width - 2
                y: 1
                height: parent.height - 2
                color: "#00ac00"            // LIMEGREEN
            }
            onClicked: drawerBatterySettings.close()
        }

        Text {          // Überschrift
            id: text51drawer4
            x: 20
            y: 10
            width: 0.66 * root.width
            color: "white"
            text: "Ladungsverteilung Haus <> EV"
            font.pixelSize: 16
            font.weight: Font.DemiBold
            horizontalAlignment: Text.AlignHLeft
        }

        Item {
            id: drawerInhalt
            y: -5

            Slider {
                id: sliderBatSupport
                x: 10
                y: 100
                width: 235
                from: 10.0
                to: 100.0
                value: PowerNodeModel.bufferSOC
                orientation: Qt.Horizontal
                stepSize: 5.0

                onPressedChanged: {
                    if (!pressed) {
                        PowerNodeModel.setBufferSoc(value);
                    }
                }

                Text {                                      // Batterieunterstütztes Fahrzeugladen
                    id: text51drawer5
                    x: 10
                    y: -50
                    width: 235
                    color: "white"
                    text: "Fahrzeugladen mit Unterstützung durch die Hausbatterie wenn die Hausbatterie über " + sliderBatSupport.value +" % geladen ist."
                    font.pixelSize: captionTextSize
                    font.bold: true
                    horizontalAlignment: Text.AlignHLeft
                    wrapMode: Text.WordWrap
                }
            }

            Slider {
                id: sliderBatPrio
                x: 10
                y: 200
                width: 235
                from: 10.0
                to: 100.0
                value: PowerNodeModel.prioritySOC
                orientation: Qt.Horizontal
                stepSize: 5.0

                onPressedChanged: {
                    if (!pressed) {
                        PowerNodeModel.setPrioritySoc(value);
                    }
                }

                Text {                                      // Priorisiere die Hausbatterie
                    id: text51drawer6
                    x: 10
                    y: -50
                    width: 235
                    color: "white"
                    text: "Priorisiere Ladung der Hausbatterie bis Hausbatterie " + sliderBatPrio.value + " % erreicht hat.\nDanach wird das EV priorisiert."
                    font.pixelSize: captionTextSize
                    font.bold: true
                    horizontalAlignment: Text.AlignHLeft
                    wrapMode: Text.WordWrap
                }
            }

            Text {                  // Text für On/Off toggle switch
                id: text300
                x: 20
                y: drawerBatterySettings.height - 45
                width: 200
                text: qsTr("Verhindere Entladung der Batterie im Quick-Modus")
                color: "white"
                font.pixelSize: captionTextSize
                font.bold: true
                wrapMode: Text.WordWrap
            }
            Switch {                // On/Off toggle switch für "Verhindere Entladung der Hausbatterie im Quick-Modus"
                id: control
                x: 180
                y: 245
                text: qsTr("")
                checked: PowerNodeModel.evBattDcControl

                indicator: Rectangle {                  // Hintergrund des Switch
                    implicitWidth: 48
                    implicitHeight: controlHeight
                    x: 10
                    y: 10
                    radius: controlHeight /2
                    color: control.checked ? "green" : "red"    // aktiv/nicht aktiv
                    border.color: "lightgray"
                    Rectangle {                         // das ist der "Knopf" des Switch
                        x: control.checked ? parent.width - width : 0
                        width: controlHeight
                        height: width       // für Kreis
                        radius: width / 2   // für Kreis
                        color: control.down ? "#cccccc" : "#ffffff"
                        border.color: "white"
                    }
                }
                background: Rectangle {                 // das ist die (unsichtbare) aktive Fläche für den Mausklick
                    implicitWidth: 70
                    implicitHeight: 35
                    // visible: control.down || control.highlighted
                    color: control.down ? "#bdbebf" : "#eeeeee"
                    opacity: 0                          // verhindert graues Rechteck bei Click auf das Control
                }
                onClicked: {PowerNodeModel.setBatDcControl(position);}
            }
        }
    }   // \drawerBatterySettings
// \Drawer für Auswahl Manual ChargeCurrent und Phasenanzahl
    }   // \Batterie-Box


    Rectangle {
        objectName: "Grid"
        id: boxGrid                      // Grid
        x: 272
        y: 140
        width: 90
        height: 270
        color: PowerNodeModel.gridColor
        //        color: "#b3b3b3"          // hellgrau, keine QML Basic/SVG color
        //        color: "limegreen"        // Hellgrün
        //        color: "firebrick"        // Dunkelrot
        radius: 15
        border.width: 0
        
        Text {
            id: text4
            x: 1
            y: 6
            width: 88
            height: 33
            color: "#ffffff"
            //text: qsTr("Netz-einspeisung")
            //text: qsTr("Netzbezug")
            text: PowerNodeModel.gridText
            font.pixelSize: captionTextSize
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            font.bold: true
        }
        
        
        Text {
            id: text10
            x: 36
            y: 78
            color: "#ffffff"
            text: qsTr("kW")
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
            minimumPixelSize: 14
            font.bold: true
        }

        Text {
            id: text14
            x: 7
            y: 46
            width: 77
            height: 26
            color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
            //            color: "#ffffff"
//            text: (PowerNodeModel.gridPower / 1000).toFixed(2)
            text: PowerNodeModel.gridPower
            font.pixelSize: 23
            horizontalAlignment: Text.AlignHCenter
            font.family: "Arial"
            anchors.horizontalCenter: parent.horizontalCenter
        }
        Image {
            id: image2
            x: 8
            y: 98
            width: 74
            height: 73
            source: "Icons/Mast_vec_weiss_transparent.png"
            fillMode: Image.PreserveAspectFit
        }

        // Zählerstände für Netzbezug, Einspeisung und WP (je eine Nachkommastelle)
        Item {
            id: gridMeterSection
            x: 0
            y: 176
            width: 90
            height: 87
            property real arrowThickness: 2.0  // Strichstärke beider Pfeile

            Text {
                id: gridMeterCaption
                x: 2
                y: 0
                width: 86
                color: "#ffffff"
                text: qsTr("Zähler")
                font.pixelSize: 12
                horizontalAlignment: Text.AlignHCenter
            }
            // Einspeisung / Abgabe: Pfeil nach oben
            Item {
                id: gridExportArrow
                anchors.horizontalCenter: gridHeatPumpLabel.horizontalCenter
                anchors.horizontalCenterOffset: -3
                y: 17
                width: 15
                height: 15
                rotation: 180

                Rectangle { x: 7.5 - width / 2; y: 1; width: gridMeterSection.arrowThickness; height: 11; radius: width / 3; color: "white" }
                Rectangle { x: 5.0 - width / 2; y: 5.5; width: gridMeterSection.arrowThickness; height: 8; radius: width / 3; color: "white"; rotation: -45 }
                Rectangle { x: 10.0 - width / 2; y: 5.5; width: gridMeterSection.arrowThickness; height: 8; radius: width / 3; color: "white"; rotation: 45 }
            }
            Text {
                id: gridExportValue
                x: 22
                y: 17
                width: 60
                height: 15
                color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
                text: PowerNodeModel.gridEnergyExport.toFixed(1)
                font.pixelSize: 12
                minimumPixelSize: 9
                fontSizeMode: Text.HorizontalFit
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
            }
            // Netzbezug: Pfeil nach unten
            Item {
                id: gridImportArrow
                anchors.horizontalCenter: gridHeatPumpLabel.horizontalCenter
                anchors.horizontalCenterOffset: -3
                y: 34
                width: 15
                height: 15
                rotation: 0

                Rectangle { x: 7.5 - width / 2; y: 1; width: gridMeterSection.arrowThickness; height: 11; radius: width / 3; color: "white" }
                Rectangle { x: 5.0 - width / 2; y: 5.5; width: gridMeterSection.arrowThickness; height: 8; radius: width / 3; color: "white"; rotation: -45 }
                Rectangle { x: 10.0 - width / 2; y: 5.5; width: gridMeterSection.arrowThickness; height: 8; radius: width / 3; color: "white"; rotation: 45 }
            }
            Text {
                id: gridImportValue
                x: 22
                y: 34
                width: 60
                height: 15
                color: typeof PowerNodeModel.EDLDfigures !== "undefined" ? PowerNodeModel.EDLDfigures : "white"
                text: PowerNodeModel.gridEnergyImport.toFixed(1)
                font.pixelSize: 12
                minimumPixelSize: 9
                fontSizeMode: Text.HorizontalFit
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
            }
            // Energieverbrauch der Wärmepumpe
            Text {
                id: gridHeatPumpLabel
                // Linker Randabstand entspricht dem rechten Randabstand der Zahlen.
                x: parent.width - gridHeatPumpEnergyValue.x - gridHeatPumpEnergyValue.width
                y: 51
                width: implicitWidth
                height: 15
                color: "#ffffff"
                text: qsTr("WP")
                font.pixelSize: 12
                verticalAlignment: Text.AlignVCenter
            }
            Text {
                id: gridHeatPumpEnergyValue
                x: 26
                y: 51
                width: 56
                height: 15
                color: "#ffffff"
                text: typeof PowerNodeModel.heatPumpEnergyKWh === "number"
                      && isFinite(PowerNodeModel.heatPumpEnergyKWh)
                      && PowerNodeModel.heatPumpEnergyKWh >= 0
                      ? PowerNodeModel.heatPumpEnergyKWh.toFixed(1) : "—"
                font.pixelSize: 12
                minimumPixelSize: 9
                fontSizeMode: Text.HorizontalFit
                horizontalAlignment: Text.AlignRight
                verticalAlignment: Text.AlignVCenter
            }
            Text {
                id: gridMeterUnit
                x: 2
                y: 70
                width: 86
                color: "#ffffff"
                text: qsTr("kWh")
                font.pixelSize: 12
                horizontalAlignment: Text.AlignHCenter
            }
        }

        Text {
            // "EDLD hat Probleme"
            id: text48
            x: -28
            y: 276
            width: 117
            height: 14
            color: "#000000"  // schwarz // "#ff0000" rot
            text: typeof PowerNodeModel.EDLDProblemText !== "undefined" ? PowerNodeModel.EDLDProblemText : ""
            font.bold : true
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
        }

        Text {
            // "MBMD hat Probleme"
            id: text49
            x: -230
            y: 276
            width: 117
            height: 14
            color: "#000000"  // schwarz // "#ff0000" rot
            text: typeof PowerNodeModel.MBMDProblemText !== "undefined" ? PowerNodeModel.MBMDProblemText : ""
            font.bold : true
            font.pixelSize: 12
            horizontalAlignment: Text.AlignLeft
        }

        Text {
            // "Ein Wechselrichter hat Probleme"
            id: text50
            x: -240
            y: -133
            width: 338
            height: 14
            color: "#000000"  // schwarz // "#ff0000" rot
            text: typeof PowerNodeModel.WRProblemText !== "undefined" ? PowerNodeModel.WRProblemText : ""
            font.bold : true
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
        }
    }


    Item {
        id: arrows
        Image {
            id: image6
            x: 132
            y: 263
            width: 25
            height: 25
            opacity: 0.5
            visible: PowerNodeModel.batt2house
            source: "Icons/FF.png"
            clip: false
            antialiasing: false
            smooth: true
            fillMode: Image.PreserveAspectFit
        }

        Image {
            id: image7
            x: 247
            y: 263
            width: 25
            height: 25
            opacity: 0.5
            source: "Icons/FF.png"
            fillMode: Image.PreserveAspectFit
            clip: false
            antialiasing: false
            smooth: true
            rotation: 180
            visible: PowerNodeModel.grid2house
        }

        Image {
            id: image12
            x: 132
            y: 263
            width: 25
            height: 25
            opacity: 0.5
            visible: PowerNodeModel.house2batt
            source: "Icons/FF.png"
            layer.enabled: true
            clip: false
            antialiasing: false
            smooth: true
            fillMode: Image.PreserveAspectFit
            rotation: 180
        }

        Image {
            id: image8
            x: 75
            y: 115
            width: 25
            height: 25
            opacity: 0.5
            source: "Icons/FF.png"
            clip: false
            antialiasing: false
            smooth: true
            rotation: 90
            fillMode: Image.PreserveAspectFit
            visible: PowerNodeModel.pv2batt
        }

        Image {
            id: image9
            x: 188
            y: 115
            width: 25
            height: 25
            opacity: 0.5
            source: "Icons/FF.png"
            fillMode: Image.PreserveAspectFit
            clip: false
            antialiasing: false
            smooth: true
            rotation: 90
            visible: PowerNodeModel.pv2house
        }

        Image {
            id: image10
            x: 305
            y: 115
            width: 25
            height: 25
            opacity: 0.5
            source: "Icons/FF.png"
            fillMode: Image.PreserveAspectFit
            clip: false
            antialiasing: false
            smooth: true
            rotation: 90
            visible: PowerNodeModel.pv2grid
        }

        Image {
            id: image11
            x: 190
            y: 410
            width: 25
            height: 25
            opacity: 0.5
            source: "Icons/FF.png"
            fillMode: Image.PreserveAspectFit
            clip: false
            antialiasing: false
            smooth: true
            rotation: 90
            visible: PowerNodeModel.house2charger
        }

        Image {
            id: image13
            x: 247
            y: 263
            width: 25
            height: 25
            opacity: 0.5
            visible: PowerNodeModel.house2grid
            source: "Icons/FF.png"
            fillMode: Image.PreserveAspectFit
            rotation: 0
            smooth: true
            clip: false
            antialiasing: false
        }
    }
}



/*##^##
Designer {
    D{i:0;formeditorZoom:1.33}
}
##^##*/
