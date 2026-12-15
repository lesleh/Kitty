#!/bin/sh
# Proves Kitty runs in the App Sandbox with no network access. Builds a debug Kitty, then checks 3 things:
#
#   1. the signed app has the sandbox entitlement and no network entitlement
#   2. the kernel reports the running app as sandboxed
#   3. a request the app makes fails, while the same request from this script works
#
#   scripts/check-sandbox.sh
#
# Step 3 attaches lldb to the app and has it run curl, which inherits the app's sandbox. The cat appears on
# screen for a few seconds while it runs. The script exits non-zero if any check fails.
set -e
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

xcodebuild -project Kitty.xcodeproj -scheme Kitty -configuration Debug -destination "platform=macOS,arch=$(uname -m)" \
    -derivedDataPath build CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build -quiet
app=build/Build/Products/Debug/Kitty.app
bundle_id=$(/usr/libexec/PlistBuddy -c "Print CFBundleIdentifier" "$app/Contents/Info.plist")
result="$HOME/Library/Containers/$bundle_id/Data/tmp/check-sandbox.txt"
url=https://1.1.1.1
failed=0

fail() {
    echo "FAIL: $1"
    failed=1
}

echo "1. Entitlements"
entitlements=$(codesign -d --entitlements - --xml "$app" 2>/dev/null | plutil -p -)
echo "$entitlements"
echo "$entitlements" | grep -q '"com.apple.security.app-sandbox" => true' || fail "no app-sandbox entitlement"
if echo "$entitlements" | grep -q 'com.apple.security.network'; then fail "has a network entitlement"; fi

echo "2. Kernel sandbox state"
cat > build/sandbox-check.c <<'EOF'
#include <stdio.h>
#include <stdlib.h>
#include <sys/types.h>
int sandbox_check(pid_t pid, const char *operation, int type, ...);
int main(int argc, char **argv) {
    int sandboxed = sandbox_check(atoi(argv[1]), NULL, 0);
    printf("sandbox_check: %d\n", sandboxed);
    return sandboxed == 1 ? 0 : 1;
}
EOF
xcrun clang -o build/sandbox-check build/sandbox-check.c

"$app/Contents/MacOS/Kitty" &
pid=$!
trap 'set +e; kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null; rm -f "$result"' EXIT
sleep 3
build/sandbox-check "$pid" || fail "the running app is not sandboxed"

echo "3. Network request"
if outside=$(curl -sS -m 5 -o /dev/null -w "http %{http_code}" "$url" 2>&1); then
    echo "from this script: $outside"
else
    fail "the request also fails outside the sandbox, so step 3 proves nothing: $outside"
fi
rm -f "$result"
xcrun lldb -p "$pid" --batch \
    -o "expr -l c -- (int)system(\"/usr/bin/curl -sS -m 5 -o /dev/null $url > '$result' 2>&1; echo exit=\$? >> '$result'\")" \
    -o detach >/dev/null 2>&1
echo "from inside the app:"
cat "$result" 2>/dev/null || true
grep -q '^exit=0$' "$result" 2>/dev/null && fail "the app reached the network"
grep -q '^exit=' "$result" 2>/dev/null || fail "lldb could not run the request inside the app"

if [ "$failed" -ne 0 ]; then
    echo "Sandbox checks failed"
    exit 1
fi
echo "Kitty is sandboxed with no network access"
