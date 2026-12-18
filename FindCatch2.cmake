# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT Catch2_FIND_VERSION)
    set(Catch2_FIND_VERSION "3.7.1")
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(Catch2 ${Catch2_FIND_VERSION}
    URL "https://github.com/catchorg/Catch2/archive/refs/tags/v${Catch2_FIND_VERSION}.tar.gz"
    USER_HINT ${Catch2_USER_HINT}
)

list(APPEND CMAKE_MODULE_PATH ${Catch2_DIR})
