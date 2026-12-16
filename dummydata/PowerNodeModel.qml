import QtQuick 2.15

// Ausschliesslich fuer den Qt Quick Designer (dummydata).
// Keine Verbindung zur Anlage; alle Werte sind fiktiv.
QtObject {
    // Fenster und Hintergrundfarben
    property string windowTitle: "PV-Anzeige - Designer"
    property color backgroundColor: "whitesmoke"
    property color generatorColor: "limegreen"
    property color batteryColor: "forestgreen"
    property color homeColor: "#b3b3b3"
    property color wallboxColor: "dodgerblue"
    property color gridColor: "firebrick"
    property color sunBGColor: "#e5ac00"
    property color consumptionPowerfigures: "white"

    // PV-Erzeugung
    property string generatorPowerTotal: "4.52"
    property string generatorPowerDachN: "0.82"
    property string generatorPowerDachS: "1.70"
    property string generatorPowerGaube: "0.65"
    property string generatorPowerGarage: "1.35"
    property string generatorDachNEnergy: "12.4"
    property string generatorDachSEnergy: "18.6"
    property string generatorGaubeEnergy: "5.3"
    property string generatorGarageEnergy: "9.8"
    property string genTotalEnergy: "24.6"
    property url sunColor: Qt.resolvedUrl("../Icons/Sonne_invers_gruen.png")
    property real sunAngle: 22.5

    // Haus, Batterie und Netz
    property string consumptionPower: "2.15"
    property real heatPumpPowerW: 850 // fiktive elektrische Momentanleistung in W
    property real heatPumpEnergyKWh: 413.721 // fiktiver Energiezaehler in kWh
    property real homeTopGreenH: 160
    property real homeBotRedH: 40
    property string batteryText: "Batterie-ladung"
    property string batteryPower: "1.23"
    property real batteryFill: 75
    property real batteryPercentage: 75
    property real battTemp: 24.5
    property string gridText: "Netz-bezug"
    property string gridPower: "0.42"
    property real gridEnergyImport: 45678.9
    property real gridEnergyExport: 100123.4

    // Wallbox / EVCC
    property real evSoc: 68 // fiktiver Ford-SoC, nur Designer
    property real evRange: 245
    property real evOdometer: 8554
    property string evSource: "evcc"
    property bool evSocStale: false
    property int evLimitSoc: 80
    property int evLimitRequested: -1
    property bool evLimitAllowed: true
    property string evLimitError: ""
    function setEVLimitSoc(value) { evLimitSoc = value; }
    property bool evRangeStale: false
    property bool evOdometerStale: false
    property bool evHaStale: false
    property string evHaTime: "02.12. 15:30"
    property var evHaDetails: ({"lock":"LOCKED", "doors":["CLOSED","CLOSED","CLOSED","CLOSED"],
                               "locks":["LOCKED","LOCKED","LOCKED","LOCKED"], "windows":[0,0,0,0],
                               "hood":"CLOSED", "tailgate":"CLOSED", "tailgateLock":"LOCKED", "ignition":"OFF", "warnings":0,
                               "tires":[null,null,null,null]})
    property string activeDataProvider: "EVCC"
    property string chargeMode: "SURPLUS"
    property string usedPhases: "3P"
    property string chargingPower: "3.68"
    property string sessionEnergy: "8.125"
    property string chargedEnergy: "145.20"
    property int delayCountdown: 125
    property bool visibleSun: true
    property bool visibleComm: true
    property real evalPoints: 42
    property int evalCountDown: 60
    property url wallboxCar: Qt.resolvedUrl("../Icons/electric-car-icon_steckt_weiss_transparent.png")
    property url wallboxScoot: Qt.resolvedUrl("../Icons/electric-scooter_icon_steckt_weiss_transparent_rad.png")
    property int configuredPhases: 1
    property bool haControlAllowed: true
    property bool haAutoEnabled: true
    property int haPhaseSelection: 0
    property string haControlStatus: ""
    property int manualCurrent: 6000
    property string manualCurrentS: "1.38 kW max."
    property real bufferSOC: 75
    property real prioritySOC: 80
    property bool evBattDcControl: true

    // Energiefluesse: je Richtung separat einstellbar
    property bool batt2house: false
    property bool house2batt: true
    property bool grid2house: true
    property bool house2grid: false
    property bool pv2batt: true
    property bool pv2house: true
    property bool pv2grid: false
    property bool house2charger: true

    // Sechs C++-Properties mit grossem Anfangsbuchstaben sind in QML
    // nicht direkt deklarierbar und bleiben vorerst ausgelassen.

    // Lokale Dummy-Funktionen, ohne Hardware- oder Netzwerkzugriff
    function openVersionInfoMsg() { return "PV-Anzeige - Designer"; }
    function openPopUpMsg() {}
    property bool useRealEVIcons: false
    function switchEVIcons() {
        useRealEVIcons = !useRealEVIcons;
        wallboxCar = Qt.resolvedUrl(useRealEVIcons ? "../Icons/electric-car_real_steckt_transparent.png" : "../Icons/electric-car-icon_steckt_weiss_transparent.png");
        wallboxScoot = Qt.resolvedUrl(useRealEVIcons ? "../Icons/electric-scooter_real_steckt_transparent.png" : "../Icons/electric-scooter_icon_steckt_weiss_transparent_rad.png");
    }
    function showChargeMode() {}
    function showManualCurrent() {}
    function changeChargeMode(mode) { chargeMode = mode; }
    function changeAlwaysCharge(mode) {}
    function setManualCurrent(current) {
        manualCurrent = current;
        manualCurrentS = (current / 1000 * 230 / 1000 * (configuredPhases === 3 ? 3 : 1)).toFixed(2) + " kW max.";
    }
    function setChargerPhases(phases) { haPhaseSelection = phases; if (phases !== 0) configuredPhases = phases; setManualCurrent(manualCurrent); }
    function setBufferSoc(value) { bufferSOC = value; }
    function setPrioritySoc(value) { prioritySOC = value; }
    function setBatDcControl(value) { evBattDcControl = !!value; }
}
