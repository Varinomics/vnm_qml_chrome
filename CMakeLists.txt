cmake_minimum_required(VERSION 3.21)

project(vnm_qml_chrome LANGUAGES CXX VERSION 1.14.0)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

set(vnm_qml_chrome_minimum_qt_version 6.12)

find_package(Qt6 ${vnm_qml_chrome_minimum_qt_version} REQUIRED COMPONENTS
    Core
    Gui
    Qml
    Quick
    QuickLayouts
    QuickShapes
    QuickControls2
    GuiPrivate
    QuickPrivate
    QuickTemplates2Private
    ShaderTools)
include(cmake/vnm_cmake_dependency.cmake)

if(QT_QML_NO_CACHEGEN)
    message(FATAL_ERROR "vnm_qml_chrome requires QML cache generation")
endif()

if(PROJECT_IS_TOP_LEVEL)
    set(VNM_QML_CHROME_BUILD_TESTS_DEFAULT ON)
    set(VNM_QML_CHROME_BUILD_EXAMPLES_DEFAULT ON)
else()
    set(VNM_QML_CHROME_BUILD_TESTS_DEFAULT OFF)
    set(VNM_QML_CHROME_BUILD_EXAMPLES_DEFAULT OFF)
endif()

option(
    VNM_QML_CHROME_BUILD_TESTS
    "Build vnm_qml_chrome standalone contract tests"
    ${VNM_QML_CHROME_BUILD_TESTS_DEFAULT})
option(
    VNM_QML_CHROME_BUILD_EXAMPLES
    "Build vnm_qml_chrome standalone examples"
    ${VNM_QML_CHROME_BUILD_EXAMPLES_DEFAULT})

add_library(vnm_qml_chrome STATIC)
add_library(vnm_qml_chrome::vnm_qml_chrome ALIAS vnm_qml_chrome)

target_sources(vnm_qml_chrome PRIVATE
    include/vnm_qml_chrome/vnm_chrome_geometry.h
    include/vnm_qml_chrome/vnm_qml_chrome_runtime.h
    include/vnm_qml_chrome/vnm_native_window_frame.h
    include/vnm_qml_chrome/vnm_system_window.h
    src/vnm_device_pixel_geometry_item.h
    src/vnm_frame_shell_item.h
    src/vnm_frame_shell_item.cpp
    src/vnm_text_input_focus_controller.h
    src/vnm_text_input_focus_controller.cpp
    src/vnm_text_input_clipboard_notifications.h
    src/vnm_text_input_clipboard_notifications.cpp
    src/vnm_chrome_geometry.cpp
    src/vnm_device_pixel_geometry_item.cpp
    src/vnm_native_window_frame.cpp
    src/vnm_qml_chrome_runtime.cpp
    src/vnm_system_window.cpp
)

set(vnm_qml_chrome_qml_files
    qml/VNM_ChromeTheme.qml
    qml/VNM_ChromeToolTip.qml
    qml/VNM_AnimatedMark.qml
    qml/VNM_ChromeWindowButton.qml
    qml/VNM_TitleBarRoundButton.qml
    qml/VNM_DarkModeTitleButton.qml
    qml/VNM_LanguageTitleButton.qml
    qml/VNM_ChromeResizeArea.qml
    qml/VNM_ChromeBottomResizeLayer.qml
    qml/VNM_ChromeSideResizeLayer.qml
    qml/VNM_ChromeWindowFrame.qml
    qml/VNM_ChromeTitleBar.qml
    qml/VNM_ChromeFrameShell.qml
    qml/VNM_MonochromeIcon.qml
    qml/VNM_Snapped_rectangle.qml
)
set(vnm_qml_chrome_image_files
    qml/vnm_mark_eye.svg
    qml/vnm_title_reset.svg
)
foreach(resource_file IN LISTS vnm_qml_chrome_qml_files vnm_qml_chrome_image_files)
    get_filename_component(resource_name "${resource_file}" NAME)
    set_source_files_properties("${resource_file}" PROPERTIES QT_RESOURCE_ALIAS "${resource_name}")
endforeach()
vnm_add_qml_resources(vnm_qml_chrome
    URI VNM_Chrome
    VERSION 1.0
    RESOURCE_PREFIX "/vnm_qml_chrome/qml"
    GENERATE_QMLDIR
    QML_FILES ${vnm_qml_chrome_qml_files}
    RESOURCES ${vnm_qml_chrome_image_files}
)
get_target_property(vnm_qml_chrome_qml_output_targets
    vnm_qml_chrome VNM_QML_RESOURCE_TARGETS)

# Consumers need a feature minimum that remains available after this target is
# exported or provided by an embedding parent project.
set_target_properties(vnm_qml_chrome PROPERTIES
    VNM_QML_CHROME_VERSION "${PROJECT_VERSION}"
    EXPORT_PROPERTIES VNM_QML_CHROME_VERSION)

