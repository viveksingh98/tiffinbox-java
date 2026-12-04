# exercise/solution/exchange.sh — the code is good for ONE request, inside the realm's 60 s code lifespan: send the verifier on the first.
exchange() {
  send --data-urlencode "code_verifier@$VERF"
}
