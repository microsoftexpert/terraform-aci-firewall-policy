# ── Keystone: the firewall policy ──────────────────────────────────────────────
# The firewall policy (nwsFwPol) is a fabric infrastructure object; its id is the
# Distinguished Name (DN) uni/infra/fwP-{name}. Unlike tenant-scoped objects it
# takes no parent DN — it composes directly under uni/infra, so there is no
# `<parent>_dn` variable and no parent attribute to wire on the resource. `name`
# is immutable — a change forces a new firewall policy.
resource "aci_firewall_policy" "this" {
  name = var.firewall_policy.name
  mode = var.firewall_policy.mode

  annotation  = var.firewall_policy.annotation
  name_alias  = var.firewall_policy.name_alias
  description = var.firewall_policy.description
  owner_key   = var.firewall_policy.owner_key
  owner_tag   = var.firewall_policy.owner_tag

  # ACI metadata lists (tagAnnotation / tagTag). Accepted as {key = value} maps for
  # ergonomics and converted to the provider's {key, value} object shape. Left
  # unmanaged (null) when empty so the module never fights provider-computed state.
  annotations = length(var.firewall_policy.annotations) > 0 ? [
    for k, v in var.firewall_policy.annotations : { key = k, value = v }
  ] : null
  tags = length(var.firewall_policy.tags) > 0 ? [
    for k, v in var.firewall_policy.tags : { key = k, value = v }
  ] : null
}
