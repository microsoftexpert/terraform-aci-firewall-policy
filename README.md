# 💙 Cisco ACI **Firewall Policy** Terraform Module

> Manage a Cisco ACI **firewall policy** — the fabric infrastructure object (class `nwsFwPol`, DN `uni/infra/fwP-{name}`) that configures the ACI Virtual Edge distributed firewall's operating mode — as a typed, secure-by-default building block targeting `CiscoDevNet/aci ~> 2.20`.

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.3.0-7B42BC?logo=terraform&logoColor=white)
![Provider](https://img.shields.io/badge/CiscoDevNet%2Faci-~%3E%202.20-00BCEB?logo=cisco&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)

## 🧩 Overview

This module manages a single ACI firewall policy and its metadata tail as one coherent, secure-by-default unit:

- 🛡️ **The firewall policy** (`aci_firewall_policy.this`) — a fabric infrastructure object that sets the operating mode of the ACI Virtual Edge distributed firewall, addressed by the Distinguished Name `uni/infra/fwP-{name}`.
- 🎚️ **A safe operating mode by default** — `mode` defaults to the provider's own `"learning"` state rather than `"enabled"`, so a first apply never jumps straight to full enforcement.
- 🏷️ **The ACI metadata tail** — `annotation` (preserved as `orchestrator:terraform` so Terraform-managed objects are identifiable in APIC), `name_alias`, and `description`, plus `owner_key` / `owner_tag` and the `annotations` / `tags` key-value lists.
- 🔑 **Fabric scope, not tenant scope** — a firewall policy composes directly under `uni/infra`, not under a tenant; it takes no parent DN, and authentication and the APIC URL remain the caller's provider concern.

> 💡 **Why it matters:** the ACI Virtual Edge distributed firewall enforces traffic policy in the hypervisor data path. The documented transition sequence — `disabled` → `learning` → `enabled` — exists specifically to avoid traffic loss; a module whose default silently forced `"enabled"` would be actively unsafe. This module's default is the least-disruptive state, and every mode change is an explicit, reviewable diff.

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support
in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules
actively maintained and continually improving. Thank you for being part of the community!

## 🗺️ Where this fits in the family

```mermaid
graph LR
  apic["Cisco APIC fabric (provider auth, out of band)"]:::ext
  fwp["terraform-aci-firewall-policy (this module)"]:::this
  cls["aci_firewall_policy - class nwsFwPol - DN uni/infra/fwP-{name}"]:::keystone
  infra["uni/infra (fabric infrastructure container)"]:::ext
  vlanpool["terraform-aci-vlan-pool"]:::sib
  physdom["terraform-aci-physical-domain"]:::sib
  aaep["terraform-aci-attachable-access-entity-profile"]:::sib

  apic -->|"provider configured by caller"| fwp
  fwp -->|"manages"| cls
  infra -->|"contains"| cls
  vlanpool -.->|"sibling fabric-infra module"| infra
  physdom -.->|"sibling fabric-infra module"| infra
  aaep -.->|"sibling fabric-infra module"| infra

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef keystone fill:#0D274D,color:#fff,stroke:#0D274D;
  classDef sib fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef ext fill:#eeeeff,color:#333,stroke:#9999ff;
```

Unlike tenant-scoped modules (tenant, VRF, bridge domain, …), a firewall policy is a fabric infrastructure
object: it composes directly under `uni/infra` rather than under a tenant DN, takes no parent DN input, and
has no in-suite module that consumes its `id` as a parent reference today. It shares its fabric-infra
scope — sitting under `uni/infra` rather than a tenant DN — with this suite's access-policy modules
(`terraform-aci-vlan-pool`, `terraform-aci-physical-domain`, `terraform-aci-attachable-access-entity-profile`), shown
here as siblings in the same fabric-infra family, though none of them reference each other by DN.

## 🧬 What this module builds

```mermaid
graph TD
  n["firewall_policy.name (required, immutable)"]:::in
  m["firewall_policy.mode (disabled / learning / enabled)"]:::in
  meta["annotation / name_alias / description / owner_key / owner_tag"]:::in
  at["annotations / tags (key/value maps)"]:::in
  this["aci_firewall_policy.this (keystone, nwsFwPol)"]:::this
  oid["output: id (DN uni/infra/fwP-{name})"]:::out
  onm["output: name"]:::out
  omd["output: mode"]:::out

  n --> this
  m --> this
  meta --> this
  at --> this
  this --> oid
  this --> onm
  this --> omd

  classDef this fill:#00BCEB,color:#fff,stroke:#00BCEB;
  classDef in fill:#f5f5f5,color:#333,stroke:#cccccc;
  classDef out fill:#eeeeff,color:#333,stroke:#9999ff;
```

**Resource inventory**

| Resource | Name | Cardinality | Role |
|---|---|---|---|
| `aci_firewall_policy` | `this` | 1 (keystone) | The firewall policy / ACI Virtual Edge distributed-firewall mode toggle (`nwsFwPol`). |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.3.0` (uses `optional()` object defaults) |
| Provider | `CiscoDevNet/aci ~> 2.20` |
| Provider block | **None in this module** — the caller configures and authenticates the provider (username/password, X.509 signature, or login domain) out of band. |
| Scope | None — the firewall policy is a fabric-infrastructure object (no parent DN; composes under `uni/infra`). |

**Schema notes that bite** (verified against the live provider schema):

- 🔒 **`firewall_policy.name` is immutable.** Changing it forces replacement — a brand-new firewall policy at a new DN.
- ⚠️ **`mode` is a closed enum with real operational consequences**: `disabled`, `learning`, `enabled` (confirmed against the live provider schema). The provider documentation explicitly warns not to change `mode` directly from `"disabled"` to `"enabled"` — traverse `"learning"` first and allow an observation window, or traffic loss can result. This module defaults to `"learning"`, never `"enabled"`.
- ℹ️ **No `parent_dn` or `tenant_dn` attribute exists on this resource.** The live schema and the DN format `uni/infra/fwP-{name}` both confirm the firewall policy sits directly under the fabric infrastructure container — this module correctly takes no parent DN variable.
- ℹ️ **`aci_firewall_policy` is a migrated (plugin-framework) resource** in this provider line. `annotations` and `tags` are typed `{ key, value }` lists, assigned with `=`, not as HCL `block {}` stanzas.
- ⚠️ **`annotation` (singular) and `annotations` (plural) are different fields.** `annotation` is the single orchestrator marker (defaults to `orchestrator:terraform`); `annotations` is the separate user-defined tagAnnotation list. This module manages both.
- ℹ️ **`id` is the DN** (`uni/infra/fwP-{name}`), computed by APIC at create.

## 🔑 Required APIC Roles & Privileges

Scope the caller's APIC login to the least privilege this module needs:

- **Create / modify / delete a firewall policy:** a role with **write** privilege over fabric
  infrastructure policy (e.g. `admin`, or a custom role granted the infrastructure-policy privilege) scoped
  to the `all` (or an equivalent fabric-wide) security domain. A firewall policy is a fabric-infra object,
  not one that can be tenant-delegated.
- **Read-only verification:** any role with **read** privilege over fabric infrastructure policy.

The module never sees a credential — authentication is a provider/caller concern supplied out of band (e.g.
`ACI_USERNAME` / `ACI_PASSWORD`, or `ACI_PRIVATE_KEY` / `ACI_CERT_NAME` for signature-based auth).

## Cisco ACI Prerequisites

- A reachable Cisco APIC (`ACI_URL`) whose version is compatible with the `~> 2.20` provider, with the
  provider configured and authenticated by the caller.
- In production, the provider should be configured with `insecure = false` and proper CA trust — the
  provider's own default (`insecure = true`, skip TLS verification) is not a safe steady state.
- `uni/infra` always exists on a running fabric — there is no separate parent object to stand up first.
- If moving an existing policy's `mode` toward `"enabled"`, the ACI Virtual Edge distributed-firewall
  traffic-learning workflow (an observation window in `"learning"`) should already be underway; this module
  changes the field but does not perform the workflow for you.

## 📁 Module Structure

```
terraform-aci-firewall-policy/
├── providers.tf     # terraform{} + required_providers (aci ~> 2.20); no provider block
├── variables.tf     # the firewall_policy object — deeply typed, secure defaults, heredoc schema, validations
├── main.tf          # aci_firewall_policy.this (keystone) + metadata tail
├── outputs.tf        # id (the DN) first, then name, then mode
├── README.md        # this document
├── SCOPE.md         # cross-module contract (scope, consumes/emits, roles, prerequisites)
├── LICENSE          # MIT
└── .gitignore       # canonical library ignore set
```

## ⚙️ Quick Start

```hcl
# The caller configures the provider (authentication is out of band).
provider "aci" {
  # username / password, or private_key + cert_name for signature auth;
  # url = "https://apic.example.com"; set insecure = false in production.
}

module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name        = "default"
    description = "ACI Virtual Edge distributed firewall policy"
  }
}

