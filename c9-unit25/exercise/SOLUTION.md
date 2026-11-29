# Unit 25's exercise - the solution

The route has always required the header: `IdempotencyKeyFilter` refuses a pause without it. The contract never named it, so the client
generated from the contract had no parameter for it. Name it on the pause route, with the filter's own constant as its name, then
regenerate the committed contract from the document the tree serves, and rebuild the client: `add1` now takes the key.

The annotation, on `add` in `tiffinbox-web/src/main/java/com/tiffinbox/web/CustomerPauses.java`, just above
`@PostMapping("/api/v1/customers/{name}/pauses")` (as `../after/` carries it, with its two imports):

```java
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.enums.ParameterIn;
    @Parameter(in = ParameterIn.HEADER, name = IdempotencyKeyFilter.HEADER, required = true, description = "One RFC 9651 String, quoted: 1 to 255 characters from A-Z, a-z, 0-9 and - . _ ~ between double quotes, with no parameters. The caller writes the quotes; the same key and the same request again replay the first answer.", schema = @Schema(type = "string"), example = "\"pause-for-meera-1\"")
```

Then regenerate: start the tree, read `GET /v3/api-docs`, remove `servers`, write it with `json.dump(indent=2, ensure_ascii=False)` and
a final newline over `tiffinbox-web/src/test/resources/openapi/tiffinbox.json`, and build again. The caller writes the quotes: the key is
one String between double quotes.

`sh apply.sh <your copy>` does exactly this; then `sh check.sh <your copy>`.

What it prints
```
(1) the regenerated add1(name, days, key) with one QUOTED key -> 201 · pause id 3 customer Meera days 1 · Location http://127.0.0.1:<port>/api/v1/customers/Meera/pauses/3
(2) the served document = the committed file (the recipe): yes
(3) the pause route's header parameters: Idempotency-Key required=True · operations naming Idempotency-Key: 1
PASS
```
