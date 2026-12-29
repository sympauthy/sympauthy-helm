# Configuration

How the values an operator gives the chart reach the server, and what shape those values take. The
server's own configuration is passed through as it was written; the Kubernetes settings around it
are the chart's. Where TLS ends is read from that configuration, and what the chart does with it is
[TLS](tls.md)'s; the Deployment the configuration is mounted into is [the workload](workload.md)'s.

## What the values look like

**The chart deploys one component, the server, and its values have the shape every Helm chart
shares.** `image`, `replicaCount`, `resources`, `service`, `ingress` and the rest sit at the top of
the values, as `helm create` lays them out, so an operator who has installed another chart finds
them where they expect. The server image bundles the administration interface and the pages of the
interactive flow, so there is no second component to key them by — see [the design
FAQ](design-faq.md#are-the-values-keyed-by-component).

**`values.yaml` is the reference for every key, and `values.schema.json` checks them.** Each key
carries its comment in `values.yaml`, which is what the README's table is written from. The schema
refuses a key the chart does not know and a value of the wrong type at `helm install`, so a typo in
a Kubernetes setting is not silently ignored. It describes the chart's keys only: what is under
`config` and `secretConfig` is the server's, and the schema accepts any object there.

## How the server's configuration reaches it

**What the server is configured with is written in the values as the server reads it, and reaches
it unchanged.** `config` holds what is plain and becomes the `application.yml` of a ConfigMap;
`secretConfig` holds what is not and becomes the `application.yml` of a Secret. The server's
configuration is the product surface, documented in [its
reference](https://sympauthy.github.io/reference/configuration/), so the chart neither duplicates
nor re-validates it: a mistake in it is reported by the server, which takes readiness down.

**A deployment that keeps its secrets out of Helm names a Secret of its own with `existingSecret`.**
The Secret holds an `application.yml` key, written by whatever the deployment manages secrets with —
External Secrets, Sealed Secrets, SOPS — so the database password and the signing keys never sit in
a values file or in the Helm release. It may be used beside `secretConfig` or in its place.

**Each file is mounted read-only, and `MICRONAUT_CONFIG_FILES` names them in order**: the plain
configuration, then the chart's Secret, then the operator's Secret. Which one wins on a key written
in two of them is Micronaut's rule for that variable; a deployment writes each key in one place.
`environments` becomes `MICRONAUT_ENVIRONMENTS`, and ships `default`, the environment the server's
shipped values live in.

**A change to `config` or `secretConfig` rolls the pods.** The pod template carries a checksum of
each file the chart renders, so `helm upgrade` with new configuration restarts the server on it,
since the server reads its configuration once, at startup.

## What the chart reads from the configuration

**The chart reads the server's configuration only where a Kubernetes object it renders depends on
it, and never writes a key for the operator.** `server.ssl.termination` is the one such key today:
where TLS ends decides the scheme of the Service, and whether a certificate is mounted, as [TLS](tls.md#where-tls-ends-is-read-from-the-configuration) holds. Reading it rather
than asking for it a second time keeps one place that says where TLS ends — see [the design
FAQ](design-faq.md#is-where-tls-ends-a-value-of-the-charts).

**The chart writes what only it knows, and nothing else: the paths of the files it mounts, and the
port its probes ask on.** Only the chart knows where it mounted a file, so it tells the server: the
configuration files through `MICRONAUT_CONFIG_FILES`, and the certificate's files as
[TLS](tls.md#the-certificate-is-mounted-as-a-directory) says. Only the chart knows which ports its
Service publishes, so it writes `endpoints.all.port`, which [the
workload](workload.md#the-probes-ask-on-a-port-of-their-own) keeps off the Service.

## What implements it

**`templates/configmap.yaml` and `templates/secret.yaml` render the two files**, and
`templates/_helpers.tpl` holds the helpers naming them, building `MICRONAUT_CONFIG_FILES` and
reading `server.ssl.termination`. `templates/deployment.yaml` mounts them and carries the checksums.

## What this document does not settle

**Rolling the pods when the operator's Secret changes.** The chart cannot see what is in
`existingSecret`, so a change there restarts nothing; a deployment wanting it runs a controller that
watches the Secret.

**Reading `server.ssl.termination` from a Secret.** The chart reads it from `config` only, since it
cannot read the operator's Secret and where TLS ends is no secret; written elsewhere, the chart does
not see it.

**A server port other than the default.** The chart reaches the server on the port it listens on by
default, and does not read `micronaut.server.port`; a deployment changing it is unsupported.

---

← [How the chart works](index.md)
