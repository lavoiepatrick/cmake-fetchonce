# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT twsapi_FIND_VERSION)
    set(_twsapi_archive "")
    if(twsapi_USER_HINT AND EXISTS "${twsapi_USER_HINT}" AND NOT IS_DIRECTORY "${twsapi_USER_HINT}")
        set(_twsapi_archive "${twsapi_USER_HINT}")
    elseif(DEFINED ENV{TWSAPI_ARCHIVE} AND EXISTS "$ENV{TWSAPI_ARCHIVE}")
        set(_twsapi_archive "$ENV{TWSAPI_ARCHIVE}")
    else()
        file(GLOB _twsapi_zips "$ENV{HOME}/Downloads/twsapi_macunix*.zip")
        if(_twsapi_zips)
            list(SORT _twsapi_zips)
            list(GET _twsapi_zips -1 _twsapi_archive)
        endif()
    endif()

    if(_twsapi_archive MATCHES "twsapi_macunix\\.([0-9][0-9])([0-9][0-9])\\.([0-9]+)\\.zip")
        set(twsapi_FIND_VERSION "${CMAKE_MATCH_1}.${CMAKE_MATCH_2}.${CMAKE_MATCH_3}")
    else()
        file(GLOB _twsapi_cached_vers RELATIVE "$ENV{HOME}/.cmake-fetchonce-global-cache/twsapi" "$ENV{HOME}/.cmake-fetchonce-global-cache/twsapi/*")
        if(_twsapi_cached_vers)
            list(SORT _twsapi_cached_vers)
            list(GET _twsapi_cached_vers -1 twsapi_FIND_VERSION)
        else()
            set(twsapi_FIND_VERSION "10.50")
        endif()
    endif()
endif()

if(NOT _twsapi_archive)
    if(twsapi_USER_HINT AND EXISTS "${twsapi_USER_HINT}" AND NOT IS_DIRECTORY "${twsapi_USER_HINT}")
        set(_twsapi_archive "${twsapi_USER_HINT}")
    elseif(DEFINED ENV{TWSAPI_ARCHIVE} AND EXISTS "$ENV{TWSAPI_ARCHIVE}")
        set(_twsapi_archive "$ENV{TWSAPI_ARCHIVE}")
    else()
        file(GLOB _twsapi_zips "$ENV{HOME}/Downloads/twsapi_macunix*.zip")
        if(_twsapi_zips)
            list(SORT _twsapi_zips)
            list(GET _twsapi_zips -1 _twsapi_archive)
        endif()
    endif()
endif()

if(_twsapi_archive)
    set(_twsapi_url "file://${_twsapi_archive}")
else()
    string(REPLACE "." "" _twsapi_ver_nodot "${twsapi_FIND_VERSION}")
    set(_twsapi_url "https://interactivebrokers.github.io/downloads/twsapi_macunix.${twsapi_FIND_VERSION}.zip")
    if(NOT EXISTS "$ENV{HOME}/.cmake-fetchonce-global-cache/twsapi/${twsapi_FIND_VERSION}")
        message(STATUS "[twsapi]: No local twsapi_macunix*.zip found in ~/Downloads. If download fails, download the Mac/Unix zip from https://download2.interactivebrokers.com/installers/tws-api/index.html into ~/Downloads/ or pass -Dtwsapi_USER_HINT=/path/to/twsapi_macunix.zip")
    endif()
endif()

set(_twsapi_overlay_dir "${CMAKE_BINARY_DIR}/_deps/twsapi_overlay")
file(MAKE_DIRECTORY "${_twsapi_overlay_dir}")

