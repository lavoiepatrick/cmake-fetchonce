# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT ZLIB_FIND_VERSION)
    set(ZLIB_FIND_VERSION "1.3.2")
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(ZLIB ${ZLIB_FIND_VERSION}
    URL "https://github.com/madler/ZLIB/archive/refs/tags/v${ZLIB_FIND_VERSION}.tar.gz"
    USER_HINT ${ZLIB_USER_HINT}
)

if(TARGET zlibstatic AND NOT TARGET ZLIB::ZLIB)
    add_library(ZLIB::ZLIB ALIAS zlibstatic)
elseif(TARGET zlib AND NOT TARGET ZLIB::ZLIB)
    add_library(ZLIB::ZLIB ALIAS zlib)
endif()

if(ZLIB_FOUND)
    set(ZLIB_LIBRARIES ZLIB::ZLIB)
    set(ZLIB_INCLUDE_DIRS ${ZLIB_INCLUDE_DIR})
endif()
