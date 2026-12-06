qt_add_qml_module(ateria_icons
    SHARED
    URI Ateria.Icons
    VERSION 1.0
    SOURCES
        iconsearch.cpp
        iconsearch.h
)

ateria_install_qml_module(ateria_icons)

target_link_libraries(ateria_icons
    PRIVATE
        Qt6::Concurrent
        Qt6::Core
        Qt6::Qml
)

target_compile_definitions(ateria_icons
    PRIVATE
        QT_NO_CAST_FROM_ASCII
        QT_NO_CAST_TO_ASCII
)

target_compile_options(ateria_icons PRIVATE -Wall -Wextra -Wpedantic)

if(ATERIA_BUILD_TESTS)
    add_subdirectory(tests)
endif()
