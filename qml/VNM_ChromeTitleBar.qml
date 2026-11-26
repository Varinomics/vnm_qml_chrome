import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Templates as T
import QtQuick.Window

Rectangle {
    id: titlebar
    objectName: "titlebar"

    property VNM_ChromeTheme theme: VNM_ChromeTheme {}
    property string title: ""
    // Styling the chrome must not put markup in the window title or editor.
    property string title_rich_text: ""
    property string secondary_title: ""
    property color secondary_title_color: theme.titlebar_text
    property string title_font_family: ""
    property bool title_editing_enabled: false
    // Set by the owner while a user-edited title replaces its own. The title
    // editor then shows a badge that emits title_reset_requested().
    property bool title_reset_available: false
    property bool active: true
    property bool maximized: false
    property bool resize_enabled: true
    property real resize_target_extent: VNM_chrome_geometry.default_resize_target_extent
    property real top_frame_extent: 0
    property real left_frame_extent: 0
    property real right_frame_extent: 0
    // Visual content may align to a client surface independently of the wider
    // resize hit band. The default retains the resize-safe shared-chrome inset.
    property real content_left_inset: snapped_left_resize_near_extent
    // The window ratio is the live one: Screen.devicePixelRatio never
    // re-notifies while a window stays on one QScreen, and a Windows scale
    // change updates that screen in place. The screen ratio still serves
    // titlebars that have no window yet.
    readonly property real window_device_pixel_ratio:
        Window.window ? Window.window.devicePixelRatio : Screen.devicePixelRatio
    property real device_pixel_ratio: window_device_pixel_ratio
    property bool animated_mark_visible: true
    property bool mark_pid_reveal_enabled: true
    property bool mark_stay_on_top_enabled: true
    property string mark_shape: "square"
    readonly property bool window_stays_on_top: Window.window
        ? (Window.window.flags & Qt.WindowStaysOnTopHint) !== 0
        : false
    property string activity_marker_text: ""
    property bool window_frame_top_visible: false
    property real window_frame_width: 0
    property Component leading_action_component: null
    property Component trailing_action_component: null
    property T.Menu context_menu: null
    // Declarative custom buttons rendered as peers of the window controls
    // (to their left, in list order). Each entry is a plain object:
    //   {
    //     object_name?: string,
    //     component?: Component,  // the icon, centred in the button
    //     width?: real, tooltip?: string, hover_color?: color,
    //     action?: function,
    //   }
    // The icon component is instantiated filling the button, and paints its
    // own content; `theme.titlebar_button_icon` is the colour to match.
    property var custom_buttons: []
    property bool minimize_button_visible: true
    property bool maximize_button_visible: true
    property bool close_button_visible: true
    readonly property real top_frame: non_negative(top_frame_extent)
    readonly property real left_frame: non_negative(left_frame_extent)
    readonly property real right_frame: non_negative(right_frame_extent)
    readonly property real top_resize_inward_extent:
        VNM_chrome_geometry.resize_inward_extent(top_frame, resize_target_extent)
    readonly property real top_resize_outward_extent:
        VNM_chrome_geometry.resize_outward_extent(top_frame, resize_target_extent)
    readonly property real left_resize_inward_extent:
        VNM_chrome_geometry.resize_inward_extent(left_frame, resize_target_extent)
    readonly property real left_resize_outward_extent:
        VNM_chrome_geometry.resize_outward_extent(left_frame, resize_target_extent)
    readonly property real right_resize_inward_extent:
        VNM_chrome_geometry.resize_inward_extent(right_frame, resize_target_extent)
    readonly property real right_resize_outward_extent:
        VNM_chrome_geometry.resize_outward_extent(right_frame, resize_target_extent)
    readonly property real snapped_top_resize_near_extent:
        snapped_extent(top_frame + top_resize_inward_extent)
    readonly property real snapped_top_resize_outward_extent:
        snapped_extent(top_resize_outward_extent)
    readonly property real snapped_top_resize_hit_extent:
        snapped_top_resize_near_extent + snapped_top_resize_outward_extent
    readonly property real snapped_left_resize_near_extent:
        snapped_extent(left_frame + left_resize_inward_extent)
    readonly property real snapped_left_resize_outward_extent:
        snapped_extent(left_resize_outward_extent)
    readonly property real snapped_left_resize_hit_extent:
        snapped_left_resize_near_extent + snapped_left_resize_outward_extent
    readonly property real snapped_right_resize_near_extent:
        snapped_extent(right_frame + right_resize_inward_extent)
    readonly property real snapped_right_resize_outward_extent:
        snapped_extent(right_resize_outward_extent)
    readonly property real snapped_right_resize_hit_extent:
        snapped_right_resize_near_extent + snapped_right_resize_outward_extent
    readonly property real snapped_content_left_inset:
        snapped_extent(non_negative(content_left_inset))
    readonly property real content_border_width:
        1 / VNM_chrome_geometry.normalized_device_pixel_ratio(device_pixel_ratio)
    readonly property real window_frame_top_width:
        isFinite(window_frame_width) && window_frame_width > 0
            ? Math.min(
                VNM_chrome_geometry.snapped_logical_edge(
                    window_frame_width,
                    device_pixel_ratio),
                height)
            : 0
    readonly property int move_drag_threshold:
        Application.styleHints.startDragDistance

    signal move_requested()
    signal resize_requested(int edges)
    signal minimize_requested()
    signal maximize_toggle_requested()
    signal close_requested()
    signal title_edit_accepted(string title)
    signal title_reset_requested()
    // A double click on the mark. The chrome has no idea what a theme is; the
    // owner decides what, if anything, this means.
    signal theme_toggle_requested()

    function non_negative(value) {
        return isFinite(value) ? Math.max(0, value) : 0
    }

    function snapped_extent(value) {
        return VNM_chrome_geometry.snapped_logical_edge(value, device_pixel_ratio)
    }

    function begin_title_edit() {
        if (!title_editing_enabled) {
            return false
        }
        if (title_editor_frame.visible) {
            return true
        }

        title_editor.previous_focus_item = titlebar.Window.window
            ? titlebar.Window.window.activeFocusItem
            : null
        title_editor.text = titlebar.title
        title_editor.initial_text = title_editor.text
        title_editor_frame.visible = true
        title_editor.forceActiveFocus()
        title_editor.selectAll()
        return true
    }

    function maybe_begin_title_edit(mouse) {
        if (mouse.button !== Qt.LeftButton ||
            !(mouse.modifiers & Qt.AltModifier) ||
            !begin_title_edit()) {
            return false
        }

        mouse.accepted = true
        return true
    }

    function accept_title_edit(restore_previous_focus = true) {
        if (!title_editor_frame.visible || title_editor.finishing_edit) {
            return
        }

        const accepted_title = title_editor.text
        // The owner's live title can change while this edit is open.
        const title_changed = accepted_title !== title_editor.initial_text
        finish_title_edit(restore_previous_focus)
        if (title_changed) {
            titlebar.title_edit_accepted(accepted_title)
        }
    }

    function cancel_title_edit() {
        finish_title_edit(true)
    }

    function request_title_reset() {
        finish_title_edit(true)
        titlebar.title_reset_requested()
    }

    function finish_title_edit(restore_previous_focus) {
        if (!title_editor_frame.visible || title_editor.finishing_edit) {
            return
        }

        title_editor.finishing_edit = true
        const previous_focus_item = title_editor.previous_focus_item
        title_editor_frame.visible = false
        title_editor.previous_focus_item = null
        title_editor.finishing_edit = false
        if (restore_previous_focus && previous_focus_item) {
            previous_focus_item.forceActiveFocus()
        }
    }

    function maybe_start_system_move(move_area, mouse) {
        if (title_editor_frame.visible ||
            move_area.system_move_started ||
            !(mouse.buttons & Qt.LeftButton)) {
            return
        }

        const delta_x = mouse.x - move_area.system_move_press_x
        const delta_y = mouse.y - move_area.system_move_press_y
        if (delta_x * delta_x + delta_y * delta_y
                < move_drag_threshold * move_drag_threshold) {
            return
        }

        move_area.system_move_started = true
        titlebar.move_requested()
        mouse.accepted = true
    }

    readonly property font local_ui_font: ApplicationWindow.window
        ? ApplicationWindow.window.font : VNM_system_window.application_font
    implicitHeight: Math.ceil(Math.max(32,
        title_label.implicitHeight + 12,
        activity_marker_label.implicitHeight + 12,
        title_editor_frame.implicitHeight + 8,
        animated_mark.implicitHeight + 12))
    height: implicitHeight
    color: theme.titlebar
    z: 40

    onTitle_editing_enabledChanged: {
        if (!title_editing_enabled) {
            cancel_title_edit()
        }
    }

    QtObject {
        id: title_font_factory

        function requested_font(family) {
            let requested_font = VNM_system_window.chrome_font(titlebar.local_ui_font)
            if (family.length > 0) {
                requested_font.family = family
            }
            return requested_font
        }
    }

    QtObject {
        id: topmost_window_tracker

        property var tracked_window: titlebar.Window.window

        onTracked_windowChanged: {
            VNM_system_window.track_window_stays_on_top(
                topmost_window_tracker,
                tracked_window)
        }
        Component.onCompleted: {
            VNM_system_window.track_window_stays_on_top(
                topmost_window_tracker,
                tracked_window)
        }
    }

    Rectangle {
        objectName: "titlebar_window_frame_top"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: titlebar.window_frame_top_width
        color: titlebar.theme.window_frame_border
        visible: titlebar.window_frame_top_visible
            && titlebar.window_frame_top_width > 0
            && titlebar.theme.window_frame_border.a > 0
        enabled: false
        // The outer outline must win over full-height hover/pressed button
        // backgrounds. Resize areas remain above it at z 4/5.
        z: 3
    }

    MouseArea {
        id: titlebar_move_area

        property real system_move_press_x: 0
        property real system_move_press_y: 0
        property bool system_move_started: false

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        z: 1

        onPressed: (mouse) => {
            if (mouse.button === Qt.LeftButton) {
                system_move_press_x = mouse.x
                system_move_press_y = mouse.y
                system_move_started = false
            }

            if (titlebar.maybe_begin_title_edit(mouse)) {
                return
            }

            if (mouse.button === Qt.LeftButton) {
                mouse.accepted = true
            }
        }

        onPositionChanged: (mouse) => {
            titlebar.maybe_start_system_move(titlebar_move_area, mouse)
        }

        onReleased: system_move_started = false
        onCanceled: system_move_started = false

        onDoubleClicked: (mouse) => {
            if (!title_editor_frame.visible &&
                mouse.button === Qt.LeftButton &&
                titlebar.maximize_button_visible) {
                titlebar.maximize_toggle_requested()
                mouse.accepted = true
            }
        }
    }

    Item {
        id: background_menu_area

        anchors.fill: parent
        anchors.topMargin: titlebar.resize_enabled ? titlebar.snapped_top_resize_near_extent : 0
        anchors.leftMargin: titlebar.resize_enabled ? titlebar.snapped_left_resize_near_extent : 0
        anchors.rightMargin: titlebar.resize_enabled ? titlebar.snapped_right_resize_near_extent : 0
        visible: titlebar.context_menu !== null
        ContextMenu.menu: titlebar.context_menu

        // Qt delivers context requests through overlapping items. Only the
        // unoccupied layout and its static labels belong to the draggable area.
        containmentMask: QtObject {
            function contains(position: point): bool {
                if (position.x < 0 || position.x >= background_menu_area.width ||
                    position.y < 0 || position.y >= background_menu_area.height) {
                    return false
                }
                const local = background_menu_area.mapToItem(content_layout, position)
                const item = content_layout.childAt(local.x, local.y)
                return !item || item === title_label || item === activity_marker_label
            }
        }
    }

    RowLayout {
        id: content_layout

        anchors.fill: parent
        anchors.leftMargin: titlebar.snapped_content_left_inset
        spacing: 0
        z: 2

        VNM_AnimatedMark {
            id: animated_mark
            objectName: "vnm_animated_mark"

            theme: titlebar.theme
            mark_size: 20
            move_enabled: !title_editor_frame.visible
            alt_click_enabled: titlebar.title_editing_enabled
            move_drag_threshold: titlebar.move_drag_threshold
            alt_reveal_forced: title_editor_frame.visible
            pid_reveal_enabled: titlebar.mark_pid_reveal_enabled
            stay_on_top_enabled: titlebar.mark_stay_on_top_enabled
            mark_shape: titlebar.mark_shape
            stay_on_top_active: titlebar.window_stays_on_top
            visible: titlebar.animated_mark_visible
            Layout.preferredWidth: animated_mark.pid_pill_active
                ? animated_mark.pid_layout_width
                : animated_mark.mark_size
            Layout.preferredHeight: mark_size
            Layout.alignment: Qt.AlignVCenter
            Layout.rightMargin: titlebar.animated_mark_visible ? 8 : 0
            onMove_requested: titlebar.move_requested()
            onAlt_click_requested: titlebar.begin_title_edit()
            onStay_on_top_change_requested: (requested_active) => {
                VNM_system_window.set_window_stays_on_top(
                    titlebar.Window.window,
                    requested_active)
            }
            onTheme_toggle_requested: titlebar.theme_toggle_requested()
        }

        Label {
            id: activity_marker_label
            objectName: "activity_marker_label"

            property bool marker_visible: false

            function retain_marker_placeholder_if_needed() {
                if (text.length > 0) {
                    marker_visible = true
                }
            }

            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: marker_visible ? 18 : 0
            Layout.rightMargin: marker_visible ? 6 : 0
            visible: marker_visible
            text: titlebar.activity_marker_text
            color: titlebar.theme.titlebar_activity_marker
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font: title_font_factory.requested_font("")

            Component.onCompleted: retain_marker_placeholder_if_needed()
            onTextChanged: retain_marker_placeholder_if_needed()
        }

        Loader {
            id: leading_action_loader
            objectName: "leading_action_loader"

            sourceComponent: titlebar.leading_action_component
            active: titlebar.leading_action_component !== null
            Layout.rightMargin: active ? 6 : 0
            Layout.alignment: Qt.AlignVCenter
        }

        Label {
            id: title_label
            objectName: "title_label"

            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.fillHeight: titlebar.secondary_title.length > 0
            Layout.minimumWidth: 0
            Layout.rightMargin: 8
            text: titlebar.secondary_title.length > 0 || titlebar.title_rich_text.length === 0
                ? titlebar.title
                : titlebar.title_rich_text
            textFormat: titlebar.secondary_title.length > 0
                ? Text.PlainText
                : (titlebar.title_rich_text.length > 0 ? Text.StyledText : Text.AutoText)
            topPadding: titlebar.secondary_title.length > 0 ? 1 : 0
            color: titlebar.theme.titlebar_text
            elide: Text.ElideRight
            font: {
                let requested_font = title_font_factory.requested_font(titlebar.title_font_family)
                if (titlebar.secondary_title.length > 0) {
                    requested_font.pointSize = 10
                }
                return requested_font
            }
            visible: !title_editor_frame.visible

            Text {
                objectName: "secondary_title_label"

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 1
                text: titlebar.secondary_title
                textFormat: Text.PlainText
                color: titlebar.secondary_title_color
                elide: Text.ElideRight
                font: {
                    let requested_font = title_font_factory.requested_font(titlebar.title_font_family)
                    requested_font.pointSize = 8
                    return requested_font
                }
                visible: text.length > 0
            }
        }

        Item {
            id: title_editor_frame
            objectName: "title_editor_frame"

            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            Layout.minimumWidth: 0
            implicitHeight: Math.max(24, title_editor.implicitHeight + 6)
            Layout.preferredHeight: implicitHeight
            Layout.rightMargin: 8
            visible: false

            // A sibling of the reset badge rather than its parent: the badge
            // composites against a capture of this fill, and a capture of an
            // ancestor would contain the badge itself.
            Rectangle {
                id: title_editor_background

                anchors.fill: parent
                color: titlebar.theme.titlebar_button_hover
                border.color: titlebar.theme.titlebar_activity_marker
                border.width: titlebar.content_border_width
                radius: 2
            }

            TextInput {
                id: title_editor
                objectName: "title_editor"

                VNM_TextInputClipboardNotifications { target: title_editor }

                property Item previous_focus_item: null
                property string initial_text: ""
                property bool finishing_edit: false

                anchors.fill: parent
                anchors.leftMargin: 6
                rightPadding: title_reset_button.visible
                    ? title_reset_button.width
                    : 6
                visible: title_editor_frame.visible
                color: titlebar.theme.titlebar_text
                selectionColor: titlebar.theme.titlebar_activity_marker
                selectedTextColor: titlebar.theme.titlebar
                clip: true
                selectByMouse: true
                verticalAlignment: TextInput.AlignVCenter
                font: title_font_factory.requested_font(titlebar.title_font_family)

                onAccepted: titlebar.accept_title_edit()
                onActiveFocusChanged: {
                    if (title_editor_frame.visible
                        && !activeFocus
                        && !finishing_edit) {
                        titlebar.accept_title_edit(false)
                    }
                }
                Keys.onEscapePressed: titlebar.cancel_title_edit()
            }

            MouseArea {
                id: title_reset_button
                objectName: "title_reset_button"

                parent: title_editor
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                width: height
                visible: titlebar.title_reset_available
                hoverEnabled: true
                // Keep the badge inside the input's click-away boundary so
                // focus clearing cannot hide it before the click is delivered.
                onClicked: titlebar.request_title_reset()

                // Loaded only while shown, because the icon samples its window
                // on every animation tick to stay on the device-pixel grid.
                Loader {
                    anchors.centerIn: parent
                    active: title_reset_button.visible
                    sourceComponent: VNM_MonochromeIcon {
                        icon_object_name: "title_reset_icon"
                        extent: 16
                        source: Qt.resolvedUrl("vnm_title_reset.svg")
                        tint: titlebar.theme.titlebar_text
                        behind: title_editor_background
                        opacity: title_reset_button.containsMouse ? 1 : 0.6
                    }
                }
            }
        }

        Loader {
            id: trailing_action_loader
            objectName: "trailing_action_loader"

            sourceComponent: titlebar.trailing_action_component
            active: titlebar.trailing_action_component !== null
            Layout.rightMargin: active ? 8 : 0
            Layout.alignment: Qt.AlignVCenter
        }

        Row {
            id: custom_buttons_row
            objectName: "custom_buttons_row"

            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Repeater {
                model: titlebar.custom_buttons

                delegate: VNM_ChromeWindowButton {
                    id: custom_button
                    required property var modelData

                    objectName: (modelData.object_name !== undefined)
                        ? modelData.object_name
                        : ""
                    theme: titlebar.theme
                    hover_color: (modelData.hover_color !== undefined)
                        ? modelData.hover_color
                        : titlebar.theme.titlebar_button_hover
                    width: (modelData.width !== undefined) ? modelData.width : 46
                    height: titlebar.height

                    VNM_ChromeToolTip {
                        objectName: "custom_button_tooltip"
                        parent: custom_button
                        theme: custom_button.theme
                        text: (custom_button.modelData.tooltip !== undefined)
                            ? custom_button.modelData.tooltip : ""
                        delay: 500
                        visible: custom_button.hovered && text.length > 0
                    }

                    onClicked: {
                        if (typeof modelData.action === "function") {
                            modelData.action()
                        }
                    }

                    // The button's icon, drawn by the app. Vector content is
                    // the only shape offered because it is the only one that
                    // looks the same everywhere: the icon fonts that carry a
                    // given symbol differ per system, so a glyph is drawn by a
                    // different designer on each one and is missing entirely
                    // where no installed family carries it. The slot fills the
                    // button so loaded content can centre itself against the
                    // same box the built-in window controls paint into.
                    Loader {
                        anchors.fill: parent
                        active: modelData.component !== undefined
                            && modelData.component !== null
                        sourceComponent: active ? modelData.component : null
                    }
                }
            }
        }

        RowLayout {
            id: titlebar_buttons
            objectName: "titlebar_buttons"

            Layout.preferredWidth: (titlebar.minimize_button_visible ? 46 : 0)
                + (titlebar.maximize_button_visible ? 46 : 0)
                + (titlebar.close_button_visible ? 46 : 0)
            Layout.fillHeight: true
            spacing: 0

            VNM_ChromeWindowButton {
                id: minimize_button
                objectName: "minimize_button"

                visible: titlebar.minimize_button_visible
                theme: titlebar.theme
                Layout.preferredWidth: visible ? 46 : 0
                Layout.fillHeight: true
                onClicked: titlebar.minimize_requested()

                Canvas {
                    anchors.fill: parent
                    property color stroke_color: titlebar.theme.titlebar_button_icon

                    onStroke_colorChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.strokeStyle = stroke_color
                        ctx.lineWidth = 1.3
                        ctx.lineCap = "square"

                        const size = 10
                        const x = (width - size) / 2
                        const y = (height - size) / 2 + 3
                        ctx.beginPath()
                        ctx.moveTo(x, y)
                        ctx.lineTo(x + size, y)
                        ctx.stroke()
                    }

                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                }
            }

            VNM_ChromeWindowButton {
                id: maximize_button
                objectName: "maximize_button"

                visible: titlebar.maximize_button_visible
                theme: titlebar.theme
                Layout.preferredWidth: visible ? 46 : 0
                Layout.fillHeight: true
                onClicked: titlebar.maximize_toggle_requested()

                Canvas {
                    anchors.fill: parent
                    property color stroke_color: titlebar.theme.titlebar_button_icon
                    property bool restored: titlebar.maximized

                    onStroke_colorChanged: requestPaint()
                    onRestoredChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.strokeStyle = stroke_color
                        ctx.lineWidth = 1.3
                        ctx.lineCap = "square"

                        const size = 10
                        let x = (width - size) / 2
                        let y = (height - size) / 2
                        if (restored) {
                            x -= 1
                            y += 1
                            ctx.strokeRect(x + 3.5, y - 2.5, size - 1, size - 1)
                            ctx.strokeRect(x + 0.5, y + 0.5, size - 1, size - 1)
                        }
                        else {
                            ctx.strokeRect(x + 0.5, y + 0.5, size - 1, size - 1)
                        }
                    }

                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                }
            }

            VNM_ChromeWindowButton {
                id: close_button
                objectName: "close_button"

                visible: titlebar.close_button_visible
                theme: titlebar.theme
                hover_color: titlebar.theme.titlebar_close_hover
                pressed_color: titlebar.theme.titlebar_close_pressed
                Layout.preferredWidth: visible ? 46 : 0
                Layout.fillHeight: true
                ContextMenu.menu: titlebar.context_menu
                onClicked: titlebar.close_requested()

                Canvas {
                    anchors.fill: parent
                    property color stroke_color: titlebar.theme.titlebar_button_icon

                    onStroke_colorChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.strokeStyle = stroke_color
                        ctx.lineWidth = 1.3
                        ctx.lineCap = "square"

                        const size = 8
                        const x = (width - size) / 2
                        const y = (height - size) / 2
                        ctx.beginPath()
                        ctx.moveTo(x, y)
                        ctx.lineTo(x + size, y + size)
                        ctx.moveTo(x, y + size)
                        ctx.lineTo(x + size, y)
                        ctx.stroke()
                    }

                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                }
            }
        }
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: titlebar.content_border_width
        color: titlebar.theme.titlebar_content_border
        visible: titlebar.theme.titlebar_content_border.a > 0
        z: 2
    }

    VNM_ChromeResizeArea {
        objectName: "top_resize_area"
        anchors.left: parent.left
        anchors.leftMargin: titlebar.snapped_left_resize_near_extent
        anchors.right: parent.right
        anchors.rightMargin: titlebar_buttons.width + custom_buttons_row.width
        y: -titlebar.snapped_top_resize_outward_extent
        height: titlebar.snapped_top_resize_hit_extent
        enabled: titlebar.resize_enabled
        edges: Qt.TopEdge
        cursorShape: Qt.SizeVerCursor
        z: 4

        onResize_requested: (edges) => titlebar.resize_requested(edges)
    }

    VNM_ChromeResizeArea {
        objectName: "top_left_resize_area"
        x: -titlebar.snapped_left_resize_outward_extent
        y: -titlebar.snapped_top_resize_outward_extent
        width: titlebar.snapped_left_resize_hit_extent
        height: titlebar.snapped_top_resize_hit_extent
        enabled: titlebar.resize_enabled
        edges: Qt.LeftEdge | Qt.TopEdge
        cursorShape: Qt.SizeFDiagCursor
        z: 5

        onResize_requested: (edges) => titlebar.resize_requested(edges)
    }

    VNM_ChromeResizeArea {
        objectName: "top_right_resize_area"
        x: titlebar.width - titlebar.snapped_right_resize_near_extent
        y: -titlebar.snapped_top_resize_outward_extent
        width: titlebar.snapped_right_resize_hit_extent
        height: titlebar.snapped_top_resize_hit_extent
        enabled: titlebar.resize_enabled
        edges: Qt.RightEdge | Qt.TopEdge
        cursorShape: Qt.SizeBDiagCursor
        z: 5

        onResize_requested: (edges) => titlebar.resize_requested(edges)
    }
}
