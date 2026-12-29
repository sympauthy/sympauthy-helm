# How the chart works

What the chart is and how each of its parts works, a document per part. This is the design
documentation, written the way [the design documentation
standard](../standards/docs-design-standard.md) asks: what the part does, what a reader has to open
to change it, and why it was settled that way. The rules a change is held to are the other kind —
[how the code is written](../standards/index.md).

- **[Configuration](configuration.md)** — the shape of the values, how the server's configuration
  reaches it unchanged, and what the chart reads from it.
- **[Workload](workload.md)** — the Deployment running the server: its image, its replicas, its
  probes, its security context and how it rides out a disruption.
- **[Exposure](exposure.md)** — the Service, the `HTTPRoute` or Ingress reaching it, the
  NetworkPolicy keeping every other workload out, and the address a request came from.
- **[TLS](tls.md)** — where TLS ends, the cert-manager certificate the server answers HTTPS with,
  and the `BackendTLSPolicy` having the gateway check it.
- **[Design FAQ](design-faq.md)** — the options that lost, and why.

---

← [Documentation](../index.md)
