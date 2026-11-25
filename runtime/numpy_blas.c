/* Optional LP64 CBLAS kernels. Loading at runtime keeps compiled programs
 * usable without BLAS and requires neither CPython nor NumPy's object model.
 * The array runtime is single-threaded; initialization follows that contract.
 * BLAS may use its own worker threads. Keep the library open for their lifetime.
 */
#include "numpy_blas.h"
#include "arrays.h"

#include <fenv.h>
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
typedef void (*Sgemm)(int, int, int, int, int, int, float, const float *, int,
                      const float *, int, float, float *, int);
typedef void (*Sgemv)(int, int, int, int, float, const float *, int,
                      const float *, int, float, float *, int);
static Sgemm sgemm;
static Sgemv sgemv;
static bool initialized;
/* Whether the library is known to carry NaN and inf through every term the
 * way IEEE arithmetic does, including terms with an exact zero factor (NaN *
 * 0 and inf * 0 are NaN). Then a non-finite input always shows up as a
 * non-finite output, and checking the output replaces scanning the inputs.
 * Verified for OpenBLAS 0.3.26 (dgemm and sgemm with and without a transposed
 * operand, both dgemv and sgemv orientations, ddot; 1 and 12 threads). Not every BLAS does it:
 * netlib's reference dgemv skips a column whose multiplier is zero, so a NaN
 * there disappears. Unverified libraries keep the input scan. */
static bool ieee_propagation;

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
            ieee_propagation = description != NULL;
            ddot = (Ddot)dlsym(handle, "cblas_ddot");
            /* Optional: without it, matrix-vector products stay native. */
            dgemv = (Dgemv)dlsym(handle, "cblas_dgemv");
            sgemm = (Sgemm)dlsym(handle, "cblas_sgemm");
            sgemv = (Sgemv)dlsym(handle, "cblas_sgemv");
            return;
        }
        dlclose(handle);
    }
    if (custom) pyib_array_trap("numpy: PYIB_BLAS_LIBRARY must provide LP64 cblas_dgemm");
#endif
}

/* Worker-thread floating-point flags need not reach the calling thread, so a
 * BLAS product cannot report overflow or an invalid operation the way the
 * native kernel does. Non-finite inputs and products that overflow must
 * therefore take the native path, where pyib's warning refusal is observable.
 *
 * Two ways to arrange that. A library with `ieee_propagation` runs first and
 * its output is checked: any NaN or inf there -- from a non-finite input or
 * an overflow -- sends the product to the native kernel, which recomputes it
 * from scratch. That costs a pass over the rows x columns result. Any other
 * library has its inputs scanned first, an O(mk + kn) pass: for a large
 * matrix-vector product it reads the whole matrix a second time, as much
 * memory traffic as the product itself.
 *
 * `magnitude` is the largest absolute value, or NaN/inf if there is one.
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
    if (!ieee_propagation) {
        double amax = magnitude(a, rows * k), bmax = magnitude(b, k * columns);
        if (!isfinite(amax) || !isfinite(bmax)) return false;
        if (amax > 1 && bmax > (DBL_MAX / (double)k) / amax) return false;
        if (amax <= 1 && bmax > DBL_MAX / (double)k) return false;
    }
    /* A single-threaded BLAS runs on this thread and may leave its own flags
     * here. The output check below is what decides, so the call is made flag
     * neutral: a finite result keeps none, and a non-finite one is recomputed
     * natively, which raises its own. */
    fexcept_t flags;
    memset(&flags, 0, sizeof flags);
    if (ieee_propagation) fegetexceptflag(&flags, FE_ALL_EXCEPT);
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
    if (!ieee_propagation) return true;
    bool finite = isfinite(magnitude(out, rows * columns));
    fesetexceptflag(&flags, FE_ALL_EXCEPT);
    return finite;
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
                                int64_t rows, int64_t columns, int64_t k, bool b_transposed) {
    /* The float64 adapter's shapes and guard, one precision down: a product
     * with one row or one column is a matrix-vector product (sgemv), and a
     * dot product stays native. See pyib_numpy_blas_matmul. */
    bool vector = rows == 1 || columns == 1;
    if ((rows == 1 && columns == 1) || k < 2 || rows > INT_MAX || columns > INT_MAX || k > INT_MAX ||
        (double)rows * (double)columns * (double)k < 32768) return false;
    initialize();
    if (!sgemm || (vector && !sgemv)) return false;
    if (!ieee_propagation) {
        double amax = magnitude_f32(a, rows * k), bmax = magnitude_f32(b, k * columns);
        if (!isfinite(amax) || !isfinite(bmax) || amax * bmax * (double)k > FLT_MAX) return false;
    }
    fexcept_t flags;
    memset(&flags, 0, sizeof flags);
    if (ieee_propagation) fegetexceptflag(&flags, FE_ALL_EXCEPT);
    if (columns == 1) {
        sgemv(101, 111, (int)rows, (int)k, 1.0f, a, (int)k, b, 1, 0.0f, out, 1);
    } else if (rows == 1) {
        if (b_transposed)
            sgemv(101, 111, (int)columns, (int)k, 1.0f, b, (int)k, a, 1, 0.0f, out, 1);
        else
            sgemv(101, 112, (int)k, (int)columns, 1.0f, b, (int)columns, a, 1, 0.0f, out, 1);
    } else {
        sgemm(101, 111, b_transposed ? 112 : 111, (int)rows, (int)columns, (int)k, 1.0f,
              a, (int)k, b, b_transposed ? (int)k : (int)columns, 0.0f, out, (int)columns);
    }
    if (!ieee_propagation) return true;
    bool finite = isfinite(magnitude_f32(out, rows * columns));
    fesetexceptflag(&flags, FE_ALL_EXCEPT);
    return finite;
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
