// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 Matthew Ross. Written with AI assistance (Claude Opus 5.5); see AI_ATTRIBUTION.md.
// Finished frames straight from the GPU to the video encoder (no pixels pass through R, nothing on disk), and light baked onto the land.
#include <Rcpp.h>
#include <random>
#include <numeric>
#include <cstdio>
#include <csignal>
#include "metal_context.h"
using namespace Rcpp;

struct FrameU { float v[44]; uint32_t width, height, samples, seed, terrain_tris; float base_y; uint32_t pad[2]; };      // v = the eleven float4 of FrameUniforms
static_assert(sizeof(FrameU) == 208, "FrameU must match FrameUniforms in sonicray_pathtracer.metal");
struct BakeU { float box[4]; float top; uint32_t width, height, samples, suns, pad[3]; };
static_assert(sizeof(BakeU) == 48, "BakeU must match BakeUniforms");

static id<MTLComputePipelineState> pipeline(SonicrayScene* sc, NSString* name) {
    NSError* err = nil; id<MTLFunction> fn = [sc->library newFunctionWithName:name];
    id<MTLComputePipelineState> p = fn ? [sc->device newComputePipelineStateWithFunction:fn error:&err] : nil;
    if (!p) stop(std::string("Could not build the GPU program ") + [name UTF8String] + (err ? std::string(": ") + [[err localizedDescription] UTF8String] : ""));
    return p;
}
static void check(id<MTLCommandBuffer> c) {
    [c waitUntilCompleted];
    if (c.status == MTLCommandBufferStatusError) stop(std::string("The GPU could not finish this render: ") + (c.error ? [[c.error localizedDescription] UTF8String] : "unknown error"));
}
// spp x 4 pairs of well-spread numbers: Sobol points, Owen-scrambled (Burley 2020), in a different order for each pair
static std::vector<uint32_t> spread_table(uint32_t spp) {
    auto rev = [](uint32_t x) { uint32_t r = 0; for (int i = 0; i < 32; ++i) r |= ((x >> i) & 1u) << (31 - i); return r; };
    auto owen = [&](uint32_t x, uint32_t s) { x = rev(x); x += s; x ^= x*0x6c50b47cu; x ^= x*0xb82f1e52u; x ^= x*0xc7afe638u; x ^= x*0x8d22f6e6u; return rev(x); };
    std::vector<uint32_t> t(spp * 8), order(spp); std::mt19937 g(20261208u); std::iota(order.begin(), order.end(), 0u);
    for (int k = 0; k < 4; ++k) {
        if (k) std::shuffle(order.begin(), order.end(), g);
        uint32_t s0 = g(), s1 = g();
        for (uint32_t i = 0; i < spp; ++i) { uint32_t y = 0, v = 1u << 31; for (uint32_t j = order[i]; j; j >>= 1, v ^= v >> 1) if (j & 1u) y ^= v;
            t[i*8 + k*2] = owen(rev(order[i]), s0); t[i*8 + k*2 + 1] = owen(y, s1); }
    }
    return t;
}
struct Pipe { FILE* f = nullptr; void (*old)(int) = nullptr; ~Pipe() { if (f) pclose(f); if (old) signal(SIGPIPE, old); } };

