#!/usr/bin/env python3
"""Build unmodified NumPy sources against pyib and record compatibility gaps.

No downloads or source rewriting. A matching, configured NumPy Meson build
supplies generated headers and its actual compiler commands. Each larger source
must first compile successfully against CPython, so configuration errors cannot
be reported as missing pyib compatibility. This is not a full NumPy build.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys
import sysconfig
import tempfile
import tomllib
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "lib"))
from native_toolchain import compiler_command

ROOT = Path(__file__).resolve().parents[2]


def execute(command, *, cwd=None, env=None):
    return subprocess.run([str(part) for part in command], cwd=cwd, env=env,
                          text=True, capture_output=True, timeout=300)


def checked(command, **kwargs):
    result = execute(command, **kwargs)
    if result.returncode:
        raise RuntimeError(f"{shlex.join(map(str, command))}\n{result.stdout}{result.stderr}")
    return result


def sha256(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def symbols(command, *, env):
    names = set()
    for line in checked(command, env=env).stdout.splitlines():
        parts = line.split()
        if len(parts) < 2 or parts[-2] not in "ABCDGIRSTUVWabcdgirstuvw":
            continue
        name = parts[-1]
        if sys.platform == "darwin" and name.startswith("_"):
            name = name[1:]
        names.add(name)
    return names


def without_python_includes(command, cwd):
    """Do not accidentally mix CPython headers with pyib's private object ABI."""
    includes = {Path(sysconfig.get_path(key)).resolve() for key in ("include", "platinclude")}
    result = []
    index = 0
    while index < len(command):
        argument = command[index]
        if argument in ("-I", "-isystem", "-iquote") and index + 1 < len(command):
            directory = (Path(cwd) / command[index + 1]).resolve()
            if directory in includes or (directory / "Python.h").is_file():
                index += 2
                continue
        if argument.startswith("-I") and len(argument) > 2:
            directory = (Path(cwd) / argument[2:]).resolve()
            if directory in includes or (directory / "Python.h").is_file():
                index += 1
                continue
        result.append(argument)
        index += 1
    return result


def configured_command(entry):
    return compiler_command(entry.get("arguments") or shlex.split(entry["command"]))


def pyib_command(entry, config, output, source_override=None):
    command = without_python_includes(configured_command(entry), entry["directory"])
    stripped = []
    index = 0
    while index < len(command):
        if command[index] in ("-MF", "-MQ", "-MT"):
            index += 2
            continue
        if command[index] not in ("-MD", "-MMD"):
            stripped.append(command[index])
        index += 1
    command = stripped
    command[command.index("-o") + 1] = str(output)
    if source_override is not None:
        command[command.index(entry["file"])] = str(source_override)
        command.append("-UNDEBUG")
    return [*command, "-I" + config["include_dir"], "-O0", "-fdiagnostics-color=never"]


def audit_core(commands, build, report_dir, config, env):
    """Compile every configured core source, after building its real CPython control.

    A successful individual source is never counted as module import/runtime
    support. Generated Meson sources use their actual configured commands too.
    """
    direct_rows = [entry for entry in commands if '_multiarray_umath' in
            configured_command(entry)[configured_command(entry).index('-o') + 1]]
    if not direct_rows:
        raise RuntimeError('configured build has no NumPy core translation units')
    targets = {str(Path(configured_command(row)[configured_command(row).index('-o') + 1]).parent)
               for row in direct_rows}
    if len(targets) != 1 or not next(iter(targets)).endswith('.p'):
        raise RuntimeError('unexpected configured NumPy core object directory')
    target = next(iter(targets))[:-2]
    control = checked(['ninja', '-C', build, '-j4', target], env=env)
    (report_dir / 'core-cpython.log').write_text(control.stdout + control.stderr)
    # Include linked static-library kernels as well as the module's own object
    # directory. Ask Ninja for the target dependency graph instead of guessing
    # library names or assuming every source under numpy/_core is linked here.
    graph = checked(['ninja', '-C', build, '-t', 'commands', target], env=env).stdout
    outputs = set()
    for line in graph.splitlines():
        tokens = shlex.split(line)
        outputs.update(tokens[i + 1] for i, token in enumerate(tokens[:-1]) if token == '-o')
    rows = [entry for entry in commands if configured_command(entry)[configured_command(entry).index('-o') + 1] in outputs]
    if len(rows) < len(direct_rows):
        raise RuntimeError('Ninja core dependency graph omitted configured module objects')
    directory = report_dir / 'core'
    directory.mkdir(exist_ok=True)

    def compile_one(index_and_row):
        index, row = index_and_row
        source_file = (Path(row['directory']) / row['file']).resolve()
        digest = sha256(source_file)
        label = f'{index:03d}-{source_file.stem}'
        command = pyib_command(row, config, directory / (label + '.o'))
        result = execute(command, cwd=row['directory'], env=env)
        diagnostic = result.stdout + result.stderr
        (directory / (label + '.log')).write_text(diagnostic)
        if sha256(source_file) != digest:
            raise RuntimeError(f'configured NumPy source changed during core audit: {source_file}')
        errors = [line.strip() for line in diagnostic.splitlines() if 'error:' in line]
        return {'source': str(source_file), 'sha256': digest, 'command': command,
                'status': 'compiled' if result.returncode == 0 else 'blocked',
                'exit_code': result.returncode, 'error_count': len(errors),
                'identifiers_in_errors': sorted(set(re.findall(r'\b_?Py[A-Za-z0-9_]+\b', '\n'.join(errors)))),
                'diagnostic_log': f'core/{label}.log'}

    with ThreadPoolExecutor(max_workers=4) as pool:
        records = list(pool.map(compile_one, enumerate(rows)))
    compiled = sum(record['status'] == 'compiled' for record in records)
    print(f'Full configured core source audit: {compiled}/{len(records)} translation units compile; linking/import/runtime not yet supported')
    return {'supported': False, 'cpython_control': 'compiled_linked',
            'configured_translation_units': len(records), 'direct_module_translation_units': len(direct_rows),
            'compiled_translation_units': compiled,
            'blocked_translation_units': len(records) - compiled,
            'first_blocked_stage': 'core_source_compilation' if compiled < len(records) else 'core_link_not_assessed',
            'link': 'not_assessed', 'initialization': 'not_assessed', 'runtime': 'not_assessed',
            'translation_units': records}


