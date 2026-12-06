qt_add_qml_module(ateria_clipboard
    SHARED
    URI Ateria.Clipboard
    VERSION 1.0
    SOURCES
        clipboardthumbnails.cpp
        clipboardthumbnails.h
        clipboardimageprovider.cpp
        clipboardimageprovider.h
)

ateria_install_qml_module(ateria_clipboard)

target_link_libraries(ateria_clipboard
    PRIVATE
        Qt6::Concurrent
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
)

target_compile_definitions(ateria_clipboard
    PRIVATE
        QT_NO_CAST_FROM_ASCII
        QT_NO_CAST_TO_ASCII
)

target_compile_options(ateria_clipboard PRIVATE -Wall -Wextra -Wpedantic)

if(ATERIA_BUILD_TESTS)
    add_subdirectory(tests)
endif()
