# build is an empty interface library linked to all targets
target_compile_features(build INTERFACE cxx_std_20)

if (EMSCRIPTEN AND WebCAD_ENABLE_THREADING)
  target_compile_options(build
    INTERFACE
    "-Wno-pthreads-mem-growth" # Do not allow workers to grow memory
    "-pthread"                 # Needed if accessed by pthreads
    "-matomics"                # Needed through compilation unit
    "-mbulk-memory"            # Apparently threads and bulk-memory must go hand-in-hand
   
  )           
endif()


set(flags)

if(${CMAKE_BUILD_TYPE} STREQUAL "Release")
    list(APPEND flags "-pedantic")
endif()

if (EMSCRIPTEN)

  list(APPEND flags "-fwasm-exceptions")

  # VTK now is build with -fwasm-exceptions, so we need to use the same. See VTK Merge requests 12143 and 12175
  target_compile_options(build
    INTERFACE
      ${flags}
      )
  target_link_options(build
    INTERFACE
      "-fwasm-exceptions")
endif()

function(add_mt_flags)

    if(NOT WebCAD_ENABLE_THREADING)
        message("Single thread build")
        return()
    endif()

    set(mt_flags 
        "-pthread"
        "-matomics"
        "-mbulk-memory"
        "-sUSE_PTHREADS=1"
        PARENT_SCOPE
    )
endfunction()



