/* Native `_sqlite3` runtime primitives backed by vendored
 * `third_party/sqlite3/sqlite3.c`.
 *
 * Every fallible helper returns a 2-tuple `(result, err)` where `err` is `None`
 * on success or a 2-element list `[errcode, message]` on failure (mapped to the
 * matching `sqlite3.*Error` subclass by `src/frontend/virtual_stdlib.rs`). */

#include "pyib_rt.h"
#include "sqlite3.h"

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    int in_use;
    sqlite3 *db;
} SqliteConn;

static SqliteConn *g_conns = NULL;
static int g_conns_cap = 0;

static int alloc_conn(sqlite3 *db) {
    for (int i = 0; i < g_conns_cap; i++) {
        if (!g_conns[i].in_use) {
            g_conns[i].in_use = 1;
            g_conns[i].db = db;
            return i + 1;
        }
    }
    int new_cap = g_conns_cap == 0 ? 16 : g_conns_cap * 2;
    SqliteConn *grown = (SqliteConn *)realloc(g_conns, (size_t)new_cap * sizeof(SqliteConn));
    if (!grown) {
        fprintf(stderr, "pyib: out of memory in _sqlite3\n");
        exit(1);
    }
    for (int i = g_conns_cap; i < new_cap; i++) {
        grown[i].in_use = 0;
        grown[i].db = NULL;
    }
    g_conns = grown;
    int idx = g_conns_cap;
    g_conns_cap = new_cap;
    g_conns[idx].in_use = 1;
    g_conns[idx].db = db;
    return idx + 1;
}

static sqlite3 *get_conn(double handle_f) {
    int id = (int)handle_f;
    if (id < 1 || id > g_conns_cap) return NULL;
    if (!g_conns[id - 1].in_use) return NULL;
    return g_conns[id - 1].db;
}

static double make_ok(double val, int32_t tag) {
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, val, tag);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    return tup;
}

static double make_err(int code, const char *msg) {
    double info = pyib_list_new_reserved(2);
    pyib_list_append(info, (double)code, PYIB_TAG_INT);
    const char *m = msg ? msg : "sqlite3 error";
    pyib_list_append(info, pyib_str_new(m, (int32_t)strlen(m)), PYIB_TAG_STRING);
    double tup = pyib_list_new_reserved(2);
    pyib_list_append(tup, 0.0, PYIB_TAG_NONE);
    pyib_list_append(tup, info, PYIB_TAG_LIST);
    return tup;
}

static char *dup_cstr(double str_id) {
    const char *buf = pyib_str_buffer(str_id);
    int32_t len = pyib_str_length(str_id);
    char *s = (char *)malloc((size_t)len + 1);
    if (!s) {
        fprintf(stderr, "pyib: out of memory in _sqlite3\n");
        exit(1);
    }
    if (len > 0) memcpy(s, buf, (size_t)len);
    s[len] = '\0';
    return s;
}

static int bind_value(sqlite3_stmt *stmt, int idx, double val, int32_t tag) {
    switch (tag) {
        case PYIB_TAG_NONE:
            return sqlite3_bind_null(stmt, idx);
        case PYIB_TAG_BOOL:
            return sqlite3_bind_int64(stmt, idx, val != 0.0 ? 1 : 0);
        case PYIB_TAG_INT:
            return sqlite3_bind_int64(stmt, idx, (sqlite3_int64)val);
        case PYIB_TAG_FLOAT:
            return sqlite3_bind_double(stmt, idx, val);
        case PYIB_TAG_STRING: {
            const char *s = pyib_str_buffer(val);
            int32_t len = pyib_str_length(val);
            return sqlite3_bind_text(stmt, idx, s, len, SQLITE_TRANSIENT);
        }
        case PYIB_TAG_BYTES:
        case PYIB_TAG_BYTEARRAY: {
            int32_t li = pyib_list_index(val);
            int32_t len = pyib_list_lengths[li];
            unsigned char *buf = (unsigned char *)malloc(len > 0 ? (size_t)len : 1);
            if (!buf) return SQLITE_NOMEM;
            for (int32_t i = 0; i < len; i++) {
                buf[i] = (unsigned char)((int64_t)pyib_list_value_ptrs[li][i] & 0xff);
            }
            int rc = sqlite3_bind_blob(stmt, idx, buf, len, SQLITE_TRANSIENT);
            free(buf);
            return rc;
        }
        default:
            return SQLITE_MISMATCH;
    }
}

double pyib_sqlite_version(void) {
    const char *v = sqlite3_libversion();
    return pyib_str_new(v, (int32_t)strlen(v));
}

