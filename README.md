# devsecops-demo

Demo repository for the research paper *Integrating Security into DevOps: A Comparative
Study of DevOps and DevSecOps with a Test-Driven Evaluation of a Secure CI/CD Pipeline*
(DES Pune, Department of Computer Science and Mathematics, 2026–27).

It contains a small Flask web app, a secure CI/CD pipeline (`.github/workflows/ci.yml`),
and scripted, deliberately insecure changes for each of the paper's 35 test cases.

**Start with [TESTING.md](TESTING.md).** Record results in `docs/results/results_sheet.csv`.

> The files in `test-cases/` are intentionally insecure and exist only for this training
> exercise. Never copy them into a real system.

| Pipeline stage (Table 6.1) | Tool in this repo | Pinned version |
|---|---|---|
| 1 Pre-commit | Gitleaks (pre-commit hook) | 8.30.1 |
| 2 Source checks | Gitleaks, Semgrep (`p/python`, `p/flask`), pytest | 8.30.1, 1.179.0, 9.1.1 |
| 3 Dependencies | Trivy (SCA + CycloneDX SBOM) | 0.75.0 |
| 4 Package | Trivy (image, Dockerfile, licences) | 0.75.0 |
| 5 IaC | Checkov | 3.3.25 |
| 6 Staging | Docker on the runner, health check + rollback | – |
| 7 DAST | ZAP baseline (passive); ZAP full scan on `tc-x*` branches | action v0.15.0 / v0.13.0 |
| 8 Release | GitHub `production` environment with required reviewer | – |
