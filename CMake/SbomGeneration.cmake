# =============================================================================
# SBOM (SOFTWARE BILL OF MATERIALS) GENERATION WITH VTK INTEGRATION
# =============================================================================
# This module provides SBOM generation functionality specifically for WebCAD
# with automatic VTK module detection and SPDX file integration.
#
# SBOM GENERATION:
# This only runs for WebAssembly/Linux builds where:
# - All VTK targets are built and available for introspection
# - VTK SPDX files are available in the correspondent(like Wasm32) artifact directory
#   (this folder could be found as VTK_DIR/../../../share/doc/VTK/spdx)
# - Comprehensive dependency tracking is required for web deployment
# - License compliance is critical for distributed web applications
#
# =============================================================================


function(_webcad_copy_3rdparty_spdx)
  # Copy all 3rd party SPDX files to the sbom/3rdparty directory
  set(SBOM_OUTPUT_DIR "${CMAKE_BINARY_DIR}/sbom")
  set(SBOM_SEARCH_DIR "${CMAKE_PREFIX_PATH}/sbom")
  message(STATUS "Collecting 3rd party SPDX files from ${SBOM_SEARCH_DIR}...")

  # Copy all SPDX files from the VTK directory
  file(GLOB_RECURSE spdx_files "${SBOM_SEARCH_DIR}/*.spdx")
  foreach(spdx_file ${spdx_files})
    get_filename_component(file_name ${spdx_file} NAME)
    file(COPY ${spdx_file} DESTINATION "${SBOM_OUTPUT_DIR}/${file_name}")
  endforeach()
endfunction()



# Copy all VTK SPDX files to the our sbom/vtk directory
# this is the simplest way of using them for now
# later we need to join them together according to the SPDX spec
function(_webcad_copy_vtk_spdx)
  message(STATUS "Collecting VTK SPDX files...")

  # Find the cmake-sbom installation from the main build
  set(VTK_SPDX_DIR "${VTK_DIR}/../../../share/doc/VTK/spdx")
  file(REAL_PATH "${VTK_SPDX_DIR}" VTK_SPDX_DIR)
  # current bin directory is sbom_finalize_temp subfolder
  message("VTK_DIR = ${VTK_DIR}")
  message("VTK_SPDX_DIR = ${VTK_SPDX_DIR}")

  # Complete SBOM generation process
  set(SBOM_OUTPUT_DIR "${CMAKE_BINARY_DIR}/sbom")
  file(MAKE_DIRECTORY "${SBOM_OUTPUT_DIR}")

  # read pre-generated dependency list
  file(READ "${SBOM_OUTPUT_DIR}/dependency_list.txt" dependency_list)
  string(REPLACE "\n" ";" dependency_list "${dependency_list}")
  set(COMMON_VTK_MODULES "")
  foreach(module IN LISTS dependency_list)
    string(FIND "${module}" "VTK::" pos)
    # keep only VTK modules (for now)
    if(pos EQUAL 0)  # starts with VTK::
      # convert VTK::BlaBla to vtkBlaBla, but be carefull with VTK::vtkplatform and vtksys
      string(REPLACE "VTK::vtk" "vtk" module_name "${module}") # handle VTK::vtkSys
      string(REPLACE "VTK::" "vtk" module_name "${module_name}")
      list(APPEND COMMON_VTK_MODULES "${module_name}")
    endif()
  endforeach()
  # remove well-known VTK cmake only "modules" that does not have SPDX files
  list(REMOVE_ITEM COMMON_VTK_MODULES "vtkbuild")
  list(REMOVE_ITEM COMMON_VTK_MODULES "vtkplatform")
  
  message(STATUS "Used VTK modules: ${COMMON_VTK_MODULES}")

  # Collect all VTK modules and their third-party dependencies
  if(EXISTS "${VTK_SPDX_DIR}")
    set(FOUND_VTK_COUNT 0)
    set(COPIED_VTK_FILES)  # Track copied files for later installation
    
    # Add VTK module SPDX files
    foreach(VTK_MODULE ${COMMON_VTK_MODULES})
      set(SPDX_FILE "${VTK_SPDX_DIR}/${VTK_MODULE}.spdx")
      if(EXISTS "${SPDX_FILE}")
        math(EXPR FOUND_VTK_COUNT "${FOUND_VTK_COUNT} + 1")
        message(STATUS "  ✓ Added VTK module: ${VTK_MODULE}")
        
        # Copy VTK SPDX file to the main build directory for distribution
        file(MAKE_DIRECTORY "${SBOM_OUTPUT_DIR}/vtk")
        file(COPY "${SPDX_FILE}" DESTINATION "${SBOM_OUTPUT_DIR}/vtk/")
        list(APPEND COPIED_VTK_FILES "${SBOM_OUTPUT_DIR}/vtk/${VTK_MODULE}.spdx")
      else()
        message(WARNING "  - VTK SPDX file not found: ${SPDX_FILE}")
      endif()
    endforeach()
    
    message(STATUS "✓ Added ${FOUND_VTK_COUNT} VTK libraries to SBOM")

    if(COPIED_VTK_FILES)
      list(LENGTH COPIED_VTK_FILES COPIED_COUNT)
      message(STATUS "✓ Copied ${COPIED_COUNT} SPDX files to ${SBOM_OUTPUT_DIR}/vtk/")

      # write generated VTK dependency list into the file (to zip it later for convinitence)
      set(vtk_dependency_file_name "${SBOM_OUTPUT_DIR}/vtk_dependency_list.txt")
      string(REPLACE ";" "\n" COPIED_VTK_FILES "${COPIED_VTK_FILES}") # this is not required, but for readability
      file(WRITE ${vtk_dependency_file_name} "${COPIED_VTK_FILES}")
    endif()
  else()
    message(FATAL_ERROR "VTK SPDX directory not found: ${VTK_SPDX_DIR}")
  endif()