double pyib_sqlite_open(double path_id) {
    char *path = dup_cstr(path_id);
    sqlite3 *db = NULL;
    int rc = sqlite3_open_v2(path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_URI, NULL);
    free(path);
    if (rc != SQLITE_OK) {
        const char *msg = db ? sqlite3_errmsg(db) : sqlite3_errstr(rc);
        double err = make_err(rc, msg);
        if (db) sqlite3_close(db);
        return err;
    }
    sqlite3_busy_timeout(db, 5000);
    int handle = alloc_conn(db);
    return make_ok((double)handle, PYIB_TAG_INT);
}

double pyib_sqlite_close(double handle_f) {
    int id = (int)handle_f;
    if (id < 1 || id > g_conns_cap || !g_conns[id - 1].in_use) {
        return make_ok(0.0, PYIB_TAG_NONE);
    }
    sqlite3 *db = g_conns[id - 1].db;
    g_conns[id - 1].in_use = 0;
    g_conns[id - 1].db = NULL;
    int rc = sqlite3_close_v2(db);
    if (rc != SQLITE_OK) return make_err(rc, sqlite3_errstr(rc));
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_sqlite_in_transaction(double handle_f) {
    sqlite3 *db = get_conn(handle_f);
    if (!db) return 0.0;
    return sqlite3_get_autocommit(db) == 0 ? 1.0 : 0.0;
}

double pyib_sqlite_total_changes(double handle_f) {
    sqlite3 *db = get_conn(handle_f);
    if (!db) return 0.0;
    return (double)sqlite3_total_changes64(db);
}

double pyib_sqlite_exec_script(double handle_f, double sql_id) {
    sqlite3 *db = get_conn(handle_f);
    if (!db) return make_err(SQLITE_MISUSE, "Cannot operate on a closed database.");
    char *sql = dup_cstr(sql_id);
    char *errmsg = NULL;
    int rc = sqlite3_exec(db, sql, NULL, NULL, &errmsg);
    free(sql);
    if (rc != SQLITE_OK) {
        double err = make_err(rc, errmsg ? errmsg : sqlite3_errmsg(db));
        if (errmsg) sqlite3_free(errmsg);
        return err;
    }
    return make_ok(0.0, PYIB_TAG_NONE);
}

double pyib_sqlite_query(double handle_f, double sql_id, double params, int32_t params_tag) {
    sqlite3 *db = get_conn(handle_f);
    if (!db) return make_err(SQLITE_MISUSE, "Cannot operate on a closed database.");
    const char *sql = pyib_str_buffer(sql_id);
    int32_t sql_len = pyib_str_length(sql_id);
    sqlite3_stmt *stmt = NULL;
    const char *tail = NULL;
    int rc = sqlite3_prepare_v2(db, sql, sql_len, &stmt, &tail);
    if (rc != SQLITE_OK) {
        return make_err(rc, sqlite3_errmsg(db));
    }
    if (!stmt) {
        double pack = pyib_list_new_reserved(4);
        pyib_list_append(pack, pyib_list_new_reserved(0), PYIB_TAG_LIST);
        pyib_list_append(pack, 0.0, PYIB_TAG_NONE);
        pyib_list_append(pack, -1.0, PYIB_TAG_INT);
        pyib_list_append(pack, (double)sqlite3_last_insert_rowid(db), PYIB_TAG_INT);
        return make_ok(pack, PYIB_TAG_LIST);
    }
    if (params_tag == PYIB_TAG_LIST || params_tag == PYIB_TAG_TUPLE) {
        int32_t li = pyib_list_index(params);
        int32_t plen = pyib_list_lengths[li];
        int expected = sqlite3_bind_parameter_count(stmt);
        if (plen != expected) {
            sqlite3_finalize(stmt);
            return make_err(SQLITE_RANGE, "Incorrect number of bindings supplied.");
        }
        for (int32_t i = 0; i < plen; i++) {
            double v = pyib_list_value_ptrs[li][i];
            int32_t t = pyib_list_tag_ptrs[li][i];
            rc = bind_value(stmt, i + 1, v, t);
            if (rc != SQLITE_OK) {
                sqlite3_finalize(stmt);
                return make_err(rc, sqlite3_errmsg(db));
            }
        }
    } else if (params_tag == PYIB_TAG_DICT) {
        int32_t di = pyib_dict_index(params);
        int32_t dlen = pyib_dict_lengths[di];
        for (int32_t i = 0; i < dlen; i++) {
            double k = pyib_dict_key_values[di][i];
            int32_t kt = pyib_dict_key_tags[di][i];
            if (kt != PYIB_TAG_STRING) continue;
            const char *ks = pyib_str_buffer(k);
            int32_t klen = pyib_str_length(k);
            char *name = (char *)malloc((size_t)klen + 2);
            if (!name) {
                sqlite3_finalize(stmt);
                return make_err(SQLITE_NOMEM, "Out of memory");
            }
            if (klen > 0 && ks[0] == ':') {
                memcpy(name, ks, (size_t)klen);
                name[klen] = '\0';
            } else {
                name[0] = ':';
                if (klen > 0) memcpy(name + 1, ks, (size_t)klen);
                name[klen + 1] = '\0';
            }
            int pidx = sqlite3_bind_parameter_index(stmt, name);
            free(name);
            if (pidx > 0) {
                rc = bind_value(stmt, pidx, pyib_dict_values[di][i], pyib_dict_value_tags[di][i]);
                if (rc != SQLITE_OK) {
                    sqlite3_finalize(stmt);
                    return make_err(rc, sqlite3_errmsg(db));
                }
            }
        }
    } else if (params_tag != PYIB_TAG_NONE) {
        sqlite3_finalize(stmt);
        return make_err(SQLITE_MISMATCH, "parameters must be a sequence or mapping");
    }

    int ncols = sqlite3_column_count(stmt);
    double col_names = ncols > 0 ? pyib_list_new_reserved(ncols) : 0.0;
    if (ncols > 0) {
        for (int c = 0; c < ncols; c++) {
            const char *nm = sqlite3_column_name(stmt, c);
            if (!nm) nm = "";
            pyib_list_append(col_names, pyib_str_new(nm, (int32_t)strlen(nm)), PYIB_TAG_STRING);
        }
    }

    double rows = pyib_list_new_reserved(0);
    for (;;) {
        rc = sqlite3_step(stmt);
        if (rc == SQLITE_ROW) {
            double row = pyib_list_new_reserved(ncols);
            for (int c = 0; c < ncols; c++) {
                int ctype = sqlite3_column_type(stmt, c);
                switch (ctype) {
                    case SQLITE_NULL:
                        pyib_list_append(row, 0.0, PYIB_TAG_NONE);
                        break;
                    case SQLITE_INTEGER:
                        pyib_list_append(row, (double)sqlite3_column_int64(stmt, c), PYIB_TAG_INT);
                        break;
                    case SQLITE_FLOAT:
                        pyib_list_append(row, sqlite3_column_double(stmt, c), PYIB_TAG_FLOAT);
                        break;
                    case SQLITE_TEXT: {
                        const unsigned char *txt = sqlite3_column_text(stmt, c);
                        int n = sqlite3_column_bytes(stmt, c);
                        pyib_list_append(row, pyib_str_new(txt ? (const char *)txt : "", n), PYIB_TAG_STRING);
                        break;
                    }
                    case SQLITE_BLOB: {
                        const unsigned char *blob = (const unsigned char *)sqlite3_column_blob(stmt, c);
                        int n = sqlite3_column_bytes(stmt, c);
                        double b = pyib_list_new_reserved(n);
                        for (int i = 0; i < n; i++) pyib_list_append(b, (double)blob[i], PYIB_TAG_INT);
                        pyib_list_append(row, b, PYIB_TAG_BYTES);
                        break;
                    }
                    default:
                        pyib_list_append(row, 0.0, PYIB_TAG_NONE);
                        break;
                }
            }
            pyib_list_append(rows, row, PYIB_TAG_TUPLE);
        } else if (rc == SQLITE_DONE) {
            break;
        } else {
            const char *msg = sqlite3_errmsg(db);
            sqlite3_finalize(stmt);
            return make_err(rc, msg);
        }
    }
    int is_readonly = sqlite3_stmt_readonly(stmt);
    sqlite3_finalize(stmt);

    int64_t rowcount = is_readonly ? -1 : (int64_t)sqlite3_changes64(db);
    int64_t lastrowid = (int64_t)sqlite3_last_insert_rowid(db);

    double pack = pyib_list_new_reserved(4);
    pyib_list_append(pack, rows, PYIB_TAG_LIST);
    pyib_list_append(pack, col_names, ncols > 0 ? PYIB_TAG_LIST : PYIB_TAG_NONE);
    pyib_list_append(pack, (double)rowcount, PYIB_TAG_INT);
    pyib_list_append(pack, (double)lastrowid, PYIB_TAG_INT);
    return make_ok(pack, PYIB_TAG_LIST);
}