def lapack_link_probe(commands, entry, source, build, report_dir, report, config, compiler, pyib, env):
    original = configured_command(entry)
    object_dir = Path(original[original.index("-o") + 1]).parent
    # NumPy's default no-BLAS build supplies the full translated LAPACK bundle.
    siblings = []
    for candidate in commands:
        command = configured_command(candidate)
        if "-o" in command and Path(command[command.index("-o") + 1]).parent == object_dir:
            siblings.append(candidate)
    if not any(Path(row["file"]).name == "f2c_d_lapack.c" for row in siblings):
        raise RuntimeError("link probe requires NumPy configured with -Dblas= -Dlapack= (bundled LAPACK)")
    shared_target = str(object_dir)
    if not shared_target.endswith(".p"):
        raise RuntimeError("unexpected NumPy extension object directory")
    shared_target = shared_target[:-2]
    control = checked(["ninja", "-C", build, "-j4", shared_target], env=env)
    (report_dir / "lapack-link-cpython.log").write_text(control.stdout + control.stderr)
    objects = []
    compile_records = []
    for row in siblings:
        file = (Path(row["directory"]) / row["file"]).resolve()
        relative = str(file.relative_to(source))
        label = "lapack_" + file.stem
        report["sources"][label] = {"path": relative, "sha256": sha256(file)}
        obj = report_dir / (label + ".o")
        command = pyib_command(row, config, obj)
        result = checked(command, cwd=row["directory"], env=env)
        (report_dir / (label + "-pyib.log")).write_text(result.stdout + result.stderr)
        objects.append(obj)
        compile_records.append({"source": relative, "command": command})
    archive = report_dir / "lapack_lite.a"
    # Replace the generated archive so reruns cannot retain obsolete members.
    if archive.exists():
        archive.unlink()
    checked([*shlex.split(os.environ.get("AR", "ar")), "rcs", archive, *objects], env=env)
    driver_obj = report_dir / "lapack_check.o"
    checked(pyib_command(entry, config, driver_obj, ROOT / "tests/capi/lapack_check.c"),
            cwd=entry["directory"], env=env)
    driver = report_dir / "lapack_check"
    link_command = [*compiler, driver_obj, archive, config["runtime_archive"],
                    "-pthread", "-lm", *([] if sys.platform == "darwin" else ["-ldl"]), "-o", driver]
    checked(link_command, env=env)
    driver_result = checked([driver], env=env)
    actual = driver_result.stdout.splitlines()
    if "ModuleNotFoundError:" not in driver_result.stderr or "numpy.core._multiarray_umath" not in driver_result.stderr:
        raise RuntimeError("native initializer did not diagnose the missing ndarray module")
    (report_dir / "lapack-check.log").write_text(driver_result.stdout + driver_result.stderr)
    reference = report_dir / "lapack_reference.py"
    reference.write_text("""import importlib.util
import sys
import numpy as np
assert np.__version__ == sys.argv[2], 'matching installed NumPy is required for the CPython control'
spec = importlib.util.spec_from_file_location('lapack_lite', sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
original = np.array([1., 2., 3., 4., 5., 7.])
a = original.copy()
tau = np.zeros(2)
work = np.zeros(128)
assert module.dgeqrf(3, 2, a, 3, tau, work, 128, 0)['info'] == 0
r = np.array([[a[0], a[3]], [0., a[4]]])
assert module.dorgqr(3, 2, 2, a, 3, tau, work, 128, 0)['info'] == 0
q = a.reshape((3, 2), order='F')
assert np.max(np.abs(q @ r - original.reshape((3, 2), order='F'))) < 1e-12
assert np.max(np.abs(q.T @ q - np.eye(2))) < 1e-12
print('QR reconstruction and orthogonality passed')
try:
    module.dgeqrf(-1, 2, a, 3, tau, work, 128, 0)
except ValueError as error:
    print('ValueError:', error)
else:
    raise AssertionError('invalid native LAPACK parameters must raise ValueError')
print('CPython LAPACK import succeeded')
""")
    expected = checked([sys.executable, reference, build / shared_target, report["numpy_version"]], env=env).stdout.splitlines()
    if actual[:2] != expected[:2] or actual[-1:] != ["LAPACK static linkage and array API refusal passed"]:
        raise RuntimeError(f"native LAPACK results differ from CPython: {actual!r} != {expected!r}")
    script = report_dir / "lapack_program.py"
    script.write_text("from pyib_capi import call\ncall('lapack_lite', 'xerbla', ())\n")
    extension_env = {**env, "PYIB_CAPI_MODULES": json.dumps({"lapack_lite": str(archive)})}
    refusals = {}
    for frontend in ("bytecode", "source-only"):
        binary = report_dir / ("lapack_program_" + frontend)
        checked([pyib, script, binary], env={**extension_env, "PYIB_FRONTEND": frontend})
        failed = execute([binary], env={**env, "PYIB_GC_STRESS": "1"})
        if (failed.returncode != 1 or "ModuleNotFoundError:" not in failed.stderr or
                "numpy.core._multiarray_umath" not in failed.stderr or
                "ImportError: numpy._core.multiarray failed to import" not in failed.stderr):
            raise RuntimeError(f"expected missing array API diagnostic: {failed.stdout}{failed.stderr}")
        refusals[frontend] = failed.stderr.strip()
    report["lapack_link"] = {"status": "linked_array_api_refused", "archive": str(archive),
        "compiled_sources": compile_records, "link_command": list(map(str, link_command)),
        "native_output": actual, "native_stderr": driver_result.stderr.strip(),
        "cpython_output": expected, "frontend_refusals": refusals}
    print("Bundled LAPACK: linked; native QR and callback error match CPython; array API import refused")


