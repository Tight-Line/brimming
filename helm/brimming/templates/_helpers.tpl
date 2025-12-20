{{/*
Expand the name of the chart.
*/}}
{{- define "brimming.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "brimming.fullname" -}}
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
Create chart name and version as used by the chart label.
*/}}
{{- define "brimming.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "brimming.labels" -}}
helm.sh/chart: {{ include "brimming.chart" . }}
{{ include "brimming.selectorLabels" . }}
app.kubernetes.io/version: {{ .Values.image.tag | default .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "brimming.selectorLabels" -}}
app.kubernetes.io/name: {{ include "brimming.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
App selector labels
*/}}
{{- define "brimming.app.selectorLabels" -}}
{{ include "brimming.selectorLabels" . }}
app.kubernetes.io/component: app
{{- end }}

{{/*
Worker selector labels
*/}}
{{- define "brimming.worker.selectorLabels" -}}
{{ include "brimming.selectorLabels" . }}
app.kubernetes.io/component: worker
{{- end }}

{{/*
Service account name
*/}}
{{- define "brimming.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "brimming.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Image name with tag
*/}}
{{- define "brimming.image" -}}
{{- $registry := .Values.global.imageRegistry | default "" }}
{{- $repository := .Values.image.repository }}
{{- $tag := .Values.image.tag | default .Chart.AppVersion }}
{{- if $registry }}
{{- printf "%s/%s:%s" $registry $repository $tag }}
{{- else }}
{{- printf "%s:%s" $repository $tag }}
{{- end }}
{{- end }}

{{/* ==========================================================================
   PostgreSQL Helpers
   ========================================================================== */}}

{{/*
PostgreSQL host - internal service or external
*/}}
{{- define "brimming.postgresql.host" -}}
{{- if .Values.postgresql.enabled }}
{{- printf "%s-postgresql" (include "brimming.fullname" .) }}
{{- else }}
{{- required "externalPostgresql.host is required when postgresql.enabled=false" .Values.externalPostgresql.host }}
{{- end }}
{{- end }}

{{/*
PostgreSQL port
*/}}
{{- define "brimming.postgresql.port" -}}
{{- if .Values.postgresql.enabled }}
{{- 5432 }}
{{- else }}
{{- .Values.externalPostgresql.port | default 5432 }}
{{- end }}
{{- end }}

{{/*
PostgreSQL database
*/}}
{{- define "brimming.postgresql.database" -}}
{{- if .Values.postgresql.enabled }}
{{- .Values.postgresql.auth.database | default "brimming" }}
{{- else }}
{{- .Values.externalPostgresql.database | default "brimming" }}
{{- end }}
{{- end }}

{{/*
PostgreSQL username
*/}}
{{- define "brimming.postgresql.username" -}}
{{- if .Values.postgresql.enabled }}
{{- .Values.postgresql.auth.username | default "brimming" }}
{{- else }}
{{- .Values.externalPostgresql.username | default "brimming" }}
{{- end }}
{{- end }}

{{/*
PostgreSQL secret name (for password)
*/}}
{{- define "brimming.postgresql.secretName" -}}
{{- if .Values.postgresql.enabled }}
{{- if .Values.postgresql.auth.existingSecret }}
{{- .Values.postgresql.auth.existingSecret }}
{{- else }}
{{- printf "%s-postgresql" (include "brimming.fullname" .) }}
{{- end }}
{{- else }}
{{- if .Values.externalPostgresql.existingSecret }}
{{- .Values.externalPostgresql.existingSecret }}
{{- else }}
{{- printf "%s-postgresql-external" (include "brimming.fullname" .) }}
{{- end }}
{{- end }}
{{- end }}

{{/*
PostgreSQL secret key
*/}}
{{- define "brimming.postgresql.secretKey" -}}
{{- if .Values.postgresql.enabled }}
{{- .Values.postgresql.auth.existingSecretKey | default "password" }}
{{- else }}
{{- .Values.externalPostgresql.existingSecretKey | default "password" }}
{{- end }}
{{- end }}

{{/* ==========================================================================
   Valkey/Redis Helpers
   ========================================================================== */}}

{{/*
Valkey host - internal subchart or external
*/}}
{{- define "brimming.valkey.host" -}}
{{- if .Values.valkey.enabled }}
{{- printf "%s-valkey" (include "brimming.fullname" .) }}
{{- else }}
{{- required "externalValkey.host is required when valkey.enabled=false" .Values.externalValkey.host }}
{{- end }}
{{- end }}

{{/*
Valkey port
*/}}
{{- define "brimming.valkey.port" -}}
{{- if .Values.valkey.enabled }}
{{- 6379 }}
{{- else }}
{{- .Values.externalValkey.port | default 6379 }}
{{- end }}
{{- end }}

{{/*
Valkey database (for Rails - database 0)
*/}}
{{- define "brimming.valkey.database" -}}
{{- if .Values.valkey.enabled }}
{{- 0 }}
{{- else }}
{{- .Values.externalValkey.database | default 0 }}
{{- end }}
{{- end }}

{{/*
Redis URL for Rails (REDIS_URL env var)
*/}}
{{- define "brimming.redisUrl" -}}
{{- $host := include "brimming.valkey.host" . }}
{{- $port := include "brimming.valkey.port" . }}
{{- $db := include "brimming.valkey.database" . }}
{{- printf "redis://%s:%s/%s" $host (toString $port) (toString $db) }}
{{- end }}

{{/*
Redis URL for Firecrawl (uses database 1)
*/}}
{{- define "brimming.firecrawl.redisUrl" -}}
{{- $host := include "brimming.valkey.host" . }}
{{- $port := include "brimming.valkey.port" . }}
{{- $db := .Values.firecrawl.valkeyDatabase | default 1 }}
{{- printf "redis://%s:%s/%s" $host (toString $port) (toString $db) }}
{{- end }}

{{/* ==========================================================================
   Rails Helpers
   ========================================================================== */}}

{{/*
Rails secret name
*/}}
{{- define "brimming.rails.secretName" -}}
{{- if .Values.rails.existingSecret }}
{{- .Values.rails.existingSecret }}
{{- else }}
{{- printf "%s-rails" (include "brimming.fullname" .) }}
{{- end }}
{{- end }}

{{/*
Rails secret key for SECRET_KEY_BASE
*/}}
{{- define "brimming.rails.secretKey" -}}
{{- .Values.rails.existingSecretKey | default "secret-key-base" }}
{{- end }}
