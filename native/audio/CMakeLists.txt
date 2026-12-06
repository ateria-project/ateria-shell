qt_add_qml_module(ateria_audio
    SHARED
    URI Ateria.Audio
    VERSION 1.0
    SOURCES
        cavaspectrum.cpp
        cavaspectrum.h
)

ateria_install_qml_module(ateria_audio)

target_link_libraries(ateria_audio
    PRIVATE
        Qt6::Core
        Qt6::Qml
)

target_compile_definitions(ateria_audio
    PRIVATE
        QT_NO_CAST_FROM_ASCII
        QT_NO_CAST_TO_ASCII
)

target_compile_options(ateria_audio PRIVATE -Wall -Wextra -Wpedantic)

if(ATERIA_BUILD_TESTS)
    add_subdirectory(tests)
endif()
