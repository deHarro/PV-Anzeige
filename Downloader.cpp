#include <iostream>
#include <QCoreApplication>

#include "Downloader.h"
#include "PowerNodeModel.h"
#include "qjsondocument.h"
#include "qjsonobject.h"
#include "EvccJSON.h"

#include <QSettings>
#include <QFile>
#include <QFileInfo>
#include <QTimer>
#include <QDir>
#include <QDebug>
#include <QDateTime>
#include <QJsonArray>
#include <QVariant>

// globally defined in main.cpp
extern QString m_setChargeModeString;
extern QString m_JSONfiledata;
extern QString m_JSONevccData;
extern int m_ManualSetCurrent;
extern int m_ChargerPhases;
extern QByteArray m_XMLfiledata;

EvccJSON evcc;
extern quint8 m_messageFlag;

Downloader::Downloader(QObject *parent) :
    QObject(parent)
{
    // holt IP und Port aus der Ini-Datei
    getRPiParameter();
    jsonEVCCManager = new QNetworkAccessManager(this);

    // Die Verbindung wird auch nur EINMAL hergestellt
    connect(jsonEVCCManager, SIGNAL(finished(QNetworkReply*)),
            this, SLOT(replyFinishedEVCCJSON(QNetworkReply*)));
}

// 3 settings for load balance "battery <> EV" in evcc
//  batterydischargecontrol/{enable}   - {enable} == true/false
//  buffersoc/{soc}                    - {soc} == 0..100
//  prioritysoc/{soc}                  - {soc} == 0..100

// set BatteryDischargeControl - Verhindere Entladung im Schnell-Modus und bei geplantem Laden.
void Downloader::doSetBatDcControl(bool input)
{
    QString parameter = "batterydischargecontrol/" + QString(input == 0 ? "false" : "true");
    sendParamToEvcc(parameter);
}

// set bufferSOC - Batterieunterstütztes Fahrzeugladen ab x% im Hausakku
void Downloader::doSetBufferSoc(int input)
{
    QString parameter = "buffersoc/" + QString::number(input);
    sendParamToEvcc(parameter);
}

// set prioritySOC - Priorisiere die Hausbatterie bis sie x% erreicht hat
void Downloader::doSetPrioritySoc(int input)
{
    QString parameter = "prioritysoc/" + QString::number(input);
    sendParamToEvcc(parameter);
}

// send parameters to evcc - umgestellt auf Lambda-Variante (Reaktion auf Ergebnis direkt im Aufruf formuliert)
void Downloader::sendParamToEvcc(QString param)
{
    QUrl EvccAddr = "http://" + m_EvccIP + ":" + m_EvccPort + "/api/" + param;
    QNetworkRequest request(EvccAddr);

    // Wir schicken den POST-Befehl ab
    QNetworkReply *reply = jsonEVCCManager->post(request, QByteArray()); // Leerer Body für API-Calls oft okay

    // DAS LAMBDA (Der "Post-it" Zettel)
    // [reply, param, this] bedeutet: Wir nehmen diese Infos mit auf den Zettel
    connect(reply, &QNetworkReply::finished, [reply, param, this]() {

        if (reply->error() == QNetworkReply::NoError) {
            this->m_lastStatus = "OK: " + param; // Hier wird 'this' gebraucht!

            // ERFOLG: Wir sehen im Output genau, welcher Parameter geklappt hat
            qDebug() << "EVCC-Update ERFOLGREICH für:" << param;

            // Hier könnten wir sogar direkt Flags setzen, z.B.:
            // m_messageFlag |= EVCCFlag;
        } else {
            // FEHLER:
            qDebug() << "EVCC-Update FEHLER bei:" << param << " Grund:" << reply->errorString();
        }

        // Den Speicher wieder freigeben
        reply->deleteLater();
    });
}
// \send parameters to evcc



