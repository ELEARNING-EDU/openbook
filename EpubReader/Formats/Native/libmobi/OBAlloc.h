#ifndef OB_ALLOC_H
#define OB_ALLOC_H
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
void *ob_malloc(size_t size);
void *ob_calloc(size_t count, size_t size);
void *ob_realloc(void *pointer, size_t size);
void ob_free(void *pointer);
char *ob_strdup(const char *source);
typedef int (*OBCancellation)(void *context);
void ob_memory_set_cancellation(OBCancellation callback, void *context);
int ob_memory_poll_cancellation(void);
int ob_memory_was_cancelled(void);
void ob_memory_begin(void);
void ob_memory_cleanup(void);
int ob_memory_failed(void);
size_t ob_memory_live(void);
size_t ob_memory_peak(void);
#ifndef PACKAGE_VERSION
#define PACKAGE_VERSION "0.12"
#endif
#ifndef OB_ALLOC_IMPLEMENTATION
#define HAVE_STRDUP 1
#define malloc ob_malloc
#define calloc ob_calloc
#define realloc ob_realloc
#define free ob_free
#define strdup ob_strdup
#endif
#endif
