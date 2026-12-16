#include <iostream>
#include <algorithm>

#include "PowerNodeModel.h"
#include "Downloader.h"
#include <EvccJSON.h>
#include <QFile>
#include <QDir>
#include <QDateTime>

// BUILDDATE	wird automatisch erzeugt:
// Build Datum der Form "Mar 9 2021" aus __DATE__ ummodeln in ISO Darstellung "2021-03-09"
constexpr unsigned int compileYear = (__DATE__[7] - '0') * 1000 + (__DATE__[8] - '0') * 100 + (__DATE__[9] - '0') * 10 + (__DATE__[10] - '0');
constexpr unsigned int compileMonth = (__DATE__[0] == 'J') ? ((__DATE__[1] == 'a') ? 1 : ((__DATE__[2] == 'n') ? 6 : 7))    // Jan, Jun or Jul
    : (__DATE__[0] == 'F') ? 2                                                              // Feb
    : (__DATE__[0] == 'M') ? ((__DATE__[2] == 'r') ? 3 : 5)                                 // Mar or May
    : (__DATE__[0] == 'A') ? ((__DATE__[1] == 'p') ? 4 : 8)                                 // Apr or Aug
    : (__DATE__[0] == 'S') ? 9                                                              // Sep
    : (__DATE__[0] == 'O') ? 10                                                             // Oct
    : (__DATE__[0] == 'N') ? 11                                                             // Nov
    : (__DATE__[0] == 'D') ? 12                                                             // Dec
    : 0;
constexpr unsigned int compileDay = (__DATE__[4] == ' ') ? (__DATE__[5] - '0') : (__DATE__[4] - '0') * 10 + (__DATE__[5] - '0');

#if defined (MITSTRICH)					// ergibt ISO "2021-03-09"
constexpr char IsoDate[] =
{ compileYear / 1000 + '0', (compileYear % 1000) / 100 + '0', (compileYear % 100) / 10 + '0', compileYear % 10 + '0',
    '-',  compileMonth / 10 + '0', compileMonth % 10 + '0',
    '-',  compileDay / 10 + '0', compileDay % 10 + '0',
    0
};
#else									// ergibt deutsche Darstellung "09.03.2021"
constexpr char IsoDate[] =
{ compileDay / 10 + '0', compileDay % 10 + '0',
    '.',  compileMonth / 10 + '0', compileMonth % 10 + '0',
    '.',  compileYear / 1000 + '0', (compileYear % 1000) / 100 + '0', (compileYear % 100) / 10 + '0', compileYear % 10 + '0',
    0
};
#endif
// \BUILDDATE


extern QString m_setChargeModeString;
extern int m_ManualSetCurrent;
extern int m_ChargerPhases;

using namespace std::chrono_literals;


PowerNodeModel::PowerNodeModel() {

    connect(&m_dataTimer, &QTimer::timeout, this, &PowerNodeModel::onDataTimer);
    connect(&downler, &Downloader::evLimitChanged, this, &PowerNodeModel::evLimitChanged);
    m_dataTimer.start(500);     // 1/2 s timer for smooth display of rotating sun

    getIconType();              // get type of EV icons
}

PowerNodeModel::~PowerNodeModel() {
    m_dataTimer.stop();
}

// cyclically retrieve data from converters and wallbox
void PowerNodeModel::onDataTimer() {

    static int timerCounter = 0;
    // Lokaler HA-Cache einmal pro Minute, erster Abruf unmittelbar beim Start.
    if (timerCounter % 120 == 0) downler.doDownloadHAData();
    if (timerCounter % 4 == 0) downler.doDownloadHAControl();
    emit haControlChanged();
    // Auch bei ausbleibendem GET wird die Bedienung nach Ablauf der Frischegrenze gesperrt.
    emit evLimitChanged();

    if (timerCounter % 4 == 0) {
        getEvccJSONdata(); // API laden
        displaySunCountdown(); // Prüfen, ob Countdown gestartet wurde
    }

    if ((timerCounter++ % 10) == 0)  // alle 5 Sekunden den RPi abfragen (10 * 500 ms)
    {
    // Update the different values in C++
        setComm();                      // switch on communication visu
        setSunAngle();                  // slowly rotate sun icon
        setSunColor(SUNWHITE);          // change sun icon color
        getEvccJSONdata();              // extract values from JSON string, read from RPi evcc
        generatorHandling();            // PV generator handling
        batteryHandling();              // battery handling
        gridHandling();                 // grid handling
        wallboxHandling();              // wallbox handling
        updateCapriDisplay();           // reine Anzeige, evcc bevorzugt, HA als Rueckfall
        arrowsHandling();               // arrows handling
        consumptionHandling();          // consumption handling
        shadeHandling();                // handle shades for home with fractional grid power and fractional battery power
        setEDLDText();                  // emit warning message if connection to EDL Daemon on RPi ceases
        setWRText();                    // emit warning message if one or more of the WR fail to send data (modbus error)
        setMBMDText();                  // emit warning message if connection to MBMD Daemon on RPi ceases
        setEvccText();                  // emit warning message if connection to EVCC on RPi ceases
        setBGColor();                   // on comm error make background light red
        showManualCurrent();            // make Manual ChargeCurrent visible in Drawer
        showManualPhases();             // make Manual Phases visible in Drawer
        showUsedPhases();               // show used phases in GUI
        setEvPrioritySOC();             // set EvPrioSOC slider in drawer4
        setEvBufferSOC();               // set EvPrioSOC slider in drawer4
        setEvBattDischargeControl();    // set EvBattDischargeControl switch in drawer4

    // Update the different values in QML -> show on GUI
        emit showComm();
        emit rotateSun();
        emit sunColor();
        emit arrowsChanged();
        emit generatorDataChanged();
        emit gridDataChanged();
        emit batteryDataChanged();
        emit chargingDataChanged();
        emit consumptionDataChanged();
        emit shadeDataChanged();
        emit gridDataChanged();
        emit arrowsChanged();

        emit setEDLDWarning();
        emit setMBMDWarning();
        emit setWRWarning();
        emit setBackgroundColor();
        emit displayWindowTitle();
    }
    else    // zyklisch die Sonne etwas drehen (wird jede 500 ms aufgerufen)
    {
        resetComm();             // switch off communication visu
        setSunAngle();
        emit rotateSun();
        emit showComm();
    }

    if ((timerCounter % 2) == 0)     // jede Sekunde aufrufen (2 * 500 ms)
    {
        countDown();
        emit showComm();
        setWindowTitle();
        decSunCountdown();
    }
}


