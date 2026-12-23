cmake_minimum_required(VERSION 3.20)
project(nura-oobe VERSION 1.0.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 Svg)

qt_standard_project_setup(REQUIRES 6.5)

qt_add_executable(nura-oobe
    main.cpp
    oobebackend.h
    oobebackend.cpp
)

qt_add_qml_module(nura-oobe
    URI NuraOobe
    VERSION 1.0
    QML_FILES
        Main.qml
        TouchKeyboard.qml
    RESOURCES
        nura-emblem.svg
)

target_link_libraries(nura-oobe PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Svg
)

install(TARGETS nura-oobe
    RUNTIME DESTINATION libexec/nura-oobe
)
