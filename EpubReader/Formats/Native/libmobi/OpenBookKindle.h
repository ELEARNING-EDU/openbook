#ifndef OPENBOOK_KINDLE_H
#define OPENBOOK_KINDLE_H
/* Decode into a caller-owned empty temporary directory. No native handles escape.
 * Codes: 0 success; 1 unsupported; 2 corrupt; 3 protected; 4 too large; 5 fixed layout. */
int ob_kindle_decode(const char *source, const char *directory);
typedef int (*OBKindleCancellation)(void *context);
/* Callback is polled on the decoding thread at allocation/resource boundaries. Code 6 = cancelled. */
int ob_kindle_decode_controlled(const char *source, const char *directory, OBKindleCancellation callback, void *context);
#endif
