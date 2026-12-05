#pragma once

#include <QAbstractNativeEventFilter>
#include <QQuickItem>
#include <QSize>

class QWindow;

namespace vnm_qml_chrome {

QSize native_client_size(QWindow* window);

class Frame_shell_item : public QQuickItem, private QAbstractNativeEventFilter
{
    Q_OBJECT
    Q_PROPERTY(QSize window_client_size READ window_client_size NOTIFY window_client_size_changed)

public:
    explicit Frame_shell_item(QQuickItem* parent = nullptr);

    QSize window_client_size() const { return m_window_client_size; }

Q_SIGNALS:
    void window_client_size_changed();

private:
    bool nativeEventFilter(const QByteArray& event_type, void* message, qintptr* result) override;
    void updatePolish() override;

    QSize m_window_client_size;
};

} // namespace vnm_qml_chrome
