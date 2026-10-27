/* Initialization/ABI adapter; all packing and joining logic is in Goose. */
#include "owned_batches.h"
#include <pthread.h>
#include <stdint.h>
_Static_assert(sizeof(void *) == 8 && sizeof(sl_u8) == 16, "64-bit slice ABI required");
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static int initialized;
static pthread_t owner;
int32_t pyib_owned_batch_abi(void) { return 1; }
int32_t pyib_owned_batch_initialize(void) {
    pthread_mutex_lock(&lock);
    if (initialized) {
        int valid = pthread_equal(owner, pthread_self());
        pthread_mutex_unlock(&lock);
        return valid;
    }
    goose_init(0, NULL);
    owner = pthread_self();
    initialized = 1;
    pthread_mutex_unlock(&lock);
    return 1;
}
