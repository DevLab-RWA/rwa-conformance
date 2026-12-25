# Security policy

## Reporting a vulnerability

Report vulnerabilities privately through GitHub: open the repository's **Security** tab and choose
**Report a vulnerability**. Do not open a public issue, pull request or discussion for a security
problem.

Include the version, the template or scenario, the contract, the result you got and the result you expected. You should
get a first response within a week. Fixes go into the next release; older releases do not get backported fixes.

## What counts as a vulnerability

- A security template passes on a contract with the flaw that the template claims to check.
- A table shows a result that the token did not give.
- `scripts/deps.sh` runs or downloads something other than the pinned commits.

A flaw in one of the samples belongs to its own project; report it there. The samples in `src/samples` are not for
production. The cases listed under Limitations in the README are known.
