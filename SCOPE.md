# SCOPE.md — terraform-aci-firewall-policy

## Design intent

This module manages a single Cisco ACI **firewall policy** (`aci_firewall_policy`, class `nwsFwPol`, DN
`uni/infra/fwP-{name}`) — a fabric infrastructure object that configures the operating mode of the ACI
Virtual Edge distributed firewall. Unlike tenant-scoped objects, a firewall policy is not created under a
tenant, application profile, or any other policy container: it lives directly under the fabric
infrastructure container `uni/infra`. This module keeps that fabric-level toggle small, identifiable (the
`orchestrator:terraform` annotation is preserved), and defaults to the provider's own least-disruptive
operating mode rather than forcing full enforcement on the first apply.

## In scope

- `aci_firewall_policy.this` — the firewall policy (single keystone). Includes the metadata tail
  (`annotation`, `name_alias`, `description`, `owner_key`, `owner_tag`), the `annotations` / `tags`
  key-value lists, and the `mode` operating-state field.

## Out of scope / consumed by DN

- Nothing composes **under** a firewall policy in the ACI object model — it carries no child objects and no
  `relation_to_*` attributes in the live provider schema. It is a terminal, fabric-scoped policy object.
- The ACI Virtual Edge VMM domain(s) that a firewall policy governs are configured and associated
  separately (VMM domain / vSwitch policy modules); this module does not manage that association.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `firewall_policy` | `object({ name, mode, annotation, name_alias, description, owner_key, owner_tag, annotations, tags })` | caller |

The firewall policy is a fabric-infrastructure object — it takes **no** parent DN (it composes directly
under `uni/infra`, not under a tenant), and it never takes credentials or the APIC URL (those are
provider/caller configuration).

## 🔑 Required APIC Roles & Privileges

- **Create / modify / delete a firewall policy:** a role with **write** privilege over fabric
  infrastructure policy (e.g. `admin`, or a custom role granted the `nw-svc-policy` / infrastructure-policy
  privilege) scoped to the `all` (or an equivalent fabric-wide) security domain — firewall policy is a
  fabric-infra object, not a tenant-delegable one.
- **Read-only verification:** any role with **read** privilege over fabric infrastructure policy.

## Cisco ACI Prerequisites

- A reachable APIC whose version is compatible with the `~> 2.20` provider, configured and authenticated by
  the caller (never in this module).
- In production, the provider set with `insecure = false` and proper CA trust (the provider default
  `insecure = true` is not a safe steady state).
- `uni/infra` always exists on a running fabric — no separate parent object needs to be created first.
- If transitioning an existing policy's `mode` toward `"enabled"`, the ACI Virtual Edge distributed-firewall
  traffic-learning workflow (disabled → learning → enabled, with an observation window) should already be
  underway; this module does not perform that workflow for you.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | Firewall policy DN (`uni/infra/fwP-{name}`) | audit / out-of-band reference (no in-suite module currently consumes it as a parent DN) |
| `name` | Firewall policy name | composition / audit |
| `mode` | Current operating mode (`disabled`, `learning`, `enabled`) | audit / change-management review |

## Provider gotchas

- `name` is immutable (force-new) — a change replaces the firewall policy.
- The live provider schema exposes **no `parent_dn` or `tenant_dn` attribute** on `aci_firewall_policy` —
  confirmed against the schema and the provider documentation's DN format (`uni/infra/fwP-{name}`). This
  module correctly takes no parent DN input; do not add one.
- `mode` is a closed enum verified against the live provider schema: `disabled`, `learning`, `enabled`.
  **Never transition directly from `"disabled"` to `"enabled"`** — the provider documentation warns this can
  cause traffic loss; the supported path is `disabled` → `learning` (allow an observation window) →
  `enabled`.
- `aci_firewall_policy` exposes `annotations` / `tags` as typed `{key, value}` lists (migrated
  plugin-framework shape), the same pattern used across this suite's other migrated resources.
- `annotation` (singular, the orchestrator marker) and `annotations` (plural, the tagAnnotation list) are
  distinct fields — both are managed here.
- Password authentication is subject to APIC login-rate thresholds; signature-based (X.509) auth is
  preferred for automation.

## Design decisions

- Per this module suite's standalone-keystone convention, the single resource is
  `aci_firewall_policy.this` and the policy `id` (its DN) is emitted first for cross-module wiring.
- Per this suite's secure-by-default convention, the minimal call preserves the `orchestrator:terraform`
  annotation, manages no user metadata, and leaves `mode` at the provider's own `"learning"` default rather
  than forcing an enforcement posture (`"enabled"`) that could disrupt traffic without following the
  documented transition sequence.
- Per this suite's type-is-the-contract convention, `annotations` / `tags` are accepted as `{key = value}`
  maps (unique keys by construction) and converted to the provider's list shape, `name` is
  length/character validated at plan time, and `mode` is enum-validated at plan time against the exact
  values confirmed live against the provider.
- Per this suite's scope convention, the firewall policy takes no parent DN — its scope is the fabric
  infrastructure container `uni/infra`, which is not itself a managed resource in this suite — and no
  provider configuration; authentication is the caller's concern.