// set charging mode of evcc ----------------------------------------
// possible Charge Modes
// http://192.168.xx.xx:7070/api/loadpoints/1/mode=off
// http://192.168.xx.xx:7070/api/loadpoints/1/mode=now
// http://192.168.xx.xx:7070/api/loadpoints/1/mode=pv
// http://192.168.xx.xx:7070/api/loadpoints/1/mode=minpv

void Downloader::doSetChargeMode(void)
{
    sendHAControl("mode", m_setChargeModeString);
}

void Downloader::doSetAlwaysCharge(QString state)
{
    sendHAControl("alwayscharge", state);
}

// \set charging mode of SmartCharger ----------------------------------------

// set manual current of SmartCharger ----------------------------------------
// moegliche Ladeströme: 6000, 7020, 7980, 9000, 10020, 10980, 12000, 13020, 13980, 15000, 16020, 16980, 18000, 19020, 19980,
//                       21000, 22020, 22980, 24000, 25020, 25980, 27000, 28020, 28980, 30000, 31020, 31980 (mA)
// http://192.168.xx.xx:18001/remote?manualcurrent=6000
// http://192.168.xx.xx:18001/remote?manualcurrent=12000
// http://192.168.xx.xx:18001/remote?manualcurrent=18000
// http://192.168.xx.xx:18001/remote?manualcurrent=31980 (für 32000)

void Downloader::doSetManualCurrent(void)
{
    manualCurrentTmp = QString::number(m_ManualSetCurrent);

    sendHAControl("current", QString::number(m_ManualSetCurrent / 1000));
}
// \set manual current of SmartCharger ----------------------------------------

// set number of phases to use for EV ----------------------------------------
// V2.14: Kein direkter Phasen-POST an evcc.
bool Downloader::haControlFresh() const
{
    return m_haControlOnline && m_haControlAge.isValid() && m_haControlAge.elapsed() < 6000;
}

bool Downloader::haControlAllowed() const
{
    return haControlFresh() && !m_haCommandPending && m_haControl.value("ready").toBool();
}

bool Downloader::haAutoEnabled() const
{
    return haControlFresh() && m_haControl.value("autoEnabled").toBool();
}

double Downloader::haMaxCurrent() const
{
    return haControlFresh() ? m_haControl.value("maxCurrent").toDouble(-1) : -1;
}

int Downloader::haPhaseSelection() const
{
    if (!haControlFresh()) return -1;
    return m_haControl.value("selection").toInt(-1);
}

QString Downloader::haControlStatus() const
{
    if (haControlFresh() && m_haControl.value("timer").toString() == "active") {
        const QDateTime until = QDateTime::fromString(m_haControl.value("until").toString(), Qt::ISODate);
        if (until.isValid()) {
            const qint64 secs = qMax<qint64>(0, QDateTime::currentDateTimeUtc().secsTo(until));
            return QString("Pause: %1:%2").arg(secs / 60, 2, 10, QChar('0')).arg(secs % 60, 2, 10, QChar('0'));
        }
        return QStringLiteral("Umschaltpause");
    }
    if (m_haCommandPending) return QStringLiteral("HA: Befehl laeuft");
    if (!haControlFresh()) return QStringLiteral("HA: keine Freigabe");
    if (!m_haControl.value("ready").toBool()) return QStringLiteral("HA: gesperrt");
    if (!m_haCommandError.isEmpty()) return m_haCommandError;
    if (!haAutoEnabled()) return QStringLiteral("HA-Auto aus");
    return QString();
}

