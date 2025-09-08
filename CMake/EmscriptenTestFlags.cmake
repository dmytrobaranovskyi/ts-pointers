function(emscripten_test_flags TARGET_NAME)
  # Usage: emscripten_test_flags(target_name enable_test_data)
  #
  # if the enable_test_data (any value) is present, the test data is
  # assumed to be located in a folder TestData.
  #
  # TODO: We should make some fancy macro, but atleast this is better than poluting
  #       all CMakeLists.txt files
  #

  
  if (NOT EMSCRIPTEN)
    return()
  endif()
  set(options ${ARGN})
  set(emscripten_link_options)
  set(emscripten_compile_options)
  set(emscripten_debug_options)

  
  include(CompilerFlags)
  include(tsEmscriptenFlags)
  
  # # Set optimization and debug (as a start)
  ts_set_emscripten_optimization_flags(${WebCAD_TEST_OPTIMIZATION} emscripten_optimizations emscripten_link_options)
  ts_set_emscripten_debug_flags(${WebCAD_TEST_DEBUG} emscripten_debug_options )


  # TODO: Set also compile flags systematically
  
  list(APPEND emscripten_link_options
    "SHELL:-fwasm-exceptions"    # Some test rely on throwing exception. When
			    # dealing with ABI's this is bad practice.
    "SHELL:-s ASSERTIONS=1" # This makes linker assert stuff so we can see what is wrong
    "SHELL:-sALLOW_MEMORY_GROWTH=1" # When loading files, we need this
  )
  foreach (option ${options})
    list(APPEND emscripten_link_options
      "SHELL:-s --preload-file ${option}") # The folder that we keep our test data in    
  endforeach()
  
  list(APPEND emscripten_compile_options
    "SHELL:-fwasm-exceptions"
  )

  if(WebCAD_ENABLE_THREADING)
    add_mt_flags()
    list(APPEND emscripten_compile_options ${mt_flags})

    list(APPEND emscripten_link_options
      "-pthread"
      "--enable-bulk-memory"
      "SHELL:-s USE_PTHREADS=1"
      "SHELL:-s PTHREAD_POOL_SIZE=2"
      "-sENVIRONMENT=node,worker"
      "-sINITIAL_MEMORY=256MB")
  endif()

  target_compile_options(${TARGET_NAME}
    PUBLIC
    ${emscripten_compile_options}
    ${emscripten_optimizations}
    ${emscripten_debug_options}
  )

  target_link_options(${TARGET_NAME}
    PUBLIC
    ${emscripten_link_options}
    ${emscripten_optimizations}
    ${emscripten_debug_options}
  )
endfunction()
