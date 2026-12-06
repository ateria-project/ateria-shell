qt_add_qml_module(ateria_files
    SHARED
    URI Ateria.Files
    VERSION 1.0
    SOURCES
        files.cpp
        files.h
)

ateria_install_qml_module(ateria_files)

target_link_libraries(ateria_files
    PRIVATE
        Qt6::Core
        Qt6::Qml
)

target_compile_definitions(ateria_files
    PRIVATE
        QT_NO_CAST_FROM_ASCII
        QT_NO_CAST_TO_ASCII
)

target_compile_options(ateria_files PRIVATE -Wall -Wextra -Wpedantic)

if(ATERIA_BUILD_TESTS)
    add_subdirectory(tests)
endif()
