#pragma once

#include <cstdint>
#include <cstddef>
#include <array>
#include <span>
#include <cassert>
#include "gmath.hpp"

#include <vector>
#include <ranges>
#include <cmath>   // std::isfinite

// Non-owning view into mesh buffers living in WASM linear memory.
// DO NOT free these pointers; JS/host owns the memory.
struct MeshView {
  // Raw pointers into linear memory
  float*     positions      = nullptr;  // length >= vertex_capacity * 3
  float*     normals        = nullptr;  // nullable; length >= vertex_capacity * 3
  uint32_t*  indices        = nullptr;  // length >= index_capacity

  // Counts (current, logical) vs capacities (max)
  uint32_t   vertex_count   = 0;  // ≤ vertex_capacity
  uint32_t   index_count    = 0;  // ≤ index_capacity
  uint32_t   vertex_capacity= 0;
  uint32_t   index_capacity = 0;

  // Strides in bytes between consecutive vertices (0 => tightly packed)
  uint32_t   position_stride= 0;  // default 0 => 3 * sizeof(float)
  uint32_t   normal_stride  = 0;  // default 0 => 3 * sizeof(float)

  // --- Introspection ---
  bool has_normals() const noexcept { return normals != nullptr; }
  bool valid() const noexcept {
    return positions && indices && vertex_count <= vertex_capacity && index_count <= index_capacity;
  }

  // --- Low-level spans over the *entire capacity* (tightly packed only) ---
  // (Useful for bulk ops; respects only the tight-pack layout)
  std::span<float>    positions_span() const {
    assert(position_stride == 0 && "positions_span requires tight packing");
    return {positions, size_t(vertex_capacity) * 3};
  }
  std::span<float>    normals_span() const {
    assert(normals && normal_stride == 0 && "normals_span requires tight packing & normals present");
    return {normals, size_t(vertex_capacity) * 3};
  }
  std::span<uint32_t> indices_span() const { return {indices, size_t(index_capacity)}; }

  // --- Element access (works with or without stride) ---
  std::array<float,3> vertex(uint32_t i) const {
    assert(i < vertex_count);
    const uint8_t* base = reinterpret_cast<const uint8_t*>(positions);
    const uint8_t* ptr  = base + (position_stride ? i * position_stride : i * 3u * sizeof(float));
    const float* f = reinterpret_cast<const float*>(ptr);
    return {f[0], f[1], f[2]};
  }
  void set_vertex(uint32_t i, const std::array<float,3>& v) {
    assert(i < vertex_count);
    uint8_t* base = reinterpret_cast<uint8_t*>(positions);
    uint8_t* ptr  = base + (position_stride ? i * position_stride : i * 3u * sizeof(float));
    float* f = reinterpret_cast<float*>(ptr);
    f[0] = v[0]; f[1] = v[1]; f[2] = v[2];
  }

  uint32_t create_vertex(const std::array<float,3>& v) {
    auto vid = vertex_count;
    vertex_count+=1;
    set_vertex(vid, v);
    return vid;
  }

  std::array<float,3> normal(uint32_t i) const {
    assert(has_normals() && i < vertex_count);
    const uint8_t* base = reinterpret_cast<const uint8_t*>(normals);
    const uint8_t* ptr  = base + (normal_stride ? i * normal_stride : i * 3u * sizeof(float));
    const float* f = reinterpret_cast<const float*>(ptr);
    return {f[0], f[1], f[2]};
  }

  

  void set_normal(uint32_t i, const std::array<float,3>& n) {
    assert(has_normals() && i < vertex_count);
    uint8_t* base = reinterpret_cast<uint8_t*>(normals);
    uint8_t* ptr  = base + (normal_stride ? i * normal_stride : i * 3u * sizeof(float));
    float* f = reinterpret_cast<float*>(ptr);
    f[0] = n[0]; f[1] = n[1]; f[2] = n[2];
  }

  std::array<uint32_t,3> triangle(uint32_t t) const {
    // triangles expected; if you store strips, adapt as needed
    assert((t * 3u + 2u) < index_count);
    const uint32_t base = t * 3u;
    return {indices[base + 0], indices[base + 1], indices[base + 2]};
  }
  void set_facet(uint32_t t, const std::array<uint32_t,3>& tri) {
    assert((t * 3u + 2u) < index_count);
    const uint32_t base = t * 3u;
    indices[base + 0] = tri[0];
    indices[base + 1] = tri[1];
    indices[base + 2] = tri[2];
  }

