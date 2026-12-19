# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT cxxopts_helper_FIND_VERSION)
    set(cxxopts_helper_FIND_VERSION "1.0.0")
endif()

set(CXXOPTS_HELPER_URL "https://github.com/lavoiepatrick/cxxopts-helper/archive/refs/tags/v${cxxopts_helper_FIND_VERSION}.tar.gz")

include(FetchAndPreparePackage)
fetch_and_prepare_package(cxxopts_helper ${cxxopts_helper_FIND_VERSION}
    URL ${CXXOPTS_HELPER_URL}
    USER_HINT ${cxxopts_helper_USER_HINT}
    OPTIONS
        "-DCXXOPTS_HELPER_BUILD_TESTS=OFF"
)
