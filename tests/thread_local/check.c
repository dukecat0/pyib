#include "pyib_rt.h"
#include <assert.h>
#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>

static double roots[2];
static int32_t root_tags[2] = {PYIB_TAG_OBJECT, PYIB_TAG_NONE};
static const double *root_values[] = {&roots[0], &roots[1]};
static const int32_t *root_kinds[] = {&root_tags[0], &root_tags[1]};
static int init_calls;

static int row(double value) { return (int)pyib_id_index_of(value); }
static void force_gc(void) { pyib_gc_threshold = 0; pyib_gc_safepoint(); }
static bool live_slots(double slots) {
    return pyib_slot_counts[row(slots)] >= 0 && pyib_slot_gens[row(slots)] == pyib_id_gen_of(slots);
}
static bool live_list(double list) {
    return pyib_list_capacities[row(list)] > 0 && pyib_list_gens[row(list)] == pyib_id_gen_of(list);
}

static int32_t initialize(double object, double arguments) {
    (void)arguments;
    init_calls++;
    double attrs = pyib_local_attrs(object); /* reentrant access must not reinitialize */
    int slot = row(attrs);
    assert(pyib_slot_tags[slot][0] == PYIB_TAG_UNSET);
    double list = pyib_list_new();
    pyib_slot_values[slot][0] = list;
    pyib_slot_tags[slot][0] = PYIB_TAG_LIST;
    /* A self-cycle must not become a permanent root via the thread registry. */
    pyib_slot_values[slot][1] = object;
    pyib_slot_tags[slot][1] = PYIB_TAG_OBJECT;
    pyib_slot_values[slot][2] = pyib_str_new("local", 5);
    pyib_slot_tags[slot][2] = PYIB_TAG_STRING;
    force_gc(); /* active initialization roots even an otherwise unrooted receiver */
    assert(pyib_object_class[row(object)] == 7);
    assert(live_slots(attrs) && live_list(list));
    return 0;
}

typedef struct {
    int number;
    double attrs;
    double list;
    double text;
} Work;

static pthread_mutex_t gate = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t changed = PTHREAD_COND_INITIALIZER;
static int ready;
static bool released;

static void wait_ready(int count) {
    assert(pthread_mutex_lock(&gate) == 0);
    while (ready < count) assert(pthread_cond_wait(&changed, &gate) == 0);
    assert(pthread_mutex_unlock(&gate) == 0);
}

static void release_workers(void) {
    assert(pthread_mutex_lock(&gate) == 0);
    released = true;
    assert(pthread_cond_broadcast(&changed) == 0);
    assert(pthread_mutex_unlock(&gate) == 0);
}

static void *worker(void *value) {
    Work *work = value;
    pyib_runtime_enter();
    work->attrs = pyib_local_attrs(roots[0]);
    work->list = pyib_slot_values[row(work->attrs)][0];
    work->text = pyib_slot_values[row(work->attrs)][2];
    assert(pyib_list_lengths[row(work->list)] == 0);
    pyib_list_append(work->list, work->number, PYIB_TAG_INT);
    pyib_runtime_leave();
    assert(pthread_mutex_lock(&gate) == 0);
    ready++;
    assert(pthread_cond_broadcast(&changed) == 0);
    while (!released) assert(pthread_cond_wait(&changed, &gate) == 0);
    assert(pthread_mutex_unlock(&gate) == 0);
    pyib_runtime_enter();
    assert(pyib_local_attrs(roots[0]) == work->attrs);
    assert(live_list(work->list));
    assert(pyib_list_lengths[row(work->list)] == 1);
    assert(pyib_list_value_ptrs[row(work->list)][0] == work->number);
    assert(pyib_string_lengths[row(work->text)] == 5);
    assert(memcmp(pyib_string_ptrs[row(work->text)], "local", 5) == 0);
    pyib_runtime_leave();
    return NULL; /* pthread-key destructor must release this thread's storage */
}

static void *short_worker(void *unused) {
    (void)unused;
    pyib_runtime_enter();
    double attrs = pyib_local_attrs(roots[0]);
    double list = pyib_slot_values[row(attrs)][0];
    assert(pyib_list_lengths[row(list)] == 0); /* no state from a reused OS thread id */
    pyib_list_append(list, 99, PYIB_TAG_INT);
    pyib_runtime_leave();
    return NULL;
}

