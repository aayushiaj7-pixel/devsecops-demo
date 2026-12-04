# Running the 35 test cases

A step-by-step illustrated version of this guide is in the PDF "How to Run the DevSecOps Demo".
On your own computer you only need Git (on Windows, use Git Bash). Python is not needed.

Plan for about one afternoon. One person (the test lead) can do all of it; each run takes
roughly 5–10 minutes on GitHub Actions.

## 1. One-time setup (about 20 minutes)

1. Create a **public** repository on your personal GitHub account (environment approvals and
   code-owner rules are free on public repos; Gitleaks needs no licence on personal accounts).
   Push this folder to `main`.
2. **Settings → Secrets and variables → Actions → New repository secret:**
   `APP_SECRET_KEY` = any long random string.
3. **Settings → Environments → New environment** named `production` → add yourself (or your
   guide) as a *required reviewer*.
4. Edit `.github/CODEOWNERS` and replace `@YOUR-GITHUB-USERNAME` with a team member's username.
   Commit to `main`.
5. **Settings → Branches → Add branch protection rule** for `main`: require a pull request
   before merging, require review from Code Owners, require status checks to pass
   (`source-checks`, `build-scan-deploy`), and do not allow bypassing.
6. Wait for the first pipeline run on `main` to finish (Actions tab). This is your baseline run.

**If GitHub blocks a push** because it thinks a generated test key is real (GitHub push
protection), write that down: it is a real observation for Section 8.8. You can then choose
"It's used in tests" on the page GitHub shows to let the push through.

## 2. Procedure for each test

```bash
git checkout main && git pull
git checkout -b <branch>            # branch name from the table below
bash scripts/apply_case.sh <TC-ID>  # makes the change for that test
git add -A && git commit -m "<TC-ID>"
git push -u origin <branch>
```

Then open the run in the **Actions** tab and record in `docs/results/results_sheet.csv`:

- **Actual:** what really happened (which step failed or passed, the finding name, file and
  line, counts). Copy wording from the log or the job summary.
- **Status:** Pass if Actual matches Expected, Fail if not, Blocked if the test could not run.
- **Run URL:** the link to the run. **Evidence:** the artifact file name you took the result from.

Every run uploads its reports as artifacts (`source-check-reports`, `build-scan-reports`,
`zap-baseline`, `zap-full`). Download them; they are your evidence for the appendix.

**A Fail is a valid result.** If a tool misses something or blocks a safe change, record it
honestly and explain it in Section 8.8. That is exactly what the evaluation is for.

## 3. Test list

