qt_add_executable(tst_clipboardimageprovider
    tst_clipboardimageprovider.cpp
)

target_link_libraries(tst_clipboardimageprovider
    PRIVATE
        ateria_clipboard
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Quick
        Qt6::Test
)

target_include_directories(tst_clipboardimageprovider PRIVATE ..)
target_compile_options(tst_clipboardimageprovider PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_clipboardimageprovider COMMAND tst_clipboardimageprovider)
set_tests_properties(tst_clipboardimageprovider PROPERTIES
    ENVIRONMENT "QT_QPA_PLATFORM=offscreen"
)
