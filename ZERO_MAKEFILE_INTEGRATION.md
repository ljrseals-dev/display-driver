# Zero Kernel Integration Record — Runtime Display Mode

Copyright (c) 2026 Lewis James Seals Jr.
SPDX-License-Identifier: MIT

**Recovered source commit:** `ljrseals-dev/zero@aecb11f86db5203fdcaadb403d18c65e45ddc9c5`
**Original branch:** `feature/runtime-display-mode`
**Recovery branch:** `recovery/runtime-display-mode`

This repository preserves the Phase 1 driver source and its supporting
specification/provenance records. The original branch's Makefile change was
an integration delta against the Zero kernel; it is recorded here rather
than installing a misleading standalone Zero Makefile into this repository.

## Required Makefile delta when applying to a matching Zero source tree

Add the object to the kernel object list:

```make
$(BUILD)/display_mode.o \
```

Add the linker root to the existing linker flags:

```make
-u fb_set_mode
```

The original Makefile compiled assembly sources with
`-I$(SRC_DIR)/`, so `src/display_mode.asm` resolves
`%include "constants.inc"` from the Zero kernel's `src/constants.inc`.

## Integration boundary

This repository does not currently contain Zero's kernel baseline,
including `src/constants.inc`, the boot and driver modules, linker script,
or build/test scripts. Therefore the recovered assembly cannot be built as
a standalone target here. Do not infer that the Makefile delta has been
applied to Zero's `main`.

## Verification status

- Source and documents recovered from the deleted branch commit: written.
- NASM assembly: NOT RUN.
- Link: NOT RUN.
- QEMU boot or mode-switch test: NOT RUN.
- Existing Zero regression suite: NOT RUN.
- No PR created and no change made to `ljrseals-dev/zero`.
