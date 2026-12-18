# Azure AKS platform with Terraform

A portfolio / reference implementation of the AKS platform layer I would
start a team on: one resource group, a properly sized VNet, AKS with managed
identity, workload identity, and separate system and user node pools, a
container registry the kubelet can pull from without admin credentials, Key Vault with RBAC, and Log Analytics wired
in from day one.

It is deliberately one flat root module, not a framework. For a platform this
size, modules mostly add indirection. Split it when a second team needs to
reuse pieces independently, not before.

## Architecture

```mermaid
flowchart TB
    subgraph rg["Resource group"]
        subgraph vnet["VNet 10.20.0.0/16"]
            aks_subnet["snet-aks /22<br/>nodes + Azure CNI pod IPs"]
            pe_subnet["snet-private-endpoints /24"]
        end
        aks["AKS<br/>system pool (critical addons only) + user pool<br/>system-assigned identity<br/>OIDC + workload identity<br/>Azure Policy"]
        acr["Container Registry<br/>admin user disabled"]
        kv["Key Vault<br/>RBAC, purge protection"]
        log["Log Analytics"]
    end
    aks --> aks_subnet
    aks -->|"AcrPull via kubelet identity"| acr
    aks -->|"secrets provider, rotation on"| kv
    aks -->|"oms_agent"| log
```

## What is in here

| File | Purpose |
| --- | --- |
| `main.tf` | Resource group, VNet/subnets, AKS with system and user node pools, ACR, Key Vault, Log Analytics, AcrPull role assignment |
| `variables.tf` | Typed, validated inputs with sane dev defaults |
| `outputs.tf` | Cluster name, OIDC issuer, registry login server, and the IDs other tooling needs |
| `versions.tf` | Pinned Terraform and azurerm provider versions |
| `environments/dev.tfvars.example` | Example inputs. Copy it, never commit the real file |
| `.github/workflows/terraform.yml` | `fmt -check`, `validate`, tflint on every push and PR |
| `.github/workflows/drift-detection.yml` | Scheduled plan that reports drift instead of auto-applying it |

## Running it

You need an Azure subscription and the Azure CLI signed in (`az login`).
Nothing here creates credentials or stores secrets.

```bash
cp environments/dev.tfvars.example dev.tfvars
terraform init
terraform plan -var-file=dev.tfvars
terraform apply -var-file=dev.tfvars

az aks get-credentials \
  --resource-group "$(terraform output -raw resource_group_name)" \
  --name "$(terraform output -raw aks_cluster_name)"
```

Destroy it when you are done experimenting. AKS nodes are the expensive part.

### Remote state

Local state is fine for a first look and wrong for anything shared. Before a
second person runs this, add an `azurerm` backend (storage account with
versioning and soft delete, one state key per environment) and pass the
backend settings at `terraform init` time rather than hard-coding account
names in the repo.

## Design decisions

- **Managed identity everywhere.** The cluster uses a system-assigned
  identity, workload identity is on for pods, and the kubelet gets `AcrPull`
  on the registry. There is no service principal secret to rotate and no
  registry admin password.
- **Subnet sizing is the decision you cannot easily undo.** Azure CNI gives
  pods real VNet IPs, so the AKS subnet is a /22 by default. Running out of
  pod IPs during a scale-out is a bad way to learn this.
- **Autoscaler owns node count.** Terraform ignores `node_count` after
  creation on both pools, otherwise every plan fights the autoscaler.
- **System and user pools are separate.** The system pool is tainted
  `CriticalAddonsOnly` (`only_critical_addons_enabled`), so application
  pods schedule onto the user pool. That pool scales, upgrades, and can be
  resized on its own, and a noisy workload cannot starve CoreDNS or the
  other cluster addons. It is labelled `workload=user` if you want node
  selectors to say so explicitly.
- **Kubernetes version is nullable, on purpose.** Null takes the AKS default
  for a quick start. Pin it in your tfvars before running anything shared,
  and upgrade deliberately.
- **Observability is not a follow-up ticket.** Log Analytics and the OMS
  agent are in the first apply, because the first incident will ask for logs
  you either collected or did not.

## Drift detection

`drift-detection.yml` runs `terraform plan -detailed-exitcode` on a schedule.
Exit code 2 means the real world no longer matches the code, usually because
someone fixed something in the console during an incident. The workflow
fails loudly with the diff in the log and never auto-applies: a human decides
whether to codify the change or revert it on purpose. Auto-applying drift
just turns a mystery change into a mystery outage.

It skips cleanly until you configure OIDC federation and set the
`AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and `AZURE_SUBSCRIPTION_ID` repository
variables, plus a remote backend. Use the same pinned Terraform and provider
versions as your deploy pipeline, or you will chase phantom diffs.

## Security notes

- Key Vault uses RBAC authorization, purge protection, and soft delete.
  `key_vault_public_network_access_enabled` defaults to `true` so the example
  works without private DNS; turn it off once private endpoints are in.
- ACR admin user is disabled. Premium SKU is required if you want private
  endpoints or geo-replication.
- The API server is public in this reference version. For a stricter
  environment, look at a private cluster or authorized IP ranges, and accept
  the jump-host / private-runner cost that comes with it.
- No secrets, subscription IDs, or real tfvars belong in this repo. The
  `.gitignore` covers state and tfvars; keep it that way.

## Cost notes

The node pools dominate the bill: VM size, minimum count, and zones on
both the system and user pools. The user pool minimum can go to zero for a
dev cluster that sits idle overnight. Log Analytics ingestion is the quiet second line item, so watch container log
volume before raising retention. Standard ACR and a standard Key Vault are
small by comparison. For a throwaway dev cluster, drop the node size and
minimum count, and destroy it outside working hours.

## What I would add next

Private endpoints for Key Vault and ACR with private DNS, ingress and
cert-manager delivered by GitOps (see my `kubernetes-gitops-delivery`
repo), and policy assignments beyond
turning the Azure Policy add-on on.

## License

MIT
