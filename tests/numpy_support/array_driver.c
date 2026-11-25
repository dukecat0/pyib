/* A tiny interpreter over `runtime/arrays.c`, so a program can be run against
 * the array runtime and against numpy and the two diffed.
 *
 * Test scaffolding, not runtime: it lives here rather than in runtime/ because
 * nothing compiled by pyib will ever contain it. One command per line on stdin,
 * one line of output per command that produces any. Every command that builds
 * an array pushes it, so commands refer to earlier results by index.
 *
 * See `check_arrays.py`, which generates the programs and mirrors them in
 * numpy.
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "arrays.h"

/* arrays.c bumps the collector's allocation counter. Standalone there is no
 * collector, so the counter is defined here and read by nothing. */
int32_t pyib_gc_allocated = 0;

#define MAX_ARRAYS 4096

static double stack[MAX_ARRAYS];
static int stack_size = 0;

static void push(double id) {
    if (stack_size >= MAX_ARRAYS) {
        fprintf(stderr, "driver: too many arrays\n");
        exit(1);
    }
    stack[stack_size++] = id;
}

static double at(int index) {
    if (index < 0 || index >= stack_size) {
        fprintf(stderr, "driver: bad array index %d\n", index);
        exit(1);
    }
    return stack[index];
}

static void emit(double id) {
    int32_t needed = pyib_array_text(id, NULL, 0);
    char *text = malloc((size_t)needed + 1);
    pyib_array_text(id, text, needed + 1);
    printf("%s\n", text);
    free(text);
}

/* A double printed so the Python side can compare exactly: shortest form that
 * round-trips, which `%.17g` guarantees. The comparison is on the parsed value,
 * so the spelling only has to be lossless. */
static void emit_double(double value) { printf("%.17g\n", value); }

