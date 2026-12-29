# SympAuthy Helm chart — documentation

This repository holds the official Helm chart that deploys [SympAuthy](https://github.com/sympauthy/sympauthy)
into a Kubernetes cluster. It is for whoever runs SympAuthy on Kubernetes: the chart deploys the
server with what exposes it in the cluster, and turns the values it is given into the configuration
the server reads.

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

- **One `helm install` deploys SympAuthy and what exposes it.** The server, the route reaching it,
  the certificate it answers HTTPS with and the policy closing it to everything but its gateway are
  rendered together. What it depends on — the database, the Gateway, cert-manager — is the
  cluster's, installed apart and named in the values.
- **The chart passes configuration through and adds none of its own.** What the server is
  configured with reaches it as it was given, a ConfigMap for what is plain and a Secret for what is
  not. The server's configuration is the product surface, so the chart neither duplicates nor
  re-validates it; it reads a key only where a Kubernetes object depends on it, and writes only what
  it alone knows — the paths of the files it mounts, the port its probes ask on — see
  [configuration](design/configuration.md).
- **The values have the shape every Helm chart shares.** An operator who has installed another
  chart finds `image`, `resources` and `ingress` where they expect them.
- **Installing for production is the main path.** The values and the examples lead to TLS ending
  at the server behind a gateway that re-encrypts, and to a server only that gateway can reach,
  since that is what [the server asks of a
  cluster](https://sympauthy.github.io/deploy/reverse_proxy/#_2-choose-where-tls-ends).
- **The chart follows the server's releases.** Its `appVersion` names the server version it deploys,
  and before 1.0 compatibility with the server's nightly builds is not promised.
