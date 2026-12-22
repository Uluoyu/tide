"""Validate tide configuration, including constraints across the two windows."""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / 'data'


def validate_time(path: Path) -> None:
    schema = json.loads((ROOT / 'schema/time.schema.json').read_text(encoding='utf-8'))
    data = json.loads(path.read_text(encoding='utf-8'))
    if not isinstance(data, dict) or set(data) != set(schema['required']):
        raise ValueError('expected only windows')
    limits = schema['properties']['windows']
    windows = data['windows']
    if not isinstance(windows, list) or len(windows) != limits['minItems']:
        raise ValueError('expected two windows')
    bounds = limits['items']['items']
    last_end = -80
    for i, pair in enumerate(windows):
        if not isinstance(pair, list) or len(pair) != limits['items']['minItems']:
            raise ValueError(f'windows[{i}] needs a start and end')
        if not all(type(n) is int and bounds['minimum'] <= n <= bounds['maximum'] for n in pair):
            raise ValueError(f'windows[{i}] outside playable minutes')
        start, end = pair
        if start >= end or start - last_end < 80:
            raise ValueError(f'windows[{i}] reversed or overlaps a 40-minute transition')
        last_end = end


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'config/time.json'
    try:
        validate_time(source)
    except (OSError, ValueError) as error:
        sys.exit(f'{source}: {error}')
    print(f'OK  {source.name}')
