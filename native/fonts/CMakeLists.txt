qt_add_qml_module(ateria_fonts
    SHARED
    URI Ateria.Fonts
    VERSION 1.0
    SOURCES
        fontregistry.cpp
        fontregistry.h
)

ateria_install_qml_module(ateria_fonts)

target_link_libraries(ateria_fonts
    PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
)

target_compile_definitions(ateria_fonts
    PRIVATE
        QT_NO_CAST_FROM_ASCII
        QT_NO_CAST_TO_ASCII
)

target_compile_options(ateria_fonts PRIVATE -Wall -Wextra -Wpedantic)

if(ATERIA_BUILD_TESTS)
    add_subdirectory(tests)
endif()
