#!/system/bin/sh

set -eu
umask 077

state=/data/vendor/param-logo
snapshot=$state/snapshot
backup=$snapshot/original.bin
digest=$snapshot/original.sha256
opt_out=$state/disabled
image=/vendor/param.lfs
partition_size=8388608
by_name=/dev/block/platform/dw_mmc/by-name/PARAM

fail() {
    echo "PARAM logo: $*" >&2
    exit 1
}

case "${1:-}" in
    install|restore|disable) action=$1 ;;
    *) fail "usage: param.sh install|restore|disable" ;;
esac
. /vendor/etc/param-logo-profile.sh

hash_file() {
    local result
    result=$(sha256sum "$1") || return
    printf '%s\n' "${result%% *}"
}

read_range() {
    dd if="$1" of="$2" bs=4096 skip="$3" count="$4" \
        iflag=skip_bytes,count_bytes status=none &&
        [ "$(stat -c %s "$2")" = "$4" ]
}

read_logo() {
    read_range "$1" "$2" "$offset" "$size"
}

check_header() {
    read_range "$1" "$work/header" "$((offset - 512))" 512 &&
        [ "$(hash_file "$work/header")" = "$header_sha" ]
}

check_preimage() {
    local previous_sha
    [ -f "$1" ] && [ ! -L "$1" ] &&
        [ "$(stat -c %s "$1")" = "$partition_size" ] &&
        check_header "$1" &&
        read_logo "$1" "$work/previous" || return 1
    previous_sha=$(hash_file "$work/previous") || return 1
    [ "$previous_sha" != "$target_sha" ]
}

verify_snapshot() {
    local saved_digest observed_digest
    [ -d "$snapshot" ] && [ ! -L "$snapshot" ] &&
        [ -f "$digest" ] && [ ! -L "$digest" ] &&
        [ "$(stat -c %s "$digest")" = 65 ] &&
        check_preimage "$backup" || return 1
    saved_digest=$(cat "$digest") || return 1
    observed_digest=$(hash_file "$backup") || return 1
    [ "$saved_digest" = "$observed_digest" ]
}

legacy_backup() {
    local path
    for path in "$state/original.bin" /data/vendor/param/param.bin /data/param.bin; do
        if check_preimage "$path"; then
            printf '%s\n' "$path"
            return 0
        fi
    done
    return 1
}

record_snapshot() {
    local source=$1
    mkdir "$work/snapshot" || fail "cannot stage original backup"
    dd if="$source" of="$work/snapshot/original.bin" bs=4096 status=none ||
        fail "cannot copy original backup"
    check_preimage "$work/snapshot/original.bin" || fail "invalid original backup"
    if [ "$source" = "$param" ]; then
        [ "$(hash_file "$work/previous")" = "$live_sha" ] || fail "live logo changed during backup"
    else
        [ "$(hash_file "$work/snapshot/original.bin")" = "$(hash_file "$source")" ] ||
            fail "legacy backup changed during migration"
    fi
    hash_file "$work/snapshot/original.bin" > "$work/snapshot/original.sha256" ||
        fail "cannot record original backup digest"
    sync || fail "cannot sync original backup"
    mv "$work/snapshot" "$snapshot" || fail "cannot commit original backup"
    sync || fail "cannot sync backup directory"
}

ensure_snapshot() {
    local legacy
    if [ ! -e "$snapshot" ] && [ ! -L "$snapshot" ]; then
        if [ "$action" = install ]; then
            record_snapshot "$param"
        elif [ "$live_sha" = "$target_sha" ] && legacy=$(legacy_backup); then
            record_snapshot "$legacy"
        else
            fail "no verified original backup"
        fi
    fi
    verify_snapshot || fail "original backup digest or profile mismatch"
}

write_logo() {
    local expected_before=$1 expected_after=$2
    check_header "$param" || fail "live header changed"
    read_logo "$param" "$work/current" || fail "cannot recheck live logo"
    [ "$(hash_file "$work/current")" = "$expected_before" ] || fail "live logo changed"

    dd if="$work/replacement" of="$param" bs=4096 seek="$offset" \
        oflag=seek_bytes conv=notrunc,fsync status=none || fail "logo write failed"
    read_logo "$param" "$work/current" || fail "cannot read back logo"
    [ "$(hash_file "$work/current")" = "$expected_after" ] || fail "logo readback mismatch"
}

# Serialize install/restore/disable. Keep the lock inode across invocations.
exec 9>>"$state/lock"
# mksh requires an explicit redirection to pass this descriptor to Toybox.
flock -x 9 9>&9 || fail "cannot lock PARAM state"
work=$(mktemp -d "$state/work.XXXXXX")
trap 'rm -rf "$work"' EXIT

if [ "$action" != install ]; then
    # Even rejected or interrupted restores must suppress automatic reinstall.
    touch "$opt_out" || fail "cannot disable automatic install"
    sync || fail "cannot sync opt-out"
    [ "$action" != disable ] || exit 0
fi
[ "$action" != install ] || [ ! -e "$opt_out" ] || exit 0

[ -b "$param" ] || fail "missing PARAM block device"
[ "$(readlink -f "$by_name")" = "$param" ] || fail "unexpected PARAM link"
# Check exact size without relying on stat() size semantics for block nodes.
read_range "$param" "$work/boundary" "$((partition_size - 1))" 1 ||
    fail "short PARAM block device"
dd if="$param" of="$work/boundary" bs=4096 skip="$partition_size" count=1 \
    iflag=skip_bytes,count_bytes status=none || fail "cannot check PARAM end"
[ ! -s "$work/boundary" ] || fail "oversized PARAM block device"
check_header "$param" || fail "unknown live logo header"
read_logo "$param" "$work/live" || fail "cannot read live logo"
live_sha=$(hash_file "$work/live")

if [ "$action" = restore ]; then
    ensure_snapshot
    previous_sha=$(hash_file "$work/previous")
    [ "$live_sha" != "$previous_sha" ] || exit 0
    [ "$live_sha" = "$target_sha" ] || fail "live logo is no longer the installed Ex4 logo"
    mv "$work/previous" "$work/replacement" || fail "cannot prepare previous logo"
    write_logo "$target_sha" "$previous_sha"
    exit 0
fi

[ "$live_sha" != "$target_sha" ] || exit 0
[ "$(stat -c %s "$image")" = "$partition_size" ] || fail "unexpected image size"
check_header "$image" || fail "unknown image header"
read_logo "$image" "$work/replacement" || fail "cannot read packaged logo"
[ "$(hash_file "$work/replacement")" = "$target_sha" ] || fail "unknown packaged logo"

# Keep the first profile-valid preimage whether its logo was stock or custom.
ensure_snapshot
write_logo "$live_sha" "$target_sha"
