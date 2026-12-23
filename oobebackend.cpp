#include "oobebackend.h"

#include <QCoreApplication>
#include <QFile>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSet>
#include <QTimer>

namespace {
const QSet<QString> &reservedUsernames()
{
    static const QSet<QString> kReserved = {
        QStringLiteral("root"),
        QStringLiteral("daemon"),
        QStringLiteral("bin"),
        QStringLiteral("sys"),
        QStringLiteral("sync"),
        QStringLiteral("adm"),
        QStringLiteral("lp"),
        QStringLiteral("mail"),
        QStringLiteral("news"),
        QStringLiteral("uucp"),
        QStringLiteral("operator"),
        QStringLiteral("man"),
        QStringLiteral("nobody"),
        QStringLiteral("nogroup"),
        QStringLiteral("sshd"),
        QStringLiteral("polkitd"),
        QStringLiteral("messagebus"),
        QStringLiteral("dbus"),
        QStringLiteral("avahi"),
        QStringLiteral("systemd-network"),
        QStringLiteral("systemd-resolve"),
        QStringLiteral("systemd-timesync"),
        QStringLiteral("systemd-coredump"),
        QStringLiteral("systemd-oom"),
    };
    return kReserved;
}
} // namespace

OobeBackend::OobeBackend(bool previewMode, QObject *parent)
    : QObject(parent)
    , m_previewMode(previewMode)
{
}

OobeBackend::~OobeBackend()
{
    if (m_process && m_process->state() != QProcess::NotRunning) {
        m_process->kill();
        m_process->waitForFinished(1000);
    }
}

QString OobeBackend::trText(const QString &zhCn, const QString &zhTw, const QString &en) const
{
    if (m_language == QStringLiteral("zh_CN")) {
        return zhCn;
    }
    if (m_language == QStringLiteral("zh_TW")) {
        return zhTw;
    }
    return en;
}

void OobeBackend::setLanguage(const QString &lang)
{
    if (lang != QStringLiteral("zh_CN") && lang != QStringLiteral("zh_TW") && lang != QStringLiteral("en_US")) {
        return;
    }
    if (m_language == lang) {
        return;
    }
    m_language = lang;
    if (lang == QStringLiteral("zh_CN")) {
        m_timezone = QStringLiteral("Asia/Shanghai");
        m_containerChinaMirror = true;
    } else if (lang == QStringLiteral("zh_TW")) {
        m_timezone = QStringLiteral("Asia/Taipei");
    } else {
        m_timezone = QStringLiteral("UTC");
    }
    emit configChanged();
}

void OobeBackend::setTimezone(const QString &tz)
{
    if (m_timezone == tz || tz.isEmpty()) {
        return;
    }
    m_timezone = tz;
    emit configChanged();
}

void OobeBackend::setUsername(const QString &u)
{
    if (m_username == u) {
        return;
    }
    m_username = u;
    emit configChanged();
}

void OobeBackend::setPassword(const QString &p)
{
    if (m_password == p) {
        return;
    }
    m_password = p;
    emit configChanged();
}

void OobeBackend::setConfirmPassword(const QString &p)
{
    if (m_confirmPassword == p) {
        return;
    }
    m_confirmPassword = p;
    emit configChanged();
}

void OobeBackend::setEnableFde(bool en)
{
    if (m_enableFde == en) {
        return;
    }
    m_enableFde = en;
    if (!en) {
        m_fdePassphrase.clear();
        m_fdeConfirm.clear();
    }
    emit configChanged();
}

void OobeBackend::setFdePassphrase(const QString &p)
{
    if (m_fdePassphrase == p) {
        return;
    }
    m_fdePassphrase = p;
    emit configChanged();
}

void OobeBackend::setFdeConfirm(const QString &p)
{
    if (m_fdeConfirm == p) {
        return;
    }
    m_fdeConfirm = p;
    emit configChanged();
}

void OobeBackend::setContainerChinaMirror(bool en)
{
    if (m_containerChinaMirror == en) {
        return;
    }
    m_containerChinaMirror = en;
    emit configChanged();
}

bool OobeBackend::userExistsInEtcPasswd(const QString &name) const
{
    if (m_previewMode) {
        return false;
    }
    QFile f(QStringLiteral("/etc/passwd"));
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return false;
    }
    const QByteArray prefix = name.toUtf8() + ':';
    while (!f.atEnd()) {
        if (f.readLine().startsWith(prefix)) {
            return true;
        }
    }
    return false;
}

