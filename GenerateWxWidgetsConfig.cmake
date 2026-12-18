# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# GenerateWxWidgetsConfig.cmake
# Generates wxWidgetsConfig.cmake and wxWidgetsConfigVersion.cmake for wxWidgets < 3.2
# Usage:
#   cmake -DINSTALL_DIR=<dir> -DVERSION=<version> -DPLATFORM=<Windows|Linux|Darwin> [-DSOURCE_DIR=<dir>] -P GenerateWxWidgetsConfig.cmake

if(NOT INSTALL_DIR)
    message(FATAL_ERROR "INSTALL_DIR not specified")
endif()

if(NOT VERSION)
    set(VERSION "3.0.4")
endif()

if(NOT PLATFORM)
    set(PLATFORM "${CMAKE_HOST_SYSTEM_NAME}")
endif()

# On Windows, copy include/ and lib/ from SOURCE_DIR if provided
if(PLATFORM STREQUAL "Windows" AND SOURCE_DIR)
    if(EXISTS "${SOURCE_DIR}/include")
        file(INSTALL "${SOURCE_DIR}/include" DESTINATION "${INSTALL_DIR}")
    endif()
    if(EXISTS "${SOURCE_DIR}/lib")
        file(INSTALL "${SOURCE_DIR}/lib" DESTINATION "${INSTALL_DIR}")
    endif()
endif()

set(CONFIG_DIR "${INSTALL_DIR}/lib/cmake/wxWidgets")
file(MAKE_DIRECTORY "${CONFIG_DIR}")

