# this is a local adaptation of vtk_module_test_executable that:
# Extract all dependencies registered inside vtk.module and link the them.
#    This simplify unit test projects and put almost all dependencies into single place
# Usage:
#    ts_module_catch2_test_executable(${TARGET_TEST_NAME} ${test_sources})
function (ts_module_catch2_test_executable name mem_test_enabled)

  include(Catch)
  # no idea why this is required and not inherited from the main CMakeLists.txt?
  #???? 
  # I dont know 
  set(CMAKE_CXX_STANDARD 20)
  set(CMAKE_CXX_STANDARD_REQUIRED ON)
  #???? 

  set(sources ${ARGN})

  if(NOT EMSCRIPTEN AND NOT WIN32 AND ${mem_test_enabled})
    add_test(NAME "${name}_mem_test"
      COMMAND valgrind
        --error-exitcode=1
        --tool=memcheck
        --leak-check=full
        --errors-for-leak-kinds=definite
        --show-leak-kinds=definite $<TARGET_FILE:${name}>
      WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR})

  endif()

  add_executable("${name}")
  target_sources("${name}"
    PRIVATE
       ${sources})
  get_property(test_depends GLOBAL
    PROPERTY "_vtk_module_${_vtk_build_test}_test_depends")

  target_link_libraries("${name}"
    PRIVATE
      "${_vtk_build_test}"
      ${test_depends})
  #if (CMAKE_SYSTEM_NAME STREQUAL "Emscripten")
#    target_link_libraries("${name}"
#      PRIVATE
#        VTK::vtkWebAssemblyTestLinkOptions)
#  endif ()
  vtk_module_autoinit(
    TARGETS "${name}"
    MODULES "${_vtk_build_test}"
            ${test_depends})

  # this is all about using Catch2 next to VTK test infrastructure
  target_link_libraries(${name} PRIVATE Catch2::Catch2WithMain)

  # we are not in CXX subfolder but need to be in DATA subfolder
  set(_dst_test_data_dir "${CMAKE_CURRENT_BINARY_DIR}/TestData/")
  file(GLOB_RECURSE testdata "../Data/*")
  foreach(testdata ${testdata})
    file(COPY "${testdata}" DESTINATION "${_dst_test_data_dir}")
  endforeach()

  # in case we have TestData - we need to pass extra parameter to emscripten_test_flags
  if (EMSCRIPTEN)
    if (EXISTS "${_dst_test_data_dir}")
      emscripten_test_flags(${name} TestData)

      # by default, wasm, generated js and generated .data file appears in inside ${CMAKE_CURRENT_BINARY_DIR}
      #    like build/Linux/wasm/ThreeShape.VTK/IO/TMX/Testing/Cxx
      # but vtkModule change runtime directory (see ${CMAKE_RUNTIME_OUTPUT_DIRECTORY})
      #    like build/Linux/wasm/ThreeShape.VTK/bin
      # And unit test run failed to find .data file, so, we need to set current directory for the test to CMAKE_RUNTIME_OUTPUT_DIRECTORY
      # if you remove this line - your build will fails for wasm. to investigate  use `cmake --build --preset wasm --parallel 1 --verbose`
      catch_discover_tests(${name}
        REPORTER junit
        WORKING_DIRECTORY "${CMAKE_RUNTIME_OUTPUT_DIRECTORY}")
      return()
    else()
      emscripten_test_flags(${name})
    endif()
  endif() # EMSCRIPTEN

  catch_discover_tests(${name}
    REPORTER junit
  )

endfunction ()
