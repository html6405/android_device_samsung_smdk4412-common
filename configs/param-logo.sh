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
case "$(getprop ro.product.model)" in
    GT-N8000|GT-N8010|GT-N8013)
        param=/dev/block/mmcblk0p4
        offset=443392
        size=52956
        header_sha=f3e388ff230c6a7861a8b4e6303a4dd62f98cf55dd96af2ed19ece0e57bbdf6f
        target_sha=7a58f55312d29cc6565d8472777587df71eeb8106225073b0f2449e8f5dfd2b5
        ;;
    GT-N8020)
        param=/dev/block/mmcblk0p7
        offset=443392
        size=52956
        header_sha=a46820d9da2092bcf3432af91227299ab8f86b5c9e1a19da69b48649dd52314b
        target_sha=7a58f55312d29cc6565d8472777587df71eeb8106225073b0f2449e8f5dfd2b5
        ;;
    GT-N5100|GT-N5110)
        param=/dev/block/mmcblk0p4
        offset=389120
        size=129747
        header_sha=b1fcd2e4bda4f06626e4c4d711d3babbe29fcb6c31c583361a650ef1fc467377
        target_sha=f4f48350a723ddc797664fbf12e46ecfa3d77f8f6190aaa52aac04a458842e87
        ;;
    GT-N5120)
        param=/dev/block/mmcblk0p8
        offset=389120
        size=129266
        header_sha=9f922be8bcfcf1ea46de76a3bcf4ffea2edc1141aeba36fbc39f0d42259c2387
        target_sha=715437dc025e5198d5a0b45768317e2aafd48726dd09d25d40ca716c9993fe2e
        ;;
    *) fail "unsupported model" ;;
esac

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
    [ -f "$1" ] && [ ! -L "$1" ] &&
        [ "$(stat -c %s "$1")" = "$partition_size" ] &&
        check_header "$1" &&
        read_logo "$1" "$work/previous"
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
    local path previous_sha
    for path in "$state/original.bin" /data/vendor/n8020-param/original.bin /data/vendor/param/param.bin; do
        if check_preimage "$path" &&
           previous_sha=$(hash_file "$work/previous") &&
           [ "$previous_sha" != "$target_sha" ]; then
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
        if legacy=$(legacy_backup); then
            record_snapshot "$legacy"
        elif [ "$action" = install ]; then
            record_snapshot "$param"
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