# 1. Generate wxWidgetsConfigVersion.cmake
set(CONFIG_VERSION_FILE "${CONFIG_DIR}/wxWidgetsConfigVersion.cmake")
file(WRITE "${CONFIG_VERSION_FILE}"
"set(PACKAGE_VERSION \"${VERSION}\")
if(PACKAGE_FIND_VERSION_MAJOR EQUAL 3 AND PACKAGE_FIND_VERSION_MINOR EQUAL 0)
    set(PACKAGE_VERSION_COMPATIBLE TRUE)
    if(PACKAGE_FIND_VERSION STREQUAL PACKAGE_VERSION)
        set(PACKAGE_VERSION_EXACT TRUE)
    endif()
else()
    if(PACKAGE_FIND_VERSION_MAJOR EQUAL 3)
        set(PACKAGE_VERSION_COMPATIBLE TRUE)
    endif()
endif()
")

# 2. Generate wxWidgetsUse.cmake
set(USE_FILE "${CONFIG_DIR}/wxWidgetsUse.cmake")
file(WRITE "${USE_FILE}"
"#[=======================================================================[
Generated wxWidgetsUse.cmake
#]=======================================================================]
if(wxWidgets_INCLUDE_DIRS)
    include_directories(SYSTEM \${wxWidgets_INCLUDE_DIRS})
endif()
if(wxWidgets_DEFINITIONS)
    foreach(_def IN LISTS wxWidgets_DEFINITIONS)
        string(REGEX REPLACE \"^-D\" \"\" _clean_def \"\${_def}\")
        add_compile_definitions(\${_clean_def})
    endforeach()
endif()
if(wxWidgets_DEFINITIONS_DEBUG)
    set_property(DIRECTORY APPEND
        PROPERTY COMPILE_DEFINITIONS_DEBUG \${wxWidgets_DEFINITIONS_DEBUG})
endif()
if(wxWidgets_CXX_FLAGS)
    add_compile_options(\${wxWidgets_CXX_FLAGS})
endif()
if(wxWidgets_LIBRARIES)
    link_libraries(\${wxWidgets_LIBRARIES})
endif()
")

# 2. Generate wxWidgetsConfig.cmake
set(CONFIG_FILE "${CONFIG_DIR}/wxWidgetsConfig.cmake")

if(PLATFORM STREQUAL "Windows")
    file(WRITE "${CONFIG_FILE}"
"#[=======================================================================[
Generated wxWidgetsConfig.cmake for wxWidgets ${VERSION} (Windows MSVC)
#]=======================================================================]
set(wxWidgets_FOUND TRUE)
set(wxWidgets_VERSION \"${VERSION}\")
set(wxWidgets_VERSION_STRING \"${VERSION}\")

get_filename_component(wxWidgets_INSTALL_PREFIX \"\${CMAKE_CURRENT_LIST_DIR}/../../..\" ABSOLUTE)
set(wxWidgets_ROOT_DIR \"\${wxWidgets_INSTALL_PREFIX}\")
set(wxWidgets_USE_FILE \"\${CMAKE_CURRENT_LIST_DIR}/wxWidgetsUse.cmake\")

# Locate lib directory
if(CMAKE_SIZEOF_VOID_P EQUAL 8)
    set(_wx_arch \"_x64\")
else()
    set(_wx_arch \"\")
endif()

file(GLOB _wx_lib_dirs
    \"\${wxWidgets_INSTALL_PREFIX}/lib/vc*\${_wx_arch}_lib\"
    \"\${wxWidgets_INSTALL_PREFIX}/lib/vc*\${_wx_arch}_dll\"
    \"\${wxWidgets_INSTALL_PREFIX}/lib/vc\${_wx_arch}_lib\"
    \"\${wxWidgets_INSTALL_PREFIX}/lib/vc\${_wx_arch}_dll\"
)
if(_wx_lib_dirs)
    list(GET _wx_lib_dirs 0 wxWidgets_LIB_DIR)
else()
    set(wxWidgets_LIB_DIR \"\${wxWidgets_INSTALL_PREFIX}/lib\")
endif()

# Setup headers: Debug vs Release
set(_wx_setup_dbg \"\${wxWidgets_LIB_DIR}/mswud\")
set(_wx_setup_rel \"\${wxWidgets_LIB_DIR}/mswu\")
set(wxWidgets_INCLUDE_DIRS \"\${wxWidgets_INSTALL_PREFIX}/include\")
if(EXISTS \"\${_wx_setup_dbg}/wx/setup.h\" AND EXISTS \"\${_wx_setup_rel}/wx/setup.h\")
    list(APPEND wxWidgets_INCLUDE_DIRS \"\$<\$<CONFIG:Debug>:\${_wx_setup_dbg}>\" \"\$<\$<NOT:\$<CONFIG:Debug>>:\${_wx_setup_rel}>\")
elseif(EXISTS \"\${_wx_setup_dbg}/wx/setup.h\")
    list(APPEND wxWidgets_INCLUDE_DIRS \"\${_wx_setup_dbg}\")
elseif(EXISTS \"\${_wx_setup_rel}/wx/setup.h\")
    list(APPEND wxWidgets_INCLUDE_DIRS \"\${_wx_setup_rel}\")
endif()

set(wxWidgets_DEFINITIONS \"UNICODE;_UNICODE;__WXMSW__\" \"\$<\$<CONFIG:Debug>:__WXDEBUG__>\")
set(wxWidgets_SYSTEM_LIBRARIES comctl32 rpcrt4 shell32 gdi32 ole32 oleaut32 uuid advapi32 version wsock32 winspool winmm)

if(NOT TARGET wxWidgets::wxWidgets)
    add_library(wxWidgets::wxWidgets INTERFACE IMPORTED)
    target_include_directories(wxWidgets::wxWidgets INTERFACE \${wxWidgets_INCLUDE_DIRS})
    target_compile_definitions(wxWidgets::wxWidgets INTERFACE \${wxWidgets_DEFINITIONS})
    target_link_libraries(wxWidgets::wxWidgets INTERFACE \${wxWidgets_SYSTEM_LIBRARIES})
endif()

# Map requested components to libraries (Debug vs Release)
set(wxWidgets_LIBRARIES \"\")
set(_comp_mapping
    core:wxmsw30u_core:wxmsw30ud_core
    base:wxbase30u:wxbase30ud
    adv:wxmsw30u_adv:wxmsw30ud_adv
    html:wxmsw30u_html:wxmsw30ud_html
    qa:wxmsw30u_qa:wxmsw30ud_qa
    xml:wxbase30u_xml:wxbase30ud_xml
    net:wxbase30u_net:wxbase30ud_net
    aui:wxmsw30u_aui:wxmsw30ud_aui
    gl:wxmsw30u_gl:wxmsw30ud_gl
    propgrid:wxmsw30u_propgrid:wxmsw30ud_propgrid
    ribbon:wxmsw30u_ribbon:wxmsw30ud_ribbon
    richtext:wxmsw30u_richtext:wxmsw30ud_richtext
    stc:wxmsw30u_stc:wxmsw30ud_stc
    xrc:wxmsw30u_xrc:wxmsw30ud_xrc
)

set(_req_comps \${wxWidgets_FIND_COMPONENTS})
if(NOT _req_comps)
    set(_req_comps core base)
endif()

foreach(_c IN LISTS _req_comps)
    set(_comp_lib \"\")
    foreach(_map IN LISTS _comp_mapping)
        string(REGEX MATCH \"^([a-zA-Z0-9_]+):([a-zA-Z0-9_]+):([a-zA-Z0-9_]+)$\" _dummy \"\${_map}\")
        set(_m_comp \"\${CMAKE_MATCH_1}\")
        set(_m_rel \"\${CMAKE_MATCH_2}\")
        set(_m_dbg \"\${CMAKE_MATCH_3}\")
        if(_m_comp STREQUAL _c)
            set(_rel_path \"\${wxWidgets_LIB_DIR}/\${_m_rel}.lib\")
            set(_dbg_path \"\${wxWidgets_LIB_DIR}/\${_m_dbg}.lib\")
            if(EXISTS \"\${_rel_path}\" AND EXISTS \"\${_dbg_path}\")
                set(_comp_lib \"\$<\$<CONFIG:Debug>:\${_dbg_path}>;\$<\$<NOT:\$<CONFIG:Debug>>:\${_rel_path}>\")
            elseif(EXISTS \"\${_dbg_path}\")
                set(_comp_lib \"\${_dbg_path}\")
            elseif(EXISTS \"\${_rel_path}\")
                set(_comp_lib \"\${_rel_path}\")
            endif()
            break()
        endif()
    endforeach()

    if(_comp_lib)
        list(APPEND wxWidgets_LIBRARIES \${_comp_lib})
        if(NOT TARGET wx::\${_c})
            add_library(wx::\${_c} INTERFACE IMPORTED)
            target_link_libraries(wx::\${_c} INTERFACE \${_comp_lib} wxWidgets::wxWidgets)
        endif()
    else()
        if(NOT TARGET wx::\${_c})
            add_library(wx::\${_c} INTERFACE IMPORTED)
            target_link_libraries(wx::\${_c} INTERFACE wxWidgets::wxWidgets)
        endif()
    endif()
endforeach()

# Add bundled helper libraries (Debug vs Release)
set(_3rdparty_helpers
    wxzlib:wxzlib:wxzlibd
    wxpng:wxpng:wxpngd
    wxjpeg:wxjpeg:wxjpegd
    wxtiff:wxtiff:wxtiffd
    wxexpat:wxexpat:wxexpatd
    wxregex:wxregexu:wxregexud
    wxscintilla:wxscintilla:wxscintillad
)
set(_helper_libs \"\")
foreach(_helper IN LISTS _3rdparty_helpers)
    string(REGEX MATCH \"^([a-zA-Z0-9_]+):([a-zA-Z0-9_]+):([a-zA-Z0-9_]+)$\" _h_dummy \"\${_helper}\")
    set(_h_rel_name \"\${CMAKE_MATCH_2}\")
    set(_h_dbg_name \"\${CMAKE_MATCH_3}\")
    set(_h_rel_path \"\${wxWidgets_LIB_DIR}/\${_h_rel_name}.lib\")
    set(_h_dbg_path \"\${wxWidgets_LIB_DIR}/\${_h_dbg_name}.lib\")
    if(EXISTS \"\${_h_rel_path}\" AND EXISTS \"\${_h_dbg_path}\")
        list(APPEND _helper_libs \"\$<\$<CONFIG:Debug>:\${_h_dbg_path}>;\$<\$<NOT:\$<CONFIG:Debug>>:\${_h_rel_path}>\")
    elseif(EXISTS \"\${_h_dbg_path}\")
        list(APPEND _helper_libs \"\${_h_dbg_path}\")
    elseif(EXISTS \"\${_h_rel_path}\")
        list(APPEND _helper_libs \"\${_h_rel_path}\")
    endif()
endforeach()

foreach(_h IN LISTS _helper_libs)
    list(APPEND wxWidgets_LIBRARIES \"\${_h}\")
    target_link_libraries(wxWidgets::wxWidgets INTERFACE \"\${_h}\")
endforeach()

list(APPEND wxWidgets_LIBRARIES \${wxWidgets_SYSTEM_LIBRARIES})
target_link_libraries(wxWidgets::wxWidgets INTERFACE \${wxWidgets_SYSTEM_LIBRARIES})

if(NOT TARGET wx::wxWidgets)
    add_library(wx::wxWidgets INTERFACE IMPORTED)
    target_link_libraries(wx::wxWidgets INTERFACE wxWidgets::wxWidgets)
endif()
")
else()
    # Unix (Linux / macOS)
    file(WRITE "${CONFIG_FILE}"
"#[=======================================================================[
Generated wxWidgetsConfig.cmake for wxWidgets ${VERSION} (Unix/POSIX)
#]=======================================================================]
set(wxWidgets_FOUND TRUE)
set(wxWidgets_VERSION \"${VERSION}\")
set(wxWidgets_VERSION_STRING \"${VERSION}\")

get_filename_component(wxWidgets_INSTALL_PREFIX \"\${CMAKE_CURRENT_LIST_DIR}/../../..\" ABSOLUTE)
set(wxWidgets_ROOT_DIR \"\${wxWidgets_INSTALL_PREFIX}\")
set(wxWidgets_USE_FILE \"\${CMAKE_CURRENT_LIST_DIR}/wxWidgetsUse.cmake\")
set(wxWidgets_CONFIG_EXECUTABLE \"\${wxWidgets_INSTALL_PREFIX}/bin/wx-config\")

if(EXISTS \"\${wxWidgets_CONFIG_EXECUTABLE}\")
    # Query cflags
    execute_process(
        COMMAND \"\${wxWidgets_CONFIG_EXECUTABLE}\" --cflags
        OUTPUT_VARIABLE _wx_cflags
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )
    separate_arguments(_wx_cflags_list NATIVE_COMMAND \"\${_wx_cflags}\")
    set(wxWidgets_INCLUDE_DIRS \"\")
    set(wxWidgets_DEFINITIONS \"\")
    set(wxWidgets_CXX_FLAGS \"\")
    foreach(_flag IN LISTS _wx_cflags_list)
        if(_flag MATCHES \"^-I(.*)\")
            list(APPEND wxWidgets_INCLUDE_DIRS \"\${CMAKE_MATCH_1}\")
        elseif(_flag MATCHES \"^-D(.*)\")
            list(APPEND wxWidgets_DEFINITIONS \"\${CMAKE_MATCH_1}\")
        else()
            list(APPEND wxWidgets_CXX_FLAGS \"\${_flag}\")
        endif()
    endforeach()

    # Query libs
    set(_wx_comp_query \"\")
    if(wxWidgets_FIND_COMPONENTS)
        string(REPLACE \";\" \",\" _wx_comp_query \"\${wxWidgets_FIND_COMPONENTS}\")
    else()
        set(_wx_comp_query \"core,base\")
    endif()

    execute_process(
        COMMAND \"\${wxWidgets_CONFIG_EXECUTABLE}\" --libs \${_wx_comp_query}
        OUTPUT_VARIABLE _wx_libs_output
        OUTPUT_STRIP_TRAILING_WHITESPACE
    )
    separate_arguments(wxWidgets_LIBRARIES NATIVE_COMMAND \"\${_wx_libs_output}\")
else()
    file(GLOB_RECURSE _wx_inc \"\${wxWidgets_INSTALL_PREFIX}/include/wx-*/wx/wx.h\")
    if(_wx_inc)
        get_filename_component(_wx_inc_dir \"\${_wx_inc}\" DIRECTORY)
        get_filename_component(_wx_inc_parent \"\${_wx_inc_dir}\" DIRECTORY)
        set(wxWidgets_INCLUDE_DIRS \"\${_wx_inc_parent}\")
    else()
        set(wxWidgets_INCLUDE_DIRS \"\${wxWidgets_INSTALL_PREFIX}/include\")
    endif()
    file(GLOB wxWidgets_LIBRARIES \"\${wxWidgets_INSTALL_PREFIX}/lib/libwx*.a\" \"\${wxWidgets_INSTALL_PREFIX}/lib/libwx*.so\")
endif()

if(NOT TARGET wxWidgets::wxWidgets)
    add_library(wxWidgets::wxWidgets INTERFACE IMPORTED)
    target_include_directories(wxWidgets::wxWidgets INTERFACE \${wxWidgets_INCLUDE_DIRS})
    target_link_libraries(wxWidgets::wxWidgets INTERFACE \${wxWidgets_LIBRARIES})
    if(wxWidgets_DEFINITIONS)
        target_compile_definitions(wxWidgets::wxWidgets INTERFACE \${wxWidgets_DEFINITIONS})
    endif()
    if(wxWidgets_CXX_FLAGS)
        target_compile_options(wxWidgets::wxWidgets INTERFACE \${wxWidgets_CXX_FLAGS})
    endif()
endif()

foreach(comp IN LISTS wxWidgets_FIND_COMPONENTS)
    if(NOT TARGET wx::\${comp})
        add_library(wx::\${comp} INTERFACE IMPORTED)
        target_link_libraries(wx::\${comp} INTERFACE wxWidgets::wxWidgets)
    endif()
endforeach()
if(NOT TARGET wx::wxWidgets)
    add_library(wx::wxWidgets INTERFACE IMPORTED)
    target_link_libraries(wx::wxWidgets INTERFACE wxWidgets::wxWidgets)
endif()
")
endif()

message(STATUS "[wxWidgets Config Generator]: Successfully generated config at ${CONFIG_DIR}")
