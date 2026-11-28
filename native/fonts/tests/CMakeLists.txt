qt_add_executable(tst_fontregistry
    tst_fontregistry.cpp
)

target_link_libraries(tst_fontregistry
    PRIVATE
        ateria_fonts
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Test
)

target_include_directories(tst_fontregistry PRIVATE ..)
target_compile_options(tst_fontregistry PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_fontregistry COMMAND tst_fontregistry)
set_tests_properties(tst_fontregistry PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen"
)
