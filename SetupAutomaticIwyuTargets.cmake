# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

include(${CMAKE_SOURCE_DIR}/cmake/GetAllTargets.cmake)

#
# Automatically discovers all executable/library targets and creates
# individual IWYU targets for them, plus a global "iwyu" target.
#
# This function should be called ONCE at the end of the root CMakeLists.txt
#
function(setup_automatic_iwyu_targets)
    find_program(IWYU_TOOL_EXE NAMES iwyu_tool iwyu_tool.py)
    find_program(IWYU_EXE include-what-you-use)
    if(NOT IWYU_TOOL_EXE AND NOT IWYU_EXE)
        message(WARNING "include-what-you-use / iwyu_tool not found. 'iwyu' targets will not be created.")
        return()
    endif()

    set(CMAKE_EXPORT_COMPILE_COMMANDS ON PARENT_SCOPE)

    get_all_targets(ALL_TARGETS ${CMAKE_CURRENT_LIST_DIR})

    set(ALL_IWYU_TARGETS_LIST "")
    set(IWYU_DEPS "")
    set(IWYU_MAPPING_ARGS "")
    if(EXISTS "${CMAKE_SOURCE_DIR}/.iwyu.imp")
        set(IWYU_DEPS "${CMAKE_SOURCE_DIR}/.iwyu.imp")
        list(APPEND IWYU_MAPPING_ARGS "-Xiwyu" "--mapping_file=${CMAKE_SOURCE_DIR}/.iwyu.imp")
    endif()

    set(IWYU_EXTRA_CLI_ARGS "")
    if(DEFINED IWYU_EXTRA_ARGS AND NOT "${IWYU_EXTRA_ARGS}" STREQUAL "")
        separate_arguments(IWYU_EXTRA_CLI_ARGS UNIX_COMMAND "${IWYU_EXTRA_ARGS}")
    endif()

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
                set(IWYU_TARGET_NAME "${TARGET}_iwyu")
                set(IWYU_DASH_ARGS "")
                if(IWYU_MAPPING_ARGS OR IWYU_EXTRA_CLI_ARGS)
                    set(IWYU_DASH_ARGS "--" ${IWYU_MAPPING_ARGS} ${IWYU_EXTRA_CLI_ARGS})
                endif()

                if(IWYU_TOOL_EXE)
                    add_custom_target(
                        ${IWYU_TARGET_NAME}
                        COMMAND ${IWYU_TOOL_EXE}
                                -p "${CMAKE_BINARY_DIR}"
                                ${ABS_TARGET_SOURCES}
                                ${IWYU_DASH_ARGS}
                        DEPENDS ${IWYU_DEPS}
                        WORKING_DIRECTORY "${TARGET_SOURCE_DIR}"
                        COMMENT "Running include-what-you-use on target '${TARGET}'..."
                    )
                else()
                    add_custom_target(
                        ${IWYU_TARGET_NAME}
                        COMMAND ${IWYU_EXE}
                                ${IWYU_MAPPING_ARGS}
                                ${IWYU_EXTRA_CLI_ARGS}
                                ${ABS_TARGET_SOURCES}
                        DEPENDS ${IWYU_DEPS}
                        WORKING_DIRECTORY "${TARGET_SOURCE_DIR}"
                        COMMENT "Running include-what-you-use on target '${TARGET}'..."
                    )
                endif()

                list(APPEND ALL_IWYU_TARGETS_LIST ${IWYU_TARGET_NAME})
                message(STATUS "Added IWYU target: '${IWYU_TARGET_NAME}'")
            endif()
        endif()
    endforeach()

    if(ALL_IWYU_TARGETS_LIST)
        add_custom_target(
            iwyu
            COMMENT "Running all IWYU targets..."
            DEPENDS ${ALL_IWYU_TARGETS_LIST}
        )
        message(STATUS "Added global 'iwyu' umbrella target.")
    endif()
endfunction()
