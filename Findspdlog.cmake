# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT spdlog_FIND_VERSION)
    set(spdlog_FIND_VERSION "1.14.1")
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(spdlog ${spdlog_FIND_VERSION}
    URL "https://github.com/gabime/spdlog/archive/refs/tags/v${spdlog_FIND_VERSION}.zip"
    USER_HINT ${spdlog_USER_HINT}
    OPTIONS 
      "-DSPDLOG_BUILD_SHARED=OFF"
      "-DSPDLOG_BUILD_EXAMPLE=OFF"
      "-DSPDLOG_BUILD_TESTS=OFF"
      "-DSPDLOG_FMT_EXTERNAL=OFF"  # Use bundled fmt
      "-DSPDLOG_USE_STD_FORMAT=ON"
      "-DSPDLOG_INSTALL=ON"
)
