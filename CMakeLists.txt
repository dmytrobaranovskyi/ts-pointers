cmake_minimum_required(VERSION 3.20)   # 3.20+ = good Emscripten 
project(BabylonEditor LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(DCMAKE_EXPORT_COMPILE_COMMANDS ON)
set(SOLUTION_ENABLE_THREADING OFF)

list(APPEND CMAKE_MODULE_PATH "${CMAKE_CURRENT_SOURCE_DIR}/CMake")
list(APPEND CMAKE_PREFIX_PATH "${CMAKE_CURRENT_SOURCE_DIR}/build/eigen3-build")


add_library(build INTERFACE)
add_library(WebCAD::build ALIAS build)

# include(CMakeDependentOption)
# include(FetchContent)
# include(CompilerFlags)



# FetchContent_Declare(
#   zlib
#   URL https://github.com/madler/zlib/archive/refs/tags/v1.3.1.tar.gz
# )

# FetchContent_MakeAvailable(zlib)


# if(TARGET zlib)
#   add_library(ZLIB::ZLIB ALIAS zlib)
# elseif(TARGET zlibstatic)
#   add_library(ZLIB::ZLIB ALIAS zlibstatic)
# endif()

# include(FetchContent)

  # function(AddTSLib libs)
    
  #   set(GIT_REPO git@github.com:3ShapeInternal/ThreeShape.Geometry3D.DataStructures.CPP.git)

  #   FetchContent_Populate(
  #       CppDataStructures3D
  #       GIT_REPOSITORY ${GIT_REPO}
  #       GIT_TAG        v2.0.0
  #   )
  #   set(BUILD_TESTING OFF)
  #   add_library(buildSettings ALIAS build)

  #   foreach(lib IN LISTS ${libs})
  #     add_subdirectory(${cppdatastructures3d_SOURCE_DIR}/${lib} ${cppdatastructures3d_BINARY_DIR}/${lib})
  #     endforeach()
  # endfunction()


set(PROJECT_NAME "Scultor")


# set(tsLibs 
#     ThreeShape.Porting
#     ThreeShape.Diagnostics
#     ThreeShape.ColorSpaces
#     ThreeShape.DataStructures
#     ThreeShape.Strings
#     ThreeShape.Errors
#     ThreeShape.Geometry3D.DataStructures
#     ThreeShape.Geometry3D.DataStructures.FileHandling
#     ThreeShape.IO
#     ThreeShape.ArithmeticCoding
#     ThreeShape.FileFormats.Tmx
#     ThreeShape.Geometry3D.MeshColorDataStructures
#     ThreeShape.Geometry3D.DataStructures.Versioning
# )

# set(EIGEN_REPO https://gitlab.com/libeigen/eigen.git)
#     FetchContent_Populate(
#     Eigen3
#     GIT_REPOSITORY ${EIGEN_REPO}
#     GIT_TAG        3.4.0
# )


# find_package(Eigen3 CONFIG REQUIRED)

# if (NOT Eigen3_FOUND)
#   message(FATAL_ERROR "Eigen3 not found")
# endif()


add_executable(${PROJECT_NAME}
    src/sculpt.cpp
    src/mesh.hpp
    src/gmath.hpp
)

# target_link_libraries(${PROJECT_NAME}  PRIVATE ZLIB::ZLIB)
# target_link_libraries (${PROJECT_NAME} Eigen3::Eigen)
# target_link_libraries (${PROJECT_NAME} ThreeShape.FileFormats.Tmx)
# target_link_libraries (${PROJECT_NAME} ThreeShape.Geometry3D.DataStructures)
# target_link_libraries (${PROJECT_NAME} ThreeShape.Geometry3D.DataStructures.FileHandling)

# if(ZLIB_FOUND)
#     include_directories(${ZLIB_INCLUDE_DIRS})
#     target_link_libraries(${PROJECT_NAME} ${ZLIB_LIBRARIES})
# else()
#     message(FATAL_ERROR "ZLIB not found. Please install it or provide ZLIB_ROOT.")
# endif()

# AddTSLib(tsLibs)


# target_include_directories(${PROJECT_NAME} PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/include)

if(EMSCRIPTEN)
    message(STATUS "Emscripten defined")
    set_target_properties(${PROJECT_NAME} PROPERTIES SUFFIX ".js")
    target_compile_options(${PROJECT_NAME} PRIVATE
    "-g"
    "-pthread"
    "--bind"
    "-sUSE_PTHREADS=1"
    "-sALLOW_MEMORY_GROWTH=1"
    "-sEXPORT_ES6=1"
    "-sMODULARIZE=1"
    "-sEXPORT_NAME=${PROJECT_NAME}"
    "-sIMPORTED_MEMORY=1"
    "-sINITIAL_MEMORY=2GB" )

    target_link_options(${PROJECT_NAME} PRIVATE
        -pthread
        -fwasm-exceptions
        --bind
        "-sALLOW_MEMORY_GROWTH=1"
        "-sEXPORT_ES6=1"
        "-sMODULARIZE=1"
        "-sEXPORT_NAME=${PROJECT_NAME}"
        "-sEXPORTED_FUNCTIONS=['_malloc','_free', 'ccall']"
        "-sIMPORTED_MEMORY=1"
        "-sEXPORTED_RUNTIME_METHODS=['HEAPF32', 'HEAPU32']")

else()

    target_compile_options(${PROJECT_NAME} PRIVATE
    "-g"
    "-O0"
    "-pthread")

#  target_link_options(${PROJECT_NAME} PRIVATE
#      -pthread )
 endif()

add_custom_command(TARGET ${PROJECT_NAME} POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
            ${CMAKE_SOURCE_DIR}/build/${PROJECT_NAME}.wasm
            ${CMAKE_SOURCE_DIR}/build/${PROJECT_NAME}.js
            ${CMAKE_SOURCE_DIR}/src
)


