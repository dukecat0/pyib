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
typedef void (*Dgemv)(int, int, int, int, double, const double *, int,
                      const double *, int, double, double *, int);
static Dgemm dgemm;
static Ddot ddot;
static Dgemv dgemv;
static bool initialized;

#if defined(__linux__)
/* `libblas.so.3` is whatever the system's BLAS alternative points at, and on
 * Debian/Ubuntu without OpenBLAS that is netlib's reference implementation:
 * unblocked, single-threaded, and slower than pyib's native kernel at every
 * size measured (DESIGN.md#numpy-validation-and-kernels). Take the generic
 * name only when the library identifies itself as an optimized one. */
static bool optimized_blas(void *handle) {
    return dlsym(handle, "openblas_get_config") || dlsym(handle, "bli_info_get_version_str") ||
           dlsym(handle, "MKL_Get_Version") || dlsym(handle, "mkl_get_version");
}
#endif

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
#if defined(__linux__)
        if (!custom && strcmp(libraries[i], "libblas.so.3") == 0 && !optimized_blas(handle)) {
            dlclose(handle);
            continue;
        }
#endif
        /* An unsuffixed OpenBLAS symbol can still use 64-bit integers. Never
         * call that ABI with this adapter's 32-bit dimensions. */
        typedef const char *(*Config)(void);
        Config config = (Config)dlsym(handle, "openblas_get_config");
        const char *description = config ? config() : NULL;
        if (!description || !strstr(description, "USE64BITINT"))
            dgemm = (Dgemm)dlsym(handle, "cblas_dgemm");
        if (dgemm) {
            ddot = (Ddot)dlsym(handle, "cblas_ddot");
            /* Optional: without it, matrix-vector products stay native. */
            dgemv = (Dgemv)dlsym(handle, "cblas_dgemv");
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
                            int64_t rows, int64_t columns, int64_t k, bool b_transposed) {
    /* Avoid library startup, dispatch and scanning for small products. Use
     * floating work estimates so the test cannot overflow an integer. A
     * product with one row or one column is a matrix-vector product. */
    bool dot = rows == 1 && columns == 1;
    bool vector = !dot && (rows == 1 || columns == 1);
    if (k < 2 || rows > INT_MAX || columns > INT_MAX || k > INT_MAX ||
        (double)rows * (double)columns * (double)k < 32768) return false;
    initialize();
    if (!dgemm || (dot && !ddot) || (vector && !dgemv)) return false;
    double amax = magnitude(a, rows * k), bmax = magnitude(b, k * columns);
    if (!isfinite(amax) || !isfinite(bmax)) return false;
    if (amax > 1 && bmax > (DBL_MAX / (double)k) / amax) return false;
    if (amax <= 1 && bmax > DBL_MAX / (double)k) return false;
    /* CblasRowMajor=101, CblasNoTrans=111, CblasTrans=112, LP64 CBLAS ABI. */
    if (dot) {
        *out = ddot((int)k, a, 1, b, 1);
    } else if (columns == 1) {
        /* (rows, k) @ (k,): either layout of a single column is contiguous. */
        dgemv(101, 111, (int)rows, (int)k, 1.0, a, (int)k, b, 1, 0.0, out, 1);
    } else if (rows == 1) {
        /* (k,) @ b is b^T a over b's (k, columns) rows, or the transposed
         * matrix's own (columns, k) rows times a. */
        if (b_transposed)
            dgemv(101, 111, (int)columns, (int)k, 1.0, b, (int)k, a, 1, 0.0, out, 1);
        else
            dgemv(101, 112, (int)k, (int)columns, 1.0, b, (int)columns, a, 1, 0.0, out, 1);
    } else {
        dgemm(101, 111, b_transposed ? 112 : 111, (int)rows, (int)columns, (int)k, 1.0,
              a, (int)k, b, b_transposed ? (int)k : (int)columns, 0.0, out, (int)columns);
    }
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
