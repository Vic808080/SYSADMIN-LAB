# Daybreak / Codex Security — study and evaluation plan

Date added: 2026-12-01
Status: PLANNED — source review started; no product installed, no repository scanned by Codex Security, no credentials configured.
Project: SYSADMIN-LAB
Budget constraint: EUR 0.00/month unless the owner explicitly approves a cost.

## 1. Purpose

Study OpenAI Daybreak and the related Codex Security workflows to determine which capabilities can safely strengthen SYSADMIN-LAB and the SYSTEM ADMINISTRATOR ASSISTANT.

The objective is not to enable offensive tooling. The initial focus is defensive: source-code security review, vulnerability validation, threat modeling, safe remediation, evidence collection, and human approval.

## 2. Source-derived architecture

OpenAI describes Daybreak as a cybersecurity effort combining cyber models, Codex Security, governed workflows, and ecosystem partnerships. Its stated objective is to help defenders find, validate, and remediate vulnerabilities before exploitation.

The published defensive workflow is broader than generating findings:
1. Discover plausible vulnerabilities in repository/code changes.
2. Validate reachability, reproduction, and impact.
3. Produce evidence and assess coverage/gaps.
4. Generate a focused remediation patch.
5. Run relevant tests.
6. Present reviewable changes for engineering/security approval.
7. Coordinate disclosure and maintainer review where relevant.

Daybreak model families described on the OpenAI pages:
- Daybreak Blue: defensive vulnerability discovery, validation, remediation, threat modeling, and security investigation.
- Daybreak Red: advanced authorized red teaming, penetration testing, exploit validation, and controlled security research. This is a separate, higher-risk capability and is not part of the initial implementation scope.

Codex Security is presented as the workflow/context layer: repository context, tools, validation, evidence, coverage, review, and remediation.

## 3. Study modules

### M1 — Product and capability boundaries
- [x] Daybreak purpose, architecture, Blue vs Red — reviewed from official pages.
- [ ] Trusted Access for Cyber: eligibility, authorization, safeguards and scope controls.
- [x] Distinguish public documentation, product availability, account entitlement and actual access — no account entitlement inferred or verified.
- [ ] Identify what is unavailable without an approved account or program access.

### M2 — Codex Security plugin
- [ ] Quickstart and standard repository scan.
- [x] Deep scan: scope, workers, subagents, duration and resource trade-offs — official documentation reviewed.
- [ ] Security workbench, findings triage and vulnerability reports.
- [ ] Review code changes/diffs separately from repository-wide scans.
- [ ] Fix findings and propose hardening.
- [ ] Export/track findings and interpret coverage.

### M3 — Codex Security CLI
- [x] Prerequisites and supported authentication modes — official CLI quickstart reviewed.
- [x] Safe dry-run behavior and private output directory — official CLI quickstart reviewed; dry-run NOT EXECUTED.
- [ ] Standard, path, diff, working-tree and deep scan modes.
- [x] JSON/SARIF, findings, coverage and scan manifest — official CLI quickstart reviewed.
- [ ] Knowledge-base context, scan prompts and cost limits.
- [ ] Pre-commit and CI integration options.
- [ ] Failure handling, reproducibility, artifact retention and supply-chain review.

Documented CLI prerequisites from the official quickstart:
- Node.js 22 (22.13.0 or later), 24, or 26.
- Python 3.10 or later for scans, bulk scans, exports, scan history and saved findings.
- Public npm package @openai/codex-security.
- Running scans still requires Codex Security access.
- Local sign-in can use ChatGPT account; headless use can use device authentication; CI examples use an API key.
- Depending on account and repository, full repository scans may require Trusted Access for Cyber.

### M4 — Threat modeling and vulnerability validation
- [x] Threat-model fields and repository guidance reviewed; actual SYSADMIN-LAB threat model NOT CREATED.
- [ ] Map assets, entry points, trust boundaries, sensitive data paths and abuse cases.
- [ ] Reproduce candidate findings only in isolated, authorized environments.
- [ ] Distinguish confirmed/reachable issues from hypotheses and proof gaps.
- [ ] Review severity, confidence, evidence and coverage completeness.

