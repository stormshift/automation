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

```bash
helm upgrade --install kubevirt-redfish charts/kubevirt-redfish \
  --namespace stormshift-ocp2-infra \
  --set chassisName=ocp2
```

Defaults:

| Value | Default |
|---|---|
| `chassisName` | release namespace |
| `routeHost` | `redfish-<namespace>.apps.isar.coe.muc.redhat.com` |
| `username` | `admin` |
| `password` | existing secret value, otherwise random (24 chars) |

See `values.yaml` for all values.

Get the password:

```bash
oc get secret -n stormshift-ocp2-infra kubevirt-redfish-secret \
  -o jsonpath='{.data.password}' | base64 -d
```

BMC address of a VM:
`redfish-virtualmedia+https://<routeHost>/redfish/v1/Systems/<namespace>.<vm-name>`

## Notes

- The password is reused via Helm `lookup`. This needs a live cluster
  connection, so `helm template` / `--dry-run=client` / Argo CD get a new
  random password on every render. Set `password` explicitly in those cases.
- bcrypt uses a random salt. The chart reuses the existing `config.yaml` as
  long as config and password are unchanged, so `helm upgrade` doesn't
  restart the pod unnecessarily.

## Uninstall

```bash
helm uninstall kubevirt-redfish -n stormshift-ocp2-infra
```
