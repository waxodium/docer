build:
    mkdir -p build
    zig build-exe src/main.zig -O ReleaseSafe -femit-bin=build/docer

run: build
    mkdir -p dist
    ./build/docer doc/index.md dist/index.html -s src/styles.css -j src/highlight.js

test:
    zig test src/headings.zig

fmt:
    zig fmt src