| ID | Branch | What to do | Where to look |
|---|---|---|---|
| TC-P01 | tc-p01 | apply, push | Did the run start within 1 minute? Did jobs run in order? |
| TC-P02 | tc-p02 | apply, push, **open a PR to main** | Checks shown on the PR page |
| TC-P03 | tc-p03 | apply, push | `Unit tests` step fails; later jobs skipped |
| TC-P04 | (use tc-p02) | merge the TC-P02 PR after checks pass | Run on `main`: `DEPLOY_RESULT=promoted`, `release` waits for approval |
| TC-P05 | main | Actions → latest `main` run → **Re-run all jobs** | Compare finding counts and the `Image ID` line in both job summaries |
| TC-P06 | main | Temporarily **delete** the `APP_SECRET_KEY` secret, re-run, then re-create it | `Check required configuration` error; no deploy step ran |
| TC-P07 | tc-p07 | apply, push | `Deploy to ephemeral staging`: `DEPLOY_RESULT=rolled_back`, stable still serving |
| TC-S01 | tc-s01 | apply, push | `Secret scan (Gitleaks)`: rule, file, line |
| TC-S02 | tc-s02 | apply, push, open PR | Gitleaks finding for `.env`; PR cannot be merged |
| TC-S03 | tc-s03 | apply, push | Gitleaks reports no leaks |
| TC-S04 | tc-s04 | apply, push | Only `app/other_key.py` reported, not `app/approved_key.py` |
| TC-A01 | tc-a01 | apply, push | Job summary "SAST (Semgrep)": rule, severity, line |
| TC-A02 | tc-a02 | apply, push | Semgrep finding on the `/greet` route and its severity |
| TC-A03 | tc-a03 | apply, push | Semgrep MD5 finding(s) |
| TC-A04 | main | use the baseline run on `main` | Semgrep summary: any High/Critical? |
| TC-A05 | tc-a05 | apply, push | Gitleaks and/or Semgrep finding for `app/settings.py` |
| TC-D01 | tc-d01 | apply, push | `SCA gate`: CVE IDs, CVSS, fixed version. **Save the Critical CVE IDs for TC-G03** |
| TC-D02 | tc-d02 | apply, push | Do the TC-D01 Critical CVEs still appear? |
| TC-D03 | tc-d03 | apply, push | `Licence policy` step: package, licence, classification |
| TC-D04 | main | baseline run | `sbom.cdx.json` inside `build-scan-reports` |
| TC-C01 | tc-c01 | apply, push | `Image scan - full report`: counts by severity |
| TC-C02 | tc-c02 | apply, push | `Dockerfile misconfiguration scan`: check ID and message |
| TC-C03 | tc-c03 | apply, push | `IaC gate`: failed check IDs |
| TC-C04 | tc-c04 | apply, push | `IaC gate`: failed check IDs |
| TC-C05 | main | baseline run | All gates passed? Deployment promoted? |
| TC-X01 | tc-x01 | apply, push | "DAST (ZAP baseline)" summary: alerts and risk levels |
| TC-X02 | tc-x02 | apply, push | "DAST (ZAP full scan)" summary: any XSS alert on `/greet`? |
| TC-X03 | tc-x03 | apply, push | Full-scan summary: is the TC-X02 alert gone? |
| TC-G01 | tc-g01 | apply, push | Pipeline stops at `SCA gate`; deploy did not run |
| TC-G02 | tc-g02 | apply, push | Semgrep shows only Medium/Low findings; gate passed |
| TC-G03 | tc-g03 | apply, **edit `.trivyignore.yaml`** with the TC-D01 CVE IDs, push | `SCA gate` passes; the exception (with expiry) is in Git history |
| TC-G04 | tc-g04 | apply, push, open PR | PR shows "Review required" from code owner; merge button disabled |
| TC-N01 | main | Actions → `baseline-no-security` → **Run workflow** | Total duration vs latest `secure-ci` run on `main` |
| TC-N02 | – | Pick 20 findings from your reports | Mark each true or false positive; record the rate |
| TC-N03 | – | Open any run's artifacts | Reports downloadable; retention 30 days |

Branches named `tc-x*` run the earlier gates in report-only mode so the vulnerable build can
reach staging for DAST. Mention this in Section 8.4.6.

## 4. Things to update in the paper so it matches this repo

- Table 7.1 and Table 4.2: SCA and SBOM use **Trivy** (not Dependency-Check or Syft); Dockerfile
  checks use Trivy (not Hadolint); add the pinned versions from README.md.
- Section 6.2 / Table 6.1 stage 7: the baseline scan is passive; reflected XSS (TC-X02) is tested
  with the ZAP **full scan**.
- Section 7.3: replace the skeleton with the real `.github/workflows/ci.yml`.
- Table 10.2 / Codecov case: this pipeline pins actions to commit SHAs and checksum-verifies tools.
  The March 2026 Trivy compromise (CVE-2026-33634) is a strong extra example for Chapter 5.

## 5. Troubleshooting

- **Trivy cannot download its database (rate limit):** re-run the job after a few minutes.
- **`p/flask` config not found:** change both Semgrep configs in `ci.yml` to `--config p/default`
  and note the change in the paper.
- **ZAP step fails to write reports:** re-run once; if it persists, record it as Blocked with the error.