### M5 — Safe remediation and verification
- [ ] Generate minimal, targeted patches.
- [ ] Run focused unit/integration/regression tests.
- [ ] Compare before/after behavior.
- [ ] Keep changes reviewable and require human approval before merge.
- [ ] Define rollback and evidence requirements.

### M6 — Governed CI integration evaluation
- [ ] Evaluate advisory-only mode first.
- [ ] Review false positives, coverage, runtime and cost before setting failure thresholds.
- [x] Official CI example reviewed for least-privilege permissions, secret isolation and fork/PR trust boundaries.
- [ ] Store API credentials only in the CI secret store if separately approved; never commit or print them.
- [ ] Keep scan outputs private: reports may contain source excerpts and vulnerability details.
- [ ] Evaluate SARIF upload only after repository privacy and GitHub Security configuration are understood.
- [ ] Do not add a paid API key or enable scans that may incur cost without explicit owner approval.

### M7 — Authorized red-team boundary (theory only initially)
- [ ] Study Daybreak Red's intended use and safeguards.
- [ ] Define written authorization, target allowlist, time window, rate limits, rules of engagement and stop conditions.
- [ ] Separate vulnerability validation from exploitation.
- [ ] No testing of third-party or production targets without explicit authorization.
- [ ] No Red capability activation or penetration test in this plan.

## 4. SYSADMIN-LAB application candidates

After study and separate approval, assess:
1. Security diff review for every change touching authentication, authorization, input parsing, file access, secrets, network handling or privileged operations.
2. Repository standard scan as a periodic defensive review.
3. Deep scan for high-risk components after standard scan and scope confirmation.
4. Threat-model knowledge base for PowerShell, Linux collectors, CI workflows and future AD/DNS/DHCP modules.
5. Findings export into a private issue/report workflow.
6. Targeted remediation with Pester/Bash tests and explicit human review.

Initial pilot candidates: src/Test-NetworkConnectivity.ps1, Windows/Linux baseline collectors, and GitHub Actions workflow files. No scan is authorized or executed by this plan.

## 5. Zero-cost and security gates

- The existing SYSADMIN-LAB budget target remains EUR 0.00/month.
- A public npm package does not mean the scan service is free or universally available.
- Codex Security scan execution requires access; the CI documentation uses an API key.
- Any API/model usage cost must be checked before activation. Do not infer free usage.
- Keep source repositories and scan artifacts private where needed.
- Never send production inventory, credentials, tokens, private keys, customer data or sensitive configuration into a public repository or unapproved scanning service.
- Use only repositories owned by the user or explicitly authorized for assessment.
- Start with read-only/advisory review; no automatic patch merge or production deployment.
- Human review and test evidence remain mandatory.

## 6. Acceptance criteria for completing the study

- [ ] Explain Daybreak architecture and Blue/Red boundary accurately.
- [ ] Document current access and entitlement requirements without assuming availability.
- [ ] Demonstrate the Codex Security scan workflow in a permitted, non-sensitive repository, only if access is available and cost is confirmed as zero/approved.
- [ ] Explain standard vs deep vs diff scan selection.
- [ ] Interpret findings, coverage, confidence, evidence and proof gaps.
- [ ] Produce a sample review report and remediation plan without merging changes.
- [ ] Evaluate CI integration and secret handling without adding credentials.
- [ ] Make a written go/no-go recommendation for SYSADMIN-LAB integration.

## 7. Official sources reviewed

- Daybreak overview: https://openai.com/ru-RU/daybreak/
- Cybersecurity solutions: https://openai.com/business/solutions/cybersecurity/
- Security code-change review: https://learn.chatgpt.com/use-cases/scan-code-changes-for-security
- Codex Security CLI quickstart: https://learn.chatgpt.com/docs/security/cli
- Deep security scan: https://learn.chatgpt.com/docs/security/plugin/deep-scans
- Codex Security in CI: https://learn.chatgpt.com/docs/security/cli/ci

