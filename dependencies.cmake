# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# --- dependencies.cmake.example ---
#
# HOW TO USE:
# 1. Rename this file to "dependencies.cmake"
# 2. Place it in the directory *above* your project's source directory
#    (i.e., alongside your 'your_project' folder).
#
# This file provides local path hints for pre-built libraries.

message(STATUS "Loading custom dependency paths from file...")

# --- Platform-Specific Dependency Paths ---
# Use CMake's built-in variables to detect the OS
# and set the paths accordingly.

if(WIN32)
  message(STATUS "Setting dependency paths for Windows...")
  set(DEPS_WXWIDGETS_PATH "C:/SDKs/wxWidgets-3.2.4")
  # set(DEPS_BOOST_PATH "C:/SDKs/boost_1_83_0")
  # set(DEPS_CXXOPTS_PATH "C:/SDKs/cxxopts-3.1.1/share/cxxopts/cmake")

elseif(APPLE)
  message(STATUS "Setting dependency paths for macOS...")
  set(DEPS_WXWIDGETS_PATH "/Users/my_user/SDKs/wxWidgets-3.2.4")
  # set(DEPS_BOOST_PATH "/Users/my_user/SDKs/boost_1_83_0")
  # set(DEPS_CXXOPTS_PATH "/Users/my_user/SDKs/cxxopts-3.1.1/share/cxxopts/cmake")

elseif(UNIX AND NOT APPLE)
  message(STATUS "Setting dependency paths for Linux...")
  set(DEPS_WXWIDGETS_PATH "/home/my_user/SDKs/wxWidgets-3.2.4")
  # set(DEPS_BOOST_PATH "/home/my_user/SDKs/boost_1_83_0")
  # set(DEPS_CXXOPTS_PATH "/home/my_user/SDKs/cxxopts-3.1.1/share/cxxopts/cmake")

else()
  message(WARNING "Unknown platform. No custom dependency paths set.")
endif()


# Set *normal* variables here (NOT cache variables).
# The main CMakeLists.txt will use these to set the *default*
# value for the cache variables. This means you can still override
# these paths from the command line (e.g., -DWXWIDGETS_CUSTOM_PATH=...)

# Example for wxWidgets
# This is now set in the platform checks above, but we'll leave
# this comment as a reminder.
# set(DEPS_WXWIDGETS_PATH "C:/SDKs/wxWidgets-3.2.4")

# You can add paths for your other libraries here, using the
# variable name expected by the main CMakeLists.txt.
# For example, if you were to add Boost support:
# set(DEPS_BOOST_PATH "C:/SDKs/boost_1_83_0")

# For header-only libs that use CMake, you might point to the config file dir:
# set(DEPS_CXXOPTS_PATH "C:/SDKs/cxxopts-3.1.1/share/cxxopts/cmake")
# set(DEPS_NLOHMANN_JSON_PATH "C:/SDKs/nlohmann_json-3.11.3/share/nlohmann_json/cmake")
# set(DEPS_CATCH2_PATH "C:/SDKs/Catch2-3.5.2/lib/cmake/Catch2")