/* Per-thread attribute storage for native local objects.
 *
 * Runtime tables and GC remain process-global. Foreign threads must bracket
 * ALL runtime access with runtime_enter/leave, including initializer callbacks.
 * Generated local subclasses use this ABI; Python's Thread API is separate.
 * Entries weakly name their object: tracing a live object retains every
 * thread's slots, but a cycle through those slots cannot keep the object alive.
 */
#ifndef _POSIX_C_SOURCE
#define _POSIX_C_SOURCE 200809L
#endif
#include "pyib_rt.h"
#include "sync.h"
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct LocalObject LocalObject;
typedef struct LocalThread LocalThread;
typedef struct LocalEntry LocalEntry;

struct LocalEntry {
    LocalObject *owner;
    LocalThread *thread;
    double attrs;
    bool initializing;
    LocalEntry *next_object;
    LocalEntry *next_thread;
};

struct LocalObject {
    double object;
    int32_t slots;
    PyibLocalInit initialize;
    double arguments;
    bool bound;
    LocalEntry *entries;
    LocalObject *next;
};

struct LocalThread { LocalEntry *entries; };

static LocalObject *locals;
static pthread_once_t once = PTHREAD_ONCE_INIT;
static pthread_mutex_t execution;
static pthread_mutex_t locals_mutex;
static pthread_key_t thread_key;
static pthread_key_t depth_key;

static void thread_exit(void *value);

static _Noreturn void local_error(const char *message) {
    fprintf(stderr, "pyib: %s\n", message);
    exit(1);
}

static void checked(int code) {
    if (code != 0) local_error("native thread-local synchronization failed");
}

static void setup(void) {
    pthread_mutexattr_t attributes;
    checked(pthread_mutexattr_init(&attributes));
    checked(pthread_mutexattr_settype(&attributes, PTHREAD_MUTEX_RECURSIVE));
    checked(pthread_mutex_init(&execution, &attributes));
    checked(pthread_mutexattr_destroy(&attributes));
    pthread_mutexattr_t rec_locals;
    checked(pthread_mutexattr_init(&rec_locals));
    checked(pthread_mutexattr_settype(&rec_locals, PTHREAD_MUTEX_RECURSIVE));
    checked(pthread_mutex_init(&locals_mutex, &rec_locals));
    checked(pthread_mutexattr_destroy(&rec_locals));
    checked(pthread_key_create(&thread_key, thread_exit));
    checked(pthread_key_create(&depth_key, NULL));
}

static int32_t get_enter_depth(void) {
    return (int32_t)(intptr_t)pthread_getspecific(depth_key);
}

static void set_enter_depth(int32_t depth) {
    checked(pthread_setspecific(depth_key, (void *)(intptr_t)depth));
}

void pyib_runtime_enter(void) {
    checked(pthread_once(&once, setup));
    pyib_gc_enter_blocking();
    checked(pthread_mutex_lock(&execution));
    set_enter_depth(get_enter_depth() + 1);
    pyib_gc_leave_blocking();
}

void pyib_runtime_leave(void) {
    int32_t depth = get_enter_depth();
    if (depth > 0) set_enter_depth(depth - 1);
    checked(pthread_mutex_unlock(&execution));
}

int32_t pyib_runtime_begin_blocking(void) {
    checked(pthread_once(&once, setup));
    pyib_gc_enter_blocking();
    int32_t depth = get_enter_depth();
    if (depth > 0) {
        set_enter_depth(0);
        for (int32_t i = 0; i < depth; i++) {
            checked(pthread_mutex_unlock(&execution));
        }
    }
    return depth;
}

void pyib_runtime_end_blocking(int32_t depth) {
    checked(pthread_once(&once, setup));
    if (depth > 0) {
        for (int32_t i = 0; i < depth; i++) {
            checked(pthread_mutex_lock(&execution));
        }
        set_enter_depth(depth);
    }
    pyib_gc_leave_blocking();
}

static void *allocate(size_t size) {
    void *value = calloc(1, size);
    if (value == NULL) local_error("native thread-local allocation failed");
    return value;
}

static LocalThread *current_thread(void) {
    checked(pthread_once(&once, setup));
    LocalThread *thread = pthread_getspecific(thread_key);
    if (thread == NULL) {
        thread = allocate(sizeof *thread);
        checked(pthread_setspecific(thread_key, thread));
    }
    return thread;
}

static void unlink_entry(LocalEntry *entry, bool release_slots) {
    LocalEntry **at = &entry->owner->entries;
    while (*at != entry) at = &(*at)->next_object;
    *at = entry->next_object;
    at = &entry->thread->entries;
    while (*at != entry) at = &(*at)->next_thread;
    *at = entry->next_thread;
    if (release_slots) pyib_slots_release(entry->attrs);
    free(entry);
}

static void thread_exit(void *value) {
    LocalThread *thread = value;
    checked(pthread_once(&once, setup));
    checked(pthread_mutex_lock(&locals_mutex));
    while (thread->entries != NULL) unlink_entry(thread->entries, true);
    free(thread);
    checked(pthread_mutex_unlock(&locals_mutex));
}

void pyib_local_thread_clear(void) {
    checked(pthread_once(&once, setup));
    LocalThread *thread = pthread_getspecific(thread_key);
    if (thread != NULL) {
        checked(pthread_setspecific(thread_key, NULL));
        thread_exit(thread);
    }
}

