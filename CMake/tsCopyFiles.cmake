#[==[.rst:
*********
tsCopyFiles
*********
#
#]==]

#[==[.rst:

.. cmake:command:: _ts_generate_copy_script

  |module-internal|

  The :cmake:command:`_ts_generate_copy_script` function is provided
  to assist in copying files with a path relative to
  CMAKE_CURRENT_LIST_DIR to the output directory. The output directory is
  valid for both single and multi-configuration setups

  .. code-block:: cmake
    _ts_generate_copy_script(
      TARGET_NAME                   <target>
      INPUT_FILES                   <files>
      OUTPUT_FILE                   <script for copying>)

#]==]
function(_ts_generate_copy_script target_name input_files output_file)

  # Handle single and multi-configuration builds
  if (CMAKE_CONFIGURATION_TYPES)
    set(CONFIG "/${CONFIGURATION}")
  else()
    set(CONFIG)
  endif()

  # Write the header to the script
  file(WRITE "${output_file}" "# Auto-generated script for copying files\n\n")

  # Write commands to copy each JavaScript file
  foreach(input_file ${input_files})
    file(APPEND "${output_file}" "message(STATUS \"Copying ${input_file} to ${CMAKE_CURRENT_BINARY_DIR}/\${CONFIG}/${input_file}\")\n")
    file(APPEND "${output_file}"
         "execute_process(COMMAND\n \${CMAKE_COMMAND} -E copy_if_different \"${CMAKE_CURRENT_SOURCE_DIR}/${input_file}\" \"${CMAKE_CURRENT_BINARY_DIR}${CONFIG}/${input_file}\")\n")
  endforeach()
  message(STATUS "Generated script: ${output_file}")
endfunction()

#[==[.rst:

.. cmake:command:: ts_copy_files

  The :cmake:command:`ts_copy_files is provided for copying files with
  a path relative to CMAKE_CURRENT_LIST_DIR to the output
  directory. The output directory is valid for both single and
  multi-configuration setups and the copying is done during build.

  .. code-block:: cmake
    ts_copy_files(
      TARGET_NAME                   <string>
      POSTFIX                       _POSTFIX is appended for creating a unique target name
      INPUT_FILES                   <files>)

  ts_copy_file(someTarget "JavaScriptFiles" "someTest.js;someOtherTest.js")

#]==]
function(ts_copy_files target_name postfix input_files)
  # Unique file name
  set(COPY_FILES_SCRIPT "${CMAKE_CURRENT_BINARY_DIR}/${target_name}_copy_${postfix}.cmake")

  _ts_generate_copy_script(${target_name} "${input_files}" "${COPY_FILES_SCRIPT}")
  add_custom_target(${target_name}_${postfix} ALL
    DEPENDS "${COPY_FILES_SCRIPT}"
    COMMAND ${CMAKE_COMMAND} -DCONFIGURATION=$<CONFIG> -P "${COPY_FILES_SCRIPT}"
    COMMENT "Copying ${postfix} files to the appropriate output directory"
  )
  add_dependencies(${target_name} ${target_name}_${postfix})
endfunction()


