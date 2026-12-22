"""Build a development APK on Windows or Linux with an installed Unreal Engine."""
import os
from pathlib import Path
import subprocess
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def build(engine, dest, windows):
    uat = engine / 'Engine/Build/BatchFiles' / ('RunUAT.bat' if windows else 'RunUAT.sh')
    if not uat.is_file():
        raise SystemExit(f'RunUAT ausente em {uat}')
    common = [f'-project={ROOT / "Aether.uproject"}', '-platform=Android', '-utf8output', '-unattended']
    steps = [
        ('sdk', ['Turnkey', '-command=VerifySdk']),
        ('build', ['BuildCookRun', '-cookflavor=ASTC', '-clientconfig=Development',
                   '-build', '-cook', '-stage', '-pak', '-package', '-archive',
                   f'-archivedirectory={dest}']),
    ]
    for name, args in steps:
        log = dest / (name + '.log')
        print('Log:', log, flush=True)
        with log.open('wb') as stream:
            subprocess.run([str(uat), *args, *common], cwd=ROOT, stdout=stream,
                           stderr=subprocess.STDOUT, check=True)
    for apk in dest.rglob('*.apk'):
        with zipfile.ZipFile(apk) as z:
            if 'lib/arm64-v8a/libUnreal.so' in z.namelist():
                return apk
    raise SystemExit('APK com libUnreal.so ARM64 não encontrado')


if __name__ == '__main__':
    root = os.getenv('UE_ROOT')
    if not root:
        raise SystemExit('Defina UE_ROOT como a raiz da Unreal com suporte Android')
    out = ROOT / 'Saved/Builds'
    out.mkdir(parents=True, exist_ok=True)
    result = build(Path(root).resolve(), Path(tempfile.mkdtemp(dir=out, prefix='android-')), os.name == 'nt')
    print('APK ARM64:', result, result.stat().st_size, 'bytes')