static LocalObject *find(double object) {
    for (LocalObject *local = locals; local != NULL; local = local->next) {
        if (local->object == object) return local;
    }
    return NULL;
}

double pyib_local_new(int32_t class_index, int32_t slot_count, PyibLocalInit initialize) {
    if (slot_count < 0) local_error("negative native thread-local slot count");
    checked(pthread_once(&once, setup));
    LocalObject *local = allocate(sizeof *local);
    local->object = pyib_object_new(class_index, 0);
    local->slots = slot_count;
    local->initialize = initialize;
    checked(pthread_mutex_lock(&locals_mutex));
    local->next = locals;
    locals = local;
    checked(pthread_mutex_unlock(&locals_mutex));
    return local->object;
}

static double local_attrs(double object, bool constructing) {
    checked(pthread_once(&once, setup));
    checked(pthread_mutex_lock(&locals_mutex));
    LocalObject *local = find(object);
    if (local == NULL) {
        checked(pthread_mutex_unlock(&locals_mutex));
        local_error("not a live native thread-local object");
    }
    LocalThread *thread = current_thread();
    for (LocalEntry *entry = thread->entries; entry != NULL; entry = entry->next_thread) {
        /* Return an initializing entry as well, so __init__ can read and write
         * its own attributes without recursively invoking itself. */
        if (entry->owner == local) {
            double attrs = entry->attrs;
            checked(pthread_mutex_unlock(&locals_mutex));
            return attrs;
        }
    }
    LocalEntry *entry = allocate(sizeof *entry);
    entry->owner = local;
    entry->thread = thread;
    entry->attrs = pyib_slots_new(local->slots);
    entry->initializing = true;
    entry->next_object = local->entries;
    local->entries = entry;
    entry->next_thread = thread->entries;
    thread->entries = entry;
    double attrs = entry->attrs;
    PyibLocalInit init = local->initialize;
    double args = local->arguments;
    checked(pthread_mutex_unlock(&locals_mutex));
    if (init != NULL && init(object, args) != 0) {
        checked(pthread_mutex_lock(&locals_mutex));
        if (constructing) entry->initializing = false;
        else unlink_entry(entry, true);
        checked(pthread_mutex_unlock(&locals_mutex));
        return NAN;
    }
    checked(pthread_mutex_lock(&locals_mutex));
    entry->initializing = false;
    checked(pthread_mutex_unlock(&locals_mutex));
    return attrs;
}

double pyib_local_attrs(double object) { return local_attrs(object, false); }
double pyib_local_construct(double object) { return local_attrs(object, true); }

void pyib_local_bind(double object, double arguments) {
    checked(pthread_once(&once, setup));
    checked(pthread_mutex_lock(&locals_mutex));
    LocalObject *local = find(object);
    if (local == NULL || local->bound || local->entries != NULL) {
        checked(pthread_mutex_unlock(&locals_mutex));
        local_error("cannot replace native thread-local constructor arguments");
    }
    local->arguments = arguments;
    local->bound = true;
    checked(pthread_mutex_unlock(&locals_mutex));
}

double pyib_object_storage(double object) {
    checked(pthread_once(&once, setup));
    checked(pthread_mutex_lock(&locals_mutex));
    bool is_local = find(object) != NULL;
    checked(pthread_mutex_unlock(&locals_mutex));
    if (is_local) return pyib_local_attrs(object);
    int32_t id = pyib_id_index_checked(object, "object", pyib_next_object_id, pyib_object_gens);
    if (pyib_object_class[id] < 0) local_error("not a live native object");
    return pyib_object_attrs[id];
}

void pyib_local_gc_roots(PyibLocalRetain retain, void *context) {
    for (LocalObject *local = locals; local != NULL; local = local->next) {
        for (LocalEntry *entry = local->entries; entry != NULL; entry = entry->next_object) {
            if (entry->initializing) {
                retain(context, local->object, PYIB_TAG_OBJECT);
                break;
            }
        }
    }
}

void pyib_local_gc_trace(double object, PyibLocalSlotsVisit visit, PyibLocalRetain retain, void *context) {
    LocalObject *local = find(object);
    if (local != NULL) {
        if (local->bound) retain(context, local->arguments, PYIB_TAG_TUPLE);
        for (LocalEntry *entry = local->entries; entry != NULL; entry = entry->next_object) {
            visit(context, entry->attrs);
        }
    }
}

void pyib_local_forget(double object) {
    checked(pthread_once(&once, setup));
    checked(pthread_mutex_lock(&locals_mutex));
    LocalObject **at = &locals;
    while (*at != NULL && (*at)->object != object) at = &(*at)->next;
    if (*at != NULL) {
        LocalObject *local = *at;
        while (local->entries != NULL) unlink_entry(local->entries, true);
        *at = local->next;
        free(local);
    }
    checked(pthread_mutex_unlock(&locals_mutex));
}

void pyib_locals_free_all(void) {
    /* Whole-runtime teardown may free the slots table first. Unlink only:
     * slots_free_all owns all slot buffers, including these attribute rows. */
    while (locals != NULL) {
        LocalObject *local = locals;
        while (local->entries != NULL) unlink_entry(local->entries, false);
        locals = local->next;
        free(local);
    }
}