void Downloader::doDownloadHAControl()
{
#ifndef Q_OS_WASM
    if (m_haControlPending || m_haUrl.isEmpty() || m_haToken.isEmpty()) return;
    QUrl url(m_haUrl);
    if (!url.isValid() || url.host().isEmpty() || !url.userInfo().isEmpty()
            || (url.scheme() != "http" && url.scheme() != "https")) return;
    url.setPath(QStringLiteral("/api/template"));
    url.setQuery(QString());
    url.setFragment(QString());
    if (!m_haControlManager) m_haControlManager = new QNetworkAccessManager(this);
    QNetworkRequest req(url);
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    req.setRawHeader("Authorization", QByteArray("Bearer ") + m_haToken.toUtf8());
    static const QString tpl = QString::fromUtf8(R"HATPL(
{% set timer = states('timer.keba_pause') %}
{% set manual = states('input_boolean.keba_manuell_uebersteuert') %}
{% set auto = states('input_boolean.ha_evcc_automatik') %}
{% set target = states('input_number.keba_soll_phasen') | int(-1) %}
{% set lp = state_attr('sensor.evcc_daten','loadpoints') %}
{% set configured = lp[0].phasesConfigured | int(-1) if lp and lp[0] is defined else -1 %}
{% set scripts_idle = is_state('script.keba_pvanzeige_befehl','off') and is_state('script.keba_pause_wechsel_zu_1_phase_mit_pause','off') and is_state('script.keba_pause_wechsel_zu_3_phasen_mit_pause','off') and is_state('script.keba_manuell_1_phase_klick','off') and is_state('script.keba_manuell_3_phasen_klick','off') and is_state('script.keba_manuell_automatik_klick','off') %}
{{ {'ready': timer == 'idle' and scripts_idle and manual in ['on','off'] and auto in ['on','off'] and target in [1,3] and configured in [1,3],
    'autoEnabled': auto == 'on', 'selection': target if manual == 'on' and target in [1,3] else (0 if manual == 'off' and auto == 'on' else -1),
    'maxCurrent': lp[0].maxCurrent | float(-1) if lp and lp[0] is defined else -1,
    'timer': timer, 'until': state_attr('timer.keba_pause','finishes_at') | string} | to_json }}
)HATPL");
    const QJsonObject payload{{QStringLiteral("template"), tpl}};
    m_haControlPending = true;
    const int generation = m_haControlGeneration;
    QNetworkReply *reply = m_haControlManager->post(req, QJsonDocument(payload).toJson(QJsonDocument::Compact));
    QTimer::singleShot(5000, reply, [reply]() { if (!reply->isFinished()) reply->abort(); });
    connect(reply, &QNetworkReply::finished, this, [this, reply, generation]() {
        m_haControlPending = false;
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const auto doc = QJsonDocument::fromJson(reply->readAll());
        if (generation == m_haControlGeneration) {
            m_haControlOnline = reply->error() == QNetworkReply::NoError && status == 200
                    && doc.isObject() && doc.object().value("ready").isBool();
            if (m_haControlOnline) { m_haControl = doc.object(); m_haControlAge.start(); }
            else qWarning() << "HA Keba: Statusabruf fehlgeschlagen (HTTP" << status << ")";
        }
        reply->deleteLater();
    });
#endif
}

void Downloader::sendHAControl(const QString &command, const QString &value)
{
#ifndef Q_OS_WASM
    if (!haControlAllowed()) { qWarning() << "HA Keba: Bedienung gesperrt"; return; }
    if (command == "phases" && value == "0" && !haAutoEnabled()) return;
    QUrl url(m_haUrl);
    if (!url.isValid() || url.host().isEmpty() || !url.userInfo().isEmpty()
            || (url.scheme() != "http" && url.scheme() != "https")) return;
    url.setPath(QStringLiteral("/api/services/script/keba_pvanzeige_befehl"));
    url.setQuery(QString());
    url.setFragment(QString());
    if (!m_haControlManager) m_haControlManager = new QNetworkAccessManager(this);
    QNetworkRequest req(url);
    req.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    req.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    req.setRawHeader("Authorization", QByteArray("Bearer ") + m_haToken.toUtf8());
    const QJsonObject payload{{QStringLiteral("command"), command}, {QStringLiteral("value"), value}};
    m_haCommandPending = true;
    m_haCommandError.clear();
    ++m_haControlGeneration;
    QNetworkReply *reply = m_haControlManager->post(req, QJsonDocument(payload).toJson(QJsonDocument::Compact));
    // Direkter script-Service wartet auf Ende. Kein Wiederholen bei Timeout.
    QTimer::singleShot(300000, reply, [reply]() { if (!reply->isFinished()) reply->abort(); });
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (reply->error() != QNetworkReply::NoError || status != 200) {
            m_haCommandError = QStringLiteral("HA: Befehl pruefen");
            qWarning() << "HA Keba: Befehl fehlgeschlagen (HTTP" << status << ") - keine Wiederholung";
        }
        m_haCommandPending = false;
        m_haControlOnline = false;  // neue Statusantwort erforderlich, bevor wieder bedient werden kann
        ++m_haControlGeneration;
        reply->deleteLater();
        doDownloadHAControl();
    });