def complex_least_squares_program():
    """Exercise mixed C buffers and query-sized allocation with known solutions."""
    cases = []

    def add(name, columns, solutions, *, residual=None, rhs=None, rank=None, rcond=-1.0):
        m, n, nrhs = len(columns[0]), len(columns), len(solutions)
        ldb = max(1, m, n)
        if rhs is None:
            rhs = [[sum(columns[j][row] * solution[j] for j in range(n)) +
                    (residual[row] if residual else 0) for row in range(m)] for solution in solutions]

        def pairs(values):
            return [[float(value.real), float(value.imag)] for value in values]

        cases.append({'name': name, 'm': m, 'n': n, 'nrhs': nrhs, 'rank': n if rank is None else rank, 'rcond': rcond,
            'a': pairs(value for column in columns for value in column),
            'b': pairs(value for column in rhs for value in [*column, *([0j] * (ldb - m))]),
            'solution': pairs(value for column in solutions for value in column)})

    add('multiple RHS', [[1+1j, 1-1j, 2+1j, 3-2j], [2-1j, 1+2j, 3-1j, 1+1j]],
        [[2+1j, 3-2j], [-1+2j, .5-.25j]])
    add('nonzero residual', [[1+1j] * 4, [0j, 1-1j, 2-2j, 3-3j]],
        [[1+2j, -.5+.75j]], residual=[1+1j, -1-1j, -1-1j, 1+1j])
    column = [1+1j, 2-1j, 3+2j]
    add('rank deficient', [column, [2j * value for value in column]],
        [[.6-.2j, -.4-1.2j]], rank=1, rcond=1e-12)
    add('underdetermined', [[1+1j, 0j], [0j, 1-1j], [1+1j, 0j]],
        [[1.5-.5j, 2+1j, 1.5-.5j]], rank=2)
    add('zero rank', [[0j] * 3, [0j] * 3], [[0j, 0j]], rhs=[[1+1j, 2-1j, 3+2j]], rank=0)
    add('empty', [[], []], [[0j, 0j]], rhs=[[]], rank=0)
    body = ''
    for case in cases:
        m, n, nrhs = case['m'], case['n'], case['nrhs']
        lda, ldb, k = max(1, m), max(1, m, n), min(m, n)
        carrier = f"np.array({case['a']!r}, dtype='float64')" if case['a'] else 'np.zeros((0, 2))'
        body += f'''print('zgelsd', {case['name']!r})
a = {carrier}
b = np.array({case['b']!r}, dtype='float64')
formats = {{3: 'complex128_pairs', 5: 'complex128_pairs', 10: 'complex128_pairs', 13: 'int32'}}
status, query, keywords = call_numpy('lapack_lite', 'zgelsd', ({m}, {n}, {nrhs}, a, {lda}, b, {ldb}, np.zeros({k}), {case['rcond']!r}, 0, np.zeros((1, 2)), -1, np.zeros(1), np.zeros(1, dtype='int64'), 0), None, formats)
lwork = int(query[10][0][0])
lrwork = int(query[12][0])
liwork = int(query[13][0])
print(status['info'] == 0, lwork >= 1, lrwork >= 1, liwork >= 1, query[10][0][1] == 0)
work = np.zeros((lwork, 2))
rwork = np.zeros(lrwork)
iwork = np.zeros(liwork, dtype='int64')
status, values, keywords = call_numpy('lapack_lite', 'zgelsd', ({m}, {n}, {nrhs}, a, {lda}, b, {ldb}, np.zeros({k}), {case['rcond']!r}, 0, work, lwork, rwork, iwork, 0), None, formats)
expected = {case['solution']!r}
errors = 0
for column in range({nrhs}):
    for row in range({n}):
        for component in range(2):
            if abs(float(values[5][row + column * {ldb}][component]) - expected[row + column * {n}][component]) > 1e-10:
                errors += 1
    for axis in range({n}):
        normal_real = 0.0
        normal_imag = 0.0
        for row in range({m}):
            fitted_real = 0.0
            fitted_imag = 0.0
            for j in range({n}):
                ar = float(a[row + j * {lda}][0])
                ai = float(a[row + j * {lda}][1])
                xr = float(values[5][j + column * {ldb}][0])
                xi = float(values[5][j + column * {ldb}][1])
                fitted_real = fitted_real + ar * xr - ai * xi
                fitted_imag = fitted_imag + ar * xi + ai * xr
            residual_real = fitted_real - float(b[row + column * {ldb}][0])
            residual_imag = fitted_imag - float(b[row + column * {ldb}][1])
            ar = float(a[row + axis * {lda}][0])
            ai = float(a[row + axis * {lda}][1])
            normal_real = normal_real + ar * residual_real + ai * residual_imag
            normal_imag = normal_imag + ar * residual_imag - ai * residual_real
        if abs(normal_real) > 1e-10 or abs(normal_imag) > 1e-10:
            errors += 1
for index in range({k}):
    if values[7][index] < 0:
        errors += 1
    if index + 1 < {k}:
        if values[7][index] < values[7][index + 1]:
            errors += 1
print(status['info'] == 0, status['zgelsd_'] == 0, status['rank'] == {case['rank']}, errors == 0, keywords)
print(len(values[10]) == lwork, len(values[12]) == lrwork, len(values[13]) == liwork)
print(np.sum(work) == 0, np.sum(rwork) == 0, np.sum(iwork) == 0)
print(a)
print(b)
'''
    return body, cases


