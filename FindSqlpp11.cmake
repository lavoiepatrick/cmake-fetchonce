# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

include(FetchContent)
FetchContent_Declare(
    Sqlpp11
    URL "https://github.com/rbock/sqlpp11/archive/refs/tags/0.66.tar.gz"
)
FetchContent_MakeAvailable(Sqlpp11)