output "firewall_policy_dn" {
  value = module.firewall_policy.id
}
```

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Typical source |
|---|---|---|
| `firewall_policy` | `object({...})` | caller (policy name + mode + metadata tail) |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | Firewall policy DN (`uni/infra/fwP-{name}`) — primary reference | audit / out-of-band reference (no in-suite module currently consumes it as a parent DN) |
| `name` | Firewall policy name | composition / audit |
| `mode` | Current operating mode | audit / change-management review |

## 📚 Example Library

<details><summary><strong>1 · Minimal — a firewall policy with secure defaults</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name = "default"
  }
}
```

> 💡 The minimal call creates the policy in `mode = "learning"` (the provider's own default), never `"enabled"`. `annotation` is preserved as `orchestrator:terraform`, so the object is identifiable as Terraform-managed in APIC.
</details>

<details><summary><strong>2 · Description and GUI alias</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name        = "default"
    name_alias  = "Fabric Distributed Firewall"
    description = "ACI Virtual Edge distributed firewall policy — owned by the network platform team"
  }
}
```

> ℹ️ `name_alias` is a display alias shown in the APIC GUI; `name` remains the immutable identity encoded in the DN.
</details>

<details><summary><strong>3 · A custom annotation marker</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name       = "default"
    annotation = "orchestrator:terraform:platform-team"
  }
}
```

