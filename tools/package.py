"""Build or verify a local project archive with an explicit file list.
Run from the project root. Requires Python 3.10+ and Node with Zstandard.
"""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import re
import subprocess
from urllib.parse import unquote
from zipfile import ZipFile, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
PREFIX = 'Claw Through Time/'
DEFAULT = 'Claw-Through-Time.zip'
MODULES = {
    'client': 'Drop Hud Main.client Menus Museum Set Soundscape UI',
    'server': 'Collection Main.server Plaza Profiles Rounds',
    'shared': 'Config Language Layout Logic Machines Shape Species',
}
TOOLS = """
balance.py blender_pack.py blender_stage.py check_art.py check_source.py
Lighting.luau MeasurePlaytest.luau Multiplayer.client.luau Multiplayer.server.luau
offline_luau.py package.py place.mjs Rebuild.luau recipes.py RunMultiplayer.luau
stage_sim.py test_gameplay.py test_integration.py test_panels.py test_sessions.py
test_stage.py TourProfile.luau ValidateCollection.luau VerifyStudio.luau
"""
CAPTURES = """
Arcade-Age Castle-Age Clay-Cat Dino-Gate Dome-Head First-Drop Ice-Age Museum
Neon-Gecko Plaza-TH Pyramid-Age Shield-Tortoise Three-Horn Time-Harbor Time-Storm
Woolly-Calf
"""

def require(value, message):
    if not value:
        raise ValueError(message)

def source_check(relative, *options):
    result = subprocess.run(['node', 'tools/place.mjs', relative, *options],
                            check=True, cwd=ROOT, text=True, capture_output=True, encoding='utf8')
    report = json.loads(result.stdout)
    require(report['changes'] == [] and not report['test'] and not report['preview'],
            f'Stale place, preview or test driver present in {relative}')
    require(report['modules'] == 20 and report['tour'] == ('--tour' in options),
            f'Unexpected module count or profile in {relative}')
    print(f"Matched {report['modules']} scripts in {relative}")

def collect():
    source_check('CTT.rbxl')
    source_check('Playtest/CTT-All-Eras.rbxl', '--tour')
    files = ['CTT.rbxl', 'README.md', 'DEVELOPMENT.md', 'default.project.json',
             'Playtest/CTT-All-Eras.rbxl', 'Playtest/First-Drop.mp4', 'Playtest/Castle-Age-TH.mp4',
             'Art/Claw Through Time.blend', 'Art/Time Harbor.blend', 'Art/Manifest.json',
             'Art/Palette.png', 'Art/Collection.png', 'Art/Time Harbor.png']
    files += [f'src/{side}/{name}.luau' for side, names in MODULES.items() for name in names.split()]
    files += [f'tools/{name}' for name in TOOLS.split()]
    files += [f'Playtest/{name}.jpg' for name in CAPTURES.split()]
    models = json.loads((ROOT / 'Art/Manifest.json').read_text('utf-8'))
    require([m['id'] for m in models] == list(range(1, 41)), 'Incorrect collection indices')
    for m in models:
        file = m['file']
        require(re.fullmatch(r'[0-9]{2}-[A-Za-z0-9-]+\.glb', file) and int(file[:2]) == m['id'],
                'Unexpected GLB filename')
        require(m['meshCount'] == 1 and 0 < m['triangles'] <= 2000, 'Invalid GLB metadata')
        files.append('Art/Creatures/' + file)
    require(len(files) == len(set(name.casefold() for name in files)), 'Duplicate packaged file')
    for file in files:
        path = ROOT / file
        require(path.is_file() and path.stat().st_size > 0 and path.resolve().is_relative_to(ROOT),
                f'Unexpected, missing or empty file {file}')
    for doc in ('README.md', 'DEVELOPMENT.md'):
        content = (ROOT / doc).read_text('utf-8')
        for link in re.findall(r'\]\(([^)]+)\)', content):
            target = unquote(link.split('#', 1)[0])
            require(target in files, f'Unpackaged link in {doc} to {target}')
    return files

def digest(f):
    h = hashlib.sha256()
    for block in iter(lambda: f.read(1024 * 1024), b''):
        h.update(block)
    return h.hexdigest()

def verify(path, files):
    with ZipFile(path, 'r') as archive:
        require(archive.namelist() == [PREFIX + name for name in files], 'Archive contents changed')
        require(archive.testzip() is None, 'Failed ZIP integrity check')
        for file in files:
            entry = PREFIX + file
            require('..' not in PurePosixPath(entry).parts, 'Unexpected traversal in archive')
            with (ROOT / file).open('rb') as src, archive.open(entry) as packed:
                require(digest(src) == digest(packed), f'Content mismatch in {entry}')
    with path.open('rb') as output:
        print('Verified', len(files), 'entries,', path.stat().st_size, 'bytes')
        print('SHA-256', digest(output))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('name', nargs='?', default=DEFAULT)
    parser.add_argument('--check', action='store_true', help='Read and compare an existing archive')
    args = parser.parse_args()
    require(re.fullmatch(r'[a-zA-Z0-9][a-zA-Z0-9 _.-]*\.zip', args.name), 'Give a filename ending in .zip')
    path = ROOT / args.name
    files = collect()
    if not args.check:
        with ZipFile(path, 'x', compression=ZIP_DEFLATED, compresslevel=6) as archive:
            for file in files:
                archive.write(ROOT / file, PREFIX + file)
    verify(path, files)

if __name__ == '__main__':
    main()
