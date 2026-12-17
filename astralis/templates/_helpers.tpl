{{/*
Expand the name of the chart.
*/}}
{{- define "fides.name" -}}
  {{- .Chart.Name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
The prefix for every resource name: fullnameOverride, or the release name.
*/}}
{{- define "fides.base" -}}
  {{- default .Release.Name .Values.fullnameOverride | trunc 40 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the Fides webserver Deployment and Service.
*/}}
{{- define "fides.fullname" -}}
  {{- printf "%s-fides" (include "fides.base" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Prefix for the Fides worker Deployments.
*/}}
{{- define "fides.worker.fullname" -}}
  {{- printf "%s-worker" (include "fides.base" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of one Privacy Center. Takes (list $ (dict "name" <name>)).
*/}}
{{- define "fides.privacyCenter.fullname" -}}
  {{- $ := index . 0 }}
  {{- $name := index . 1 }}
  {{- printf "%s-pc-%s" (include "fides.base" $) $name.name | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the Astralis UI Deployment and Service.
*/}}
{{- define "fides.astralis.fullname" -}}
  {{- printf "%s-astralis-ui" (include "fides.base" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Name of the ClamAV ICAP scanner Deployment, Service and PVC.
*/}}
{{- define "fides.attachmentScanner.fullname" -}}
  {{- printf "%s-clamav-icap" (include "fides.base" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "fides.hooks.s3Setup.install.fullname" -}}
  {{- printf "%s-s3-setup" (include "fides.base" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "fides.chart" -}}
  {{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
The Docker tag from which to pull the Fides image.
*/}}
{{- define "fides.dockerTag" -}}
{{- .Values.fides.image.tag | default .Chart.AppVersion }}
{{- end }}

{{/*
Compose a `-slim` tag from `fides.dockerTag`: append `-slim` unless the tag
already ends in it, inserting it before any `@sha256:` digest so the result
stays a valid image reference (`nightly@sha256:abc` becomes
`nightly-slim@sha256:abc`, not the invalid `nightly@sha256:abc-slim`).
*/}}
{{- define "fides.dockerTagWithSlim" -}}
{{- $parts := splitList "@" (include "fides.dockerTag" .) -}}
{{- $base := first $parts -}}
{{- if not (hasSuffix "-slim" $base) -}}
{{- $base = printf "%s-slim" $base -}}
{{- end -}}
{{- if gt (len $parts) 1 -}}
{{- printf "%s@%s" $base (join "@" (rest $parts)) -}}
{{- else -}}
{{- $base -}}
{{- end -}}
{{- end }}

{{/*
Render a fides image reference, picking the slim or non-slim variant.
Prefers an explicit `fides.image.slimTag` when present, since a digest pinned
slim image has its own digest; otherwise composes a `-slim` tag from
`fides.dockerTag`.
Usage: {{ include "fides.fidesImageRef" (dict "ctx" . "useSlim" true) }}
*/}}
{{- define "fides.fidesImageRef" -}}
{{- $ctx := .ctx -}}
{{- $repo := $ctx.Values.fides.image.repository -}}
{{- if .useSlim -}}
  {{- if $ctx.Values.fides.image.slimTag -}}
    {{- printf "%s:%s" $repo $ctx.Values.fides.image.slimTag -}}
  {{- else -}}
    {{- printf "%s:%s" $repo (include "fides.dockerTagWithSlim" $ctx) -}}
  {{- end -}}
{{- else -}}
  {{- printf "%s:%s" $repo (include "fides.dockerTag" $ctx) -}}
{{- end -}}
{{- end }}

{{/*
Define a named template for component labels that accepts a parameter
Usage: {{ include "fides.component.label" "fides-worker" }}
*/}}
{{- define "fides.component.label" -}}
app.kubernetes.io/component: {{ . }}
{{- end }}

{{/*
Common Kubernetes labels
*/}}
{{- define "fides.labels" -}}
helm.sh/chart: {{ include "fides.chart" . }}
{{ include "fides.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Base Selector labels
*/}}
{{- define "fides.selectorLabels" -}}
app.kubernetes.io/name: {{ include "fides.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Fides Webserver Selector labels
*/}}
{{- define "fides.webserver.selectorLabels" -}}
{{ include "fides.selectorLabels" . }}
{{ include "fides.component.label" "fides" }}
{{- end }}

{{/*
Fides Worker Selector labels
*/}}
{{- define "fides.worker.selectorLabels" -}}
{{ include "fides.selectorLabels" . }}
{{ include "fides.component.label" "fides-worker" }}
{{- end }}

{{/*
Fides Temporal Worker Selector labels
*/}}
{{- define "fides.temporalWorker.selectorLabels" -}}
{{ include "fides.selectorLabels" . }}
{{ include "fides.component.label" "temporal-worker" }}
{{- end }}

{{/*
Fides S3 Setup job labels
*/}}
{{- define "fides.hooks.s3Setup.install.labels" -}}
{{ include "fides.selectorLabels" . }}
{{ include "fides.component.label" "fides-s3-setup" }}
{{- end }}

{{/*
Fides Privacy Center Selector labels
*/}}
{{- define "fides.privacyCenter.selectorLabels" -}}
{{- $ := index . 0 }}
{{- $name := index . 1 }}
{{ include "fides.selectorLabels" $ }}
{{ include "fides.component.label" "fides-privacy-center" }}
fid.es/privacy-center: {{ $name.name }}
{{- end }}

{{/*
Fides Astralis UI Selector labels
*/}}
{{- define "fides.astralis.selectorLabels" -}}
{{ include "fides.selectorLabels" . }}
{{ include "fides.component.label" "astralis" }}
{{- end }}

{{/*
ClamAV ICAP scanner Selector labels
*/}}
{{- define "fides.attachmentScanner.selectorLabels" -}}
{{ include "fides.selectorLabels" . }}
{{ include "fides.component.label" "clamav-icap" }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "fides.serviceAccountName" -}}
  {{- if .Values.fides.serviceAccount.name }}
    {{- .Values.fides.serviceAccount.name }}
  {{- else }}
    {{- include "fides.fullname" . }}
  {{- end }}
{{- end }}

{{/*
Control the deployment strategy
*/}}
{{- define "fides.deploymentStrategy" -}}
type: {{ .Values.deploymentStrategy }} # Recreate or RollingUpdate
{{- if (eq .Values.deploymentStrategy "RollingUpdate") }}
rollingUpdate:
  maxSurge: 1
  maxUnavailable: 0
{{- end }}
{{- end }}

{{/*
The Redis CA mount and volume, as list items, when redis.caSecretName is set.
*/}}
{{- define "fides.redisCa.path" -}}/etc/fides-redis-ca{{- end }}
{{- define "fides.redisCa.volumeMount" -}}
{{- if .Values.fides.configuration.redis.caSecretName }}
- name: redis-ca
  mountPath: {{ include "fides.redisCa.path" . }}
  readOnly: true
{{- end }}
{{- end }} # define
{{- define "fides.redisCa.volume" -}}
{{- with .Values.fides.configuration.redis.caSecretName }}
- name: redis-ca
  secret:
    secretName: {{ . }}
{{- end }}
{{- end }} # define

{{/*
Pod scheduling fields shared by every Deployment.
*/}}
{{- define "fides.scheduling" -}}
{{- with .Values.nodeSelector }}
nodeSelector:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- with .Values.tolerations }}
tolerations:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- with .Values.affinity }}
affinity:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}