> 🔒 Keep the `orchestrator:terraform` prefix so Terraform-managed objects stay identifiable in APIC. This suite defaults `annotation` to `orchestrator:terraform`; override it only to extend, not to erase, that marker.
</details>

<details><summary><strong>4 · User metadata via the annotations (tagAnnotation) list</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name = "default"
    annotations = {
      "cost-center" = "CC-4021"
      "environment" = "production"
      "owner"       = "network-platform"
    }
  }
}
```

> ℹ️ `annotations` is given as an ergonomic `{ key = value }` map and rendered as the ACI `tagAnnotation` `{key, value}` list. Keys are unique by construction.
</details>

<details><summary><strong>5 · Classification tags (tagTag) list</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name = "default"
    tags = {
      "tier" = "gold"
      "pci"  = "in-scope"
    }
  }
}
```

> ℹ️ `tags` maps to the ACI `tagTag` list — use it for classification/labeling distinct from the free-form `annotations`.
</details>

<details><summary><strong>6 · Ownership and correlation keys</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name      = "default"
    owner_key = "cmdb-9911"
    owner_tag = "provisioned-by-network-automation"
  }
}
```

> ℹ️ `owner_key` and `owner_tag` let external systems correlate this object with their own records — neither carries security posture.
</details>

<details><summary><strong>7 · Explicit "learning" mode (matches the secure default)</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name = "default"
    mode = "learning"
  }
}
```

> 💡 Spelling out `mode = "learning"` explicitly is equivalent to omitting it, but makes the intended operating state visible in the diff for reviewers.
</details>

