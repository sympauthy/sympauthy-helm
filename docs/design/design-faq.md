# Design FAQ

Questions that came up while designing the chart, the options considered, and what was decided. It
exists so that a settled question stays settled, and so that a decision that looks arbitrary from
the templates can be read with its reasoning attached.

**An entry belongs here when the answer is a choice rather than a rule.** A rule — something every
future change has to hold to — belongs in the standard that owns it, where it will be found by
someone about to break it. A choice is something that was decided once, could defensibly have gone
the other way, and does not generalise: it is only ever read by someone asking "why is it like
this?"

Each entry names the decision, the options that lost, and why. An entry may be reopened, and is
edited in place when it is.

---

## Configuration

### Are the values keyed by component?

**Decision:** No. The chart deploys one component, and its values sit at the top level, as
`helm create` lays them out — `resources`, `service`, `ingress`.

**Options considered:**

- **Keyed by setting, then by component** — `resources.auth`, `ingresses.auth`: what the chart was
  first written with, so that a component added a key under each setting.
- **Keyed by component, then by setting** — `auth.resources`, `auth.ingress`: what charts deploying
  several components usually do.
- **Flat** — one component, no key naming it.

**Rationale:**

Both keyed shapes were for a second component, the administration interface, and there will be
none: the server image bundles it, with the pages of the interactive flow. Keying by a component
that has no sibling costs every operator a level in every key and a `--set` path no other chart has,
for nothing. Should a component come, keying by component is the shape to move to.

## Exposure

### Is the Gateway API or the Ingress API the main path?

**Decision:** The Gateway API. The chart renders an `HTTPRoute` as its main path, and keeps an
Ingress for clusters without the Gateway API.

**Options considered:**

- **Ingress alone** — what the chart was first written with.
- **Gateway API alone.**
- **Gateway API first, Ingress kept.**

**Rationale:**

The Ingress API is frozen: it still works, and gains nothing. Re-encrypting to the server, which a
cluster needs ([TLS](tls.md#re-encrypting-at-the-gateway-is-the-main-path)), has no field in it, so
every controller spells it in annotations of its own, and the controller most charts were written
for, ingress-nginx, was retired in March 2026. The Gateway API routes HTTP in every major
controller, and `BackendTLSPolicy` makes re-encrypting a field the chart can render once for all of
them. Ingress is kept because many clusters still run a controller implementing only it, and
dropping it would leave them without a way in.

### Does the chart create the Gateway?

**Decision:** No. The chart renders an `HTTPRoute` attached to a Gateway the operator names.

**Options considered:**

- **The chart creates a Gateway**, with its listener and certificate.
- **The chart attaches to the operator's.**

**Rationale:**

A Gateway is a load balancer, a public listener and the certificate of a public name, and a cluster
runs one for every application it exposes. A chart creating its own would give the server a load
balancer of its own, and would split the public certificate between the chart and whoever runs the
cluster's others. Attaching to the operator's is what the Gateway API's roles are drawn for.

## TLS

### Is where TLS ends a value of the chart's?

**Decision:** No. The chart reads `server.ssl.termination` from `config`.

**Options considered:**

- **A value of the chart's**, such as `tls.termination`, that the chart writes into the server's
  configuration.
- **A value of the chart's** beside the server's key, each written by the operator.
- **The server's key, read by the chart.**

**Rationale:**

The server requires every deployment to write where TLS ends, and refuses to start without it. A
value of the chart's beside it is a second place saying the same thing, which disagrees with the
first the day one of them is edited. A value the chart writes into the configuration makes the chart
add configuration of its own, which [its goals](../index.md#goals) rule out, and leaves the key the
server's reference documents unwritten in the operator's values. Reading the key keeps one place,
the one the server's documentation already sends the operator to.

### Is TLS passthrough rendered?

**Decision:** No. The chart renders no `TLSRoute`.

**Options considered:**

- **A `TLSRoute`**, passing the user's TLS through the gateway to the server.
- **Re-encrypting at the gateway only.**

**Rationale:**

Through passthrough the gateway cannot read the request, so it sets no header, and the server [does
not read the PROXY
protocol](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#what-this-document-does-not-settle):
the address recorded for every person is the gateway's own. The server would also hold the public
name's certificate, which the cluster's gateway holds for every other application it exposes.
Re-encrypting protects the hop as well, and keeps the address.

## Workload

### Do the probes ask on a port of their own?

**Decision:** Yes. The chart writes Micronaut's `endpoints.all.port`, the probes ask on that port in
plain HTTP, and the Service does not publish it.

**Options considered:**

- **The server's main port**, over HTTPS where TLS ends at the server, as
  [sympauthy/sympauthy#937](https://github.com/sympauthy/sympauthy/issues/937) was closed arguing:
  the kubelet does not check the certificate, and what `/health` publishes is designed to be
  public.
- **The main port, with the gateway refusing `/health`** — a rule per controller, written by the
  operator.
- **A port of its own.**

**Rationale:**

A gateway forwarding every path of the Service publishes whatever the server answers on it, and a
port the Service does not carry is the one place no route can reach, whichever controller runs. A
rule refusing the path would be the operator's to write for every controller, and the one that is
forgotten publishes the health of the server's dependencies to anybody. The cost is a key the server
neither promises nor documents, whose behaviour a server release could change; the probes are what
would find it.

### Is a database deployed with the server?

**Decision:** No. The chart deploys no database, and the server is pointed at one the deployment
runs.

**Options considered:**

- **A PostgreSQL subchart**, such as Bitnami's, turned on by a value.
- **A CloudNativePG `Cluster`**, rendered by the chart when a value asks.
- **No database.**

**Rationale:**

A database outlives every release of the chart: its backups, its upgrades and its failover are run
on a schedule of their own, and a `helm uninstall` taking it along is a loss no chart should risk.
Bitnami's charts and images are no longer the free default they were, and a CloudNativePG `Cluster`
needs its operator installed first, which is the cluster's choice to make. [Prepare
PostgreSQL](https://sympauthy.github.io/deploy/database/postgresql) is where the deployment is told
what the database needs.

---

← [How the chart works](index.md)
