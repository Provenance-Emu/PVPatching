#!/bin/bash
set -euo pipefail
root=$(pwd)
tmp=$(mktemp -d)
cd "$tmp"
mkdir Sources
cat > Package.swift <<EOF
// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "Probe", platforms: [.macOS(.v14)],
    dependencies: [.package(path: "$root")],
    targets: [.executableTarget(name: "Probe", dependencies: [.product(name: "PVPatching", package: "PVPatching")], path: "Sources")]
)
EOF
cat > Sources/main.swift <<'EOF'
import PVPatching
precondition(PatchFormat.ips.displayName == "IPS")
EOF
xcrun swift build -j 3
bin=$(xcrun swift build --show-bin-path)
otool -L "$bin/Probe" | grep 'PVPatching.framework/'
DYLD_FRAMEWORK_PATH="$bin" "$bin/Probe"
