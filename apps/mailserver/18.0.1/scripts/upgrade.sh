#!/bin/bash
set -eu

file=./conf/mailserver.env
if [[ ! -f "$file" || -L "$file" ]]; then
    echo "Expected a regular file at $file" >&2
    exit 1
fi

tmp=$(mktemp "$file.XXXXXX")
trap 'rm -f "$tmp"' EXIT
cp -p "$file" "$tmp"

# https://github.com/docker-mailserver/docker-mailserver/blob/v18.0.1/CHANGELOG.md#v1800
# https://github.com/docker-mailserver/docker-mailserver/blob/v18.0.1/rootfs/usr/local/lib/dms/startup/variables-stack.sh#L36-L74
awk -F= '
BEGIN {
    rename["PERMIT_DOCKER"] = "DMS_TRUSTED_NETWORKS"
    rename["TLS_LEVEL"] = "DMS_TLS_LEVEL"
    rename["SA_SPAM_SUBJECT"] = "SPAM_SUBJECT"
    rename["ENABLE_RSPAMD_REDIS"] = "ENABLE_RSPAMD_VALKEY"
    rename["LDAP_QUERY_FILTER_USER"] = "POSTFIX_USERS_QUERY_FILTER"
    rename["LDAP_QUERY_FILTER_GROUP"] = "POSTFIX_GROUPS_QUERY_FILTER"
    rename["LDAP_QUERY_FILTER_ALIAS"] = "POSTFIX_ALIASES_QUERY_FILTER"
    rename["LDAP_QUERY_FILTER_DOMAIN"] = "POSTFIX_DOMAINS_QUERY_FILTER"
    rename["LDAP_QUERY_FILTER_SENDERS"] = "POSTFIX_SENDERS_QUERY_FILTER"

    trust["none"] = "none"
    trust["container"] = "host"
    trust["host"] = trust["connected-networks"] = "subnet"
    trust["network"] = "172.16.0.0/12"
}
{
    key = $1
    sub(/^[[:space:]]*(export[[:space:]]+)?/, "", key)
    sub(/[[:space:]]+$/, "", key)
}
NR == FNR { last[key] = FNR; next }
key == "NETWORK_INTERFACE" || key == "DMS_DEBUG" { next }
key in rename {
    if (rename[key] in last || last[key] != FNR) next

    value = substr($0, index($0, "=") + 1)
    sub(/[[:space:]]+#.*/, "", value)
    sub(/^[[:space:]]*["\047]?/, "", value)
    sub(/["\047]?[[:space:]]*$/, "", value)
    if (key == "PERMIT_DOCKER") {
        if (value != "" && !(value in trust)) {
            print "Unsupported PERMIT_DOCKER. Set DMS_TRUSTED_NETWORKS in conf/mailserver.env before upgrading." > "/dev/stderr"
            exit 1
        }
        if (value != "") sub(value, trust[value])
    } else if (key == "SA_SPAM_SUBJECT" && (value == "***SPAM*****" || value == "undef")) {
        sub(/[*]+SPAM[*]+|undef/, "")
    }
    sub(key, rename[key])
}
{ print }
' "$file" "$file" > "$tmp"

if cmp -s "$file" "$tmp"; then
    exit 0
fi
if [[ ! -e "$file.pre-v18" ]]; then
    cp -p "$file" "$file.pre-v18"
fi
mv "$tmp" "$file"
