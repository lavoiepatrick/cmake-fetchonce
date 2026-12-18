# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT linenoise_FIND_VERSION)
    set(linenoise_FIND_VERSION "1.0")
endif()

include(FetchCSourcePackage)
fetch_c_source_package(linenoise ${linenoise_FIND_VERSION}
    URL "https://github.com/antirez/linenoise/archive/refs/tags/${linenoise_FIND_VERSION}.tar.gz"
    USER_HINT ${linenoise_USER_HINT}
    SOURCES linenoise.c
    HEADERS linenoise.h
    COMPILE_OPTIONS -Wno-error -w
)
