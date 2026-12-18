# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT jwt-cpp_FIND_VERSION)
    set(jwt-cpp_FIND_VERSION "0.7.0")
endif()

set(JWTCPP_URL "https://github.com/Thalhammer/jwt-cpp/archive/refs/tags/v${jwt-cpp_FIND_VERSION}.tar.gz")

include(FetchAndPreparePackage)
fetch_and_prepare_package(jwt-cpp ${jwt-cpp_FIND_VERSION}
    URL ${JWTCPP_URL}
    USER_HINT ${jwt-cpp_USER_HINT}
)