def lapack_source_probe(entry, build, report_dir, report, config, compiler, pyib, env):
    """Separate source-only NumPy header path; retain the real-header assessment."""
    obj = report_dir / 'lapack_source_wrapper.o'
    command = pyib_command(entry, config, obj)
    first_include = next(i for i, value in enumerate(command) if value.startswith('-I'))
    command.insert(first_include, '-I' + config['numpy_include_dir'])
    checked(command, cwd=entry['directory'], env=env)
    objects = [obj]
    for record in report['lapack_link']['compiled_sources']:
        if record['source'].endswith('/lapack_litemodule.c'): continue
        cmd = record['command']; objects.append(cmd[cmd.index('-o') + 1])
    archive = report_dir / 'lapack_lite_source.a'
    if archive.exists(): archive.unlink()
    checked([*shlex.split(os.environ.get('AR', 'ar')), 'rcs', archive, *objects], env=env)
    body = 'import numpy as np\n'
    for m, n in ((3, 2), (2, 2), (4, 1), (0, 0)):
        k, lda = min(m, n), max(1, m)
        values = [float((row + 1) * (col + 1) + (row == col)) for col in range(n) for row in range(m)]
        body += f'''a = np.array({values!r}, dtype='float64')
tau = np.zeros({k})
work = np.zeros(128)
status, values, keywords = call_numpy('lapack_lite', 'dgeqrf', ({m}, {n}, a, {lda}, tau, work, 128, 0))
print(status['info'], status['dgeqrf_'], keywords)
packed = values[2]
status, qvalues, keywords = call_numpy('lapack_lite', 'dorgqr', ({m}, {n}, {k}, packed, {lda}, values[4], values[5], 128, 0))
q = qvalues[3]
errors = 0
for col in range({n}):
    for row in range({m}):
        total = 0.0
        for p in range({k}):
            if p <= col:
                total += q[row + p * {lda}] * packed[p + col * {lda}]
        if abs(total - a[row + col * {lda}]) > 1e-10:
            errors += 1
for i in range({n}):
    for j in range({n}):
        total = 0.0
        for row in range({m}):
            total += q[row + i * {lda}] * q[row + j * {lda}]
        if abs(total - (i == j)) > 1e-10:
            errors += 1
print(status['info'], errors == 0)
print(a)
'''
    for m, n in ((3, 2), (2, 2), (4, 1), (0, 0)):
        k, lda = min(m, n), max(1, m)
        pairs = [[float((row + 1) * (col + 1) + (row == col)),
                  float(row - 2 * col + 1)] for col in range(n) for row in range(m)]
        carrier = f"np.array({pairs!r}, dtype='float64')" if pairs else 'np.zeros((0, 2))'
        body += f'''a = {carrier}
status, values, keywords = call_numpy('lapack_lite', 'zgeqrf', ({m}, {n}, a, {lda}, np.zeros(({k}, 2)), np.zeros((128, 2)), 128, 0), None, {{2: 'complex128_pairs', 4: 'complex128_pairs', 5: 'complex128_pairs'}})
print(status['info'], status['zgeqrf_'], keywords)
packed = values[2]
status, qvalues, keywords = call_numpy('lapack_lite', 'zungqr', ({m}, {n}, {k}, packed, {lda}, values[4], values[5], 128, 0), None, {{3: 'complex128_pairs', 5: 'complex128_pairs', 6: 'complex128_pairs'}})
q = qvalues[3]
errors = 0
for col in range({n}):
    for row in range({m}):
        real = 0.0
        imag = 0.0
        for p in range({k}):
            if p <= col:
                qr = float(q[row + p * {lda}][0])
                qi = float(q[row + p * {lda}][1])
                rr = float(packed[p + col * {lda}][0])
                ri = float(packed[p + col * {lda}][1])
                real = real + qr * rr - qi * ri
                imag = imag + qr * ri + qi * rr
        if abs(real - float(a[row + col * {lda}][0])) > 1e-10 or abs(imag - float(a[row + col * {lda}][1])) > 1e-10:
            errors += 1
for i in range({n}):
    for j in range({n}):
        real = 0.0
        imag = 0.0
        for row in range({m}):
            ar = float(q[row + i * {lda}][0])
            ai = float(q[row + i * {lda}][1])
            br = float(q[row + j * {lda}][0])
            bi = float(q[row + j * {lda}][1])
            real = real + ar * br + ai * bi
            imag = imag + ar * bi - ai * br
        if abs(real - (i == j)) > 1e-10 or abs(imag) > 1e-10:
            errors += 1
print(status['info'], errors == 0, len(q) == {m*n})
print(a)
'''
    body += '''a = np.zeros((6, 2))
tau = np.zeros((2, 2))
status, values, keywords = call_numpy('lapack_lite', 'zgeqrf', (3, 2, a, 3, tau, np.zeros((1, 2)), -1, 0), None, {2: 'complex128_pairs', 4: 'complex128_pairs', 5: 'complex128_pairs'})
print(status['info'], values[5][0][0] >= 2, values[5][0][1] == 0)
status, values, keywords = call_numpy('lapack_lite', 'zungqr', (3, 2, 2, a, 3, tau, np.zeros((1, 2)), -1, 0), None, {3: 'complex128_pairs', 5: 'complex128_pairs', 6: 'complex128_pairs'})
print(status['info'], values[6][0][0] >= 2, values[6][0][1] == 0)
'''
    least_squares = [
        (4, 2, 2, [1., 1., 1., 1., 0., 1., 2., 3.], [2., 5., 8., 11., 1., 0., -1., -2.], [2., 3., 1., -1.], 2),
        (4, 2, 1, [1., 1., 1., 1., 0., 1., 2., 3.], [1., 2., 2., 4.], [.9, .9], 2),
        (3, 2, 1, [1., 2., 3., 2., 4., 6.], [3., 6., 9.], [.6, 1.2], 1),
        (2, 3, 1, [1., 0., 0., 1., 0., 0.], [4., 5., 0.], [4., 5., 0.], 2),
    ]
    for m, n, nrhs, matrix, rhs, solution, rank in least_squares:
        lda, ldb = max(1, m), max(1, m, n)
        body += f'''a = np.array({matrix!r}, dtype='float64')
b = np.array({rhs!r}, dtype='float64')
iwork = np.zeros(256, dtype='int64')
status, values, keywords = call_numpy('lapack_lite', 'dgelsd', ({m}, {n}, {nrhs}, a, {lda}, b, {ldb}, np.zeros({min(m,n)}), -1.0, 0, np.zeros(4096), 4096, iwork, 0), None, {{12: 'int32'}})
expected = {solution!r}
errors = 0
for column in range({nrhs}):
    for row in range({n}):
        if abs(values[5][row + column * {ldb}] - expected[row + column * {n}]) > 1e-10:
            errors += 1
    for axis in range({n}):
        normal_residual = 0.0
        for row in range({m}):
            fitted = 0.0
            for j in range({n}):
                fitted = fitted + a[row + j * {lda}] * values[5][j + column * {ldb}]
            normal_residual = normal_residual + a[row + axis * {lda}] * (fitted - b[row + column * {ldb}])
        if abs(normal_residual) > 1e-10:
            errors += 1
print(status['info'], status['rank'] == {rank}, errors == 0, len(values[12]) == 256)
print(values[12][:8])
print(b)
print(np.sum(iwork) == 0)
'''
    body += '''status, values, keywords = call_numpy('lapack_lite', 'dgelsd', (3, 2, 1, np.zeros(6), 3, np.zeros(3), 3, np.zeros(2), -1.0, 0, np.zeros(1), -1, np.zeros(256, dtype='int64'), 0), None, {12: 'int32'})
print(status['info'], values[10][0] >= 1)
'''
    body += '''a = np.array([1., 2., 3., 4., 5., 7.])
status, values, keywords = call_numpy('lapack_lite', 'dgeqrf', (3, 2, a, 3, np.zeros(2), np.zeros(1), -1, 0), None)
print(status['info'], values[5][0] >= 2, keywords)
print(a)
'''
    complex_body, complex_cases = complex_least_squares_program()
    body += complex_body
    shared = build / str(Path(configured_command(entry)[configured_command(entry).index('-o') + 1]).parent)[:-2]
    helper = f'''import importlib.util
import numpy as np
spec = importlib.util.spec_from_file_location('lapack_lite', {str(shared)!r})
lapack_lite = importlib.util.module_from_spec(spec)
spec.loader.exec_module(lapack_lite)
def _copy(value):
    if isinstance(value, np.ndarray): return value.copy(order='C')
    if isinstance(value, tuple): return tuple(_copy(item) for item in value)
    if isinstance(value, dict): return {{key: _copy(item) for key, item in value.items()}}
    return value
def _encode(value):
    if isinstance(value, np.ndarray) and value.dtype == np.dtype('complex128'):
        return value.copy(order='C').reshape(-1).view('float64').reshape(value.shape + (2,)).copy()
    if isinstance(value, tuple): return tuple(_encode(item) for item in value)
    if isinstance(value, dict): return {{key: _encode(item) for key, item in value.items()}}
    return value
def call_numpy(module, name, args, kwargs=None, array_dtypes=None):
    args, kwargs = _copy(args), _copy(kwargs)
    if array_dtypes:
        args = list(args)
        for key, dtype in array_dtypes.items():
            if dtype not in ('int32', 'complex128_pairs'): raise NotImplementedError('unsupported dtype override')
            value = args[key] if type(key) is int else kwargs[key]
            if dtype == 'int32':
                if value.dtype not in (np.dtype('int64'), np.dtype('int32')): raise TypeError('expected signed integer array')
                if np.any(value < -2147483648) or np.any(value > 2147483647): raise OverflowError('int32 overflow')
                converted = value.astype('int32')
            else:
                if value.dtype != np.dtype('float64'): raise TypeError('complex pairs require float64')
                if value.ndim < 1 or value.shape[-1] != 2: raise ValueError('complex pairs require a trailing axis of length two')
                converted = value.view('complex128').reshape(value.shape[:-1]).copy()
            if type(key) is int: args[key] = converted
            else: kwargs[key] = converted
        args = tuple(args)
    result = getattr(lapack_lite, name)(*args, **(kwargs or {{}}))
    return _encode((result, args, kwargs))
'''
    reference = report_dir / 'lapack_source_reference.py'; reference.write_text(helper + body)
    expected = checked([sys.executable, reference], env=env).stdout
    if 'False' in expected:
        raise RuntimeError('CPython LAPACK control failed a numerical invariant: ' + expected)
    script = report_dir / 'lapack_source_program.py'; script.write_text('from pyib_capi import call_numpy\n' + body)
    extension_env = {**env, 'PYIB_CAPI_MODULES': json.dumps({'lapack_lite': str(archive)})}
    for frontend in ('bytecode', 'source-only'):
        binary = report_dir / ('lapack_source_' + frontend)
        checked([pyib, script, binary], env={**extension_env, 'PYIB_FRONTEND': frontend})
        actual = checked([binary], env={**env, 'PYIB_GC_STRESS': '1'}).stdout
        if actual != expected: raise RuntimeError(f'{frontend} LAPACK source outputs differ: {actual!r} != {expected!r}')
    errors = [
        "call_numpy('lapack_lite', 'zgelsd', (-1, 2, 1, np.zeros((6, 2)), 3, np.zeros((3, 2)), 3, np.zeros(2), -1.0, 0, np.zeros((4096, 2)), 4096, np.zeros(4096), np.zeros(256, dtype='int64'), 0), None, {3: 'complex128_pairs', 5: 'complex128_pairs', 10: 'complex128_pairs', 13: 'int32'})",
        "call_numpy('lapack_lite', 'zgelsd', (3, 2, 1, np.zeros((6, 2)), 3, np.zeros((3, 2)), 3, np.zeros(2), -1.0, 0, np.zeros((4096, 2)), 0, np.zeros(4096), np.zeros(256, dtype='int64'), 0), None, {3: 'complex128_pairs', 5: 'complex128_pairs', 10: 'complex128_pairs', 13: 'int32'})",
        "call_numpy('lapack_lite', 'zgelsd', (3, 2, 1, np.zeros((6, 2)), 3, np.zeros((3, 2)), 3, np.zeros(2), -1.0, 0, np.zeros((4096, 2)), 4096, np.zeros(4096), np.zeros(256, dtype='int64'), 0), None, {3: 'complex128_pairs', 5: 'complex128_pairs', 10: 'complex128_pairs'})",
        "call_numpy('lapack_lite', 'zgelsd', (3, 2, 1, np.zeros((6, 2)), 3, np.zeros((3, 2)), 3, np.zeros(2), -1.0, 0, np.zeros((4096, 2)), 4096, np.zeros(4096), np.zeros(256, dtype='int64'), 0), None, {3: 'complex128_pairs', 5: 'complex128_pairs', 13: 'int32'})",
        "call_numpy('lapack_lite', 'zgeqrf', (-1, 2, np.zeros((6, 2)), 3, np.zeros((2, 2)), np.zeros((128, 2)), 128, 0), None, {2: 'complex128_pairs', 4: 'complex128_pairs', 5: 'complex128_pairs'})",
        "call_numpy('lapack_lite', 'zgeqrf', (3, 2, np.zeros((6, 2)), 3, np.zeros((2, 2)), np.zeros((128, 2)), 128, 0))",
        "call_numpy('lapack_lite', 'dgelsd', (-1, 2, 1, np.zeros(6), 3, np.zeros(3), 3, np.zeros(2), -1.0, 0, np.zeros(4096), 4096, np.zeros(256, dtype='int64'), 0), None, {12: 'int32'})",
        "call_numpy('lapack_lite', 'dgelsd', (3, 2, 1, np.zeros(6), 3, np.zeros(3), 3, np.zeros(2), -1.0, 0, np.zeros(4096), 4096, np.zeros(256, dtype='int64'), 0))",
        "call_numpy('lapack_lite', 'xerbla', ())",
        "call_numpy('lapack_lite', 'dgeqrf', (3, 2, np.array([1,2,3,4,5,7], dtype='int64'), 3, np.zeros(2), np.zeros(128), 128, 0))",
        "call_numpy('lapack_lite', 'dgeqrf', (-1, 2, np.zeros(6), 3, np.zeros(2), np.zeros(128), 128, 0))",
    ]
    reference.write_text(helper + '\nimport json\nerrors=[]\n' + f'for expression in {errors!r}:\n' +
        '    try: eval(expression)\n    except Exception as error: errors.append(type(error).__name__)\n' +
        '    else: errors.append("NO ERROR")\nprint(json.dumps(errors))\n')
    expected_errors = json.loads(checked([sys.executable, reference], env=env).stdout)
    for expression, error in zip(errors, expected_errors):
        if error == 'NO ERROR': raise RuntimeError('reference must reject invalid LAPACK arguments')
        script.write_text('from pyib_capi import call_numpy\nimport numpy as np\n' + expression + '\n')
        binary = report_dir / 'lapack_source_error'
        checked([pyib, script, binary], env=extension_env)
        failed = execute([binary], env=env)
        if failed.returncode != 1 or error + ':' not in failed.stderr:
            raise RuntimeError(f'LAPACK source error mismatch: {failed.stdout}{failed.stderr}')
    report['lapack_source_api'] = {'status': 'numerical_calls_passed', 'wrapper_command': command,
        'numerical_methods': ['dgeqrf', 'dorgqr', 'dgelsd', 'zgeqrf', 'zungqr', 'zgelsd'],
        'archive': str(archive), 'matrix_shapes': [[3, 2], [2, 2], [4, 1], [0, 0]],
        'least_squares_cases': ['multiple RHS', 'nonzero residual', 'rank deficient', 'underdetermined'],
        'complex_qr_shapes': [[3, 2], [2, 2], [4, 1], [0, 0]],
        'complex_least_squares_cases': [{key: case[key] for key in ('name', 'm', 'n', 'nrhs', 'rank', 'rcond')} for case in complex_cases],
        'output': expected.splitlines(), 'error_types': expected_errors,
        'header_mode': 'pyib NumPy source API; not upstream _ARRAY_API'}
    print('NumPy source API: unchanged real/complex QR and least-squares calls, typed workspaces, copied outputs, queries and errors match CPython in both frontends')


