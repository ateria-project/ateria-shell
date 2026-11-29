qt_add_qml_module(ateria_session
    SHARED
    URI Ateria.Session
    VERSION 1.0
    SOURCES
        sessionmonitor.cpp
        sessionmonitor.h
        lockguardian.cpp
        lockguardian.h
        lockguardstate.h
)

ateria_install_qml_module(ateria_session)

# Detached helper used by LockGuardian when the compositor lock cannot be
# recovered from inside quickshell. It is installed beside the session module
# so LockGuardian can find it through its own library location.
qt_add_executable(ateria_lock_guard
    lockguardmain.cpp
    lockguardstate.h
)

install(TARGETS ateria_lock_guard
    RUNTIME DESTINATION "${ateria_session_install_dir}" COMPONENT ateria-native
)
set_property(TARGET ateria_lock_guard APPEND PROPERTY INSTALL_RPATH "$ORIGIN")
set_target_properties(ateria_lock_guard PROPERTIES OUTPUT_NAME ateria-lock-guard)

target_link_libraries(ateria_session
    PRIVATE
        Qt6::Core
        Qt6::DBus
        Qt6::Qml
        ${CMAKE_DL_LIBS}
)

target_link_libraries(ateria_lock_guard
    PRIVATE
        Qt6::Core
)

target_compile_definitions(ateria_session
    PRIVATE
        QT_NO_CAST_FROM_ASCII
        QT_NO_CAST_TO_ASCII
)

target_compile_definitions(ateria_lock_guard
    PRIVATE
        QT_NO_CAST_FROM_ASCII
        QT_NO_CAST_TO_ASCII
)

target_compile_options(ateria_session PRIVATE -Wall -Wextra -Wpedantic)
target_compile_options(ateria_lock_guard PRIVATE -Wall -Wextra -Wpedantic)