{{/*
List of CORS origins, concatenated, deduplicated, and formatted.
*/}}
{{- define "fides.corsOrigins" -}}
{{- $cors := list (printf "https://%s" (include "fides.externalHostname" .) | quote) }}
{{- range include "fides.privacyCenters" . | fromJsonArray }}
  {{- $cors = printf "https://%s" (include "fides.privacyCenter.hostname" .) | quote | append $cors }}
{{- end }}
{{- range (.Values.fides.configuration.security.cors.origins | compact) }}
  {{- $cors = . | quote | append $cors }}
{{- end }}
{{- $cors = $cors | uniq }}
{{- printf "[%s]" (join "," $cors) }}
{{- end }}

{{/*
The set of environment variables for Fides and workers
*/}}
{{- define "fides.baseEnv" -}}
- name: FIDES__SECURITY__CORS_ORIGINS
  value: {{ include "fides.corsOrigins" . | squote }}
{{- with .Values.fides.configuration }}
{{ with .features.compass }}
{{- if .enabled }}
- name: FIDESPLUS__DICTIONARY__ENABLED
  value: {{ .enabled | quote }}
- name: FIDESPLUS__DICTIONARY__DICTIONARY_SERVICE_URL
  value: {{ .url }}
{{- with .secretName }}
- name: FIDESPLUS__DICTIONARY__DICTIONARY_SERVICE_API_KEY
  valueFrom:
    secretKeyRef:
      name: {{ . }}
      key: FIDESPLUS__DICTIONARY__DICTIONARY_SERVICE_API_KEY
{{- end }}
{{- end }} # if compass enabled
{{- end }} # with
{{ with .features.sendgrid }}
{{- if .enabled }}
- name: FIDESPLUS__SENDGRID__EMAIL_FROM
  value: {{ .emailFrom | quote }}
{{- if .eventWebhookPublicKey }}
- name: FIDESPLUS__SENDGRID__EVENT_WEBHOOK_PUBLIC_KEY
  value: {{ .eventWebhookPublicKey | quote }}
{{- end }}
{{- if .inboundWebhookPublicKey }}
- name: FIDESPLUS__SENDGRID__INBOUND_WEBHOOK_PUBLIC_KEY
  value: {{ .inboundWebhookPublicKey | quote }}
{{- end }}
- name: FIDESPLUS__SENDGRID__API_KEY
  valueFrom:
    secretKeyRef:
      name: {{ required "fides.configuration.features.sendgrid.secretName is required when sendgrid is enabled" .secretName }}
      key: FIDESPLUS__SENDGRID__API_KEY
{{- /* Optional: the Secret carries it only once Inbound Parse is set up. */}}
- name: FIDESPLUS__SENDGRID__INBOUND_WEBHOOK_CREDENTIAL
  valueFrom:
    secretKeyRef:
      name: {{ .secretName }}
      key: FIDESPLUS__SENDGRID__INBOUND_WEBHOOK_CREDENTIAL
      optional: true
{{- end }} # if sendgrid enabled
{{- end }} # with
# Database
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__DATABASE__ENABLED") }}
- name: FIDES__DATABASE__API_ENGINE_POOL_SIZE
  value: {{ .database.apiEngine.poolSize | quote }}
