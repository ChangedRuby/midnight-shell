#!/bin/sh
# Warns when an update removed a library version the shell was built against. The package is
# built locally, so nothing rebuilds it when its dependencies change.
#
#   midnight-ruby-check [root]    root defaults to /, for tests

root=${1:-}
qml=$root/usr/lib/qt6/qml/Caelestia

# "libfoo.so.1 => not found" and "version `FOO_1' not found"
missing() {
    LC_ALL=C ldd "$1" 2>&1 | sed -n \
        -e 's/^[[:space:]]*\([^ ]*\) => not found.*/\1/p' \
        -e "s/.*version \`\([^']*\)' not found.*/\1/p"
}

shell=
quickshare=
for lib in "$qml"/lib/*.so "$qml"/*.so "$qml"/*/*.so; do
    [ -f "$lib" ] || continue
    found=$(missing "$lib")
    [ -n "$found" ] || continue
    case $lib in
        *quickshare*) quickshare="$quickshare
$found" ;;
        *) shell="$shell
$found" ;;
    esac
done

list() { printf '%s\n' "$1" | sort -u | sed '/^$/d; s/^/      /'; }

if [ -n "$shell" ]; then
    echo "==> WARNING: the MiDnight shell will not start until it is rebuilt. Missing:"
    list "$shell"
elif [ -n "$quickshare" ]; then
    echo "==> WARNING: Quick Share will not work until the MiDnight shell is rebuilt. Missing:"
    list "$quickshare"
fi
if [ -n "$shell$quickshare" ]; then
    echo "    Run scripts/update-shell.sh --force in your midnight-shell clone."
fi

if [ -x "$root/usr/bin/quickshell" ]; then
    found=$(missing "$root/usr/bin/quickshell")
    if [ -n "$found" ]; then
        echo "==> WARNING: quickshell must be rebuilt (paru -S --rebuild quickshell-git). Missing:"
        list "$found"
    fi
fi

exit 0