#else
    Q_UNUSED(command);
    Q_UNUSED(value);
#endif
}
// \set number of phases to use for EV ----------------------------------------

// Wer liefert die Anzeigedaten
QString Downloader::getDataProvider(void)
{
    return m_DataProvider;                              // String mit EVCC
}

// Passt die INI zur Programmversion
QString Downloader::getiniVersion(void)
{
    return m_iniVersion;                                // String mit der version der INI-Datei
}

// download JSON data from EVCC ----------------------------------
void Downloader::doDownloadEVCCJSON(void)
{
    // Kein zweiter GET, solange der vorige noch laeuft.
    if (m_evccGetPending) return;
    QUrl EVCCapiAddr = "http://" + m_EvccIP + ":" + m_EvccPort + "/api/state";

    // Einfach abschicken. Der Manager weiß durch den connect im Konstruktor
    // schon ganz genau, wo er die Antwort abgeben muss.
    m_evccGetPending = true;
    ++m_evccGetSequence;
    QNetworkReply *reply = jsonEVCCManager->get(QNetworkRequest(EVCCapiAddr));
    reply->setProperty("evccStateSequence", QVariant::fromValue(m_evccGetSequence));
    QTimer::singleShot(8000, reply, [reply]() {
        if (reply->isRunning()) reply->abort();
    });
}

void Downloader::replyFinishedEVCCJSON(QNetworkReply *reply)
{
    // Der Manager verarbeitet auch POSTs. Deren Antworten gehoeren NICHT
    // in den /api/state-Cache; ihre eigenen finished-Handler entsorgen sie.
    if (reply->operation() != QNetworkAccessManager::GetOperation) return;
    m_evccGetPending = false;
    const quint64 sequence = reply->property("evccStateSequence").toULongLong();
    if (reply->error() != QNetworkReply::NoError) {
        qDebug() << "ERROR with EVCC: " << reply->errorString();
        m_messageFlag |= EVCCFlag;
        m_evccStateAge.invalidate();
        emit evLimitChanged();
    } else {
        const QByteArray body = reply->readAll();
        const QJsonDocument doc = QJsonDocument::fromJson(body);
        if (!doc.isObject() || !doc.object().value("loadpoints").isArray()) {
            m_messageFlag |= EVCCFlag;
            m_evccStateAge.invalidate();
            emit evLimitChanged();
        } else {
            m_JSONevccData = QString::fromUtf8(body);
            m_messageFlag &= ~EVCCFlag;
            m_evccStateAge.start();
            updateEVLimitState(doc.object(), sequence);
        }
    }
    reply->deleteLater();
}
// V2.16: SoC-Limit ausschliesslich aus dem aktuell verbundenen Capri.
void Downloader::updateEVLimitState(const QJsonObject &state, quint64 sequence)
{
    const QJsonArray loadpoints = state.value("loadpoints").toArray();
    const QJsonObject lp = loadpoints.isEmpty() ? QJsonObject() : loadpoints.at(0).toObject();
    const QJsonObject capri = state.value("vehicles").toObject().value("db:40").toObject();
    const QJsonValue limit = lp.value("effectiveLimitSoc");
    const int next = limit.toInt(-1);
    const bool capriConnected = lp.value("connected").toBool()
            && lp.value("vehicleName").toString() == QStringLiteral("db:40")
            && !capri.isEmpty()
            && !capri.value("features").toArray().contains(QJsonValue(QStringLiteral("Offline")));
    m_evLimitSoc = capriConnected && next >= 1 && next <= 100 ? next : -1;
    if (m_evLimitRequested >= 0 && m_evLimitConfirmAfter != 0
            && sequence >= m_evLimitConfirmAfter) {
        if (!capriConnected) {
            finishEVLimit(QStringLiteral("Capri nicht verbunden"));
            return;
        }
        if (m_evLimitSoc == m_evLimitRequested) {
            finishEVLimit(QString());
            return;
        }
    }
    emit evLimitChanged();
}

