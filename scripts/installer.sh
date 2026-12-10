#!/bin/bash
set -euo pipefail

work=$(/usr/bin/mktemp -d)
trap '/bin/rm -rf "$work"' EXIT
/usr/bin/awk 'payload { print } /^__CLIPFOLIO_ARCHIVE__$/ { payload=1 }' "$0" |
    /usr/bin/base64 -D > "$work/ClipFolio.zip"
printf '%s  %s\n' '__ARCHIVE_DIGEST__' "$work/ClipFolio.zip" | /usr/bin/shasum -a 256 -c --status
/usr/bin/ditto -x -k "$work/ClipFolio.zip" "$work"
source_app="$work/ClipFolio.app"
requirement='=identifier "local.clipboard.drag"'
/usr/bin/codesign --verify --deep --strict -R "$requirement" "$source_app"

if [[ ${1:-} == --verify ]]; then
    "$source_app/Contents/MacOS/LocalClipboard" --test-payload
    /usr/bin/codesign -d --entitlements :- "$source_app"
    exit
fi

app="$HOME/Applications/ClipFolio.app"
agents="$HOME/Library/LaunchAgents"
agent="$agents/local.clipboard.drag.login.plist"
domain="gui/$UID"
service="$domain/local.clipboard.drag.login"
legacy="$domain/org.p0deje.Maccy.clipboard-login"

/bin/mkdir -p "$HOME/Applications" "$agents"
/usr/bin/plutil -create xml1 "$work/login.plist"
/usr/bin/plutil -insert Label -string local.clipboard.drag.login "$work/login.plist"
/usr/bin/plutil -insert ProgramArguments -json '["/usr/bin/open", "-g"]' "$work/login.plist"
/usr/bin/plutil -insert ProgramArguments.2 -string "$app" "$work/login.plist"
/usr/bin/plutil -insert RunAtLoad -bool YES "$work/login.plist"

if [[ -e "$app" ]]; then
    /usr/bin/codesign --verify --deep --strict -R "$requirement" "$app"
fi
stage=$(/usr/bin/mktemp -d "$HOME/Applications/.ClipFolio-install.XXXXXX")
backup="$stage/previous.app"
new_app_installed=false
install_complete=false

finish_install() {
    if [[ "$install_complete" == false && -e "$backup" ]]; then
        if [[ "$new_app_installed" == true ]]; then
            /bin/mv "$app" "$stage/failed.app" || return
        fi
        /bin/mv "$backup" "$app" || return
        /usr/bin/open -g "$app" || true
    fi
    /bin/rm -rf "$stage" "$work"
}
trap finish_install EXIT
/usr/bin/ditto "$source_app" "$stage/ClipFolio.app"

/usr/bin/osascript -l JavaScript <<'JXA'
ObjC.import('AppKit')
const apps = $.NSRunningApplication.runningApplicationsWithBundleIdentifier('local.clipboard.drag')
for (let index = 0; index < apps.count; index++) {
    apps.objectAtIndex(index).terminate
}
JXA
for attempt in {1..50}; do
    /usr/bin/pgrep -u "$UID" -x LocalClipboard >/dev/null || break
    /bin/sleep 0.1
done
if /usr/bin/pgrep -u "$UID" -x LocalClipboard >/dev/null; then
    printf 'Закрой ClipFolio через меню и запусти установщик ещё раз.\n' >&2
    exit 1
fi

if /bin/launchctl print "$service" >/dev/null 2>&1; then
    /bin/launchctl bootout "$service"
fi
if [[ -e "$app" ]]; then
    /bin/mv "$app" "$backup"
fi
/bin/mv "$stage/ClipFolio.app" "$app"
new_app_installed=true
/bin/mv -f "$work/login.plist" "$agent"
/bin/launchctl enable "$service"
/bin/launchctl bootstrap "$domain" "$agent"
for attempt in {1..50}; do
    /usr/bin/pgrep -u "$UID" -x LocalClipboard >/dev/null && break
    /bin/sleep 0.1
done
if ! /usr/bin/pgrep -u "$UID" -x LocalClipboard >/dev/null; then
    printf 'ClipFolio не запустился.\n' >&2
    exit 1
fi
install_complete=true
if /bin/launchctl print "$legacy" >/dev/null 2>&1; then
    /bin/launchctl bootout "$legacy"
fi
printf 'ClipFolio установлен. История открывается по ⌃⌥V.\n'
exit 0
__CLIPFOLIO_ARCHIVE__
