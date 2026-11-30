# Unit 01 · the refused solution (S10.35)

The plausible wrong proof: add the starter, then run the same two anonymous terminals. The subscriber gets no event — but the second
terminal's write was refused too (`401`: no credential, no CSRF token), so no customer was added and there was no event to withhold.
`check.sh … anon` runs exactly that on unit 02's tree and refuses it by name: "terminal B's write did not land (401) - no event proves
nothing" (`.r-exercise.out`, "refused"). The lock must stop the subscriber, not the writer.
