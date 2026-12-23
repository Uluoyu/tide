"""Validate tide configuration, including constraints across the two windows."""
import json
import math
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


def validate_fields(value, rule, key='day'):
    """Check the subset of JSON Schema used by day.schema.json without dependencies."""
    types = {'integer': (int,), 'number': (int, float), 'array': (list,),
             'object': (dict,), 'string': (str,)}
    if 'const' in rule and value != rule['const']:
        raise ValueError(f'{key}: unexpected value')
    if 'type' not in rule:
        return
    if type(value) not in types[rule['type']]:
        raise ValueError(f'{key}: expected {rule["type"]}')
    if isinstance(value, dict):
        missing = set(rule.get('required', [])) - value.keys()
        if missing:
            raise ValueError(f'{key}: missing {missing}')
        for name, child in value.items():
            sub = rule.get('properties', {}).get(name, rule.get('additionalProperties', {}))
            validate_fields(child, sub, f'{key}.{name}')
    elif isinstance(value, list):
        if not rule['minItems'] <= len(value) <= rule['maxItems']:
            raise ValueError(f'{key}: wrong length')
        for child in value:
            validate_fields(child, rule['items'], key)
    elif isinstance(value, str):
        if len(value.strip()) < rule.get('minLength', 0):
            raise ValueError(f'{key}: empty string')
    elif not math.isfinite(value) or not rule.get('minimum', -math.inf) <= value <= rule.get('maximum', math.inf):
        raise ValueError(f'{key}: out of bounds')


def validate_day(data):
    validate_fields(data, json.loads((ROOT / 'schema/day.schema.json').read_text(encoding='utf-8')))
    if set(data['recipe']['materials']) != {'shell', 'tide_crystal'}:
        raise ValueError('unexpected recipe ingredient')
    if data['recipe']['materials']['shell'] > 3 or data['recipe']['materials']['tide_crystal'] > 1:
        raise ValueError('tutorial does not supply enough ingredients')
    families = data['lineages']
    if len(families) != 6 or {name for pair in data['wild'] for name in pair} != families.keys():
        raise ValueError('all six families need wild encounters')
    if any(data['species'].get(base, {}).get('catch_rate', 0) == 0 for base in families):
        raise ValueError('uncatchable base form')
    if [data['species'].get(k, {}).get('type') for k in data['starters']] != ['tide', 'rock', 'kelp'] or set(data['starters']) - families.keys():
        raise ValueError('invalid starter')
    seen = set()
    for base, chain in data['lineages'].items():
        if base != chain[0] or len(set(chain)) != len(chain) or seen.intersection(chain):
            raise ValueError('invalid or repeated evolution stage')
        seen.update(chain)
    if seen != data['species'].keys():
        raise ValueError('unknown or missing evolution stage')
    if sorted(p['frame'] for p in data['species'].values()) != list(range(12)):
        raise ValueError('invalid portrait frames')
    for profile in data['species'].values():
        if set(profile['moves']) - data['moves'].keys() or profile['type'] not in data['types']:
            raise ValueError('unknown move or species type')
    for move in data['moves'].values():
        if move.get('effect') not in (None, 'sleep', 'burn', 'para', 'guard', 'boost', 'slow', 'weaken'):
            raise ValueError('unknown move effect')
        if move['type'] not in data['types']:
            raise ValueError('unknown attack type')
    for row in data['types'].values():
        if row.keys() - data['types'].keys():
            raise ValueError('unknown defense type')


if __name__ == '__main__':
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'config/time.json'
    try:
        validate_time(source)
        if len(sys.argv) == 1:
            validate_day(json.loads((ROOT / 'config/day.json').read_text(encoding='utf-8')))
            print('OK  day.json')
    except (OSError, ValueError) as error:
        sys.exit(f'{source}: {error}')
    print(f'OK  {source.name}')
