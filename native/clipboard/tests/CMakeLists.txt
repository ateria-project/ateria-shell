set(tests
    tst_clipboardimageprovider
    tst_clipboardhistory
    tst_clipboardstore
)

foreach(test_name IN LISTS tests)
    qt_add_executable(${test_name} ${test_name}.cpp)

    target_link_libraries(${test_name}
        PRIVATE
            ateria_clipboard
            Qt6::Core
            Qt6::Gui
            Qt6::Qml
            Qt6::Quick
            Qt6::Test
    )

    target_include_directories(${test_name} PRIVATE ..)
    target_compile_options(${test_name} PRIVATE -Wall -Wextra -Wpedantic)

    add_test(NAME ${test_name} COMMAND ${test_name})
    set_tests_properties(${test_name} PROPERTIES
        ENVIRONMENT "QT_QPA_PLATFORM=offscreen"
    )
endforeach()
