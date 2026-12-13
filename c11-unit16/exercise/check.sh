#!/bin/bash
# exercise/check.sh ANSWER-DIR — Course 11 unit 16's exercise check: "This test asserts the mock's own failure message. Make it assert what
# any transport gives." receipts.sh runs every answer class (copied as package ev16x.<dir name without '-' and '.'>); each class holds the SAME
# check (checkTheFailure) run twice: onTheMockServer (MockRestServiceServer, withException(new SocketTimeoutException("simulated by the test")))
# and onTheLoopbackServer (the JDK's HttpServer on 127.0.0.1, port 0, holding its answer past the client's read limit). SOLVED only if the
# answer is GREEN on BOTH sides. Read per METHOD from Surefire's XML (ROW lines, rows16.py, run 1), never the exit alone; each verdict names
# BOTH results (RED-U14 #194: a verdict true to both of its lines).
set -u; d="$1"; : "${EXROWS:?}"
case "$d" in */.|*/exercise) pk=broken; name=shipped;; *) b=$(basename "$d"); pk=$(echo "$b" | tr -d '.-'); name=$b;; esac
out="$name (package ev16x.$pk)"; res=""
for side in onTheMockServer onTheLoopbackServer; do
  r=$(/usr/bin/grep -E "^ROW [a-z0-9-]+ ev16x\.$pk\.TransportFailureTest#$side " "$EXROWS/run-1.rows" | head -1)
  case "$r" in *"] GREEN") v=green;; *"] RED "*) v=red;; *) v=none;; esac
  line=$(echo "$r" | awk 'index($0, "] RED ") { t = substr($0, index($0, "] RED ") + 6); i = index(t, " :: "); if (i) print substr(t, i + 4, 200) }')
  out="$out · [$side] $v${line:+ ($line)}"; res="$res$v "
done
set -- $res
if [ "$1" = green ] && [ "$2" = green ]; then echo "$out -> SOLVED: green on the mock server and green on the loopback server"
elif [ "$1" = green ] && [ "$2" = red ]; then echo "$out -> NOT SOLVED: green on the mock server, red on the loopback server - it passes only where the mock answers"
elif [ "$1" = red ] && [ "$2" = green ]; then echo "$out -> NOT SOLVED: red on the mock server, green on the loopback server - it holds only for the socket's own words"
elif [ "$1" = red ] && [ "$2" = red ]; then echo "$out -> NOT SOLVED: red on the mock server and red on the loopback server"
else echo "$out -> NOT SOLVED: the class did not run on both sides"; fi