  void create_facet(const std::array<uint32_t,3>& tri) {
     assert((index_count) < index_capacity);

     auto base = (index_count + 1) * 3u;
     indices[base + 0] = tri[0];
     indices[base + 1] = tri[1];
     indices[base + 2] = tri[2];

     index_count+=3;
  }

  inline uint32_t facet_count() {return this->index_count / 3u;}

  void subdiv_facets(uint32_t i) {
    auto tr = this->triangle(i);
    
    auto v0 = tr[0]; auto v1 = tr[1]; auto v2 = tr[2];
    auto x = mid(vertex(v1), vertex(v2));

    auto vid = create_vertex(x);

    set_facet(i, {v0, v1, vid});
    set_counts(this->vertex_count + 1, this->index_count + 3);

    create_facet({v0, vid, v2});
  }

  void push_vertices(uint32_t faceid, float radius) {
    auto t = triangle(faceid);
    auto v0 = vertex(t[0]);
    auto v1 = vertex(t[1]);
    auto v2 = vertex(t[2]);
    
    auto mid =  div(add(v0, add(v1, v2)), 3);
    std::vector< std::pair<uint32_t, float> > affected {};

    for (size_t i = 0; i < this->vertex_count; i++)
    {
      auto point = vertex(i);
      auto  dist = distance(mid, point) ;
      
      if(dist > radius) {
        continue;
      }

      auto pair = std::make_pair((uint32_t)i, dist);
      affected.push_back(pair);
    }

    auto ac = affected.size();
    std::cout << ac;

    for(std::pair<uint32_t, float> v : affected) {
      auto pt = vertex(v.first);
      auto unit = normalize(sub(pt, Zero));
      
      auto mag = map_radius(radius, v.second);
      auto moved = moveVector(unit, pt, mag);
      this->set_vertex(v.first, moved);
    }
  }

  // --- Utility ---
  void compute_bounds(float out_min[3], float out_max[3]) const {
    assert(valid() && vertex_count > 0);
    auto v0 = vertex(0);
    out_min[0] = out_max[0] = v0[0];
    out_min[1] = out_max[1] = v0[1];
    out_min[2] = out_max[2] = v0[2];
    for (uint32_t i = 1; i < vertex_count; ++i) {
      auto v = vertex(i);
      if (v[0] < out_min[0]) out_min[0] = v[0]; if (v[0] > out_max[0]) out_max[0] = v[0];
      if (v[1] < out_min[1]) out_min[1] = v[1]; if (v[1] > out_max[1]) out_max[1] = v[1];
      if (v[2] < out_min[2]) out_min[2] = v[2]; if (v[2] > out_max[2]) out_max[2] = v[2];
    }
  }

  // Adjust logical counts (keeps capacity unchanged)
  void set_counts(uint32_t v_count, uint32_t i_count) {
    assert(v_count <= vertex_capacity && i_count <= index_capacity);
    vertex_count = v_count;
    index_count  = i_count;
  }
};

// --- Optional: a very small handle-based C ABI for JS/Emscripten interop ---

// Create a MeshView handle. All pointers are into WASM memory.
// Strides are in bytes; pass 0 for tightly packed 3-float vertices/normals.
inline MeshView* mesh_attach(
  float* positions,
  float* normals,          // nullable
  uint32_t* indices,
  uint32_t vertex_capacity,
  uint32_t index_capacity,
  uint32_t position_stride_bytes, // 0 => tight 3*floats
  uint32_t normal_stride_bytes    // 0 => tight 3*floats
) {
  auto* m = new MeshView{};
  m->positions        = positions;
  m->normals          = normals;
  m->indices          = indices;
  m->vertex_capacity  = vertex_capacity;
  m->index_capacity   = index_capacity;
  m->position_stride  = position_stride_bytes;
  m->normal_stride    = normal_stride_bytes;
  m->vertex_count     = 0;
  m->index_count      = 0;
  return m;
}

inline void mesh_detach(MeshView* m) {
  // Only deletes the handle; does NOT free buffer memory.
  delete m;
}

inline void mesh_set_counts(MeshView* m, uint32_t vertex_count, uint32_t index_count) {
  m->set_counts(vertex_count, index_count);
}

inline void mesh_compute_bounds(const MeshView* m, float out_min[3], float out_max[3]) {
  m->compute_bounds(out_min, out_max);
}

inline uint32_t mesh_vertex_count(const MeshView* m) { return m->vertex_count; }
inline uint32_t mesh_index_count (const MeshView* m) { return m->index_count;  }

