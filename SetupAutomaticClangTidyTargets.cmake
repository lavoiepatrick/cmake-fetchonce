# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

include(${CMAKE_CURRENT_LIST_DIR}/GetAllTargets.cmake)

#
# Automatically discovers all executable/library targets and creates
# individual tidy targets for them, plus a global "tidy" target.
#
# This function should be called ONCE at the end of the root CMakeLists.txt
#
function(setup_automatic_clang_tidy_targets)
    # 1. Find clang-tidy
    find_program(CLANG_TIDY_EXE clang-tidy)
    if(NOT CLANG_TIDY_EXE)
        message(WARNING "clang-tidy executable not found. 'tidy' targets will not be created.")
        return()
    endif()

    # 2. This is required for clang-tidy to find headers, etc.
    set(CMAKE_EXPORT_COMPILE_COMMANDS ON PARENT_SCOPE)

    # 3. Get a list of all targets defined so far
    #get_property(ALL_TARGETS GLOBAL PROPERTY TARGETS)
    get_all_targets(ALL_TARGETS ${CMAKE_CURRENT_LIST_DIR})
    message("ALL_TARGETS = ${ALL_TARGETS}")

    set(ALL_TIDY_TARGETS_LIST "") # This will hold all our new tidy targets

    set(CLANG_TIDY_DEPS "")
    if(EXISTS "${CMAKE_SOURCE_DIR}/.clang-tidy")
        set(CLANG_TIDY_DEPS "${CMAKE_SOURCE_DIR}/.clang-tidy")
    endif()

    # 4. Loop over every target
    foreach(TARGET ${ALL_TARGETS})
        get_target_property(TARGET_TYPE ${TARGET} TYPE)
        if(NOT TARGET_TYPE MATCHES "^(EXECUTABLE|STATIC_LIBRARY|SHARED_LIBRARY|MODULE_LIBRARY)$")
            continue()
        endif()

        get_target_property(TARGET_SOURCES ${TARGET} SOURCES)
        get_target_property(TARGET_SOURCE_DIR ${TARGET} SOURCE_DIR)

        if(TARGET_SOURCES)
            set(ABS_TARGET_SOURCES "")
            foreach(SRC_FILE IN LISTS TARGET_SOURCES)
                if(SRC_FILE MATCHES "^\\$<")
                    continue()
                endif()
                if(NOT IS_ABSOLUTE "${SRC_FILE}")
                    set(ABS_SRC "${TARGET_SOURCE_DIR}/${SRC_FILE}")
                else()
                    set(ABS_SRC "${SRC_FILE}")
                endif()
                if(ABS_SRC MATCHES "\\.(cpp|cxx|cc|c)$" AND EXISTS "${ABS_SRC}")
                    list(APPEND ABS_TARGET_SOURCES "${ABS_SRC}")
                endif()
            endforeach()

            if(ABS_TARGET_SOURCES)
                set(TIDY_TARGET_NAME "${TARGET}_tidy")

                add_custom_target(
                    ${TIDY_TARGET_NAME}
                    COMMAND ${CLANG_TIDY_EXE}
                            -p "${CMAKE_BINARY_DIR}"
                            --extra-arg=-Wno-unknown-warning-option
                            --extra-arg=-Qunused-arguments
                            --extra-arg=-D__ibmxl__
                            ${ABS_TARGET_SOURCES}
                    DEPENDS ${CLANG_TIDY_DEPS}
                    WORKING_DIRECTORY "${TARGET_SOURCE_DIR}"
                    COMMENT "Running clang-tidy on target '${TARGET}'..."
                )

                list(APPEND ALL_TIDY_TARGETS_LIST ${TIDY_TARGET_NAME})
                message(STATUS "Added clang-tidy target: '${TIDY_TARGET_NAME}'")
            endif()
        endif()
    endforeach()

    # 5. Create the final "run-all" target
    if(ALL_TIDY_TARGETS_LIST)
        add_custom_target(
            tidy
            COMMENT "Running all clang-tidy targets..."
            DEPENDS ${ALL_TIDY_TARGETS_LIST}
        )
        message(STATUS "Added global 'tidy' umbrella target.")
    endif()
endfunction()
