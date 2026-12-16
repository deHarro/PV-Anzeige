#pragma once

#include <QObject>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QJsonDocument>
#include <QJsonObject>
#include <QElapsedTimer>

extern quint8 m_messageFlag;

// Flag: Bit 0 = 1 -> EDLD antwortet nicht korrekt
// Flag: Bit 1 = 1 -> MBMD antwortet nicht korrekt
// Flag: Bit 2 = 1 -> Version der EDLD XML Daten stimmt nicht -> muss geprüft werden!
// Flag: Bit 3 = 1 -> Einer der WR liefert keine Daten -> muss rückgesetzt werden!
// Flag: Bit 4 = 1 -> Fehler bei der Verarbeitung des SetMode Befehls im EDLD
// Flag: Bit 5 = 1 -> Fehler bei der Verarbeitung des SetManualCurrent Befehls im EDLD
// Flag: Bit 6 = 1 -> Fehler bei der Verarbeitung des SetChargerPhases Befehls im EDLD
// Flag: Bit 7 = 1 -> EVCC antwortet nicht korrekt
#define EDLDFlag 1              // obsolet
#define MBMDFlag 2              // obsolet
#define VERSIONFlag 4           // obsolet
#define WRFlag 8                // obsolet
#define SETMODEFlag 16          // obsolet
#define SETCURRENTFlag 32       // obsolet
#define SETPHASESFlag 64        // obsolet
#define EVCCFlag 128

class Downloader : public QObject
{
    Q_OBJECT

public:
    explicit Downloader(QObject *parent = nullptr);

    void doDownloadEVCCJSON(void);
    void doDownloadHAData();
    QJsonObject haData() const { return m_haData; }
    bool haDataOnline() const { return m_haOnline; }

    // Die Steuer-Befehle (bleiben aktiv)
    void doSetChargeMode(void);
    void doSetAlwaysCharge(QString state);

    void doSetManualCurrent(void);
    void doDownloadHAControl();
    void sendHAControl(const QString &command, const QString &value);
    bool haControlAllowed() const;
    int haPhaseSelection() const;
    bool haAutoEnabled() const;
    double haMaxCurrent() const;
    QString haControlStatus() const;
    void doSetBatDcControl(bool);
    void doSetBufferSoc(int);
    void doSetPrioritySoc(int);
    // V2.16: Nur das Sitzungslimit des verbundenen Capri steuern.
    void doSetEVLimitSoc(int soc);
    int evLimitSoc() const { return m_evLimitSoc; }
    int evLimitRequested() const { return m_evLimitRequested; }
    bool evLimitAllowed() const;
    QString evLimitError() const { return m_evLimitError; }

    QString getDataProvider(void);
    QString getiniVersion(void);

signals:
    void evLimitChanged();

private slots:
    void replyFinishedEVCCJSON(QNetworkReply *reply);

    // Diese Zeilen müssen exakt so im Header stehen:
    // void replyFinishedSetMode(QNetworkReply *reply);
    // void replyFinishedSetManualCurrent(QNetworkReply *reply);
    // void replyFinishedSetChargerPhases(QNetworkReply *reply);

    // Und falls diese auch noch fehlen:
    // void replyFinishedXML(QNetworkReply *reply);
    // void replyFinishedJSON(QNetworkReply *reply);

private:
    void getRPiParameter(void);
    void sendParamToEvcc(QString param);

    // Hier kommen die Vermissten zurück:
    QString m_DataProvider;
    QString m_iniVersion;

    QString m_lastStatus;

    bool m_evccGetPending = false;
    quint64 m_evccGetSequence = 0;
    QElapsedTimer m_evccStateAge;
    int m_evLimitSoc = -1;                 // effektives evcc-Limit, -1 unbekannt
    int m_evLimitRequested = -1;           // >= 0: POST / Ruecklesen laeuft
    quint64 m_evLimitConfirmAfter = 0;     // nur GETs nach POST bestaetigen
    quint64 m_evLimitGeneration = 0;
    QString m_evLimitError;
    void updateEVLimitState(const QJsonObject &state, quint64 sequence);
    void finishEVLimit(const QString &error);

    // Benenne den Manager wieder so, wie er gestern hieß (vermutlich jsonManager oder jsonEVCCManager)
    //QNetworkAccessManager *jsonManager; // Oder der Name, den du gestern genutzt hast
    //QNetworkAccessManager *xmlManager;  // Falls MainWindow ihn noch sucht, lass ihn als Leiche drin
    QNetworkAccessManager *jsonEVCCManager;


    // Verbindungsparameter
    QString m_EvccIP;
    QString m_EvccPort;
    QString manualCurrentTmp;

    // Separate, rein lesende HA-Verbindung (keine Ford- oder evcc-Aufrufe).
    QString m_haUrl;
    QString m_haToken;
    QNetworkAccessManager *m_haManager = nullptr;
    bool m_haPending = false;
    bool m_haOnline = false;
    QJsonObject m_haData;
    QNetworkAccessManager *m_haControlManager = nullptr;
    bool m_haControlPending = false;
    bool m_haCommandPending = false;
    bool m_haControlOnline = false;
    int m_haControlGeneration = 0;
    QElapsedTimer m_haControlAge;
    QJsonObject m_haControl;
    QString m_haCommandError;
    bool haControlFresh() const;
};
