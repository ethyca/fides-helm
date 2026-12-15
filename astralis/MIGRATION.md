# Migrating from the fides chart

The astralis chart replaces the `fides` and `fides-minimal` charts. Resource names and selectors differ, so there is no in place upgrade: copy what the old release created, uninstall it, then install astralis against the same database and Redis. Expect downtime between the uninstall and the new pods passing their health checks.

The astralis chart runs `ethyca/fidesplus`. Back up the database first, since the new image migrates it on start.

## Steps

1. Save the old values: `helm get values <release> -o yaml > old-values.yaml`.
2. Copy the security secret. Unless `fides.configuration.fidesSecuritySecretName` was set, the old chart generated `fides-security-<fullname>` and deletes it on uninstall. It holds the app encryption key, and data encrypted with it is unreadable without it.

   ```sh
   kubectl get secret fides-security-<fullname> -o json \
     | jq '.metadata = {name: "fides-security"}' | kubectl apply -f -
   ```

   `<fullname>` is the release name, or `<release>-fides` when the release name does not contain `fides`.
3. Copy the privacy center config the same way, from the ConfigMap `pc-<fullname>` to `pc-config`.
4. Create the image pull secret for `ethyca/fidesplus`.
5. Make sure the database and Redis secrets have every key the astralis chart reads; `DB_PORT` and `REDIS_PORT` are now required.
6. Write the new values with the table below, then `helm uninstall <release>` and `helm install astralis ethyca/astralis -f new-values.yaml`.

## Values

| fides chart | astralis chart |
| --- | --- |
| `fides.publicHostname` | `fides.hostname` |
| `privacyCenter.publicHostname` | `privacyCentersByName.main.hostname` |
| `fides.image.repository`, `fides.image.tag` | same keys, default `ethyca/fidesplus` |
| `fides.configuration.dbSecretName` | `fides.configuration.database.secretName` |
| `fides.configuration.redisSecretName` | `fides.configuration.redis.secretName` |
| `fides.configuration.fidesSecuritySecretName` | `fides.configuration.security.secretName` |
| `fides.configuration.additionalEnvVars` | same key |
| `fides.configuration.additionalEnvVarsSecret` | same key |
| `fides.configuration.additionalCORSOrigins` | `fides.configuration.security.cors.origins` |
| `secret` | `fides.configuration.additionalEnvVars` entries with `valueFrom` |
| `fides.count` | `fides.autoscaling.minPods`, `fides.autoscaling.maxPods` |
| `fides.service.type` | `service.type` |
| `fides.resources` | same key |
| `fides.startupTimeSeconds`, `fides.healthCheckTimeoutSeconds` | same keys |
| `fides.workerConfiguration.workers` | `workerConfiguration.workers`, with `minCount`, `maxCount`, `cpuRequest`, `memoryRequest` and `memoryLimit` |
| `fides.workerConfiguration.taskAlwaysEager` | `workerConfiguration.taskAlwaysEager` |
| `privacyCenter.enabled: false` | `privacyCenters: []` |
| `privacyCenter.image` | `privacyCenters[].image` |
| `privacyCenter.configuration.configFilesOverrideConfigMap` | `privacyCenters[].configuration.configmapName` |
| `privacyCenter.configuration.debug` | `privacyCenters[].configuration.debugMode` |
| `privacyCenter.configuration.additionalEnvVars` | `privacyCenters[].configuration.additionalEnvVars` |
| `privacyCenter.count` | `privacyCenters[].autoscaling.minPods`, `maxPods` |
| `privacyCenter.resources` | `privacyCenters[].resources` |
| `useRollingUpdate` | `deploymentStrategy` |
| `serviceAccount` | `fides.serviceAccount` |
| `nameOverride`, `fides.fullnameOverride` | `fullnameOverride` |
| `ingress.enabled`, `className`, `annotations`, `tls` | same keys |
| `imagePullSecrets`, `podSecurityContext`, `securityContext`, `nodeSelector`, `tolerations`, `affinity` | same keys |

The old chart's default workers (`dsr`, `other`, `classification`, `helios`, `consent`) become one `general` worker; add workers back in `workerConfiguration.workers` to split queues.

These have no astralis equivalent: `postgresql.deployPostgres`, `redis.deployRedis`, `s3.createS3Bucket`, `ingress.installIngressController`, `fides.configuration.redisCaSecretName`, `privacyCenter.configuration.configJsonPath`, `privacyCenter.configuration.configCSSPath`, `fides.workerConfiguration.useHttpProbe` (workers always use the HTTP probe) and `podAnnotations`.
