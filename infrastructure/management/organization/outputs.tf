output "root_id" {
  description = "ID of the organization root."
  value       = local.root_id
}

output "loosegrip_ou_id" {
  description = "ID of the loosegrip OU (use as parent_id for accounts and sub-OUs)."
  value       = aws_organizations_organizational_unit.loosegrip.id
}

output "loosegrip_ou_arn" {
  description = "ARN of the loosegrip OU."
  value       = aws_organizations_organizational_unit.loosegrip.arn
}

output "account_ids" {
  description = "Account IDs by key. Local use only: do not paste into the repository or issues."
  value       = { for k, a in aws_organizations_account.this : k => a.id }
}
