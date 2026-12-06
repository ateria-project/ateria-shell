#include "wifioperationcontroller.h"

#include <QSignalSpy>
#include <QtTest>

class WifiOperationControllerTest : public QObject
{
    Q_OBJECT

private slots:
    void beginsAndFinishes();
    void rejectsConcurrentOperations();
    void failsAndCancels();
};

void WifiOperationControllerTest::beginsAndFinishes()
{
    WifiOperationController controller;
    QSignalSpy busySpy(&controller, &WifiOperationController::busyChanged);

    const quint64 generation = controller.generation();
    QVERIFY(controller.begin(QStringLiteral("connect"),
                             QStringLiteral("network-1"),
                             QStringLiteral("Example")));
    QCOMPARE(controller.busy(), true);
    QCOMPARE(controller.currentOperation(), QStringLiteral("connect"));
    QCOMPARE(controller.pendingNetworkId(), QStringLiteral("network-1"));
    QCOMPARE(controller.pendingSsid(), QStringLiteral("Example"));
    QVERIFY(controller.generation() > generation);
    QVERIFY(controller.isCurrent(controller.generation()));
    QVERIFY(!controller.isCurrent(generation));
    QCOMPARE(busySpy.count(), 1);

    controller.markActivationAccepted();
    QCOMPARE(controller.activationAccepted(), true);

    controller.finish();
    QCOMPARE(controller.busy(), false);
    QCOMPARE(controller.currentOperation(), QString());
    QCOMPARE(controller.pendingNetworkId(), QString());
    QCOMPARE(busySpy.count(), 2);
}

void WifiOperationControllerTest::rejectsConcurrentOperations()
{
    WifiOperationController controller;
    QVERIFY(controller.begin(QStringLiteral("connect"), QStringLiteral("a"), QStringLiteral("A")));
    QVERIFY(!controller.begin(QStringLiteral("disconnect"), QStringLiteral("b"), QStringLiteral("B")));
    QCOMPARE(controller.currentOperation(), QStringLiteral("connect"));
}

void WifiOperationControllerTest::failsAndCancels()
{
    WifiOperationController controller;
    QSignalSpy failedSpy(&controller, &WifiOperationController::failed);

    controller.begin(QStringLiteral("connect"), QStringLiteral("a"), QStringLiteral("A"));
    controller.fail(QStringLiteral("boom"));
    QCOMPARE(controller.busy(), false);
    QCOMPARE(failedSpy.count(), 1);
    QCOMPARE(failedSpy.at(0).at(0).toString(), QStringLiteral("connect"));
    QCOMPARE(failedSpy.at(0).at(1).toString(), QStringLiteral("boom"));

    controller.begin(QStringLiteral("forget"), QStringLiteral("b"), QStringLiteral("B"));
    controller.cancel();
    QCOMPARE(controller.busy(), false);
    QCOMPARE(failedSpy.count(), 2);
    QCOMPARE(failedSpy.at(1).at(0).toString(), QStringLiteral("forget"));
}

QTEST_GUILESS_MAIN(WifiOperationControllerTest)

#include "tst_wifioperationcontroller.moc"
