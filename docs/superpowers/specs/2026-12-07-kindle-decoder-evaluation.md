# Kindle decoder — dependency gate

2026-12-07. Status: candidate identified; NOT integrated, NOT approved, native validation pending.

## Concrete candidate

- libmobi v0.12, upstream release commit prefix 85dcfe8.
- Source: https://github.com/bfabiszewski/libmobi/releases/tag/v0.12
- Upstream advertises PalmDOC/MOBI/KF8/AZW3, HUFF-CDIC and HTML/resource reconstruction.
- License: LGPL-3.0-or-later. OpenBook's own MIT license does not replace the dependency's license.
- Not proposed: Java header-only lib-mobi (cannot provide full ebook body), server converter,
  bundled Python/Calibre, partial PalmDOC-only parser presented as AZW3 support.

## Proposed integration, subject to approval and validation

Vendor pinned source + COPYING/attribution inside each app worktree's third_party/libmobi;
record full commit/archive SHA-256 after fetching. Build local sources, no downloaded opaque binary.
Android JNI/NDK shared library; iOS native module/XCFramework with device/simulator slices.
Keep public bridge narrow: probe/read/free, typed errors, no native pointers in UI.
Build only parsing/reconstruction code, no encryption removal and no executable converter.
Reject DRM/fixed-layout in bridge before publishing a library book.

## Mandatory evidence before declaring Task 6 complete

- Confirm distribution/linking obligations for the chosen packaging (especially iOS); no
  assertion of App Store compatibility or license compliance has been established yet.
- Reproducible build for actual Android ABIs and iOS device/simulator architectures.
- Audit native allocation paths/output sizes, malformed indices and HUFF-CDIC resource bounds;
  if upstream cannot enforce spec limits, patch bound checks or reject candidate, do not hide risk.
- Fixture tests PalmDOC, HUFF-CDIC, KF8, hybrid, protected, fixed-layout, truncated and oversized.
- Verify cancellation points and release ownership. Cooperative cancellation cannot forcibly stop
  an in-process native call; unbounded/unsafe calls fail the gate.
- Measure package size delta and first-open time on the actual devices; currently not measured.

Next: user approves adding/evaluating this exact source dependency and packaging direction;
then inspect/build it within project scope. If the evidence above fails, return with a concrete
alternative; PDF/CBZ/FB2 work proceeds independently. Approval to evaluate is not proof of safety.
