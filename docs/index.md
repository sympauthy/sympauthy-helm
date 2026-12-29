# SympAuthy Helm chart — documentation

This repository holds the official Helm chart that deploys [SympAuthy](https://github.com/sympauthy/sympauthy)
into a Kubernetes cluster. It is for whoever runs SympAuthy on Kubernetes: the chart deploys each
component of SympAuthy in a Deployment of its own, and turns the values it is given into the
configuration the server reads.

These documents are the authority on how the chart is built. They are read before the templates and
values they govern, and a new decision is written here before or alongside the change that
implements it. What they are *not* is a user manual: how to install and configure the chart is the
[README](../README.md) and the [public documentation](https://sympauthy.github.io).

## The two kinds

They come in two kinds, and the folder is which kind a document is. The two are read at different
moments — a design document by somebody about to change the part it describes, a rule by somebody
about to break it — and each kind has a standard of its own saying how one is written, over [the one
that holds of both](standards/docs-standard.md).

- **[How the chart works](design/index.md)**, in `design/` — a document per part of the chart: what
  it does, what implements it, and why it was settled that way.
- **[How the code is written](standards/index.md)**, in `standards/` — the rules a change is held
  to, one subject per document, each named `<subject>-standard.md`. A standard reaches an agent
  when a file it governs is read, through the symlink in `.claude/rules/`.

## Goals

- **One chart deploys every component of SympAuthy, each in its own Deployment.** Somebody running
  SympAuthy installs it with one `helm install`, and never assembles the components by hand.
- **The chart passes configuration through and adds none of its own.** What a component is
  configured with reaches the server as it was given, a ConfigMap for what is plain and a Secret for
  what is not. The server's configuration is the product surface, so the chart neither duplicates
  nor re-validates it.
- **Every Kubernetes setting is keyed by component.** A component added to the chart adds a key
  under each setting, and leaves the shape of the values as it was.
- **The chart follows the server's releases.** Its `appVersion` names the server version it deploys,
  and before 1.0 compatibility with the server's nightly builds is not promised.
