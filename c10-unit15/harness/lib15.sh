# lib15.sh — sourced by ../receipts.sh (Course 10 unit 15). Functions only; bash 3.2-compatible.
# Captures: each capture's body goes to $H/out/NAME, is checked by chk15.py, then published as ../.r-NAME.out (md5-compared with
# receipts.md5); ../.r-NAME.run = the same body under its run header (date -u, this shell, the sha256 prefix of the run's SP certificate —
# a per-run value's hash, never the value), so three runs are distinguishable while the bodies are md5-equal (S10.65).
CAPS="repo tests sp plants exercise nopin"
mask() { sed -e "s#$U#<unit>#g" -e "s#$H#<harness>#g" -e "s#$M2#<m2>#g" -e 's/Using generated security password: [^ ]*/Using generated security password: <masked>/'; }
mvn_off() {  # $1 dir, $2 log, rest = goals/flags — OFFLINE, empty settings, this unit's local repository
  local d=$1 log=$2; shift 2
  printf '<settings/>\n' > "$H/settings-empty.xml"
  ( cd "$d" && env -i HOME="$H/home" PATH="$PATH" JAVA_HOME="$JAVA_HOME" U15_SECRETS="${U15_SECRETS:-}" SP_SECRETS="${SP_SECRETS:-}" \
      U15_CAPTURE="${U15_CAPTURE:-}" perl -e 'alarm 900; exec @ARGV' mvn -B -o -s "$H/settings-empty.xml" "-Dmaven.repo.local=$M2" \
      -Duser.language=en "$@" ) > "$log" 2>&1
}
RUNRX='^/bin/(ba)?sh (\./|.*/)(receipt[s]|run[r]ec)[.]sh'
mine() { local q=$1 n=0; while [ -n "$q" ] && [ "$q" != 1 ] && [ $n -lt 8 ]; do [ "$q" = "$$" ] && return 0; q=$(ps -o ppid= -p $q 2>/dev/null | tr -d ' '); n=$((n+1)); done; return 1; }
guard() { local hit="" p a cn ls
  echo "/bin/bash ./receipts.sh" | $G -qE "$RUNRX" && ! echo "vim receipts.sh" | $G -qE "$RUNRX" || { echo "  the runner check's self-test failed"; return 1; }
  for p in $(pgrep -f "$RUNRX" 2>/dev/null); do mine $p && continue; a=$(ps -o args= -p $p 2>/dev/null); [ -n "$a" ] && hit="$hit runner[$a]"; done
  cn=$(dk ps --format '{{.Names}}' 2>/dev/null | $G -E '^(c9u|c10)' || true); [ -n "$cn" ] && hit="$hit containers[$cn]"
  ls=$(lsof -nP -iTCP -sTCP:LISTEN 2>/dev/null | awk 'NR>1{n=split($9,a,":"); print a[n]}' | sort -un | awk '$1>=20400&&$1<=21999' | paste -sd, -)
  [ -n "$ls" ] && hit="$hit listeners[$ls]"
  [ -z "$hit" ] && { echo "  guard: clean (runner check self-tested; runners 0, c9u*/c10* containers 0, listeners 20400-21999 0)"; return 0; }
  echo "  guard: HIT$hit"; return 1; }
