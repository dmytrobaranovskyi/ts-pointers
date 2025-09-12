export type WasmModule = {
  HEAPF32: Float32Array; HEAPU32: Uint32Array;
  _malloc(n: number): number; _free(p: number): void;
  map_radius(radius: number, distance: number) : number;
  makeMeshView(
    pos:     number,
    normptr: number,
    idxPtr:  number, 
    V_CAP:   number, 
    I_CAP:   number,
    posStride:  number,
    normStride: number): MeshView
  // deform: (posPtr: number, vertCount: number, hit: number[] | Float32Array, radius: number, push: number) => void;
  // computeNormals: (posPtr: number, normPtr: number, idxPtr: number,
  //   vcapA: number, vcapB: number, icap: number, stride: number) => void;
};

export type Vector3<T> = {
  get(i: number) : T
}


export type Ptr = number;

export interface EmbindObject {
  delete(): void;
  isDeleted(): boolean;
}


export interface MeshView extends EmbindObject {
  hasNormals(): boolean;
  valid(): boolean;
  setCounts(vertexCount: number, indexCount: number): void;
  vertexCount(): number;
  indexCount(): number;

  /**
   * 
   * @param fid Facet id
   * @returns void. Splits the facets. 
   */
  subdivFacet(fid: number): void;

  /** Float32Array view of positions [x0,y0,z0, x1,y1,z1, ...] with length = vertexCount*3 */
  positionsView(): Float32Array;

  /** Float32Array view of normals (or null if none) with length = vertexCount*3 */
  normalsView(): Float32Array | null;

  /** Uint32Array view of indices with length = indexCount */
  indicesView(): Uint32Array;

  /** Float32Array view of vertex i, length=3, zero-copy */
  vertexView(i: number): Float32Array;

  /** Float32Array view of normal i, length=3 (null if normals absent) */
  normalView(i: number): Float32Array | null;

  /** Uint32Array view of triangle t indices, length=3 */
  triangleView(t: number): Uint32Array;

  /** Mutators (avoid reference semantics in JS) */
  setVertex(i: number, x: number, y: number, z: number): void;
  setNormal(i: number, x: number, y: number, z: number): void;
  setTriangle(t: number, i0: number, i1: number, i2: number): void;

  /**
   * Compute AABB into preallocated buffers in WASM memory.
   * Each buffer must hold at least 3 floats.
   */
  boundsTo(outMinPtr: Ptr, outMaxPtr: Ptr): void;

  push_vertices(facedId: number, radius: number) : void
}