<details><summary><strong>8 · Staging a new policy fully disabled</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name = "staging-fwp"
    mode = "disabled"
  }
}
```

> ℹ️ Useful when standing up a policy object ahead of a maintenance window, before beginning the `disabled` → `learning` → `enabled` transition.
</details>

<details><summary><strong>9 · Enabling enforcement only after an observation window</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name = "default"
    mode = "enabled" # apply only after a prior "learning" apply has run and been reviewed
  }
}
```

> ⚠️ Never let `mode` jump from `"disabled"` straight to `"enabled"` in a single apply. Run a `"learning"` apply first, allow an observation window, review learned traffic, and only then change `mode` to `"enabled"` in a follow-up apply.
</details>

<details><summary><strong>10 · A fully-annotated firewall policy (all metadata)</strong></summary>

```hcl
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"

  firewall_policy = {
    name        = "default"
    mode        = "learning"
    name_alias  = "Fabric Distributed Firewall"
    description = "ACI Virtual Edge distributed firewall policy"
    owner_key   = "cmdb-9911"
    owner_tag   = "network-automation"
    annotations = { "cost-center" = "CC-4021", "environment" = "production" }
    tags        = { "tier" = "gold" }
  }
}
```

</details>

<details><summary><strong>11 · Least-privilege operating model (documentation variant)</strong></summary>

```hcl
# Configure the provider with a login scoped to fabric infrastructure policy —
# a firewall policy cannot be delegated to a tenant-admin role.
provider "aci" {
  # username    = "svc-fabric-infra"    # a role with write on fabric infra
  #                                      # policy, scoped to the "all" security domain
  # private_key = var.apic_private_key   # signature auth avoids login-rate limits
  # cert_name   = "terraform-cert"
  # url         = "https://apic.example.com"
  # insecure    = false
}

module "firewall_policy" {
  source          = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"
  firewall_policy = { name = "default" }
}
```

> 🔒 A firewall policy is a fabric-scoped action, typically performed by an administrator whose role spans the fabric-wide security domain. Prefer signature-based (X.509) auth for automation to avoid APIC login-rate thresholds.
</details>

<details><summary><strong>12 · Multiple named firewall policies (caller-side for_each)</strong></summary>

```hcl
locals {
  firewall_policies = {
    "default"  = { name = "default", mode = "learning" }
    "canary"   = { name = "canary-fwp", mode = "disabled", description = "Staged policy for a future canary VMM domain" }
  }
}

module "firewall_policies" {
  source   = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"
  for_each = local.firewall_policies

  firewall_policy = each.value
}

output "firewall_policy_dns" {
  value = { for k, m in module.firewall_policies : k => m.id }
}
```

> ℹ️ Most fabrics run a single, conventionally named firewall policy; `for_each` supports the less common case of staging additional named policies (e.g. for a canary VMM domain) before cutting a fabric over to them.
</details>

<details><summary><strong>13 · Reading outputs for audit and reference</strong></summary>

```hcl
module "firewall_policy" {
  source          = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"
  firewall_policy = { name = "default" }
}

output "firewall_policy_dn"   { value = module.firewall_policy.id }   # uni/infra/fwP-default
output "firewall_policy_name" { value = module.firewall_policy.name }
output "firewall_policy_mode" { value = module.firewall_policy.mode }
```

</details>

<details><summary><strong>14 · 🏗️ End-to-end composition — fabric-wide firewall policy alongside a tenant-scoped policy tree</strong></summary>

