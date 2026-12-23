"""Compile the complete hub and run focused regressions against extracted current code.

These checks exercise deterministic mocks; they do not render or emulate Roblox.
"""
from pathlib import Path
import argparse
import json
import re
import shutil
import subprocess
import sys
import tempfile

from blade_regressions import generate as blade_tests
from catalog_regressions import generate as catalog_tests
from runtime_regressions import generate as runtime_tests
from widget_regressions import generate as widget_tests
from efficiency_regressions import generate as efficiency_tests
from grid_regressions import generate as grid_tests
from scroll_regressions import generate as scroll_tests
from toji_regressions import generate as toji_tests
from loadout_regressions import generate as loadout_tests
from interface_regressions import generate as interface_tests
from grab_regressions import generate as grab_tests


def run(*args):
    subprocess.run([str(arg) for arg in args], check=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=Path(__file__).resolve().parents[1] / 'SkinChanger.lua')
    parser.add_argument('--luau', default=shutil.which('luau'))
    parser.add_argument('--compiler', default=shutil.which('luau-compile'))
    args = parser.parse_args()
    if not args.luau or not args.compiler:
        parser.error('Install the official Luau CLI or pass --luau and --compiler paths.')

    source = args.source.read_text(encoding='utf-8')
    for name, expected in [('animationRows', 45), ('mountRows', 350)]:
        match = re.search(r'local ' + name + r'=HttpService:JSONDecode\(\[===\[(.*?)\]===\]\)', source, re.S)
        assert match, f'Missing embedded {name}'
        rows = json.loads(match.group(1))
        assert len(rows) == expected, f'Unexpected embedded {name} count: {len(rows)}'
        if name == 'mountRows':
            assert all(row['category'] != 'Blades' and row['jointClass'] != 'Template' for row in rows)
    assert not re.search(r'^(<<<<<<<|=======|>>>>>>>)', source, re.M), 'Unresolved source merge'
    run(args.compiler, '--null', args.source)

    with tempfile.TemporaryDirectory(prefix='zeroxvn-hub-tests-') as directory:
        output = Path(directory)
        tests = [blade_tests(args.source, output), catalog_tests(args.source, output), *runtime_tests(args.source, output), widget_tests(args.source, output), efficiency_tests(args.source, output), grid_tests(args.source, output), scroll_tests(args.source, output), toji_tests(args.source, output), *loadout_tests(args.source, output), interface_tests(args.source, output), grab_tests(args.source, output)]
        tint = output / 'test_tint.luau'
        run(sys.executable, Path(__file__).with_name('build_tint_test.py'), args.source, tint)
        tests.append(tint)
        for test in tests:
            run(args.luau, test)
    print('PASS: whole-file Luau compilation, embedded data, English navigation, named loadouts, titan-grab input and speed slider, blade visibility, compact grid, smooth scrolling, bounded thumbnails, color modes, Toji skin tones, widget dragging, persistence and cleanup.', flush=True)


if __name__ == '__main__':
    main()
