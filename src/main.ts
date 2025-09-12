
// import { MeshBuilder, MeshPredicate } from "@babylonjs/core";


import {
    Engine, Scene, ArcRotateCamera, HemisphericLight,
    VertexData, Mesh, ShaderMaterial, Color3, VertexBuffer,
    PointerEventTypes,
    MeshBuilder,
    Vector3,
    StandardMaterial,
    Material
} from "@babylonjs/core";
import "@babylonjs/core/Helpers/sceneHelpers"; // (for createOrUpdateSelectionOctree typings)

import {
    createSphereIndices,
    createSpherePositions,
    createPlane
} from './geometry-utils.ts'

const V_CAP = 200_000;          // vertices capacity
const I_CAP = 400_000;          // indices capacity (≈ 2× tris)
const RADIUS = 5;
const W = 256, H = 256;

import { MeshView, WasmModule } from "./types.ts";
import Scultor from "./Scultor.js"; /* @vite-ignore */

// Helper: safe text setter
const set = (id: string, v: string | number | undefined | null) => {
    const el = document.getElementById(id) as HTMLInputElement | null;
    if (!el) return;
    if (v === undefined || v === null || Number.isNaN(v)) el.value = "-";
    else el.value = typeof v === "number" ? v.toFixed(4) : String(v);
};

// Degrees converter for optional values
const toDeg = (rad: number | undefined): number | undefined =>
    typeof rad === "number" ? (rad * 180) / Math.PI : undefined;

// Display badges
const setBadge = (id: string, v: string) => {
    const el = document.getElementById(id);
    if (el) el.textContent = v;
};

// Append to log
const logEl = document.getElementById("log") as HTMLPreElement;
const logLine = (s: string) => {
    const t = new Date().toLocaleTimeString();
    logEl.textContent = `[${t}] ${s}\n` + logEl.textContent;
};

// Update numeric fields from PointerEvent
const fromPointer = (e: PointerEvent) => {
    // Standard PointerEvent fields
    set("pressure", e.pressure);                 // 0..1
    set("tiltX", e.tiltX);                       // -90..90 (pen)
    set("tiltY", e.tiltY);                       // -90..90
    set("twist", e.twist ?? undefined);          // 0..359
    set("tangential", e.tangentialPressure ?? undefined); // -1..1 (pen)

    // Level 3 (or experimental) fields when present
    const altitudeRad: number | undefined = e.altitudeAngle;
    const azimuthRad: number | undefined = e.azimuthAngle;
    set("altitude", altitudeRad !== undefined ? toDeg(altitudeRad)! : undefined);
    set("azimuth", azimuthRad !== undefined ? toDeg(azimuthRad)! : undefined);

    // Touch-only fallbacks from TouchEvent (iOS Safari/Apple Pencil & 3D Touch)
    set("rotation", undefined);
    set("radius", undefined);
};

// Update fields from Touch (fallback / iOS extras)
const fromTouch = (t: Touch) => {
    // Standard-ish Touch fields (Safari/iOS provide these)
    set("pressure", (t as any).force ?? undefined); // 0..1
    set("rotation", (t as any).rotationAngle ?? undefined);
    const rx = (t as any).radiusX, ry = (t as any).radiusY;
    set("radius", (rx && ry) ? `${rx.toFixed(1)} / ${ry.toFixed(1)}` : undefined);

    // Apple Pencil angles on Touch
    const alt: number | undefined = (t as any).altitudeAngle;
    const azi: number | undefined = (t as any).azimuthAngle;
    set("altitude", alt !== undefined ? toDeg(alt)! : undefined);
    set("azimuth", azi !== undefined ? toDeg(azi)! : undefined);

    // No tiltX/tiltY on Touch API—clear them to avoid stale values
    set("tiltX", undefined);
    set("tiltY", undefined);
    set("twist", undefined);
    set("tangential", undefined);
};

//const pad = document.getElementById("pad")!;
// pad.addEventListener("pointerdown", (e) => {
//     // pad.setPointerCapture(e.pointerId);
//     // setBadge("etype", e.type);
//     // setBadge("ptype", e.pointerType);
//     // setBadge("pid", String(e.pointerId));
//     // fromPointer(e);
//     // logLine(`down @(${e.clientX},${e.clientY}) p=${e.pressure.toFixed(3)} type=${e.pointerType}`);
// });

// pad.addEventListener("pointermove", (e) => {
//     if (e.pressure === 0 && e.buttons === 0) return; // reduce noise when not active
//     setBadge("etype", e.type);
//     setBadge("ptype", e.pointerType);
//     setBadge("pid", String(e.pointerId));
//     fromPointer(e);
//     logLine(`move @(${e.clientX},${e.clientY}) p=${e.pressure.toFixed(3)} tilt=(${e.tiltX},${e.tiltY})`);
// }, { passive: true });

