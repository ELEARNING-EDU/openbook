#define OB_ALLOC_IMPLEMENTATION
#include "OBAlloc.h"
#include <stddef.h>
#define OB_SINGLE (64u * 1024u * 1024u)
#define OB_TOTAL (256u * 1024u * 1024u)
typedef union Header Header;
union Header { struct { size_t bytes; Header *previous; Header *next; } value; long double align; void *pointer; };
static __thread Header *head;
static __thread size_t live_bytes, peak_bytes;
static __thread int failed, cancelled;
static __thread OBCancellation cancellation;
static __thread void *cancellation_context;
void ob_memory_set_cancellation(OBCancellation callback, void *context) { cancellation=callback; cancellation_context=context; cancelled=0; }
int ob_memory_poll_cancellation(void) { if(cancellation && cancellation(cancellation_context)) cancelled=1; return cancelled; }
int ob_memory_was_cancelled(void) { return cancelled; }
void ob_memory_begin(void) { failed = 0; peak_bytes = live_bytes; }
int ob_memory_failed(void) { return failed; }
size_t ob_memory_live(void) { return live_bytes; }
size_t ob_memory_peak(void) { return peak_bytes; }
void *ob_malloc(size_t size) {
    if(ob_memory_poll_cancellation()) return NULL;
    if (size > OB_SINGLE || size > OB_TOTAL - live_bytes || size > SIZE_MAX - sizeof(Header)) { failed = 1; return NULL; }
    Header *h = malloc(sizeof(Header) + size);
    if (!h) { failed = 1; return NULL; }
    h->value.bytes = size;
    h->value.previous = NULL; h->value.next = head;
    if(head) head->value.previous = h;
    head = h;
    live_bytes += size;
    if (live_bytes > peak_bytes) peak_bytes = live_bytes;
    return h + 1;
}
void ob_free(void *p) {
    if (p) {
        Header *h = (Header *)p - 1;
        if(h->value.previous) h->value.previous->value.next = h->value.next; else head = h->value.next;
        if(h->value.next) h->value.next->value.previous = h->value.previous;
        live_bytes -= h->value.bytes; free(h);
    }
}
void ob_memory_cleanup(void) {
    while(head) { Header *next=head->value.next; free(head); head=next; }
    live_bytes=0; cancellation=NULL; cancellation_context=NULL;
}
void *ob_calloc(size_t count, size_t size) {
    if (size && count > SIZE_MAX / size) { failed = 1; return NULL; }
    size_t total = count * size;
    void *p = ob_malloc(total);
    if (p) memset(p, 0, total);
    return p;
}
void *ob_realloc(void *p, size_t size) {
    if(ob_memory_poll_cancellation()) return NULL;
    if (!p) return ob_malloc(size);
    if (!size) { ob_free(p); return NULL; }
    Header *old = (Header *)p - 1;
    size_t previous = old->value.bytes;
    Header *before=old->value.previous, *after=old->value.next;
    if (size > OB_SINGLE || size > OB_TOTAL - (live_bytes - previous)) { failed = 1; return NULL; }
    Header *next = realloc(old, sizeof(Header) + size);
    if (!next) { failed = 1; return NULL; }
    next->value.bytes = size;
    if(before) before->value.next=next; else head=next;
    if(after) after->value.previous=next;
    live_bytes = live_bytes - previous + size;
    if (live_bytes > peak_bytes) peak_bytes = live_bytes;
    return next + 1;
}
char *ob_strdup(const char *s) {
    if (!s) return NULL;
    size_t length = strnlen(s, OB_SINGLE);
    if (length >= OB_SINGLE) { failed = 1; return NULL; }
    char *copy = ob_malloc(length + 1);
    if (copy) memcpy(copy, s, length + 1);
    return copy;
}