bool Downloader::evLimitAllowed() const
{
    return m_evLimitSoc >= 1 && m_evLimitSoc <= 100
            && m_evccStateAge.isValid() && m_evccStateAge.elapsed() < 6000
            && !(m_messageFlag & EVCCFlag) && m_evLimitRequested < 0;
}

void Downloader::finishEVLimit(const QString &error)
{
    m_evLimitRequested = -1;
    m_evLimitConfirmAfter = 0;
    m_evLimitError = error;
    emit evLimitChanged();
}

void Downloader::doSetEVLimitSoc(int soc)
{
    if (!evLimitAllowed() || soc < 5 || soc > 100 || soc % 5 != 0
            || soc == m_evLimitSoc) return;
    m_evLimitRequested = soc;
    m_evLimitConfirmAfter = 0;
    m_evLimitError.clear();
    const quint64 generation = ++m_evLimitGeneration;
    emit evLimitChanged();
    const QUrl url("http://" + m_EvccIP + ":" + m_EvccPort
                   + "/api/loadpoints/1/limitsoc/" + QString::number(soc));
    QNetworkReply *reply = jsonEVCCManager->post(QNetworkRequest(url), QByteArray());
    QTimer::singleShot(8000, reply, [reply]() {
        if (reply->isRunning()) reply->abort();
    });
    connect(reply, &QNetworkReply::finished, this, [this, reply, generation]() {
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (generation == m_evLimitGeneration && m_evLimitRequested >= 0) {
            if (reply->error() != QNetworkReply::NoError || status < 200 || status >= 300) {
                qWarning() << "EVCC Ladelimit POST:" << status << reply->errorString();
                finishEVLimit(QStringLiteral("Ladelimit: POST fehlgeschlagen"));
            } else {
                // Der naechste regulaere GET, der NACH dem POST gestartet wird,
                // muss das angeforderte Limit bestaetigen. Keine Extra-Abfrage.
                m_evLimitConfirmAfter = m_evccGetSequence + 1;
                QTimer::singleShot(15000, this, [this, generation]() {
                    if (generation == m_evLimitGeneration && m_evLimitRequested >= 0)
                        finishEVLimit(QStringLiteral("Ladelimit nicht bestaetigt"));
                });
            }
        }
        reply->deleteLater();
    });
}
// \download JSON data from EVCC ----------------------------------

