#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
python3 -m json.tool Aether.uproject >/dev/null
mkdir -p Intermediate
for test in duel stage warrior; do
    g++ -std=c++17 -Wall -Wextra -Werror -fsanitize=undefined -fno-sanitize-recover=all "Tests/$test.cpp" -o "Intermediate/$test"
    "Intermediate/$test"
done
echo "OK - descritor JSON e combate C++"
python3 -B Tests/build.py
