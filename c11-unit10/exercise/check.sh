#!/bin/bash
# exercise/check.sh DIR NAME — X1, run by receipts.sh (needs P H RID). DIR holds run.env (RUN1_ENV / RUN2_ENV = true | unset, WITH_REUSE =
# true | false, FIXED_NAME = yes | no; read by grep, never sourced). Two ReuseIT runs on this answer's OWN label c11.reuse=<RID>-x-NAME: run 1
# writes row x1, run 2 writes x2. The check reads THREE things off run 2 and never the exit alone: Docker's EVENTS by the label in run 2's own
# window (create 0), the id equal to run 1's (compared, never printed), and run 1's row read ([x1]). SOLVED only if all three hold; the shipped
# exercise and every near miss must read NOT SOLVED. After the verdict this answer's containers are removed by ITS label only; the foreign set
# (containers without a label of this run, by label - never by name) is read before and after and must be equal.
set -u; . "$H/lib10.sh"; E=$1; A=$2
rv() { /usr/bin/grep -m1 "^$1=" "$E/run.env" | cut -d= -f2; }
e1=$(rv RUN1_ENV); e2=$(rv RUN2_ENV); wr=$(rv WITH_REUSE); fx=$(rv FIXED_NAME)
xo=""; [ "$wr" = false ] && xo="$xo -Dev10.withReuse=false"; [ "$fx" = yes ] && xo="$xo -Dev10.name=$RID-xname-$A"
F0=$(foreign); V0=$(vols)
echo "$A: run.env - run 1 env $e1 · run 2 env $e2 · withReuse $wr · fixed name $fx"
rrun X-$A-1 x-$A x1 "$e1" $xo; I1=$ID; echo "$A run 1: maven exit $RC · ~/.testcontainers.properties $TCP · the run's database ${DB:-none} · rows found ${ROWS:-none} · reuse warning $WA · EVENTS by label: $EVT"
rrun X-$A-2 x-$A x2 "$e2" $xo
c=$(echo "$EVT" | sed -nE 's/^create=([0-9]+) .*/\1/p'); eq=no; [ -n "$ID" ] && [ "$ID" = "$I1" ] && eq=yes; rd=no; [ "$ROWS" = "[x1]" ] && rd=yes
echo "$A run 2: maven exit $RC · ~/.testcontainers.properties $TCP · the run's database ${DB:-none} · reuse warning $WA · 'Reusing existing container (' $RU · EVENTS by label in run 2's window: $EVT"
v="SOLVED"; [ "$EVT" = EVENTS-VOID ] || [ -z "$c" ] && v="VOID (no EVENTS line)"
[ "$v" = SOLVED ] && { why=""; [ "$c" != 0 ] && why="$why create $c, not 0;"; [ $eq = no ] && why="$why the id differs from run 1's;"; [ $rd = no ] && why="$why run 1's row not read (${ROWS:-none});"; [ -n "$why" ] && v="NOT SOLVED ($(echo "$why" | sed 's/;$//; s/^ //'))"; }
echo "$A: run 2 create $c · id = run 1's: $eq · run 1's row read: $rd -> $v"
n=$($DK ps -aq --filter "label=c11.reuse=$RID-x-$A" | wc -l | tr -d ' '); [ "$n" != 0 ] && $DK rm -fv $($DK ps -aq --filter "label=c11.reuse=$RID-x-$A") > /dev/null
echo "$A cleanup: docker rm -fv by label=c11.reuse=<rid>-x-$A removed $n · left $($DK ps -aq --filter "label=c11.reuse=$RID-x-$A" | wc -l | tr -d ' ') · foreign set before = after: $([ "$F0" = "$(foreign)" ] && echo yes || echo no) · volumes after = before: $([ "$V0" = "$(vols)" ] && echo yes || echo no)"
