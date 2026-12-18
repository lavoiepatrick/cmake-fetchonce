# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

set(_FETCHONCE_DIR "${CMAKE_CURRENT_LIST_DIR}")

# This assumes your FindModule supports the toggle
# fetch_and_prepare_package(fmt 10.1.1 URL ... FORCE_REBUILD)

# Force rebuild everything. Run CMake with: cmake -B build -DFORCE_REBUILD_ALL=ON

# fetch_and_prepare_package(Boost 1.83.0 ... PARALLEL)
# cmake -B build -DGLOBAL_PARALLEL_BUILD=ON
# If the environment variable CMAKE_BUILD_PARALLEL_LEVEL is set (e.g., to 8),
# the script will automatically pass that number to the build command.

# Dev mode for a package. Clone the package into a local directory
# fetch_and_prepare_package(fmt 10.1.1 
#    DEVELOP_MODE 
#    LOCAL_SOURCE_DIR "/home/user/libs/fmt-hack"
# )
#
# For header-only libraries, the same can be done with the USER_HINT
# find_package(nlohmann_json REQUIRED USER_HINT "/path/to/my/json/include")

#[[
.cmake-fetchonce-global-cache/
└── fmt/
    └── 10.1.1/
        ├── Windows/
        │   └── x86_64/
        │       ├── MSVC_142/            # VS 2019
        │       │   └── 19.29.30133/
        │       │       ├── MT/          # Static runtime (MultiThreaded)
        │       │       │   ├── Debug/static/
        │       │       │   └── Release/static/
        │       │       └── MD/          # Dynamic runtime (MultiThreadedDLL)
        │       │           ├── Debug/static/
        │       │           └── Release/static/
        │       └── MSVC_143/            # VS 2022
        │           └── 19.34.31937/
        │               ├── MT/
        │               │   └── Release/static/
        │               └── MD/
        │                   └── Release/static/
        └── Linux/
            └── x86_64/
                ├── GNU/
                │   ├── 13.1.0/
                │   │   └── Debug/static/
                │   └── 14.1.0/
                │       └── Debug/static/
                └── Clang/
                    └── 18.1.0/
                        └── Release/shared/
]]

include(CMakeParseArguments)
include(ProcessorCount) # Standard module to detect CPU cores

# Helper function to substitute placeholders in custom commands
function(_substitute_command_placeholders OUTPUT_VAR INPUT_LIST SOURCE_DIR BUILD_DIR INSTALL_DIR CONFIG)
    # First, check if any placeholder would be substituted with an empty value
    # This catches bugs early when someone uses @SOURCE_DIR@ but SOURCE_DIR is ""
    foreach(item IN LISTS INPUT_LIST)
        if(item MATCHES "@SOURCE_DIR@" AND "${SOURCE_DIR}" STREQUAL "")
            message(FATAL_ERROR "Command contains @SOURCE_DIR@ placeholder but SOURCE_DIR is empty. Command: ${item}")
        endif()
        if(item MATCHES "@BUILD_DIR@" AND "${BUILD_DIR}" STREQUAL "")
            message(FATAL_ERROR "Command contains @BUILD_DIR@ placeholder but BUILD_DIR is empty. Command: ${item}")
        endif()
        if(item MATCHES "@INSTALL_DIR@" AND "${INSTALL_DIR}" STREQUAL "")
            message(FATAL_ERROR "Command contains @INSTALL_DIR@ placeholder but INSTALL_DIR is empty. Command: ${item}")
        endif()
        if(item MATCHES "@CONFIG@" AND "${CONFIG}" STREQUAL "")
            message(FATAL_ERROR "Command contains @CONFIG@ placeholder but CONFIG is empty. Command: ${item}")
        endif()
    endforeach()
    
    # Now perform the actual substitution
    set(result_list "")
    foreach(item IN LISTS INPUT_LIST)
        string(REPLACE "@SOURCE_DIR@" "${SOURCE_DIR}" item "${item}")
        string(REPLACE "@BUILD_DIR@" "${BUILD_DIR}" item "${item}")
        string(REPLACE "@INSTALL_DIR@" "${INSTALL_DIR}" item "${item}")
        string(REPLACE "@CONFIG@" "${CONFIG}" item "${item}")
        list(APPEND result_list "${item}")
    endforeach()
    set(${OUTPUT_VAR} "${result_list}" PARENT_SCOPE)
endfunction()