// Nur HA-Zustaende lesen; kein Ford-Polling durch diese Abfrage.
void Downloader::doDownloadHAData()
{
#ifdef Q_OS_WASM
    // Kein HA-Token in ein Browser-/WASM-Paket einbetten.
    return;
#else
    if (m_haPending || m_haUrl.isEmpty() || m_haToken.isEmpty()) return;
    QUrl url(m_haUrl);
    if (!url.isValid() || url.host().isEmpty() || !url.userInfo().isEmpty()
            || (url.scheme() != "http" && url.scheme() != "https")) return;
    url.setPath(QStringLiteral("/api/template"));
    url.setQuery(QString());
    url.setFragment(QString());
    if (!m_haManager) m_haManager = new QNetworkAccessManager(this);
    QNetworkRequest request(url);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::ManualRedirectPolicy);
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    request.setRawHeader("Authorization", QByteArray("Bearer ") + m_haToken.toUtf8());
    static const QString tpl = QString::fromUtf8(R"HATPL(
{% set ns = namespace(prefixes=[]) %}
{% for e in integration_entities('fordconnect_query') %}
  {% if e.startswith('sensor.fcq_') and e.endswith('_soc') %}
    {% set ns.prefixes = ns.prefixes + [e[:-4]] %}
  {% endif %}
{% endfor %}
{% set p = ns.prefixes[0] if ns.prefixes | length == 1 else 'sensor.fcq_unconfigured' %}
{% set d = p ~ '_doorstatus' %}
{% set l = p ~ '_doorlock' %}
{% set w = p ~ '_windowposition' %}
{% set t = p ~ '_tirepressure' %}
{% set keys = ['frontLeft','frontRight','rearLeft','rearRight'] %}
{% set n = namespace(doors=[],locks=[],windows=[],tires=[]) %}
{% for k in keys %}
  {% set n.doors = n.doors + [state_attr(d,k) if has_value(d) else none] %}
  {% set n.locks = n.locks + [state_attr(l,k) if has_value(l) else none] %}
  {% set r = state_attr(w,k) if has_value(w) else none %}
  {% set bounds = r.get('doubleRange',{}) if r is mapping else {} %}
  {% set lo = bounds.get('lowerBound') | float(none) %}
  {% set hi = bounds.get('upperBound') | float(none) %}
  {% set n.windows = n.windows + [none if lo is none or hi is none else (0 if lo == 0 and hi == 0 else 1 if 0 <= lo <= hi <= 100 else none)] %}
  {% set n.tires = n.tires + [state_attr(t,k) if has_value(t) else none] %}
{% endfor %}
{{ {'matched': ns.prefixes | length == 1,
    'soc': states(p ~ '_soc') | float(none),
    'range': states(p ~ '_elveh') | float(none),
    'odometer': states(p ~ '_odometer') | float(none),
    'lock': states(l), 'doors': n.doors, 'locks': n.locks, 'windows': n.windows,
    'tailgateLock': state_attr(l,'innerTailgate') if has_value(l) else none,
    'hood': state_attr(d,'hood') if has_value(d) else none,
    'tailgate': state_attr(d,'innerTailgate') if has_value(d) else none,
    'ignition': states(p ~ '_ignitionstatus'),
    'warnings': states(p ~ '_indicators') | int(none),
    'tires': n.tires,
    'lastUpdate': states(p ~ '_lastrefresh')} | to_json }}
)HATPL");
    const QJsonObject payload{{QStringLiteral("template"), tpl}};
    m_haPending = true;
    QNetworkReply *reply = m_haManager->post(request, QJsonDocument(payload).toJson(QJsonDocument::Compact));
    QTimer::singleShot(10000, reply, [reply]() { if (!reply->isFinished()) reply->abort(); });
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        m_haPending = false;
        const int status = reply->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        const QJsonDocument doc = QJsonDocument::fromJson(reply->readAll());
        m_haOnline = reply->error() == QNetworkReply::NoError && status == 200
                && doc.isObject() && doc.object().value("matched").toBool();
        if (m_haOnline) m_haData = doc.object();
        else qWarning() << "HA Capri: Datenabruf fehlgeschlagen (HTTP" << status << ")";
        reply->deleteLater();
    });
#endif
}

