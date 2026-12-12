#!/bin/bash
# lib10.sh — Course 11 unit 10: sourced by harness/reuse_10.sh, s1_10.sh, par_10.sh and exercise/check.sh (never run alone). Needs P (the
# receipt's scratch folder), H (this folder), RID (this run's own id: every c11.reuse / c11.ev10 label this run makes starts with it).
# Every container these functions make carries a label of this run (c11.reuse=<RID>-… or c11.ev10=<RID>-…); receipts.sh's trap removes by
# THOSE labels and by the session ids in $P/sessions.txt - never another container (R.722), never open-webui.
DK="docker -H unix://$HOME/.orbstack/run/docker.sock"
SOCK="unix://$HOME/.orbstack/run/docker.sock"
# m10 TREE NAME MVNARGS… — offline Maven on a scratch tree ($P/TREE), the run's own repo clone, JDK 25, en-US, Ryuk off; the environment variable
# TESTCONTAINERS_REUSE_ENABLE passes through exactly as the caller set or unset it. The log starts with the guard's containers line (ruling 6);
# START / END epochs go to NAME.t (a run's window), never into a capture.
m10() { local t=$1 n=$2; shift 2; local log="$P/logs/$n.log"
  { bash "$H/guard10.sh" 2>&1 | /usr/bin/grep -E '^GUARD containers running'; echo "RUN $n env.TESTCONTAINERS_REUSE_ENABLE=${TESTCONTAINERS_REUSE_ENABLE-<unset>}"
    echo "TCPROPS before $([ -e "$HOME/.testcontainers.properties" ] && echo present || echo absent)"; } > "$log"
  echo "START $(date +%s)" > "$P/logs/$n.t"
  (cd "$P/$t" && DOCKER_HOST=$SOCK MAVEN_OPTS="-Duser.home=$P/home -Duser.language=en -Duser.country=US" \
     mvn -o -B -Dmaven.repo.local="$P/m2" "$@" >> "$log" 2>&1); local rc=$?
  echo "END $(date +%s)" >> "$P/logs/$n.t"; echo "TCPROPS after $([ -e "$HOME/.testcontainers.properties" ] && echo present || echo absent)" >> "$log"
  /usr/bin/grep -oE 'tcSession [0-9a-f-]{36}' "$log" | awk '{print $2}' >> "$P/sessions.txt"; return $rc; }
win0() { awk '/^START /{print $2}' "$P/logs/$1.t"; }
win1() { echo $(( $(awk '/^END /{print $2}' "$P/logs/$1.t") + 3 )); }
# settle NAME — S11.27: events are read >= 3 s after the run's END (a poll on the clock, never a fixed sleep; its wait is not printed)
settle() { local u; u=$(win1 "$1"); while [ "$(date +%s)" -le "$u" ]; do sleep 1; done; }
# evc NAME FILTER — Docker's container events of NAME's window for one label filter, per action in a fixed order; 'EVENTS-VOID' if the read failed
evc() { local all a out=""; all=$($DK events --since "$(win0 "$1")" --until "$(win1 "$1")" --filter type=container --filter "label=$2" --format '{{.Action}}' 2>&1) || { echo EVENTS-VOID; return; }
  for a in create start stop kill die destroy; do out="$out$a=$(printf '%s\n' "$all" | /usr/bin/grep -cx "$a") "; done; echo "${out% }"; }
pulls() { $DK events --since "$(win0 "$1")" --until "$(win1 "$1")" --filter type=image --filter event=pull --format x 2>/dev/null | wc -l | tr -d ' '; }
dls() { /usr/bin/grep -c 'Downloading from' "$P/logs/$1.log"; }
vols() { $DK volume ls -q | wc -l | tr -d ' '; }
# foreign — containers WITHOUT a label of this run (by label, never by name - ruling 6: a reused container has a random Docker name), by name
foreign() { $DK ps -a --format '{{.Names}}|{{.Label "c11.reuse"}}|{{.Label "c11.ev10"}}' | awk -F'|' -v r="$RID-" 'index($2, r) != 1 && index($3, r) != 1 {print $1}' | LC_ALL=C sort | paste -sd, -; }
# shapes: assert a value's shape BEFORE it is masked or compared (ruling 7); a failed shape prints SHAPE-FAIL into the capture
SH_ID64='^[0-9a-f]{64}$'; SH_UUID='^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'; SH_FP='^[0-9a-f]{4}$'
shp() { printf '%s' "$2" | /usr/bin/grep -Eq "$1" && echo ok || echo SHAPE-FAIL; }
# rrun NAME LABEL ROW ENV [-D…] — one ReuseIT run (harness/ev10h: a PostgreSQL by digest, withReuse(true) unless -Dev10.withReuse=false, label
# c11.reuse=<RID>-LABEL, 127.0.0.1, Docker-picked port; it prints the rows it found, then writes ROW) with TESTCONTAINERS_REUSE_ENABLE=true
# (ENV=true) or UNSET (ENV=unset). After the run (>= 3 s): EVENTS by the label (S11.27), the TC lines counted, the id read off the run's own print.
# Sets RC ID ROWS DB EVT CR RU WA PRES TCP.
rrun() { local n=$1 lab=$2 row=$3 env=$4; shift 4
  if [ "$env" = true ]; then export TESTCONTAINERS_REUSE_ENABLE=true; else unset TESTCONTAINERS_REUSE_ENABLE; fi
  m10 h "$n" -pl tiffinbox-web -am test-compile surefire:test@container-tests -Dtest=ReuseIT -Dsurefire.failIfNoSpecifiedTests=false \
    -Dev10.label="$RID-$lab" -Dev10.run="$row" "$@"; RC=$?; unset TESTCONTAINERS_REUSE_ENABLE
  settle "$n"; local log="$P/logs/$n.log"
  ID=$(/usr/bin/grep -m1 -E '^EV10 id ' "$log" | awk '{print $3}'); ROWS=$(/usr/bin/grep -m1 -oE 'rows before this run = \[[^]]*\]' "$log" | sed 's/.*= //')
  DB=$(/usr/bin/grep -m1 -oE '^EV10 database: [A-Za-z]+' "$log" | sed 's/.*: //'); EVT=$(evc "$n" "c11.reuse=$RID-$lab")
  CR=$(/usr/bin/grep -c 'Creating container for image' "$log"); RU=$(/usr/bin/grep -c 'Reusing existing container (' "$log")
  WA=$(/usr/bin/grep -c ' -- Reuse was requested but the environment does not support the reuse of containers$' "$log")
  PRES=$($DK ps -aq --filter "label=c11.reuse=$RID-$lab" | wc -l | tr -d ' ')
  TCP="before $(/usr/bin/grep -m1 '^TCPROPS before' "$log" | awk '{print $3}'), after $(/usr/bin/grep -m1 '^TCPROPS after' "$log" | awk '{print $3}')"; }
rline() { echo "$1 maven exit $RC · Downloading from $(dls "$1") · image pulls $(pulls "$1") · ~/.testcontainers.properties $TCP · the run's database: ${DB:-none} · id shape $(shp "$SH_ID64" "$ID") · rows found before the run ${ROWS:-none} · TC lines: 'Creating container for image' $CR, 'Reusing existing container (' $RU, the reuse warning $WA"
  echo "$1 EVENTS label=c11.reuse=<rid>-$2: $EVT · present by the label after the run: $PRES"; }