- name: FIDES__DATABASE__API_ENGINE_MAX_OVERFLOW
  value: {{ .database.apiEngine.maxOverflow | quote }}
- name: FIDES__DATABASE__TASK_ENGINE_POOL_SIZE
  value: {{ .database.taskEngine.poolSize | quote }}
- name: FIDES__DATABASE__TASK_ENGINE_MAX_OVERFLOW
  value: {{ .database.taskEngine.maxOverflow | quote }}
- name: FIDES__DATABASE__DB
  valueFrom:
    secretKeyRef:
      name: {{ .database.secretName }}
      key: DB_DATABASE
- name: FIDES__DATABASE__SERVER
  valueFrom:
    secretKeyRef:
      name: {{ .database.secretName }}
      key: DB_HOST
- name: FIDES__DATABASE__READONLY_SERVER
  valueFrom:
    secretKeyRef:
      name: {{ .database.secretName }}
      key: DB_READER_HOST
      optional: true
- name: FIDES__DATABASE__USER
  valueFrom:
    secretKeyRef:
      name: {{ .database.secretName }}
      key: DB_USERNAME
- name: FIDES__DATABASE__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ .database.secretName }}
      key: DB_PASSWORD
- name: FIDES__DATABASE__PORT
  valueFrom:
    secretKeyRef:
      name: {{ .database.secretName }}
      key: DB_PORT
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__DATABASE__PARAMS") }}
# Redis
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__REDIS__ENABLED") }}
- name: FIDES__REDIS__DB_INDEX
  value: {{ .redis.dbIndex | quote }}
- name: FIDES__REDIS__SSL
  value: {{ .redis.ssl | quote }}
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__REDIS__SSL_CERT_REQS") }}
{{- if .redis.caSecretName }}
- name: FIDES__REDIS__SSL_CA_CERTS
  value: {{ printf "%s/ca.crt" (include "fides.redisCa.path" .) }}
{{- end }}
- name: FIDES__REDIS__DEFAULT_TTL_SECONDS
  value: {{ .redis.defaultTTLDays | mul 86400 | quote }} # 86400 seconds in a day
- name: FIDES__REDIS__HOST
  valueFrom:
    secretKeyRef:
      name: {{ .redis.secretName }}
      key: REDIS_HOST
- name: FIDES__REDIS__PORT
  valueFrom:
    secretKeyRef:
      name: {{ .redis.secretName }}
      key: REDIS_PORT
- name: FIDES__REDIS__PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ .redis.secretName }}
      key: REDIS_PASSWORD
- name: FIDES__REDIS__USER
{{- if .redis.username }}
  value: {{ .redis.username | quote }}
{{- else }}
  valueFrom:
    secretKeyRef:
      name: {{ .redis.secretName }}
      key: REDIS_USER
      optional: true
{{- end }}
- name: FIDES__REDIS__READ_ONLY_ENABLED
  value: {{ .redis.readOnlyHost | quote }}
{{- if .redis.readOnlyHost }}
- name: FIDES__REDIS__READ_ONLY_HOST
  valueFrom:
    secretKeyRef:
      name: {{ .redis.secretName }}
      key: REDIS_READ_ONLY_HOST
{{- end }}
# Logging
- name: FIDES__LOGGING__LEVEL
  value: {{ .logging.level | quote }}
- name: FIDES__LOGGING__LOG_PII
  value: {{ .logging.logPII | quote }}
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__LOGGING__SERIALIZATION") }}
# Execution
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__EXECUTION__USE_DSR_3_0") }}
- name: FIDES__EXECUTION__STATE_POLLING_INTERVAL
  value: {{ .execution.statePollingIntervalSeconds | quote }}
- name: FIDES__EXECUTION__REQUEST_TASK_TTL
  value: {{ .execution.requestTaskTTLDays | mul 86400 | quote }}
- name: FIDES__EXECUTION__MASKING_STRICT
  value: {{ .execution.maskingStrict | quote }}
- name: FIDES__EXECUTION__REQUIRE_MANUAL_REQUEST_APPROVAL
  value: {{ .execution.requireManualRequestApproval | quote }}
- name: FIDES__EXECUTION__SUBJECT_IDENTITY_VERIFICATION_REQUIRED
  value: {{ .execution.identityVerification.required | quote }}
- name: FIDES__EXECUTION__DISABLE_CONSENT_IDENTITY_VERIFICATION
  value: {{ .execution.identityVerification.disableConsentIDVerification | quote }}
