# spakona-action

**Fail the pull request when a provider's API change hits a TypeScript call you make.**

> **Licence:** source-available under the [Elastic License 2.0](LICENSE), the same as [spakona](https://github.com/getspakona/spakona). Free to use in any CI, including commercial; you can't offer it as a hosted service.

This GitHub Action installs [spakona](https://github.com/getspakona/spakona) and runs `spakona check` against a baseline you've committed. It writes the report to the job summary, marks the lines it names in the diff, and fails the job when a supported breaking change matches a call site.

## Setup

Save a baseline once, from the OpenAPI document for the API version you're pinned to, and commit `.spakona/`:

```bash
pip install spakona
spakona init --repo . --spec https://raw.githubusercontent.com/stripe/openapi/master/openapi/spec3.sdk.json \
  --id stripe --sdk-package stripe
spakona baseline --repo . --name stripe --provider stripe \
  --spec https://raw.githubusercontent.com/stripe/openapi/v1774/openapi/spec3.sdk.json
echo ".spakona/cache/" >> .gitignore
```

The baseline file is small: for a URL it stores the URL and the document's sha256, and `check` pulls the document again (or uses the cache). So the `--spec` URL must be pinned to a tag or commit, as above. A moving URL such as `.../master/...` changes under you, and `check` refuses a document whose hash no longer matches. Don't commit `.spakona/cache/`.

Then add one step after checkout:

```yaml
      - uses: getspakona/spakona-action@v1
        with:
          baseline: stripe
```

A complete workflow:

```yaml
name: spakona
on: [pull_request]
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v6
      - uses: getspakona/spakona-action@v1
        with:
          baseline: stripe
```

Each run pulls the provider's current published OpenAPI document (the `latest_spec_url` in `.spakona/providers/stripe.json`) and compares it with your baseline. To check on a schedule as well as on pull requests, add `schedule: [{cron: "0 6 * * 1"}]` to `on:`.

## What fails the job

| spakona exit code | Meaning | Job |
|---|---|---|
| 0 | No finding failed the run | passes |
| 2 | A supported breaking change matches a call site (`fail-on-match`) | fails |
| 1 | Input or source error, e.g. a missing baseline or an unreachable spec | fails |

A pass doesn't prove the new API is compatible. The report says how many calls spakona recognised and which it couldn't follow, such as calls through your own HTTP wrappers. Read it before you bump the version.

Not failed by default, though listed in the report: findings on fields your code is seen not to read, and nested findings (`a.b[].c`). Use `args: --fail-on-nested` to fail on those too.

## Inputs

| Input | Default | Description |
|---|---|---|
| `baseline` | (required) | Name of the baseline in `.spakona/baselines/NAME.json` |
| `latest` | provider's `latest_spec_url` | OpenAPI file path or `https://` URL to compare against |
| `provider` | saved with the baseline | Provider id whose `latest_spec_url` to pull |
| `fail-on-match` | `true` | Fail when a supported breaking change matches a call site |
| `offline` | `false` | No network: use copies committed under `.spakona/cache` (for a URL baseline, both the baseline and latest documents must be there) |
| `working-directory` | `.` | Repository root to scan |
| `args` | | Extra `spakona check` flags, e.g. `--fail-on-deprecation --fail-on-nested` |
| `summary` | `true` | Write the report to the job summary |
| `version` | `0.1.0` | spakona version to install from PyPI |
| `package` | | Advanced: a pip requirement to install instead, e.g. a wheel or `git+https://` URL |
| `python-version` | `3.12` | Python for spakona (3.11+). Installed in its own virtualenv; your job's Python isn't changed |

## Outputs

| Output | Description |
|---|---|
| `exit-code` | spakona's exit code (0, 1 or 2) |
| `report-json` | Path to the full JSON report, for later steps |

To keep the job green and act on the result yourself, set `fail-on-match: false` and read `steps.<id>.outputs.report-json`.

## Licence

Elastic License 2.0 (ELv2). Copyright 2026 Varun Khanna. See [LICENSE](LICENSE) and [NOTICE](NOTICE). ELv2 isn't an OSI-approved licence, which is why spakona is described as source-available.
