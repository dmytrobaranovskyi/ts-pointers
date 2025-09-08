#[==[.rst:

.. cmake:command:: ts_set_emscripten_optimization_flags

  |module-internal|

  The :cmake:command:`ts_set_emscripten_optimization_flags` function is provided to assist in
  setting optimization flags

  .. code-block:: cmake
    ts_set_emscripten_optimization_flags(
      OPTIMIZATION_LEVEL            <string>
      OUTPUT_OPTIMIZATION_FLAGS     <string>
      OUTPUT_LINK_OPTIONS           <string>

  Notes:
    - only gcc (not clang) support "-falign-data=16", which will speed up things, but
      we cannot use it.
    - The option -ffast-math gives a dead-lock in WASM, so we do not use it
#]==]
function(ts_set_emscripten_optimization_flags optimization_level optimization_flags link_options)
  
  if (${optimization_level} STREQUAL "NO_OPTIMIZATION")
    set(${optimization_flags} "-O0" PARENT_SCOPE)
  elseif (${optimization_level} STREQUAL "LITTLE")
    set(${optimization_flags} "-O1" PARENT_SCOPE)
  elseif (${optimization_level} STREQUAL "MORE")
    set(${optimization_flags} "-O2" PARENT_SCOPE)
  elseif (${optimization_level} STREQUAL "BEST")
    list(APPEND ${optimization_flags} "-O3")
    # list(APPEND ${optimization_flags} "-msimd128") TODO: Experiment with this
    list(APPEND ${optimization_flags} -Wno-pthreads-mem-growth)
    set(${optimization_flags} "${${optimization_flags}}" PARENT_SCOPE)
  elseif (${optimization_level} STREQUAL "SMALL")
    set(${optimization_flags} "-Os" PARENT_SCOPE)
  elseif (${optimization_level} STREQUAL "SMALLEST")
    set(${optimization_flags} "-Oz" PARENT_SCOPE)
  elseif (${optimization_level} STREQUAL "SMALLEST_WITH_CLOSURE")
    set(${optimization_flags} "-Oz" PARENT_SCOPE)
    list(APPEND ${link_options} "--closure 1")
    set(${link_options} "${${link_options}}" PARENT_SCOPE)
  endif()
endfunction()

#[==[.rst:

.. cmake:command:: ts_set_emscripten_debug_flags

  |module-internal|

  The :cmake:command:`ts_set_emscripten_debug_flags` function is provided to assist in
  setting debug flags

  .. code-block:: cmake
    ts_set_emscripten_debug_flags(
      DEBUG_LEVEL                 <string>
      OUTPUT_DEBUG_OPTIONS        <string>)

#]==]
function(ts_set_emscripten_debug_flags debug_level debug_options)
  
  set(flags)

  if(${debug_level} STREQUAL "NONE")
    list(APPEND flags
    "-g0")
  elseif(${debug_level} STREQUAL "READABLE_JS")
    list(APPEND flags
    "-g1")
  elseif(${debug_level} STREQUAL "PROFILE")
    list(APPEND flags
    "-g2")
  elseif(${debug_level} STREQUAL "DEBUG_NATIVE")
    list(APPEND flags
    "-g3")
  elseif(${debug_level} STREQUAL "SOURCE_MAPS")
    list(APPEND flags
    "-gsource-map")
  endif()
  
  set(${debug_options} ${flags} PARENT_SCOPE)
  
  endfunction()
