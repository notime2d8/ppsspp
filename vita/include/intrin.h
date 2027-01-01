/* SPDX-License-Identifier: GPL-2.0-or-later */
/* clang-cl: MSVC's <intrin.h> on ARM64 also brings NEON (arm64_neon.h) and the
   ARM64_SYSREG names (arm64intr.h); clang's does not. Code relies on both. */
#pragma once
#include_next <intrin.h>
#if defined(_M_ARM64) || defined(_M_ARM64EC)
#include <arm_acle.h>
#include <arm_neon.h>
#ifndef ARM64_SYSREG
#define ARM64_SYSREG(op0, op1, crn, crm, op2) \
  ((((op0) & 1) << 14) | (((op1) & 7) << 11) | (((crn) & 15) << 7) | (((crm) & 15) << 3) | ((op2) & 7))
#endif
#ifndef ARM64_FPCR
#define ARM64_FPCR ARM64_SYSREG(3, 3, 4, 4, 0)
#define ARM64_FPSR ARM64_SYSREG(3, 3, 4, 4, 1)
#endif
#endif
