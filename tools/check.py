"""Local and CI entry point. Python 3.12+, Godot 4.8 Standard."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
LOCAL_ENGINE = ROOT / '.local/godot/Godot_v4.8-stable_win64_console.exe'


def run(*args, required=None):
    print('>', *args, flush=True)
    proc = subprocess.run(args, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          encoding='utf-8', errors='replace', timeout=120)
    print(proc.stdout, end='')
    # The Windows sandbox may deny read access to the OS certificate store.
    errors = [line for line in proc.stdout.splitlines()
              if re.match(r'^(SCRIPT )?ERROR:', line)
              and line != 'ERROR: Failed to read the root certificate store.']
    if proc.returncode or errors or (required and not re.search(required, proc.stdout)):
        raise SystemExit(f'Command failed or incomplete: {args[0]} ({proc.returncode})')
    return proc.stdout


def main():
    cli = argparse.ArgumentParser()
    cli.add_argument('--visual', action='store_true')
    cli.add_argument('--windows', action='store_true')
    args = cli.parse_args()
    engine = os.getenv('GODOT') or (str(LOCAL_ENGINE) if LOCAL_ENGINE.exists() else shutil.which('godot'))
    if not engine:
        cli.error('Set GODOT to the Godot 4.8 executable')
    if os.name == 'nt' and engine == str(LOCAL_ENGINE):
        os.environ['APPDATA'] = str(ROOT / '.local/appdata')
        os.environ['LOCALAPPDATA'] = str(ROOT / '.local/localdata')
    for folder in ('output', 'build'):
        target = ROOT / folder
        target.mkdir(exist_ok=True)
        (target / '.gdignore').touch()
    run(sys.executable, 'tools/validate_data.py')
    run(sys.executable, '-m', 'unittest', 'discover', '-s', 'tests')
    run(engine, '--version', required=r'^4[.]8[.]stable[.]')
    run(engine, '--headless', '--path', '.', '--import')
    run(engine, '--headless', '--path', '.', '--quit-after', '600', '--script',
        'res://tests/run.gd', '--', '--suite', 'smoke', required=r'Smoke: [1-9][0-9]* checks, 0 failed')
    run(engine, '--headless', '--path', '.', '--quit-after', '90', '--script',
        'res://dev/playtest.gd', '--', '--self-test', required='Playtest timer OK')
    if args.visual:
        run(engine, '--path', '.', '--script', 'res://dev/capture.gd', '--',
            '--scenario', 'all', '--seed', '42', required='Capture complete')
    if args.windows:
        log = run(engine, '--headless', '--path', '.', '--export-release', 'Windows Desktop',
                  'build/TidalTown.exe', required=r'data/config/time[.]json')
        if 'data/config/day.json' not in log:
            raise SystemExit('Missing day configuration in export')
        if any(f'res://{d}/' in log for d in ('tests', 'dev', 'tools', 'docs')):
            raise SystemExit('Development files in export')
        if os.name == 'nt':
            run(str(ROOT / 'build/TidalTown.exe'), '--headless', '--quit-after', '12',
                '--log-file', str(ROOT / 'output/boot.log'))
            log = (ROOT / 'output/boot.log').read_text(encoding='utf-8')
            if 'Godot Engine' not in log or 'SCRIPT ERROR' in log or 'Failed loading' in log:
                raise SystemExit(log)
    print('Checks complete.')


if __name__ == '__main__':
    main()