# Keep shader resources inside the archive that the runtime initializes. Qt's
# static-target helper otherwise exports a separate resource initializer target.
add_library(vnm_qml_chrome_shader_resources OBJECT)
target_link_libraries(vnm_qml_chrome_shader_resources PRIVATE Qt6::Core)
qt_add_shaders(vnm_qml_chrome_shader_resources vnm_qml_chrome_icon_shaders
    PREFIX "/vnm_qml_chrome/shaders"
    BASE "${CMAKE_CURRENT_SOURCE_DIR}/shaders"
    FILES shaders/monochrome_icon.frag
)
target_sources(vnm_qml_chrome PRIVATE
    $<TARGET_OBJECTS:vnm_qml_chrome_shader_resources>)

target_include_directories(vnm_qml_chrome
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
        $<INSTALL_INTERFACE:include>
)

target_link_libraries(vnm_qml_chrome
    PUBLIC
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::QuickLayouts
        Qt6::QuickShapes
        Qt6::QuickControls2
)

target_link_libraries(vnm_qml_chrome PRIVATE
    Qt6::GuiPrivate
    Qt6::QuickPrivate
    Qt6::QuickTemplates2Private)

if(WIN32)
    target_compile_definitions(vnm_qml_chrome PRIVATE NOMINMAX WIN32_LEAN_AND_MEAN)
    target_link_libraries(vnm_qml_chrome PRIVATE gdi32 user32)
endif()

