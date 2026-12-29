# TLS

Where TLS ends between the gateway and the server, the certificate the server answers HTTPS with,
and how the gateway is told to check it. What the server does with a certificate — which keys it
serves, how it reads a renewal, what it answers while one is refused — is [the server's own
design](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md), and this document
says only what the chart renders around it. The route the gateway reaches the server through is
[exposure](exposure.md)'s.

## Where TLS ends is read from the configuration

**The chart reads `server.ssl.termination` from `config`, and renders what that value asks of
Kubernetes.** Every deployment writes it, as [the server
requires](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#the-configuration-says-where-tls-ends),
and the chart takes the operator's word rather than asking for it again — see [the design
FAQ](design-faq.md#is-where-tls-ends-a-value-of-the-charts). It decides the scheme of the probes and
of the Service, whether a certificate is mounted, and whether the gateway is told to check one.

**A value missing from `config`, or holding another word, is read as `server`.** That is how [the
server reads
it](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#the-configuration-says-where-tls-ends),
so the probes ask in the scheme the server answers in, and the operator reads in the server's log
that the value is missing rather than in a probe failing for another reason.

## Re-encrypting at the gateway is the main path

**TLS ends at the server, and the gateway re-encrypts to it.** In a cluster every workload reaches
every other by default, which is where [the reverse proxy
guide](https://sympauthy.github.io/deploy/reverse_proxy/#_2-choose-where-tls-ends) has TLS end at
the server: the gateway ends the user's TLS with the certificate of the public URL, and opens TLS of
its own to the server, checking the server's certificate against a private authority and the name
of its Service. The address header still reaches the server, since the gateway reads the request.

**A service mesh that refuses plain HTTP to the server is the other path.** The deployment writes
`proxy`, the mesh encrypts the hop, and the chart renders nothing for TLS.

**TLS passthrough is not rendered**, because the address a request came from is lost through it —
see [the design FAQ](design-faq.md#is-tls-passthrough-rendered).

## The certificate is issued by cert-manager

**`tls.certificate.enabled` renders a cert-manager `Certificate` for the names of the server's
Service**: the Service's own name, then with its namespace, with `.svc`, and with the cluster
domain, which `tls.certificate.clusterDomain` gives. The issuer is the operator's, named by
`tls.certificate.issuerRef` — typically a CA issuer of the cluster's private authority, since no
public authority issues a certificate for a Service name. cert-manager writes it to a Secret named
after the release, and renews it there.

**The private key is cert-manager's default.** An RSA key of 2048 bits is one [the server
serves](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#the-certificate-and-its-key-are-pem-files),
and the chart passes no key setting through.

**A deployment issuing its certificate otherwise names its Secret with `tls.existingSecret`.** A
`kubernetes.io/tls` Secret is mounted as the chart's own would be. With neither, the chart mounts no
certificate and writes no path, and a deployment mounting one through `volumes` writes the paths in
`config` itself.

## The certificate is mounted as a directory

**The Secret is mounted as a directory at `/etc/sympauthy/tls`, never through `subPath`.** The
kubelet updates a renewed Secret by swapping the directory's link, and [a `subPath` mount never sees
it](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#a-renewed-certificate-is-served-without-a-restart);
the server reads the files again on its own period, so a renewal is served without a restart.

**The chart writes `server.ssl.certificate-path` and `server.ssl.key-path` as environment variables
naming `tls.crt` and `tls.key` there, and only under `server`.** Only the chart knows where it
mounted them, as [configuration](configuration.md#what-the-chart-reads-from-the-configuration)
holds; under `proxy` and `none` the server [refuses either key as
unnecessary](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#the-certificates-keys-follow-where-tls-ends),
so they are not written there.

## The gateway is told to check the certificate

**Behind an `HTTPRoute`, the chart renders a `BackendTLSPolicy` for the server's Service.** It is
`gateway.networking.k8s.io/v1`, in the standard channel since Gateway API v1.4, and has the gateway
open TLS to the server and check its certificate against the name `<service>.<namespace>.svc` and
the authority `tls.backendTLSPolicy.caCertificateRefs` names — a ConfigMap holding the private
authority's certificate, such as trust-manager writes from cert-manager's issuer.

**An `HTTPRoute` under `server` with no authority named is refused when the chart renders.** The
gateway would then speak plain HTTP to a server answering only HTTPS, and every request would fail
at the gateway with nothing in the server's log to say why.

**Behind an Ingress, re-encrypting is each controller's own annotations**, on the Ingress or on the
Service, since the Ingress API has none. The operator writes them in `ingress.annotations` or
`service.annotations`, and [the examples](exposure.md#each-topology-the-documentation-names-has-an-example)
show them for each controller.

## The probes and the Service follow the scheme

**Under `server`, the probes ask over HTTPS.** The kubelet does not check the certificate, so a
server answering with [the certificate it signed
itself](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#a-file-the-server-cannot-serve)
is still reached, and reports itself unready.

**The Service's port is named, and its `appProtocol` set, after the scheme the server answers**:
`https` under `server`, `http` otherwise. A gateway or a mesh reads `appProtocol` to choose how it
speaks to the server.

## What implements it

**`templates/certificate.yaml` and `templates/backendtlspolicy.yaml` render the two objects**, and
the helper in `templates/_helpers.tpl` reading `server.ssl.termination` is what every template
asking where TLS ends calls. `templates/deployment.yaml` mounts the Secret, writes the paths and sets the
probes' scheme; `templates/service.yaml` names the port.

## What this document does not settle

**TLS passthrough.** No `TLSRoute` is rendered, and a deployment wanting one writes it itself.

**A publicly trusted certificate for the hop.** `BackendTLSPolicy` can check against the system's
authorities, and the chart offers only a private one.

**A client certificate from the gateway.** The server [asks for
none](https://github.com/sympauthy/sympauthy/blob/main/docs/design/ssl.md#what-this-document-does-not-settle),
and the chart renders none.

**The private authority itself.** The cert-manager issuer and the ConfigMap holding its certificate
are the cluster's, and the chart renders neither.

**Whether a controller's annotations re-encrypt.** The chart does not check them, and a wrong one is
found by the gateway failing to reach the server.

---

← [How the chart works](index.md)
