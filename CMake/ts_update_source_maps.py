import os
import sys
import json
import re
import shutil

# inside source file EMSDK is often seen at the global 'root'
# so we want to replace it to point to the correct upstream installation folder
def process_source_map(file_path):
    print(f"SourceMap: map file: '{file_path}'")    

    # get current path from map file name (do not use os.getcwd() because it always points to default binary output even if we have custom)
    current_path = os.path.dirname(os.path.abspath(file_path))

    # Check if EMSDK environment variable exists
    emsdk_path = os.environ.get('EMSDK')
    if not emsdk_path:
        print("EMSDK environment variable not set.")
        return

    pattern = os.path.join(os.path.relpath('/', current_path), 'emsdk')
    replacement_prefix = os.path.relpath(os.path.join(emsdk_path, 'upstream'), current_path)

    print(f"SourceMap: EMSDK path: '{emsdk_path}'")    
    print(f"SourceMap: current path: '{current_path}'")    
    print(f"SourceMap: Replacing '{pattern}' to '{replacement_prefix}'")    
    
    # Load the source map file
    with open(file_path, 'r') as f:
        source_map = json.load(f)

    # Replace matching paths in the "sources" array
    num_changes = 0
    updated_sources = []
    for src in source_map.get('sources', []):
        updated_src = re.sub(pattern, replacement_prefix, src)
        if (updated_src != src):
            num_changes += 1
        # TODO: in our HTML Examples we copy wasm 1 folder deeper in the hierarchy, thus we need 1 more .. in all pathes
        # it seems it is safe to add as much .. as you want (to guarantee we goes to the root of the project)
        #updated_src = os.path.join("..", updated_src);
        updated_sources.append(updated_src)

    print(f"SourceMap: {num_changes} changes applied")    

    # Update the source map with the modified sources
    source_map['sources'] = updated_sources

    # Write the updated source map to a temporary file
    temp_file_path = f"{file_path}.tmp"
    with open(temp_file_path, 'w') as temp_file:
        json.dump(source_map, temp_file, indent=2)

    # Atomically replace the original file with the temporary file
    shutil.move(temp_file_path, file_path)

    print(f"SourceMap: Updated source map written to {file_path}")

if __name__ == "__main__":
    if len(sys.argv) != 2:
         print("Usage: python script.py <mapFile>")
         sys.exit(1)

    mapFile = sys.argv[1]
    process_source_map(mapFile)
