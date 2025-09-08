#[==[.rst:

.. cmake:command:: ts_set_emscripten_defaults

  Set default emscripten settings for debug and optimization

  The :cmake:command:`ts_set_emscripten_defaults` function is provided to define options
  for different levels of optimization and debug

  .. code-block:: cmake
    ts_set_emscripten_defaults(PROJECT_NAME)

  It adds CMake options, which can be set from outside and with default values for
  CMAKE_BUILD_TYPE=Release and CMAKE_BUILD_TYPE=Debug. The options are named:

  ${PROJECT}_DEBUG
  ${PROJECT}_OPTIMIZATION (link optimization, which is the most important)

  ${PROJECT}_TEST_DEBUG
  ${PROJECT}_TEST_OPTIMIZATION (link optimization, which is the most important)
  
  They are only used for Emscripten.

#]==]

# Defaults used for configurations. We don't use the variables for linux, but we set
# them always

# Note this does not support multi-configuration - or for
# multi-configuration variables must be set in preset, since these
# configurations are just made using global variables in the
# cache. When we get to support Multi-configuration, we can define
# real configuration types.

# Default configurations
set(_DEFAULT_RELEASE_DEBUGLEVEL                 SOURCE_MAPS)
set(_DEFAULT_RELEASE_OPTIMIZATION               BEST)
set(_DEFAULT_DEBUG_DEBUGLEVEL                   SOURCE_MAPS)
set(_DEFAULT_DEBUG_OPTIMIZATION                 NO_OPTIMIZATION)

# Default test configurations
set(_DEFAULT_TEST_RELEASE_DEBUGLEVEL            READABLE_JS)
set(_DEFAULT_TEST_RELEASE_OPTIMIZATION          NO_OPTIMIZATION)
set(_DEFAULT_TEST_DEBUG_DEBUGLEVEL              READABLE_JS)
set(_DEFAULT_TEST_DEBUG_OPTIMIZATION            NO_OPTIMIZATION)

# Define reusable lists for optimization
set(_OPTIMIZATION_LEVELS
  NO_OPTIMIZATION       # -O0
  LITTLE                # -O1
  MORE                  # -O2
  BEST                  # -O3
  SMALL                 # -Os
  SMALLEST              # -Oz
  SMALLEST_WITH_CLOSURE # -Oz --closure 1
)

# Define reusable lists for debuginfo
set(_DEBUG_LEVELS
  NONE              # -g0
  READABLE_JS       # -g1
  PROFILE           # -g2
  DEBUG_NATIVE      # -g3
  SOURCE_MAPS
)

function(ts_set_emscripten_defaults project_name)
  # Check and set the default optimization value based on the build type
  if (CMAKE_CONFIGURATION_TYPES)
    message("This is a multi-configuration build, so defaults are not set using CMAKE_BUILD_TYPE\n")
    message("\tYou can set options:\n"
      "\t-D${project_name}_DEBUG=\n"
      "\t-D${project_name}_OPTIMIZATION=\n")
  else()
    message("This is a normal build for configuration ${CMAKE_BUILD_TYPE}")
  endif()

  # Define a helper macro to avoid repetition
  macro(set_project_option option_name default_value description valid_values)
    if (NOT DEFINED CACHE{${option_name}})
      set(${option_name} ${default_value} CACHE STRING "${description} (default: ${default_value})")
    endif()
    set_property(CACHE ${option_name} PROPERTY STRINGS ${valid_values})
  endmacro()

  #message(WARNING "BUILD type: ${CMAKE_BUILD_TYPE}")
  set(_default_optimization)
  set(_default_debug_level)
  set(_default_test_optimization)
  set(_default_test_debug_level)
  
  if(${CMAKE_BUILD_TYPE} STREQUAL "Release") 
    set(_default_optimization ${_DEFAULT_RELEASE_OPTIMIZATION})
    set(_default_debug_level ${_DEFAULT_RELEASE_DEBUGLEVEL})
    set(_default_test_optimization ${_DEFAULT_TEST_RELEASE_OPTIMIZATION})
    set(_default_test_debug_level ${_DEFAULT_TEST_RELEASE_DEBUGLEVEL})
  else() 
    set(_default_optimization ${_DEFAULT_DEBUG_OPTIMIZATION})
    set(_default_debug_level ${_DEFAULT_DEBUG_DEBUGLEVEL}) 
    set(_default_test_optimization ${_DEFAULT_TEST_DEBUG_OPTIMIZATION})
    set(_default_test_debug_level ${_DEFAULT_TEST_DEBUG_DEBUGLEVEL})
  endif()

  set_project_option(${project_name}_OPTIMIZATION 
    ${_default_optimization}
    "Link optimization level for ${project_name}"
    "${_OPTIMIZATION_LEVELS}"
  )

  set_project_option(${project_name}_DEBUG 
    ${_default_debug_level}
    "Debug level for ${project_name}" 
    "${_DEBUG_LEVELS}"
  )

  set_project_option(${project_name}_TEST_OPTIMIZATION
    ${_default_test_optimization}
    "Link optimization level for ${project_name} (test)" 
    "${_OPTIMIZATION_LEVELS}"
  )


  set_project_option(${project_name}_TEST_DEBUG
    ${_default_test_debug_level}
    "Debug level for ${project_name} (test)" 
    "${_DEBUG_LEVELS}"
  )


 
  # Programs
  message("Default for Emscripten targets (if any)")
  message("${project_name}_DEBUG=${${project_name}_DEBUG}")
  message("${project_name}_OPTIMIZATION=${${project_name}_OPTIMIZATION}")

  # Unit tests
  message("Default for Emscripten test targets (if any)")
  message("${project_name}_TEST_DEBUG=${${project_name}_TEST_DEBUG}")
  message("${project_name}_TEST_OPTIMIZATION=${${project_name}_TEST_OPTIMIZATION}")
endfunction()