endfunction()



# -----------------------------------------------------------------------------
# WEBCAD Extract dependencies for SBOM generation
# -----------------------------------------------------------------------------
# Try to get list of all dependencies for the specified VTK libraries (or just main target).
# We are trying to get a full list of all dependencies,
# but VTK quite often (for private dependencies) uses generator expressions.
# so we are manually expanding them here.
function(webcad_sbom_generate_dependency_list root_targets)
  set(libs "${root_targets}")
  # simulate recursion with a loop
  set(index 0)
  list(LENGTH libs list_length)
  while(index LESS list_length)
    list(GET libs ${index} value)
    math(EXPR index "${index} + 1")
    # get all dependencies of the target
    get_target_property(deps_public ${value} INTERFACE_LINK_LIBRARIES)
    get_target_property(deps_private ${value} LINK_LIBRARIES)

    if (deps_public)
      if (deps_private)
        set(deps "${deps_public};${deps_private}")
      else()
        set(deps "${deps_public}")
      endif()
    elseif (deps_private)
      set(deps ${deps_private})
    else()
      continue() # do extra-dependencies found
    endif()

    # VTK often use generator for the next items
    # All private dependencies are $<LINK_ONLY:xxx>
    # All platform-specific dependencies are often $<$<PLATFORM_ID:Win32:xxx>>
    # so manually filter them here (because it is link-time generation required that is not possible here)
    string(REGEX REPLACE
      "\\$<\\$<PLATFORM_ID:${CMAKE_SYSTEM_NAME}:([^>]+)>>"
      "\\1"
      deps
      "${deps}"
    )
    # remove all others platform-specific dependencies
    string(REGEX REPLACE
      "\\$<\\$<PLATFORM_ID:[^:>]+:[^>]+>>"
      ""
      deps
      "${deps}"
    )
    # VTK hides private dependencies under LINK_ONLY expression)
    string(REGEX REPLACE "\\$<LINK_ONLY:([^>]+)>" "\\1" deps "${deps}")
    list(REMOVE_DUPLICATES deps)

    # extend the list with unique dependencies
    foreach(dep IN LISTS deps)
      if(TARGET ${dep})
        if(NOT ${dep} IN_LIST libs)
          list(APPEND libs ${dep})
          math(EXPR list_length "${list_length} + 1")
        endif()
      endif()
    endforeach()
  endwhile()  

  # write result to the output file
  list(SORT libs)
  list(LENGTH libs list_length)

  # write generated dependency list into the file
  set(dependency_file_name "${CMAKE_BINARY_DIR}/sbom/dependency_list.txt")
  message(STATUS "Saving all ${list_length} dependencies into ${dependency_file_name}")
  string(REPLACE ";" "\n" libs "${libs}") # this is not required, but for readability
  file(WRITE ${dependency_file_name} "${libs}")

  # VTK does not supports spdx generation for windows
  if(NOT WIN32)
    _webcad_copy_vtk_spdx()
    _webcad_copy_3rdparty_spdx()
  endif()

endfunction()



# End of SBOM generation module
