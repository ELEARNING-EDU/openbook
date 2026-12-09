# libmobi v0.12

Source: https://github.com/bfabiszewski/libmobi/archive/refs/tags/v0.12.tar.gz
Archive SHA-256: 78826d161c02ce93ff1cd62838b4d749df754f52185474b82e4093badf4689c1
License: LGPL-3.0-or-later, see COPYING. Copyright upstream contributors.

OpenBook changes (2026-12-07): parsing/reconstruction sources only, no encryption-removal code;
prepend OBAlloc.h to C sources to bound single allocations at 64MiB and total live native
allocations at 256MiB; OBAlloc.c tracks/free ownership per worker thread.
OpenBookKindle.c exports parsed markup/OPF/NCX/assets into caller-owned temporary directory,
validates PDB offsets/count/input/text sizes and rejects DRM/fixed layout. Bridge does not
return native pointers across languages. Wrapper authored for OpenBook, MIT licensed.

Build with C11, HAVE_STRDUP=1, HAVE_UNISTD_H=1, USE_XMLWRITER=1, system zlib; do not define
USE_ENCRYPTION or USE_LIBXML2. All modifications are supplied as source in this checkout.

Distribution gate: retain the library's license/notices, its source and these modifications,
and reproducible relinking/build instructions. OpenBook's MIT license does not replace LGPL.
The exact store distribution/signing terms have not been independently reviewed: do not publish
these builds until that release gate is resolved. Development builds and tests are not a claim
of App Store/Play distribution compliance.

EPUB reconstruction uses internal xmlwriter/opf sources (USE_XMLWRITER=1, USE_LIBXML2 disabled). Generated OPF/NCX/CSS/resources are packaged into a temporary EPUB, then read by the existing parser; no converted book persists after the operation.

Additional patch: xmlwriter.c now checks allocation failure in mobi_xml_state_push and propagates XML_ERROR from xmlTextWriterStartElement. Verified original null-write failure with ASan during HUFF cancellation. Allocation wrapper releases orphan allocations after native error/cancellation; cancellation callback is checked at allocation/resource boundaries.