static void isolated_threads(void) {
    roots[0] = pyib_local_new(7, 3, initialize);
    assert(init_calls == 0); /* allocation and construction's initialization are separate */
    double main_attrs = pyib_local_attrs(roots[0]);
    double main_list = pyib_slot_values[row(main_attrs)][0];
    pyib_list_append(main_list, 1000, PYIB_TAG_INT);
    assert(pyib_local_attrs(roots[0]) == main_attrs && init_calls == 1);
    Work work[2] = {{.number = 1}, {.number = 2}};
    pthread_t threads[2];
    for (int i = 0; i < 2; i++) assert(pthread_create(&threads[i], NULL, worker, &work[i]) == 0);
    pyib_runtime_leave();
    wait_ready(2);
    pyib_runtime_enter();
    force_gc(); /* preserve the slots/values of both parked threads */
    assert(init_calls == 3);
    assert(work[0].attrs != work[1].attrs && work[0].list != work[1].list);
    for (int i = 0; i < 2; i++) {
        assert(work[i].attrs != main_attrs && live_slots(work[i].attrs));
        assert(work[i].list != main_list && live_list(work[i].list));
    }
    assert(pyib_local_attrs(roots[0]) == main_attrs);
    assert(pyib_list_value_ptrs[row(main_list)][0] == 1000);
    pyib_runtime_leave();
    release_workers();
    for (int i = 0; i < 2; i++) assert(pthread_join(threads[i], NULL) == 0);
    pyib_runtime_enter();
    for (int i = 0; i < 2; i++) assert(!live_slots(work[i].attrs));
    force_gc();
    for (int i = 0; i < 2; i++) assert(!live_list(work[i].list));
    assert(live_list(main_list));
    for (int i = 0; i < 32; i++) {
        pthread_t thread;
        assert(pthread_create(&thread, NULL, short_worker, NULL) == 0);
        pyib_runtime_leave();
        assert(pthread_join(thread, NULL) == 0);
        pyib_runtime_enter();
        force_gc();
    }
    assert(init_calls == 35 && pyib_local_attrs(roots[0]) == main_attrs);
}

static int attempts;
static double failed_attrs, failed_list;
static int32_t retry_initialize(double object, double arguments) {
    attempts++;
    if (attempts > 1) return initialize(object, arguments);
    failed_attrs = pyib_local_attrs(object);
    failed_list = pyib_list_new();
    pyib_slot_values[row(failed_attrs)][0] = failed_list;
    pyib_slot_tags[row(failed_attrs)][0] = PYIB_TAG_LIST;
    force_gc();
    assert(live_list(failed_list));
    return 1;
}

static void initialization_lifecycle(void) {
    roots[1] = pyib_local_new(7, 3, retry_initialize);
    root_tags[1] = PYIB_TAG_OBJECT;
    assert(isnan(pyib_local_attrs(roots[1])) && attempts == 1);
    assert(!live_slots(failed_attrs));
    force_gc();
    assert(!live_list(failed_list));
    double attrs = pyib_local_attrs(roots[1]);
    assert(isfinite(attrs) && attrs != failed_attrs && attempts == 2);
    assert(pyib_local_attrs(roots[1]) == attrs && attempts == 2);
    int object_row = row(roots[1]);
    root_tags[1] = PYIB_TAG_NONE;
    force_gc();
    assert(pyib_object_class[object_row] < 0 && !live_slots(attrs));
    /* Constructor failure differs from a lazy failure: a receiver published by
     * __init__ keeps its partial attributes and does not reinitialize. */
    attempts = 0;
    roots[1] = pyib_local_new(7, 3, retry_initialize);
    root_tags[1] = PYIB_TAG_OBJECT;
    assert(isnan(pyib_local_construct(roots[1])) && attempts == 1);
    assert(pyib_local_attrs(roots[1]) == failed_attrs && attempts == 1);
    force_gc();
    assert(live_slots(failed_attrs) && live_list(failed_list));
    root_tags[1] = PYIB_TAG_NONE;
    force_gc();
    assert(!live_slots(failed_attrs) && !live_list(failed_list));
    /* The only reference during initialization is the active-initializer root.
     * Once it ends, even the self-cycle in its own attributes is collectable. */
    double temporary = pyib_local_new(7, 3, initialize);
    attrs = pyib_local_attrs(temporary);
    assert(live_slots(attrs));
    force_gc();
    assert(pyib_object_class[row(temporary)] < 0 && !live_slots(attrs));
    double old = pyib_local_new(7, 0, NULL);
    double old_attrs = pyib_local_attrs(old);
    pyib_object_release(old);
    double replacement = pyib_local_new(7, 0, NULL);
    assert(row(old) == row(replacement) && old != replacement);
    pyib_object_release(old); /* stale cleanup must not destroy the replacement */
    attrs = pyib_local_attrs(replacement);
    assert(live_slots(attrs) && !live_slots(old_attrs));
    pyib_object_release(replacement);
}

