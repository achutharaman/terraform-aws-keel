# Integration tests (Terratest)

Not yet implemented. The single Terratest suite lands with the `networking`
module, which is the only module whose behaviour genuinely needs a real apply
to verify (route table associations, NAT routing, flow log delivery) and whose
resources are all free-tier when NAT is disabled.

Everything else is covered by native `terraform test` under
`modules/<name>/tests/`, which runs against mocked providers at zero cost and
requires no AWS credentials.

See `docs/DECISIONS.md`, D-002.