int main(void) {
    static char line[1048576];
    while (fgets(line, sizeof line, stdin)) {
        char command[32];
        if (sscanf(line, "%31s", command) != 1) {
            continue;
        }
        const char *rest = line + strlen(command);

        if (strcmp(command, "zeros") == 0) {
            long long n;
            sscanf(rest, "%lld", &n);
            push(pyib_array_zeros((double)n));
        } else if (strcmp(command, "ones") == 0) {
            long long n;
            sscanf(rest, "%lld", &n);
            push(pyib_array_ones((double)n));
        } else if (strcmp(command, "arange") == 0) {
            double start, stop, step;
            int dtype;
            sscanf(rest, "%lf %lf %lf %d", &start, &stop, &step, &dtype);
            push(pyib_array_arange(start, stop, step, dtype));
        } else if (strcmp(command, "linspace") == 0) {
            double a, b;
            long long n;
            sscanf(rest, "%lf %lf %lld", &a, &b, &n);
            push(pyib_array_linspace(a, b, (double)n));
        } else if (strcmp(command, "fromlist") == 0) {
            int dtype;
            long long n;
            int consumed = 0;
            sscanf(rest, "%d %lld%n", &dtype, &n, &consumed);
            const char *cursor = rest + consumed;
            double id = pyib_array_new(dtype, 1, (double)n, 0);
            for (long long i = 0; i < n; i++) {
                double value = 0;
                int step = 0;
                sscanf(cursor, "%lf%n", &value, &step);
                cursor += step;
                pyib_array_set(id, (double)i, value);
            }
            push(id);
        } else if (strcmp(command, "binop") == 0) {
            int a, b, op;
            sscanf(rest, "%d %d %d", &a, &b, &op);
            push(pyib_array_binop(at(a), at(b), op));
        } else if (strcmp(command, "matmul") == 0) {
            int a, b, dtype, out, casting;
            sscanf(rest, "%d %d %d %d %d", &a, &b, &dtype, &out, &casting);
            push(pyib_array_matmul(at(a), at(b), out < 0 ? -1 : at(out), dtype, casting));
        } else if (strcmp(command, "join") == 0) {
            int count, axis, stack_mode, dtype, out, casting, consumed;
            sscanf(rest, "%d %d %d %d %d %d%n", &count, &axis, &stack_mode, &dtype, &out, &casting, &consumed);
            if (count < 0 || count > MAX_ARRAYS) return 1;
            double inputs[MAX_ARRAYS];
            const char *cursor = rest + consumed;
            for (int i = 0; i < count; i++) {
                int index, step; sscanf(cursor, "%d%n", &index, &step);
                cursor += step; inputs[i] = at(index);
            }
            push(pyib_array_join(count, inputs, axis, stack_mode != 0, dtype, out < 0 ? -1 : at(out), casting));
        } else if (strcmp(command, "binary_into") == 0) {
            int a, b, op, out, mask;
            sscanf(rest, "%d %d %d %d %d", &a, &b, &op, &out, &mask);
            push(pyib_array_binary_into(at(a), at(b), op, out < 0 ? -1 : at(out), mask < 0 ? -1 : at(mask)));
        } else if (strcmp(command, "reshape_nd") == 0) {
            int a, rank, consumed;
            int64_t shape[PYIB_ARRAY_MAX_NDIM];
            sscanf(rest, "%d %d%n", &a, &rank, &consumed);
            if (rank < 0 || rank > PYIB_ARRAY_MAX_NDIM) return 1;
            const char *cursor = rest + consumed;
            for (int axis = 0; axis < rank; axis++) {
                long long extent; int step; sscanf(cursor, "%lld%n", &extent, &step);
                shape[axis] = extent; cursor += step;
            }
            push(pyib_array_reshape_shape(at(a), rank, shape));
        } else if (strcmp(command, "reduce") == 0) {
            int a, op, count, keep, dtype, out, consumed;
            int64_t axes[PYIB_ARRAY_MAX_NDIM];
            sscanf(rest, "%d %d %d %d %d %d%n", &a, &op, &keep, &dtype, &out, &count, &consumed);
            if (count > PYIB_ARRAY_MAX_NDIM) return 1;
            const char *cursor = rest + consumed;
            for (int axis = 0; axis < count; axis++) {
                long long value; int step; sscanf(cursor, "%lld%n", &value, &step);
                axes[axis] = value; cursor += step;
            }
            push(pyib_array_reduce(at(a), op, count, axes, keep != 0, dtype, out < 0 ? -1 : at(out)));
        } else if (strcmp(command, "scale_add") == 0) {
            int a, b;
            double scale;
            sscanf(rest, "%d %lf %d", &a, &scale, &b);
            push(pyib_array_scale_add(at(a), scale, at(b)));
        } else if (strcmp(command, "unary") == 0) {
            int a, op;
            sscanf(rest, "%d %d", &a, &op);
            push(pyib_array_unary(at(a), op));
        } else if (strcmp(command, "unary_into") == 0) {
            int a, op, out, mask;
            sscanf(rest, "%d %d %d %d", &a, &op, &out, &mask);
            push(pyib_array_unary_into(at(a), op, out < 0 ? -1 : at(out), mask < 0 ? -1 : at(mask)));
        } else if (strcmp(command, "slice") == 0) {
            int a;
            long long start, stop, step;
            sscanf(rest, "%d %lld %lld %lld", &a, &start, &stop, &step);
            push(pyib_array_slice(at(a), (double)start, (double)stop, (double)step));
        } else if (strcmp(command, "reshape") == 0) {
            int a, ndim;
            long long rows, columns;
            sscanf(rest, "%d %d %lld %lld", &a, &ndim, &rows, &columns);
            push(pyib_array_reshape(at(a), ndim, (double)rows, (double)columns));
        } else if (strcmp(command, "transpose") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            push(pyib_array_transpose(at(a)));
        } else if (strcmp(command, "row") == 0) {
            int a;
            long long index;
            sscanf(rest, "%d %lld", &a, &index);
            push(pyib_array_row(at(a), (double)index));
        } else if (strcmp(command, "copy") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            push(pyib_array_copy(at(a)));
        } else if (strcmp(command, "setitem") == 0) {
            int a;
            long long index;
            double value;
            sscanf(rest, "%d %lld %lf", &a, &index, &value);
            pyib_array_set(at(a), (double)index, value);
        } else if (strcmp(command, "print") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            emit(at(a));
        } else if (strcmp(command, "values") == 0) {
            int a; sscanf(rest, "%d", &a); double id = at(a);
            printf("values:");
            for (int64_t i = 0; i < (int64_t)pyib_array_size(id); i++) printf(" %.17g", pyib_array_get(id, (double)i));
            printf("\n");
        } else if (strcmp(command, "sum") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            emit_double(pyib_array_sum(at(a)));
        } else if (strcmp(command, "mean") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            emit_double(pyib_array_mean(at(a)));
        } else if (strcmp(command, "extreme") == 0) {
            int a, want_max;
            sscanf(rest, "%d %d", &a, &want_max);
            emit_double(pyib_array_extreme(at(a), want_max != 0));
        } else if (strcmp(command, "strides") == 0) {
            int a; sscanf(rest, "%d", &a); double id = at(a);
            int32_t rank = pyib_array_ndim(id);
            printf("(");
            for (int32_t axis = 0; axis < rank; axis++) printf("%s%.0f", axis ? ", " : "", pyib_array_stride_at(id, axis));
            printf(rank == 1 ? ",)\n" : ")\n");
        } else if (strcmp(command, "shape") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            char text[2048];
            pyib_array_shape_text(at(a), text, (int32_t)sizeof text);
            printf("%s\n", text);
        } else if (strcmp(command, "dtype") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            int32_t dtype = pyib_array_dtype(at(a));
            printf("%s\n", dtype == PYIB_DTYPE_F64  ? "float64"
                           : dtype == PYIB_DTYPE_I64 ? "int64"
                           : dtype == PYIB_DTYPE_F16 ? "float16"
                           : dtype == PYIB_DTYPE_F32 ? "float32"
                           : dtype == PYIB_DTYPE_I8 ? "int8"
                                                     : "bool");
        } else if (strcmp(command, "size") == 0) {
            int a;
            sscanf(rest, "%d", &a);
            printf("%lld %d\n", (long long)pyib_array_size(at(a)),
                   pyib_array_ndim(at(a)));
        } else {
            fprintf(stderr, "driver: unknown command '%s'\n", command);
            return 1;
        }
        fflush(stdout);
    }
    return 0;
}
