"""End-to-end contract tests for the standalone regex benchmark driver."""
from __future__ import annotations
import json
import hashlib
import os
from pathlib import Path
import re
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import bench

ROOT = Path(__file__).resolve().parents[2]
DRIVER = Path(os.environ.get('PYIB_RE2_DRIVER', str(ROOT / 'tests' / '.bench' / 're2' / 'build' / 'regex_bench'))).resolve()

class ProvenanceContract(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        self.driver = self.root / 'alternate_driver'
        self.driver.write_bytes(b'fixture executable')
        (self.root / 'runtime' / 'stdlib').mkdir(parents=True)
        (self.root / 'runtime' / 'stdlib' / 'regex.c').write_text('current checkout, not build source')
        (self.root / 'dependencies.json').write_text('{"unrelated": true}')
        self.metadata = {
            'schema_version': 1,
            'driver_sha256': hashlib.sha256(self.driver.read_bytes()).hexdigest(),
            'driver_architecture': 'build-time architecture',
            'compiler': {
                'C': {'path': '/build/gcc', 'id': 'GNU', 'version': '14.2'},
                'CXX': {'path': '/build/g++', 'id': 'GNU', 'version': '14.2'},
            },
            'dependencies': {'re2': {'source_tree_sha256': 'build-dependency-hash'}},
            'pyib_regex_sha256': 'build-source-hash',
            'sources': {'runtime': {'source_tree_sha256': 'build-runtime-hash'}},
        }
        self.sidecar = Path(str(self.driver) + '.metadata.json')
        self.sidecar.write_text(json.dumps(self.metadata))
        self.output = self.root / 'checks.json'

    def run_runner(self, check_only=True):
        command = ['bench.py', '--driver', str(self.driver), '--output', str(self.output)]
        if check_only:
            command.append('--check-only')
        with patch.object(bench, 'ROOT', self.root), patch.object(bench, 'OUT', self.root), \
             patch.object(bench, 'DRIVER', self.driver), \
             patch.object(bench, 'validate', return_value=[]) as validate, \
             patch.object(bench.platform, 'platform', return_value='test platform'), \
             patch.object(bench.subprocess, 'check_output', return_value='unrelated PATH clang'), \
             patch('sys.argv', command):
            self.validate = validate
            bench.main()
        return json.loads(self.output.read_text())

    def test_runner_uses_build_compiler_not_path_clang(self):
        self.assertEqual(self.run_runner()['compiler'], self.metadata['compiler'])

    def test_alternate_driver_retains_build_sources_and_dependencies(self):
        result = self.run_runner()
        for field in ['dependencies', 'pyib_regex_sha256', 'sources', 'driver_architecture', 'driver_sha256']:
            with self.subTest(field=field):
                self.assertEqual(result.get(field), self.metadata[field])

    def test_changed_driver_fails_before_validation_or_timings(self):
        self.driver.write_bytes(b'different executable from sidecar')
        with patch.object(bench, 'invoke', side_effect=AssertionError('executed unverified driver')) as invoke:
            with self.assertRaisesRegex(SystemExit, 'SHA256 mismatch'):
                self.run_runner(check_only=False)
            invoke.assert_not_called()
        self.validate.assert_not_called()
        self.assertFalse(self.output.exists())

    def test_missing_or_invalid_sidecar_fails_before_validation(self):
        invalid = [None, '{broken', '{}', '[]', json.dumps(dict(self.metadata, schema_version=99))]
        for contents in invalid:
            with self.subTest(contents=contents):
                if contents is None:
                    self.sidecar.unlink()
                else:
                    self.sidecar.write_text(contents)
                with self.assertRaisesRegex(SystemExit, 'metadata'):
                    self.run_runner()
                self.validate.assert_not_called()
                self.assertFalse(self.output.exists())

class RegexBenchmarkContract(unittest.TestCase):
    def test_driver_metadata_matches_executable(self):
        metadata = bench.load_metadata(DRIVER)
        self.assertEqual(metadata['driver_sha256'], hashlib.sha256(DRIVER.read_bytes()).hexdigest())
        self.assertTrue(metadata['compiler']['C']['version'])
        self.assertTrue(metadata['compiler']['CXX']['version'])

    def test_compile_and_first_match_checksums(self):
        row = bench.case('checksum contract', '(a)(b)?c', 'ac')
        expected = bench.reference(row)
        with patch.object(bench, 'DRIVER', DRIVER):
            for engine in ['pyib', 're2']:
                for operation in ['compile', 'compile_search']:
                    with self.subTest(engine=engine, operation=operation):
                        result = bench.invoke(row, engine, operation, 7)
                        self.assertEqual(result['spans'], expected)

    def test_search_returns_cpython_capture_spans(self):
        self.assertTrue(DRIVER.is_file(), 'regex benchmark executable has not been built')
        cases = [
            ('a|ab', 'abc', 0, 0),
            ('ab|a', 'abc', 0, 0),
            ('(a)(b)?c', 'ac', 0, 0),
            ('(a+?)(b)', 'aaab', 0, 0),
            ('x*', 'abc', 0, 0),
            ('^error: ([a-z]+)$', 'ok\nerror: disk\nok', 0, re.M),
            ('hello', 'HELLO', 0, re.I),
            ('a.b', 'a\nb', 0, re.S),
            ('[a-z]+', 'abc9', 2, 0),
        ]
        for pattern, subject, anchor, flags in cases:
            compiled = re.compile(pattern.encode(), flags | re.A)
            reference = [compiled.search, compiled.match, compiled.fullmatch][anchor](subject.encode())
            expected = None if reference is None else [list(reference.span(i)) for i in range(compiled.groups + 1)]
            for engine in ['pyib', 're2']:
                with self.subTest(engine=engine, pattern=pattern):
                    result = subprocess.run([str(DRIVER), engine, 'check', str(anchor), str(int(flags)), pattern, subject, '1'], check=True, capture_output=True, text=True, timeout=10)
                    actual = json.loads(result.stdout)
                    self.assertEqual(actual['spans'], expected)
                    self.assertGreaterEqual(actual['ns_per_op'], 0)

if __name__ == '__main__':
    unittest.main()