// frames: one row per frame, 44 columns (see frame_table() in R/film.R).  command: an encoder reading raw RGBA on stdin, or "" to get the last frame back.
// [[Rcpp::export]]
RawVector cpp_film(SEXP scene_xptr, NumericMatrix frames, int width, int height, int samples, int terrain_tris, double base_y, std::string command, bool progress = false) {
    if (frames.ncol() != 44) stop("frames needs 44 columns");
    if (width < 2 || height < 2 || samples < 1) stop("bad size or sample count");
    XPtr<SonicrayScene> sc(scene_xptr); if (!sc->frame_pipeline) sc->frame_pipeline = pipeline(sc.get(), @"render_frame_kernel");
    const int n = frames.nrow(), R = 3; const size_t bytes = (size_t)width * height * 4;
    std::vector<uint32_t> tab = spread_table((uint32_t)samples);
    id<MTLBuffer> tb = [sc->device newBufferWithBytes:tab.data() length:tab.size()*4 options:MTLResourceStorageModeShared];
    id<MTLBuffer> out[R]; for (int i = 0; i < R; ++i) { out[i] = [sc->device newBufferWithLength:bytes options:MTLResourceStorageModeShared]; if (!out[i]) stop("out of GPU memory"); }
    id<MTLCommandBuffer> job[R] = {nil, nil, nil};
    Pipe pipe; if (!command.empty()) { pipe.old = signal(SIGPIPE, SIG_IGN); pipe.f = popen(command.c_str(), "w"); if (!pipe.f) stop("could not start the video encoder"); }
    auto collect = [&](int k) {                                   // wait for frame k, then hand it to the encoder
        check(job[k % R]); job[k % R] = nil;
        if (pipe.f && fwrite([out[k % R] contents], 1, bytes, pipe.f) != bytes) stop("the video encoder stopped early (is ffmpeg installed, and is there disk space?)");
    };
    for (int k = 0; k < n; ++k) {                                 // three frames in flight: the GPU never waits for the encoder
        if (k >= R) collect(k - R);
        @autoreleasepool {
            FrameU u{}; for (int j = 0; j < 44; ++j) u.v[j] = (float)frames(k, j);
            u.width = width; u.height = height; u.samples = samples; u.seed = (uint32_t)k + 1u; u.terrain_tris = terrain_tris; u.base_y = (float)base_y;
            id<MTLCommandBuffer> c = [sc->queue commandBuffer]; id<MTLComputeCommandEncoder> e = [c computeCommandEncoder];
            [e setComputePipelineState:sc->frame_pipeline]; [e setBytes:&u length:sizeof u atIndex:0]; [e setAccelerationStructure:sc->accel_struct atBufferIndex:1];
            [e setBuffer:sc->normal_buf offset:0 atIndex:2]; [e setBuffer:sc->uv_buf offset:0 atIndex:3]; [e setBuffer:sc->index_buf offset:0 atIndex:4];
            [e setBuffer:tb offset:0 atIndex:5]; [e setBuffer:out[k % R] offset:0 atIndex:6]; [e setTexture:sc->albedo_tex atIndex:0]; [e setTexture:sc->river_tex atIndex:1];
            [e dispatchThreads:MTLSizeMake(width, height, 1) threadsPerThreadgroup:MTLSizeMake(8, 8, 1)]; [e endEncoding]; [c commit]; job[k % R] = c;
        }
        if (k % 15 == 0) { checkUserInterrupt(); if (progress) Rprintf("\r  frame %d of %d", k + 1, n); }
    }
    for (int k = std::max(0, n - R); k < n; ++k) collect(k);
    if (progress) Rprintf("\r  %d frames        \n", n);
    if (pipe.f) { int rc = pclose(pipe.f); pipe.f = nullptr; if (rc) stop("the video encoder reported an error"); return RawVector(0); }
    RawVector r(bytes); memcpy(&r[0], [out[(n - 1) % R] contents], bytes); return r;
}

// Returns 3 x width x height: share of sky seen, first and last sunshine as fractions of the day (first > last means never).  suns: one row per time of day, x y z.
// [[Rcpp::export]]
NumericVector cpp_bake_light(SEXP scene_xptr, NumericVector box, double top, int width, int height, int samples, NumericMatrix suns) {
    if (suns.nrow() < 2) stop("suns needs at least two rows");
    XPtr<SonicrayScene> sc(scene_xptr); if (!sc->bake_pipeline) sc->bake_pipeline = pipeline(sc.get(), @"bake_light_kernel");
    @autoreleasepool {
        BakeU b{}; for (int i = 0; i < 4; ++i) b.box[i] = (float)box[i];
        b.top = (float)top; b.width = width; b.height = height; b.samples = samples; b.suns = suns.nrow();
        std::vector<float> s(suns.nrow() * 4, 0.f); for (int i = 0; i < suns.nrow(); ++i) for (int j = 0; j < 3; ++j) s[i*4 + j] = (float)suns(i, j);
        size_t n = (size_t)width * height * 3;
        id<MTLBuffer> sb = [sc->device newBufferWithBytes:s.data() length:s.size()*4 options:MTLResourceStorageModeShared], out = [sc->device newBufferWithLength:n*4 options:MTLResourceStorageModeShared];
        id<MTLCommandBuffer> c = [sc->queue commandBuffer]; id<MTLComputeCommandEncoder> e = [c computeCommandEncoder];
        [e setComputePipelineState:sc->bake_pipeline]; [e setBytes:&b length:sizeof b atIndex:0]; [e setAccelerationStructure:sc->accel_struct atBufferIndex:1];
        [e setBuffer:sc->normal_buf offset:0 atIndex:2]; [e setBuffer:sc->index_buf offset:0 atIndex:3]; [e setBuffer:sb offset:0 atIndex:4]; [e setBuffer:out offset:0 atIndex:5];
        [e dispatchThreads:MTLSizeMake(width, height, 1) threadsPerThreadgroup:MTLSizeMake(8, 8, 1)]; [e endEncoding]; [c commit]; check(c);
        const float* f = (const float*)[out contents]; return NumericVector(f, f + n);
    }
}
