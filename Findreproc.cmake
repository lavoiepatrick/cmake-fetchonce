# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT reproc_FIND_VERSION)
    set(reproc_FIND_VERSION "14.2.4")
endif()

set(REPROC_URL "https://github.com/DaanDeMeyer/reproc/archive/refs/tags/v${reproc_FIND_VERSION}.tar.gz")

include(FetchAndPreparePackage)
set(REPROC_EXTRA_ARGS)
if(NOT MSVC)
    list(APPEND REPROC_EXTRA_ARGS EXTRA_CXX_FLAGS "-Wno-changes-meaning")
endif()

fetch_and_prepare_package(reproc ${reproc_FIND_VERSION}
    URL ${REPROC_URL}
    USER_HINT ${reproc_USER_HINT}
    OPTIONS 
        "-DREPROC++=ON"           # Enables reproc++
        "-DREPROC_TEST=OFF"       # Recommended to save time
        "-DREPROC_EXAMPLES=OFF"
        "-DREPROC_WARNINGS_AS_ERRORS=OFF" # Prevent main project flags from breaking build
    ENABLE_LIBRARY_POSTFIX
    POPULATE_ONLY
    ${REPROC_EXTRA_ARGS}
)

if(reproc_FOUND)
    # The C++ config is usually in the sibling folder: ../reproc++
    # We use get_filename_component to jump up from 'lib/cmake/reproc' to 'lib/cmake'
    get_filename_component(REPROC_CMAKE_ROOT "${reproc_DIR}" DIRECTORY)
    
    # We use a 'Global Guard' variable just for this specific inner call
    if(NOT IN_REPROC_WRAPPER_SEARCH)
        message(STATUS "[reproc]: Searching for C++ wrapper (reproc++)")
        set(IN_REPROC_WRAPPER_SEARCH TRUE)
        
        # Now explicitly find reproc++ using that path as a hint
        set(reproc++_DIR "${REPROC_CMAKE_ROOT}/reproc++")
        find_package(reproc++ CONFIG QUIET
            HINTS "${REPROC_CMAKE_ROOT}/reproc++"
            NO_DEFAULT_PATH
        )
        unset(IN_REPROC_WRAPPER_SEARCH)
        if(reproc++_FOUND)
            message(STATUS "[reproc]: Successfully linked C++ wrapper (reproc++)")

            get_target_property(AVAILABLE_CONFIGS reproc++ IMPORTED_CONFIGURATIONS)
            message(STATUS "[reproc]: Reproc++ configurations found: ${AVAILABLE_CONFIGS}")

            get_target_property(DEBUG_LOC reproc++ IMPORTED_LOCATION_DEBUG)
            message(STATUS "[reproc]: Reproc++ Debug location: ${DEBUG_LOC}")

            get_target_property(RELEASE_LOC reproc++ IMPORTED_LOCATION_RELEASE)
            message(STATUS "[reproc]: Reproc++ Release location: ${RELEASE_LOC}")

            get_target_property(RELWITHDEBINFO_LOC reproc++ IMPORTED_LOCATION_RELWITHDEBINFO)
            message(STATUS "[reproc]: Reproc++ RelWithDbgInfo location: ${RELWITHDEBINFO_LOC}")
        else()
            message(WARNING "[reproc]: C++ wrapper not found. Ensure -DREPROC++=ON was used.")
        endif()
    endif()
endif()

message(STATUS "[reproc]: Found reproc version ${reproc_VERSION} at ${reproc_DIR}")

if(MSVC)
    foreach(_target reproc reproc++)
        if(TARGET ${_target})
            get_target_property(_target_rel_loc ${_target} IMPORTED_LOCATION_RELEASE)
            get_target_property(_target_dbg_loc ${_target} IMPORTED_LOCATION_DEBUG)
            if(NOT _target_rel_loc AND _target_dbg_loc)
                set(_target_rel_loc "${_target_dbg_loc}")
            endif()
            if(_target_rel_loc)
                set_target_properties(${_target} PROPERTIES 
                    IMPORTED_LOCATION "${_target_rel_loc}"
                    IMPORTED_LOCATION_MINSIZEREL "${_target_rel_loc}"
                    IMPORTED_LOCATION_RELWITHDEBINFO "${_target_rel_loc}"
                    MAP_IMPORTED_CONFIG_MINSIZEREL "Release;RELEASE;NOSUFFIX"
                    MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release;RELEASE;NOSUFFIX"
                )
            endif()
            if(_target_dbg_loc)
                set_target_properties(${_target} PROPERTIES
                    IMPORTED_LOCATION_DEBUG "${_target_dbg_loc}"
                )
            endif()
        endif()
    endforeach()
endif()
