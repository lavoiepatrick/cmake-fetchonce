# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

if(NOT wxWidgets_FIND_VERSION)
    set(wxWidgets_FIND_VERSION "3.0.4")
endif()

message(STATUS "[wxWidgets]: Requested version ${wxWidgets_FIND_VERSION}")
message(STATUS "[wxWidgets]: Requesting wxWidgets components: ${wxWidgets_FIND_COMPONENTS}")

include(FetchAndPreparePackage)

if(wxWidgets_FIND_VERSION VERSION_GREATER_EQUAL "3.2")
    # Modern wxWidgets (>= 3.2): Native upstream CMake build
    set(OLD_CXX_STANDARD ${CMAKE_CXX_STANDARD})
    set(CMAKE_CXX_STANDARD 20)

    fetch_and_prepare_package(wxWidgets ${wxWidgets_FIND_VERSION}
        URL "https://github.com/wxWidgets/wxWidgets/releases/download/v${wxWidgets_FIND_VERSION}/wxWidgets-${wxWidgets_FIND_VERSION}.tar.bz2"
        USER_HINT ${wxWidgets_USER_HINT}
        PATCH_FILE "${CMAKE_CURRENT_LIST_DIR}/patches/wxwidgets.patch"
        COMPONENTS ${wxWidgets_FIND_COMPONENTS}
        OPTIONS 
            "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
            "-DwxBUILD_SAMPLES=OFF"
            "-DwxBUILD_TESTS=OFF"
            "-DwxBUILD_DEMOS=OFF"
            "-DwxBUILD_PREMAKE=OFF"
            "-DwxUSE_GUI=ON"
        EXTRA_CXX_FLAGS
            "-w"
            "-Wno-error"
        EXTRA_C_FLAGS
            "-w"
            "-Wno-error"
        PARALLEL
        POPULATE_ONLY
    )

    set(CMAKE_CXX_STANDARD ${OLD_CXX_STANDARD})