// handling routines

void PowerNodeModel::setEDLDText() {
    // Leer lassen - wird für Kompatibilität benötigt
}

void PowerNodeModel::setWRText() {
    // Leer lassen
}

void PowerNodeModel::setMBMDText() {
    // Leer lassen
}

void PowerNodeModel::getXMLdata(void)
{
    getEvccJSONdata();
}

void PowerNodeModel::getJSONdata(void)
{
    getEvccJSONdata();
}

// Ausschliesslich Anzeigedaten zusammenfuehren, keine Steuerwerte veraendern.
void PowerNodeModel::updateCapriDisplay()
{
    const QJsonObject ha = downler.haData();
    m_evHaDetails = ha.toVariantMap();
    const QDateTime dt = QDateTime::fromString(ha.value("lastUpdate").toString(), Qt::ISODate);
    const qint64 age = dt.isValid() ? dt.secsTo(QDateTime::currentDateTimeUtc()) : -1;
    m_evHaStale = !downler.haDataOnline() || age < 0 || age > 3600;
    m_evHaTime = dt.isValid() ? dt.toLocalTime().toString("dd.MM. HH:mm") : QStringLiteral("--");
    const bool evccOnline = !(m_messageFlag & EVCCFlag);
    const double es = evccOnline ? evcc.getEVSoc() : -1.0;
    const double hs = ha.value("soc").toDouble(-1.0);
    const double er = evccOnline ? evcc.getEVRange() : -1.0;
    const double hr = ha.value("range").toDouble(-1.0);
    const double eo = evccOnline ? evcc.getEVOdometer() : -1.0;
    const double ho = ha.value("odometer").toDouble(-1.0);
    // Evcc liefert den interpolierten SoC nur fuer den verbundenen db:40.
    if (es >= 0.0 && es <= 100.0) {
        m_evSoc = es;
        m_evSource = QStringLiteral("evcc");
        m_evSocStale = false;  // lokaler evcc-Wert; Ford-Messzeit nicht bekannt
    } else if (hs >= 0.0 && hs <= 100.0) {
        m_evSoc = hs;
        m_evSource = m_evHaStale ? QStringLiteral("HA (letzter Stand)") : QStringLiteral("HA");
        m_evSocStale = m_evHaStale;
    } else {
        m_evSocStale = true;
        m_evSource = m_evSoc >= 0.0 ? QStringLiteral("Letzter Stand") : QStringLiteral("Keine Daten");
    }
    m_evRangeStale = true;
    m_evOdometerStale = true;
    if (er >= 0.0) { m_evRange = er; m_evRangeStale = false; }
    else if (hr >= 0.0) { m_evRange = hr; m_evRangeStale = m_evHaStale; }
    if (eo > 0.0) { m_evOdometer = eo; m_evOdometerStale = false; }
    else if (ho > 0.0) { m_evOdometer = ho; m_evOdometerStale = m_evHaStale; }
}

void PowerNodeModel::getEvccJSONdata(void)
{
    // download JSON data from mbmd JSON page into **global**  m_JSONfiledata
    downler.doDownloadEVCCJSON();

    // decode JSON data from m_JSONfiledata into member variables of SmartChargerJSON
    evcc.ReadEvccJSON();
}

void PowerNodeModel::setEvccText(void)                // Fehlermeldung wenn evcc Probleme hat
{
    if (m_messageFlag & EVCCFlag)
    {
        m_WRProblemText = "EVCC liefert keine Daten!";
    }
    else
    {
        m_WRProblemText = "";
    }
}

void PowerNodeModel::setBGColor(void)               // Hintergrundfarbe ändern wenn auf dem RPi Probleme auftreten
{
    if (m_messageFlag & (EVCCFlag))                 // EDLD oder MBMD oder falsche Version oder WR Fehler
    {
        m_backgroundColor = LIGHTRED;               // sehr helles Rot
    }
    else
    {
        m_backgroundColor = "whitesmoke";           // sehr helles Grau
    }

    // alle Zahlen werden Weiß dargestellt
    m_EDLDfigures = "white";
    m_MBMDfigures  = "white";
    m_consumptionPowerfigures = "white";
}

// rotate sun icon
void PowerNodeModel::setSunAngle(void)
{
    m_sunAngle += .5;
    if (m_sunAngle > 360.0) m_sunAngle = 0.0;
}

// change sun icon
void PowerNodeModel::setSunColor(int8_t newColor)
{
    // Setzt den Hintergrund der Sonne abhängig von der Einstrahlung. Wird zyklisch aufgerufen
    switch( newColor)
    {
        case 0: m_sunColor =  "/Icons/Sonne_invers_hellgrau.png"; break;    // ohne Sonne -> hellgrauer Hintergrund
        case 1: m_sunColor =  "/Icons/Sonne_invers_gruen.png"; break;       // mit Sonne  -> grüner Hintergrund
        default: m_sunColor = "/Icons/Sonne_invers_hellgrau.png";
    }
}

