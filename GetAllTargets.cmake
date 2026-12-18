# SPDX-License-Identifier: MIT
# Copyright (c) 2026 Patrick Lavoie
# https://github.com/lavoiepatrick/cmake-fetchonce

function(get_all_targets _result _dir)
    get_property(_subdirs DIRECTORY "${_dir}" PROPERTY SUBDIRECTORIES)
    foreach( _subdir IN LISTS _subdirs )
        if( ${_subdir} MATCHES "${CMAKE_CURRENT_SOURCE_DIR}/.*" )
            get_all_targets( ${_result} "${_subdir}" )
        endif( )
    endforeach( )

    set(_targets "")

    get_directory_property(_sub_targets DIRECTORY "${_dir}" BUILDSYSTEM_TARGETS)
    foreach(_target_name ${_sub_targets})
        # Get the type of the target
        get_target_property(_target_type ${_target_name} TYPE)

        # Check the target type and sort accordingly
        if ( "${_target_type}" STREQUAL "EXECUTABLE" )
            list(APPEND _targets ${_target_name})
        elseif( "${_target_type}" MATCHES "_LIBRARY$" )
            # This covers STATIC_LIBRARY, SHARED_LIBRARY, MODULE_LIBRARY, OBJECT_LIBRARY, and INTERFACE_LIBRARY
            list(APPEND _targets ${_target_name})
        endif( )
    endforeach( )

    set(${_result} ${${_result}} ${_targets} PARENT_SCOPE)
endfunction()
