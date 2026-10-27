/* Separate, untimed executable. Counts direct allocation API calls from the
 * linked code, not glibc's internal requests or Goose's arena suballocations. */
#define _GNU_SOURCE
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include <sys/mman.h>
#include <sys/types.h>
static uint64_t calls[6];
extern void *__real_malloc(size_t);
extern void *__real_calloc(size_t,size_t);
extern void *__real_realloc(void *,size_t);
extern void __real_free(void *);
extern void *__real_mmap(void *,size_t,int,int,int,off_t);
extern int __real_munmap(void *,size_t);
void *__wrap_malloc(size_t n){calls[0]++;return __real_malloc(n);}
void *__wrap_calloc(size_t n,size_t s){calls[1]++;return __real_calloc(n,s);}
void *__wrap_realloc(void *p,size_t n){calls[2]++;return __real_realloc(p,n);}
void __wrap_free(void *p){if(p)calls[3]++;__real_free(p);}
void *__wrap_mmap(void *p,size_t n,int prot,int flags,int fd,off_t off){calls[4]++;return __real_mmap(p,n,prot,flags,fd,off);}
int __wrap_munmap(void *p,size_t n){calls[5]++;return __real_munmap(p,n);}
void allocation_counts(uint64_t *out){memcpy(out,calls,sizeof calls);}
