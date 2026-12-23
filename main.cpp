#include "oobebackend.h"

#include <QCommandLineOption>
#include <QCommandLineParser>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QTimer>

int main(int argc, char *argv[])
{
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("Nura"));
    app.setApplicationName(QStringLiteral("nura-oobe"));
    app.setApplicationDisplayName(QStringLiteral("Nura Setup"));

    // Prefer Noto Sans CJK SC so Chinese/English typography renders crisply on eglfs/linuxfb.
    QFont defaultFont = app.font();
    const QStringList preferredFamilies = {
        QStringLiteral("Noto Sans CJK SC"),
        QStringLiteral("Noto Sans"),
        QStringLiteral("DejaVu Sans"),
    };
    const QStringList availableFamilies = QFontDatabase::families();
    for (const QString &fam : preferredFamilies) {
        if (availableFamilies.contains(fam)) {
            defaultFont.setFamily(fam);
            break;
        }
    }
    defaultFont.setPointSize(11);
    app.setFont(defaultFont);

    QCommandLineParser parser;
    parser.addHelpOption();
    QCommandLineOption previewOpt(QStringLiteral("preview"), QStringLiteral("Run in non-destructive preview mode"));
    QCommandLineOption stepOpt(QStringLiteral("step"), QStringLiteral("Initial step index (0..4)"), QStringLiteral("index"), QStringLiteral("0"));
    QCommandLineOption screenshotOpt(QStringLiteral("screenshot"), QStringLiteral("Grab window screenshot and exit"), QStringLiteral("path"));
    parser.addOption(previewOpt);
    parser.addOption(stepOpt);
    parser.addOption(screenshotOpt);
    parser.process(app);

    const bool preview = parser.isSet(previewOpt) || qEnvironmentVariableIntValue("NURA_OOBE_PREVIEW") == 1;
    const int initialStep = parser.value(stepOpt).toInt();
    const QString screenshotPath = parser.value(screenshotOpt);

    OobeBackend backend(preview);

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("oobe"), &backend);
    engine.rootContext()->setContextProperty(QStringLiteral("initialStep"), initialStep);

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(1); },
        Qt::QueuedConnection
    );

    engine.loadFromModule(QStringLiteral("NuraOobe"), QStringLiteral("Main"));

    if (!screenshotPath.isEmpty() && !engine.rootObjects().isEmpty()) {
        if (auto *win = qobject_cast<QQuickWindow *>(engine.rootObjects().first())) {
            QTimer::singleShot(350, win, [win, screenshotPath]() {
                const QImage img = win->grabWindow();
                img.save(screenshotPath);
                QCoreApplication::exit(img.isNull() ? 2 : 0);
            });
        }
    }

    return app.exec();
}
