#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
python3 Tests/test_sparkle_notes.py
swiftc -module-cache-path .build/modules App/AppLanguage.swift App/Power.swift App/SleepMessage.swift App/AppAppearance.swift Tests/main.swift -o .build/tests
.build/tests
clang -Wall -Wextra -Werror Tests/Service.c -o .build/service-tests
cd .build
./service-tests
