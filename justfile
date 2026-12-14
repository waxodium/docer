
build:
    mkdir -p build
    cc -std=c11 -Wall -Wextra -Wpedantic src/docgen.c -o build/docgen

run: build
    mkdir -p dist
    ./build/docgen doc/index.md dist/index.html -s src/styles.css -j src/highlight.js

