# exercise/refused/exchange.sh — the WRONG solution, refused by name: "retrying the same code with the right verifier". The first request
# (no verifier) has already spent the code; every retry on it answers "Code not valid".
exchange() {
  send
  send --data-urlencode "code_verifier@$VERF"
  send --data-urlencode "code_verifier@$VERF"
}
