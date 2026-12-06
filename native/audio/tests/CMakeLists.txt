qt_add_executable(tst_cavaspectrum
    tst_cavaspectrum.cpp
)

target_link_libraries(tst_cavaspectrum
    PRIVATE
        ateria_audio
        Qt6::Core
        Qt6::Qml
        Qt6::Test
)

target_include_directories(tst_cavaspectrum PRIVATE ..)
target_compile_options(tst_cavaspectrum PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_cavaspectrum COMMAND tst_cavaspectrum)
set_tests_properties(tst_cavaspectrum PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen"
)
