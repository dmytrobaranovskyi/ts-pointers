function(parse_tag input_tag output)
    string(REGEX MATCH "^v[0-9]+\\.[0-9]+\\.[0-9]+(-.*)?$" matched "${input_tag}")

    if(matched STREQUAL "${input_tag}")
        set(${output} "${input_tag}" PARENT_SCOPE)
    else()
        set(${output} "" PARENT_SCOPE)
    endif()
endfunction()


# Get version from Git tag
execute_process(
    COMMAND git describe --tags --match "v*"  # this output tag or tag-number of commit since it
    WORKING_DIRECTORY ${CMAKE_SOURCE_DIR}
    OUTPUT_VARIABLE GIT_TAG
    OUTPUT_STRIP_TRAILING_WHITESPACE
)

if (NOT GIT_TAG)
  # just a default version
  set(GIT_TAG "v0.1.0-unknown_history")
endif()

# extract version from git tag (remove starting "v" and split using "." and "-"
string(REGEX REPLACE "^v" "" VERSION_STRING "${GIT_TAG}")
string(REGEX REPLACE "[.-]" ";" VERSION_LIST "${VERSION_STRING}")
list(GET VERSION_LIST 0 TS_MAJOR_VERSION)
list(GET VERSION_LIST 1 TS_MINOR_VERSION)
list(GET VERSION_LIST 2 TS_PATCH_VERSION)

parse_tag(${GIT_TAG} TAG)

message("Parsed tag ${TAG}")
message("Environment var: $ENV{IS_OFFICIAL}")


if("$ENV{IS_OFFICIAL}" STREQUAL "1" AND NOT ${TAG} STREQUAL "")
   set(TS_IS_OFFICIAL 1)
   message("Official release build")
 endif()

string(TIMESTAMP timestring %Y-%m-%dT%H:%M:%S.000Z UTC)
set(TS_SHORT_VERSION "${TS_MAJOR_VERSION}.${TS_MINOR_VERSION}")
set(TS_VERSION "${TS_SHORT_VERSION}.${TS_PATCH_VERSION}")

set(ts_version_suffix "")
if (TS_VERSIONED_INSTALL)
  set(ts_version_suffix "-${TS_SHORT_VERSION}")
endif ()

set(TS_TWEAK_VERSION ${timestring})

message(STATUS "Project version '${TS_VERSION}'")



