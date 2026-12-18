# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT fkYAML_FIND_VERSION)
    set(fkYAML_FIND_VERSION "0.4.2")
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(fkYAML ${fkYAML_FIND_VERSION}
    URL "https://github.com/fktn-k/fkYAML/archive/refs/tags/v${fkYAML_FIND_VERSION}.tar.gz"
    USER_HINT ${fkYAML_USER_HINT}
)


#[[
include(FetchContent)

# Temporarily disable current module from CMAKE_MODULE_PATH
set(_saved_cmake_module_path "${CMAKE_MODULE_PATH}")
set(CMAKE_MODULE_PATH "")

find_package(fkyaml 0.4.2 QUIET)

# Restore user’s module path
set(CMAKE_MODULE_PATH "${_saved_cmake_module_path}")

if(NOT fkyaml_FOUND)
    message(STATUS "Fetching fkyaml...")
    FetchContent_Declare(
        fkYAML
        GIT_REPOSITORY https://github.com/fktn-k/fkYAML.git
        GIT_TAG v0.4.2
    )
    FetchContent_MakeAvailable(fkYAML)
endif()
]]