- name: FIDES__EXECUTION__ALLOW_CUSTOM_PRIVACY_REQUEST_FIELD_COLLECTION
  value: {{ .execution.customPrivacyRequestFields.allowCollection | quote }}
- name: FIDES__EXECUTION__ALLOW_CUSTOM_PRIVACY_REQUEST_FIELDS_IN_REQUEST_EXECUTION
  value: {{ .execution.customPrivacyRequestFields.allowExecution | quote }}
# Notifications
- name: FIDES__NOTIFICATIONS__NOTIFICATION_SERVICE_TYPE
  value: {{ .notifications.service | upper | default "MAILGUN" | quote }}
- name: FIDES__NOTIFICATIONS__SEND_REQUEST_COMPLETION_NOTIFICATION
  value: {{ .notifications.types.completion | quote }}
- name: FIDES__NOTIFICATIONS__SEND_REQUEST_RECEIPT_NOTIFICATION
  value: {{ .notifications.types.receipt | quote }}
- name: FIDES__NOTIFICATIONS__SEND_REQUEST_REVIEW_NOTIFICATION
  value: {{ .notifications.types.review | quote }}
# Security
- name: FIDES__SECURITY__IDENTITY_VERIFICATION_ATTEMPT_LIMIT
  value: {{ .execution.identityVerification.attemptLimit | quote }}
- name: FIDES__SECURITY__ENV
  value: {{ .security.env | default "prod" | quote }}
- name: FIDES__SECURITY__SUBJECT_REQUEST_DOWNLOAD_LINK_TTL_SECONDS
  value: {{ .security.subjectRequestDownloadLinkTTLDays | mul 86400 | quote }}
- name: FIDES__SECURITY__APP_ENCRYPTION_KEY
  valueFrom:
    secretKeyRef:
      name: {{ .security.secretName }}
      key: FIDES__SECURITY__APP_ENCRYPTION_KEY
- name: FIDES__SECURITY__DSR_TESTING_TOOLS_ENABLED
  value: {{ .security.dsrTestingToolsEnabled | quote}}
- name: FIDES__SECURITY__SUBJECT_REQUEST_DOWNLOAD_UI_ENABLED
  value: {{ .security.subjectRequestDownloadUiEnabled | quote }}
- name: FIDES__SECURITY__USER_INVITE_CODE_TTL_HOURS
  value: {{ .security.userInviteCodeTtlHours | quote }}
{{- /* dig, not .security.allowUsernamePasswordLogin: a values file may omit it, and direct access would nil-panic */ -}}
{{- if dig "allowUsernamePasswordLogin" false .security }}
- name: FIDES__SECURITY__ALLOW_USERNAME_PASSWORD_LOGIN
  value: "true"
{{- end }}
{{- /* dig, not .security.sso.allowedOrigins: a values file may omit security.sso, and direct access would nil-panic */ -}}
{{- $ssoAllowedOrigins := dig "sso" "allowedOrigins" list .security | compact }}
{{- if $.Values.astralis.enabled }}
{{- $ssoAllowedOrigins = append $ssoAllowedOrigins (printf "https://%s" (include "fides.astralis.hostname" $)) | uniq }}
{{- end }}
{{- with $ssoAllowedOrigins }}
- name: FIDES__SECURITY__SSO_ALLOWED_ORIGINS
  value: {{ . | toJson | squote }}
{{- end }}
# Admin UI
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__ADMIN_UI__ENABLED") }}
- name: FIDES__ADMIN_UI__URL
  value: {{ printf "https://%s" (include "fides.externalHostname" $) | quote }}
{{- /*
Access package completion emails link here rather than to a presigned S3 URL
signed at upload time.
*/ -}}
{{- with first (include "fides.privacyCenters" $ | fromJsonArray) }}
# Privacy Center
- name: FIDES__PRIVACY_CENTER__URL
  value: {{ include "fides.privacyCenter.url" . | quote }}
{{- end }}
# Consent
- name: FIDES__CONSENT__TCF_ENABLED
  value: {{ .features.consent.tcf | quote }}
- name: FIDES__CONSENT__AC_ENABLED
  value: {{ .features.consent.ac | quote }}
- name: FIDES__CONSENT__OVERRIDE_VENDOR_PURPOSES
  value: {{ .features.consent.overrideVendorPurposes | quote }}
- name: FIDES__CONSENT__ENABLE_TRANSLATIONS
  value: {{ .features.consent.translation.enabled | quote }}
- name: FIDES__CONSENT__ENABLE_OOB_TRANSLATIONS
  value: {{ .features.consent.translation.outOfTheBoxTranslationsEnabled | quote }}
# One setting drives the consent dashboard: the rollup fills it, the feature
# flag shows its tab. The flag is set only when on, so it is otherwise left to
# the fidesplus default.
- name: FIDES__CONSENT__METRICS_ROLLUP_ENABLED
  value: {{ .features.consent.metricsRollupEnabled | quote }}
{{- if .features.consent.metricsRollupEnabled }}
- name: FIDESPLUS__FEATURE_FLAGS__CONSENT_METRICS_DASHBOARD
  value: {{ .features.consent.metricsRollupEnabled | quote }}
{{- end }}
{{- with .features.attachmentScanning }}
{{- if .enabled }}
- name: FIDESPLUS__ATTACHMENT_SCANNING__ENABLED
  value: "true"
