# exercise/exchange.sh — the BROKEN exchange (the exercise as handed out). check.sh calls `exchange` with a fresh code on $CODEF and
# its verifier on $VERF; `send [curl args]` is one token request on that code.
# First a request without the verifier, then the genuine one on the same code.
exchange() {
  send
  send --data-urlencode "code_verifier@$VERF"
}
