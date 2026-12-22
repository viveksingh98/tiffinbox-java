#!/usr/bin/env python3
"""day26.py --record FILE | --check FILE - Course 11 unit 26 (EV26 2026-12-22, RULING 105 (1)): the two counts that move every day, read once and DATED: how many
lessons of this course carry a video id in upload_state_java11.json, and how many have a built recording (recordings/NN/*.mp4). They are recorded, not
re-derived, because the receipt is hashed and a daily count is not a property of the course. --check re-reads the state: every lesson the record calls
live must still carry its id (a yes / no; the count of today is not printed). No id is printed."""
import datetime, glob, json, os, re, sys
T = os.environ.get("T11", os.path.expanduser("~/Desktop/PromptVidya-Automation")); C = os.environ["TRACK"] + "/testing-spring-apps"
st = json.load(open(T + "/upload_state_java11.json")); live = sorted(k for k, v in st.items() if re.fullmatch(r"\d\d", k) and v.get("video_id"))
if sys.argv[1] == "--record":
    built = sorted(d for d in os.listdir(C + "/recordings") if re.fullmatch(r"\d\d", d) and glob.glob(glob.escape(f"{C}/recordings/{d}") + "/*.mp4"))
    open(sys.argv[2], "w").write(f"# Course 11 on {datetime.datetime.now():%Y-%m-%d %H:%M}, read by harness/day26.py --record\nlive {len(live)}: {' '.join(live)}\nbuilt {len(built)}: {' '.join(built)}\nbuilt and not live {len(set(built) - set(live))}: {' '.join(sorted(set(built) - set(live)))}\n")
rec = open(sys.argv[2]).read(); print(rec, end="")
was = re.search(r"^live \d+: (.*)$", rec, re.M).group(1).split()
print(f"every lesson this record calls live still carries its video id: {'yes' if set(was) <= set(live) else 'no'}")
