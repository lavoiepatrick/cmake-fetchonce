# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT libpqxx_FIND_VERSION)
    set(libpqxx_FIND_VERSION "8.0.2")
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(libpqxx ${libpqxx_FIND_VERSION}
    URL "https://github.com/jtv/libpqxx/archive/refs/tags/${libpqxx_FIND_VERSION}.tar.gz"
    USER_HINT ${libpqxx_USER_HINT}
    EXTRA_CMAKE_ARGS "-DSKIP_BUILD_TEST=ON"
)

list(APPEND CMAKE_MODULE_PATH ${libpqxx_DIR})
