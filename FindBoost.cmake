# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT Boost_FIND_VERSION)
    set(Boost_FIND_VERSION "1.90.0")
endif()

include(FetchAndPreparePackage)

string(REPLACE "." "_" BOOST_VERSION_UNDERSCORE "${Boost_FIND_VERSION}")

# Platform-specific bootstrap command
if(WIN32)
    set(BOOST_BOOTSTRAP_CMD cmd /c @SOURCE_DIR@/bootstrap.bat)
    if(MSVC_TOOLSET_VERSION)
        string(SUBSTRING ${MSVC_TOOLSET_VERSION} 0 2 MSVC_TOOLSET_MAJOR)
        string(SUBSTRING ${MSVC_TOOLSET_VERSION} 2 1 MSVC_TOOLSET_MINOR)
        set(BOOST_TOOLSET "toolset=msvc-${MSVC_TOOLSET_MAJOR}.${MSVC_TOOLSET_MINOR}")
        set(BOOST_STD "cxxflags=-std:c++latest")
    else()
        set(BOOST_TOOLSET "toolset=msvc-14.3")
        set(BOOST_STD "cxxflags=-std:c++23preview")
    endif()
else()
    set(BOOST_BOOTSTRAP_CMD sh @SOURCE_DIR@/bootstrap.sh)
    set(BOOST_STD "cxxflags=-std=c++23")
endif()

if(BUILD_SHARED_LIBS)
    set(BOOST_LINK "shared")
    set(BOOST_RUNTIME_LINK "shared")
    set(Boost_USE_STATIC_LIBS OFF)
else()
    set(BOOST_LINK "static")
    set(BOOST_RUNTIME_LINK "static")
    set(Boost_USE_STATIC_LIBS ON)
endif()

if(MSVC)
    if(CMAKE_MSVC_RUNTIME_LIBRARY MATCHES "DLL")
        set(BOOST_RUNTIME_LINK "shared")
        set(Boost_USE_STATIC_RUNTIME OFF)
    else()
        set(BOOST_RUNTIME_LINK "static")
        set(Boost_USE_STATIC_RUNTIME ON)
    endif()
#else()
#    set(BOOST_RUNTIME_LINK "shared")
endif()

set(BOOST_BUILD_ARGS
    ${BOOST_TOOLSET}
    --prefix=@INSTALL_DIR@
    --build-dir=@BUILD_DIR@
    address-model=64
    link=${BOOST_LINK}
    runtime-link=${BOOST_RUNTIME_LINK}
    threading=multi
    --hash
    ${BOOST_STD}
    #--with-system
    #--with-timer
    #--with-date_time
    #--with-chrono
    #--with-atomic
    #--with-locale
    #--with-filesystem
    #--with-thread
    #--with-program_options
    #--with-iostreams
    #--with-nowide
    #--with-test
    #--with-static_string
)

fetch_and_prepare_package(
    Boost ${Boost_FIND_VERSION}
    #URL "https://boostorg.jfrog.io/artifactory/main/release/${Boost_FIND_VERSION}/source/boost_${BOOST_VERSION_UNDERSCORE}.zip"
    URL "https://archives.boost.io/release/${Boost_FIND_VERSION}/source/boost_${BOOST_VERSION_UNDERSCORE}.zip"
    #HASH SHA256=cc4b893acf645c9d4b698e9a0f08ca8846aa5d6c68275c14c3e7949c24109454
    USER_HINT ${Boost_USER_HINT}
    COMPONENTS ${Boost_FIND_COMPONENTS}
    
    BOOTSTRAP_COMMAND ${BOOST_BOOTSTRAP_CMD}
    CONFIGURE_COMMAND NONE
    #[[
    BUILD_COMMAND_DEBUG @SOURCE_DIR@/b2
        ${BOOST_TOOLSET}
        --prefix=@INSTALL_DIR@
        --build-dir=@BUILD_DIR@
        address-model=64
        variant=debug
        link=static
        runtime-link=static
        threading=multi
        ${BOOST_STD}
        --with-system
        --with-timer
        --with-date_time
        --with-chrono
        --with-atomic
        --with-locale
        --with-filesystem
        --with-thread
        --with-program_options
        --with-iostreams
        --with-nowide
        --with-test
        --with-static_string
        -j8
        install
    ]]
    BUILD_COMMAND_DEBUG @SOURCE_DIR@/b2 variant=debug ${BOOST_BUILD_ARGS} -j8
    BUILD_COMMAND_RELEASE @SOURCE_DIR@/b2 variant=release ${BOOST_BUILD_ARGS} -j8
    INSTALL_COMMAND_DEBUG @SOURCE_DIR@/b2 variant=debug ${BOOST_BUILD_ARGS} -j1 install
    INSTALL_COMMAND_RELEASE @SOURCE_DIR@/b2 variant=release ${BOOST_BUILD_ARGS} -j1 install
    PARALLEL
)

message(STATUS "[Boost]: Found Boost version ${Boost_VERSION} at ${Boost_DIR}")
