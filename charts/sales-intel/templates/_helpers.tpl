{{- define "si.image" -}}
{{- $root := index . 0 -}}{{- $name := index . 1 -}}
{{- if $root.Values.image.registry -}}{{ $root.Values.image.registry }}/{{ $name }}:{{ $root.Values.image.tag }}{{- else -}}{{ $name }}:{{ $root.Values.image.tag }}{{- end -}}
{{- end -}}

{{- define "si.labels" -}}
app.kubernetes.io/part-of: sales-intel
app.kubernetes.io/managed-by: {{ .Release.Service }}
project: rails-sales-intel
{{- end -}}

{{- define "si.railsEnv" -}}
- name: RAILS_ENV
  value: production
- name: ELASTICSEARCH_URL
  value: http://elasticsearch:9200
- name: SCORING_URL
  value: http://scoring:8000
- name: IMPORT_BUCKET
  value: {{ .Values.importBucket | quote }}
- name: AWS_REGION
  value: {{ .Values.awsRegion | quote }}
- name: RATE_LIMIT_PER_MIN
  value: {{ .Values.rateLimitPerMin | quote }}
- name: CACHE_TTL_SECONDS
  value: {{ .Values.cacheTtlSeconds | quote }}
envFrom:
  - secretRef:
      name: sales-intel
{{- end -}}

{{- define "si.importVolume" -}}
{{- if not .Values.importBucket }}
volumes:
  - name: imports
    persistentVolumeClaim:
      claimName: imports
{{- end }}
{{- end -}}
