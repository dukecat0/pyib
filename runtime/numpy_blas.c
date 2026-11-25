/* Optional LP64 CBLAS kernels. Loading at runtime keeps compiled programs
 * usable without BLAS and requires neither CPython nor NumPy's object model.
 * The array runtime is single-threaded; initialization follows that contract.
 * BLAS may use its own worker threads. Keep the library open for their lifetime.
 */
#include "numpy_blas.h"
#include "arrays.h"

#include <float.h>
#include <limits.h>
#include <math.h>
#include <stdlib.h>
#include <string.h>
#if defined(__APPLE__) || defined(__linux__)
#include <dlfcn.h>
#endif

typedef void (*Dgemm)(int, int, int, int, int, int, double, const double *, int,
                      const double *, int, double, double *, int);
typedef double (*Ddot)(int, const double *, int, const double *, int);
typedef void (*Sgemm)(int, int, int, int, int, int, float, const float *, int,
                      const float *, int, float, float *, int);
static Dgemm dgemm;
static Ddot ddot;
static Sgemm sgemm;
static bool initialized;

static void initialize(void) {
    if (initialized) return;
    initialized = true;
    const char *mode = getenv("PYIB_NUMPY_BACKEND");
    if (mode && strcmp(mode, "native") == 0) return;
    if (mode && strcmp(mode, "auto") != 0)
        pyib_array_trap("numpy: PYIB_NUMPY_BACKEND must be auto or native");
#if defined(__APPLE__) || defined(__linux__)
    const char *custom = getenv("PYIB_BLAS_LIBRARY");
    const char *libraries[] = {
#if defined(__APPLE__)
        "/System/Library/Frameworks/Accelerate.framework/Accelerate",
#else
        "libopenblas.so.0", "libopenblas.so", "libblas.so.3",
#endif
        NULL
    };
    for (int i = 0; custom ? i == 0 : libraries[i] != NULL; i++) {
        void *handle = dlopen(custom ? custom : libraries[i], RTLD_NOW | RTLD_LOCAL);
        if (!handle) continue;
        /* An unsuffixed OpenBLAS symbol can still use 64-bit integers. Never
         * call that ABI with this adapter's 32-bit dimensions. */
        typedef const char *(*Config)(void);
        Config config = (Config)dlsym(handle, "openblas_get_config");
        const char *description = config ? config() : NULL;
        if (!description || !strstr(description, "USE64BITINT"))
            dgemm = (Dgemm)dlsym(handle, "cblas_dgemm");
        if (dgemm) {
            ddot = (Ddot)dlsym(handle, "cblas_ddot");
            sgemm = (Sgemm)dlsym(handle, "cblas_sgemm");
            return;
        }
        dlclose(handle);
    }
    if (custom) pyib_array_trap("numpy: PYIB_BLAS_LIBRARY must provide LP64 cblas_dgemm");
#endif
}

/* Worker-thread floating-point flags need not reach the calling thread.
 * Nonfinite inputs and products which could overflow retain the native path,
 * where pyib's existing warning refusal is observable. This O(mk + kn) scan
 * is small beside a matrix product and does not change contraction precision.
 */
static double magnitude(const double *values, int64_t count) {
    /* IEEE float64's absolute bit patterns have the same order as magnitudes.
     * An integer max reduction vectorizes without fast-math, while NaN/Inf
     * still win over every finite value and force the native fallback. */
    uint64_t largest = 0;
    for (int64_t i = 0; i < count; i++) {
        uint64_t value;
        memcpy(&value, values + i, sizeof value);
        value &= UINT64_C(0x7fffffffffffffff);
        if (value > largest) largest = value;
    }
    double result;
    memcpy(&result, &largest, sizeof result);
    return result;
}

bool pyib_numpy_blas_matmul(double *out, const double *a, const double *b,
                            int64_t rows, int64_t columns, int64_t k) {
    /* Avoid library startup, dispatch and scanning for small products. Use
     * floating work estimates so the test cannot overflow an integer. */
    bool dot = rows == 1 && columns == 1;
    if ((!dot && (rows < 2 || columns < 2)) || k < 2 ||
        rows > INT_MAX || columns > INT_MAX || k > INT_MAX ||
        (double)rows * (double)columns * (double)k < 32768) return false;
    initialize();
    if (!dgemm || (dot && !ddot)) return false;
    double amax = magnitude(a, rows * k), bmax = magnitude(b, k * columns);
    if (!isfinite(amax) || !isfinite(bmax)) return false;
    if (amax > 1 && bmax > (DBL_MAX / (double)k) / amax) return false;
    if (amax <= 1 && bmax > DBL_MAX / (double)k) return false;
    if (dot) {
        *out = ddot((int)k, a, 1, b, 1);
        return true;
    }
    /* CblasRowMajor=101, CblasNoTrans=111, standard LP64 CBLAS ABI. */
    dgemm(101, 111, 111, (int)rows, (int)columns, (int)k, 1.0,
          a, (int)k, b, (int)columns, 0.0, out, (int)columns);
    return true;
}

/* float32 `matmul` through `cblas_sgemm`, which is what NumPy calls for
 * float32 products. The same guards as the float64 path: small products stay
 * native, and an operand that is non-finite or could overflow float32 keeps
 * the native loop, where the warning refusal is observable. */
static float magnitude_f32(const float *values, int64_t count) {
    uint32_t largest = 0;
    for (int64_t i = 0; i < count; i++) {
        uint32_t value;
        memcpy(&value, values + i, sizeof value);
        value &= UINT32_C(0x7fffffff);
        if (value > largest) largest = value;
    }
    float result;
    memcpy(&result, &largest, sizeof result);
    return result;
}

bool pyib_numpy_blas_matmul_f32(float *out, const float *a, const float *b,
                                int64_t rows, int64_t columns, int64_t k) {
    if (rows < 2 || columns < 2 || k < 2 || rows > INT_MAX || columns > INT_MAX || k > INT_MAX ||
        (double)rows * (double)columns * (double)k < 32768) return false;
    initialize();
    if (!sgemm) return false;
    double amax = magnitude_f32(a, rows * k), bmax = magnitude_f32(b, k * columns);
    if (!isfinite(amax) || !isfinite(bmax) || amax * bmax * (double)k > FLT_MAX) return false;
    sgemm(101, 111, 111, (int)rows, (int)columns, (int)k, 1.0f,
          a, (int)k, b, (int)columns, 0.0f, out, (int)columns);
    return true;
}

/* ------------------------------------------------------------ vector exp */

typedef void (*VectorExp)(double *, const double *, const int *);
static VectorExp vector_exp;
static bool vector_exp_initialized;

bool pyib_numpy_vector_exp(double *out, const double *in, int64_t count) {
    if (!vector_exp_initialized) {
        vector_exp_initialized = true;
#if defined(__APPLE__)
        void *handle = dlopen("/System/Library/Frameworks/Accelerate.framework/Accelerate",
                              RTLD_NOW | RTLD_LOCAL);
        if (handle) {
            vector_exp = (VectorExp)dlsym(handle, "vvexp");
            if (!vector_exp) dlclose(handle);
        }
#endif
    }
    if (!vector_exp) return false;
    /* vvexp counts in int; feed it bounded chunks. */
    while (count > 0) {
        int chunk = count > INT_MAX ? INT_MAX : (int)count;
        vector_exp(out, in, &chunk);
        out += chunk;
        in += chunk;
        count -= chunk;
    }
    return true;
}
