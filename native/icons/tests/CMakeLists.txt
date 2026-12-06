qt_add_executable(tst_iconsearch
    tst_iconsearch.cpp
)

target_link_libraries(tst_iconsearch
    PRIVATE
        ateria_icons
        Qt6::Core
        Qt6::Qml
        Qt6::Test
)

target_include_directories(tst_iconsearch PRIVATE ..)
target_compile_options(tst_iconsearch PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_iconsearch COMMAND tst_iconsearch)
set_tests_properties(tst_iconsearch PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen"
)