// set EvPrioritySOC in Drawer4
void PowerNodeModel::setEvPrioritySOC(void)
{
    m_evPrioritySOC = evcc.getEVprioritySOC();
}

// set EvPrioritySOC in Drawer4
void PowerNodeModel::setEvBufferSOC(void)
{
    m_evBufferSOC = evcc.getEVbufferSOC();
}

// set EvPrioritySOC in Drawer4
void PowerNodeModel::setEvBattDischargeControl(void)
{
    m_evBattDcControl = evcc.getEVbattDcControl();
}

void PowerNodeModel::displaySunCountdown(void)
{
    // Werte frisch aus evccJSON holen
    int disableDelay = evcc.getEVdisableDelay(); // API-Wert (180 oder fallend)
    int enableDelay = evcc.getEVenableDelay();   // API-Wert (60 oder fallend)

    // Logik: Läuft bereits ein Countdown?
    if (m_PnmCDrunning) {
        // Falls API wieder Standardwerte liefert -> Countdown wurde von evcc abgebrochen/beendet
        if (disableDelay >= 180 && enableDelay >= 60) {
            m_PnmCDrunning = false;
            m_PnmCDdelay = 0;
            return;
        }

        // Synchronisation: Nur wenn die Abweichung zu groß ist (> 5 Sek), korrigieren wir
        int apiTarget = (disableDelay < 180) ? disableDelay : enableDelay;
        if (qAbs(m_PnmCDdelay - apiTarget) > 5) {
            m_PnmCDdelay = apiTarget;
        }
    }
    else {
        // Countdown-Start erkennen
        if (disableDelay < 180) {
            m_PnmCDdelay = disableDelay;
            m_PnmCDrunning = true;
            m_visibleSun = false; // Du könntest hier Icons umschalten: false = Sonne geht
        } else if (enableDelay < 60) {
            m_PnmCDdelay = enableDelay;
            m_PnmCDrunning = true;
            m_visibleSun = true; // true = Sonne kommt
        }
    }
}

void PowerNodeModel::decSunCountdown()
{
    if (m_PnmCDrunning && m_PnmCDdelay > 0)
    {
        m_PnmCDdelay--;
    }
}

void PowerNodeModel::openPopUpMsg() {
    // Messagebox mit Ertragswerten der WR aufpoppen.
    // Schließen mit OK

    QMessageBox msgBox;
    msgBox.setTextInteractionFlags(Qt::TextInteractionFlags (true));

    msgBox.setTextFormat(Qt::RichText);
    // <pre> bewirkt die Umstellung auf Courier New (mono spaced Font), kann nicht unkompliziert geändert werden
    msgBox.setText("<pre>"
        "<b>Ertrag der Wechselrichter</b>"
        "&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;&nbsp;"
        "<br><br>"
        "Dach Nord:&#9;" + m_genEnergyDachN + " kWh<br>" +
        "Dach Süd:&#9;" + m_genEnergyDachS + " kWh<br>" +
        "Gaube:&#9;" + m_genEnergyGaube + " kWh<br>" +
        "Garage:&#9;" + m_genEnergyGarage + " kWh<br><br>" +
        "Gesamt:&#9;" + m_genEnergyTotal + " MWh"
        "</pre>");

    msgBox.setStandardButtons(QMessageBox::Ok);
    msgBox.setDefaultButton(QMessageBox::Ok);
    msgBox.setIcon(QMessageBox::Information);

    msgBox.exec();
}



QString PowerNodeModel::openVersionInfoMsg() {

    m_VersionInfo = QString("<b>Version Info</b><br><br>"
                            "Version: V" VERSIONMAJOR"." VERSIONMINOR
                            "<br>Builddate: " + QString(IsoDate) +
                            "<br>Compiletime: " + QString(__TIME__) +
                            "<br>Compilerversion: " + QString::number(QT_VERSION, 16) +
                            "<br>Runtimeversion: " + qVersion() +
                            "<br>Data Provider: evcc");
    return m_VersionInfo;
}

// visualize interrogation of RPi for new values
void PowerNodeModel::setComm(void)
{
        m_visibleComm = true;
}
void PowerNodeModel::resetComm(void)
{
        m_visibleComm = false;
}

// set window title
void PowerNodeModel::setWindowTitle(void)
{
    m_windowTitle =  m_windowTitleBase + " - " + m_actDataProviderStr;
    emit displayWindowTitle();
}

// countDown handling
void PowerNodeModel::countDown(void)
{
    static uint8_t cdState = 0;
    switch (cdState)
    {
        case 0:                     // default state, waiting for change from evalstate 0 to 1
            if (m_evalCountDown > 0) {
                m_evalCountDown--;
            }
            cdState = 1;
        break;

        case 1:
//            if ((m_evalPoints > 0) && (m_evalPoints < 10))  // only do something from 1..9
            {
                if (m_evalCountDown > 0) {
                    m_evalCountDown--;
                }
                else {
                    m_evalCountDown = 59;   // start over from 59, counting down to 0,
                                            // 59 because of 1 s loss from statemachine handling
                    cdState = 0;
                }
            }
            break;

        default:
            cdState = 0;
    }
}

