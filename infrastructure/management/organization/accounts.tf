# ADR-0005: shared infrastructure OU and one OU per project, with one account per environment.

resource "aws_organizations_organizational_unit" "infrastructure" {
  name      = "infrastructure"
  parent_id = aws_organizations_organizational_unit.loosegrip.id
}

resource "aws_organizations_organizational_unit" "web" {
  name      = "web"
  parent_id = aws_organizations_organizational_unit.loosegrip.id
}

locals {
  accounts = {
    shared_services = {
      name      = "loosegrip-shared-services"
      parent_id = aws_organizations_organizational_unit.infrastructure.id
    }
    web_prod = {
      name      = "loosegrip-web-prod"
      parent_id = aws_organizations_organizational_unit.web.id
    }
  }
}

# Accounts are effectively permanent (closure is quota-limited), so Terraform never closes them.
# `name` is ForceNew in the provider; renames go through the Account Management PutAccountName API.
# `email` is also ForceNew; it is used once, at creation, so later plans need no personal data.
# Change a root email through the console or the Account Management API.
# `role_name` is only read at creation. The default OrganizationAccountAccessRole it creates is
# the bootstrap path from the management account; day-to-day access is through Identity Center.
resource "aws_organizations_account" "this" {
  for_each = local.accounts

  name                       = each.value.name
  email                      = "${var.account_email_local_part}+${each.value.name}@${var.account_email_domain}"
  parent_id                  = each.value.parent_id
  iam_user_access_to_billing = "DENY"
  close_on_deletion          = false

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [name, email, role_name]
  }
}
