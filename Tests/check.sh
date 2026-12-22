#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
python3 -m json.tool Aether.uproject >/dev/null
mkdir -p Intermediate
g++ -std=c++17 -Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all Tests/duel.cpp -o Intermediate/duel
Intermediate/duel
echo "OK - descritor JSON e combate C++"
