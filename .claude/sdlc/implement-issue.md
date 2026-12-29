# Implementing an issue in this project

What the `sdlc:implement-issue` skill needs to know about this project that
[`CLAUDE.md`](../../CLAUDE.md), the [README](../../README.md) and the workflows do not say.

## Local checks

On every branch, before the pull request opens: `helm lint charts/sympauthy`, and
`helm template charts/sympauthy` with the default values and with each file of `examples/` as
`--values`. All take seconds. No workflow runs on a pull request.

## Seeing it work

The user starts a throwaway local cluster themselves; the session installs the chart into a
dedicated namespace on it with `helm install`, and observes the step there. No other cluster is
installed into without asking.

## Release

[`deploy.yml`](../../.github/workflows/deploy.yml) publishes the chart on every push to `main` whose
`Chart.yaml` `version` is new. Bump the patch for a fix and the minor for a new value or component;
`appVersion` is the SympAuthy server release the chart targets.

## Documentation

`sympauthy/sympauthy.github.io`.
