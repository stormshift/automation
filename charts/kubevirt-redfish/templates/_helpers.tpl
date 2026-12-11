{{- define "kubevirt-redfish.fullname" -}}
{{- if contains .Chart.Name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "kubevirt-redfish.secretName" -}}
{{- printf "%s-secret" (include "kubevirt-redfish.fullname" .) -}}
{{- end -}}

{{- define "kubevirt-redfish.chassisName" -}}
{{- .Values.chassisName | default .Release.Namespace -}}
{{- end -}}

{{- define "kubevirt-redfish.routeHost" -}}
{{- .Values.routeHost | default (printf "redfish-%s.%s" .Release.Namespace .Values.routeDomain) -}}
{{- end -}}

{{- define "kubevirt-redfish.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version }}
{{- end -}}

{{- define "kubevirt-redfish.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/component: server
{{- end -}}

{{/*
Resolve password + config.yaml once per render and cache it in .Values._state
(used by secret.yaml and deployment.yaml, must be identical in both).

- password: explicit > existing secret > random
- bcrypt uses a random salt: the existing config.yaml is reused as long as
  config (without hash) + password are unchanged, otherwise every upgrade
  would change the secret and restart the pod.
*/}}
{{- define "kubevirt-redfish.state" -}}
{{- if not (hasKey .Values "_state") -}}
{{- $existing := lookup "v1" "Secret" .Release.Namespace (include "kubevirt-redfish.secretName" .) | default dict -}}
{{- $data := $existing.data | default dict -}}
{{- $annotations := ($existing.metadata | default dict).annotations | default dict -}}
{{- $password := .Values.password | default (index $data "password" | default "" | b64dec) | default (randAlphaNum 24) -}}
{{- $config := include "kubevirt-redfish.config" . -}}
{{- $checksum := printf "%s%s" $config $password | sha256sum -}}
{{- $configYaml := "" -}}
{{- if and (eq (index $annotations "kubevirt-redfish/config-checksum" | default "") $checksum) (hasKey $data "config.yaml") -}}
{{- $configYaml = index $data "config.yaml" | b64dec -}}
{{- else -}}
{{- $hash := htpasswd .Values.username $password | trimPrefix (printf "%s:" .Values.username) -}}
{{- $configYaml = replace "__PASSWORD_HASH__" $hash $config -}}
{{- end -}}
{{- $_ := set .Values "_state" (dict "password" $password "configYaml" $configYaml "checksum" $checksum) -}}
{{- end -}}
{{- end -}}

{{/* config.yaml with placeholder __PASSWORD_HASH__ */}}
{{- define "kubevirt-redfish.config" -}}
server:
  host: "0.0.0.0"
  port: 8443
  tls:
    enabled: false
system_id_convention: "enhanced"
chassis:
  - name: {{ include "kubevirt-redfish.chassisName" . | quote }}
    namespace: {{ .Release.Namespace | quote }}
    service_account: {{ include "kubevirt-redfish.fullname" . | quote }}
authentication:
  users:
    - username: {{ .Values.username | quote }}
      password:
        hash: "__PASSWORD_HASH__"
      chassis: [{{ include "kubevirt-redfish.chassisName" . | quote }}]
datavolume:
  storage_class: {{ .Values.datavolume.storageClass | quote }}
  storage_size: {{ .Values.datavolume.size | quote }}
{{- end -}}
