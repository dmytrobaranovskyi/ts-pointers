export function createSpherePositions(
    radius = 1,
    widthSegs = 32,
    heightSegs = 16
): Float32Array {
    const verts: number[] = [];
    for (let y = 0; y <= heightSegs; y++) {
        const v = y / heightSegs;
        const theta = v * Math.PI;
        const sinT = Math.sin(theta), cosT = Math.cos(theta);

        for (let x = 0; x <= widthSegs; x++) {
            const u = x / widthSegs;
            const phi = u * 2 * Math.PI;
            const sinP = Math.sin(phi), cosP = Math.cos(phi);

            verts.push(
                radius * sinT * cosP,
                radius * cosT,
                radius * sinT * sinP
            );
        }
    }
    return new Float32Array(verts);
}

  export function createSphereIndices(widthSegs = 32, heightSegs = 16): Uint32Array {
    const idx: number[] = [];
    const stride = widthSegs + 1;
    for (let y = 0; y < heightSegs; y++) {
      for (let x = 0; x < widthSegs; x++) {
        const i0 = y * stride + x;
        const i1 = i0 + 1;
        const i2 = i0 + stride;
        const i3 = i2 + 1;
        idx.push(i0, i1, i2); // lower-left
        idx.push(i1, i3, i2); // upper-right
      }
    }
    return new Uint32Array(idx);
  }