// PV generator handling -----------------------------------------------------
void PowerNodeModel::generatorHandling(void)
{
#if defined DEMOMODE
    m_generatorPowerDachS = rand() % 9000;
    m_generatorPowerDachN = rand() % 9000;
    m_generatorPowerGaube = rand() % 3600;
    m_generatorPowerGarage = rand() % 3000;
    m_generatorTotalEnergy = (rand() % 66000) + 30000;  // im Bereich ab 66 MWh
#endif

    m_generatorPowerDachS =  (evcc.getPVDachSActualPower());        // [W] integer, no fraction
    m_generatorPowerDachN =  (evcc.getPVDachNActualPower());        // [W] integer, no fraction
    m_generatorPowerGarage = (evcc.getPVGarageActualPower());      // [W] integer, no fraction
    m_generatorPowerGaube =  (evcc.getPVGaubeActualPower());        // [W] integer, no fraction

    m_generatorPowerTotal   =   m_generatorPowerDachS                // [W] integer, no fraction
                            +   m_generatorPowerDachN
                            +   m_generatorPowerGaube
                            +   m_generatorPowerGarage;

    // Werte für Anzeige berechnen und als QString ausgeben
    m_genPowerTotal = QString().asprintf("%0.2f", (double)((double)(qAbs(m_generatorPowerTotal)/(double)1000))); // get rid of math in QML
    m_genPowerDachS = QString().asprintf("%0.2f", (double)((double)(qAbs(m_generatorPowerDachS)/(double)1000))); // get rid of math in QML
    m_genPowerDachN = QString().asprintf("%0.2f", (double)((double)(qAbs(m_generatorPowerDachN)/(double)1000))); // get rid of math in QML
    m_genPowerGaube = QString().asprintf("%0.2f", (double)((double)(qAbs(m_generatorPowerGaube)/(double)1000))); // get rid of math in QML
    m_genPowerGarage = QString().asprintf("%0.2f", (double)((double)(qAbs(m_generatorPowerGarage)/(double)1000))); // get rid of math in QML

    if(m_generatorPowerTotal <= 5) setSunColor(0);          // Grauer SonnenHintergrund
    else setSunColor(1);                                    // Grüner SonnenHintergrund

    // Gelbsättigung der Sonne berechnen
    m_SunBGColor = QRgb(0xFFFF00);                          // vorbelegen mit GELB

    unsigned int blueVal = m_generatorPowerTotal/40;
    blueVal = std::min((unsigned int)254, blueVal);
//    std::cout << "blueVal  = " << blueVal << std::endl;    // Display blueVal

    m_SunBGColor.setBlue(255 - (blueVal));                  // Weißanteil verringern -> Sättigung erhöhen
//    std::cout << "m_generatorPowerTotal  = " << m_generatorPowerTotal << std::endl;    // Display total Power

    m_generatorTotalEnergy = (evcc.getPVGesamtErtrag());       // [W] integer, no fraction

    // Werte für Anzeige berechnen und als QString ausgeben
    m_generatorTotalEnergy = m_generatorTotalEnergy / 1000;

    if(m_generatorPowerTotal == 0) {
        m_generatorColor = VLIGHTGRAY;                  // helles Hellgrau, keine QML Basic/SVG color
    }
    else {
        m_generatorColor = LIMEGREEN;                   // Hellgrün
    }

    // Ertragswerte der einzelnen Wechselrichter in Membervariablen speichern
    m_generatorDachSEnergy  = (evcc.getPVDachSErtrag());                          // [W] integer, no fraction
    m_genEnergyDachS = QString().asprintf("%6.0f", qAbs(m_generatorDachSEnergy));    // get rid of math in QML
    m_generatorDachNEnergy  = (evcc.getPVDachNErtrag());                          // [W] integer, no fraction
    m_genEnergyDachN = QString().asprintf("%6.0f", qAbs(m_generatorDachNEnergy));    // get rid of math in QML
    m_generatorGaubeEnergy  = (evcc.getPVGaubeErtrag());                          // [W] integer, no fraction
    m_genEnergyGaube = QString().asprintf("%6.0f", qAbs(m_generatorGaubeEnergy));    // get rid of math in QML
    m_generatorGarageEnergy = (evcc.getPVGarageErtrag());                         // [W] integer, no fraction
    m_genEnergyGarage = QString().asprintf("%6.0f", qAbs(m_generatorGarageEnergy));  // get rid of math in QML
    m_genEnergyTotal = QString().asprintf("%3.2f", qAbs(m_generatorTotalEnergy));    // get rid of math in QML
}

// battery handling ----------------------------------------------------------
void PowerNodeModel::batteryHandling(void)
{
#if defined DEMOMODE
    m_batteryPower = (rand() % 10000) - 5000;
    //    m_batteryPower = 0;               // test
    m_batteryPercentage = rand() % 100;
    m_battTemp = 30.0 + (rand() % 30) - 15;
#else
    m_batteryPower = -(evcc.getStorageSystemActualPower());  // [W] integer, no fraction
    m_batteryPercentage = evcc.getStorageSystemSOC();        // [%] integer, no fraction
    m_battTemp = evcc.getStorageSystemTemperature();         // [°] double, fraction (27.1)
#endif

    m_battPowerAnzeige = QString().asprintf("%0d", m_batteryPower);

    // Werte für Anzeige berechnen und als QString ausgeben
    m_battPowerAnzeige = QString().asprintf("%0.2f", (double)((double)(qAbs(m_batteryPower)/(double)1000))); // get rid of math in QML

    // change text and color depending on power value
    if(m_batteryPower == 0) {
        m_batteryText = "";                             // kein Strom  -> kein Text
        m_batteryColor = VLIGHTGRAY;                    // helles Hellgrau, keine QML Basic/SVG color
    }
    else if(m_batteryPower > 0) {
        m_batteryText = "Batterie-ladung";              // Batterie wird geladen
        m_batteryColor = LIMEGREEN;                     // Hellgrün
    }
    else {                                              // Batterie wird entladen
//        m_batteryPower = qAbs(m_batteryPower);           // auch negative Werte (bei Entladung) werden positiv dargestellt...
        m_batteryText = "Batterie-entladung";           // ... nur der Text ändert sich
        m_batteryColor = FORESTGREEN;                   // Dunkelgrün
    }

    // change battery icon depending on battery percentage (quasi Analog)
    m_batteryFill = m_batteryPercentage;
}

