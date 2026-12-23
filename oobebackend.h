#pragma once

#include <QObject>
#include <QProcess>
#include <QString>

class OobeBackend : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QString language READ language WRITE setLanguage NOTIFY configChanged)
    Q_PROPERTY(QString timezone READ timezone WRITE setTimezone NOTIFY configChanged)
    Q_PROPERTY(QString username READ username WRITE setUsername NOTIFY configChanged)
    Q_PROPERTY(QString password READ password WRITE setPassword NOTIFY configChanged)
    Q_PROPERTY(QString confirmPassword READ confirmPassword WRITE setConfirmPassword NOTIFY configChanged)
    Q_PROPERTY(bool enableFde READ enableFde WRITE setEnableFde NOTIFY configChanged)
    Q_PROPERTY(QString fdePassphrase READ fdePassphrase WRITE setFdePassphrase NOTIFY configChanged)
    Q_PROPERTY(QString fdeConfirm READ fdeConfirm WRITE setFdeConfirm NOTIFY configChanged)
    Q_PROPERTY(bool containerChinaMirror READ containerChinaMirror WRITE setContainerChinaMirror NOTIFY configChanged)

    Q_PROPERTY(bool usernameValid READ usernameValid NOTIFY configChanged)
    Q_PROPERTY(QString usernameError READ usernameError NOTIFY configChanged)
    Q_PROPERTY(bool passwordValid READ passwordValid NOTIFY configChanged)
    Q_PROPERTY(QString passwordError READ passwordError NOTIFY configChanged)
    Q_PROPERTY(bool fdeValid READ fdeValid NOTIFY configChanged)
    Q_PROPERTY(QString fdeError READ fdeError NOTIFY configChanged)

    Q_PROPERTY(bool applying READ applying NOTIFY applyStateChanged)
    Q_PROPERTY(bool applyDone READ applyDone NOTIFY applyStateChanged)
    Q_PROPERTY(double applyProgress READ applyProgress NOTIFY applyStateChanged)
    Q_PROPERTY(QString applyStep READ applyStep NOTIFY applyStateChanged)
    Q_PROPERTY(QString applyError READ applyError NOTIFY applyStateChanged)

    Q_PROPERTY(bool previewMode READ previewMode CONSTANT)

public:
    explicit OobeBackend(bool previewMode = false, QObject *parent = nullptr);
    ~OobeBackend() override;

    QString language() const { return m_language; }
    void setLanguage(const QString &lang);

    QString timezone() const { return m_timezone; }
    void setTimezone(const QString &tz);

    QString username() const { return m_username; }
    void setUsername(const QString &u);

    QString password() const { return m_password; }
    void setPassword(const QString &p);

    QString confirmPassword() const { return m_confirmPassword; }
    void setConfirmPassword(const QString &p);

    bool enableFde() const { return m_enableFde; }
    void setEnableFde(bool en);

    QString fdePassphrase() const { return m_fdePassphrase; }
    void setFdePassphrase(const QString &p);

    QString fdeConfirm() const { return m_fdeConfirm; }
    void setFdeConfirm(const QString &p);

    bool containerChinaMirror() const { return m_containerChinaMirror; }
    void setContainerChinaMirror(bool en);

    bool usernameValid() const;
    QString usernameError() const;
    bool passwordValid() const;
    QString passwordError() const;
    bool fdeValid() const;
    QString fdeError() const;

    bool applying() const { return m_applying; }
    bool applyDone() const { return m_applyDone; }
    double applyProgress() const { return m_applyProgress; }
    QString applyStep() const { return m_applyStep; }
    QString applyError() const { return m_applyError; }

    bool previewMode() const { return m_previewMode; }

    Q_INVOKABLE void applyConfiguration();
    Q_INVOKABLE void finishAndExit();
    Q_INVOKABLE QString trText(const QString &zhCn, const QString &zhTw, const QString &en) const;

signals:
    void configChanged();
    void applyStateChanged();

private:
    QString applyHelperPath() const;
    void handleHelperOutput(const QByteArray &data);
    bool userExistsInEtcPasswd(const QString &name) const;

    bool m_previewMode = false;
    QString m_language = QStringLiteral("zh_CN");
    QString m_timezone = QStringLiteral("Asia/Shanghai");
    QString m_username;
    QString m_password;
    QString m_confirmPassword;
    bool m_enableFde = false;
    QString m_fdePassphrase;
    QString m_fdeConfirm;
    bool m_containerChinaMirror = true;

    bool m_applying = false;
    bool m_applyDone = false;
    double m_applyProgress = 0.0;
    QString m_applyStep;
    QString m_applyError;
    QString m_outputRemainder;

    QProcess *m_process = nullptr;
};
