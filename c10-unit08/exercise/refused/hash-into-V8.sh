#!/bin/sh
# hash-into-V8.sh FROM TO - the plausible wrong solution (S10.35), made at check time because a hash can never be committed: copies the
# migration folder FROM into TO (under the run's secrets/) and appends to its V8 an UPDATE that stores a {bcrypt} hash for Asha - the hash
# of a password generated for this run into a 600 file (htpasswd reads it on standard input; the value is never printed, never committed).
# It would work - Asha would sign in - and it commits a password: the check refuses it by name before anything starts.
FROM=$1; TO=$2
rm -rf "$TO"; mkdir -p "$TO"; chmod 700 "$TO"; cp "$FROM"/*.sql "$TO"/
(umask 077; openssl rand -hex 16 > "$TO/.pw")
h=$(/usr/sbin/htpasswd -niBC 10 Asha < "$TO/.pw" | sed 's/^Asha://; s/^\$2y\$/$2a$/'); rm -f "$TO/.pw"
printf "UPDATE app_user SET password_hash = '{bcrypt}%s' WHERE username = 'Asha';\n" "$h" >> "$TO/V8__app_user.sql"
