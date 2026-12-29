# CLAUDE.md

Guidance for Claude Code (claude.ai/code) when working in this repository.

## What this is

The official Helm chart deploying [SympAuthy](https://github.com/sympauthy/sympauthy) into a
Kubernetes cluster, each component in a Deployment of its own. The chart is `charts/sympauthy/`, and
the [README](README.md) is how it is installed and configured.

**`docs/` is the authority** (start at [`docs/index.md`](docs/index.md)), and it is in two kinds:
[`docs/design/`](docs/design/index.md) describes each part of the chart, and
[`docs/standards/`](docs/standards/index.md) holds the rules a change is held to. Read the document
governing a change before the code it governs, and put a new design decision there before or
alongside its code. The standards are symlinked into `.claude/rules/`, each loaded when a file it
governs is read, so a rule one of them states is not restated here — it would be a second copy, and
the copy that drifts.