// grid handling -------------------------------------------------------------
void PowerNodeModel::gridHandling(void)
{
#if defined DEMOMODE
    m_gridEnergyImport += (10 + (rand() % 100));    // Verbrauchszähler Richtung Netz
    m_gridEnergyExport += (100 + (rand() % 100));   // Einspeisezähler Richtung Netz

    m_gridPower = (rand() % 10000) - 5000;
//    m_gridPower = 0;
#else
    m_gridEnergyImport = evcc.getSmartMeterConsumption();   // [kW] double, fraction (7322.8)
    m_gridEnergyExport = evcc.getSmartMeterSurplus();       // [kW] double, fraction (43852.6)
    m_gridPower = -(evcc.getSmartMeterActualPower());       // [W] integer, no fraction
#endif

    // Werte nur positiv anzeigen, Richtung kommt über die Farbe und die Pfeile
    m_gridPowerAnzeige = QString().asprintf("%0.2f", (double)((double)(qAbs(m_gridPower)/(double)1000))); // get rid of math in QML

//    qDebug() << "m_gridPower: " << m_gridPower;

    if (m_gridPower <= -5)                              // Netzbezug    (-5 weil gerundet wird)
    {
        m_gridColor = FIREBRICK;                        // Dunkelrot
        m_gridText = "Netzbezug";
    }
    else if (m_gridPower >= 5)                           // Einspeisung  (5 weil gerundet wird)
    {
        m_gridColor = LIMEGREEN;                        // Hellgrün
        m_gridText = "Netz-einspeisung";
    }
    else
    {
        m_gridColor = VLIGHTGRAY;                       // helles Hellgrau, keine QML Basic/SVG color
        m_gridText = "";                                // kein Strom  -> kein Text
    }
}

// EV icon handling
void PowerNodeModel::switchEVIcons()
{
    m_realPics = !m_realPics;                           // toggle icon versions
    wallboxHandling();                                  // update EV icons
    emit chargingDataChanged();                         // refresh GUI
}


QString PowerNodeModel::chargeModeButtonTxt()
{
    return (m_chargeModeManual);
}

// das ist das Original für evcc < 0.316.0 - erst mal aufheben!
// setting ChargeMode handling
// void PowerNodeModel::switchChargeMode(QString value)
// {
//     if      (value == "OFF")                                            //  EVCC      EDLD
//         m_setChargeModeString = (m_actDataProviderStr.toUpper() == "EVCC" ? "off"   : "off"     );
//     else if (value == "QUICK")
//         m_setChargeModeString = (m_actDataProviderStr.toUpper() == "EVCC" ? "now"   : "quick"   );
//     else if (value == "SURPLUS")
//         m_setChargeModeString = (m_actDataProviderStr.toUpper() == "EVCC" ? "pv"    : "surplus" );
//     else if (value == "MANUAL")
//         m_setChargeModeString = (m_actDataProviderStr.toUpper() == "EVCC" ? "minpv" : "manual"  );
//     else
//         m_setChargeModeString = (m_actDataProviderStr.toUpper() == "EVCC" ? "pv"    : "surplus" );  // default mode

//     downler.doSetChargeMode();
//     emit chargingDataChanged();                         // refresh GUI
// }
// das ist das Original für evcc < 0.316.0 - erst mal aufheben!

// --- das ist der neue Code für evcc >= 0.316.0
// setting ChargeMode handling
void PowerNodeModel::switchChargeMode(QString value)
{
    if (!downler.haControlAllowed()) return;
    if (value == "OFF") m_setChargeModeString = "off";
    else if (value == "QUICK") m_setChargeModeString = "now";
    else if (value == "SURPLUS") m_setChargeModeString = "pv";
    else return;
    downler.doSetChargeMode();
    emit haControlChanged();
}

void PowerNodeModel::changeAlwaysCharge(QString state)
{
    // Hier kannst du direkt die Downloader-Methode ansprechen
    if (!downler.haControlAllowed()) return;
    downler.doSetAlwaysCharge(state);
    emit haControlChanged();
    emit chargingDataChanged();                         // refresh GUI
}
// --- das ist der neue Code für evcc >= 0.316.0

void PowerNodeModel::changeChargeMode(QString value)
{
    if (!downler.haControlAllowed()) return;
    switchChargeMode(value);
    showChargeMode();
    emit chargingDataChanged();                         // refresh GUI
}
void PowerNodeModel::showChargeMode()
{
    m_chargeModeManual = (m_actDataProviderStr.toUpper() == "EVCC" ? "Min+PV" : "MANUAL");
    emit chargingDataChanged();                         // refresh GUI
}
// \setting ChargeMode handling

