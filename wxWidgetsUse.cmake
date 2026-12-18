# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

#[=======================================================================[
wxWidgetsUse.cmake
Included when include(${wxWidgets_USE_FILE}) is called by legacy projects,
or automatically included by FindwxWidgets.cmake.
#]=======================================================================]
if(wxWidgets_INCLUDE_DIRS)
    include_directories(SYSTEM ${wxWidgets_INCLUDE_DIRS})
endif()

if(wxWidgets_DEFINITIONS)
    foreach(_def IN LISTS wxWidgets_DEFINITIONS)
        string(REGEX REPLACE "^-D" "" _clean_def "${_def}")
        add_compile_definitions(${_clean_def})
    endforeach()
endif()

if(wxWidgets_DEFINITIONS_DEBUG)
    set_property(DIRECTORY APPEND
        PROPERTY COMPILE_DEFINITIONS_DEBUG ${wxWidgets_DEFINITIONS_DEBUG})
endif()

if(wxWidgets_CXX_FLAGS)
    add_compile_options(${wxWidgets_CXX_FLAGS})
endif()

if(wxWidgets_LIBRARIES)
    link_libraries(${wxWidgets_LIBRARIES})
endif()