```hcl
provider "aci" {
  # configured + authenticated by the caller; insecure = false in production
}

# 1) A fabric-wide firewall policy — no parent DN, composes directly under uni/infra.
module "firewall_policy" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-firewall-policy.git?ref=v1.0.0"
  firewall_policy = {
    name = "default"
    mode = "learning"
  }
}

# 2) A tenant-scoped policy tree, composed independently of the firewall policy above —
#    the two live at different roots of the ACI Management Information Tree.
module "tenant" {
  source = "git::https://github.com/microsoftexpert/terraform-aci-tenant.git?ref=v1.0.0"
  tenant = { name = "core-prod", description = "Core production tenant" }
}

module "vrf" {
  source    = "git::https://github.com/microsoftexpert/terraform-aci-vrf.git?ref=v1.0.0"
  tenant_dn = module.tenant.id
  vrf       = { name = "core-vrf" }
}

module "bd" {
  source        = "git::https://github.com/microsoftexpert/terraform-aci-bridge-domain.git?ref=v1.0.0"
  tenant_dn     = module.tenant.id
  bridge_domain = { name = "app-bd", relation_to_vrf = { vrf_name = "core-vrf" } }
  subnets       = { "10.0.1.1/24" = { ip = "10.0.1.1/24" } }
}

output "firewall_policy_dn" { value = module.firewall_policy.id }
output "tenant_dn"          { value = module.tenant.id }
```

> 🏗️ A firewall policy has no parent DN and no in-suite consumer, so it does not wire into the tenant → VRF → bridge-domain chain the way tenant-scoped modules do. This composition shows both roots of the MIT — fabric infrastructure (`uni/infra`) and a tenant tree (`uni/tn-{name}`) — provisioned side by side from one root configuration.
</details>

## 📥 Inputs

| Name | Type | Required | Default | Description |
|---|---|:--:|---|---|
| `firewall_policy` | `object({...})` | ✅ | — | The firewall policy: `name` (required, immutable) plus `mode` and the metadata tail. |

<details><summary><strong>Full input schema (from <code>variables.tf</code>)</strong></summary>

```hcl
variable "firewall_policy" {
  type = object({
    name        = string                                     # REQUIRED, immutable (force-new), 1-64 chars
    mode        = optional(string, "learning")                # "disabled" | "learning" | "enabled"
    annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker (kept identifiable)
    name_alias  = optional(string, null)                     # GUI display alias
    description = optional(string, null)                     # free-form description
    owner_key   = optional(string, null)                     # client correlation key
    owner_tag   = optional(string, null)                     # client correlation tag
    annotations = optional(map(string), {})                  # tagAnnotation {key,value} pairs as a {key = value} map
    tags        = optional(map(string), {})                  # tagTag {key,value} pairs as a {key = value} map
  })
  # validation: name is 1-64 chars and matches ^[a-zA-Z0-9_.:-]+$ (ACI naming rules)
  # validation: mode is one of disabled, learning, enabled (confirmed against the live provider schema)
}
```

</details>

## 🧾 Outputs

| Output | Description | Notes |
|---|---|---|
| `id` | Firewall policy Distinguished Name (`uni/infra/fwP-{name}`) | Primary reference — no in-suite parent-DN consumer today. |
| `name` | Firewall policy name | For composition / audit. |
| `mode` | Current operating mode | For change-management review. |

## 🧠 Architecture Notes

- **One keystone, no children, no relations.** `aci_firewall_policy.this` is the single resource. The live
  provider schema exposes no `relation_to_*` attributes and no child resource type for this object — it is
  a terminal fabric-infra policy toggle.
- **Fabric scope, not tenant scope.** The DN format `uni/infra/fwP-{name}` and the absence of a
  `parent_dn`/`tenant_dn` attribute in the live schema both confirm this object composes directly under the
  fabric infrastructure container. This module intentionally takes no parent DN input — adding one would
  not match the object model.
- **Migrated (plugin-framework) shape.** `annotations` and `tags` are typed attributes, not HCL blocks. The
  module accepts them as `{ key = value }` maps and converts each to the provider's `[{ key, value }]` list
  form — ergonomic for callers, faithful to the schema for the provider.
- **Unmanaged when empty.** When `annotations` / `tags` are empty the module passes `null` rather than an
  empty list, so it never fights provider-computed state or produces a spurious diff.
