#!/bin/sh
set -eu

mirror=${CONTAINER_PACKAGE_URL:-}
case "$mirror" in
    *[[:space:]]*) echo "CONTAINER_PACKAGE_URL must be a single repository URL" >&2; exit 1 ;;
esac

repository=${mirror%/}
repository=${repository#http://}
repository=${repository#https://}
case "$repository" in
    ''|archive.ubuntu.com/ubuntu|ports.ubuntu.com/ubuntu-ports)
        exec apt-get --error-on=any update
        ;;
    mirrors.aliyun.com/ubuntu|mirrors.tuna.tsinghua.edu.cn/ubuntu|mirrors.ustc.edu.cn/ubuntu)
        if [ "$(dpkg --print-architecture)" = arm64 ]; then
            mirror="${mirror%/}-ports/"
        fi
        ;;
esac

backup=$(mktemp -d)
trap 'rm -rf "$backup"' EXIT
set -- /etc/apt/sources.list /etc/apt/sources.list.d/ubuntu.sources
for source do
    [ -f "$source" ] || continue
    cp -p "$source" "$backup/"
    # Replace only official repository URIs, including Deb822 continuation lines.
    APT_MIRROR="$mirror" perl -pe '
        next if /^\s*#/;
        $uris = /^URIs:/i unless /^[ \t]/;
        if ($uris || /^\s*deb(?:-src)?\s/) {
            s{(?<!\S)https?://(?:(?:archive|security)\.ubuntu\.com/ubuntu|ports\.ubuntu\.com/ubuntu-ports)/?(?=\s|$)}{$ENV{APT_MIRROR}}g;
        }
    ' "$backup/${source##*/}" > "$source"
done

if apt-get --error-on=any update; then
    exit 0
fi
echo "APT mirror update failed, retrying with the original Ubuntu sources" >&2
for source do
    if [ -f "$backup/${source##*/}" ]; then
        cp -p "$backup/${source##*/}" "$source"
    fi
done
apt-get --error-on=any update
