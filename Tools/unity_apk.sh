#!/bin/bash
# Roda dentro da imagem unityci/editor: ativa a licença gratuita, gera o APK e devolve a licença.
# Requer UNITY_EMAIL e UNITY_PASSWORD. O projeto fica em /projeto.
set -euo pipefail
client=${UNITY_LICENSING_CLIENT:-/opt/unity/Editor/Data/Resources/Licensing/Client/Unity.Licensing.Client}

# Teclados de celular acrescentam espaços ou quebras de linha ao colar os secrets.
trim() { sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' <<< "$1" | tr -d '\r\n'; }
UNITY_EMAIL=$(trim "$UNITY_EMAIL")
UNITY_PASSWORD=$(trim "$UNITY_PASSWORD")

# Runners compartilham a identidade da máquina; uma própria evita revogar a licença de outros.
if command -v dbus-uuidgen >/dev/null; then
  dbus-uuidgen > /etc/machine-id
  mkdir -p /var/lib/dbus
  ln -sf /etc/machine-id /var/lib/dbus/machine-id
fi

if ! "$client" --activate-ulf --include-personal --username "$UNITY_EMAIL" --password "$UNITY_PASSWORD"; then
  echo "::error::A Unity recusou a ativação. Confira UNITY_EMAIL e UNITY_PASSWORD. Conta criada pelo Google ou Apple precisa de uma senha própria, e a verificação em duas etapas impede este acesso."
  exit 1
fi
trap '"$client" --return-ulf || echo "::warning::A licença não foi devolvida"' EXIT
unset UNITY_EMAIL UNITY_PASSWORD

unity-editor -quit -logFile /dev/stdout -projectPath /projeto/Unity \
  -buildTarget Android -executeMethod FreixoBuild.Android
test -s /projeto/Unity/Builds/Freixo.apk
chmod -R a+rwX /projeto/Unity/Builds /projeto/Unity/Library
