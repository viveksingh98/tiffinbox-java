# Solution — Course 10 unit 44

`solution.line`: the same awk, its input pinned — `<(git -C .. show 31a9744:README.md)` in place of `../README.md`. The pin ignores the working
tree, so both trees give the slice Course 9 measured.

Refused by name: `wrong-course10-stop.line` — the stop `^Videos publish` replaced by `^## Course 10`. On the edited README the Course 10 section
starts right after Course 9's, so the slice is the pinned eight lines; on the README Course 9 measured there is no Course 10 heading, the awk runs
on to its own end, and the slice is longer. The check runs both trees, so it sees it.