- **`mode` carries real operational risk.** The two-value jump `disabled` → `enabled` is the one transition
  the provider documentation explicitly calls out as unsafe. This module does not attempt to enforce the
  intermediate `learning` step across applies (Terraform has no notion of "wait and observe between
  applies"); that discipline belongs to the operator's own change process, and is called out prominently
  here and in the Design Principles table below.
- **Immutable identity.** `firewall_policy.name` is force-new: a rename destroys and recreates the policy.
  The two `validation` blocks reject names that violate the ACI length/character rules at plan time, not
  apply time.

## 🧱 Design Principles

| Concern | Secure default | How to opt out (deliberately) |
|---|---|---|
| `firewall_policy.mode` | `"learning"` — the provider's own least-disruptive state; never `"enabled"` by default | Set `mode = "enabled"` explicitly, only after a prior `"learning"` apply and an observation window. |
| `firewall_policy.annotation` | `orchestrator:terraform` — Terraform-managed objects stay identifiable in APIC | Extend the marker (e.g. add a team suffix); do not blank it. |
| `annotations` / `tags` | `{}` — no user metadata managed, no spurious diffs | Populate the maps explicitly. |
| Transport (provider) | This suite instructs callers to set `insecure = false` with CA trust | The provider default is `insecure = true`; do not keep it as a steady state. |
| Secrets | None accepted or emitted | n/a — the firewall policy carries no secret material; credentials are provider config. |

## 🚀 Runbook

```bash
# From the module directory (offline, no credentials, no backend):
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the module by immutable tag: `?ref=v1.0.0` — never a branch.
- This module is plan-only from the library's perspective. A human runs `terraform plan` / `apply` against a
  sub-production APIC from their own pipeline, with a login scoped to the permissions above, and follows the
  `disabled` → `learning` → `enabled` transition sequence deliberately across separate applies. No cloud
  apply happens here.

## 🧪 Testing

The offline proof gate for this module:

- ✅ `terraform validate` — parses the module, resolves the `firewall_policy` object type, runs the
  `name` and `mode` validations, and confirms every argument exists in the provider schema.
- ✅ `terraform fmt -check` — canonical formatting.
- ⛔ **Not exercised offline** (only a real `plan` / `apply` against an APIC covers these): whether a
  `mode` change from `"learning"` to `"enabled"` is safe to make right now (that depends on fabric traffic
  state, not on anything Terraform can see), APIC-side name-collision checks, and the computed DN returned
  as `id`.

## 💬 Example Output

```text
$ terraform output
id   = "uni/infra/fwP-default"
mode = "learning"
name = "default"
```

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `firewall_policy.name must be 1-64 characters` | Name is empty or too long | Use a 1-64 character name. |
| `firewall_policy.name may contain only letters, digits, and the characters _ . : -` | Name has spaces or unsupported characters | Remove spaces/special characters (ACI naming rules). |
| `firewall_policy.mode must be one of: disabled, learning, enabled` | `mode` set to an unsupported value | Use one of the three documented values. |
| Changing `name` wants to destroy/recreate the policy | `firewall_policy.name` is immutable (force-new) | Treat a rename as a migration; expect the policy to be replaced. |
| Traffic loss or unexpected drops after a `mode` change | `mode` was moved directly from `"disabled"` to `"enabled"` | Roll back to `"learning"`, allow an observation window, review learned traffic, then move to `"enabled"` in a separate apply. |
| `Post ... 401` / authentication error | Provider not configured or wrong credentials | Configure the `aci` provider with valid credentials and `url`; prefer signature auth for automation. |
| TLS verification error against the APIC | `insecure = false` (correct) but no CA trust | Install the APIC's CA chain in the caller's trust store rather than reverting to `insecure = true`. |

## 🔗 Related Docs

- Cisco ACI provider — [`aci_firewall_policy`](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs/resources/firewall_policy)
- Cisco ACI provider — [provider configuration & authentication](https://registry.terraform.io/providers/CiscoDevNet/aci/latest/docs)
- Cisco APIC object model — class `nwsFwPol` (the ACI Virtual Edge distributed-firewall policy).
- Sibling modules in the fabric-infra domain: `terraform-aci-vlan-pool`, `terraform-aci-physical-domain`,
  `terraform-aci-attachable-access-entity-profile`.
- This module's `SCOPE.md` — the cross-module contract.

---

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
