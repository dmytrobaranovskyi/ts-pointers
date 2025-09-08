# register global variable in cache BUILD_TESTING
# all other tests should just re-use this value
# All tests are enabled by default (as it does not make sense to build solution without testing it)
set(BUILD_TESTING "ON" CACHE STRING "Build all unit tests")

# Include CTest at the root to facilitate ctest at the top build folder
include(CTest)
# At the moment we only test the presence of Catch2
find_package(Catch2)

if (NOT Catch2_FOUND)
  message(FATAL_ERROR "Catch2 is not available")
endif()
