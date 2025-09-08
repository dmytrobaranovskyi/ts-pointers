# because we re-use the same code in all our test cmakelist.txt,
# some part of it has been moved and could be just inclulded:
# - setup test wasm file to be build
# - copy unit test related files to the build directory
# - build it using `npm ci` (if needed)
# - running all unit tests js files

include(tsCopyFiles)
include(tsNode)
include(tsEmscriptenFlags)

function(test_embinding TARGET_TEST_NAME WASM_TEST_MODULE_NAME test_js_files other_files)

  # check for all required variables to be defined
  if (NOT DEFINED TARGET_TEST_NAME)
    message(FATAL_ERROR "TARGET_TEST_NAME - vadiable is not defined")
  endif()
  if (NOT DEFINED WASM_TEST_MODULE_NAME)
    message(FATAL_ERROR "WASM_TEST_MODULE_NAME - vadiable for wasm module name (referenced from JS) is not defined")
  endif()
  if (NOT DEFINED other_files)
    message(FATAL_ERROR "other_files - list of files to be copied to the build folder is not defined")
  endif()
  if (NOT DEFINED test_js_files)
    message(FATAL_ERROR "test_js_files - list of unit test JS files variable is not defined")
  endif()

  # include global CTest stuff
  include(CTest)
  enable_testing()

  # setup linking into wasm options
  set(test_emscripten_link_options)
  set(test_emscripten_debug_options)
  set(test_emscripten_optimization_flags)

  # We are not using this yet. Everything is at the linker stage
  set(test_emscripten_compile_options)
  
  ts_set_emscripten_debug_flags(${WebCAD_TEST_DEBUG} test_emscripten_debug_options)
  ts_set_emscripten_optimization_flags(${WebCAD_TEST_OPTIMIZATION} test_emscripten_optimization_flags test_emscripten_link_options)

  # TODO: We should organize how we set link options!!! Here you can use lto (we don't)
  
  list(APPEND test_emscripten_compile_options
    "-fwasm-exceptions")

  list(APPEND test_emscripten_link_options
    "-lembind"
    "-sMODULARIZE=1"
    "-sEXPORT_ES6=1"
    "-g1" # just to have non-single line JS next to unit tests wasm
    "-sEXPORTED_RUNTIME_METHODS=['addFunction', 'allocateUTF8', 'FS', 'cwrap', 'HEAP8', 'HEAPU8', 'HEAP16', 'HEAPU16', 'HEAP32', 'HEAPU32', 'HEAPF32', 'HEAPF64']" # run_vtkArrayMarshallAndRehydrate.js use all heaps
    "-sEXPORTED_FUNCTIONS=['_malloc', '_free']" 
    #"-sERROR_ON_UNDEFINED_SYMBOLS=0" # TBD
    "-sINCLUDE_FULL_LIBRARY" # needed for presence of addFunction. TODO: Can we avoid this to make binary smaller?
    "-sALLOW_TABLE_GROWTH=1" # Table needs to grow if we can define functions at runtime.  
    "-sALLOW_MEMORY_GROWTH=1"
    "-sEXPORT_NAME=${WASM_TEST_MODULE_NAME}"
    "${emscripten_optimization_flags}"
    "-fwasm-exceptions")

  if (WebCAD_ENABLE_THREADING STREQUAL "ON")
    list(APPEND test_emscripten_link_options
      "-sINITIAL_MEMORY=256MB"
      "-pthread"
      "--enable-bulk-memory"
      "-sUSE_PTHREADS=1"
      "-sSTACK_SIZE=262144"
      "-sSHARED_MEMORY=1")
  endif()
  
  # NOTE: Multi-Config does not supporting this
  # optionally copy all data required for the tests
  IF(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/TestData")
    list(APPEND test_emscripten_link_options 
      "-sFORCE_FILESYSTEM=1"
      "SHELL:-s --preload-file TestData"
    )

    # also TestData directory
    set(copyTestDataTarget ${TARGET_TEST_NAME}_copyTestData)

    # NOTE: Multi-Config does not supporting this
    add_custom_target(${copyTestDataTarget}
      ALL
      COMMAND 
        ${CMAKE_COMMAND} -E copy_directory
          "${CMAKE_CURRENT_SOURCE_DIR}/TestData" "${CMAKE_CURRENT_BINARY_DIR}/TestData/"
        )
    message(VERBOSE "Copy test data folder to ${CMAKE_CURRENT_BINARY_DIR}/TestData")

    add_dependencies(${TARGET_TEST_NAME} ${copyTestDataTarget})
  endif()

  target_link_options(${TARGET_TEST_NAME}
    PRIVATE
      ${test_emscripten_link_options}
      ${test_emscripten_optimization_flags}
      ${test_emscripten_debug_options}
  )

  # setup compilation options
  target_compile_options(${TARGET_TEST_NAME}
    PRIVATE
      ${test_emscripten_compile_options}
      ${test_emscripten_optimization_flags}
      ${test_emscripten_debug_options})

  ts_copy_files(${TARGET_TEST_NAME} JavaScript "${test_js_files}")
  ts_copy_files(${TARGET_TEST_NAME} Other "${other_files}")

  # Initialize node using npm ci or npm install
  ts_initialize_node(${TARGET_TEST_NAME})  
  
  # NOTE: Multi-Config does not supporting this
  # register all unit tests.
  foreach(javascript_file ${test_js_files})
    add_test(NAME ${javascript_file}
      COMMAND
        ${CMAKE_CROSSCOMPILING_EMULATOR} ${javascript_file}
      WORKING_DIRECTORY
        ${CMAKE_CURRENT_BINARY_DIR})
  endforeach()

endfunction()
