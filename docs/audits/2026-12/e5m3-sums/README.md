# Positive-domain checksum audit

[isomorphisms/ick PR #78, “IDK: Test left-aligned E5M3 storage as an isolated experiment”](https://github.com/isomorphisms/ick/pull/78)

Both tables come from the [host measurements](https://github.com/isomorphisms/ick/tree/7db582f539d4be496e716616ac8ea6a6f6ed514a/dmd/qualification/e5m3-left/results). Run recalculate.py with Python 3.12 and assertions enabled. It reads only its adjacent tables. The check uses binary16 rounding from the standard library, exact dyadic midpoints, nearest-even choices and periodic summation. It handles the final neighbour separately at the end of every buffer. The checksum for widening is the half word. Other sums use the logical code.

All 282 published sums and 23 median pairs matched. Agreement of aggregate sums does not imply per-element equality. This replay does not time a compiler or independently verify the negative, signed-zero, NaN and cancellation cases. The published timing schedule alternates the order of layouts and has only three repetitions at the largest size.

The dependency test starts each 32-step chain with one of 240 positive codes, then adds the minimum subnormal and requantizes at each step. Repeated execution can cost time even for an unchanged value. This limitation concerns the distribution, not the number of operations in source. The 28 zero and 39 infinite products apply to a complete interior period only. The signed nine-bit layout remains a separate experiment.