// get access parameter to reach the Raspberry Pi
void Downloader::getRPiParameter()
{

QFile file;

#ifdef Q_OS_WASM                                // wird für WebAssembly (WASM) übersetzt oder für Windows?
    // Prüfen, ob die Datei im virtuellen Filesystem existiert
    if (QFile::exists("/config.ini")) {
        QSettings settings("/config.ini", QSettings::IniFormat);
        QString ip = settings.value("InverterIP", "127.0.0.1").toString();
        qDebug() << "Konfiguration geladen. IP:" << ip;
    } else {
        qWarning() << "KRITISCH: /config.ini wurde im WASM-Paket nicht gefunden!";
    }

    // Im Browser liegt die Datei im virtuellen Root,
    // weil wir sie oben als @/config.ini eingebettet haben
    file.setFileName("/config.ini");
#else
    // open PVconfig.ini
    QDir dir("./");
    // to use/start from the current directory, we have to apply "./" as absoluteFilePath...
    QString filepath = dir.absoluteFilePath("./");              // path of PV-Anzeige.exe _at runtime_ (_not_ in Qt Creator!!)

    // ... but to remove the dot in the middle of the resulting path, this "./" has to be removed again, before adding "debug/release" below
    // this is not absolutely neccessary but it's cleaner ;)
    filepath.chop(2);                                           // get rid of "./" in the middle of the path

    // catch running in QT Creator
    if (filepath.contains("-Debug"))
        file.setFileName(filepath + "PVconfig.ini");            // add filename to path
    else if (filepath.contains("-Release"))
        file.setFileName(filepath + "PVconfig.ini");            // add filename to path
    else
        // Unter Windows liegt sie einfach im gleichen Ordner wie die .exe
        file.setFileName(filepath + "PVconfig.ini");            // add filename to path
#endif

    if(file.exists())                                           // check file access
    {
        if (!file.open(QIODevice::ReadOnly))
        {
            // Error while loading file
            std::cerr << "Error while loading PVconfig.ini" << std::endl;
        }
        else
        {
            while (!file.atEnd()) {
                QString line = file.readLine();
                if (line.contains("[INIVERSION]"))
                {
                    QString iniVersion = (QString(file.readLine()).remove(QChar('\r'))).remove(QChar('\n'));     // Ini-Version 1.xx

                    if((iniVersion.left(1) >= VERSIONMAJOR) /*&& (iniVersion.right(2) >= VERSIONMINOR)*/)
                    {
                        QString line = file.readLine();
                        if (line.contains("[REALPICS]"))
                        {
                            m_iniVersion = iniVersion;
                        }
                    }
                    else
                    {
                        // Error wrong INI-File version
                        std::cerr << "Error wrong INI-File version" << std::endl;
                    }
                }
                if (line.contains("[EVCCIP]"))
                    m_EvccIP = QString(QString(file.readLine()).remove(QChar('\r'))).remove(QChar('\n'));
                if (line.contains("[EVCCPORT]"))
                    m_EvccPort = QString(QString(file.readLine()).remove(QChar('\r'))).remove(QChar('\n'));
                if (line.contains("[DATAPROVIDER]"))
                    m_DataProvider = QString(QString(file.readLine()).remove(QChar('\r'))).remove(QChar('\n'));
            }
        }
        file.close();
    }
    else
    {
        // Error while loading file
        std::cerr << "Error: PVconfig.ini doesn't exist (at the given path)" << std::endl;
    }
#ifndef Q_OS_WASM
    // Separater lokaler Token, nicht in der verteilten PVconfig.ini / WASM.
    const QString haFile = QFileInfo(file.fileName()).dir().filePath("PVHA.ini");
    if (QFile::exists(haFile)) {
        QSettings haSettings(haFile, QSettings::IniFormat);
        m_haUrl = haSettings.value("HomeAssistant/url").toString().trimmed();
        m_haToken = haSettings.value("HomeAssistant/token").toString().trimmed();
        if (m_haUrl.isEmpty() || m_haToken.isEmpty()) qWarning() << "HA: PVHA.ini unvollstaendig";
    } else qWarning() << "HA: PVHA.ini fehlt; HA-Bedienung gesperrt";
#endif
}
// \get access parameter to reach the Raspberry Pi