static double captured_value;
static int32_t initialize_arguments(double object, double arguments) {
    assert(pyib_list_lengths[row(arguments)] == 1);
    assert(pyib_list_value_ptrs[row(arguments)][0] == captured_value);
    double attrs = pyib_local_attrs(object);
    pyib_slot_values[row(attrs)][0] = captured_value;
    pyib_slot_tags[row(attrs)][0] = PYIB_TAG_LIST;
    force_gc();
    assert(live_list(arguments) && live_list(captured_value));
    return 0;
}

static void *argument_worker(void *unused) {
    (void)unused;
    pyib_runtime_enter();
    double attrs = pyib_local_attrs(roots[1]);
    assert(pyib_slot_values[row(attrs)][0] == captured_value);
    assert(pyib_list_value_ptrs[row(captured_value)][0] == 42);
    pyib_runtime_leave();
    return NULL;
}

static void retained_arguments(void) {
    roots[1] = pyib_local_new(7, 1, initialize_arguments);
    root_tags[1] = PYIB_TAG_OBJECT;
    double arguments = pyib_list_new();
    double value = pyib_list_new();
    captured_value = value;
    pyib_list_append(value, 42, PYIB_TAG_INT);
    pyib_list_append(arguments, value, PYIB_TAG_LIST);
    pyib_local_bind(roots[1], arguments);
    force_gc(); /* arguments survive before any thread has initialized slots */
    assert(live_list(arguments) && live_list(value));
    pyib_local_construct(roots[1]);
    pthread_t thread;
    assert(pthread_create(&thread, NULL, argument_worker, NULL) == 0);
    pyib_runtime_leave();
    assert(pthread_join(thread, NULL) == 0);
    pyib_runtime_enter();
    force_gc();
    assert(live_list(arguments) && pyib_list_value_ptrs[row(value)][0] == 42);
    root_tags[1] = PYIB_TAG_NONE;
    force_gc();
    assert(!live_list(arguments) && !live_list(value));
}

/* Collection can remove an object's entries from parked threads as well. Their
 * later thread-exit destructors must not follow freed registry links. */
static void *abandon_worker(void *unused) {
    (void)unused;
    pyib_runtime_enter();
    pyib_local_attrs(roots[1]);
    pyib_runtime_leave();
    assert(pthread_mutex_lock(&gate) == 0);
    ready++;
    assert(pthread_cond_broadcast(&changed) == 0);
    while (!released) assert(pthread_cond_wait(&changed, &gate) == 0);
    assert(pthread_mutex_unlock(&gate) == 0);
    return NULL;
}

static void collect_while_parked(void) {
    roots[1] = pyib_local_new(7, 3, initialize);
    root_tags[1] = PYIB_TAG_OBJECT;
    ready = 0;
    released = false;
    pthread_t thread;
    assert(pthread_create(&thread, NULL, abandon_worker, NULL) == 0);
    pyib_runtime_leave();
    wait_ready(1);
    pyib_runtime_enter();
    int object_row = row(roots[1]);
    root_tags[1] = PYIB_TAG_NONE;
    force_gc();
    assert(pyib_object_class[object_row] < 0);
    pyib_runtime_leave();
    release_workers();
    assert(pthread_join(thread, NULL) == 0);
    pyib_runtime_enter();
}

int main(void) {
    pyib_runtime_enter();
    pyib_runtime_enter(); /* initialization callbacks may nest guard scopes */
    pyib_runtime_leave();
    pyib_gc_init(root_values, root_kinds, 2);
    root_tags[0] = PYIB_TAG_NONE;
    roots[0] = pyib_local_new(7, 0, NULL);
    pyib_local_attrs(roots[0]);
    force_gc();
    root_tags[0] = PYIB_TAG_OBJECT;
    isolated_threads();
    initialization_lifecycle();
    retained_arguments();
    collect_while_parked();
    root_tags[0] = PYIB_TAG_NONE;
    force_gc();
    /* Teardown is valid with either table freed first and can be repeated. */
    for (int order = 0; order < 2; order++) {
        double object = pyib_local_new(7, 3, NULL);
        pyib_local_attrs(object);
        if (order == 0) { pyib_slots_free_all(); pyib_objects_free_all(); }
        else { pyib_objects_free_all(); pyib_slots_free_all(); }
    }
    pyib_local_thread_clear();
    pyib_local_thread_clear();
    pyib_list_free_all();
    pyib_runtime_leave();
    puts("thread-local runtime: isolation, initialization, GC, thread exit and reuse passed");
    return 0;
}
