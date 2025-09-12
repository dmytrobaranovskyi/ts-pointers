
#include <emscripten/bind.h>
#include <iostream>
#include <memory>
#include <vector>
#include "mesh.hpp"

using namespace emscripten;

int main(int argc, char *argv[])
{
      return 0;
}

// ---- helpers to get element pointers respecting stride ----
static inline float *vert_ptr(MeshView &m, uint32_t i)
{
  // asserts inside MeshView methods already check ranges; here be fast
  uint8_t *base = reinterpret_cast<uint8_t *>(m.positions);
  size_t off = (m.position_stride ? size_t(i) * m.position_stride
                                  : size_t(i) * 3 * sizeof(float));
  return reinterpret_cast<float *>(base + off);
}

static inline float *norm_ptr(MeshView &m, uint32_t i)
{
  uint8_t *base = reinterpret_cast<uint8_t *>(m.normals);
  size_t off = (m.normal_stride ? size_t(i) * m.normal_stride
                                : size_t(i) * 3 * sizeof(float));
  return reinterpret_cast<float *>(base + off);
}

static inline uint32_t *tri_ptr(MeshView &m, uint32_t t)
{
  return m.indices + t * 3u;
}

// ---- factory: same as before ----
static std::unique_ptr<MeshView> makeMeshView(
    uintptr_t posPtr,
    uintptr_t normPtr,
    uintptr_t idxPtr,
    uint32_t vertex_capacity,
    uint32_t index_capacity,
    uint32_t position_stride_bytes,
    uint32_t normal_stride_bytes)
{
  auto *m = mesh_attach(
      reinterpret_cast<float *>(posPtr),
      normPtr ? reinterpret_cast<float *>(normPtr) : nullptr,
      reinterpret_cast<uint32_t *>(idxPtr),
      vertex_capacity,
      index_capacity,
      position_stride_bytes,
      normal_stride_bytes);
  return std::unique_ptr<MeshView>(m);
}

EMSCRIPTEN_BINDINGS(meshview_bindings)
{
  class_<MeshView>("MeshView")

      .function("subdivFacet", &MeshView::subdiv_facets)
      .function("hasNormals", &MeshView::has_normals)
      .function("valid", &MeshView::valid)
      .function("setCounts", &MeshView::set_counts)
      .function("vertexCount", optional_override([](const MeshView &m)
                                                 { return m.vertex_count; }))
      .function("indexCount", optional_override([](const MeshView &m)
                                                { return m.index_count; }))
      .function("push_vertices", &MeshView::push_vertices)

      // ---- zero-copy views over current logical ranges ----
      .function("positionsView", optional_override([](MeshView &m)
                                                   {
      // length = vertex_count * 3
      return val(typed_memory_view(static_cast<size_t>(m.vertex_count) * 3, m.positions)); }))

      .function("normalsView", optional_override([](MeshView &m)
                                                 {
      if (!m.has_normals()) return val::null();
      return val(typed_memory_view(static_cast<size_t>(m.vertex_count) * 3, m.normals)); }))

      .function("indicesView", optional_override([](MeshView &m)
      {
        return val(typed_memory_view(static_cast<size_t>(m.index_count), m.indices)); 
      }))

      // ---- per-element views (length = 3), zero-copy ----
      .function("vertexView", optional_override([](MeshView &m, uint32_t i)
                                                { return val(typed_memory_view(3, vert_ptr(m, i))); }))

      .function("normalView", optional_override([](MeshView &m, uint32_t i)
                                                {
      if (!m.has_normals()) return val::null();
      return val(typed_memory_view(3, norm_ptr(m, i))); }))

      .function("triangleView", optional_override([](MeshView &m, uint32_t t)
                                                  { return val(typed_memory_view(3, tri_ptr(m, t))); }))

      // ---- simple mutators (avoid reference gymnastics in JS) ----
      .function("setVertex", optional_override([](MeshView &m, uint32_t i, float x, float y, float z)
                                               {
      float* p = vert_ptr(m, i);
      p[0] = x; p[1] = y; p[2] = z; }))

      .function("setNormal", optional_override([](MeshView &m, uint32_t i, float x, float y, float z)
                                               {
      if (!m.has_normals()) return;
      float* p = norm_ptr(m, i);
      p[0] = x; p[1] = y; p[2] = z; }))

      .function("setTriangle", optional_override([](MeshView &m, uint32_t t, uint32_t i0, uint32_t i1, uint32_t i2)
                                                 {
      uint32_t* tri = tri_ptr(m, t);
      tri[0] = i0; tri[1] = i1; tri[2] = i2; }))

      // ---- bounds written to pointers provided by JS ----
      .function("boundsTo", optional_override([](const MeshView &m, uintptr_t outMinPtr, uintptr_t outMaxPtr)
                                              {
      float* mn = reinterpret_cast<float*>(outMinPtr);
      float* mx = reinterpret_cast<float*>(outMaxPtr);
      m.compute_bounds(mn, mx); }));

      function("makeMeshView", &makeMeshView, allow_raw_pointers());

      function("map_radius", &map_radius);

      function("meshDetach",
              optional_override([](MeshView *m)
                                { mesh_detach(m); }),
              allow_raw_pointers());
}