QString OobeBackend::usernameError() const
{
    if (m_username.isEmpty()) {
        return QString();
    }
    static const QRegularExpression kUserRe(QStringLiteral("^[a-z_][a-z0-9_-]{0,31}$"));
    if (!kUserRe.match(m_username).hasMatch()) {
        return trText(
            QStringLiteral("仅支持小写字母、数字、下划线和短横线，且需以小写字母或下划线开头"),
            QStringLiteral("僅支援小寫字母、數字、底線與連字號，且須以小寫字母或底線開頭"),
            QStringLiteral("Use lowercase letters, digits, _ or -, starting with a lowercase letter"));
    }
    if (reservedUsernames().contains(m_username) || userExistsInEtcPasswd(m_username)) {
        return trText(
            QStringLiteral("该用户名已被系统保留，请更换其他名称"),
            QStringLiteral("該使用者名稱已被系統保留，請更換其他名稱"),
            QStringLiteral("This username is reserved by the system"));
    }
    return QString();
}

bool OobeBackend::usernameValid() const
{
    return !m_username.isEmpty() && usernameError().isEmpty();
}

QString OobeBackend::passwordError() const
{
    if (m_password.isEmpty() && m_confirmPassword.isEmpty()) {
        return QString();
    }
    if (m_password.length() < 4) {
        return trText(
            QStringLiteral("密码至少需要 4 位字符"),
            QStringLiteral("密碼至少需要 4 個字元"),
            QStringLiteral("Password must be at least 4 characters"));
    }
    if (!m_confirmPassword.isEmpty() && m_password != m_confirmPassword) {
        return trText(
            QStringLiteral("两次输入的密码不一致"),
            QStringLiteral("兩次輸入的密碼不一致"),
            QStringLiteral("Passwords do not match"));
    }
    return QString();
}

bool OobeBackend::passwordValid() const
{
    return m_password.length() >= 4 && m_password == m_confirmPassword;
}

QString OobeBackend::fdeError() const
{
    if (!m_enableFde) {
        return QString();
    }
    if (m_fdePassphrase.isEmpty() && m_fdeConfirm.isEmpty()) {
        return QString();
    }
    if (m_fdePassphrase.length() < 4) {
        return trText(
            QStringLiteral("磁盘解锁密码至少需要 4 位字符"),
            QStringLiteral("磁碟解鎖密碼至少需要 4 個字元"),
            QStringLiteral("Encryption passphrase must be at least 4 characters"));
    }
    if (!m_fdeConfirm.isEmpty() && m_fdePassphrase != m_fdeConfirm) {
        return trText(
            QStringLiteral("两次输入的磁盘解锁密码不一致"),
            QStringLiteral("兩次輸入的磁碟解鎖密碼不一致"),
            QStringLiteral("Encryption passphrases do not match"));
    }
    return QString();
}

bool OobeBackend::fdeValid() const
{
    if (!m_enableFde) {
        return true;
    }
    return m_fdePassphrase.length() >= 4 && m_fdePassphrase == m_fdeConfirm;
}

QString OobeBackend::applyHelperPath() const
{
    const QString envPath = qEnvironmentVariable("NURA_OOBE_APPLY");
    if (!envPath.isEmpty() && QFile::exists(envPath)) {
        return envPath;
    }
    return QStringLiteral("/usr/libexec/nura-oobe/nura-oobe-apply");
}

