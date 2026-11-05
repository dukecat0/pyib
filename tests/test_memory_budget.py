"""Exercise the RSS monitor against real allocations, exits and timeouts."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
from native_toolchain import compiler_command
ROOT=Path(__file__).resolve().parent.parent

@unittest.skipUnless(sys.platform.startswith('linux') and shutil.which('cc'), 'Linux and a C compiler required')
class MemoryBudgetMonitorTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp=tempfile.TemporaryDirectory(prefix='pyib-rss-monitor-')
        directory=Path(cls.temp.name);cls.monitor=directory/'monitor';cls.allocate=directory/'allocate'
        subprocess.run([*compiler_command(default='cc'),'-O2','-Wall','-Wextra','-Werror',str(ROOT/'benchmarks/goose_memory/rss_limit.c'),'-o',str(cls.monitor)],check=True,capture_output=True)
        source=directory/'allocate.c'
        source.write_text('''
#include <stdlib.h>
#include <unistd.h>
int main(int argc, char **argv) {
 size_t n=(size_t)strtoull(argv[1],0,10)*1024*1024;
 volatile char *p=malloc(n); if (!p) return 3;
 for(size_t i=0;i<n;i+=4096) p[i]=1;
 if(argc>2) usleep(atoi(argv[2])*1000);
 free((void *)p); return 0;
}
''')
        subprocess.run([*compiler_command(default='cc'),'-O2',str(source),'-o',str(cls.allocate)],check=True,capture_output=True)
    @classmethod
    def tearDownClass(cls):cls.temp.cleanup()
    def run_job(self,args,limit=16384,timeout=5):
        result=subprocess.run([str(self.monitor),str(limit),str(timeout),*map(str,args)],capture_output=True,timeout=timeout+5)
        self.assertEqual(result.returncode,0,result.stderr)
        return json.loads(result.stderr.rsplit(b'PYIB_RSS_RESULT ',1)[1])
    def test_job_within_budget_completes(self):
        row=self.run_job([self.allocate,4])
        self.assertEqual(row['status'],'ok');self.assertLessEqual(row['peak_rss_kib'],16384)
    def test_fast_or_held_allocation_over_budget_is_rejected(self):
        for hold in (0,50):
            with self.subTest(hold_ms=hold):
                row=self.run_job([self.allocate,64,hold])
                self.assertEqual(row['status'],'rss_budget');self.assertGreater(row['peak_rss_kib'],16384)
    def test_timeout_and_nonzero_exit_are_distinct(self):
        row=self.run_job([self.allocate,1,500],timeout=.05)
        self.assertEqual(row['status'],'timeout');self.assertEqual(row['signal'],9)
        row=self.run_job(['/bin/sh','-c','exit 7'])
        self.assertEqual(row['status'],'exit_error');self.assertEqual(row['exit_code'],7)