// pad.addEventListener("pointerup", (e) => {
//     setBadge("etype", e.type);
//     setBadge("ptype", e.pointerType);
//     setBadge("pid", String(e.pointerId));
//     fromPointer(e);
//     logLine(`up   @(${e.clientX},${e.clientY})`);
//     try { pad.releasePointerCapture(e.pointerId); } catch { }
// });

// // Optional: prevent browser gestures to improve data capture on touch
// ["touchstart", "touchmove", "touchend", "touchcancel"].forEach(type => {
//     pad.addEventListener(type, (ev) => {
//         // For iOS we also read Touch-only fields for angles/force
//         const te = ev as TouchEvent;
//         const t = te.touches[0] ?? te.changedTouches[0];
//         if (t) {
//             setBadge("etype", type);
//             setBadge("ptype", "touch");
//             setBadge("pid", String(t.identifier));
//             fromTouch(t);
//         }
//         ev.preventDefault(); // keep all movement/pressure coming to us
//     }, { passive: false });
// });

const main = () => {

    (async () => {

        const renderCanvas =
            document.querySelector<HTMLCanvasElement>("#renderCanvas");
        if (!renderCanvas) {
            return;
        }

        const engine = new Engine(renderCanvas);
        const scene = new Scene(engine);

        scene.createDefaultCameraOrLight(true, true, true);
        scene.createDefaultEnvironment();
        //   scene.createOrUpdateSelectionOctree(64, 2); // maxCapacity, maxDepth

        const camera = new ArcRotateCamera("cam", Math.PI * 0.25, Math.PI * 0.33, 15, Vector3.Zero(), scene);
        camera.attachControl(renderCanvas, true);
        // new HemisphericLight("hemi", new Vector3(0, 1, 0), scene);


        const Module = (await (Scultor as any)({})) as WasmModule;

        // Allocate WASM memory
        const posPtr = Module._malloc(V_CAP * 3 * 4);
        const normPtr = Module._malloc(V_CAP * 3 * 4);
        const idxPtr = Module._malloc(I_CAP * 4);

        // Typed views over the WASM heap
        const posF32 = new Float32Array(Module.HEAPF32.buffer, posPtr, V_CAP * 3);
        const normF32 = new Float32Array(Module.HEAPF32.buffer, normPtr, V_CAP * 3);
        const idxU32 = new Uint32Array(Module.HEAPU32.buffer, idxPtr, I_CAP);

        const mesh = Module.makeMeshView(
            posPtr,
            normPtr || 0,
            idxPtr,
            V_CAP,
            I_CAP,
            0, // position stride (0 => tightly packed 3*floats)
            0  // normal stride   (0 => tightly packed 3*floats)
        );


        // const positions = createSpherePositions(RADIUS, W, H);
        // const indices = createSphereIndices(mesh, W, H);

        let result =  createPlane(1,1,2) as {vbuf: Float32Array, vi : Uint32Array};













        const positions = result.vbuf;
        const indices = result.vi;

        mesh.setCounts(positions.length, indices.length);

        const vertCount = positions.length / 3;
        const indexCount = indices.length;

        posF32.set(positions);
        idxU32.set(indices);

        const vdat = new VertexData();
        vdat.positions = posF32.subarray(0, vertCount * 3); // clip to used region
        // vdat.normals = normF32.subarray(0, vertCount * 3);
        vdat.indices = idxU32.subarray(0, indexCount);

        // //const sphere = MeshBuilder.CreateSphere("First sphere", { diameter: 1.0, segments: 16 });
        const sphere = new Mesh("sh");
        // const buf = sphere.getVerticesData(VertexBuffer.PositionKind);
        // buf?.values

        vdat.applyToMesh(sphere);
        sphere.material = new StandardMaterial("Standarad");;
        sphere.material!.wireframe = true;

        //scene.addMesh(sphere);

        const pad = document.getElementById("pad")!;
        pad.addEventListener("pointerdown", (e) => {
            let info = scene.pick(e.x, e.y);
            if (info.hit) {
                const id = info.faceId;
                mesh.subdivFacet(id);

                const tId = mesh.triangleView(id) as Uint32Array;
                const vcount = mesh.vertexCount();
                const icount = mesh.indexCount();

                vdat.positions = posF32.subarray(0, vcount * 3); // clip to used region
                vdat.indices = idxU32.subarray(0, icount);

             

                //mesh.push_vertices(id, 1);

                // for (let i = 0.0; i < 10.0; i+=1) {
                //      let result = Module.map_radius(10.0, i);
                //      console.log(result);
                // }
                // console.log(`vertex n ${vcount} indecies n ${icount}`)
                
                vdat.applyToMesh(sphere);
            }
        });

        window.addEventListener("resize", function () {
            engine.resize();
        });

        engine.runRenderLoop(function () {
            scene.render();
        });
    })();
};

main();