void OobeBackend::applyConfiguration()
{
    if (m_applying || m_applyDone) {
        return;
    }
    if (!usernameValid() || !passwordValid() || !fdeValid()) {
        m_applyError = trText(
            QStringLiteral("请先完整填写有效的账户信息。"),
            QStringLiteral("請先完整填寫有效的帳戶資訊。"),
            QStringLiteral("Please fill in valid account settings first."));
        emit applyStateChanged();
        return;
    }

    m_applying = true;
    m_applyDone = false;
    m_applyProgress = 0.08;
    m_applyError.clear();
    m_outputRemainder.clear();
    m_applyStep = trText(
        QStringLiteral("正在初始化系统配置…"),
        QStringLiteral("正在初始化系統設定…"),
        QStringLiteral("Initializing system configuration..."));
    emit applyStateChanged();

    if (m_previewMode) {
        QTimer::singleShot(500, this, [this]() {
            m_applyProgress = 0.55;
            m_applyStep = trText(
                QStringLiteral("预览模式：正在模拟创建账户与中文环境…"),
                QStringLiteral("預覽模式：正在模擬建立帳戶與中文環境…"),
                QStringLiteral("Preview mode: simulating account and locale setup..."));
            emit applyStateChanged();
        });
        QTimer::singleShot(1100, this, [this]() {
            m_applying = false;
            m_applyDone = true;
            m_applyProgress = 1.0;
            m_applyStep = trText(
                QStringLiteral("配置已完成！"),
                QStringLiteral("設定已完成！"),
                QStringLiteral("Setup complete!"));
            emit applyStateChanged();
        });
        return;
    }

    if (m_process) {
        m_process->deleteLater();
        m_process = nullptr;
    }

    m_process = new QProcess(this);
    m_process->setProcessChannelMode(QProcess::MergedChannels);

    connect(m_process, &QProcess::readyReadStandardOutput, this, [this]() {
        if (m_process) {
            handleHelperOutput(m_process->readAllStandardOutput());
        }
    });

    connect(m_process, &QProcess::errorOccurred, this, [this](QProcess::ProcessError err) {
        if (err == QProcess::FailedToStart) {
            m_applying = false;
            m_applyError = trText(
                QStringLiteral("无法启动系统配置组件。"),
                QStringLiteral("無法啟動系統設定元件。"),
                QStringLiteral("Failed to launch provisioning helper."));
            emit applyStateChanged();
        }
    });

    connect(m_process,
            qOverload<int, QProcess::ExitStatus>(&QProcess::finished),
            this,
            [this](int exitCode, QProcess::ExitStatus exitStatus) {
                if (m_process) {
                    const QByteArray rem = m_process->readAllStandardOutput();
                    if (!rem.isEmpty()) {
                        handleHelperOutput(rem);
                    }
                    m_process->deleteLater();
                    m_process = nullptr;
                }
                m_applying = false;
                if (exitStatus == QProcess::NormalExit && exitCode == 0) {
                    m_applyDone = true;
                    m_applyProgress = 1.0;
                    m_applyStep = trText(
                        QStringLiteral("一切准备就绪，即将进入 Nura 桌面…"),
                        QStringLiteral("一切準備就緒，即將進入 Nura 桌面…"),
                        QStringLiteral("All set! Launching Nura desktop..."));
                    emit applyStateChanged();
                    QTimer::singleShot(900, this, &OobeBackend::finishAndExit);
                } else {
                    if (m_applyError.isEmpty()) {
                        m_applyError = trText(
                            QStringLiteral("系统配置失败（错误码 %1），请返回检查输入并重试。").arg(exitCode),
                            QStringLiteral("系統設定失敗（錯誤碼 %1），請返回檢查輸入並重試。").arg(exitCode),
                            QStringLiteral("Provisioning failed (exit %1). Please review and retry.").arg(exitCode));
                    }
                    emit applyStateChanged();
                }
            });

    QJsonObject payload;
    payload.insert(QStringLiteral("language"), m_language);
    payload.insert(QStringLiteral("timezone"), m_timezone);
    payload.insert(QStringLiteral("username"), m_username);
    payload.insert(QStringLiteral("password"), m_password);
    payload.insert(QStringLiteral("fde_passphrase"), m_enableFde ? m_fdePassphrase : QString());
    payload.insert(QStringLiteral("container_china_mirror"), m_containerChinaMirror);

    m_process->start(QStringLiteral("python3"), QStringList{applyHelperPath()});
    if (m_process->waitForStarted(5000)) {
        m_process->write(QJsonDocument(payload).toJson(QJsonDocument::Compact));
        m_process->write("\n");
        m_process->closeWriteChannel();
    }
}

void OobeBackend::handleHelperOutput(const QByteArray &data)
{
    QString text = m_outputRemainder + QString::fromUtf8(data);
    text.replace(QLatin1Char('\r'), QLatin1Char('\n'));
    const QStringList lines = text.split(QLatin1Char('\n'));
    if (!text.endsWith(QLatin1Char('\n'))) {
        m_outputRemainder = lines.last();
    } else {
        m_outputRemainder.clear();
    }
    const int count = text.endsWith(QLatin1Char('\n')) ? lines.size() : (lines.size() - 1);
    for (int i = 0; i < count; ++i) {
        const QString line = lines.at(i).trimmed();
        if (line.startsWith(QStringLiteral("@@PROGRESS:"))) {
            const QString rest = line.mid(11);
            const int sep = rest.indexOf(QLatin1Char(':'));
            if (sep > 0) {
                bool ok = false;
                const int pct = rest.left(sep).toInt(&ok);
                const QString msg = rest.mid(sep + 1).trimmed();
                if (ok) {
                    m_applyProgress = qBound(0.0, pct / 100.0, 1.0);
                }
                if (!msg.isEmpty()) {
                    m_applyStep = msg;
                }
                emit applyStateChanged();
            }
        } else if (line.startsWith(QStringLiteral("@@ERROR:"))) {
            m_applyError = line.mid(8).trimmed();
            emit applyStateChanged();
        }
    }
}

void OobeBackend::finishAndExit()
{
    QCoreApplication::exit(0);
}
