# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# Reusable helper for C/C++ packages that ship raw source/header files without a CMakeLists.txt.
# Generates a cross-platform CMakeLists.txt overlay (Windows, macOS, Linux) and delegates caching
# and building to fetch_and_prepare_package().

include(FetchAndPreparePackage)

function(fetch_c_source_package NAME VERSION)
    cmake_parse_arguments(ARG "" "URL;USER_HINT;LANGUAGE" "SOURCES;HEADERS;COMPILE_OPTIONS" ${ARGN})
    if(NOT ARG_LANGUAGE)
        set(ARG_LANGUAGE "C")
    endif()

    set(_overlay_dir "${CMAKE_BINARY_DIR}/_deps/${NAME}_overlay")
    file(MAKE_DIRECTORY "${_overlay_dir}")

    string(JOIN " " _src_list ${ARG_SOURCES})
    string(JOIN " " _hdr_list ${ARG_HEADERS})

    set(_compile_opts_block "")
    if(ARG_COMPILE_OPTIONS)
        list(JOIN ARG_COMPILE_OPTIONS "\" \"" _opts_joined)
        set(_compile_opts_block "if(CMAKE_${ARG_LANGUAGE}_COMPILER_ID MATCHES \"Clang|GNU\")\n    target_compile_options(${NAME} PRIVATE \"${_opts_joined}\")\nendif()\n")
    endif()

    file(WRITE "${_overlay_dir}/CMakeLists.txt"
"cmake_minimum_required(VERSION 3.16)
project(${NAME} VERSION ${VERSION} LANGUAGES ${ARG_LANGUAGE})

add_library(${NAME} STATIC ${_src_list})
add_library(${NAME}::${NAME} ALIAS ${NAME})

target_include_directories(${NAME} PUBLIC
    $<BUILD_INTERFACE:\${CMAKE_CURRENT_SOURCE_DIR}>
    $<INSTALL_INTERFACE:include>
)
${_compile_opts_block}
include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

install(TARGETS ${NAME}
    EXPORT ${NAME}Targets
    ARCHIVE DESTINATION \${CMAKE_INSTALL_LIBDIR}
    LIBRARY DESTINATION \${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION \${CMAKE_INSTALL_BINDIR}
)
install(FILES ${_hdr_list} DESTINATION \${CMAKE_INSTALL_INCLUDEDIR})
install(EXPORT ${NAME}Targets
    FILE ${NAME}Targets.cmake
    NAMESPACE ${NAME}::
    DESTINATION \${CMAKE_INSTALL_LIBDIR}/cmake/${NAME}
)

file(WRITE \"\${CMAKE_CURRENT_BINARY_DIR}/${NAME}Config.cmake\"
    \"include(\\\"\\\${CMAKE_CURRENT_LIST_DIR}/${NAME}Targets.cmake\\\")\\n\"
)
write_basic_package_version_file(
    \"\${CMAKE_CURRENT_BINARY_DIR}/${NAME}ConfigVersion.cmake\"
    VERSION \${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
)
install(FILES
    \"\${CMAKE_CURRENT_BINARY_DIR}/${NAME}Config.cmake\"
    \"\${CMAKE_CURRENT_BINARY_DIR}/${NAME}ConfigVersion.cmake\"
    DESTINATION \${CMAKE_INSTALL_LIBDIR}/cmake/${NAME}
)
")

    fetch_and_prepare_package(${NAME} ${VERSION}
        URL "${ARG_URL}"
        USER_HINT "${ARG_USER_HINT}"
        POPULATE_ONLY
        BOOTSTRAP_COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${_overlay_dir}/CMakeLists.txt" "@SOURCE_DIR@/CMakeLists.txt"
    )
endfunction()