// setting Manual Current handling
void PowerNodeModel::switchManualCurrent()
{
    m_EVManualCurrentS = QString::number(m_EVManualCurrent / 1000 * 230 / 1000 * (m_EVconfiguredPhases )) + " kW max.";   // Leistung berechnen (Strom[mA] * Spannung[V] / 1000) ergibt [kW])
    emit chargingDataChanged();                         // refresh GUI

    m_ManualSetCurrent = m_EVManualCurrent;
    downler.doSetManualCurrent();
}
void PowerNodeModel::setManualCurrent(int number)
{
    if (!downler.haControlAllowed()) return;
    m_ManualSetCurrent = number;
    downler.doSetManualCurrent();
    emit haControlChanged();
}
// \setting Manual Current handling

// show manual current handling
void PowerNodeModel::showManualCurrent()
{
    const double current = downler.haMaxCurrent();
    if (current >= 0) m_EVManualCurrent = current * 1000;
    m_EVManualCurrentS = current >= 0 && (m_EVconfiguredPhases == 1 || m_EVconfiguredPhases == 3)
            ? QString::number(current * 230.0 / 1000 * m_EVconfiguredPhases, 'f', 2) + " kW max."
            : QStringLiteral("-- kW max.");   // Leistung berechnen (Strom[mA] * Spannung[V] / 1000) ergibt [kW])
    emit chargingDataChanged();                         // refresh GUI
}
// \show manual current handling

// show used phases handling
void PowerNodeModel::showUsedPhases()                   // zeigt die Rückmeldung von der Wallbox (Ausgang X1 aktiv/nicht aktiv)
{
    m_EVusedPhasesS = (evcc.getEVactivePhases() == 1 ? "1 Phase" : evcc.getEVactivePhases() == 3 ? "3 Phasen" : "-- Phasen");
    //m_EVusedPhasesS = QString(m_EVChargerPhases).toInt();
    emit chargingDataChanged();                         // refresh GUI
}
// \show used phases handling

// setting Charging Phases handling
void PowerNodeModel::setChargerPhases(int number)
{
    if (!downler.haControlAllowed() || (number != 0 && number != 1 && number != 3)) return;
    downler.sendHAControl("phases", QString::number(number));
    emit haControlChanged();                         // refresh GUI
}
// \setting Charging Phases handling

// show Charging Phases handling
void PowerNodeModel::showManualPhases()
{
    emit chargingDataChanged();                         // refresh GUI
}
// \show Charging Phases handling

// setting batteryDischargeControl feature
void PowerNodeModel::setBatDcControl(qreal number)
{
    downler.doSetBatDcControl(number < 0.5 ? false : true);
}

// setting batteryDischargeControl feature
void PowerNodeModel::setBufferSoc(int number)
{
    downler.doSetBufferSoc(number);
}

// setting batteryDischargeControl feature
void PowerNodeModel::setPrioritySoc(int number)
{
    downler.doSetPrioritySoc(number);
}


// show "Eval.Points" handling
//void PowerNodeModel::showEvalPtsTxt()
//{
//    m_actDataProviderStr = downler.getDataProvider();
//    emit chargingDataChanged();                         // refresh GUI
//}
// \show "Eval.Points" handling

