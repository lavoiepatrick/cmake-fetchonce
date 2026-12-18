# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

set( ENABLE_ASAN OFF CACHE BOOL "Enable AddressSanitizer (ASan) for tests" FORCE )

function( target_enable_asan TARGET )
    if( NOT ENABLE_ASAN )
        return( )
    endif( )

    # Only add for GCC / Clang (and compatible compilers). Skip MSVC.
    if( MSVC )
        message( WARNING "ASan requested but MSVC detected — MSVC requires special MSVC/VS builds; ASan flags will NOT be added." )
        return( )
    endif( )


    # Add compile flags
    target_compile_options( ${TARGET} PRIVATE
        -fsanitize=address
        -fno-omit-frame-pointer
        -g
        )

    # Add link flags
    target_link_options( ${TARGET} PRIVATE
        -fsanitize=address
        )

    # Also set visibility for sanitizer to work well with shared libs if any
    target_compile_options( ${TARGET} PRIVATE -fno-sanitize-recover=all )
endfunction( )