file(WRITE "${_twsapi_overlay_dir}/fake_bid.cpp"
"#include <cstdio>
#include <cstdlib>
#include <cstring>

typedef unsigned long long Decimal;

extern \"C\" Decimal __bid64_from_string( char* str, unsigned int, unsigned int* )
{
\tif( !str )
\t\treturn 0;
\tdouble d = strtod( str, nullptr );
\tDecimal dec;
\tmemcpy( &dec, &d, sizeof( double ) );
\treturn dec;
}

extern \"C\" void __bid64_to_string( char* buf, Decimal dec, unsigned int* )
{
\tdouble d;
\tmemcpy( &d, &dec, sizeof( double ) );
\tsprintf( buf, \"%f\", d );
}

extern \"C\" double __bid64_to_binary64( Decimal dec, unsigned int, unsigned int* )
{
\tdouble d;
\tmemcpy( &d, &dec, sizeof( double ) );
\treturn d;
}

extern \"C\" Decimal __binary64_to_bid64( double d, unsigned int, unsigned int* )
{
\tDecimal dec;
\tmemcpy( &dec, &d, sizeof( double ) );
\treturn dec;
}

extern \"C\" Decimal __bid64_add( Decimal a, Decimal b, unsigned int, unsigned int* )
{
\tdouble da, db;
\tmemcpy( &da, &a, sizeof( double ) );
\tmemcpy( &db, &b, sizeof( double ) );
\tdouble d = da + db;
\tDecimal dec;
\tmemcpy( &dec, &d, sizeof( double ) );
\treturn dec;
}

extern \"C\" Decimal __bid64_sub( Decimal a, Decimal b, unsigned int, unsigned int* )
{
\tdouble da, db;
\tmemcpy( &da, &a, sizeof( double ) );
\tmemcpy( &db, &b, sizeof( double ) );
\tdouble d = da - db;
\tDecimal dec;
\tmemcpy( &dec, &d, sizeof( double ) );
\treturn dec;
}

extern \"C\" Decimal __bid64_mul( Decimal a, Decimal b, unsigned int, unsigned int* )
{
\tdouble da, db;
\tmemcpy( &da, &a, sizeof( double ) );
\tmemcpy( &db, &b, sizeof( double ) );
\tdouble d = da * db;
\tDecimal dec;
\tmemcpy( &dec, &d, sizeof( double ) );
\treturn dec;
}

extern \"C\" Decimal __bid64_div( Decimal a, Decimal b, unsigned int, unsigned int* )
{
\tdouble da, db;
\tmemcpy( &da, &a, sizeof( double ) );
\tmemcpy( &db, &b, sizeof( double ) );
\tdouble d = da / db;
\tDecimal dec;
\tmemcpy( &dec, &d, sizeof( double ) );
\treturn dec;
}
")

file(WRITE "${_twsapi_overlay_dir}/CMakeLists.txt"
"cmake_minimum_required(VERSION 3.16)
project(twsapi VERSION ${twsapi_FIND_VERSION} LANGUAGES CXX)

find_package(absl CONFIG HINTS $ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/absl NO_DEFAULT_PATH REQUIRED)
find_package(utf8_range CONFIG HINTS $ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/utf8_range REQUIRED)
find_package(protobuf CONFIG HINTS $ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/protobuf REQUIRED)

find_program(_twsapi_protoc protoc HINTS $ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/bin)
file(GLOB TWSAPI_PROTO_FILES \"\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/proto/*.proto\")
if(TWSAPI_PROTO_FILES AND _twsapi_protoc)
    file(MAKE_DIRECTORY \"\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/protobufUnix\")
    execute_process(
        COMMAND \${_twsapi_protoc}
            --proto_path=\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/proto
            --cpp_out=\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/protobufUnix
            \${TWSAPI_PROTO_FILES}
        RESULT_VARIABLE _protoc_res
    )
    if(NOT _protoc_res EQUAL 0)
        message(FATAL_ERROR \"Failed to regenerate twsapi protobuf sources (exit \${_protoc_res})\")
    endif()
endif()

file(GLOB TWSAPI_SOURCES
    \"\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/*.cpp\"
    \"\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/protobufUnix/*.cc\"
)
if(NOT EXISTS \"\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/lib/libbid.a\" AND EXISTS \"\${CMAKE_CURRENT_SOURCE_DIR}/fake_bid.cpp\")
    list(APPEND TWSAPI_SOURCES \"\${CMAKE_CURRENT_SOURCE_DIR}/fake_bid.cpp\")
endif()
file(GLOB TWSAPI_HEADERS
    \"\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/*.h\"
)
file(GLOB TWSAPI_PROTO_HEADERS
    \"\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/protobufUnix/*.h\"
)

add_library(twsapi STATIC \${TWSAPI_SOURCES})
add_library(twsapi::twsapi ALIAS twsapi)

target_include_directories(twsapi PUBLIC
    \$<BUILD_INTERFACE:\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client>
    \$<BUILD_INTERFACE:\${CMAKE_CURRENT_SOURCE_DIR}/IBJts/source/cppclient/client/protobufUnix>
    \$<INSTALL_INTERFACE:include>
    \$<INSTALL_INTERFACE:include/protobufUnix>
)

if(CMAKE_CXX_COMPILER_ID MATCHES \"Clang|GNU\")
    target_compile_options(twsapi PRIVATE
        \"-Wno-error\"
        \"-Wno-unused-parameter\"
        \"-Wno-sign-compare\"
        \"-Wno-missing-field-initializers\"
        \"-Wno-class-memaccess\"
    )
endif()

target_link_libraries(twsapi PUBLIC
    protobuf::libprotobuf
    \$<\$<TARGET_EXISTS:absl::log_internal_check_op>:absl::log_internal_check_op>
    \$<\$<TARGET_EXISTS:absl::log_internal_message>:absl::log_internal_message>
)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

install(TARGETS twsapi
    EXPORT twsapiTargets
    ARCHIVE DESTINATION \${CMAKE_INSTALL_LIBDIR}
    LIBRARY DESTINATION \${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION \${CMAKE_INSTALL_BINDIR}
)
install(FILES \${TWSAPI_HEADERS} DESTINATION \${CMAKE_INSTALL_INCLUDEDIR})
install(FILES \${TWSAPI_PROTO_HEADERS} DESTINATION \${CMAKE_INSTALL_INCLUDEDIR}/protobufUnix)
install(EXPORT twsapiTargets
    FILE twsapiTargets.cmake
    NAMESPACE twsapi::
    DESTINATION \${CMAKE_INSTALL_LIBDIR}/cmake/twsapi
)

file(WRITE \"\${CMAKE_CURRENT_BINARY_DIR}/twsapiConfig.cmake\"
    \"find_package(absl CONFIG HINTS \$ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/absl NO_DEFAULT_PATH REQUIRED)\\n\"
    \"find_package(utf8_range CONFIG HINTS \$ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/utf8_range REQUIRED)\\n\"
    \"find_package(protobuf CONFIG HINTS \$ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/protobuf REQUIRED)\\n\"
    \"include(\\\"\\\${CMAKE_CURRENT_LIST_DIR}/twsapiTargets.cmake\\\")\\n\"
)
write_basic_package_version_file(
    \"\${CMAKE_CURRENT_BINARY_DIR}/twsapiConfigVersion.cmake\"
    VERSION \${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
)
install(FILES
    \"\${CMAKE_CURRENT_BINARY_DIR}/twsapiConfig.cmake\"
    \"\${CMAKE_CURRENT_BINARY_DIR}/twsapiConfigVersion.cmake\"
    DESTINATION \${CMAKE_INSTALL_LIBDIR}/cmake/twsapi
)
")

if(EXISTS "$ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/absl")
    set(absl_DIR "$ENV{HOME}/.cmake-fetchonce-global-cache/Protobuf/34.1.0/install/lib/cmake/absl" CACHE PATH "Abseil CMake dir bundled with Protobuf" FORCE)
    find_package(absl CONFIG REQUIRED)
endif()

include(FetchAndPreparePackage)
fetch_and_prepare_package(twsapi ${twsapi_FIND_VERSION}
    URL "${_twsapi_url}"
    USER_HINT ${twsapi_USER_HINT}
    POPULATE_ONLY
    BOOTSTRAP_COMMAND ${CMAKE_COMMAND} -E copy_if_different
        "${_twsapi_overlay_dir}/CMakeLists.txt"
        "${_twsapi_overlay_dir}/fake_bid.cpp"
        "@SOURCE_DIR@/"
)

if(TARGET twsapi::twsapi)
    if(TARGET absl::log_internal_check_op)
        set_property(TARGET twsapi::twsapi APPEND PROPERTY INTERFACE_LINK_LIBRARIES absl::log_internal_check_op)
    endif()
    if(TARGET absl::log_internal_message)
        set_property(TARGET twsapi::twsapi APPEND PROPERTY INTERFACE_LINK_LIBRARIES absl::log_internal_message)
    endif()
endif()