- name: FIDESPLUS__ATTACHMENT_SCANNING__ICAP_HOST
  value: {{ include "fides.attachmentScanner.fullname" $ }}
- name: FIDESPLUS__ATTACHMENT_SCANNING__ICAP_PORT
  value: "1344"
{{- end }} # if attachmentScanning enabled
{{- end }} # with
{{- with dig "license" "secretName" "" . }}
# License
- name: FIDESPLUS__LICENSE__KEY
  valueFrom:
    secretKeyRef:
      name: {{ . }}
      key: FIDESPLUS__LICENSE__KEY
{{- end }}
{{- with .features.detectionDiscovery}}
- name: FIDESPLUS__DETECTION_DISCOVERY__WEBSITE_MONITOR_ENABLED
  value: {{ .websiteMonitor.enabled | quote }}
{{ if .websiteMonitor.enabled }}
{{- with .websiteMonitor.secretName }}
- name: FIDESPLUS__DETECTION_DISCOVERY__WEBSITE_MONITOR_SERVICE_API_KEY
  valueFrom:
    secretKeyRef:
      name: {{ . }}
      key: FIDESPLUS__DETECTION_DISCOVERY__WEBSITE_MONITOR_SERVICE_API_KEY
{{- end }}
{{ if .websiteMonitor.url }}
- name: FIDESPLUS__DETECTION_DISCOVERY__WEBSITE_MONITOR_SERVICE_URL
  value: {{ .websiteMonitor.url | quote }}
{{- end }}
- name: FIDESPLUS__DETECTION_DISCOVERY__MONITOR_CELERY_TASKS_ENABLED
  value: "true"
{{- end }} # if websiteMonitor enabled
- name: FIDESPLUS__DETECTION_DISCOVERY__LLM_CLASSIFIER_ENABLED
  value: {{ .llmClassifier.enabled | quote }}
{{ if .llmClassifier.enabled }}
- name: FIDESPLUS__LLM__OPENROUTER_API_KEY
  valueFrom:
    secretKeyRef:
      name: {{ required "fides.configuration.features.detectionDiscovery.llmClassifier.secretName is required when the LLM classifier is enabled" .llmClassifier.secretName }}
      key: FIDESPLUS__LLM__OPENROUTER_API_KEY
{{- end }} # if llmClassifier enabled
{{- /* dig, not .contentClassification.enabled: a values file may omit it, and direct access would nil-panic */ -}}
{{- if dig "contentClassification" "enabled" false . }}
- name: FIDESPLUS__DETECTION_DISCOVERY__CONTENT_CLASSIFICATION_ENABLED
  value: {{ .contentClassification.enabled | quote }}
- name: FIDESPLUS__DETECTION_DISCOVERY__SAMPLING_PREVIEW_ENABLED
  value: {{ .contentClassification.enabled | quote }}
{{- end }} # if contentClassification enabled
{{- end }} # with
# Celery
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__CELERY__EVENT_QUEUE_PREFIX") }}
{{- include "fides.defaultEnv" (list .defaultEnv "FIDES__CELERY__TASK_DEFAULT_QUEUE") }}
# Root
- name: FIDES__DEV_MODE
  value: {{ .logging.devMode | quote }}
- name: FIDES__OAUTH_REDIRECT_URL
  value: {{ printf "https://%s/oauth/callback" (include "fides.externalHostname" $) | quote }}
- name: FIDESPLUS__GPP__ENABLED
  value: {{ .features.consent.gpp | quote }}
# Access control
- name: FIDESPLUS__ACCESS_POLICIES__AGENT_ENABLED
  value: {{ .features.accessControl.policyAgentEnabled | quote }}
- name: FIDESPLUS__ACCESS_PACKAGE__ENABLED
  value: {{ .features.accessControl.accessPackageEnabled | quote }}
{{- end }} # with
{{- with .Values.temporal }}
{{- if .worker.enabled }}
# Temporal
- name: FIDES__TEMPORAL__SERVER_URL
  value: {{ .serverUrl | quote }}
- name: FIDES__TEMPORAL__NAMESPACE
  value: {{ .namespace | quote }}
{{- with .uiUrl }}
- name: FIDES__TEMPORAL__UI_URL
  value: {{ . | quote }}
{{- end }}
- name: FIDES__EXECUTION__USE_TEMPORAL_WORKFLOW_ENGINE
  value: {{ .workflowEngine | toString | quote }}
{{- end }}
{{- end }}
{{- end }} # define

{{/*
The set of environment variables for Fides and workers
*/}}
{{- define "fides.webserver.env" -}}
{{- include "fides.env" . }}
- name: FIDES__CELERY__TASK_ALWAYS_EAGER
  value: {{ eq (include "fides.workers.enabled" .) "false" | quote }}
{{- end }} # define

