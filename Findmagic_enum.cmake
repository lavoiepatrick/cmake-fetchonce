# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# Usage:
#   find_package(magic_enum 0.9.7 REQUIRED)
#   target_link_libraries(MyApp PRIVATE magic_enum::magic_enum)

if(NOT magic_enum_FIND_VERSION)
    set(magic_enum_FIND_VERSION "0.9.7")
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(magic_enum ${magic_enum_FIND_VERSION}
    URL "https://github.com/Neargye/magic_enum/archive/refs/tags/v${magic_enum_FIND_VERSION}.tar.gz"
    USER_HINT ${magic_enum_USER_HINT}
    OPTIONS 
      "-DMAGIC_ENUM_OPT_BUILD_EXAMPLES=OFF"
      "-DMAGIC_ENUM_OPT_BUILD_TESTS=OFF"
)
