#!/bin/sh
# The product rules a script can see. Fails, and names the file, when one is broken.
# --self-test breaks each rule on purpose in a scratch copy and checks that it is caught.
set -u

check() (
    cd "$1" || exit 1
    bad=0
    fail() { echo "BROKEN RULE: $1"; echo "$2" | sed 's/^/    /'; bad=1; }
    swift_in() { find "$@" -name '*.swift' -not -path '*/.build/*' 2>/dev/null; }
    rule() { # words, pattern, files...
        words=$1; pattern=$2; shift 2
        [ $# -gt 0 ] || return 0
        hits=$(grep -nE "$pattern" "$@" /dev/null) && fail "$words" "$hits"
    }

    all=$(swift_in App UITests Packages)
    engine=$(swift_in Packages/ForecastEngine/Sources)
    [ -n "$engine" ] || fail "The engine was not found" "$1"
    outside_model=$(echo "$all" | grep -v '^Packages/OnDeviceModel/')
    outside_mail=$(echo "$all" | grep -v '^App/Mail/')

    # shellcheck disable=SC2086
    {
    rule "The engine imports nothing but itself" '^[[:space:]]*(@[a-zA-Z]+ )?import [A-Z]' $(echo "$engine" | grep -v ForecastSamples)
    rule "Money is never a Double or a Float" '\b(Double|Float|CGFloat)\b' $engine
    rule "No remote AI model" 'PrivateCloudCompute|Anthropic|OpenAI|GoogleGenerativeAI|api\.openai|generativelanguage' $all
    rule "Apple's model is used only in OnDeviceModel" 'import FoundationModels' $outside_model
    rule "No network outside the mail code" 'URLSession|import (Network|WebKit|CFNetwork|SafariServices)|AsyncImage|NWConnection|https?://' $outside_mail
    rule "No CloudKit, analytics or crash reporting" 'import (CloudKit|Firebase|Sentry|Mixpanel|Amplitude)|cloudKitDatabase: *\.(automatic|private)' $all
    }

    packages=$(grep -rnE '\.package\((url|name)|XCRemoteSwiftPackageReference' Packages PayStream.xcodeproj --include=Package.swift --include=project.pbxproj 2>/dev/null) &&
        fail "No outside packages without asking" "$packages"
    if [ -d .git ]; then files=$(git ls-files -co --exclude-standard); else files=$(find . -type f | sed 's|^\./||'); fi
    secret=$(echo "$files" | grep -iE '\.(pdf|p8|p12|mobileprovision|cer|csv|ofx|qfx)$|(^|/)\.env' | grep -v 'FakeStatements/') &&
        fail "No statements, keys or exports in the repository" "$secret"
    exit $bad
)

root=$(cd "$(dirname "$0")/.." && pwd)
if [ "${1:-}" != "--self-test" ]; then
    check "$root" && echo "Rules hold."
    exit $?
fi

scratch=$(mktemp -d); trap 'rm -rf "$scratch"' EXIT
missed=0
try() { # what, file, text
    rm -rf "$scratch/copy"; mkdir "$scratch/copy"
    (cd "$root" && cp -R App UITests Packages PayStream.xcodeproj "$scratch/copy/")
    find "$scratch/copy" -name .build -prune -exec rm -rf {} +
    mkdir -p "$(dirname "$scratch/copy/$2")"; printf '%s\n' "$3" >> "$scratch/copy/$2"
    if check "$scratch/copy" > /dev/null; then
        [ "$4" = fine ] || { echo "MISSED: $1"; missed=1; }
    else
        [ "$4" = caught ] || { echo "WRONGLY CAUGHT: $1"; missed=1; }
    fi
}
E=Packages/ForecastEngine/Sources/ForecastEngine/X.swift
try "nothing wrong" App/X.swift "// fine" fine
try "Foundation in the engine" $E "import Foundation" caught
try "a Double in the engine" $E "let x: Double = 1" caught
try "a remote model" App/X.swift "let m = PrivateCloudComputeLanguageModel()" caught
try "Apple's model in a screen" App/X.swift "import FoundationModels" caught
try "Apple's model in its own package" Packages/OnDeviceModel/X.swift "import FoundationModels" fine
try "a web request" Packages/StatementReader/X.swift "URLSession.shared" caught
try "a web request in the mail code" App/Mail/X.swift "URLSession.shared" fine
try "a web page" App/X.swift "import WebKit" caught
try "CloudKit" App/X.swift "import CloudKit" caught
try "an outside package" Packages/X/Package.swift '.package(url: "x")' caught
try "a statement" docs/march.pdf "x" caught
try "a fake statement" Packages/X/FakeStatements/march.pdf "x" fine
[ $missed = 0 ] && echo "Every rule catches what it should."
exit $missed