def allocation_link_probe(entry, report_dir, report, config, compiler, pyib, env):
    """Link only the allocator paths; no upstream ndarray provider is faked."""
    fixture = ROOT / 'tests/capi/numpy_alloc_probe.c'
    objects, controls, records = [], [], []
    for label, override in (('allocator', None), ('allocator_adapter', fixture)):
        obj = report_dir / (label + '_link.o')
        command = pyib_command(entry, config, obj, override)
        command += ['-ffunction-sections', '-fdata-sections', '-UNDEBUG']
        checked(command, cwd=entry['directory'], env=env); objects.append(obj)
        control = configured_command(entry)
        control[control.index('-o') + 1] = str(report_dir / (label + '_control.o'))
        if override is not None: control[control.index(entry['file'])] = str(override)
        control += ['-ffunction-sections', '-fdata-sections', '-UNDEBUG']
        checked(control, cwd=entry['directory'], env=env)
        controls.append(control[control.index('-o') + 1])
        records.append({'command': command, 'control_command': control})
    shared = report_dir / ('numpy_alloc_probe' + sysconfig.get_config_var('EXT_SUFFIX'))
    gc = '-Wl,-dead_strip' if sys.platform == 'darwin' else '-Wl,--gc-sections'
    checked([*compiler, '-shared', *controls, '-pthread', gc,
             *(['-undefined', 'dynamic_lookup'] if sys.platform == 'darwin' else []), '-o', shared], env=env)
    reference = report_dir / 'allocator_reference.py'
    reference.write_text('import tracemalloc\ntracemalloc.stop()\nimport numpy_alloc_probe\n' +
        'print(numpy_alloc_probe.run())\nprint(numpy_alloc_probe.run())\n')
    expected = checked([sys.executable, reference], env=env).stdout
    if expected.splitlines() != ['(1, 1, 2, 2)', '(1, 1, 2, 2)']:
        raise RuntimeError('unexpected NumPy allocator control: ' + expected)
    archive = report_dir / 'numpy_allocator.a'
    if archive.exists(): archive.unlink()
    checked([*shlex.split(os.environ.get('AR', 'ar')), 'rcs', archive, *objects], env=env)
    program = report_dir / 'allocator_program.py'
    program.write_text("from pyib_capi import call\nprint(call('numpy_alloc_probe', 'run', ()))\n" +
                       "print(call('numpy_alloc_probe', 'run', ()))\n")
    for frontend in ('bytecode', 'source-only'):
        binary = report_dir / ('allocator_' + frontend)
        checked([pyib, program, binary], env={**env, 'PYIB_FRONTEND': frontend,
            'PYIB_CAPI_MODULES': json.dumps({'numpy_alloc_probe': str(archive)})})
        actual = checked([binary], env={**env, 'PYIB_GC_STRESS': '1'}).stdout
        if actual != expected: raise RuntimeError(f'{frontend} NumPy allocator outputs differ: {actual!r} != {expected!r}')
    report['allocation_link'] = {'status': 'allocator_paths_passed', 'compiled_sources': records,
        'output': expected.splitlines(), 'archive': str(archive),
        'scope': 'allocation and context-aware handler paths; unused ndarray paths removed by section GC'}
    print('NumPy unchanged alloc.c: raw/custom allocation and context-aware policies match CPython in both frontends')


