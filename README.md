# midnight-operator-tofu

OpenTofu modules that put one Midnight node host on AWS or GCP, running the
[midnight-node-docker](https://github.com/midnightntwrk/midnight-node-docker) stack: cardano-node,
cardano-db-sync with Postgres over TLS, the Midnight node and, optionally, Prometheus,
Alertmanager and Grafana.

The goal is a roll-out an operator can repeat: the same network preset, versions and hardening on
every host, with the kit pinned to a commit.

## What you get

| | AWS (`aws/`) | GCP (`gcp/`) |
| --- | --- | --- |
| Host | EC2, Ubuntu 24.04 | Shielded VM, Ubuntu 24.04 |
| Chain data | Separate encrypted gp3 volume, kept if the instance is replaced | Separate pd-balanced disk |
| Reachable from the internet | Midnight p2p, tcp/30333 only | Midnight p2p, tcp/30333 only |
| Shell access | Session Manager, no SSH key | OS Login, project SSH keys blocked |
| Metadata | IMDSv2 required, hop limit 1 | Shielded VM, secure boot, vTPM |

RPC (9944), metrics (9615), Postgres, Grafana (3000) and Prometheus (9090) stay on 127.0.0.1;
reach Grafana with the `grafana_tunnel` output.

On first boot, cloud-init formats the data disk, moves Docker's data root onto it, clones the
kit at `kit_ref`, writes a node key, sets the network preset and starts the stack as the
`midnight-stack` systemd unit.

## Sizes

| Network | AWS | GCP | Data disk | Basis |
| --- | --- | --- | --- | --- |
| preview | m7i.xlarge (16 GiB) | n2-standard-4 | 250 GB | Measured: a 12-day-old Preview node uses about 90 GB (Postgres 38, node 32, cardano-node 17, db-sync 2) and cardano-node holds 3.8 GiB |
| preprod | m7i.xlarge | n2-standard-4 | 500 GB | Estimate |
| mainnet | r7i.xlarge (32 GiB) | n2-highmem-4 | 2,000 GB | Estimate; size from Cardano's current mainnet db-sync requirements before use |

Override with `instance_type` / `machine_type` and `data_volume_gb` / `data_disk_gb`.

## Use

```hcl
module "preview_node" {
  source    = "github.com/shanurwan/midnight-operator-tofu//aws"
  network   = "preview"
  subnet_id = "subnet-0123456789abcdef0"
  kit_ref   = "<commit of midnight-node-docker>"
}
```

```sh
tofu init && tofu apply
aws ssm start-session --target "$(tofu output -raw instance_id)"
sudo journalctl -u midnight-stack -f
```

The kit's `main` branch only has a retired testnet preset. Until current-network presets land
upstream ([midnight-node-docker#98](https://github.com/midnightntwrk/midnight-node-docker/pull/98)),
point `kit_repo` and `kit_ref` at a checkout that has them.

## Tests

`tofu test` in `aws/` and `gcp/` runs plan-time checks against mocked providers, so it needs no
cloud account: only tcp/30333 is open, volumes are encrypted, IMDSv2 or OS Login is enforced, the
per-network sizes apply, the preset reaches the provisioning script, and an unknown network is
rejected. CI also runs `tofu fmt`, `tofu validate`, shellcheck on the rendered provisioning
script and Checkov.

Live check on 2 Dec 2026, AWS ap-southeast-2, Preview (on `m7i-flex.large`, as the test account
only runs free-tier types): cloud-init finished 136 s after boot with the data disk mounted, Docker
on it and all nine containers up; the Midnight node had 5 peers and was syncing. From the
internet only tcp/30333 answered; 22, 3001, 9944, 9615, 3000 and 5432 were closed. Then
`tofu destroy` removed all seven resources.

## Known limits

- One host per module call. A relay/validator split and key management for registered SPOs are
  not covered.
- The node key is generated on the host. Back up `midnight-node.privatekey` if the peer ID must
  survive a rebuild of the data disk.
- Upgrades: change `kit_ref` on the host and restart `midnight-stack`; the module ignores later
  `user_data` changes so an apply never replaces a synced host.