else()
    # ==============================================================================
    # Legacy releases of wxWidgets (< 3.2, e.g. 3.0.x): No upstream CMakeLists.txt
    # Download, patch, build with platform-native tools and generate CMake config
    # ==============================================================================
    include(ProcessorCount)
    ProcessorCount(_cpu_count)
    if(NOT _cpu_count OR _cpu_count EQUAL 0)
        set(_cpu_count 4)
    endif()
    if(DEFINED ENV{CMAKE_BUILD_PARALLEL_LEVEL})
        set(_cpu_count $ENV{CMAKE_BUILD_PARALLEL_LEVEL})
    endif()

    set(_patch_file_arg "")
    if(EXISTS "${CMAKE_CURRENT_LIST_DIR}/patches/wxWidgets.${wxWidgets_FIND_VERSION}.patch")
        set(_patch_file_arg PATCH_FILE "${CMAKE_CURRENT_LIST_DIR}/patches/wxWidgets.${wxWidgets_FIND_VERSION}.patch")
    elseif(EXISTS "${CMAKE_CURRENT_LIST_DIR}/patches/wxWidgets.patch")
        set(_patch_file_arg PATCH_FILE "${CMAKE_CURRENT_LIST_DIR}/patches/wxWidgets.patch")
    endif()

    if(WIN32)
        # --- Windows (MSVC) Build via MSBuild & Project Upgrader ---
        if(MSVC_TOOLSET_VERSION)
            if(MSVC_TOOLSET_VERSION GREATER_EQUAL 145)
                set(_vc_num "18")
            elseif(MSVC_TOOLSET_VERSION GREATER_EQUAL 143)
                set(_vc_num "17")
            elseif(MSVC_TOOLSET_VERSION GREATER_EQUAL 142)
                set(_vc_num "16")
            elseif(MSVC_TOOLSET_VERSION GREATER_EQUAL 141)
                set(_vc_num "15")
            elseif(MSVC_TOOLSET_VERSION GREATER_EQUAL 140)
                set(_vc_num "14")
            else()
                set(_vc_num "12")
            endif()
        else()
            set(_vc_num "17")
        endif()

        if(CMAKE_SIZEOF_VOID_P EQUAL 8)
            set(_msbuild_platform "x64")
        else()
            set(_msbuild_platform "Win32")
        endif()

        if(CMAKE_MSVC_RUNTIME_LIBRARY MATCHES "DLL")
            set(_use_static_runtime "OFF")
        else()
            set(_use_static_runtime "ON")
        endif()

        set(_bootstrap_cmd
            ${CMAKE_COMMAND}
            "-DSOURCE_DIR=@SOURCE_DIR@"
            "-DMSVC_TOOLSET_VERSION=${MSVC_TOOLSET_VERSION}"
            "-DVC_SUFFIX=vc${_vc_num}"
            "-DUSE_STATIC_RUNTIME=${_use_static_runtime}"
            -P "${CMAKE_CURRENT_LIST_DIR}/UpgradeWxVcProjects.cmake"
        )

        if(CMAKE_VS_MSBUILD_COMMAND)
            set(_msbuild_bin "${CMAKE_VS_MSBUILD_COMMAND}")
        else()
            find_program(MSBUILD_EXECUTABLE NAMES msbuild)
            if(NOT MSBUILD_EXECUTABLE)
                find_program(_vswhere_bin NAMES vswhere PATHS "$ENV{ProgramFiles\(x86\)}/Microsoft Visual Studio/Installer")
                if(_vswhere_bin)
                    execute_process(
                        COMMAND ${_vswhere_bin} -latest -requires Microsoft.Component.MSBuild -find "MSBuild/**/Bin/amd64/MSBuild.exe"
                        OUTPUT_VARIABLE _vs_msbuild_out
                        OUTPUT_STRIP_TRAILING_WHITESPACE
                    )
                    if(_vs_msbuild_out AND EXISTS "${_vs_msbuild_out}")
                        set(MSBUILD_EXECUTABLE "${_vs_msbuild_out}" CACHE FILEPATH "MSBuild executable")
                    endif()
                endif()
            endif()
            if(MSBUILD_EXECUTABLE)
                set(_msbuild_bin "${MSBUILD_EXECUTABLE}")
            else()
                set(_msbuild_bin "msbuild")
            endif()
        endif()

        set(_build_cmd_debug
            "${_msbuild_bin}" "@SOURCE_DIR@/build/msw/wx_vc${_vc_num}.sln"
            /property:Platform=${_msbuild_platform}
            /property:Configuration=Debug
            /maxcpucount
            /nodeReuse:false
            /verbosity:minimal
        )
        set(_build_cmd_release
            "${_msbuild_bin}" "@SOURCE_DIR@/build/msw/wx_vc${_vc_num}.sln"
            /property:Platform=${_msbuild_platform}
            /property:Configuration=Release
            /maxcpucount
            /nodeReuse:false
            /verbosity:minimal
        )

        set(_install_cmd
            ${CMAKE_COMMAND}
            "-DSOURCE_DIR=@SOURCE_DIR@"
            "-DINSTALL_DIR=@INSTALL_DIR@"
            "-DVERSION=${wxWidgets_FIND_VERSION}"
            "-DPLATFORM=Windows"
            -P "${CMAKE_CURRENT_LIST_DIR}/GenerateWxWidgetsConfig.cmake"
        )

        fetch_and_prepare_package(wxWidgets ${wxWidgets_FIND_VERSION}
            URL "https://github.com/wxWidgets/wxWidgets/releases/download/v${wxWidgets_FIND_VERSION}/wxWidgets-${wxWidgets_FIND_VERSION}.tar.bz2"
            USER_HINT ${wxWidgets_USER_HINT}
            ${_patch_file_arg}
            COMPONENTS ${wxWidgets_FIND_COMPONENTS}
            BOOTSTRAP_COMMAND ${_bootstrap_cmd}
            CONFIGURE_COMMAND NONE
            BUILD_COMMAND_DEBUG ${_build_cmd_debug}
            BUILD_COMMAND_RELEASE ${_build_cmd_release}
            INSTALL_COMMAND ${_install_cmd}
            PARALLEL
            POPULATE_ONLY
        )

    elseif(APPLE)
        # --- macOS Build via Cocoa configure & make ---
        set(_configure_cmd_debug
            sh -c "mkdir -p build_osx && cd build_osx && chmod +x ../configure && ../configure --prefix=@INSTALL_DIR@ --with-osx_cocoa --disable-shared --enable-debug --enable-unicode"
        )
        set(_configure_cmd_release
            sh -c "mkdir -p build_osx && cd build_osx && chmod +x ../configure && ../configure --prefix=@INSTALL_DIR@ --with-osx_cocoa --disable-shared --disable-debug --enable-unicode"
        )
        set(_build_cmd
            sh -c "cd build_osx && make -j${_cpu_count}"
        )
        set(_install_cmd
            sh -c "cd build_osx && make install && ${CMAKE_COMMAND} -DINSTALL_DIR=@INSTALL_DIR@ -DVERSION=${wxWidgets_FIND_VERSION} -DPLATFORM=Darwin -P ${CMAKE_CURRENT_LIST_DIR}/GenerateWxWidgetsConfig.cmake"
        )

        fetch_and_prepare_package(wxWidgets ${wxWidgets_FIND_VERSION}
            URL "https://github.com/wxWidgets/wxWidgets/releases/download/v${wxWidgets_FIND_VERSION}/wxWidgets-${wxWidgets_FIND_VERSION}.tar.bz2"
            USER_HINT ${wxWidgets_USER_HINT}
            ${_patch_file_arg}
            COMPONENTS ${wxWidgets_FIND_COMPONENTS}
            CONFIGURE_COMMAND_DEBUG ${_configure_cmd_debug}
            CONFIGURE_COMMAND_RELEASE ${_configure_cmd_release}
            BUILD_COMMAND ${_build_cmd}
            INSTALL_COMMAND ${_install_cmd}
            PARALLEL
            POPULATE_ONLY
        )

    else()
        # --- Linux Build via GTK+ 3 configure & make ---
        set(_configure_cmd_debug
            sh -c "mkdir -p build_gtk && cd build_gtk && chmod +x ../configure && ../configure --prefix=@INSTALL_DIR@ --with-gtk=3 --without-libpng --disable-svg --disable-shared --enable-debug --enable-unicode"
        )
        set(_configure_cmd_release
            sh -c "mkdir -p build_gtk && cd build_gtk && chmod +x ../configure && ../configure --prefix=@INSTALL_DIR@ --with-gtk=3 --without-libpng --disable-svg --disable-shared --disable-debug --enable-unicode"
        )
        set(_build_cmd
            sh -c "cd build_gtk && make -j${_cpu_count}"
        )
        set(_install_cmd
            sh -c "cd build_gtk && make install && ${CMAKE_COMMAND} -DINSTALL_DIR=@INSTALL_DIR@ -DVERSION=${wxWidgets_FIND_VERSION} -DPLATFORM=Linux -P ${CMAKE_CURRENT_LIST_DIR}/GenerateWxWidgetsConfig.cmake"
        )

        fetch_and_prepare_package(wxWidgets ${wxWidgets_FIND_VERSION}
            URL "https://github.com/wxWidgets/wxWidgets/releases/download/v${wxWidgets_FIND_VERSION}/wxWidgets-${wxWidgets_FIND_VERSION}.tar.bz2"
            USER_HINT ${wxWidgets_USER_HINT}
            ${_patch_file_arg}
            COMPONENTS ${wxWidgets_FIND_COMPONENTS}
            CONFIGURE_COMMAND_DEBUG ${_configure_cmd_debug}
            CONFIGURE_COMMAND_RELEASE ${_configure_cmd_release}
            BUILD_COMMAND ${_build_cmd}
            INSTALL_COMMAND ${_install_cmd}
            PARALLEL
            POPULATE_ONLY
        )
    endif()

endif()

if(wxWidgets_FOUND)
    set(wxWidgets_LIBRARIES "")
    foreach(comp IN LISTS wxWidgets_FIND_COMPONENTS)
        list(APPEND wxWidgets_LIBRARIES "wx::${comp}")
    endforeach()
    message(STATUS "[wxWidgets]: wxWidgets_LIBRARIES set to: ${wxWidgets_LIBRARIES}")
    
    if(NOT wxWidgets_USE_FILE)
        set(wxWidgets_USE_FILE "${CMAKE_CURRENT_LIST_DIR}/wxWidgetsUse.cmake")
    endif()
    if(wxWidgets_USE_FILE AND EXISTS "${wxWidgets_USE_FILE}")
        include(${wxWidgets_USE_FILE})
    endif()
endif()
