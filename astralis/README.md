# Astralis

Deploys self hosted Astralis (Fidesplus) to Kubernetes.

```sh
helm repo add ethyca https://helm.ethyca.com
helm install astralis ethyca/astralis -f my-values.yaml
```

## Prerequisites

### Infrastructure

- PostgreSQL database
- Redis
- An Ingress controller

### Kubernetes Resources

Create these in the release namespace before installing:

- Image pull **secret** for the private `ethyca/fidesplus` image, listed in `imagePullSecrets`
- Database connection **secret** - `fides.configuration.database.secretName`
  - Must have the keys `DB_HOST`, `DB_PORT`, `DB_USERNAME`, `DB_PASSWORD`, `DB_DATABASE`, and optionally `DB_READER_HOST`.
- Redis connection **secret** - `fides.configuration.redis.secretName`
  - Must have the keys `REDIS_HOST`, `REDIS_PORT`, `REDIS_PASSWORD`, and `REDIS_READ_ONLY_HOST` when `fides.configuration.redis.readOnlyHost` is true.
- Fides security **secret** - `fides.configuration.security.secretName`
  - Must have the keys `FIDES__SECURITY__APP_ENCRYPTION_KEY`, `FIDES__SECURITY__OAUTH_ROOT_CLIENT_ID`, `FIDES__SECURITY__OAUTH_ROOT_CLIENT_SECRET`, `FIDES__SECURITY__DRP_JWT_SECRET`
- Privacy Center **configmap** - `privacyCenters[].configuration.configmapName`
  - Must have the keys `config.css` and `config.json`, with their respective contents.

### Required values

- `fides.hostname`, the Admin UI and API host
- `privacyCenters[].hostname`, set with `privacyCentersByName.main.hostname`

## Optional components

- License key: `fides.configuration.license.secretName`, a secret with `FIDESPLUS__LICENSE__KEY`.
- Astralis UI: `astralis.enabled` and `astralis.hostname`.
- Temporal: `temporal.worker.enabled` and `temporal.serverUrl` run DSRs on an existing Temporal server.
- Attachment scanning: `fides.configuration.features.attachmentScanning.enabled` runs a ClamAV scanner with a 2Gi volume.
- S3 storage: `fides.configuration.s3.secretName`, a secret with `S3_BUCKET_NAME` and `S3_BUCKET_REGION`, sets S3 as the default storage after install using the service account's IAM role.
- Worker autoscaling: a worker with `minCount` below `maxCount` scales on queue length with KEDA, which must be installed.
- Redis certificate checks: Redis uses TLS without checking its certificate by default. Set `fides.configuration.env.FIDES__REDIS__SSL_CERT_REQS` to `required`, plus `fides.configuration.redis.caSecretName` when a private CA signs it.
- Geolocation: set `privacyCenters[].configuration.geolocation` and `FIDES_PRIVACY_CENTER__GEOLOCATION_API_URL` in that privacy center's `env`. Visitors' browsers call that URL when no location comes from edge headers.
- LLM classifier: `fides.configuration.features.detectionDiscovery.llmClassifier.enabled` and its `secretName`.

## Migrating from the fides chart

See [MIGRATION.md](./MIGRATION.md).
