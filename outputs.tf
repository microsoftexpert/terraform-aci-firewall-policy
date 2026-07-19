output "id" {
  description = <<-EOT
    Distinguished Name (DN) of the firewall policy — uni/infra/fwP-{name}. This
    is a fabric infrastructure object DN; it has no downstream tenant-scoped
    consumers, but is useful for audit, reference, and out-of-band lookup.
  EOT
  value       = aci_firewall_policy.this.id
}

output "name" {
  description = "The firewall policy name (nwsFwPol.name)."
  value       = aci_firewall_policy.this.name
}

output "mode" {
  description = "The firewall policy's current operating mode (disabled, learning, or enabled)."
  value       = aci_firewall_policy.this.mode
}
