from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
import sys
import zipfile
import subprocess

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'Tools'))
from build_android import build

with TemporaryDirectory(prefix='UE test ') as folder:
    root = Path(folder)
    scripts = root / 'Engine/Build/BatchFiles'
    scripts.mkdir(parents=True)
    for windows in (True, False):
        tool = scripts / ('RunUAT.bat' if windows else 'RunUAT.sh')
        tool.touch()
        with patch('subprocess.run') as run:
            run.side_effect = subprocess.CalledProcessError(1, 'Turnkey')
            try:
                build(root, root, windows)
            except subprocess.CalledProcessError:
                assert run.call_count == 1
            else:
                raise AssertionError('SDK inválido aceito')
        for abi in ('x86', 'arm64-v8a'):
            with zipfile.ZipFile(root/'test.apk','w') as archive:
                archive.writestr(f'lib/{abi}/libUnreal.so',b'test')
            with patch('subprocess.run') as run:
                try:
                    assert build(root, root, windows) == root/'test.apk'
                    assert abi == 'arm64-v8a'
                except SystemExit:
                    assert abi == 'x86'
                first, second = run.call_args_list
                assert first.args[0][:2] == [str(tool),'Turnkey']
                assert second.args[0][:2] == [str(tool),'BuildCookRun']
                assert '-cookflavor=ASTC' in second.args[0]
print('OK - comandos simulados Linux/Windows e seleção de ABI')
