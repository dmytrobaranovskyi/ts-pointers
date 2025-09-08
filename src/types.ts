export type WasmModule = {
  HEAPF32: Float32Array; HEAPU32: Uint32Array;
  _malloc(n: number): number; _free(p: number): void;
  // deform: (posPtr: number, vertCount: number, hit: number[] | Float32Array, radius: number, push: number) => void;
  // computeNormals: (posPtr: number, normPtr: number, idxPtr: number,
  //   vcapA: number, vcapB: number, icap: number, stride: number) => void;
};
