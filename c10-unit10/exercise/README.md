# Unit 10 · exercise

A Basic POST answers 403. Make it pass without weakening anything.

As shipped it is broken: `post.sh` sends Asha's credential with HTTP Basic and no CSRF token, and TiffinBox (unit 09's tree, CSRF on
since unit 02) answers **403** (the receipts' `csrf` and `exercise` captures). Basic does not exempt a write from CSRF: a browser resends
a Basic credential by itself, exactly as it resends a cookie (S10.22). The solution (`solution/post.sh`) is the CSRF client: `GET /login`
with a cookie jar (600) gives the session and its token, a reader puts the hidden `_csrf` field into a 600 header file, and the Basic
POST sends the jar's cookie and the token as `X-CSRF-TOKEN` → **201**, and Kiran is stored.

Check it (from `c10-unit10/`, after `./receipts.sh` has built `.harness/x/after`, unit 09's tree):

    bash exercise/check.sh .harness/x/after 21498 .harness/run/ex exercise    # broken: FAIL, the POST answers 403
    bash exercise/check.sh .harness/x/after 21498 .harness/run/ex solution    # the solution: PASS, 201, Kiran stored (200)
    bash exercise/check.sh .harness/x/after 21498 .harness/run/ex refused     # refused by name: CSRF switched off

`check.sh` first reads every file in the variant's folder: a `csrf(...disable...)` line or an `ignoringRequestMatchers` line FAILS the
check by name before anything starts (S10.34, S10.35) — that makes the 403 go away by removing the protection. The refused variant
(`refused/`) is the shipped `post.sh` beside a `TiffinBoxSecurity.java` with `.csrf(c -> c.disable())`. Otherwise the check starts
TiffinBox on 127.0.0.1:21498 (your `TiffinBoxSecurity.java`, if any, first on the class path) with the shutdown token, Asha's and Ravi's
passwords and the remember-me key generated into the config tree (600 files), runs your `post.sh`, and asks `GET /api/v1/customers/Kiran`.
It passes only when no CSRF-disabling line **and** the POST answers 201 **and** Kiran is then stored (200).
