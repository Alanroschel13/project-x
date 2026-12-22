#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${UE_ROOT:?Defina UE_ROOT como a raiz da Unreal 5.6 com suporte Android}"
uat="$UE_ROOT/Engine/Build/BatchFiles/RunUAT.sh"
[[ -x "$uat" ]] || { echo "RunUAT.sh ausente ou sem permissão de execução" >&2; exit 2; }
out="$(pwd)/Saved/Builds"
mkdir -p "$out"
dest=$(mktemp -d "$out/android-XXXXXX")
project="$(pwd)/Aether.uproject"
"$uat" Turnkey -command=VerifySdk -platform=Android -project="$project" -utf8output 2>&1 | tee "$dest/sdk.log"
"$uat" BuildCookRun -project="$project" -platform=Android -cookflavor=ASTC \
  -clientconfig=Development -build -cook -stage -pak -package -archive \
  -archivedirectory="$dest" -unattended -utf8output 2>&1 | tee "$dest/build.log"
python3 - "$dest" <<'PY'
import sys, zipfile
from pathlib import Path
for apk in Path(sys.argv[1]).rglob('*.apk'):
    with zipfile.ZipFile(apk) as z:
        if 'lib/arm64-v8a/libUnreal.so' in z.namelist():
            print('APK ARM64:',apk,apk.stat().st_size,'bytes')
            break
else:
    sys.exit('APK com libUnreal.so ARM64 não encontrado')
PY
