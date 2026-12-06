qt_add_executable(tst_files
    tst_files.cpp
)

target_link_libraries(tst_files
    PRIVATE
        ateria_files
        Qt6::Core
        Qt6::Qml
        Qt6::Test
)

target_include_directories(tst_files PRIVATE ..)
target_compile_options(tst_files PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_files COMMAND tst_files)
set_tests_properties(tst_files PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen"
)