def string_link_probe(entry, report_dir, report, config, compiler, pyib, env):
    """Execute upstream packed-string storage without constructing ndarray types."""
    fixture = ROOT / 'tests/capi/numpy_string_probe.c'
    objects, controls, records = [], [], []
    for label, override in (('string_storage', None), ('string_adapter', fixture)):
        command = pyib_command(entry, config, report_dir / (label + '_link.o'), override)
        command += ['-ffunction-sections', '-fdata-sections', '-UNDEBUG']
        checked(command, cwd=entry['directory'], env=env); objects.append(command[command.index('-o') + 1])
        control = configured_command(entry)
        control[control.index('-o') + 1] = str(report_dir / (label + '_control.o'))
        if override is not None: control[control.index(entry['file'])] = str(override)
        control += ['-ffunction-sections', '-fdata-sections', '-UNDEBUG']
        checked(control, cwd=entry['directory'], env=env); controls.append(control[control.index('-o') + 1])
        records.append({'command': command, 'control_command': control})
    gc = '-Wl,-dead_strip' if sys.platform == 'darwin' else '-Wl,--gc-sections'
    shared = report_dir / ('numpy_string_probe' + sysconfig.get_config_var('EXT_SUFFIX'))
    checked([*compiler, '-shared', *controls, '-pthread', gc,
             *(['-undefined', 'dynamic_lookup'] if sys.platform == 'darwin' else []), '-o', shared], env=env)
    reference = report_dir / 'string_reference.py'
    reference.write_text('import numpy_string_probe\nprint(numpy_string_probe.run())\nprint(numpy_string_probe.run())\n')
    expected = checked([sys.executable, reference], env=env).stdout
    if len(expected.splitlines()) != 2 or expected.splitlines()[0] != expected.splitlines()[1]:
        raise RuntimeError('unexpected NumPy string-storage control output')
    archive = report_dir / 'numpy_string_storage.a'
    if archive.exists(): archive.unlink()
    checked([*shlex.split(os.environ.get('AR', 'ar')), 'rcs', archive, *objects], env=env)
    program = report_dir / 'string_program.py'
    program.write_text("from pyib_capi import call\nprint(call('numpy_string_probe', 'run', ()))\nprint(call('numpy_string_probe', 'run', ()))\n")
    for frontend in ('bytecode', 'source-only'):
        binary = report_dir / ('string_' + frontend)
        checked([pyib, program, binary], env={**env, 'PYIB_FRONTEND': frontend,
                'PYIB_CAPI_MODULES': json.dumps({'numpy_string_probe': str(archive)})})
        actual = checked([binary], env={**env, 'PYIB_GC_STRESS': '1'}).stdout
        if actual != expected: raise RuntimeError(f'{frontend} string-storage output differs: {actual!r} != {expected!r}')
    report['string_storage_link'] = {'status': 'storage_paths_passed', 'compiled_sources': records,
        'archive': str(archive), 'output': expected.splitlines(),
        'scope': 'raw packed UTF-8 storage, nulls, copies, arena/heap growth and allocator lifetime; dtype-dependent functions removed by section GC'}
    print('NumPy unchanged static_string.c: packed UTF-8 storage, copies, missing values, growth and cleanup match CPython in both frontends')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--numpy-source", required=True, type=Path)
    parser.add_argument("--numpy-build", required=True, type=Path)
    parser.add_argument("--report-dir", required=True, type=Path)
    parser.add_argument("--pyib", type=Path, default=ROOT / "target/release/pyib")
    parser.add_argument("--require-lapack-object", action="store_true",
                        help="fail if LAPACK compilation or C API symbol resolution regresses")
    parser.add_argument("--require-lapack-link", action="store_true",
                        help="build bundled LAPACK, test native kernels/callbacks, and check missing array API")
    parser.add_argument('--require-lapack-bridge', action='store_true',
                        help='also run numerical calls using pyib NumPy source headers and copied outputs')
    parser.add_argument('--require-alloc-link', action='store_true',
                        help='require alloc.c compilation and test selected allocator/handler paths against CPython')
    parser.add_argument('--require-string-link', action='store_true',
                        help='require static_string.c compilation and compare selected packed-string storage paths with CPython')
    parser.add_argument('--audit-core', action='store_true',
                        help='build the real CPython core control and compile every configured core source against pyib')
    parser.add_argument('--require-core-objects', action='store_true',
                        help='run the full core source audit and fail if any translation unit does not compile; not an import gate')
    args = parser.parse_args()
    source = args.numpy_source.resolve()
    build = args.numpy_build.resolve()
    report_dir = args.report_dir.resolve()
    report_dir.mkdir(parents=True, exist_ok=True)
    pyib = args.pyib.resolve()
    version = tomllib.loads((source / "pyproject.toml").read_text())["project"]["version"]
    commands = json.loads((build / "compile_commands.json").read_text())
    config = json.loads(checked([pyib, "--capi-config"]).stdout)
    compiler = compiler_command()
    reference_include = sysconfig.get_path("include")
    env = {key: value for key, value in os.environ.items()
           if key not in ("PYIB_CAPI_MODULES", "PYIB_FRONTEND", "PYTHONPATH")}
    env["LC_ALL"] = "C"
    nm = shlex.split(os.environ.get("NM", "nm"))
    defined_flags = ["-g", "-U"] if sys.platform == "darwin" else ["-g", "--defined-only"]
    exports = symbols([*nm, *defined_flags, config["runtime_archive"]], env=env)
    report = {"numpy_version": version, "capi_version": config["version"],
              "python_control": sys.version, "extension_compiler": compiler,
              "scope": "one build-configuration extension and three translation units; not full NumPy",
              "sources": {}, "probes": {}}
    report['core_support'] = {'supported': False, 'first_blocked_stage': 'core_build_not_assessed',
                              'link': 'not_assessed', 'initialization': 'not_assessed', 'runtime': 'not_assessed'}
    if args.require_lapack_link or args.require_lapack_bridge:
        report["scope"] = "configuration module, bundled LAPACK extension linkage and native kernels, core probes; not full NumPy"
    if args.require_alloc_link:
        report['scope'] += '; selected allocator and context-aware policy calls'
    files = {
        "dummy": "numpy/_core/src/dummymodule.c",
        "lapack_lite": "numpy/linalg/lapack_litemodule.c",
        "array_alloc": "numpy/_core/src/multiarray/alloc.c",
        "multiarray": "numpy/_core/src/multiarray/multiarraymodule.c",
    }
    if args.require_string_link:
        files['string_storage'] = 'numpy/_core/src/multiarray/stringdtype/static_string.c'
    for label, relative in files.items():
        report["sources"][label] = {"path": relative, "sha256": sha256(source / relative)}

    # Compile the genuine upstream extension, then use a separate adapter to
    # inspect its attributes through pyib_capi.call (it has no callable methods).
    with tempfile.TemporaryDirectory(prefix="pyib-numpy-probe-") as temporary:
        directory = Path(temporary)
        dummy = source / files["dummy"]
        adapter = ROOT / "tests/capi/numpy_probe.c"
        suffix = sysconfig.get_config_var("EXT_SUFFIX")
        shared_flags = ["-shared", "-fPIC"]
        if sys.platform == "darwin":
            shared_flags += ["-undefined", "dynamic_lookup"]
        for name, file in (("_dummy", dummy), ("numpy_probe", adapter)):
            checked([*compiler, *shared_flags, "-I", reference_include, file,
                     "-o", directory / (name + suffix)], env=env)
        reference = directory / "reference.py"
        reference.write_text("import numpy_probe\nprint(numpy_probe.inspect())\n")
        expected = checked([sys.executable, reference], env=env).stdout
        if expected.strip() != "('_dummy', None, 1)":
            raise RuntimeError(f"unexpected CPython control result: {expected!r}")
        obj = directory / "dummy.o"
        checked([*compiler, "-std=c11", "-Werror", "-I", config["include_dir"],
                 "-c", dummy, "-o", obj], env=env)
        script = directory / "program.py"
        script.write_text("from pyib_capi import call\nprint(call('numpy_probe', 'inspect', ()))\n")
        extension_env = {**env, "PYIB_CAPI_MODULES": json.dumps(
            {"_dummy": str(obj), "numpy_probe": str(adapter)})}
        for frontend in ("bytecode", "source-only"):
            binary = directory / frontend
            checked([pyib, script, binary], env={**extension_env, "PYIB_FRONTEND": frontend})
            actual = checked([binary], env={**env, "PYIB_GC_STRESS": "1"}).stdout
            if actual != expected:
                raise RuntimeError(f"{frontend} differs from CPython: {actual!r} != {expected!r}")
        report["probes"]["dummy"] = {"status": "compiled_linked_imported",
            "frontends": ["bytecode", "source-only"], "cpython_output": expected.strip()}
        print(f"NumPy {version} unchanged _dummy: compiled, linked and imported; matches CPython")

    # Use NumPy's own configured commands, not guessed flags or fake array APIs.
    labels = ['lapack_lite', 'array_alloc', 'multiarray']
    if args.require_string_link: labels.append('string_storage')
    for label in labels:
        selected = [entry for entry in commands
                    if (Path(entry["directory"]) / entry["file"]).resolve() == source / files[label]]
        if len(selected) != 1:
            raise RuntimeError(f"expected one configured compiler command for {files[label]}")
        entry = selected[0]
        command = configured_command(entry)
        if "-o" not in command:
            raise RuntimeError("compiler command must use -o for its output")
        target = command[command.index("-o") + 1]
        # Ninja generates the required headers and compiles this unit against
        # CPython. A failed control is an error, never evidence of an API gap.
        control = execute(["ninja", "-C", build, target], env=env)
        (report_dir / f"{label}-cpython.log").write_text(control.stdout + control.stderr)
        if control.returncode:
            raise RuntimeError(f"CPython control build failed; see {report_dir / (label + '-cpython.log')}")
        command = pyib_command(entry, config, report_dir / (label + ".o"))
        result = execute(command, cwd=entry["directory"], env=env)
        diagnostic = result.stdout + result.stderr
        (report_dir / f"{label}-pyib.log").write_text(diagnostic)
        errors = [line.strip() for line in diagnostic.splitlines()
                  if "error:" in line or "fatal error:" in line]
        report["probes"][label] = {"status": "compiled" if not result.returncode else "blocked",
            "cpython_control": "compiled", "exit_code": result.returncode,
            "command": command, "errors": errors,
            "identifiers_in_errors": sorted(set(re.findall(r"\b_?Py[A-Za-z0-9_]+\b", "\n".join(errors)))),
            "diagnostic_log": f"{label}-pyib.log"}
        if not result.returncode:
            undefined = symbols([*nm, "-u", report_dir / (label + ".o")], env=env)
            missing = sorted(name for name in undefined - exports if re.match(r"_?Py[A-Z_]", name))
            report["probes"][label].update({"undefined_symbols": sorted(undefined),
                "unresolved_capi_symbols": missing,
                "external_symbols": sorted(undefined - exports - set(missing) - {"_GLOBAL_OFFSET_TABLE_"})})
        print(f"{label}: {report['probes'][label]['status']} ({len(errors)} compiler errors)")
        if label == "lapack_lite" and (args.require_lapack_link or args.require_lapack_bridge):
            if result.returncode:
                raise RuntimeError("LAPACK wrapper compilation failed before link probe")
            lapack_link_probe(commands, entry, source, build, report_dir, report, config, compiler, pyib, env)
            if args.require_lapack_bridge:
                lapack_source_probe(entry, build, report_dir, report, config, compiler, pyib, env)
        if label == 'array_alloc' and args.require_alloc_link:
            if result.returncode: raise RuntimeError('NumPy allocation source compilation regressed')
            allocation_link_probe(entry, report_dir, report, config, compiler, pyib, env)
        if label == 'string_storage' and args.require_string_link:
            if result.returncode: raise RuntimeError('NumPy string-storage source compilation failed')
            string_link_probe(entry, report_dir, report, config, compiler, pyib, env)
    for record in report["sources"].values():
        if sha256(source / record["path"]) != record["sha256"]:
            raise RuntimeError(f"upstream source changed during probe: {record['path']}")
    if args.audit_core or args.require_core_objects:
        report['core_support'] = audit_core(commands, build, report_dir, config, env)
    destination = report_dir / "report.json"
    destination.write_text(json.dumps(report, indent=2) + "\n")
    print(f"Report: {destination}")
    if args.require_core_objects and report['core_support']['blocked_translation_units']:
        raise RuntimeError('NumPy core source support is incomplete; see core_support and per-source diagnostics in report')
    lapack = report["probes"]["lapack_lite"]
    if (args.require_lapack_object or args.require_lapack_link or args.require_lapack_bridge) and (lapack["status"] != "compiled" or lapack["unresolved_capi_symbols"]):
        raise RuntimeError("LAPACK object compilation or runtime C API symbol resolution regressed; see report")


if __name__ == "__main__":
    main()