// wallbox handling ----------------------------------------------------------
void PowerNodeModel::wallboxHandling()
{
    //EvccJSON &smchaXML = evcc;           // Umleitung auf die korrekte Klasse

#if defined DEMOMODE
    m_chargingPower = rand() % 4000;
    m_chargedEnergy += rand() % 100000;
    m_sessionEnergy += 10;
    m_evalPoints += 1;
    m_evalPoints = m_evalPoints % 11;

    bool test = rand() % 2;                      // test
    test == 1 ? m_chargingPower = rand() % 4000 : m_chargingPower = 0;    // test
    m_evAttached = rand() % 2;                  // test
    m_evAttached == 1 ? m_evAttached = true : m_evAttached = false;    // test

    if(m_evAttached == true)                        // cable attached to ev (car/bike)
    {
        m_wallboxCar = "Icons/electric-car-icon_steckt_weiss_transparent.png";
//        m_wallboxScoot  = "Icons/electric-scooter_icon_steckt_weiss_transparent_rad.png";
        m_wallboxScoot  = "Icons/electric-scooter_real_steckt_transparent.png";

        if(m_chargingPower > 1){                    // keine Ladung aktiv ->
            m_wallboxColor = DODGERBLUE;            // schickes Blau
        }
        else
        {                                           // Ladung aktiv ->
            m_wallboxColor = DARKBLUE;              // dunkles Blau
        }
    }
    else
    {
        m_wallboxCar = "Icons/electric-car-icon_weiss_transparent.png";
        m_wallboxScoot  = "Icons/electric-scooter_icon_weiss_transparent_rad.png";

        m_wallboxColor =VLIGHTGRAY ;                // helles Hellgrau, keine QML Basic/SVG color
    }
#else
    m_evalPoints = evcc.getEVEvaluationPoints();            // [] integer, no fraction
    m_chargingPower = evcc.getEVActualPower();              // [W] integer, no fraction
    m_chargedEnergy = evcc.getEVTotalEnergy();              // [W] integer, no fraction
    m_sessionEnergy = evcc.getEVSessionEnergy();            // [W] integer, no fraction
    m_EVChargingMode = evcc.getEVChargeMode();              // QString
    m_Output = evcc.getEVOutput();                          // [] integer, no fraction
    m_EVconfiguredPhases = evcc.getEVconfiguredPhases();    // [] integer, no fraction
    m_actDataProviderStr = downler.getDataProvider();


    // Werte für Anzeige berechnen und als QString ausgeben
    m_charPower = QString().asprintf("%0.3f", (double)((double)(qAbs(m_chargingPower)/(double)1000))); // get rid of math in QML
    m_charEnergy = QString().asprintf("%0.2f", (double)((double)(qAbs(m_chargedEnergy)/(double)1000))); // get rid of math in QML
    m_sessEnergy = QString().asprintf("%0.3f", (double)((double)(qAbs(m_sessionEnergy)/(double)1000))); // get rid of math in QML

    // derive attach state and charging state from wallbox states
    /*    // color selection
       "State" = Current state of the charging station
        0 : starting
        1 : not ready for charging; e.g. unplugged, X1 or "ena" not enabled, RFID not enabled, ...
        2 : ready for charging; waiting for EV charging request (S2)
        3 : charging
        4 : error
        5 : authorization rejected
    */

    if (((evcc.getEVState() == 2) || (evcc.getEVState() == 3))      // ready for or actually charging
      && (m_chargingPower == 0))                                            // state ready for charging (alles vorbereitet)
    {
        m_wallboxColor = DODGERBLUE;                                        // Ladung vorbereitet -> schickes mittleres Blau
    }
    else if ((evcc.getEVState() == 3) && (m_chargingPower > 0))         // state=charging && power>0
    {
        m_wallboxColor = DARKBLUE;                                          // Ladung startet oder läuft -> dunkles Blau
    }
    else if (evcc.getEVState() == 4)                                    // Error oder rejected
    {
        m_wallboxColor = FIREBRICK ;                                        // -> dunkles Rot
    }
    else if (((evcc.getEVState() <= 2) || (evcc.getEVState() == 5))
         && ((evcc.getEVPlug() == 5) || (evcc.getEVPlug() == 7)))   // Stecker steckt aber Wallbox not ready
    {
        m_wallboxColor = LIGHTBLUE ;                                        // helles Blau
    }
    else
        m_wallboxColor = VLIGHTGRAY ;                                       // helles Hellgrau, keine QML Basic/SVG color

    /*  // picture selection
       "Plug" = Current condition of the loading connection
        0 unplugged
        1 plugged on charging station
        3 plugged on charging station plug locked
        5 plugged on charging station plugged on EV
        7 plugged on charging station plug locked plugged on EV

        "Enable sys" = Enable state for charging (contains Enable input, RFID, UDP,..)
    */

    if (evcc.getEVPlug() >= 5)              // Stecker an EV und Wallbox sind eingesteckt
    {
        if(m_realPics == false)
        {
            m_wallboxCar = "Icons/electric-car-icon_steckt_weiss_transparent.png";
            m_wallboxScoot = "Icons/electric-scooter_icon_steckt_weiss_transparent_rad.png";
        }
        else
        {
            m_wallboxCar = "Icons/electric-car_real_steckt_transparent.png";
            m_wallboxScoot = "Icons/electric-scooter_real_steckt_transparent.png";
        }
    }
    else
    {
        if(m_realPics == false)
        {
            m_wallboxCar = "Icons/electric-car-icon_weiss_transparent.png";
            m_wallboxScoot = "Icons/electric-scooter_icon_weiss_transparent_rad.png";
        }
        else
        {
            m_wallboxCar = "Icons/electric-car_real_transparent.png";
            m_wallboxScoot = "Icons/electric-scooter_real_transparent.png";
        }
    }

    // all conditions true for charging but no current flowing -> EV state is "fully charged"
    if ((evcc.getEVPlug() >= 5) && (evcc.getEVState() == 2) && (m_chargingPower == 0))
    {
        if(m_realPics == false)
        {
            m_wallboxCar = "Icons/electric-car-icon_steckt_gruen_transparent.png";
            m_wallboxScoot  = "Icons/electric-scooter_icon_steckt_gruen_transparent_rad.png";
        }
        else
        {
            m_wallboxCar = "Icons/electric-car_real_steckt_gruen_transparent.png";
            m_wallboxScoot  = "Icons/electric-scooter_real_steckt_gruen_transparent.png";
        }
    }

#endif
}

// consumption handling ----------------------------------------------------------
void PowerNodeModel::consumptionHandling(void)
{
    // WP-Leistung separat anzeigen; Gesamtverbrauch für Energieflüsse unverändert lassen.
    m_heatPumpPowerW = (m_messageFlag & EVCCFlag) ? -1.0 : evcc.getHeatPumpPowerW();
    m_heatPumpEnergyKWh = (m_messageFlag & EVCCFlag) ? -1.0 : evcc.getHeatPumpEnergyKWh();
#if defined DEMOMODE
    m_totalPowerConsumption = rand() % 10000;
    //m_totalPowerConsumption = 0;
#else
    m_totalPowerConsumption = m_generatorPowerTotal     - (  (m_gridPower)
                                                        + (m_chargingPower)
                                                        + (m_batteryPower) );

    m_totalPowerConsumption = qAbs(m_totalPowerConsumption);  // Werte nur positiv anzeigen, Richtung kommt über die Farbe und die Pfeile

    // Hausverbrauch ohne Wärmepumpe [W]; nur den Anzeigewert korrigieren.
    // Gesamtverbrauch bleibt für Energieflusspfeile und Farbflächen erhalten.
    if (m_heatPumpPowerW >= 0.0) {
        const double housePowerW = std::max(0.0, static_cast<double>(m_totalPowerConsumption) - m_heatPumpPowerW);
        m_totPowerConsumption = QString().asprintf("%0.2f", housePowerW / 1000.0);
    } else {
        // Ohne WP-Messwert ist der reine Hausverbrauch nicht bestimmbar.
        m_totPowerConsumption = QStringLiteral("\u2014");
    }

#endif

    if(m_totalPowerConsumption == 0) {
        m_homeColor = VLIGHTGRAY;                   // helles Hellgrau, keine QML Basic/SVG color
    }
    else {
        m_homeColor = LIMEGREEN;                    // Hellgrün
    }
}

