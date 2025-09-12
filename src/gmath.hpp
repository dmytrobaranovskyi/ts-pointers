#pragma once
#include <array>
#include <math.h>

#include <vector>
#include <ranges>
#include <cmath>   // std::isfinite

using Vector3 = std::array<float, 3>;

const Vector3 Zero = {0.0, 0.0, 0.0};
const Vector3 UnitX = {1.0, 0.0, 0.0};
const Vector3 UnitY = {0.0, 1.0, 0.0};
const Vector3 UnitZ = {0.0, 0.0, 1.0};

// --- constructors / basics ---
inline constexpr Vector3 make(float x, float y, float z) noexcept { return {x, y, z}; }

inline constexpr float x(const Vector3 &v) noexcept { return v[0]; }
inline constexpr float y(const Vector3 &v) noexcept { return v[1]; }
inline constexpr float z(const Vector3 &v) noexcept { return v[2]; }

inline float &rx(Vector3 &v) noexcept { return v[0]; }
inline float &ry(Vector3 &v) noexcept { return v[1]; }
inline float &rz(Vector3 &v) noexcept { return v[2]; }

// raw load/store (useful with WASM flat buffers)
inline Vector3 load3(const float *p) noexcept { return {p[0], p[1], p[2]}; }
inline void store3(float *p, const Vector3 &v) noexcept
{
    p[0] = v[0];
    p[1] = v[1];
    p[2] = v[2];
}

// --- algebra ---
inline constexpr float dot(const Vector3 &a, const Vector3 &b) noexcept
{
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2];
}

inline constexpr Vector3 cross(const Vector3 &a, const Vector3 &b) noexcept
{
    return {
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0]};
}

inline constexpr Vector3 add(const Vector3 &a, const Vector3 &b) noexcept
{
    return {a[0] + b[0], a[1] + b[1], a[2] + b[2]};
}
inline constexpr Vector3 sub(const Vector3 &a, const Vector3 &b) noexcept
{
    return {a[0] - b[0], a[1] - b[1], a[2] - b[2]};
}
inline constexpr Vector3 hadamard(const Vector3 &a, const Vector3 &b) noexcept
{
    return {a[0] * b[0], a[1] * b[1], a[2] * b[2]};
}
inline constexpr Vector3 mul(const Vector3 &a, float s) noexcept
{
    return {a[0] * s, a[1] * s, a[2] * s};
}
inline constexpr Vector3 div(const Vector3 &a, float s) noexcept
{
    return {a[0] / s, a[1] / s, a[2] / s};
}
// a + s*b (handy and compiles to 3 FMAs under -ffast-math)
inline constexpr Vector3 madd(const Vector3 &a, const Vector3 &b, float s) noexcept
{
    return {a[0] + s * b[0], a[1] + s * b[1], a[2] + s * b[2]};
}

// --- metrics ---
inline constexpr float length2(const Vector3 &v) noexcept { return dot(v, v); }
inline float length(const Vector3 &v) noexcept { return std::sqrt(length2(v)); }

inline Vector3 normalize(const Vector3 &v) noexcept
{
    float ls = length2(v);
    if (ls == 0.0f)
        return {0.f, 0.f, 0.f};
    float inv = 1.0f / std::sqrt(ls);
    return mul(v, inv);
}
inline Vector3 safe_normalize(const Vector3 &v, float eps = 1e-20f) noexcept
{
    float ls = length2(v);
    if (ls <= eps)
        return {0.f, 0.f, 0.f};
    float inv = 1.0f / std::sqrt(ls);
    return mul(v, inv);
}

inline float distance(const Vector3 &a, const Vector3 &b) noexcept
{
    return length(sub(a, b));
}
inline float distance2(const Vector3 &a, const Vector3 &b) noexcept
{
    return length2(sub(a, b));
}

// --- projections / angles ---
inline Vector3 project(const Vector3 &u, const Vector3 &v) noexcept
{
    float vv = length2(v);
    if (vv == 0.f)
        return {0.f, 0.f, 0.f};
    return mul(v, dot(u, v) / vv);
}
inline Vector3 reject(const Vector3 &u, const Vector3 &v) noexcept
{
    return sub(u, project(u, v));
}
inline float angle_between(const Vector3 &a, const Vector3 &b) noexcept
{
    float la = length(a), lb = length(b);
    if (la == 0.f || lb == 0.f)
        return 0.f;
    float c = dot(a, b) / (la * lb);
    c = std::max(-1.0f, std::min(1.0f, c));
    return std::acos(c);
}

// --- reflections / refractions ---
// I: incident (direction *into* the surface), N: unit normal
inline Vector3 reflect(const Vector3 &I, const Vector3 &N) noexcept
{
    return sub(I, mul(N, 2.0f * dot(I, N)));
}
// Returns zero vector on total internal reflection.
// eta = eta_i/eta_t (from-index / to-index). N must be unit.
inline Vector3 refract(const Vector3 &I, const Vector3 &N, float eta) noexcept
{
    float cosi = -dot(I, N);
    float k = 1.0f - eta * eta * (1.0f - cosi * cosi);
    if (k < 0.0f)
        return {0.f, 0.f, 0.f};
    return add(mul(I, eta), mul(N, (eta * cosi - std::sqrt(k))));
}