# Helper function to get config-specific command with fallback to generic
# Usage: _get_command_for_config(OUTPUT_VAR "BUILD" "Debug" ARG_BUILD_COMMAND_DEBUG ARG_BUILD_COMMAND)
function(_get_command_for_config OUTPUT_VAR COMMAND_TYPE CONFIG)
    set(options)
    set(oneValueArgs)
    set(multiValueArgs CONFIG_SPECIFIC_CMD GENERIC_CMD)

    cmake_parse_arguments(ARG "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    # First, check if config-specific command is provided
    if(DEFINED ARG_CONFIG_SPECIFIC_CMD AND ARG_CONFIG_SPECIFIC_CMD)
        set(${OUTPUT_VAR} "${ARG_CONFIG_SPECIFIC_CMD}" PARENT_SCOPE)
    # Fall back to generic command
    elseif(DEFINED ARG_GENERIC_CMD)
        set(${OUTPUT_VAR} "${ARG_GENERIC_CMD}" PARENT_SCOPE)
    else()
        # Neither provided, return empty
        set(${OUTPUT_VAR} "" PARENT_SCOPE)
    endif()
endfunction()

macro(_set_env_vars_for_command CMD_TYPE)
    set(_set_env_keys "")
    set(_vars_to_set ${ARG_ENV_VARS})
    if(ARG_${CMD_TYPE}_ENV)
        list(APPEND _vars_to_set ${ARG_${CMD_TYPE}_ENV})
    endif()
    
    foreach(env_pair IN LISTS _vars_to_set)
        if(env_pair MATCHES "^([^=]+)=(.*)$")
            set(key "${CMAKE_MATCH_1}")
            set(val "${CMAKE_MATCH_2}")
            
            list(FIND _set_env_keys "${key}" _key_idx)
            if(_key_idx EQUAL -1)
                list(APPEND _set_env_keys "${key}")
                if(DEFINED ENV{${key}})
                    set(_saved_env_val_${key} "$ENV{${key}}")
                    set(_saved_env_def_${key} TRUE)
                else()
                    set(_saved_env_def_${key} FALSE)
                endif()
            endif()
            
            set(ENV{${key}} "${val}")
        endif()
    endforeach()
endmacro()

macro(_restore_env_vars_for_command)
    foreach(key IN LISTS _set_env_keys)
        if(_saved_env_def_${key})
            set(ENV{${key}} "${_saved_env_val_${key}}")
        else()
            unset(ENV{${key}})
        endif()
    endforeach()
endmacro()

function(fetch_and_prepare_package NAME VERSION)
    # Added PARALLEL to options
    set(options FORCE_REBUILD PARALLEL DEVELOP_MODE ENABLE_LIBRARY_POSTFIX POPULATE_ONLY)
    set(oneValueArgs URL HASH USER_HINT PATCH_FILE LOCAL_SOURCE_DIR)
    set(multiValueArgs 
        COMPONENTS OPTIONS EXTRA_CXX_FLAGS EXTRA_C_FLAGS
        ENV_VARS BOOTSTRAP_ENV CONFIGURE_ENV BUILD_ENV INSTALL_ENV
        # Generic commands (used if config-specific not provided)
        BOOTSTRAP_COMMAND CONFIGURE_COMMAND BUILD_COMMAND INSTALL_COMMAND
        # Config-specific commands for Debug
        BOOTSTRAP_COMMAND_DEBUG CONFIGURE_COMMAND_DEBUG BUILD_COMMAND_DEBUG INSTALL_COMMAND_DEBUG
        # Config-specific commands for Release
        BOOTSTRAP_COMMAND_RELEASE CONFIGURE_COMMAND_RELEASE BUILD_COMMAND_RELEASE INSTALL_COMMAND_RELEASE
        # Config-specific commands for RelWithDebInfo
        BOOTSTRAP_COMMAND_RELWITHDEBINFO CONFIGURE_COMMAND_RELWITHDEBINFO BUILD_COMMAND_RELWITHDEBINFO INSTALL_COMMAND_RELWITHDEBINFO
        # Config-specific commands for MinSizeRel
        BOOTSTRAP_COMMAND_MINSIZEREL CONFIGURE_COMMAND_MINSIZEREL BUILD_COMMAND_MINSIZEREL INSTALL_COMMAND_MINSIZEREL
    )
    cmake_parse_arguments(ARG "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

	# --- Developer Mode Logic ---
    if(ARG_DEVELOP_MODE OR ${NAME}_DEVELOP_MODE)
        if(NOT ARG_LOCAL_SOURCE_DIR)
            message(FATAL_ERROR "[${NAME}]: DEVELOP_MODE requires LOCAL_SOURCE_DIR")
        endif()

        message(STATUS "[${NAME}]: DEVELOPER MODE ACTIVE. Using incremental builds from: ${ARG_LOCAL_SOURCE_DIR}")
        
        # We use a local-to-project binary directory instead of the global cache
        set(DEV_BINARY_DIR "${CMAKE_BINARY_DIR}/_deps/${NAME}-dev-build")
        set(DEV_INSTALL_DIR "${CMAKE_BINARY_DIR}/_deps/${NAME}-dev-install")

        # CONFIGURE (Standard)
        _set_env_vars_for_command(CONFIGURE)
        execute_process(
            COMMAND ${CMAKE_COMMAND} -S ${ARG_LOCAL_SOURCE_DIR} -B ${DEV_BINARY_DIR}
                    -DCMAKE_INSTALL_PREFIX=${DEV_INSTALL_DIR}
                    -DCMAKE_BUILD_TYPE=${CMAKE_BUILD_TYPE}
                    -DCMAKE_MODULE_PATH=${CMAKE_MODULE_PATH}
                    ${ARG_OPTIONS}
            COMMAND_ECHO STDOUT
            RESULT_VARIABLE res
        )
        _restore_env_vars_for_command()

        # BUILD & INSTALL (Incremental)
        # We do NOT wipe the folder here, so the compiler only rebuilds your changed files.
        _set_env_vars_for_command(BUILD)
        execute_process(
            COMMAND ${CMAKE_COMMAND} --build ${DEV_BINARY_DIR} --target install ${PARALLEL_FLAG}
            COMMAND_ECHO STDOUT
            RESULT_VARIABLE res
        )
        _restore_env_vars_for_command()

        # Force CMake to find this local "hacked" version
        find_package(${NAME} ${VERSION} CONFIG REQUIRED PATHS ${DEV_INSTALL_DIR} NO_DEFAULT_PATH)
        if(${NAME}_FOUND AND MSVC AND ARG_ENABLE_LIBRARY_POSTFIX)
            set(CMAKE_MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release)
            set(CMAKE_MAP_IMPORTED_CONFIG_MINSIZEREL Release)
            set_target_properties(${NAME} PROPERTIES 
                MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release"
                MAP_IMPORTED_CONFIG_MINSIZEREL "Release")
        endif()
        return() # Exit function early; skip global cache logic
    endif()
    
	# Setup paths
    if(NOT GLOBAL_DEPS_CACHE)
        if(WIN32)
            set(GLOBAL_DEPS_CACHE "$ENV{USERPROFILE}/.cmake-fetchonce-global-cache" CACHE PATH "Global binary cache")
        else()
            set(GLOBAL_DEPS_CACHE "$ENV{HOME}/.cmake-fetchonce-global-cache" CACHE PATH "Global binary cache")
        endif()
    endif()
    message(STATUS "[${NAME}]: Global cache = ${GLOBAL_DEPS_CACHE}")

    # --- Determine Parallel Jobs ---
    set(PARALLEL_FLAG "")
    if(ARG_PARALLEL OR GLOBAL_PARALLEL_BUILD)
        # If no specific number is provided, CMake 3.12+ --parallel 
        # uses the number of logical cores by default.
        set(PARALLEL_FLAG "--parallel")
        
        # If you want to be explicit or limit CPU usage:
        if(DEFINED ENV{CMAKE_BUILD_PARALLEL_LEVEL})
            set(PARALLEL_FLAG "--parallel" "$ENV{CMAKE_BUILD_PARALLEL_LEVEL}")
        elseif(GLOBAL_JOBS_COUNT)
            set(PARALLEL_FLAG "--parallel" "${GLOBAL_JOBS_COUNT}")
        endif()
    endif()

	# --- User Hint Check ---
    if(ARG_USER_HINT AND NOT ARG_FORCE_REBUILD)
        find_package(${NAME} ${VERSION} CONFIG QUIET
			COMPONENTS ${ARG_COMPONENTS}
			PATHS ${ARG_USER_HINT}
			NO_DEFAULT_PATH)
        if(${NAME}_FOUND AND MSVC AND ARG_ENABLE_LIBRARY_POSTFIX)
            set(CMAKE_MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release)
            set(CMAKE_MAP_IMPORTED_CONFIG_MINSIZEREL Release)
            set_target_properties(${NAME} PROPERTIES 
                MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release"
                MAP_IMPORTED_CONFIG_MINSIZEREL "Release")
        endif()
        message(STATUS "[${NAME}]: User hint provided. ${NAME}_FOUND = ${${NAME}_FOUND}")
    endif()

    # --- Variant & Path Detection ---
    if(BUILD_SHARED_LIBS)
        set(LIB_TYPE "shared")
    else()
        set(LIB_TYPE "static")
    endif()
    
    if(MSVC)
        if(ARG_ENABLE_LIBRARY_POSTFIX)
            if(BUILD_SHARED_LIBS)
                set(STATIC_POSTFIX "")
            else()
                set(STATIC_POSTFIX "-s")
            endif()
            if(NOT CMAKE_MSVC_RUNTIME_LIBRARY OR CMAKE_MSVC_RUNTIME_LIBRARY MATCHES "DLL")
                set(RUNTIME_POSTFIX "")
            else()
                set(RUNTIME_POSTFIX "-mt")
            endif()
            set(CMAKE_DEBUG_POSTFIX "${STATIC_POSTFIX}${RUNTIME_POSTFIX}d")
            set(CMAKE_RELEASE_POSTFIX "${STATIC_POSTFIX}${RUNTIME_POSTFIX}")
            set(CMAKE_MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release)
            set(CMAKE_MAP_IMPORTED_CONFIG_MINSIZEREL Release)
        endif()

        set(COMP_ID "MSVC_${MSVC_TOOLSET_VERSION}")
        
        # Extract runtime library type for variant path
        # CMAKE_MSVC_RUNTIME_LIBRARY can be: MultiThreaded, MultiThreadedDLL, MultiThreadedDebug, MultiThreadedDebugDLL
        if(CMAKE_MSVC_RUNTIME_LIBRARY)
            if(CMAKE_MSVC_RUNTIME_LIBRARY MATCHES "DLL")
                set(RUNTIME_TYPE "MD")  # Dynamic runtime
            else()
                set(RUNTIME_TYPE "MT")  # Static runtime
            endif()
        else()
            # Default to MD if not specified
            set(RUNTIME_TYPE "MD")
        endif()
    else()
        set(COMP_ID "${CMAKE_CXX_COMPILER_ID}")
        set(RUNTIME_TYPE "")  # Not applicable on non-Windows
    endif()

    set(PATCH_HASH "")
    if(NOT ARG_PATCH_FILE)
        if(EXISTS "${_FETCHONCE_DIR}/patches/${NAME}.${VERSION}.patch")
            set(ARG_PATCH_FILE "${_FETCHONCE_DIR}/patches/${NAME}.${VERSION}.patch")
            message( STATUS "[${NAME}]: Using patch file for version: ${ARG_PATCH_FILE}")
        elseif(EXISTS "${_FETCHONCE_DIR}/patches/${NAME}.patch")
            set(ARG_PATCH_FILE "${_FETCHONCE_DIR}/patches/${NAME}.patch")
            message( STATUS "[${NAME}]: Using generic patch file: ${ARG_PATCH_FILE}")
        endif()
    endif()
    if(EXISTS "${ARG_PATCH_FILE}")
        file(MD5 ${ARG_PATCH_FILE} MD5_SUM)
        set(PATCH_HASH "-${MD5_SUM}")
    endif()

    set(INSTALL_BASE_DIR "${GLOBAL_DEPS_CACHE}/${NAME}/${VERSION}${PATCH_HASH}")

    if(NOT MSVC)
        set(CONFIGS_TO_BUILD ${CMAKE_BUILD_TYPE})
        if(NOT CONFIGS_TO_BUILD)
            set(CONFIGS_TO_BUILD "Debug")
        endif()
    else()
        set(CONFIGS_TO_BUILD Debug Release)
    endif()

    # Build variant directory path
    # On Windows with MSVC: includes runtime type (MT/MD)
    # Example: Windows/x86_64/MSVC_143/19.34.31937/MT/Debug/static
    if(MSVC)
        set(VARIANT_DIR "${CMAKE_SYSTEM_NAME}/${CMAKE_SYSTEM_PROCESSOR}/${COMP_ID}/${CMAKE_CXX_COMPILER_VERSION}/${RUNTIME_TYPE}/${LIB_TYPE}")
    else()
        set(VARIANT_DIR "${CMAKE_SYSTEM_NAME}/${CMAKE_SYSTEM_PROCESSOR}/${COMP_ID}/${CMAKE_CXX_COMPILER_VERSION}/${LIB_TYPE}")
    endif()
    
    # --- Cache Logic ---
    if(ARG_FORCE_REBUILD OR FORCE_REBUILD_ALL)
        foreach(CONFIG ${CONFIGS_TO_BUILD})
            #set(INSTALL_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/${CONFIG}")
            set(INSTALL_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/install")
            file(REMOVE_RECURSE "${INSTALL_DIR}")
            unset(INSTALL_DIR)
        endforeach()
    endif()

    set(ALL_FOUND TRUE)
    message(STATUS "[${NAME}]: Configs to build = ${CONFIGS_TO_BUILD}")
    foreach(CONFIG ${CONFIGS_TO_BUILD})
        #set(INSTALL_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/${CONFIG}")
        set(INSTALL_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/install")
        message(STATUS "[${NAME}]: Using install dir: ${INSTALL_DIR}")

        if(NOT ${NAME}_FOUND AND EXISTS "${INSTALL_DIR}")
            if(EXISTS "${INSTALL_DIR}/.success")
                set(${NAME}_ROOT ${INSTALL_DIR} CACHE PATH "" FORCE)
                set(${NAME}_DIR "${INSTALL_DIR}/lib/cmake/${NAME}" CACHE PATH "" FORCE)
                set(${NAME}_NO_SYSTEM_PATHS ON)
                find_package(${NAME} ${VERSION} CONFIG QUIET
                    COMPONENTS ${ARG_COMPONENTS}
                    PATHS ${INSTALL_DIR}
                    NO_DEFAULT_PATH)
                if(${NAME}_FOUND AND MSVC AND ARG_ENABLE_LIBRARY_POSTFIX)
                    set(CMAKE_MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release)
                    set(CMAKE_MAP_IMPORTED_CONFIG_MINSIZEREL Release)
                    set_target_properties(${NAME} PROPERTIES 
                        MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release"
                        MAP_IMPORTED_CONFIG_MINSIZEREL "Release")
                endif()
                message(STATUS "[${NAME}]: Found cache at ${INSTALL_DIR}. ${NAME}_FOUND = ${${NAME}_FOUND}")
            else()
                message(STATUS "[${NAME}]: Found incomplete cache at ${INSTALL_DIR}. Cleaning up...")
                file(REMOVE_RECURSE "${INSTALL_DIR}")
            endif()
        endif()

        # --- System Check (Skip if forcing rebuild) ---
        if(NOT ${NAME}_FOUND AND NOT ARG_FORCE_REBUILD)
            find_package(${NAME} ${VERSION} CONFIG QUIET COMPONENTS ${ARG_COMPONENTS})
            if(${NAME}_FOUND AND MSVC AND ARG_ENABLE_LIBRARY_POSTFIX)
                set(CMAKE_MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release)
                set(CMAKE_MAP_IMPORTED_CONFIG_MINSIZEREL Release)
                set_target_properties(${NAME} PROPERTIES 
                    MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release"
                    MAP_IMPORTED_CONFIG_MINSIZEREL "Release")
            endif()
            message(STATUS "[${NAME}]: System search. ${NAME}_FOUND = ${${NAME}_FOUND}")

            if(NOT ${NAME}_FOUND)
                set(ALL_FOUND FALSE)
            endif()
        endif()

        unset(INSTALL_DIR)
    endforeach()
    if(NOT ALL_FOUND)
        unset(${NAME}_FOUND)
    endif()
    
    # --- Build and Cache Phase ---
    if(NOT ${NAME}_FOUND)
        message(STATUS "[${NAME}]: Building for variant: ${VARIANT_DIR}")
        
        # --- FetchContent Logic ---
		include(FetchContent)
		set(PATCH_CMD "")
        if(EXISTS "${ARG_PATCH_FILE}")
            set(PATCH_CMD PATCH_COMMAND git apply "${ARG_PATCH_FILE}")
        endif()
        
        set(SOURCE_DIR "${INSTALL_BASE_DIR}/src")
        message(STATUS "[${NAME}]: Fetching package into: ${INSTALL_BASE_DIR}/src url: ${ARG_URL} hash: ${ARG_HASH}")
        FetchContent_Declare(${NAME}_internal
			URL ${ARG_URL}
			URL_HASH ${ARG_HASH}
            DOWNLOAD_EXTRACT_TIMESTAMP TRUE
            SOURCE_DIR "${SOURCE_DIR}"
            DOWNLOAD_DIR "${INSTALL_BASE_DIR}/download"
            BINARY_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/build"
			${PATCH_CMD})
        if(ARG_POPULATE_ONLY)
            message(STATUS "[${NAME}]: Populating package as: ${NAME}_internal")
            if(POLICY CMP0169)
                cmake_policy(SET CMP0169 OLD)
            endif()
            FetchContent_Populate(${NAME}_internal)
        else()
            message(STATUS "[${NAME}]: Make package available as: ${NAME}_internal")
            FetchContent_MakeAvailable(${NAME}_internal)
        endif()
        string(TOLOWER "${NAME}" NAME_LC)
        message(STATUS "[${NAME}]: FetchContent source = ${${NAME_LC}_internal_SOURCE_DIR}")
        message(STATUS "[${NAME}]: FetchContent binary = ${${NAME_LC}_internal_BINARY_DIR}")

        # --- BOOTSTRAP (NEW) ---
        # Run bootstrap command if specified (e.g., bootstrap.sh for Boost)
        if(ARG_BOOTSTRAP_COMMAND)
            message(STATUS "[${NAME}]: Running bootstrap command...")

            foreach(CONFIG ${CONFIGS_TO_BUILD})
                string(TOUPPER "${CONFIG}" UPPER_CONFIG)
                _get_command_for_config(BOOTSTRAP_CMD "BOOTSTRAP" $CONFIG
                    CONFIG_SPECIFIC_CMD ${ARG_BOOTSTRAP_COMMAND_${UPPER_CONFIG}}
                    GENERIC_CMD ${ARG_BOOTSTRAP_COMMAND})
                _substitute_command_placeholders(BOOTSTRAP_CMD "${BOOTSTRAP_CMD}" 
                    "${SOURCE_DIR}" "" "" "")
                _set_env_vars_for_command(BOOTSTRAP)
                execute_process(
                    COMMAND ${BOOTSTRAP_CMD}
                    WORKING_DIRECTORY ${SOURCE_DIR}
                    COMMAND_ECHO STDOUT
                    RESULT_VARIABLE bootstrap_res
                    OUTPUT_VARIABLE bootstrap_log
                    ERROR_VARIABLE bootstrap_log
                )
                _restore_env_vars_for_command()
            
                if(NOT bootstrap_res EQUAL 0)
                    message(FATAL_ERROR "[${NAME}]: Bootstrap failed. Log:\n${bootstrap_log}")
                endif()
            endforeach()
        endif()

        # --- CONFIGURE ---
        set(ARG_MSVC_RUNTIME_LIB "")
        if(CMAKE_MSVC_RUNTIME_LIBRARY)
            set(ARG_MSVC_RUNTIME_LIB "-DCMAKE_MSVC_RUNTIME_LIBRARY=${CMAKE_MSVC_RUNTIME_LIBRARY}")
        endif()

        foreach(CONFIG ${CONFIGS_TO_BUILD})
            #set(INSTALL_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/${CONFIG}")
            #set(BUILD_DIR "${INSTALL_BASE_DIR}/${CONFIG}")
            set(INSTALL_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/install")
            #set(BUILD_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/${CONFIG}")
            set(BUILD_DIR "${INSTALL_BASE_DIR}/${VARIANT_DIR}/build")

            string(TOUPPER "${CONFIG}" UPPER_CONFIG)
            _get_command_for_config(CONFIGURE_CMD "CONFIGURE" $CONFIG
                CONFIG_SPECIFIC_CMD ${ARG_CONFIGURE_COMMAND_${UPPER_CONFIG}}
                GENERIC_CMD ${ARG_CONFIGURE_COMMAND})

            if(DEFINED CONFIGURE_CMD AND NOT "${CONFIGURE_CMD}" STREQUAL "")
                # Use custom configure command if provided
                if(CONFIGURE_CMD STREQUAL "NONE")
                    # Empty string means skip configure step
                    message(STATUS "[${NAME}]: Skipping configure step (empty CONFIGURE_COMMAND)")
                    set(config_res 0)
                else()
                    message(STATUS "[${NAME}]: Running custom configure command...")
                    _substitute_command_placeholders(CONFIGURE_CMD "${CONFIGURE_CMD}"
                        "${SOURCE_DIR}" "${BUILD_DIR}" "${INSTALL_DIR}" "${CONFIG}")
                    message(STATUS "[${NAME}]: Configuring with CMake... ${CONFIGURE_CMD} ${SOURCE_DIR}")
                    _set_env_vars_for_command(CONFIGURE)
                    execute_process(
                        COMMAND ${CONFIGURE_CMD}
                        WORKING_DIRECTORY ${SOURCE_DIR}
                        COMMAND_ECHO STDOUT
                        RESULT_VARIABLE config_res
                        OUTPUT_VARIABLE build_log
                        ERROR_VARIABLE build_log
                    )
                    _restore_env_vars_for_command()
                endif()
            else()
                if(MSVC)
                    set(NO_WERROR_FLAG "/WX-")
                else()
                    set(NO_WERROR_FLAG "-Wno-error")
                endif()

                set(EXTRA_CXX_FLAGS_CMD "-DCMAKE_CXX_FLAGS=${NO_WERROR_FLAG}")
                if(ARG_EXTRA_CXX_FLAGS)
                    list(JOIN ARG_EXTRA_CXX_FLAGS " " EXTRA_CXX_FLAGS_STR)
                    set(EXTRA_CXX_FLAGS_CMD "-DCMAKE_CXX_FLAGS=${EXTRA_CXX_FLAGS_STR} ${NO_WERROR_FLAG}")
                endif()
                
                set(EXTRA_C_FLAGS_CMD "-DCMAKE_C_FLAGS=${NO_WERROR_FLAG}")
                if(ARG_EXTRA_C_FLAGS)
                    list(JOIN ARG_EXTRA_C_FLAGS " " EXTRA_C_FLAGS_STR)
                    set(EXTRA_C_FLAGS_CMD "-DCMAKE_C_FLAGS=${EXTRA_C_FLAGS_STR} ${NO_WERROR_FLAG}")
                endif()

                message(STATUS "[${NAME}]: Configuring with CMake... ${CMAKE_REQUIRED_FLAGS}")
                _set_env_vars_for_command(CONFIGURE)
                execute_process(
                    COMMAND ${CMAKE_COMMAND} -S ${SOURCE_DIR}
                            -B ${BUILD_DIR}
                            ${ARG_MSVC_RUNTIME_LIB}
                            "-DCMAKE_REQUIRED_FLAGS=${CMAKE_REQUIRED_FLAGS}"
                            ${EXTRA_CXX_FLAGS_CMD}
                            ${EXTRA_C_FLAGS_CMD}
                            -DCMAKE_C_COMPILER=${CMAKE_C_COMPILER}
                            -DCMAKE_CXX_COMPILER=${CMAKE_CXX_COMPILER}
                            -DCMAKE_CXX_STANDARD=${CMAKE_CXX_STANDARD}
                            -DCMAKE_CXX_STANDARD_REQUIRED=${CMAKE_CXX_STANDARD_REQUIRED}
                            -DCMAKE_CXX_EXTENSIONS=${CMAKE_CXX_EXTENSIONS}
                            -DCMAKE_INSTALL_PREFIX=${INSTALL_DIR}
                            -DCMAKE_BUILD_TYPE=${CONFIG}
                            -DCMAKE_MODULE_PATH=${CMAKE_MODULE_PATH}
                            -DBUILD_SHARED_LIBS=${BUILD_SHARED_LIBS}
                            -DCMAKE_DEBUG_POSTFIX=${CMAKE_DEBUG_POSTFIX}
                            -DCMAKE_RELEASE_POSTFIX=${CMAKE_RELEASE_POSTFIX}
                            -DCMAKE_EXPORT_COMPILE_COMMANDS:BOOL=ON
                            ${ARG_OPTIONS}
                    COMMAND_ECHO STDOUT
                    RESULT_VARIABLE config_res
                    OUTPUT_VARIABLE build_log
                    ERROR_VARIABLE build_log
                )
                _restore_env_vars_for_command()
            endif()

            if(NOT config_res EQUAL 0)
                message(FATAL_ERROR "[${NAME}]: Configure failed. Log:\n${build_log}")
            endif()

            # BUILD & INSTALL STEPS
            set(build_res 0)
            
            # BUILD STEP
            _get_command_for_config(BUILD_CMD "BUILD" $CONFIG
                CONFIG_SPECIFIC_CMD ${ARG_BUILD_COMMAND_${UPPER_CONFIG}}
                GENERIC_CMD ${ARG_BUILD_COMMAND})
            if(DEFINED BUILD_CMD AND NOT "${BUILD_CMD}" STREQUAL "")
                if(BUILD_CMD STREQUAL "NONE")
                    # Empty string means skip build step
                    message(STATUS "[${NAME}]: Skipping build step (empty BUILD_COMMAND)")
                else()
                    message(STATUS "[${NAME}]: Running custom build command...")
                    _substitute_command_placeholders(BUILD_CMD "${BUILD_CMD}"
                        "${SOURCE_DIR}" "${BUILD_DIR}" "${INSTALL_DIR}" "${CONFIG}")
                    message(STATUS "[${NAME}]: ${BUILD_CMD}")
                    _set_env_vars_for_command(BUILD)
                    execute_process(
                        COMMAND ${BUILD_CMD}
                        WORKING_DIRECTORY ${SOURCE_DIR}
                        COMMAND_ECHO STDOUT
                        RESULT_VARIABLE build_res
                        OUTPUT_VARIABLE build_log
                        ERROR_VARIABLE build_log
                    )
                    _restore_env_vars_for_command()
                endif()
            else()
                # Default: CMake build
                message(STATUS "[${NAME}]: Building with CMake (Parallel: ${PARALLEL_FLAG})... ")
                _set_env_vars_for_command(BUILD)
                execute_process(
                    COMMAND ${CMAKE_COMMAND} --build ${BUILD_DIR}
                            ${PARALLEL_FLAG}
                            --config ${CONFIG}
                    COMMAND_ECHO STDOUT
                    RESULT_VARIABLE build_res
                    OUTPUT_VARIABLE build_log
                    ERROR_VARIABLE build_log
                )
                _restore_env_vars_for_command()
            endif()

            if(NOT build_res EQUAL 0)
                #file(REMOVE_RECURSE "${INSTALL_DIR}")
                message(FATAL_ERROR "[${NAME}]: Build failed. Error: ${build_res}. Log:\n${build_log}")
            endif()

            # INSTALL STEP
            _get_command_for_config(INSTALL_CMD "INSTALL" $CONFIG
                CONFIG_SPECIFIC_CMD ${ARG_INSTALL_COMMAND_${UPPER_CONFIG}}
                GENERIC_CMD ${ARG_INSTALL_COMMAND})
            if(DEFINED INSTALL_CMD AND NOT "${INSTALL_CMD}" STREQUAL "")
                if(INSTALL_CMD STREQUAL "NONE")
                    # Empty string means skip install step
                    message(STATUS "[${NAME}]: Skipping install step (empty INSTALL_COMMAND)")
                    set(install_res 0)
                else()
                    message(STATUS "[${NAME}]: Running custom install command...")
                    _substitute_command_placeholders(INSTALL_CMD "${INSTALL_CMD}"
                        "${SOURCE_DIR}" "${BUILD_DIR}" "${INSTALL_DIR}" "${CONFIG}")
                    _set_env_vars_for_command(INSTALL)
                    execute_process(
                        COMMAND ${INSTALL_CMD}
                        WORKING_DIRECTORY ${SOURCE_DIR}
                        COMMAND_ECHO STDOUT
                        RESULT_VARIABLE install_res
                        OUTPUT_VARIABLE build_log
                        ERROR_VARIABLE build_log
                    )
                    _restore_env_vars_for_command()
                endif()
            else()
                # Default: CMake install
                message(STATUS "[${NAME}]: Installing with CMake...")
                _set_env_vars_for_command(INSTALL)
                execute_process(
                    COMMAND ${CMAKE_COMMAND} --build ${BUILD_DIR}
                            --target install
                            --config ${CONFIG}
                    COMMAND_ECHO STDOUT
                    RESULT_VARIABLE install_res
                    OUTPUT_VARIABLE build_log
                    ERROR_VARIABLE build_log
                )
                _restore_env_vars_for_command()
            endif()

            if(NOT install_res EQUAL 0)
                #file(REMOVE_RECURSE "${INSTALL_DIR}")
                message(FATAL_ERROR "[${NAME}]: Install failed. Log:\n${build_log}")
            endif()

            if(build_res EQUAL 0)
                file(WRITE "${INSTALL_DIR}/.success" "Built with ${COMP_ID} ${CMAKE_CXX_COMPILER_VERSION}")

                set(${NAME}_ROOT ${INSTALL_DIR} CACHE PATH "" FORCE)
                set(${NAME}_NO_SYSTEM_PATHS ON)
                find_package(${NAME} ${VERSION} CONFIG REQUIRED
                    COMPONENTS ${ARG_COMPONENTS}
                    PATHS ${INSTALL_DIR}
                    NO_DEFAULT_PATH)
                if(${NAME}_FOUND AND MSVC AND ARG_ENABLE_LIBRARY_POSTFIX)
                    set(CMAKE_MAP_IMPORTED_CONFIG_RELWITHDEBINFO Release)
                    set(CMAKE_MAP_IMPORTED_CONFIG_MINSIZEREL Release)
                    set_target_properties(${NAME} PROPERTIES 
                        MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release"
                        MAP_IMPORTED_CONFIG_MINSIZEREL "Release")
                endif()

                message(STATUS "[${NAME}]: Successfully cached in ${INSTALL_DIR}. ${NAME}_FOUND = ${${NAME}_FOUND}")
            else()
                #file(REMOVE_RECURSE "${INSTALL_DIR}")
                message(FATAL_ERROR "Build failed for ${NAME}. Log:\n${build_log}")
            endif()

            unset(INSTALL_DIR)
        endforeach()
    endif()

    message(STATUS "[${NAME}]: ${NAME}_FOUND = ${${NAME}_FOUND}")
    if(${NAME}_FOUND)
        if( NOT ${NAME}_INCLUDE_DIRS )
            set( ${NAME}_INCLUDE_DIRS ${${NAME}_DIR}/include )
        endif( )

        message(STATUS "[${NAME}]: ${NAME}_DIR = ${${NAME}_DIR}")
        message(STATUS "[${NAME}]: ${NAME}_VERSION = ${${NAME}_VERSION}")
        message(STATUS "[${NAME}]: ${NAME}_INCLUDE_DIRS = ${${NAME}_INCLUDE_DIRS}")
        set(${NAME}_FOUND ${${NAME}_FOUND} PARENT_SCOPE)
        set(${NAME}_DIR ${${NAME}_DIR} PARENT_SCOPE)
        set(${NAME}_VERSION ${${NAME}_VERSION} PARENT_SCOPE)
        set(${NAME}_INCLUDE_DIRS ${${NAME}_INCLUDE_DIRS} PARENT_SCOPE)

        include_directories(SYSTEM ${${NAME}_INCLUDE_DIRS})
        if(TARGET ${NAME})
            set_target_properties(${NAME} PROPERTIES SYSTEM TRUE)
        endif()
        if(MSVC)
            if(TARGET ${NAME})
                get_target_property(_target_rel_loc ${NAME} IMPORTED_LOCATION_RELEASE)
                get_target_property(_target_dbg_loc ${NAME} IMPORTED_LOCATION_DEBUG)
                if(NOT _target_rel_loc AND _target_dbg_loc)
                    set(_target_rel_loc "${_target_dbg_loc}")
                endif()
                if(_target_rel_loc)
                    set_target_properties(${NAME} PROPERTIES 
                        IMPORTED_LOCATION "${_target_rel_loc}"
                        IMPORTED_LOCATION_MINSIZEREL "${_target_rel_loc}"
                        IMPORTED_LOCATION_RELWITHDEBINFO "${_target_rel_loc}"
                    )
                endif()
            endif()
            if(ARG_ENABLE_LIBRARY_POSTFIX)
                set(CMAKE_MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release;RELEASE" PARENT_SCOPE)
                set(CMAKE_MAP_IMPORTED_CONFIG_MINSIZEREL "Release;RELEASE" PARENT_SCOPE)
                if(TARGET ${NAME})
                    set_target_properties(${NAME} PROPERTIES 
                        MAP_IMPORTED_CONFIG_RELWITHDEBINFO "Release;RELEASE;NOSUFFIX"
                        MAP_IMPORTED_CONFIG_MINSIZEREL "Release;RELEASE;NOSUFFIX")
                endif()
            endif()
        endif()
    endif()
endfunction()
