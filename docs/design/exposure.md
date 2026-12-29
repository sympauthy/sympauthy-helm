# Exposure

How a request reaches the server: the Service in front of it, the route or the ingress a gateway
reaches that Service through, the policy keeping every other workload out, and how the address the
request came from survives the way in. Whether the gateway re-encrypts to the server, and the
certificate it checks, are [TLS](tls.md)'s.

## The server is reached through a Service

**The chart renders one Service in front of the server, of type `ClusterIP` unless `service.type`
says otherwise.** Its port is `service.port`, and it forwards to the port the server listens on by
default; the port the probes ask on [is not published](workload.md#the-probes-ask-on-a-port-of-their-own). `service.annotations` carries what a controller reads from the Service, such as the scheme
some ingress controllers re-encrypt with.

## Gateway API is the main path

**`httpRoute.enabled` renders an `HTTPRoute` sending every path of `httpRoute.hostnames` to the
Service.** It attaches to the Gateways `httpRoute.parentRefs` names, and is refused with none when
the chart renders, since a route attached to no Gateway reaches the server through nothing. The
Gateway API is what Kubernetes routes HTTP with now, every major controller implements `HTTPRoute`,
and it is the one API in which re-encrypting to the server is portable — see [the design
FAQ](design-faq.md#is-the-gateway-api-or-the-ingress-api-the-main-path).

**The chart never creates the Gateway.** A Gateway holds the public listener, the public certificate
and the load balancer, and is shared by every application the cluster exposes, so it belongs to
whoever runs the cluster — see [the design FAQ](design-faq.md#does-the-chart-create-the-gateway).

## Ingress is kept for clusters without the Gateway API

**`ingress.enabled` renders a `networking.k8s.io/v1` Ingress**, with `ingress.className`,
`ingress.hosts`, `ingress.tls` and `ingress.annotations` as every chart spells them. A cluster whose
controller implements only Ingress, as many do, still exposes the server, and a deployment moving to
the Gateway API may run both at once while it moves.

**No template branches on the cluster's version.** The oldest Kubernetes the chart supports is the
`kubeVersion` of `Chart.yaml`, and every API the chart renders is available from it.

## The server is reachable only through its gateway

**`networkPolicy.enabled` renders a NetworkPolicy admitting to the server's port only the peers
`networkPolicy.from` lists** — the pods of the gateway or the ingress controller, by namespace and
pod selectors. Naming a proxy for the address a request came from is [a promise that the server is
only reachable through
it](https://github.com/sympauthy/sympauthy/blob/main/docs/design/security-context.md#what-is-believed-and-on-whose-word),
and the server cannot check that promise; the policy is what has the cluster keep it.

**It is off by default, and refused enabled with no peer.** The peers are the cluster's controller,
which the chart cannot guess, and a policy with none would close the server to its own gateway.

**Egress is not restricted.** The server reaches its database, its mail server, its identity
providers and its collector, which only the deployment knows.

## The address a request came from

**The chart writes no `advanced.security-context.ip`.** The operator names the gateway in `config`,
as [the server
asks](https://github.com/sympauthy/sympauthy/blob/main/docs/design/security-context.md#the-address);
the chart's part is the NetworkPolicy above, and an example per topology writing the value.

**The gateway sees the caller only if the load balancer in front of it passes the address on.** A
cloud load balancer reaching the gateway's Service through every node replaces the caller's address
with a node's, unless that Service has `externalTrafficPolicy: Local` or the load balancer speaks
the PROXY protocol to the gateway. That Service is the gateway's, not the chart's, and the examples
say what to set on it.

**A gateway built on Envoy can name no proxy today.** Envoy Gateway, Istio, kgateway and Contour
append to `X-Forwarded-For` and set no header the server reads, so behind one the address recorded
is the gateway's own; [sympauthy/sympauthy#946](https://github.com/sympauthy/sympauthy/issues/946)
closes that in the server.

## Each topology the documentation names has an example

**`examples/` holds a values file per topology the Kubernetes guide of the public documentation
names**: a gateway implementation or an ingress controller, and where TLS ends behind it. Each
writes `server.ssl.termination`, the proxy named for the address, the NetworkPolicy's peers and the
controller's re-encrypting settings, so an operator copies a file that installs. The local checks
render every one of them, so an example the chart stops accepting fails before it is released.

## What implements it

**`templates/service.yaml`, `templates/httproute.yaml`, `templates/ingress.yaml` and
`templates/networkpolicy.yaml`** render the four objects, and `examples/` holds the values files.

## What this document does not settle

**The address behind an Envoy-based gateway**, until
[sympauthy/sympauthy#946](https://github.com/sympauthy/sympauthy/issues/946) is settled.

**An egress policy.** None is rendered, and a deployment restricting egress writes its own.

**Which topologies the public documentation names.** That is the Kubernetes guide's own, in
`sympauthy/sympauthy.github.io`, and the examples follow it.

---

← [How the chart works](index.md)
