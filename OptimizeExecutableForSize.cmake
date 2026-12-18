# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

# Usage:
#   optimize_executable_for_size(<target>)
# Applies compiler & linker flags for minimal binary size across major platforms.

function(optimize_executable_for_size target)
    if (NOT TARGET ${target})
        message(FATAL_ERROR "Target '${target}' not found")
    endif()

    # Common flags
    target_compile_options(${target} PRIVATE
        -Os                   # Optimize for size
        -fdata-sections       # Place each data item in its own section
        -ffunction-sections   # Place each function in its own section
    )

    # Link-time optimization
    include(CheckIPOSupported)
    check_ipo_supported(RESULT ipo_supported OUTPUT ipo_msg)
    if (ipo_supported)
        set_property(TARGET ${target} PROPERTY INTERPROCEDURAL_OPTIMIZATION TRUE)
    else()
        message(WARNING "IPO not supported: ${ipo_msg}")
    endif()

    # Platform-specific adjustments
    if (CMAKE_SYSTEM_NAME STREQUAL "Linux")
        target_link_options(${target} PRIVATE
            -Wl,--gc-sections     # Remove unused sections
            -s                    # Strip symbols
            -Wl,--strip-all
        )

    elseif (CMAKE_SYSTEM_NAME STREQUAL "Darwin") # macOS or iOS
        target_compile_options(${target} PRIVATE
            -Oz                   # Aggressive size optimization
        )
        target_link_options(${target} PRIVATE
            -dead_strip           # Remove unused code/data
        )
        # iOS-specific minimal binary tweaks
        if (CMAKE_OSX_SYSROOT MATCHES "iphoneos")
            target_link_options(${target} PRIVATE
                -Wl,-dead_strip_dylibs
            )
        endif()

    elseif (WIN32)
        target_compile_options(${target} PRIVATE
            /Os /Gy
        )
        target_link_options(${target} PRIVATE
            /OPT:REF /OPT:ICF     # Fold identical COMDATs and remove unused
            /INCREMENTAL:NO
            /DEBUG:NONE
        )

    elseif (CMAKE_SYSTEM_NAME STREQUAL "Android")
        target_compile_options(${target} PRIVATE
            -Oz
        )
        target_link_options(${target} PRIVATE
            -Wl,--gc-sections -Wl,--strip-all
        )

    elseif (CMAKE_SYSTEM_NAME MATCHES "Wii|Nintendo")
        target_compile_options(${target} PRIVATE
            -Os -ffunction-sections -fdata-sections
        )
        target_link_options(${target} PRIVATE
            -Wl,--gc-sections
        )

    else()
        message(WARNING "Unknown platform for ${target}, applying generic size optimization")
        target_link_options(${target} PRIVATE
            -Wl,--gc-sections -s
        )
    endif()

    # Strip binary after build (optional)
    add_custom_command(TARGET ${target} POST_BUILD
        COMMAND ${CMAKE_STRIP} $<TARGET_FILE:${target}>
        COMMENT "Stripping symbols from ${target} to reduce size"
        VERBATIM
    )
endfunction()
