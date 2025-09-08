get_filename_component(_Symbols_dir "${CMAKE_CURRENT_LIST_FILE}" DIRECTORY)

function(_ts_update_source_map_script target_name output_file)
  # Write the header to the script
  file(WRITE "${output_file}" "# Auto-generated script for updating source maps\n\n")
  if (CMAKE_CONFIGURATION_TYPES)
    set(CONFIG "\${CONFIGURATION}")
  else()
    set(CONFIG)
  endif()
  set(SCRIPT_PATH "${_Symbols_dir}/ts_update_source_maps.py")
  set(MAP_FILE "${CMAKE_CURRENT_BINARY_DIR}/${CONFIG}/${target_name}.wasm.map")
  file(APPEND "${output_file}"
      "execute_process(\n"
      "  COMMAND ${CMAKE_COMMAND} -E env python3 ${SCRIPT_PATH} ${MAP_FILE}\n" 
      "  WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/${CONFIG}\n"
      ")\n")
  message(STATUS "Generated script: ${output_file}")

endfunction()


function(ts_update_source_map_custom target binary_dir)
  set(COPY_MAP_SCRIPT "${CMAKE_CURRENT_BINARY_DIR}/${target}_copymap_script.cmake")
  set(MAP_FILE "${binary_dir}/${target}.wasm.map")
  set(SCRIPT_PATH "${_Symbols_dir}/ts_update_source_maps.py")
  file(WRITE "${COPY_MAP_SCRIPT}")
  
  file(APPEND "${COPY_MAP_SCRIPT}"
      "execute_process(\n"
      "  COMMAND ${CMAKE_COMMAND} -E env python3 ${SCRIPT_PATH} ${MAP_FILE}\n" 
      "  WORKING_DIRECTORY ${CMAKE_CURRENT_BINARY_DIR}/${CONFIG}\n"
      ")\n")

  add_custom_command(
      TARGET ${target}
      POST_BUILD
      COMMAND ${CMAKE_COMMAND} -DCONFIGURATION=$<CONFIG> -P "${COPY_MAP_SCRIPT}"
      COMMENT "Running UpdateSourceMap after building ${target}"
  )

endfunction()


function(ts_update_source_map target)
  set(UPDATE_SOURCE_MAP_SCRIPT "${CMAKE_CURRENT_BINARY_DIR}/${target}_replace_symbols_script.cmake")
  set(COPY_MAP_SCRIPT "${CMAKE_CURRENT_BINARY_DIR}/${target}_copymap_script.cmake")
  _ts_update_source_map_script(${target} ${UPDATE_SOURCE_MAP_SCRIPT} "${GENERATED_SCRIPT}")

  set(MAP_FILE "${CMAKE_CURRENT_BINARY_DIR}/${CONFIG}${target}.wasm.map")

  # Optionally, make sure `UpdateSourceMap` runs whenever `target` is built
  add_custom_command(
    TARGET ${target}
    POST_BUILD
    COMMAND ${CMAKE_COMMAND} -DCONFIGURATION=$<CONFIG> -P "${UPDATE_SOURCE_MAP_SCRIPT}"
    COMMENT "Running UpdateSourceMap after building ${target}"
  )

endfunction()

