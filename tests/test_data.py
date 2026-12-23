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

    def test_day_data(self):
        from tools.validate_data import ROOT, validate_day
        for path, invalid in [('species.pebblet.catch_rate', 256),
                              ('lineages.pebblet', ['pebblet', 'brocade_lion', 'pebblet']),
                              ('lineages.tide_bubble', ['tide_bubble', 'unknown', 'rain_dragon']),
                              ('species.gate_koi.frame', 0), ('crystal_costs', [0, 2]),
                              ('species.tide_bubble.moves', ['unknown', 'bubble']),
                              ('recipe.materials.shell', 4), ('battle.minutes', False),
                              ('moves.ripple.type', 'missing'), ('cost.hoe', 0)]:
            with self.subTest(path=path):
                data = json.loads((ROOT / 'config/day.json').read_text(encoding='utf-8'))
                target = data
                *keys, last = path.split('.')
                for key in keys:
                    target = target[key]
                target[last] = invalid
                with self.assertRaises(ValueError):
                    validate_day(data)
