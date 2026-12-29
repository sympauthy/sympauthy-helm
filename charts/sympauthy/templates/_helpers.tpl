{{/*
Name of the chart, unless nameOverride replaces it.
*/}}
{{- define "sympauthy.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Full name of the objects the chart renders.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
*/}}
{{- define "sympauthy.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Name and version of the chart
*/}}
{{- define "sympauthy.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Labels every object carries.
*/}}
{{- define "sympauthy.labels" -}}
helm.sh/chart: {{ include "sympauthy.chart" . }}
{{ include "sympauthy.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Labels selecting the server's pods.
*/}}
{{- define "sympauthy.selectorLabels" -}}
app.kubernetes.io/name: {{ include "sympauthy.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
ServiceAccount the pods run as.
*/}}
{{- define "sympauthy.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "sympauthy.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Where TLS ends, read from server.ssl.termination in config as the server reads it: `proxy` and `none`
as written, anything else, or nothing, as `server`.
*/}}
{{- define "sympauthy.tlsTermination" -}}
{{- $termination := include "sympauthy.configValue" (dict "map" .Values.config "key" (list "server" "ssl" "termination")) }}
{{- if has $termination (list "proxy" "none") }}
{{- $termination }}
{{- else }}
{{- "server" }}
{{- end }}
{{- end }}

{{/*
A key of the server's configuration, given as its segments, read from a map however the YAML spells
it: nested, dotted, or any mix of the two, as Micronaut reads it. Empty when the key is missing, or
sits under a value that is not a map.
*/}}
{{- define "sympauthy.configValue" -}}
{{- $map := .map }}
{{- $key := .key }}
{{- $found := "" }}
{{- range $i := until (len $key) }}
{{- $prefix := join "." (slice $key 0 (add1 $i)) }}
{{- if and (not $found) (hasKey $map $prefix) }}
{{- $value := get $map $prefix }}
{{- if eq (add1 $i) (len $key) }}
{{- if not (kindIs "map" $value) }}
{{- $found = toString $value }}
{{- end }}
{{- else if kindIs "map" $value }}
{{- $found = include "sympauthy.configValue" (dict "map" $value "key" (slice $key (add1 $i))) }}
{{- end }}
{{- end }}
{{- end }}
{{- $found }}
{{- end }}

{{/*
Scheme the server answers on its port, which names the Service's port: `https` when TLS ends at the
server, `http` otherwise.
*/}}
{{- define "sympauthy.scheme" -}}
{{- if eq (include "sympauthy.tlsTermination" .) "server" }}
{{- "https" }}
{{- else }}
{{- "http" }}
{{- end }}
{{- end }}

{{/*
Secret holding the certificate the server answers HTTPS with, empty when the chart mounts none.
*/}}
{{- define "sympauthy.tlsSecretName" -}}
{{- if eq (include "sympauthy.tlsTermination" .) "server" }}
{{- if .Values.tls.existingSecret }}
{{- .Values.tls.existingSecret }}
{{- else if .Values.tls.certificate.enabled }}
{{- printf "%s-tls" (include "sympauthy.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Name of the ConfigMap holding the server's plain configuration.
*/}}
{{- define "sympauthy.configMapName" -}}
{{- printf "%s-config" (include "sympauthy.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the Secret holding the server's secret configuration.
*/}}
{{- define "sympauthy.secretName" -}}
{{- printf "%s-secret-config" (include "sympauthy.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
MICRONAUT_CONFIG_FILES: the files the chart mounts, in order, the plain configuration first, then the
chart's Secret, then the operator's.
*/}}
{{- define "sympauthy.configFiles" -}}
{{- $files := list }}
{{- if .Values.config }}
{{- $files = append $files "/etc/sympauthy/config/application.yml" }}
{{- end }}
{{- if .Values.secretConfig }}
{{- $files = append $files "/etc/sympauthy/secret-config/application.yml" }}
{{- end }}
{{- if .Values.existingSecret }}
{{- $files = append $files "/etc/sympauthy/existing-secret/application.yml" }}
{{- end }}
{{- join "," $files }}
{{- end }}
