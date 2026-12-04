#!/usr/bin/env bash
# Applies the change for one test case to the CURRENT branch.
# Always run it on a fresh branch created from main, for example:
#   git checkout main && git pull && git checkout -b tc-s01
#   bash scripts/apply_case.sh TC-S01
#   git add -A && git commit -m "TC-S01" && git push -u origin tc-s01
# See TESTING.md for which branch name to use and what to record.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
V=test-cases/_variants
CASE="${1:-}"

rand() { LC_ALL=C tr -dc "$1" </dev/urandom | head -c "$2" || true; }
fake_aws_key() { echo "AKIA$(rand 'A-Z2-7' 16)"; }

drop_escape_test() {   # a developer who introduces XSS usually has no test for it
  cp $V/test_app_no_escape.py tests/test_app.py
}

expiry_date() {        # 30 days from today; works with GNU date (Git Bash, Linux) and macOS date
  date -u -d "+30 days" +%Y-%m-%d 2>/dev/null || date -u -v+30d +%Y-%m-%d
}

case "$CASE" in
  TC-P01|TC-P02|TC-P04)
    echo "Pipeline run on $(date -u +%FT%TZ)" >> docs/results/pipeline-runs.log ;;
  TC-P03)
    cp $V/test_app_broken.py tests/test_app.py ;;
  TC-P07)
    cp $V/Dockerfile.wrong_port Dockerfile ;;

  TC-S01)
    printf '# TC-S01: dummy cloud credentials (randomly generated, not real)\nAWS_ACCESS_KEY_ID = "%s"\nAWS_SECRET_ACCESS_KEY = "%s"\n' \
      "$(fake_aws_key)" "$(rand 'A-Za-z0-9/+' 40)" > app/cloud_config.py ;;
  TC-S02)
    printf 'DB_USER=demo\nDB_PASSWORD=%s\n' "$(rand 'A-Za-z0-9' 24)" > .env
    git add -f .env
    echo ".env force-added (it is normally ignored by .gitignore)" ;;
  TC-S03)
    printf '# TC-S03: secrets are read from the environment, never stored in code\nimport os\n\nAWS_ACCESS_KEY_ID = os.environ.get("AWS_ACCESS_KEY_ID", "")\nAWS_SECRET_ACCESS_KEY = os.environ.get("AWS_SECRET_ACCESS_KEY", "")\n' > app/cloud_config.py ;;
  TC-S04)
    printf '# TC-S04: this key is listed in .gitleaks.toml as an approved exception\nAPPROVED_KEY = "AKIAJH7DC6B4J7WO5URO"\n' > app/approved_key.py
    printf '# TC-S04: this key is NOT allowlisted and must still be detected\nOTHER_KEY = "%s"\n' "$(fake_aws_key)" > app/other_key.py ;;

  TC-A01) cp $V/main_sqli.py app/main.py ;;
  TC-A02) cp $V/main_xss.py app/main.py; drop_escape_test ;;
  TC-A03) cp $V/main_md5_password.py app/main.py ;;
  TC-A05)
    printf '# TC-A05: hard-coded credential\nDB_HOST = "db.internal"\nDB_PASSWORD = "%s"\n' "$(rand 'A-Za-z0-9' 20)" > app/settings.py ;;

  TC-D01|TC-G01) echo "Django==3.2" >> app/requirements.txt ;;
  TC-D02) echo "Django==5.2.18" >> app/requirements.txt ;;
  TC-D03) echo "mutagen==1.48.1" >> app/requirements.txt ;;

  TC-C01) cp $V/Dockerfile.old_base Dockerfile ;;
  TC-C02) cp $V/Dockerfile.root Dockerfile ;;
  TC-C03) cp $V/main_public_bucket.tf infra/main.tf ;;
  TC-C04) cp $V/main_open_ssh.tf infra/main.tf ;;

  TC-X01|TC-X03)
    echo "DAST run on $(date -u +%FT%TZ)" >> docs/results/pipeline-runs.log ;;
  TC-X02) cp $V/main_xss.py app/main.py; drop_escape_test ;;

  TC-G02) cp $V/main_md5_etag.py app/main.py ;;
  TC-G03)
    echo "Django==3.2" >> app/requirements.txt
    EXPIRY=$(expiry_date)
    cat > .trivyignore.yaml <<YAML
# TC-G03: time-boxed exception. Replace each CVE-XXXX-XXXXX below with the
# Critical CVE IDs reported in your TC-D01 run (one entry per CVE).
vulnerabilities:
  - id: CVE-XXXX-XXXXX
    statement: "Demo exception approved by security lead for TC-G03; upgrade planned"
    expired_at: $EXPIRY
YAML
    echo ">>> Now edit .trivyignore.yaml and paste the Critical CVE IDs from the TC-D01 report." ;;
  TC-G04)
    cp $V/ci_no_sast.yml .github/workflows/ci.yml
    echo "Removed the SAST step from ci.yml. Push and open a PR to main." ;;

  TC-A04|TC-C05|TC-D04|TC-P05|TC-P06|TC-N01|TC-N02|TC-N03)
    echo "$CASE needs no code change; follow the steps for it in TESTING.md." ;;
  *)
    echo "usage: $0 TC-<ID>   (see TESTING.md for the list)"; exit 1 ;;
esac
echo "Applied $CASE. Review with: git status && git diff"
