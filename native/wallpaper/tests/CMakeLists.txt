qt_add_executable(tst_wallpapermanager
    tst_wallpapermanager.cpp
)

target_link_libraries(tst_wallpapermanager
    PRIVATE
        ateria_wallpaper
        Qt6::Core
        Qt6::Gui
        Qt6::Qml
        Qt6::Test
)

target_include_directories(tst_wallpapermanager PRIVATE ..)
target_compile_options(tst_wallpapermanager PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpapermanager COMMAND tst_wallpapermanager)

qt_add_executable(tst_matugenrunner
    tst_matugenrunner.cpp
)

target_link_libraries(tst_matugenrunner
    PRIVATE
        ateria_wallpaper
        Qt6::Core
        Qt6::Qml
        Qt6::Test
)

target_include_directories(tst_matugenrunner PRIVATE ..)
target_compile_options(tst_matugenrunner PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_matugenrunner COMMAND tst_matugenrunner)

qt_add_executable(tst_wallpapermanifest
    tst_wallpapermanifest.cpp
    ../wallpapermanifest.cpp
    ../wallpapermanifest.h
)

target_link_libraries(tst_wallpapermanifest
    PRIVATE
        Qt6::Core
        Qt6::Test
)

target_include_directories(tst_wallpapermanifest PRIVATE ..)
target_compile_options(tst_wallpapermanifest PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpapermanifest COMMAND tst_wallpapermanifest)

qt_add_executable(tst_wallpaperimagecache
    tst_wallpaperimagecache.cpp
    ../wallpaperimagecache.cpp
    ../wallpaperimagecache.h
)

target_link_libraries(tst_wallpaperimagecache
    PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Test
)

target_include_directories(tst_wallpaperimagecache PRIVATE ..)
target_compile_options(tst_wallpaperimagecache PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpaperimagecache COMMAND tst_wallpaperimagecache)

qt_add_executable(tst_wallpaperpowerpolicy
    tst_wallpaperpowerpolicy.cpp
    ../wallpaperpowerpolicy.cpp
    ../wallpaperpowerpolicy.h
)

target_link_libraries(tst_wallpaperpowerpolicy
    PRIVATE
        Qt6::Core
        Qt6::Test
)

target_include_directories(tst_wallpaperpowerpolicy PRIVATE ..)
target_compile_options(tst_wallpaperpowerpolicy PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpaperpowerpolicy COMMAND tst_wallpaperpowerpolicy)

qt_add_executable(tst_wallpaperentry
    tst_wallpaperentry.cpp
    ../wallpaperentry.cpp
    ../wallpaperentry.h
)

target_link_libraries(tst_wallpaperentry
    PRIVATE
        Qt6::Core
        Qt6::Test
)

target_include_directories(tst_wallpaperentry PRIVATE ..)
target_compile_options(tst_wallpaperentry PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpaperentry COMMAND tst_wallpaperentry)

qt_add_executable(tst_wallpapercachecodec
    tst_wallpapercachecodec.cpp
    ../wallpapercachecodec.cpp
    ../wallpapercachecodec.h
    ../wallpaperentry.cpp
    ../wallpaperentry.h
)

target_link_libraries(tst_wallpapercachecodec
    PRIVATE
        Qt6::Core
        Qt6::Test
)

target_include_directories(tst_wallpapercachecodec PRIVATE ..)
target_compile_options(tst_wallpapercachecodec PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpapercachecodec COMMAND tst_wallpapercachecodec)

qt_add_executable(tst_wallpaperprocesscommands
    tst_wallpaperprocesscommands.cpp
    ../wallpaperprocesscommands.cpp
    ../wallpaperprocesscommands.h
    ../wallpaperentry.cpp
    ../wallpaperentry.h
    ../wallpaperimagecache.cpp
    ../wallpaperimagecache.h
)

target_link_libraries(tst_wallpaperprocesscommands
    PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Test
)

target_include_directories(tst_wallpaperprocesscommands PRIVATE ..)
target_compile_options(tst_wallpaperprocesscommands PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpaperprocesscommands COMMAND tst_wallpaperprocesscommands)

qt_add_executable(tst_wallpapersources
    tst_wallpapersources.cpp
    ../wallpapersources.cpp
    ../wallpapersources.h
)

target_link_libraries(tst_wallpapersources
    PRIVATE
        Qt6::Core
        Qt6::Test
)

target_include_directories(tst_wallpapersources PRIVATE ..)
target_compile_options(tst_wallpapersources PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpapersources COMMAND tst_wallpapersources)

qt_add_executable(tst_wallpapermedia
    tst_wallpapermedia.cpp
    ../wallpapermedia.cpp
    ../wallpapermedia.h
    ../wallpaperimagecache.cpp
    ../wallpaperimagecache.h
)

target_link_libraries(tst_wallpapermedia
    PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Test
)

target_include_directories(tst_wallpapermedia PRIVATE ..)
target_compile_options(tst_wallpapermedia PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpapermedia COMMAND tst_wallpapermedia)

qt_add_executable(tst_wallpaperscanplanner
    tst_wallpaperscanplanner.cpp
    ../wallpaperscanplanner.cpp
    ../wallpaperscanplanner.h
    ../wallpapermedia.cpp
    ../wallpapermedia.h
    ../wallpapercachecodec.cpp
    ../wallpapercachecodec.h
    ../wallpaperentry.cpp
    ../wallpaperentry.h
    ../wallpaperimagecache.cpp
    ../wallpaperimagecache.h
)

target_link_libraries(tst_wallpaperscanplanner
    PRIVATE
        Qt6::Core
        Qt6::Gui
        Qt6::Test
)

target_include_directories(tst_wallpaperscanplanner PRIVATE ..)
target_compile_options(tst_wallpaperscanplanner PRIVATE -Wall -Wextra -Wpedantic)

add_test(NAME tst_wallpaperscanplanner COMMAND tst_wallpaperscanplanner)
