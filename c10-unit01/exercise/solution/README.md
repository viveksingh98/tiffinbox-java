# Unit 01 · the exercise's solution

`tree` → `../../../c10-unit02/after`: unit 02's anchor change (`spring-boot-starter-security` in `tiffinbox-web/pom.xml`, +4 lines, with
its test starter and the tests' signed-in client). With it the anonymous `GET /customers/feed` is answered `302` to
`http://127.0.0.1:<port>/login` and no event reaches the subscriber, while a signed-in terminal still adds the customer (`201`).
The receipt builds it into `.harness/x/u02after` and runs `../check.sh` on it (`.r-exercise.out`, "solution").
