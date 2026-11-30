# Unit 02 · solution

    kill -TERM "$2"

Send SIGTERM to the JVM's own pid. The starter put CSRF in front of every write, so the token alone is refused before TiffinBox's shutdown
handler runs; SIGTERM never goes through HTTP. Boot runs its graceful shutdown on it — `Commencing graceful shutdown`, then `Graceful
shutdown complete` — and the JVM exits with status 143 (128 + 15, the signal's number). `check.sh` reads all three.

The wrong solutions `check.sh` refuses by name (`refused/`): `kill -9` (exit 137, no graceful line: the JVM is killed, not stopped), and
the token with Boot's user and password but no CSRF token (still `401`, still running — a credential is not the CSRF token).