Source review date: 2026-12-01. Product availability, access requirements, supported versions and pricing can change; recheck official documentation before any installation or integration.

## 8. Current state

Official Daybreak overview, cybersecurity solutions, code-diff use case, deep-scan, threat-model, CLI quickstart and CI documentation reviewed on 2026-12-01. No Daybreak model, Codex Security plugin or CLI has been installed or activated. No account entitlement verified, no credentials configured, no dry-run or repository scan executed. This is a source review and study plan, not evidence of product access or implementation.


## 9. Additional source-verified operational details (2026-12-01)

### Codex Security workflow selection
- Diff scan is intended for a pull request, commit, branch diff or working-tree patch. It focuses on security regressions in changed code and returns findings anchored to changed code with validation/attack-path evidence.
- Standard scan is the initial repository review workflow.
- Deep scan is a longer, more resource-intensive repository or explicitly scoped-folder review. It repeats discovery passes, validates surviving candidates, analyses attack paths, and produces detailed reports, coverage and structural hardening guidance.
- Do not use a deep scan as a substitute for a PR/diff review. Select the workflow that matches the target and objective.

### CLI safety and data handling
- Current documented Node support: Node.js 22 (22.13.0 or later), 24, or 26.
- Python 3.10+ is required for scans, bulk scans, exports, scan history and saved findings.
- The command scan ... --dry-run checks local inputs and knowledge-base paths without starting Codex, loading credentials, or probing the plugin Python interpreter. This is the first safe CLI validation step, but it does not execute a security scan.
- A real scan uses the invoking user's local OS permissions and does not pause for approval. Remove unrelated credentials from the environment before running it.
- Store scan output and state outside the repository in a private directory. Results can contain source excerpts and vulnerability details; dashboard/session output can also contain source or credentials. Review before sharing.
- The documented output set includes scan-manifest.json, findings.json, coverage.json, report.md, artifacts and optional SARIF export.

### Deep-scan controls
The current documented example exposes workers, subagents, stop_after_no_new, and max_discovery_runs. Documented defaults include workers=auto, subagents=3, stop_after_no_new=6, and max_discovery_runs=60. Lowering concurrency/run limits can reduce duration and token use but may miss findings. Changes apply to new scans, not scans already running.

### CI security requirements from the official example
- Put the API key in the CI secret store and expose it only to the scan process.
- Explicitly select API-key authentication.
- Use minimal job permissions; the GitHub example uses actions: read, contents: read, and security-events: write only for SARIF upload.
- Keep repository checkout credentials out of the scan context (persist-credentials: false in the example).
- Install the CLI before checking out repository-controlled code, and invoke the installed binary by absolute path.
- Keep scan state and output outside the checkout.
- Do not expose scan credentials to fork-originated PRs. The documented GitLab example defaults to same-project merge requests.
- Scan artifacts may contain vulnerable source snippets, evidence and remediation details. Apply restricted access and short retention.
- The examples are report-only unless --fail-on-severity is deliberately added. Supported thresholds are critical/high/medium/low.
- Full scans take longer and cost more than diff scans. This confirms that the public CLI package does not imply free scan execution.

### Threat model content
For a useful repository threat model, document:
- entry points and untrusted inputs;
- trust boundaries and authentication assumptions;
- sensitive data paths and privileged actions;
- priority areas for review.
Deep-scan guidance additionally recommends repository SECURITY.md for architecture, trust boundaries, security invariants, finding criteria, exclusions and severity policy, and AGENTS.md for build/test/validation commands.

### Current project-specific recommendation
For SYSADMIN-LAB, start with a diff scan in advisory/report-only mode on a non-sensitive branch after access, pricing and repository data handling are verified. Initial high-value change surfaces are PowerShell command execution, filesystem paths, network handling, secrets, CI workflow permissions and future directory-service modules. A full/deep scan is a separate decision after standard-scan value and resource requirements are understood.

No scan has been run and no credentials have been configured. Dry-run is not yet executed. These are source-derived study findings, not proof of product entitlement or free access.
