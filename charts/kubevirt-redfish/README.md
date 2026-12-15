# kubevirt-redfish Helm chart

Virtual BMC (redfish API) for all KubeVirt VMs in one namespace. StormShift
uses it for virtualized control planes (`platform: baremetal` with
`redfish-virtualmedia`). The `cluster` role deploys it automatically
(`roles/cluster/tasks/deploy-redfish.yaml`); this README covers installing it
on its own.

## Prerequisites

The ClusterRole `kubevirt-redfish-role` already exists on the management
cluster (`isar`). The chart only creates a RoleBinding to it.

## Standalone install

The redfish configuration is `config` in `values.yaml` and is rendered 1:1
into `config.yaml` of secret `kubevirt-redfish-secret`. String values are
templated, so the defaults use `{{ .Release.Namespace }}`.

Create a values file. Helm replaces lists (`chassis`, `users`) as a whole,
so set the complete entries:

```yaml
# ocp2-redfish.yaml
config:
  chassis:
    - name: ocp2
      namespace: stormshift-ocp2-infra
      service_account: kubevirt-redfish
  authentication:
    users:
      - username: admin
        password:
          # htpasswd -nbBC 12 "" '<password>' | tr -d ':\n'
          hash: "$2y$12$..."
        chassis: ["ocp2"]
  datavolume:
    storage_class: odf-replica-two-file
```

```bash
helm upgrade --install kubevirt-redfish charts/kubevirt-redfish \
  --namespace stormshift-ocp2-infra -f ocp2-redfish.yaml
```

Instead of `htpasswd`, you can also use
`python3 -c 'import bcrypt,sys; print(bcrypt.hashpw(sys.argv[1].encode(), bcrypt.gensalt(12)).decode())' '<password>'`.

Other values: `routeHost` (default `redfish-<namespace>.apps.isar.coe.muc.redhat.com`),
`image`, `resources`, `logLevel`, see `values.yaml`.

BMC address of a VM:
`redfish-virtualmedia+https://<routeHost>/redfish/v1/Systems/<namespace>.<vm-name>`

## Render locally (helm template)

Render the manifests without a cluster connection, e.g. to review them or to
apply them with `oc`/GitOps without Helm:

```bash
# Render all manifests into one file
helm template kubevirt-redfish charts/kubevirt-redfish \
  --namespace stormshift-ocp2-infra \
  -f ocp2-redfish.yaml > kubevirt-redfish-ocp2.yaml

# Only the secret / show the rendered config.yaml
helm template kubevirt-redfish charts/kubevirt-redfish \
  --namespace stormshift-ocp2-infra -f ocp2-redfish.yaml \
  --show-only templates/secret.yaml

# Compare with the cluster, then apply without Helm
oc diff -f kubevirt-redfish-ocp2.yaml
oc apply -f kubevirt-redfish-ocp2.yaml
```

Notes:

- `--namespace` matters: it's written into `metadata.namespace` of every
  resource, the RoleBinding subject, and the defaults of `config.yaml` and the
  route host.
- Resources applied with `oc apply` aren't part of a Helm release. A later
  `helm upgrade --install` refuses to take them over unless they carry the
  label `app.kubernetes.io/managed-by: Helm` and the annotations
  `meta.helm.sh/release-name` / `meta.helm.sh/release-namespace`.

Check and package the chart:

```bash
helm lint charts/kubevirt-redfish -f ocp2-redfish.yaml
helm package charts/kubevirt-redfish -d /tmp      # -> /tmp/kubevirt-redfish-0.1.0.tgz
helm upgrade --install kubevirt-redfish /tmp/kubevirt-redfish-0.1.0.tgz \
  --namespace stormshift-ocp2-infra -f ocp2-redfish.yaml
```

## Notes

- The secret `kubevirt-redfish-secret` only contains `config.yaml`, with the
  bcrypt hash and no plain password.
- The Deployment rolls out automatically when `config.yaml` changes. bcrypt
  uses a random salt, so a newly generated hash also triggers a rollout,
  even for the same password. The Ansible role therefore uses a fixed salt.

## Uninstall

```bash
helm uninstall kubevirt-redfish -n stormshift-ocp2-infra
```