{{/*
The set of environment variables for Fides and workers
*/}}
{{- define "fides.worker.env" -}}
{{- include "fides.env" . }}
- name: FIDES__CELERY__TASK_ALWAYS_EAGER
  value: {{ "true" | quote }}
{{- end }} # define

{{/*
The user's env, then the chart's own minus any name the user sets, so a user
value replaces a chart default instead of duplicating it.
*/}}
{{- define "fides.env" -}}
{{- $env := include "fides.additionalEnv" (dict "list" .Values.fides.configuration.additionalEnvVars "byName" .Values.fides.configuration.env) | fromJsonArray }}
{{- $names := list }}
{{- range $env }}
{{- $names = append $names .name }}
{{- end }}
{{- range include "fides.baseEnv" . | fromYamlArray }}
{{- if not (has .name $names) }}
{{- $env = append $env . }}
{{- end }}
{{- end }}
{{- toYaml $env }}
{{- end }} # define

{{/*
The name of the config map containing setup_defaults.py to configure Fides
*/}}
{{- define "fides.hooks.setup.scriptConfigmapName" -}}
{{- printf "%s-setup-script" (include "fides.base" .) | trunc 63 | trimSuffix "-" }}
{{- end }} # define

{{/*
The set of environment variables for the S3 Setup script
*/}}
{{- define "fides.hooks.setup.env" -}}
- name: FIDES_ENV__API_URL
  value: {{ printf "http://%s:8080/api/v1" (include "fides.fullname" .) }}
- name: FIDES_ENV__OAUTH_ROOT_CLIENT_ID
  valueFrom:
    secretKeyRef:
      name: {{ .Values.fides.configuration.security.secretName }}
      key: FIDES__SECURITY__OAUTH_ROOT_CLIENT_ID
- name: FIDES_ENV__OAUTH_ROOT_CLIENT_SECRET
  valueFrom:
    secretKeyRef:
      name: {{ .Values.fides.configuration.security.secretName }}
      key: FIDES__SECURITY__OAUTH_ROOT_CLIENT_SECRET
{{- end }} # define

{{/*
Whether Fides workers are enabled
*/}}
{{- define "fides.workers.enabled" -}}
{{ gt (len (include "fides.workers" . | fromJsonArray)) 0 }}
{{- end }} # define

{{/*
A default env map's entry for a name, where the template lists it, or nothing
once a values file has dropped it.
Usage: {{ include "fides.defaultEnv" (list .defaultEnv "NAME") }}
*/}}
{{- define "fides.defaultEnv" -}}
{{- $value := index (index . 0 | default dict) (index . 1) }}
{{- if not (kindIs "invalid" $value) }}
- name: {{ index . 1 }}
  value: {{ $value | toString | toYaml }}
{{- end }}
{{- end }} # define

{{/*
An env list with a map of name to value laid over it. A map entry replaces the
value of the list entry of that name where it stands, so $(VAR) references
keep working, and a new name is appended. Returns JSON.
Usage: {{ include "fides.additionalEnv" (dict "list" .additionalEnvVars "byName" .env) }}
*/}}
{{- define "fides.additionalEnv" -}}
{{- $byName := .byName | default dict }}
{{- range $name, $value := $byName }}
{{- if not (or (kindIs "invalid" $value) (kindIs "string" $value) (kindIs "bool" $value)) }}
{{- fail (printf "env %s must be a string or bool (quote it, or use --set-string), got %v" $name $value) }}
{{- end }}
{{- end }}
{{- $vars := list }}
{{- $listed := list }}
{{- range .list | default list }}
{{- $listed = append $listed .name }}
{{- if or (not (hasKey $byName .name)) (kindIs "invalid" (get $byName .name)) }}
{{- $vars = append $vars . }}
{{- else }}
{{- $vars = append $vars (dict "name" .name "value" (get $byName .name | toString)) }}
{{- end }}
{{- end }}
{{- range $name, $value := $byName }}
{{- if not (or (has $name $listed) (kindIs "invalid" $value)) }}
{{- $vars = append $vars (dict "name" $name "value" (toString $value)) }}
{{- end }}
{{- end }}
{{- toJson $vars }}
{{- end }} # define

{{/*
privacyCenters with privacyCentersByName deep merged into the entry of the same
name, which must exist. Unlike workers, nested maps such as configuration merge
too; a list replaces the entry's whole. A null or empty entry changes nothing.
Returns JSON.
*/}}
{{- define "fides.privacyCenters" -}}
{{- $byName := .Values.privacyCentersByName | default dict }}
{{- $listed := list }}
{{- range .Values.privacyCenters }}{{ $listed = append $listed (.name | toString) }}{{ end }}
{{- range $name, $override := $byName }}
{{- if not (has $name $listed) }}
{{- fail (printf "privacyCentersByName.%s names no privacy center" $name) }}
{{- end }}
{{- if and (kindIs "map" $override) (hasKey $override "name") }}
{{- fail (printf "privacyCentersByName.%s sets name; the key is the name" $name) }}
{{- end }}
{{- end }}
{{- $centers := list }}
{{- range .Values.privacyCenters }}
{{- $override := get $byName (.name | toString) }}
{{- if $override }}
{{- $centers = append $centers (include "fides.deepMerge" (list . $override) | fromJson) }}
{{- else }}
{{- $centers = append $centers . }}
{{- end }}
{{- end }}
{{- toJson $centers }}
{{- end }} # define

