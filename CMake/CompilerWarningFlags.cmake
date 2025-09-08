# This module requires CMake 3.19 features (the `CheckCompilerFlag`
# module). Just skip it for older CMake versions.
if (CMAKE_VERSION VERSION_LESS "3.19")
  return ()
endif ()

# Until that we are using clang everywhere, we set warnings explicitly when using Visual Studio
if (MSVC)
  # Disable deprecation warnings for standard C and STL functions in VS2015+ and later
  add_definitions(-D_CRT_SECURE_NO_DEPRECATE -D_CRT_NONSTDC_NO_DEPRECATE -D_CRT_SECURE_NO_WARNINGS)
  add_definitions(-D_SCL_SECURE_NO_DEPRECATE -D_SCL_SECURE_NO_WARNINGS)

  # Level 4 includes signed/unsigned mismatch
  target_compile_options(build INTERFACE "-W3")
  return()
endif()

include(CheckCompilerFlag)
function (ts_add_flag flag)
  foreach (lang IN LISTS ARGN)
    check_compiler_flag("${lang}" "${flag}" "ts_have_compiler_flag-${lang}-${flag}")
    if (ts_have_compiler_flag-${lang}-${flag})
      if (TARGET build)
	target_compile_options(build
          INTERFACE
          "$<BUILD_INTERFACE:$<$<COMPILE_LANGUAGE:${lang}>:${flag}>>")
      endif ()
    endif()
  endforeach ()
endfunction ()

# Add compiler warning flags just when building this project via
# the BUILD_INTERFACE genex. Note this has to be INTERFACE or PUBLIC to
# propagate to other targets, e.g.
#
# target_link_libraries(library INTERFACE/PUBLIC build)
#
if (NOT ${PROJECT_NAME}_DISABLE_WARNINGS)
  set(langs CXX)
  # We start by enabling warnings
  ts_add_flag(-Wall ${langs})
  ts_add_flag(-Wextra ${langs})
  ts_add_flag(-Wshade ${langs})
  ts_add_flag(-Wformat=2 ${langs})
  ts_add_flag(-Wunused ${langs})

  # Then we remove warnings
  ts_add_flag(-Wno-sign-compare ${langs})
  # removing semicolumn after vtkTypeMacro conflicts with VTK hierarchy generator...
  ts_add_flag(-Wno-extra-semi ${langs})
endif()