// arrows handling ----------------------------------------------------------
void PowerNodeModel::arrowsHandling(void)
{
    // PV to battery
    if((m_batteryPower > 9) && (m_generatorPowerTotal > 0))
    {
        m_pv2batt = true;
    }
    else
    {
        m_pv2batt = false;
    }

    // PV to house
    if((m_totalPowerConsumption > 9) && (m_generatorPowerTotal > 0))
    {
        m_pv2house = true;
    }
    else
    {
        m_pv2house = false;
    }

    // PV to grid
    if((m_gridPower >= 5) && (m_generatorPowerTotal > 9))    // (5 weil gerundet wird)
    {
        m_pv2grid = true;
    }
    else
    {
        m_pv2grid = false;
    }

    // battery to house
    if(((m_batteryPower < -9) && (m_generatorPowerTotal == 0)) ||     // PV keine Leistung
            ((m_batteryPower < -9) && (m_totalPowerConsumption > 0))) // Haus braucht Energie -> Batterieentladung
    {
        m_batt2house = true;
    }
    else
    {
        m_batt2house = false;
    }

    // house to battery (battery conditioning when PV is off for long time)
//    if((m_batteryPower > 9) && (m_generatorPowerTotal == 0) &&
    if((m_batteryPower > 1) && (m_generatorPowerTotal < m_batteryPower) &&  // Batterieladung > PV-Leistung -> kommt aus Netz
            (m_totalPowerConsumption > 0) && (m_gridPower < 0))             //  und Hausverbrauch u. Netzbezug
    {
        m_house2batt = true;
    }
    else
    {
        m_house2batt = false;
    }

    // grid to house
    if((m_gridPower <= -5) /*&& (m_totalPowerConsumption > 9)*/)    // (-5 weil gerundet wird)
    {
        m_grid2house = true;
    }
    else
    {
        m_grid2house = false;
    }

    // house to grid        // generator is off (night) and battery feeds house and temporarily the grid
    if((m_gridPower >= 5) && (m_generatorPowerTotal == 0))    // m_gridPowerAnzeige >= 10    // (5 weil gerundet wird)
    {
        m_house2grid = true;
    }
    else
    {
        m_house2grid = false;
    }

    // house to wallbox (charging of electric vehicle)
    if(m_chargingPower > 0)
    {
        m_house2charger = true;
    }
    else
    {
        m_house2charger = false;
    }

}

// shade handling  ----------------------------------------------------------
void PowerNodeModel::shadeHandling(void)
{
    // Anteil Netzbezug in ROT von unten kommend einblenden
    if(m_gridPower <= -5){                                // Netzbezug   (-5 weil gerundet wird)
        m_homeBotRedH = std::min((double)(qAbs(m_gridPower) / (double)m_totalPowerConsumption), (double)1) * 270;    // Höhe Home rectangle = 270 (war (double).5)
    }
    else
    {
        m_homeBotRedH = 0;
    }

    // Anteil Akkubezug in GRÜN von oben kommend einblenden
    if(m_batteryPower < 0){                            // Batteriebezug
        m_homeTopGreenH = std::min((double)(qAbs(m_batteryPower) / (double)m_totalPowerConsumption), (double)1) * 270;    // Höhe Home rectangle = 270 (war (double).5)
    }
    else
    {
        m_homeTopGreenH = 0;
    }
}

// get type of icon for car/scooter
void PowerNodeModel::getIconType()
{
    // open PVconfig.ini
    QDir dir("./");
    // to use/start from the current directory, we have to apply "./" as absoluteFilePath...
    QString filepath = dir.absoluteFilePath("./");              // path of PV-Anzeige.exe _at runtime_ (_not_ in Qt Creator!!)
    QFile file;

    // ... but to remove the dot in the middle of the resulting path, this "./" has to be removed again, before adding "debug/release" below
    // this is not absolutely neccessary but it's cleaner ;)
    filepath.chop(2);                                           // get rid of "./" in the middle of the path

    // catch case "running in QT Creator"
    if (filepath.contains("-Debug"))
        file.setFileName(filepath + "PVconfig.ini");      // add filename to path
    else if (filepath.contains("-Release"))
        file.setFileName(filepath + "PVconfig.ini");    // add filename to path
    else
        file.setFileName(filepath + "PVconfig.ini");            // add filename to path

    if(file.exists())                                           // check file access
    {
        if (!file.open(QIODevice::ReadOnly))
        {
            // Error while loading file
            std::cerr << "Error while loading PVconfig.ini" << std::endl;
        }
        else
        {
            while (!file.atEnd())
            {
                QString line = file.readLine();
                if (line.contains("[INIVERSION]"))
                {
                    QString iniVersion = (QString(file.readLine()).remove(QChar('\r'))).remove(QChar('\n'));     // Ini-Version 1.xx

                    if((iniVersion.left(1) >= VERSIONMAJOR) /*&& (iniVersion.right(2) >= VERSIONMINOR)*/)
                    {
                        QString line = file.readLine();
                        if (line.contains("[REALPICS]"))
                        {
                            m_realPics = (QString(QString(file.readLine()).remove(QChar('\r'))).remove(QChar('\n')).toInt() == 0) ? false : true;     // Icon Flag
                        }
                    }
                    else
                    {
                        // Error wrong INI-File version
                        std::cerr << "Error wrong INI-File version" << std::endl;
                    }
                }
            }
        }
        file.close();
    }
    else
    {
        // Error while loading file
        std::cerr << "Error: PVconfig.ini doesn't exist (at the given path)" << std::endl;
    }
}
