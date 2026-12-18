# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# Usage:
#   find_package(nlohmann_json 3.11.3 REQUIRED)
#   target_link_libraries(MyApp PRIVATE nlohmann_json::nlohmann_json)

if(NOT nlohmann_json_FIND_VERSION)
    set(nlohmann_json_FIND_VERSION "3.11.3")
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(nlohmann_json ${nlohmann_json_FIND_VERSION}
    URL "https://github.com/nlohmann/json/archive/refs/tags/v${nlohmann_json_FIND_VERSION}.tar.gz"
    USER_HINT ${nlohmann_json_USER_HINT}
    OPTIONS 
      "-DJSON_BuildTests=OFF"
)
