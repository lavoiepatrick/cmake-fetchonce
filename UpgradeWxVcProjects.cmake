# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# UpgradeWxVcProjects.cmake
# Upgrades wxWidgets 3.0.x VC12 solution and project files for modern MSVC toolsets (v142, v143, v145, etc.)
# Usage:
#   cmake -DSOURCE_DIR=<dir> -DMSVC_TOOLSET_VERSION=<version> -DVC_SUFFIX=<suffix> -DUSE_STATIC_RUNTIME=<ON|OFF> -P UpgradeWxVcProjects.cmake

if(NOT SOURCE_DIR)
    message(FATAL_ERROR "SOURCE_DIR not specified")
endif()

if(NOT MSVC_TOOLSET_VERSION)
    set(MSVC_TOOLSET_VERSION "143")
endif()

if(NOT VC_SUFFIX)
    set(VC_SUFFIX "vc17")
endif()

set(MSW_DIR "${SOURCE_DIR}/build/msw")
if(NOT EXISTS "${MSW_DIR}")
    file(GLOB_RECURSE _found_msw "${SOURCE_DIR}/*/build/msw/wx.dsw" "${SOURCE_DIR}/*/build/msw/wx_vc12.sln")
    if(_found_msw)
        list(GET _found_msw 0 _first_msw)
        get_filename_component(MSW_DIR "${_first_msw}" DIRECTORY)
    else()
        message(FATAL_ERROR "build/msw directory not found at: ${MSW_DIR}")
    endif()
endif()

message(STATUS "[wxWidgets Upgrade]: Upgrading VC12 project files in ${MSW_DIR} to ${VC_SUFFIX} (v${MSVC_TOOLSET_VERSION})...")

file(GLOB VC12_FILES "${MSW_DIR}/*vc12*")
if(NOT VC12_FILES)
    message(WARNING "[wxWidgets Upgrade]: No *vc12* files found in ${MSW_DIR}")
    return()
endif()

foreach(F IN LISTS VC12_FILES)
    get_filename_component(FNAME "${F}" NAME)
    string(REPLACE "vc12" "${VC_SUFFIX}" NEW_FNAME "${FNAME}")
    set(DEST_FILE "${MSW_DIR}/${NEW_FNAME}")

    file(READ "${F}" CONTENT)
    string(REPLACE "vc12" "${VC_SUFFIX}" CONTENT "${CONTENT}")
    string(REPLACE "v120" "v${MSVC_TOOLSET_VERSION}" CONTENT "${CONTENT}")

    if(USE_STATIC_RUNTIME)
        string(REPLACE "MultiThreadedDebugDLL" "MultiThreadedDebug" CONTENT "${CONTENT}")
        string(REPLACE "MultiThreadedDLL" "MultiThreaded" CONTENT "${CONTENT}")
    endif()

    file(WRITE "${DEST_FILE}" "${CONTENT}")
endforeach()

message(STATUS "[wxWidgets Upgrade]: Successfully upgraded project files to ${VC_SUFFIX}")
