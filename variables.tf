variable "firewall_policy" {
  description = <<-EOT
    The ACI firewall policy to manage (resource aci_firewall_policy, class nwsFwPol,
    DN uni/infra/fwP-{name}).

    A firewall policy is a fabric infrastructure object — it configures the
    operating mode of the ACI Virtual Edge distributed firewall for the whole
    fabric and lives directly under `uni/infra`, not under a tenant. It takes
    no parent DN. The minimal call (only `name`) produces the safe object: the
    Terraform orchestrator annotation is preserved so the object is
    identifiable in APIC, and `mode` is left at the provider's own
    `"learning"` default rather than forced to a value that could disrupt
    traffic.

    object({
      name        = string                                     # REQUIRED. Firewall policy name; immutable — a change forces replacement. 1-64 chars.
      mode        = optional(string, "learning")                # Operating mode: "disabled", "learning", or "enabled". Never jump directly from "disabled" to "enabled" — traverse "learning" first, or traffic loss can result.
      annotation  = optional(string, "orchestrator:terraform") # ACI annotation marker; preserved so Terraform-managed objects are identifiable in APIC.
      name_alias  = optional(string, null)                     # Display alias shown in the APIC GUI.
      description = optional(string, null)                     # Free-form description.
      owner_key   = optional(string, null)                     # Client key for entity correlation.
      owner_tag   = optional(string, null)                     # Client tag (e.g. who/what created the object).
      annotations = optional(map(string), {})                  # ACI tagAnnotation {key,value} pairs, given as a {key = value} map. Empty manages none.
      tags        = optional(map(string), {})                  # ACI tagTag {key,value} pairs, given as a {key = value} map. Empty manages none.
    })
  EOT

  type = object({
    name        = string
    mode        = optional(string, "learning")
    annotation  = optional(string, "orchestrator:terraform")
    name_alias  = optional(string, null)
    description = optional(string, null)
    owner_key   = optional(string, null)
    owner_tag   = optional(string, null)
    annotations = optional(map(string), {})
    tags        = optional(map(string), {})
  })

  validation {
    condition     = length(var.firewall_policy.name) >= 1 && length(var.firewall_policy.name) <= 64
    error_message = "firewall_policy.name must be 1-64 characters (the ACI managed-object name limit)."
  }

  validation {
    condition     = can(regex("^[a-zA-Z0-9_.:-]+$", var.firewall_policy.name))
    error_message = "firewall_policy.name may contain only letters, digits, and the characters _ . : - (ACI naming rules; no spaces)."
  }

  validation {
    condition     = contains(["disabled", "learning", "enabled"], var.firewall_policy.mode)
    error_message = "firewall_policy.mode must be one of: disabled, learning, enabled (verified against the live provider schema)."
  }
}