put() {  # put NAME — check, then publish the body and its run copy
  local n=$1
  python3 -I -B harness/chk15.py check "$n" "$H/out/$n" > "$H/chk-$n.txt" 2>&1; local rc=$?
  sed 's/^/  /' "$H/chk-$n.txt" | tail -3
  [ $rc = 0 ] || { echo "*** chk15 $n FAILED"; cat "$H/chk-$n.txt"; CHKFAIL=1; }
  cp "$H/out/$n" ".r-$n.out"
  { echo "== $n · run $(date -u +%FT%TZ) · ${BASH_VERSION:+bash $BASH_VERSION}${ZSH_VERSION:+zsh $ZSH_VERSION} · run value: sha256(SP certificate) ${RUNHASH:-none}…"; cat "$H/out/$n"; } > ".r-$n.run"
  echo "  capture $n: $(grep -c . "$H/out/$n") lines · md5 $(md5 -q ".r-$n.out")"
}
anchor_check() {
  local D=$(cd "$U/.." && pwd)
  if git -C "$D" rev-parse --git-dir > /dev/null 2>&1 && [ -d "$D/c10-tiffinbox" ]; then
    echo "  anchor: HEAD:c10-tiffinbox $(git -C "$D" rev-parse HEAD:c10-tiffinbox | cut -c1-12)… · HEAD:c10-unit14/after $(git -C "$D" rev-parse HEAD:c10-unit14/after | cut -c1-12)… · working tree changes under c10-tiffinbox: $(git -C "$D" status --short -- c10-tiffinbox | wc -l | tr -d ' ') · git grep -i 'opensaml|saml2' -- c10-tiffinbox: $(git -C "$D" grep -i -E 'opensaml|saml2' -- c10-tiffinbox | wc -l | tr -d ' ') lines (control, the same grep on c10-unit15/saml-sp: $(cd "$D" && $G -rliE 'opensaml|saml2' c10-unit15/saml-sp/pom.xml c10-unit15/saml-sp/src | wc -l | tr -d ' ') files)"
  else echo "  anchor: not a checkout of the repository (a sealed copy) — the anchor check runs in the repository's runs"; fi
}
secrets_up() {
  export U15_SECRETS="$H/run/secrets" SP_SECRETS="$H/run/secrets/sp"
  rm -rf "$H/run"; mkdir -p "$SP_SECRETS" "$H/out" "$H/home"; chmod 700 "$H/run" "$U15_SECRETS" "$SP_SECRETS"
  ( umask 077; openssl req -x509 -newkey rsa:3072 -nodes -days 2 -subj /CN=c10u15-sp -keyout "$SP_SECRETS/sp-key.pem" -out "$SP_SECRETS/sp-cert.pem" 2> /dev/null ) || die "openssl"
  RUNHASH=$(shasum -a 256 "$SP_SECRETS/sp-cert.pem" | cut -c1-12)
  echo "  SP key pair: RSA $(openssl x509 -in "$SP_SECRETS/sp-cert.pem" -noout -text | $G -o 'Public-Key: ([0-9]* bit)' | $G -o '[0-9]*') bit, generated now (600, never committed) · sha256(cert) ${RUNHASH}…"
  bash harness/kc15.sh start || die "keycloak"
}
capture_repo_and_tests() {
  local o="$H/out" L="$H/verify.log"
  export U15_CAPTURE="$H/it-lines.txt"; : > "$U15_CAPTURE"
  mvn_off "$U/saml-sp" "$L" clean verify dependency:tree -Dincludes=org.opensaml dependency:build-classpath "-Dmdep.outputFile=$H/cp.txt"
  local rc=$?
  { echo "offline build of saml-sp (mvn -o, empty settings, local repository = a cp -c clone of m2-seed-c10-s2b): exit $rc · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$L" | head -1)"
    grep -o 'Loaded [0-9]* groupId for remote repository [a-z-]*' "$L" | head -1
    grep -o 'Loaded [0-9]* trusted checksums from .*' "$L" | head -1 | mask
    echo "downloads (\"Downloading from\" lines): $(grep -c 'Downloading from' "$L") · lines naming OpenSAML 5.2.3: $(grep -c 'opensaml.*5\.2\.3' "$L")"
    echo "dependency tree, OpenSAML nodes: $(grep -E '(\+-|\\-) org\.opensaml:' "$L" | wc -l | tr -d ' ') · their versions: $(grep -E '(\+-|\\-) org\.opensaml:' "$L" | $G -oE ':[0-9.]+:(compile|runtime|test)' | cut -d: -f2 | sort -u | tr '\n' ' ')"
    echo "class path: OpenSAML jars $(tr ':' '\n' < "$H/cp.txt" | $G -c '/org/opensaml/') (all 5.3.0: $(tr ':' '\n' < "$H/cp.txt" | $G '/org/opensaml/' | $G -vc '/5\.3\.0/') not) · net.shibboleth jars $(tr ':' '\n' < "$H/cp.txt" | $G -c '/net/shibboleth/') · spring-security-saml2-service-provider $(tr ':' '\n' < "$H/cp.txt" | $G -oE 'spring-security-saml2-service-provider-[0-9.]+\.jar' | $G -oE '[0-9]+\.[0-9]+\.[0-9]+') · tomcat-embed-core $(tr ':' '\n' < "$H/cp.txt" | $G -oE 'tomcat-embed-core-[0-9.]+\.jar' | $G -oE '[0-9]+\.[0-9]+\.[0-9]+')"
    echo "pin check (harness/pincount.sh over the local repository vs saml-sp/.mvn/checksums): $(bash harness/pincount.sh "$M2" saml-sp/.mvn/checksums/checksums.sha256 | tr '\n' ' ' | sed 's/ *$//')"
  } > "$o/repo"
  { echo "the harness's tests (failsafe, mvn verify; they need the identity provider running): $(grep -E '^\[(INFO|ERROR|WARNING)\] Tests run: [0-9]+, Failures' "$L" | tail -1 | sed -E 's/^\[[A-Z]+\] //')"
    for f in "$U"/saml-sp/target/failsafe-reports/TEST-*.xml; do
      python3 -I -B harness/chk15.py junit "$f"
    done
    sed -e 's/issuedAt=[0-9T:.Z-][0-9T:.Z-]*/issuedAt=<instant>/g' "$U15_CAPTURE" | mask
  } > "$o/tests"
  unset U15_CAPTURE
  put repo; put tests
}
capture_sp() {
  local o="$H/out/sp" L="$H/sp.log" O="$H/run/secrets/chrome" PR="$H/run/chrome-profile"
  mkdir -p "$O" "$PR"; chmod 700 "$O" "$PR"
  ( cd "$H/run" && exec env -i HOME="$H/home" PATH="$PATH" SP_SECRETS="$SP_SECRETS" "$JAVA_HOME/bin/java" -jar "$U/saml-sp/target/saml-sp-1.jar" ) > "$L" 2>&1 &
  SPPID=$!
  local i=0; while [ $i -lt 120 ] && ! grep -q 'Started SpApplication' "$L"; do sleep 0.5; i=$((i+1)); done
  { echo "the SP from its jar (java -jar saml-sp-1.jar, env -i): started $(grep -c 'Started SpApplication' "$L") · listening 127.0.0.1:21540 $(lsof -nP -iTCP:21540 -sTCP:LISTEN | awk 'NR>1{print $9}' | sort -u | tr '\n' ' ')"
    echo "start-up: $(grep -oE 'Apache Tomcat/[0-9.]+' "$L" | head -1) · WARN lines $(grep -c ' WARN ' "$L") · generated-password lines $(grep -c 'generated security password' "$L")"
    grep ' WARN ' "$L" | sed -E 's/^[0-9T:.+-]+ +WARN [0-9]+ --- (\[[^]]*\] *)+//; s/ +: /: /' | cut -c1-300 | sed 's/^/  WARN: /'
  } > "$o"
  local CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  "$CH" --headless=new --user-data-dir="$PR" --no-first-run --no-default-browser-check --disable-background-networking --disable-component-update \
    --disable-sync --disable-extensions --metrics-recording-only --disable-default-apps \
    --host-resolver-rules="MAP * ~NOTFOUND, EXCLUDE 127.0.0.1" --proxy-server="http://127.0.0.1:21549" --proxy-bypass-list="127.0.0.1" \
    --remote-debugging-address=127.0.0.1 --remote-debugging-port=21547 --log-net-log="$O/netlog.json" --net-log-capture-mode=Default about:blank > "$H/run/chrome.err" 2>&1 &
  CHPID=$!
  i=0; while [ $i -lt 40 ] && ! curl -s -o /dev/null http://127.0.0.1:21547/json/version; do sleep 0.25; i=$((i+1)); done
  { echo "sealed Chrome (fresh profile; resolver MAP * ~NOTFOUND EXCLUDE 127.0.0.1; proxy 127.0.0.1:21549, never bound; DevTools 127.0.0.1:21547):"
    perl -e 'alarm 90; exec @ARGV' "$JAVA_HOME/bin/java" harness/ChromeWalk.java 21547 "$U15_SECRETS/kc/asha-pw" 2>&1 | sed 's/^/  /'
  } >> "$o"
  kill $CHPID 2>/dev/null; wait $CHPID 2>/dev/null; CHPID=""; sleep 0.5
  python3 -I -B harness/netlog15.py "$O/netlog.json" | sed 's/^/  /' >> "$o"
  kill $SPPID 2>/dev/null; wait $SPPID 2>/dev/null; SPPID=""
  echo "the SP stopped (SIGTERM); listening on 21540 afterwards: $(lsof -nP -iTCP:21540 -sTCP:LISTEN | awk 'NR>1' | wc -l | tr -d ' ')" >> "$o"
  put sp
}
capture_plants() {
  local o="$H/out/plants"
  # P1: the two override lines removed — the offline build must fail, asking for OpenSAML 5.2.3 (not in the seed: the 5.2.3 files never verified)
  rm -rf "$H/p1"; mkdir -p "$H/p1"; cp -R saml-sp/pom.xml saml-sp/src saml-sp/.mvn "$H/p1/"
  python3 -I -c "import re,sys; p=sys.argv[1]; t=open(p).read(); u=re.sub(r'\s*<dependencyManagement>.*?</dependencyManagement>','',t,flags=re.S); assert u!=t; open(p,'w').write(u)" "$H/p1/pom.xml"
  mvn_off "$H/p1" "$H/p1.log" -DskipTests package; local r1=$?
  # P3: the learner's basedir written RELATIVE (.mvn/...) — no "Loaded" line, the build succeeds: the pins are silently not loaded
  rm -rf "$H/p3"; mkdir -p "$H/p3"; cp -R saml-sp/pom.xml saml-sp/src saml-sp/.mvn "$H/p3/"
  sed -i '' 's#${session.rootDirectory}/##' "$H/p3/.mvn/maven.config"
  mvn_off "$H/p3" "$H/p3.log" -DskipTests package; local r3=$?
  # P2: one pin removed from a copy of the checksums file — the pin check must fail and name the file
  sed '1d' saml-sp/.mvn/checksums/checksums.sha256 > "$H/pins-minus-one.sha256"
  # P4: the remedy switched on for EVERY test (a system property the tests do not set) — the tests that expect the default must go red
  export U15_CAPTURE="$H/p4-lines.txt"; : > "$U15_CAPTURE"
  mvn_off "$U/saml-sp" "$H/p4.log" verify -Dit.test=SamlSpIT "-DargLine=-Dsp.require-in-response-to=true"; local r4=$?
  unset U15_CAPTURE
  { echo "P1 the two override lines removed (offline): exit $r1 · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$H/p1.log" | head -1) · lines naming opensaml 5.2.3: $(grep -c 'opensaml[^ ]*:5\.2\.3' "$H/p1.log") · first: $(grep -oE "org\.opensaml:opensaml-[a-z-]+:(jar|pom):5\.2\.3" "$H/p1.log" | head -1)"
    echo "P2 one pin removed (line 1 of 37): $(bash harness/pincount.sh "$M2" "$H/pins-minus-one.sha256" | tr '\n' ' ' | sed 's/ *$//')"
    echo "P3 a relative basedir in maven.config (offline): exit $r3 · $(grep -oE 'BUILD (SUCCESS|FAILURE)' "$H/p3.log" | head -1) · \"Loaded … groupId\" lines $(grep -c 'Loaded [0-9]* groupId' "$H/p3.log") · \"Loaded … trusted checksums\" lines $(grep -c 'Loaded [0-9]* trusted checksums' "$H/p3.log")"
    echo "P4 the remedy on for SamlSpIT (-Dsp.require-in-response-to=true): exit $r4 · $(grep -E 'Tests run: [0-9]+, Failures' "$H/p4.log" | tail -1 | sed -E 's/^\[[A-Z]+\] //') · red: $(grep -oE 'SamlSpIT\.[a-z]_[A-Za-z]+' "$H/p4.log" | sort -u | tr '\n' ' ')"
    echo "downloads (\"Downloading from\" lines) in the P1 / P3 / P4 offline builds: $(cat "$H/p1.log" "$H/p3.log" "$H/p4.log" | grep -c 'Downloading from')"
    echo "control: the same build with the shipped pom, basedir and pins is the 'repo' capture (exit 0, Loaded 37, pincount PASS)"
  } | mask > "$o"
  put plants
}
capture_exercise() {
  local o="$H/out/exercise"; mkdir -p "$H/out"
  export M2_SEED="$M2" EX_WORK="$H/ex"
  { echo "exercise: \"$(sed -n 's/^> //p' exercise/README.md | head -1)\""
    for c in "" exercise/solution exercise/refused/origin-aware exercise/refused/fail-if-missing exercise/refused/relative-basedir; do
      echo "-- bash: exercise/check.sh ${c:-(the shipped, broken project)}"
      /bin/bash exercise/check.sh $c; echo "  exit $?"
    done
    for c in "" exercise/solution; do
      echo "-- zsh -f: exercise/check.sh ${c:-(the shipped, broken project)}"
      zsh -f -c "cd '$U' && ./exercise/check.sh $c"; echo "  exit $?"
    done
  } 2>&1 | mask > "$o"
  [ "$MODE" = exercise ] || put exercise
}
capture_nopin() {
  export M2_SEED="$M2"
  { echo "an OpenSAML version with NO pin, online against loopback stand-ins (127.0.0.1:21548; the real host is never contacted):"
    bash harness/nopin15.sh "$H/nopin"
  } 2>&1 | mask > "$H/out/nopin"
  put nopin
}
scan_all() {
  local lst="$H/scan-dirs"; rm -rf "$lst"; mkdir -p "$lst/unit"
  # the scanner itself (harness/scan15.py, the filed tool's copy) holds its own plant texts and is not scanned — its md5 is printed
  ( cd "$U" && find . -path ./.harness -prune -o -path ./.m2-demo -prune -o -path ./saml-sp/target -prune -o -path ./harness/scan15.py -prune -o -type f -print | while read f; do mkdir -p "$lst/unit/$(dirname "$f")"; cp "$f" "$lst/unit/$f"; done )
  python3 -I -B harness/scan15.py "$BUILDERS/secrets10v4.py" "$U15_SECRETS" "$lst/unit" > "$H/scan.txt" 2>&1
  local hits=$(grep -o 'files with a hit: [0-9]*' "$H/scan.txt" | $G -oE '[0-9]+$') plants=$(grep -c '^PLANT .*: HIT' "$H/scan.txt") nplants=$(grep -c '^PLANT ' "$H/scan.txt")
  echo "  secrets scan (scan15: gate v4 + this run's values + base64 shapes) over $(grep -o 'files scanned: [0-9]*' "$H/scan.txt" | $G -oE '[0-9]+$') files (the unit's files + this run's captures): $(head -1 "$H/scan.txt" | sed 's/(never printed)//') · files with a hit: ${hits:-?} · plants $plants / $nplants HIT"
  # ONE named near miss is allowed, read in its line: kc15.sh's env-file TEMPLATE line (a printf format string, no value)
  local NEAR="HIT unit/harness/kc15.sh: run values 0; v4 ['admin-password']; base64>=200 runs 0"
  local other=$(grep '^HIT' "$H/scan.txt" | grep -vxF "$NEAR" | wc -l | tr -d ' ')
  grep '^HIT' "$H/scan.txt" | sed 's/^/    /'
  echo "    named near miss (kc15.sh's env-file template line, read: $(grep -c 'BOOTSTRAP_ADMIN_PASS[A-Z]*=%s' harness/kc15.sh) line, a format string): $(grep -cxF "$NEAR" "$H/scan.txt") · other hits: $other · scan15.py md5 $(md5 -q harness/scan15.py)"
  [ "$other" = 0 ] && [ "$plants" = "$nplants" ] && [ "$nplants" -ge 7 ]
}
finish() {
  local tree n md
  tree=$(python3 -I -B harness/chk15.py tree "$U")
  if [ "$1" = publish ]; then
    { echo "saml-sp-tree $tree"; for n in $CAPS; do echo "$n $(md5 -q ".r-$n.out")"; done; } > receipts.md5
    echo "  receipts.md5 written:"; sed 's/^/    /' receipts.md5
  fi
  local bad=0
  [ "$(grep '^saml-sp-tree ' receipts.md5 | cut -d' ' -f2-)" = "$tree" ] || { echo "  saml-sp-tree: $tree ≠ receipts.md5"; bad=1; }
  for n in $CAPS; do md=$(md5 -q ".r-$n.out"); if grep -q "^$n $md$" receipts.md5; then echo "  $n: equal ($md)"; else echo "  $n: DIFFERS ($md vs $(grep "^$n " receipts.md5 | cut -d' ' -f2))"; bad=1; fi; done
  [ "${CHKFAIL:-0}" = 0 ] || bad=1
  [ $bad = 0 ] && echo "RESULT: every capture equal to receipts.md5, every check green" || { echo "RESULT: NOT EQUAL / a check failed"; exit 1; }
}
