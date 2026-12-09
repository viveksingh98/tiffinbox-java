#!/bin/bash
# gi40.sh — ev40 BLOCK (6): the tls/ line in c10-tiffinbox/.gitignore, with its plant. In a scratch git repository (never D): the repository's
# root .gitignore (D's, as committed: its line `c10-*/**/*.p12` already ignores any .p12 under a c10 folder) + c10-tiffinbox/.gitignore of
# TREE; files written at c10-tiffinbox/tls/tiffinbox.p12 (random bytes, NOT a keystore), c10-tiffinbox/tls/cert.pem (random bytes, where a
# reader keeps the exported certificate for curl --cacert) and the bundle's password path under c10-tiffinbox/secrets/ (random bytes).
# `git status --porcelain --untracked-files=all` is read for them. Then the PLANT: the same with before/'s .gitignore (no tls/ line) - a
# file under tls/ must show. Last, the folder ALONE (c10-tiffinbox as its own repository, only its own .gitignore - the way a reader copies
# it out), with and without the line.
# usage: P=... AFTER=tn BEFORE=ta ROOTIGNORE=<D's .gitignore> bash gi40.sh
set -u; : "${P:?}"
one() { local name=$1 t=$2 root=$3 g=$P/gi; rm -rf "$g"; mkdir -p "$g/c10-tiffinbox"; cd "$g" && git init -q .
  [ "$root" = yes ] && cp "$ROOTIGNORE" "$g/.gitignore"; cp "$P/$t/.gitignore" "$g/c10-tiffinbox/.gitignore"
  mkdir -p c10-tiffinbox/tls c10-tiffinbox/secrets/spring/ssl/bundle/jks/tiffinbox/keystore
  (umask 077; openssl rand 64 > c10-tiffinbox/tls/tiffinbox.p12; openssl rand 64 > c10-tiffinbox/tls/cert.pem; openssl rand -hex 16 > c10-tiffinbox/secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password)
  st=$(git status --porcelain --untracked-files=all | grep -E 'tls/|secrets/' | sed 's/^?? //')
  echo "$name: c10-tiffinbox/.gitignore lines 'tls/': $(grep -cxF 'tls/' c10-tiffinbox/.gitignore) · git status lines under tls/ or secrets/: $(printf '%s' "$st" | grep -c .)${st:+ ($(echo $st))}"
  cd "$P"; rm -rf "$g"; }
one "after/ in the repository (root .gitignore + the folder's)" ${AFTER:-tn} yes
one "PLANT: before/'s .gitignore (no tls/ line) in the repository" ${BEFORE:-ta} yes
one "after/ as its own repository (only the folder's .gitignore)" ${AFTER:-tn} no
one "PLANT: before/'s .gitignore as its own repository" ${BEFORE:-ta} no
