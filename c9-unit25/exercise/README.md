# Unit 25's exercise

**Your turn:** the generated client's pause call answers four hundred. Make the contract name its header, regenerate, and send one quoted key.

The broken state is the shipped one: a copy of `../before` (unit 24's tree). The pause route requires an `Idempotency-Key` header, the
contract does not name it, and so the generated `ApiApi.add1(name, days)` has no way to send it.

1. Copy the tree: `cp -R ../before /tmp/u25-ex` (any folder of your own), then `sh break.sh /tmp/u25-ex` - it edits nothing; it checks
   that the copy is the shipped state.
2. `sh check.sh /tmp/u25-ex` - it builds the copy offline (`MAVEN_REPO` = your repository; Maven's default settings), starts it on
   `PORT` (default 21148, H2 in memory) and makes one pause call through the generated client.
3. Change the contract, regenerate it from the document the tree serves, and run `check.sh` again until it prints `PASS`.

What it prints
```
(1) the generated add1(name, days) -> BadRequest status 400 Content-Type application/problem+json type tag:tiffinbox.example,2026:idempotency-key-missing
FAIL (1) the contract does not name the header
(2) the served document = the committed file (the recipe): yes
(3) the pause route's header parameters: none · operations naming Idempotency-Key: 0
FAIL (3) the contract must name Idempotency-Key, required, on the pause route only
```

The check reads the contract and the call; it runs no test (the copy's drift guard, `OpenApiSpecTest`, is not part of it). The solution
is in `SOLUTION.md`.