{{/*
The first map with the second laid over it, recursing into maps. A list in the
second replaces the first's whole. Returns JSON.
Usage: {{ include "fides.deepMerge" (list $base $override) | fromJson }}
*/}}
{{- define "fides.deepMerge" -}}
{{- $out := deepCopy (index . 0) }}
{{- range $key, $value := index . 1 }}
{{- $current := get $out $key }}
{{- if and (kindIs "map" $value) (kindIs "map" $current) }}
{{- $_ := set $out $key (include "fides.deepMerge" (list $current $value) | fromJson) }}
{{- else }}
{{- $_ := set $out $key $value }}
{{- end }}
{{- end }}
{{- toJson $out }}
{{- end }} # define

{{/*
workerConfiguration.workers with workersByName laid over it by name. An entry
replaces only the top level fields it sets, so unlike privacy centers a nested
map is replaced whole. A null or empty entry changes nothing; `enabled: false`
drops the worker. A new name adds a worker, and must give minCount, maxCount
and queues or excludeQueues, so a typo fails instead of deploying a worker with
no queues. Returns JSON.
*/}}
{{- define "fides.workers" -}}
{{- $byName := .Values.workerConfiguration.workersByName | default dict }}
{{- $listed := list }}
{{- range .Values.workerConfiguration.workers }}{{ $listed = append $listed .name }}{{ end }}
{{- range $name, $override := $byName }}
{{- if and (kindIs "map" $override) (hasKey $override "name") }}
{{- fail (printf "workerConfiguration.workersByName.%s sets name; the key is the name" $name) }}
{{- end }}
{{- if and $override (not (has $name $listed)) (ne (get $override "enabled" | toString) "false") }}
{{- if not (and (hasKey $override "minCount") (hasKey $override "maxCount") (or (hasKey $override "queues") (hasKey $override "excludeQueues"))) }}
{{- fail (printf "workerConfiguration.workersByName.%s names no worker and is missing minCount, maxCount or queues to define one" $name) }}
{{- end }}
{{- end }}
{{- end }}
{{- $workers := list }}
{{- range .Values.workerConfiguration.workers }}
{{- $override := get $byName .name }}
{{- if not $override }}
{{- $workers = append $workers . }}
{{- else if ne (get $override "enabled" | toString) "false" }}
{{- $worker := deepCopy . }}
{{- range $field, $value := omit $override "enabled" }}
{{- $_ := set $worker $field $value }}
{{- end }}
{{- $workers = append $workers $worker }}
{{- end }}
{{- end }}
{{- range $name, $worker := $byName }}
{{- if and $worker (not (has $name $listed)) (ne (get $worker "enabled" | toString) "false") }}
{{- $workers = append $workers (merge (dict "name" $name) (omit $worker "enabled")) }}
{{- end }}
{{- end }}
{{- toJson $workers }}
{{- end }} # define

{{/*
Whether any worker scales between minCount and maxCount, which needs KEDA.
*/}}
{{- define "fides.workers.autoscaled" -}}
{{- $scaled := false }}
{{- range include "fides.workers" . | fromJsonArray }}
{{- if ne (.minCount | int) (.maxCount | int) }}
{{- $scaled = true }}
{{- end }}
{{- end }}
{{- $scaled }}
{{- end }} # define

{{- define "fides.externalHostname" -}}
{{- required "fides.hostname is required" .Values.fides.hostname }}
{{- end }} # define

{{/*
A privacy center's hostname. Takes that privacy center's entry from
`fides.privacyCenters`.
*/}}
{{- define "fides.privacyCenter.hostname" -}}
{{- required (printf "privacyCenters[%s].hostname is required" (toString .name)) .hostname }}
{{- end }} # define

{{/*
The external URL of one privacy center. The privacy center advertises this as
its own URL and Fides builds access package links from it, so the two have to
agree; take both from here. Takes that privacy center's entry.
*/}}
{{- define "fides.privacyCenter.url" -}}
{{- printf "https://%s" (include "fides.privacyCenter.hostname" .) }}
{{- end }} # define

{{/*
The path a privacy center's probes and load balancer health checks request.
`/` renders the home page, which looks up the property on Fides, so releases
from 3.4.0, the first to serve `/api/health`, get that instead. Prerelease and
non-version tags keep `/`, since they may predate it. Takes (list $ privacyCenter).
*/}}
{{- define "fides.privacyCenter.healthPath" -}}
{{- $root := index . 0 }}
{{- $tag := regexReplaceAll "@.*$" (toString ((index . 1).image.tag | default $root.Chart.AppVersion)) "" }}
{{- if and (regexMatch "^[0-9]+\\.[0-9]+\\.[0-9]+$" $tag) (semverCompare ">=3.4.0" $tag) -}}
/api/health
{{- else -}}
/
{{- end }}
{{- end }} # define

