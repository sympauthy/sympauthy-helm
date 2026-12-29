# sympauthy-helm

Official Helm chart to deploy [SympAuthy](https://github.com/sympauthy/sympauthy) inside a
Kubernetes cluster.

The chart deploys the SympAuthy server, which bundles the administration interface, with what
exposes it in the cluster: an `HTTPRoute` or an Ingress, the cert-manager certificate the server
answers HTTPS with, and a NetworkPolicy letting only the gateway reach it. What the server depends
on — its database, the Gateway, cert-manager — is the cluster's, installed apart and named in the
values.

> SympAuthy is not stable yet. A pre-1.0 release of this chart may break the values of the one
> before it.

## Installation

### Add the Helm repository

```bash
helm repo add sympauthy https://sympauthy.github.io/sympauthy-helm --force-update
helm repo update
```

### Install SympAuthy

```bash
helm install sympauthy sympauthy/sympauthy \
  --namespace sympauthy \
  --create-namespace \
  --values values.yaml
```

The chart installs the server release its `appVersion` names. The server's configuration is
written under `config` and `secretConfig` as the server reads it, documented in [its
reference](https://sympauthy.github.io/reference/configuration/). Every deployment writes
`server.ssl.termination` there, and the chart reads it: under `server`, the default, the server
answers HTTPS with the certificate the chart mounts, and a gateway re-encrypts to it.

### Examples

[`examples/`](examples) holds a values file per topology, each installing as written once the
cluster holds what its header names:

- [`gateway-api-cert-manager.yaml`](examples/gateway-api-cert-manager.yaml) — a Gateway API
  implementation re-encrypting to the server, its certificate issued by cert-manager and checked
  against a trust-manager bundle.
- [`traefik-ingress.yaml`](examples/traefik-ingress.yaml) — Traefik's Ingress re-encrypting to the
  server.

## Configuration

Every key is commented in [`values.yaml`](charts/sympauthy/values.yaml), which is its reference, and
`values.schema.json` refuses a key the chart does not know.

| Key | Description | Default |
| - | - | - |
| `image.repository`, `image.tag`, `image.pullPolicy` | The server's image; the tag is the chart's `appVersion` when empty. | `ghcr.io/sympauthy/sympauthy`, `""`, `IfNotPresent` |
| `imagePullSecrets` | Secrets the image is pulled with. | `[]` |
| `nameOverride`, `fullnameOverride` | Replace the chart's name, or the whole name, of every object. | `""` |
| `replicaCount` | Pods running the server; ignored under autoscaling. | `1` |
| `environments` | The Micronaut environments, written as `MICRONAUT_ENVIRONMENTS`. | `[default]` |
| `config` | The server's plain configuration, rendered as the `application.yml` of a ConfigMap. | `{}` |
| `secretConfig` | The server's secret configuration, rendered as the `application.yml` of a Secret. | `{}` |
| `existingSecret` | A Secret of the deployment's own holding an `application.yml` key. | `""` |
| `managementPort` | The port the probes ask on, in plain HTTP, written as `endpoints.all.port`; the Service does not publish it. | `8081` |
| `serviceAccount.create`, `serviceAccount.annotations`, `serviceAccount.name` | The ServiceAccount the pods run as, which mounts no API token. | `true`, `{}`, `""` |
| `podAnnotations`, `podLabels` | Added to the pods. | `{}` |
| `podSecurityContext`, `securityContext` | The pod's and the container's security context, each replaced whole; the defaults pass the `restricted` Pod Security Standard. | uid 65532, read-only root, every capability dropped |
| `service.type`, `service.port`, `service.annotations` | The Service in front of the server. | `ClusterIP`, `8080`, `{}` |
| `httpRoute.enabled`, `httpRoute.annotations`, `httpRoute.parentRefs`, `httpRoute.hostnames` | An `HTTPRoute` attached to the Gateways named; the chart never creates one. | off |
| `ingress.enabled`, `ingress.className`, `ingress.annotations`, `ingress.hosts`, `ingress.tls` | A `networking.k8s.io/v1` Ingress. | off |
| `tls.certificate.enabled`, `tls.certificate.issuerRef`, `tls.certificate.clusterDomain` | A cert-manager `Certificate` for the Service's names, from the issuer named. | off, `{}`, `cluster.local` |
| `tls.existingSecret` | A `kubernetes.io/tls` Secret mounted in place of the Certificate's. | `""` |
| `tls.backendTLSPolicy.caCertificateRefs` | The authority the gateway checks the server's certificate against, behind an `HTTPRoute`. | `[]` |
| `networkPolicy.enabled`, `networkPolicy.from` | A NetworkPolicy admitting to the server only the peers listed. | off, `[]` |
| `resources` | The server container's resources. | 128Mi of memory requested |
| `autoscaling.*` | A HorizontalPodAutoscaler on CPU or memory. | off |
| `podDisruptionBudget.enabled`, `podDisruptionBudget.minAvailable`, `podDisruptionBudget.maxUnavailable` | A PodDisruptionBudget. | off, unset, `1` |
| `volumes`, `volumeMounts` | Additional volumes, and where the server mounts them. | `[]` |
| `topologySpreadConstraints`, `nodeSelector`, `tolerations`, `affinity` | Where the pods run. | empty |

The chart refuses to render:

- an `HTTPRoute` while TLS ends at the server with no authority in
  `tls.backendTLSPolicy.caCertificateRefs`, since the gateway would speak plain HTTP to a server
  answering only HTTPS;
- `networkPolicy.enabled` with `networkPolicy.from` empty, which would close the server to its own
  gateway;
- `httpRoute.enabled` with `httpRoute.parentRefs` empty, which would attach the route to no Gateway;
- `tls.certificate.enabled` while TLS ends at the server with no `tls.certificate.issuerRef.name`, or
  beside `tls.existingSecret`.

## How the chart works

The [documentation](docs/index.md) holds the chart's design and the rules a change to it is held
to.
