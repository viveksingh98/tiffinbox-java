# Unit 01 · exercise

Your turn: an anonymous terminal subscribes to the feed while another adds a customer. Lock the feed so the subscriber gets no event.

As shipped it is broken: the tree is the set-up tree (`../before`, Course 10 before any security), and the anonymous subscriber receives
`event:customer-added` with Wasim in it. The solution is unit 02's tree (`solution/tree` → `../../../c10-unit02/after`: the security
starter): the anonymous subscriber's `GET /customers/feed` is answered `302` to `/login` and no event reaches it, while the customer is
still added — by a terminal that signs in (Boot's user, the session's CSRF token).

Check it (from `c10-unit01/`, after `./receipts.sh` has built `.harness/x/setup` and `.harness/x/u02after`):

    bash exercise/check.sh .harness/x/setup    21408 .harness/run/ex          # broken: FAIL, Wasim delivered
    bash exercise/check.sh .harness/x/u02after 21408 .harness/run/ex          # the solution: PASS
    bash exercise/check.sh .harness/x/u02after 21408 .harness/run/ex anon     # refused: the writer locked out too

`check.sh` starts the tree's TiffinBox itself on 127.0.0.1:21408, subscribes anonymously (6 s), and 1.5 s later adds Wasim — signed in only
when the tree prints Boot's generated-password line. It passes only when the write landed (`201`) AND the subscriber got no event (and was
not answered `200`). The refused variant (`refused/README.md`) is the plausible wrong proof: lock everything, keep the second terminal
anonymous, see no event — its write was refused (`401`), so the missing event proves nothing, and the check says so by name.
