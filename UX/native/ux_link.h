// ux_link.h - the one symbol ux_link.bi declares, so QB64-PE links the UX archive
// (libux_link.a / ux_link.a) named there by absolute path. See build.sh.
#pragma once
#include <stdint.h>
extern "C" int32_t uxr_link_anchor(void);