if(VNM_QML_CHROME_BUILD_TESTS)
    include(CTest)
    find_package(Qt6 ${vnm_qml_chrome_minimum_qt_version} REQUIRED COMPONENTS Test)
    find_package(
        Qt6Gui
        ${vnm_qml_chrome_minimum_qt_version}
        REQUIRED
        COMPONENTS QOffscreenIntegrationPlugin)

    if(WIN32)
        set(vnm_qml_chrome_qt_runtime_path
            "PATH=$<TARGET_FILE_DIR:Qt6::Core>$<SEMICOLON>$ENV{PATH}")
    elseif(APPLE)
        set(vnm_qml_chrome_qt_runtime_path
            "DYLD_LIBRARY_PATH=$<TARGET_FILE_DIR:Qt6::Core>:$ENV{DYLD_LIBRARY_PATH}")
    else()
        set(vnm_qml_chrome_qt_runtime_path
            "LD_LIBRARY_PATH=$<TARGET_FILE_DIR:Qt6::Core>:$ENV{LD_LIBRARY_PATH}")
    endif()

    # Without a console, QtTest on Windows sends its report to
    # OutputDebugString, so CTest would capture nothing, not even a failure.
    set(vnm_qml_chrome_qt_test_environment
        "QT_QPA_PLATFORM=offscreen"
        "QT_QPA_PLATFORM_PLUGIN_PATH=$<TARGET_FILE_DIR:Qt6::QOffscreenIntegrationPlugin>"
        "QT_QUICK_CONTROLS_STYLE=Basic"
        "QT_FORCE_STDERR_LOGGING=1"
    )

    add_executable(vnm_chrome_contract_tests
        examples/solid_window/solid_window.qrc
        tests/vnm_chrome_contract_tests.cpp
    )

    target_link_libraries(vnm_chrome_contract_tests PRIVATE
        vnm_qml_chrome::vnm_qml_chrome
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::QuickLayouts
        Qt6::QuickShapes
        Qt6::QuickControls2
        Qt6::Test
    )
    if(WIN32)
        target_compile_definitions(vnm_chrome_contract_tests PRIVATE
            NOMINMAX
            WIN32_LEAN_AND_MEAN)
        target_link_libraries(vnm_chrome_contract_tests PRIVATE gdi32 user32)
    endif()

    add_executable(vnm_chrome_device_pixel_geometry_tests
        tests/vnm_device_pixel_geometry_tests.cpp
    )
    target_include_directories(vnm_chrome_device_pixel_geometry_tests PRIVATE
        "${CMAKE_CURRENT_SOURCE_DIR}/src")
    target_link_libraries(vnm_chrome_device_pixel_geometry_tests PRIVATE
        vnm_qml_chrome::vnm_qml_chrome
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::QuickShapes
        Qt6::QuickControls2
        Qt6::Test
    )

    add_executable(vnm_chrome_text_input_focus_tests
        tests/vnm_text_input_focus_tests.cpp
    )
    target_link_libraries(vnm_chrome_text_input_focus_tests PRIVATE
        vnm_qml_chrome::vnm_qml_chrome
        Qt6::Test
    )

    add_executable(vnm_chrome_text_input_clipboard_tests
        tests/vnm_text_input_clipboard_tests.cpp
    )
    target_link_libraries(vnm_chrome_text_input_clipboard_tests PRIVATE
        vnm_qml_chrome::vnm_qml_chrome
        Qt6::Test
    )

    if(BUILD_TESTING)
        find_package(Python3 REQUIRED COMPONENTS Interpreter)

        if(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
            add_executable(vnm_macos_window_resize_tests tests/vnm_macos_window_resize_tests.cpp)
            target_link_libraries(vnm_macos_window_resize_tests PRIVATE
                vnm_qml_chrome::vnm_qml_chrome Qt6::Gui Qt6::Test)
            add_test(NAME vnm_chrome_cocoa_resize_tests
                COMMAND vnm_macos_window_resize_tests -platform cocoa)
            set_tests_properties(vnm_chrome_cocoa_resize_tests PROPERTIES
                ENVIRONMENT "QT_FORCE_STDERR_LOGGING=1;${vnm_qml_chrome_qt_runtime_path}"
                LABELS real-platform
                TIMEOUT 120)
        endif()

        add_test(
            NAME vnm_chrome_contract_tests
            COMMAND ${CMAKE_COMMAND} -E env
                ${vnm_qml_chrome_qt_test_environment}
                "${vnm_qml_chrome_qt_runtime_path}"
                "$<TARGET_FILE:vnm_chrome_contract_tests>"
        )

        add_test(
            NAME vnm_chrome_device_pixel_geometry_tests
            COMMAND ${CMAKE_COMMAND} -E env
                ${vnm_qml_chrome_qt_test_environment}
                "QT_SCALE_FACTOR=1.25"
                "QT_SCALE_FACTOR_ROUNDING_POLICY=PassThrough"
                "${vnm_qml_chrome_qt_runtime_path}"
                "$<TARGET_FILE:vnm_chrome_device_pixel_geometry_tests>"
        )

        add_test(
            NAME vnm_chrome_text_input_focus_tests
            COMMAND ${CMAKE_COMMAND} -E env
                ${vnm_qml_chrome_qt_test_environment}
                "${vnm_qml_chrome_qt_runtime_path}"
                "$<TARGET_FILE:vnm_chrome_text_input_focus_tests>"
        )

        add_test(
            NAME vnm_chrome_text_input_clipboard_tests
            COMMAND ${CMAKE_COMMAND} -E env
                ${vnm_qml_chrome_qt_test_environment}
                "${vnm_qml_chrome_qt_runtime_path}"
                "$<TARGET_FILE:vnm_chrome_text_input_clipboard_tests>"
        )

        if(WIN32)
            # These tests show real windows, so -platform windows overrides an
            # inherited QT_QPA_PLATFORM=offscreen. CTest starts them directly:
            # cmake -E env would start them with STARTF_USESHOWWINDOW and
            # SW_HIDE, which Windows applies to the first ShowWindow call, so
            # the first window a test shows would never be exposed.
            string(REPLACE ";" "\;" vnm_qml_chrome_escaped_path "$ENV{PATH}")
            set(vnm_qml_chrome_real_platform_test_environment
                "QT_QUICK_CONTROLS_STYLE=Basic"
                "QT_FORCE_STDERR_LOGGING=1"
                "PATH=$<TARGET_FILE_DIR:Qt6::Core>\;${vnm_qml_chrome_escaped_path}"
            )

            add_test(
                NAME vnm_chrome_snapped_rectangle_resource_recovery_tests
                COMMAND
                    "$<TARGET_FILE:vnm_chrome_device_pixel_geometry_tests>"
                    -platform windows
                    snapped_rectangle_survives_scene_graph_recreation_without_hover
            )
            add_test(
                NAME vnm_chrome_native_frame_extent_tests
                COMMAND
                    "$<TARGET_FILE:vnm_chrome_contract_tests>"
                    -platform windows
                    frame_shell_tracks_physical_resizes_with_unchanged_logical_size
            )
            set_tests_properties(vnm_chrome_native_frame_extent_tests PROPERTIES
                ENVIRONMENT "${vnm_qml_chrome_real_platform_test_environment};QT_SCREEN_SCALE_FACTORS=1.25;QT_SCALE_FACTOR=1"
                LABELS real-platform
            )
            add_test(
                NAME vnm_chrome_native_resize_border_tests
                COMMAND
                    "$<TARGET_FILE:vnm_chrome_contract_tests>"
                    -platform windows
                    native_resize_border_follows_window_geometry
            )
            set_tests_properties(
                vnm_chrome_snapped_rectangle_resource_recovery_tests
                vnm_chrome_native_resize_border_tests
                PROPERTIES
                    ENVIRONMENT "${vnm_qml_chrome_real_platform_test_environment}"
                    LABELS real-platform
            )
        endif()

        add_test(
            NAME vnm_font_awesome_provenance
            COMMAND
                "${Python3_EXECUTABLE}"
                "${CMAKE_CURRENT_SOURCE_DIR}/tests/test_font_awesome_provenance.py"
        )
    endif()
endif()

if(VNM_QML_CHROME_BUILD_EXAMPLES)
    add_executable(vnm_qml_chrome_solid_window_example
        examples/solid_window/main.cpp
        examples/solid_window/solid_window.qrc
    )

    target_link_libraries(vnm_qml_chrome_solid_window_example PRIVATE
        vnm_qml_chrome::vnm_qml_chrome
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::QuickControls2
    )
endif()
