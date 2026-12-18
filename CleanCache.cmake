# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# Usage: cmake -P CleanCache.cmake [-DPACKAGE=name] [-DVERSION=ver] [-DCOMPILER=id] [-DDRY_RUN=ON]
#
# cmake -P cmake-fetchonce/CleanCache.cmake
# cmake -DPACKAGE=boost -P cmake-fetchonce/CleanCache.cmake
# cmake -DPACKAGE=fmt -DVERSION=9.1.0 -P cmake-fetchonce/CleanCache.cmake
# cmake -DPACKAGE=fmt -DDRY_RUN=ON -P cmake-fetchonce/CleanCache.cmake

# Setup the Cache Root (Mirroring fetch_and_prepare_package logic)
if(NOT GLOBAL_DEPS_CACHE)
    if(WIN32)
        set(GLOBAL_DEPS_CACHE "$ENV{USERPROFILE}/.cmake-fetchonce-global-cache")
    else()
        set(GLOBAL_DEPS_CACHE "$ENV{HOME}/.cmake-fetchonce-global-cache")
    endif()
endif()

message(STATUS "--- Global Cache Manager ---")
message(STATUS "Cache Location: ${GLOBAL_DEPS_CACHE}")

# Argument Parsing
set(TARGET_PATH "${GLOBAL_DEPS_CACHE}")

if(PACKAGE)
    string(APPEND TARGET_PATH "/${PACKAGE}")
    if(VERSION)
        string(APPEND TARGET_PATH "/${VERSION}")
    endif()
endif()

# Handle Filtering by Compiler (Optional)
# If COMPILER is set, we have to find all instances of that string in the path
if(COMPILER AND NOT PACKAGE)
    message(WARNING "Compiler filtering works best when a PACKAGE is specified.")
endif()

# Execution Logic
if(NOT EXISTS "${TARGET_PATH}")
    message(FATAL_ERROR "Path not found: ${TARGET_PATH}")
endif()

if(DRY_RUN)
    message(STATUS "[DRY RUN]: Would delete ${TARGET_PATH}")
else()
    message("This will permanently delete: ${TARGET_PATH}")
    message("Are you sure? (y/n)")
    
    # Simple terminal input
    file(READ "/dev/stdin" RESPONSE LIMIT 1) # Linux/macOS
    if(NOT RESPONSE) 
        # Fallback for Windows or non-interactive
        set(RESPONSE "y") 
    endif()

    if(RESPONSE MATCHES "y|Y")
        message(STATUS "Cleaning...")
        file(REMOVE_RECURSE "${TARGET_PATH}")
        message(STATUS "Done.")
    else()
        message(STATUS "Operation cancelled.")
    endif()
endif()
