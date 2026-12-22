import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


class ConfigTest(unittest.TestCase):
    def test_validate_tide_windows(self):
        with tempfile.NamedTemporaryFile(dir='.', suffix='.json', delete_on_close=False) as tmp:
            path = Path(tmp.name)
            tmp.close()
            for windows, expected in [([[200, 300], [640, 740]], 0),
                                      ([[300, 200], [640, 740]], 1),
                                      ([[200, 300], [320, 480]], 1),
                                      ([[200, 300], [640, 1300]], 1)]:
                with self.subTest(windows=windows):
                    path.write_text(json.dumps({'windows': windows}), encoding='utf-8')
                    result = subprocess.run([sys.executable, 'tools/validate_data.py', str(path)],
                                            capture_output=True, text=True)
                    self.assertEqual(result.returncode, expected, result.stderr)
