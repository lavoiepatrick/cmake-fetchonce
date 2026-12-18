# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT cxxopts_FIND_VERSION)
    set(cxxopts_FIND_VERSION "3.3.1")
endif()

set(CXXOPTS_URL "https://github.com/jarro2783/cxxopts/archive/refs/tags/v${cxxopts_FIND_VERSION}.tar.gz")

include(FetchAndPreparePackage)
fetch_and_prepare_package(cxxopts ${cxxopts_FIND_VERSION}
    URL ${CXXOPTS_URL}
    USER_HINT ${cxxopts_USER_HINT}
)
