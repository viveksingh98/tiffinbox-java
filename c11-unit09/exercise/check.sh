#!/bin/bash
# exercise/check.sh ANSWERDIR — Course 11 unit 09's exercise check. receipts.sh ran every answer once, as package ev09x.<key>, in ONE Maven
# run (EXLOGS/ex.log + ex.sf: Surefire's XML per class). SOLVED only if ALL of: the class ran 1 test with 0 failures and 0 errors (Surefire's
# XML) · its EV09N line names the image c11u09-cache:ev09 (the question's image, kept) · the context's ConnectionDetails bean is the
# container's (RedisContainerConnectionDetails) · Redis itself answered (a version x.y.z) and the value written was read back. Never the exit
# alone: each field is printed beside the verdict and the verdict is re-derived from them by chk09.py.
set -u; d=${1%/}; L="${EXLOGS:?}"
case "$(basename "$(cd "$d" && pwd)")" in exercise) k=broken; name=broken;; solution) k=solution; name=solution;; alt-case) k=altcase; name=alt-case;;
  near-miss-image) k=nmimage; name=near-miss-image;; near-miss-removed) k=nmremoved; name=near-miss-removed;; *) echo "unknown answer $d"; exit 2;; esac
m=$(md5 -q "$d/CacheNameExerciseIT.java"); m=${m:0:8}
cl=$(/usr/bin/grep -E "^CLASS ev09x\.$k\.CacheNameExerciseIT " "$L/ex.sf")
t=$(echo "$cl" | sed -nE 's/.* tests ([0-9]+) failures ([0-9]+) errors ([0-9]+) .*/\1 \2 \3/p')
res=red; [ "$t" = "1 0 0" ] && res=green
n=$(/usr/bin/grep -E "^EV09N \[ev09x\.$k\] " "$L/ex.log" | head -1)
img=$(echo "$n" | sed -nE 's/.* image ([^ ]+) · .*/\1/p'); img=${img:-none}
cd_=$(echo "$n" | sed -nE 's/.* connectionDetails \{([^}]*)\} · .*/\1/p'); cd_=${cd_:-none}
ans=$(echo "$n" | sed -nE 's/.* the service that answered: (Redis [0-9]+\.[0-9]+\.[0-9]+) · value read back ([A-Za-z]+)$/\1 · value \2/p'); ans=${ans:-none}
cause=$(/usr/bin/grep -E "^CAUSE ev09x\.$k\.CacheNameExerciseIT: " "$L/ex.sf" | head -1 | sed -E 's/^CAUSE [^:]+: //' | cut -c1-140)
why=""
[ "$res" = green ] || why="red: ${cause:-no cause line}"
[ -z "$why" ] && [ "$img" != "c11u09-cache:ev09" ] && why="the image name now says redis ($(echo "$img" | sed -E 's/@sha256:.*/@sha256:…/')): the question's image is gone"
[ -z "$why" ] && case "$cd_" in *RedisContainerConnectionDetails*) ;; *) why="the connection is not the container's ($cd_)";; esac
[ -z "$why" ] && case "$ans" in "Redis "*" · value Ravi") ;; *) why="Redis did not answer";; esac
echo "$name: file $m… · result $res · image $(echo "$img" | sed -E 's/@sha256:.*/@sha256:…/') · connectionDetails $cd_ · answered $ans -> $([ -z "$why" ] && echo SOLVED || echo "NOT SOLVED: $why")"
