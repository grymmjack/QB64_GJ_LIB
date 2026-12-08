#ifndef GJ_BOX_SHRINK_H
#define GJ_BOX_SHRINK_H
// -----------------------------------------------------------------------------
// Area-average (box filter) shrink of a whole 32-bit image: output pixel (ox, oy)
// of a dw x dh image is the premultiplied mean of the source pixels it covers,
// x in [ox*sw/dw, (ox+1)*sw/dw), y likewise. Thin lines and text stay, softened
// (antialiased), where nearest-pixel drops whole rows and columns. Used by
// FILE_DIALOG for the thumbnails and preview of text art (FD_shrink_smooth&).
// QB64 ARGB buffers; _OFFSET args arrive as intptr_t. A grow (dw > sw) is not
// what it is for: each output pixel then takes its one nearest source pixel.
// -----------------------------------------------------------------------------
#include <cstdint>
#include <vector>

#pragma GCC push_options
#pragma GCC optimize ("O3")

extern "C" void gj_box_shrink(intptr_t dst_, int32_t dw, int32_t dh, intptr_t src_, int32_t sw, int32_t sh) {
    uint32_t *dst = reinterpret_cast<uint32_t *>(dst_);
    const uint32_t *src = reinterpret_cast<const uint32_t *>(src_);
    if (!dst || !src || dw <= 0 || dh <= 0 || sw <= 0 || sh <= 0) return;
    std::vector<int32_t> xa(dw), xb(dw);
    for (int32_t ox = 0; ox < dw; ++ox) {
        int32_t a = (int32_t)((int64_t)ox * sw / dw), b = (int32_t)((int64_t)(ox + 1) * sw / dw) - 1;
        if (b < a) b = a;
        if (b > sw - 1) b = sw - 1;
        xa[ox] = a; xb[ox] = b;
    }
    for (int32_t oy = 0; oy < dh; ++oy) {
        int32_t ya = (int32_t)((int64_t)oy * sh / dh), yb = (int32_t)((int64_t)(oy + 1) * sh / dh) - 1;
        if (yb < ya) yb = ya;
        if (yb > sh - 1) yb = sh - 1;
        uint32_t *drow = dst + (size_t)oy * dw;
        for (int32_t ox = 0; ox < dw; ++ox) {
            uint64_t sa = 0, sr = 0, sg = 0, sb = 0, n = 0;
            for (int32_t y = ya; y <= yb; ++y) {
                const uint32_t *srow = src + (size_t)y * sw;
                for (int32_t x = xa[ox]; x <= xb[ox]; ++x) {
                    const uint32_t p = srow[x];
                    const uint32_t al = p >> 24;
                    sa += al;
                    sr += ((p >> 16) & 255) * al;
                    sg += ((p >> 8) & 255) * al;
                    sb += (p & 255) * al;
                    ++n;
                }
            }
            uint32_t out = 0;
            if (sa > 0) {
                const uint32_t A = (uint32_t)((sa + n / 2) / n);
                const uint32_t R = (uint32_t)((sr + sa / 2) / sa), G = (uint32_t)((sg + sa / 2) / sa), B = (uint32_t)((sb + sa / 2) / sa);
                out = (A << 24) | (R << 16) | (G << 8) | B;
            }
            drow[ox] = out;
        }
    }
}

#pragma GCC pop_options
#endif
