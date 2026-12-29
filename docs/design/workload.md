# Workload

The Deployment running the server: the image it runs, how many pods, the probes reading the
server's health, what those pods are allowed to do, and how they are kept running through a
disruption. What is mounted into them is [configuration](configuration.md)'s and [TLS](tls.md)'s.

## The server runs in one Deployment

**The image is `ghcr.io/sympauthy/sympauthy`, at the `appVersion` of `Chart.yaml` unless
`image.tag` names another.** The chart [follows the server's releases](../index.md#goals), so a
chart installs the release it was written for, and `IfNotPresent` pulls it once per node. A nightly
build is a repository and a tag the operator names.

**`replicaCount` pods run, and several are safe.** The server's instances [share their work through
the
database](https://github.com/sympauthy/sympauthy/blob/main/docs/design/delivery.md#the-instance-that-committed-attempts-it-at-once-and-a-poll-catches-up)
and keep nothing on their own disk, so a pod added or removed loses nothing. `autoscaling.enabled`
renders a HorizontalPodAutoscaler on CPU or memory instead, and the Deployment then leaves its
replica count to it.

**The chart deploys nothing the server depends on.** The database, cert-manager, the Gateway API
implementation and the private authority are the cluster's, installed and run apart from the server,
and named in the values — see [the design FAQ](design-faq.md#is-a-database-deployed-with-the-server).

## The probes read the server's health

**Readiness reads `/health/readiness` and liveness `/health/liveness`.** The server [takes
readiness down for a configuration error and for nothing
else](https://github.com/sympauthy/sympauthy/blob/main/docs/design/logging.md#what-health-publishes),
so a broken dependency does not pull every pod out of the Service at once; liveness reports no
condition, so the kubelet restarts a pod only when the process stops answering. A startup probe on
liveness gives a starting server its time before liveness can restart it.

### The probes ask on a port of their own

**The chart writes Micronaut's `endpoints.all.port` from `managementPort`, and the probes ask
there.** On that port the server answers its management endpoints alone — `/health` is the only one
it enables — in plain HTTP whatever TLS ends at, and it stops answering them on its main port. The
Service publishes the main port only, so a gateway forwarding every path of it never publishes the
server's health, and the probes ask in plain HTTP behind a server answering HTTPS — see [the design
FAQ](design-faq.md#do-the-probes-ask-on-a-port-of-their-own).

## The pods run under the restricted Pod Security Standard

**By default the pods run as the image's user, 65532, as non-root, with a read-only root
filesystem, every capability dropped, no privilege escalation and the runtime's default seccomp
profile.** That is what the `restricted` Pod Security Standard admits, so the chart installs in a
namespace enforcing it. `/tmp` is an empty directory of the pod's, so nothing writing a temporary
file fails on the read-only root. `podSecurityContext` and `securityContext` replace either context
whole.

**The pods mount no Kubernetes API token.** The server never calls the Kubernetes API, so a token in
the pod would be a credential nothing uses. The chart creates a ServiceAccount unless
`serviceAccount.create` is off, for the annotations a cloud's workload identity reads, such as one
granting the server its database.

## The pods are kept running through a disruption

**`podDisruptionBudget.enabled` renders a PodDisruptionBudget**, so a node drained for an upgrade
leaves the server answering. `topologySpreadConstraints`, `affinity`, `nodeSelector` and
`tolerations` reach the pod as written, and say where its replicas run.

## What implements it

**`templates/deployment.yaml` renders the Deployment**, beside `templates/hpa.yaml`,
`templates/pdb.yaml` and `templates/serviceaccount.yaml`. The names and the `app.kubernetes.io`
labels every object carries are the helpers of `templates/_helpers.tpl`.

## What this document does not settle

**The default resources.** The chart requests memory and sets no limit, and what a production pod
needs is not measured.

**What the management port does.** The second listener is Micronaut's, and the server [neither
promises nor documents](https://github.com/sympauthy/sympauthy/issues/937) `endpoints.all.port`, so
a server release changing what it answers there is found by the probes failing.

**A rolling update across a database migration.** Whether two server releases may run against one
database while the pods roll is the server's, and the chart rolls them as Kubernetes does by
default.

---

← [How the chart works](index.md)