// --- interpolation ---
inline constexpr Vector3 lerp(const Vector3 &a, const Vector3 &b, float t) noexcept
{
    return {a[0] + (b[0] - a[0]) * t,
            a[1] + (b[1] - a[1]) * t,
            a[2] + (b[2] - a[2]) * t};
}

// --- component utilities ---
inline constexpr Vector3 vmin(const Vector3 &a, const Vector3 &b) noexcept
{
    return {std::min(a[0], b[0]), std::min(a[1], b[1]), std::min(a[2], b[2])};
}
inline constexpr Vector3 vmax(const Vector3 &a, const Vector3 &b) noexcept
{
    return {std::max(a[0], b[0]), std::max(a[1], b[1]), std::max(a[2], b[2])};
}
inline Vector3 clamp(const Vector3 &v, float lo, float hi) noexcept
{
    return {std::clamp(v[0], lo, hi),
            std::clamp(v[1], lo, hi),
            std::clamp(v[2], lo, hi)};
}
inline constexpr float min_component(const Vector3 &v) noexcept
{
    return std::min(v[0], std::min(v[1], v[2]));
}
inline constexpr float max_component(const Vector3 &v) noexcept
{
    return std::max(v[0], std::max(v[1], v[2]));
}

// --- comparisons ---
inline bool near_equal(const Vector3 &a, const Vector3 &b,
                       float rel_eps = 1e-5f, float abs_eps = 1e-7f) noexcept
{
    auto near = [&](float x, float y)
    {
        float d = std::fabs(x - y);
        return d <= abs_eps || d <= rel_eps * std::max(std::fabs(x), std::fabs(y));
    };
    return near(a[0], b[0]) && near(a[1], b[1]) && near(a[2], b[2]);
}

// --- build a tangent basis from a unit normal (Frisvad-like) ---
inline void orthonormal_basis_from_n(const Vector3 &n, Vector3 &t, Vector3 &b) noexcept
{
    // robust branch to avoid degeneracy near +/-Z
    if (n[2] < -0.999999f)
    {
        t = {0.f, -1.f, 0.f};
        b = {-1.f, 0.f, 0.f};
    }
    else
    {
        const float a = 1.0f / (1.0f + n[2]);
        const float bx = -n[0] * n[1] * a;
        t = {1.0f - n[0] * n[0] * a, bx, -n[0]};
        b = {bx, 1.0f - n[1] * n[1] * a, -n[1]};
    }
    // Optional: make sure t,b are unit and orthogonal in case n wasn't perfectly unit
    t = safe_normalize(t);
    b = safe_normalize(cross(n, t));
}

// Vector3 operator*(float mag) {
//     return {vector[0] * mag, vector[1] * mag,vector[2] * mag, }
// }

inline static double sqr_dist(Vector3 a, Vector3 b)
{
    return std::pow(b[0] - a[0], 2.0) + std::pow(b[1] - a[1], 2.0) + std::pow(b[2] - a[2], 2.0);
}

inline static double dist(Vector3 a, Vector3 b)
{
    return std::sqrt(sqr_dist(a, b));
}

inline static Vector3 mid(Vector3 a, Vector3 b)
{
    return {(b[0] + a[0]) / 2, (b[1] + a[1]) / 2, (b[2] + a[2]) / 2};
}

inline static Vector3 moveVector(Vector3 unitDir, Vector3 targetPoint, double mag)
{
    return add(targetPoint, mul(unitDir, mag));
}

template <class T>
constexpr T lerp(T a, T b, T t)
{
    return a + t * (b - a);
}

// Inverse lerp: given v in [a,b], return t in [−inf,+inf] (no clamp)
template <class T>
constexpr T inv_lerp(T a, T b, T v)
{
    return (v - a) / (b - a);
}

template <typename T>
concept IsNumber = std::is_integral_v<T>;

template <typename T>
T remap(T x1, T x2, T y1, T y2, T val)
{
    T denom = (x2 - x1);
    if (denom == T(0))
        return y1;

    T lo = std::min(x1, x2), hi = std::max(x1, x2);
    T v = std::clamp(val, lo, hi);
    T t = (v - x1) / denom;
    return lerp(y1, y2, t);
}

template <typename T>
constexpr T remap_clamped(T x1, T x2, T y1, T y2, T val)
{
    T denom = (x2 - x1);
    if (denom == T(0))
        return y1;

    T lo = std::min(x1, x2), hi = std::max(x1, x2);
    T v = std::clamp(val, lo, hi);
    T t = (v - x1) / denom;
    return lerp(y1, y2, t);
}

template <typename T>
constexpr T remap_safe(T x1, T x2, T y1, T y2, T val, T eps = T(1e-20))
{
    T denom = (x2 - x1);
    if (std::abs(denom) <= eps)
        return y1;
    T t = (val - x1) / denom;
    return lerp(y1, y2, t);
}

template <typename T> T distrib(T x) {
    double sigma2 = 0.2;
    return (1/ (std::sqrt( 2 * M_PI *  sigma2))) * std::pow(std::exp(1.0), - (x*x)/(2*sigma2) );
}

inline static float map_radius(float radius, float distance) {
    assert(distance < radius);
    float remapped = remap<float>(0.0, radius, 0.3, 1.5, distance);
    float multiplier = distrib<float>(remapped); 
    return distance * multiplier;
}




