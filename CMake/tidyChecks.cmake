# Initialize global list once
if(NOT DEFINED TIDY_FILENAME)
    set(TIDY_FILENAME "${CMAKE_BINARY_DIR}/tidy.txt" CACHE INTERNAL "Filename with all files to be checked by clang-tidy")
    # Clear the file
    file(WRITE "${TIDY_FILENAME}" "")
endif()

# add all *.h and *.cxx files from parent_dir into txt file for run-clang-tidy
# usage run_code_check(target_name ${CMAKE_CURRENT_LIST_DIR} EXCLUDES ${excludes})
function(run_code_check target parent_dir)
    # parse parameters - files to exclude is the last optional named parameter
    set(options)                       # no boolean flags
    set(oneValueArgs)                  # no single-value args
    set(multiValueArgs EXCLUDES)       # EXCLUDES can take a list
    cmake_parse_arguments(MF "${options}" "${oneValueArgs}" "${multiValueArgs}" ${ARGN})

    file(GLOB_RECURSE SOURCES_CXX "${parent_dir}/*.cxx")
    file(GLOB_RECURSE SOURCES_H "${parent_dir}/*.h")
    set(SOURCES ${SOURCES_CXX} ${SOURCES_H})
    
    list(FILTER SOURCES EXCLUDE REGEX ".*Test\\.*$")
    list(FILTER SOURCES EXCLUDE REGEX ".*\/Testing\/.*")

    foreach(exclude ${MF_EXCLUDES})
        list(FILTER SOURCES EXCLUDE REGEX ".*${exclude}$")
    endforeach()

    # convert file path and remember all of them
    foreach(f IN LISTS SOURCES)
        file(APPEND "${TIDY_FILENAME}" "${f}\n")
    endforeach()
endfunction(run_code_check)
