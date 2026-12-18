# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

include(FetchContent)

#set(MY_REFLECTCPP_VERSION "0.22.0")

# Usage:
#   set(REFLECTCPP_VERSION "3.0.4")                    # optional, release version
#   set(REFLECTCPP_REPO "https://github.com/reflectcpp/reflectcpp.git") # optional repo
#   set(REFLECTCPP_TAG "v${WX_VERSION}")                  # optional git tag/branch
#   set(REFLECTCPP_PATCH_FILE "${CMAKE_SOURCE_DIR}/patches/reflectcpp-${WX_VERSION}.patch") # optional
#   set(DEPS_REFLECTCPP_PATH "/path/to/deps")
#   find_package(reflectcpp REQUIRED)
#   target_link_libraries(MyApp PRIVATE reflectcpp::reflectcpp)
#

message(STATUS "Requested version ${reflectcpp_FIND_VERSION}")

# --- Load custom dependency paths from file ---
set(DEPS_FILE "${CMAKE_CURRENT_LIST_DIR}/dependencies.cmake")
if(EXISTS "${DEPS_FILE}")
  message(STATUS "Loading dependency paths from: ${DEPS_FILE}")
  include("${DEPS_FILE}")
else()
  message(STATUS "Optional file dependencies.cmake not found. Searched at: ${DEPS_FILE}")
endif()

# --- Set up Cache Variables for Dependencies ---

# Use the variable from the file (if set) as the default for the cache variable.
# This allows the file to provide a default, but allows the user to
# override it with -D on the command line.
if(DEFINED DEPS_REFLECTCPP_PATH)
  set(REFLECTCPP_CUSTOM_PATH_DEFAULT "${DEPS_REFLECTCPP_PATH}")
else()
  set(REFLECTCPP_CUSTOM_PATH_DEFAULT "")
endif()

set(REFLECTCPP_CUSTOM_PATH "${REFLECTCPP_CUSTOM_PATH_DEFAULT}"
  CACHE STRING "Suggest a directory for pre-built reflectcpp. (Can be set by dependencies.cmake)")

  # Temporarily disable current module from CMAKE_MODULE_PATH
set(_saved_cmake_module_path "${CMAKE_MODULE_PATH}")
set(CMAKE_MODULE_PATH "")

# Try to find reflectcpp installed on the system or in the custom path
# We use 'HINTS' to check the user-suggested path first.
# We use 'QUIET' to avoid noisy output if it's not found.
find_package(reflectcpp QUIET
  HINTS
    "${REFLECTCPP_CUSTOM_PATH}"
)

# Restore user’s module path
set(CMAKE_MODULE_PATH "${_saved_cmake_module_path}")

if(NOT reflectcpp_FOUND)
  message(STATUS "reflectcpp not found locally. Fetching and patching from source...")

  # Define the path to our patch file
  set(REFLECTCPP_PATCH_FILE "${CMAKE_SOURCE_DIR}/patches/reflectcpp.patch")

  # Ensure the patch file exists before proceeding
  if(EXISTS "${REFLECTCPP_PATCH_FILE}")
    message(STATUS "Patch file found: ${REFLECTCPP_PATCH_FILE}")
    
    # Define the patch command.
    # <SOURCE_DIR> is a special placeholder that FetchContent will replace
    # with the path to the downloaded source code *before* configuration.
    set(REFLECTCPP_PATCH_COMMAND ${CMAKE_COMMAND} -E patch
    --patch-file ${REFLECTCPP_PATCH_FILE}
    --directory <SOURCE_DIR>
    --ignore-whitespace # Add robustness to the patch application
    )
  endif()

  # Declare the reflectcpp content
  FetchContent_Declare(
    reflectcpp
    GIT_REPOSITORY "https://github.com/getml/reflect-cpp.git"
    GIT_TAG        "v${reflectcpp_FIND_VERSION}" # Using a stable release tag. Change as needed.
    
    # This command is executed after download/checkout but before configure.
    PATCH_COMMAND  ${REFLECTCPP_PATCH_COMMAND}
    
    # Explicitly set source and binary dirs for clarity
    SOURCE_DIR     "${CMAKE_BINARY_DIR}/reflectcpp-src"
    BINARY_DIR     "${CMAKE_BINARY_DIR}/reflectcpp-build"

    # Pass arguments to reflectcpp' CMake configuration
    CMAKE_ARGS
      -DwxBUILD_SAMPLES=OFF
      -DwxBUILD_TESTS=OFF
      -DwxBUILD_DEMOS=OFF
      -DwxBUILD_PREMAKE=OFF
      -DwxUSE_GUI=ON
      # Add any other reflectcpp options you need here
  )

  # This will trigger the download, patch, and configuration.
  # It makes the reflectcpp targets (like reflectcpp::core) available.
  # The actual *build* of reflectcpp will happen when 'my_app' is built.
  FetchContent_MakeAvailable(reflectcpp)
  
  # After FetchContent, targets are available.
  # We set this variable so our logic is consistent.
  set(reflectcpp_FOUND TRUE) 

else()
  message(STATUS "Found local reflectcpp installation.")
  message(STATUS "Includes: ${reflectcpp_INCLUDE_DIRS}")
  message(STATUS "Libs: ${reflectcpp_LIBRARIES}")
endif()
