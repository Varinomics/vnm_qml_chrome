#include "vnm_frame_shell_item.h"

#include <QGuiApplication>
#include <QQuickWindow>

#ifdef Q_OS_WIN
#include <qt_windows.h>
#endif

namespace vnm_qml_chrome {

QSize native_client_size(QWindow* window)
{
#ifdef Q_OS_WIN
    if (window && window->handle() && QGuiApplication::platformName() == QStringLiteral("windows")) {
        RECT client{};
        if (GetClientRect(reinterpret_cast<HWND>(window->winId()), &client)) {
            return QSize(client.right - client.left, client.bottom - client.top);
        }
    }
#else
    Q_UNUSED(window);
#endif
    return {};
}

Frame_shell_item::Frame_shell_item(QQuickItem* parent)
:
    QQuickItem(parent)
{
#ifdef Q_OS_WIN
    if (QGuiApplication::platformName() == QStringLiteral("windows")) {
        qApp->installNativeEventFilter(this);
        connect(this, &QQuickItem::windowChanged, this, &QQuickItem::polish);
        polish();
    }
#endif
}

bool Frame_shell_item::nativeEventFilter(const QByteArray&, void* message, qintptr*)
{
#ifdef Q_OS_WIN
    // Two client sizes can round to the same QWindow size. WM_SIZE still
    // arrives in that case. Sample at polish, after Qt has handled the resize.
    const auto* msg = static_cast<const MSG*>(message);
    if (msg->message == WM_SIZE && window() && window()->handle()
        && msg->hwnd == reinterpret_cast<HWND>(window()->winId()))
    {
        polish();
    }
#else
    Q_UNUSED(message);
#endif
    return false;
}

void Frame_shell_item::updatePolish()
{
    const QSize size = native_client_size(window());
    if (m_window_client_size != size) {
        m_window_client_size = size;
        emit window_client_size_changed();
    }
}

} // namespace vnm_qml_chrome
