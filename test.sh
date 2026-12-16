#!/bin/zsh
# Compila y ejecuta las pruebas de lógica (sin necesidad del trackpad).
set -eu
cd -- "${0:A:h}"
mkdir -p .build
xcrun swiftc -swift-version 5 -O Sources/Model.swift Sources/Version.swift Sources/Localization.swift Tests/main.swift -o .build/kai-trackpad-tests
./.build/kai-trackpad-tests
