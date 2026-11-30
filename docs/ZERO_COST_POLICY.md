# Zero-cost policy

Maximum approved spend: **EUR 0.00/month**.

Allowed:
- Public GitHub repository with generic, sanitized source and tests.
- Standard GitHub-hosted Windows runners for public repositories.
- Manual workflow dispatch only; Windows Server 2022 standard runner only.

Prohibited:
- Azure subscriptions/resources, paid services, larger runners, self-hosted runners on user or production machines.
- Secrets, real hostnames, IP plans, logs, configuration exports, diagnostic reports or incident evidence in this public repository.
- Production connectivity or changes.

The workflow has a public-repository guard, explicit manual confirmation, read-only repository permission, pinned checkout action, 10-minute timeout, concurrency limit 1, no secrets and no artifact upload. Re-check official GitHub billing terms before changing runner type or triggers.

References:
- https://docs.github.com/en/actions/concepts/billing-and-usage
- https://docs.github.com/en/billing/concepts/product-billing/github-actions
