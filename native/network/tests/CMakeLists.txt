qt_add_executable(tst_wifinetworkmodel
    tst_wifinetworkmodel.cpp
)

target_link_libraries(tst_wifinetworkmodel
    PRIVATE
        ateria_network
        Qt6::Core
        Qt6::Qml
        Qt6::Test
        PkgConfig::LIBNM
)

target_include_directories(tst_wifinetworkmodel PRIVATE ..)
target_compile_options(tst_wifinetworkmodel PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wifinetworkmodel COMMAND tst_wifinetworkmodel)

qt_add_executable(tst_wifioperationcontroller
    tst_wifioperationcontroller.cpp
)

target_link_libraries(tst_wifioperationcontroller
    PRIVATE
        ateria_network
        Qt6::Core
        Qt6::Qml
        Qt6::Test
        PkgConfig::LIBNM
)

target_include_directories(tst_wifioperationcontroller PRIVATE ..)
target_compile_options(tst_wifioperationcontroller PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wifioperationcontroller COMMAND tst_wifioperationcontroller)
