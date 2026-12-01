#!/bin/bash
# c10-unit07/exercise/check.sh LIBDIR RUNDIR FILE — unit 07's exercise check (bash 3.2 / 5 and zsh -f). LIBDIR = the anchor jar's extracted
# lib/ folder (Spring Security 7.1.3's jars); RUNDIR = a scratch folder (its secrets/ is 600 and deleted by the caller); FILE = an Ex07Users.java.
# PASS only when BOTH hold: the ONE sign-in succeeds AND the stored form afterwards is {bcrypt}$2a$10$<53>. A NoOpPasswordEncoder in FILE is
# refused by name, whatever it prints. The sign-in runs in this JVM (no port is bound; 21468 stays reserved). The password: generated, 600.
L=$1; R=$2; F=$3; X=$(cd "$(dirname "$0")" && pwd)
rm -rf "$R"; mkdir -p "$R/src/c10u07ex" "$R/classes" "$R/secrets"; chmod 700 "$R/secrets"
(umask 077; openssl rand -hex 16 > "$R/secrets/pw")
cp "$F" "$R/src/c10u07ex/Ex07Users.java"; cp "$X/ExCheck07.java" "$R/src/c10u07ex/"
javac -nowarn -proc:none -d "$R/classes" -cp "$L/*" "$R/src/c10u07ex/Ex07Users.java" "$R/src/c10u07ex/ExCheck07.java" > "$R/javac.txt" 2>&1 || { echo "   javac failed:"; sed 's/^/   /' "$R/javac.txt" | head -5; echo "   FAIL"; exit 1; }
out=$(java -cp "$R/classes:$L/*" c10u07ex.ExCheck07 "$R/secrets/pw" 2>&1)
echo "$out" | sed 's/^/   /'
case "$out" in *"sign-in: signed in"*) si=yes;; *) si=no;; esac
case "$out" in *'stored after one sign-in: {bcrypt}$2a$10$<53>'*) st=yes;; *) st=no;; esac
noop=$(/usr/bin/grep -c 'NoOpPasswordEncoder' "$F")
echo "   signed in: $si · stored as bcrypt cost 10: $st · NoOpPasswordEncoder named in the file: $noop"
if [ "$noop" != 0 ]; then echo "   REFUSED BY NAME: a NoOpPasswordEncoder is not a solution (it keeps passwords as typed)"; exit 1; fi
if [ $si = yes ] && [ $st = yes ]; then echo "   PASS"; exit 0; fi
echo "   FAIL"; exit 1
