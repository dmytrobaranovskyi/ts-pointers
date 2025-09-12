import { MeshView } from "./types";

export function createPlane(width: number, height: number, resolution: number) {
  if (resolution < 2 * width || resolution < 2 * height) {
    throw "Invalid resolution";
    
  }
  const dw = width / resolution;
  const dh = height / resolution;

  let indecies = [];
  let verts = [];

  // generate the first line
  // for (let i = 0; i < Math.ceil(resolution / width); i++) {
  //   verts.push(i * dw, 0.0, 0.0)
  //   indecies.push(i);
  // }

  const iwidth = Math.ceil(resolution / width);
  const iheight = Math.ceil(resolution / height);

  for (let h = 0; h < iheight - 1; h++) {
    for (let w = 0; w < iwidth - 1; w++) {
      const v0 = w;
      const v1 = w + 1;
      const v2 = iheight * (h + 1) + w;
      const v3 = iheight * (h + 1) + w + 1;

      indecies.push(v0, v3, v2);
      indecies.push(v0, v1, v3);

      const x = w; const y = h;
      const pt0 = [x, y, 0.0];
      const pt1 = [x + dw, y, 0.0];
      const pt2 = [x, y + dh, 0.0];
      const pt3 = [x + dw, y + dh, 0.0];

      verts.push(...pt0);
      verts.push(...pt3);
      verts.push(...pt2);

      verts.push(...pt0);
      verts.push(...pt1);
      verts.push(...pt3);
    }
  }

  var vbuf = new Float32Array(verts);
  var vi = new Uint32Array(indecies);

  return {vbuf, vi}
}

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

export function createSphereIndices(view: MeshView, widthSegs = 32, heightSegs = 16): Uint32Array {
  const idx: number[] = [];
  const stride = widthSegs + 1;
  let triangleIdx: number = 0;
  for (let y = 0; y < heightSegs; y++) {
    for (let x = 0; x < widthSegs; x++) {
      const i0 = y * stride + x;
      const i1 = i0 + 1;
      const i2 = i0 + stride;
      const i3 = i2 + 1;
      idx.push(i0, i2, i1); // lower-left
      idx.push(i1, i2, i3); // upper-right

      view.setTriangle(triangleIdx++, i0, i1, i2);
      view.setTriangle(triangleIdx++, i1, i3, i2);
    }
  }
  return new Uint32Array(idx);
}