{{- define "fides.astralis.hostname" -}}
{{- required "astralis.hostname is required when astralis.enabled is true" .Values.astralis.hostname }}
{{- end }} # define

{{/*
Create the name of the config map to store the worker fides.toml file.
*/}}
{{- define "fides.worker.tomlConfigMapName" -}}
{{ printf "%s-worker-toml" (include "fides.base" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Validates that all worker types have unique names. Fails if duplicate names are found.
"temporal" is reserved: the temporal worker renders "<worker.fullname>-temporal", which is
exactly what "<worker.fullname>-<name>" renders for a Celery worker named "temporal".
Reserved unconditionally, so enabling temporal.worker later can never break an existing list.
*/}}
{{- define "fides.worker.validateUniqueNames" -}}
{{- $names := dict }}
{{- range include "fides.workers" . | fromJsonArray }}
{{- if eq .name "temporal" }}
{{- fail "Worker name 'temporal' is reserved by the temporal worker: the Deployment names would collide. Rename this worker." }}
{{- end }}
{{- if hasKey $names .name }}
{{- fail (printf "Duplicate worker name found: '%s'. Worker names must be unique" .name) }}
{{- else }}
{{- $_ := set $names .name "used" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Validates one worker: its name and queues must render as plain values, and it
cannot have both queues and excludeQueues.
*/}}
{{- define "fides.worker.validate" -}}
{{- if not (and (kindIs "string" .name) (le (len .name) 63) (regexMatch "^[a-z0-9]([-a-z0-9.]*[a-z0-9])?$" .name)) }}
{{- fail (printf "Worker name %q is invalid: it must be lowercase letters, digits, dashes and dots, starting and ending with a letter or digit, at most 63 characters" (toString .name)) }}
{{- end }}
{{- if and (hasKey . "queues") (hasKey . "excludeQueues") }}
{{- fail (printf "Worker '%s' cannot have both 'queues' and 'excludeQueues' specified. These options are mutually exclusive." .name) }}
{{- end }}
{{- range concat (.queues | default list) (.excludeQueues | default list) }}
{{- if not (and (kindIs "string" .) (regexMatch "^[A-Za-z0-9_][A-Za-z0-9_.-]*$" .)) }}
{{- fail (printf "Worker '%s' has invalid queue %q: it must be letters, digits, underscores, dashes and dots, starting with a letter, digit or underscore" $.name (toString .)) }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Validates that each KEDA trigger names a queue that renders as a plain value.
*/}}
{{- define "fides.worker.validateQueueScalingTriggers" -}}
{{- range .Values.workerConfiguration.queueScalingTriggers }}
{{- if not (and (kindIs "string" .name) (regexMatch "^[A-Za-z0-9_][A-Za-z0-9_.-]*$" .name)) }}
{{- fail (printf "Queue scaling trigger %q is invalid: it must be letters, digits, underscores, dashes and dots, starting with a letter, digit or underscore" (toString .name)) }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Define a KEDA queue trigger for a specific queue using Redis
Usage: {{ include "fides.worker.queueTrigger" (dict "root" $ "name" .name "targetCount" .targetCount) }}
*/}}
{{- define "fides.worker.queueTrigger" -}}
- type: redis
  name: {{ printf "queue-%s-trigger" (.name | replace "." "-") | quote }}
  metadata:
    databaseIndex: {{ .root.Values.fides.configuration.redis.dbIndex | quote }}
    listName: {{ .name | quote }}
    listLength: {{ .targetCount | quote }}
    activationListLength: "0"
    enableTLS: {{ .root.Values.fides.configuration.redis.ssl | quote }}
  authenticationRef:
    name: {{ include "fides.fullname" .root }}-keda-redis-auth
{{- end }}

{{/*
Config-content annotations for the fides webserver and worker pods.

Kubernetes only rolls pods when the pod template changes. It does not roll
them when the *content* of an `envFrom` secret, a `secretKeyRef` target or a
mounted ConfigMap changes. Set `configChecksum` to a digest of the Secrets
these pods read so that a rotated credential rolls them.
*/}}
{{- define "fides.configChecksumAnnotations" -}}
{{- with .Values.fides.configuration.configChecksum }}
fid.es/config-checksum: {{ . | quote }}
{{- end }}
{{- end }}

{{/*
As above, for the worker pods, which additionally mount the chart-rendered
fides.toml ConfigMap.
*/}}
{{- define "fides.worker.configChecksumAnnotations" -}}
{{- include "fides.configChecksumAnnotations" . }}
checksum/worker-config: {{ include (print $.Template.BasePath "/fides/worker-config.yaml") . | sha256sum | quote }}
{{- end }}

{{/*
Config-content annotation for a Privacy Center, which mounts config.json and
config.css from a ConfigMap and reads them at boot. Takes the privacy center's
entry, since each carries its own `configuration.configChecksum`.
*/}}
{{- define "fides.privacyCenter.configChecksumAnnotations" -}}
{{- with .configuration.configChecksum }}
fid.es/config-checksum: {{ . | quote }}
{{- end }}
{{- end }}
