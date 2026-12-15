{{- define "kubevirt-redfish.routeHost" -}}
{{- .Values.routeHost | default (printf "redfish-%s.%s" .Release.Namespace .Values.routeDomain) -}}
{{- end -}}

{{- define "kubevirt-redfish.labels" -}}
app.kubernetes.io/name: kubevirt-redfish
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "kubevirt-redfish.selectorLabels" -}}
app.kubernetes.io/name: kubevirt-redfish
app.kubernetes.io/component: server
{{- end -}}

{{/* content of config.yaml: .Values.config, strings templated */}}
{{- define "kubevirt-redfish.config" -}}
{{- range .Values.config.authentication.users -}}
{{- if or (not .username) (not .chassis) -}}
{{- fail "config.authentication.users: username and chassis are required (lists are replaced as a whole, use a values file instead of --set)" -}}
{{- end -}}
{{- if not (.password | default dict).hash -}}
{{- fail (printf "config.authentication.users: password.hash is required for user %q (bcrypt hash, see README.md)" .username) -}}
{{- end -}}
{{- end -}}
{{- tpl (toYaml .Values.config) . -}}
{{- end -}}

{{- define "kubevirt-redfish.port" -}}
{{- .Values.config.server.port | default 8443 -}}
{{- end -}}
