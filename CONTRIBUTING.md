# Contributing

Before opening a pull request, run:

```
make deps
make check
```

`make check` runs the tests, checks the templates against broken contracts, rebuilds the tables and fails if they differ
from the committed ones. Use Foundry 1.5.1, as CI does. Never edit the tables by hand.

A new sample needs a pinned commit in `scripts/deps.sh`, a license that allows this use, and an adapter. A step that the
standard does not have returns `Outcome.NotSupported` with a link to the text. Do not copy code of other projects into the
repository.

A new security template needs a contract in `test/broken` with the flaw that it finds. A fact in `security/incidents` needs
a link to its source.
