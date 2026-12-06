# ADR-0003 (settings and rulesets as code) and ADR-0004 (leak prevention).

# The repository already exists; adopt it rather than recreate it.
import {
  to = github_repository.this
  id = var.repository
}

resource "github_repository" "this" {
  name         = var.repository
  description  = "Source for loosegrip.com, developed in the open."
  homepage_url = "https://loosegrip.com"

  # Making the repository public is the final, deliberate step of the first
  # apply (ADR-0004). Rulesets and secret scanning require it on this plan.
  visibility = "public"

  has_issues      = true
  has_projects    = false
  has_wiki        = false
  has_discussions = false

  # Squash-only merges keep main linear (matches the ruleset below).
  allow_squash_merge          = true
  allow_merge_commit          = false
  allow_rebase_merge          = false
  allow_auto_merge            = false
  allow_update_branch         = true
  delete_branch_on_merge      = true
  squash_merge_commit_title   = "PR_TITLE"
  squash_merge_commit_message = "PR_BODY"

  # ADR-0004 GitHub layer. Secret scanning cannot be enabled while the
  # repository is private on this plan (GitHub returns 422), so the first
  # apply runs with -var enable_secret_scanning=false and a second apply
  # turns it on. See README.md.
  dynamic "security_and_analysis" {
    for_each = var.enable_secret_scanning ? [1] : []
    content {
      secret_scanning {
        status = "enabled"
      }
      secret_scanning_push_protection {
        status = "enabled"
      }
    }
  }

  archive_on_destroy = true

  lifecycle {
    prevent_destroy = true
  }
}

resource "github_repository_vulnerability_alerts" "this" {
  repository = github_repository.this.name
  enabled    = true
}

resource "github_repository_dependabot_security_updates" "this" {
  repository = github_repository.this.name
  enabled    = true

  depends_on = [github_repository_vulnerability_alerts.this]
}

# Supply-chain controls for Actions (ADR-0003): GitHub itself rejects any
# action that is not pinned to a full commit SHA or not on the allowlist.
resource "github_actions_repository_permissions" "this" {
  repository           = github_repository.this.name
  enabled              = true
  allowed_actions      = "selected"
  sha_pinning_required = true

  allowed_actions_config {
    github_owned_allowed = true
    verified_allowed     = false
    patterns_allowed = [
      "hashicorp/setup-terraform@*",
      "terraform-linters/setup-tflint@*",
      "zizmorcore/zizmor-action@*",
    ]
  }
}

resource "github_workflow_repository_permissions" "this" {
  repository                       = github_repository.this.name
  default_workflow_permissions     = "read"
  can_approve_pull_request_reviews = false
}

resource "github_repository_ruleset" "main" {
  name        = "main"
  repository  = github_repository.this.name
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  # No bypass actors, on purpose (ADR-0003). Exceptions go through a reviewed PR.

  rules {
    deletion                = true
    non_fast_forward        = true
    required_linear_history = true

    pull_request {
      allowed_merge_methods             = ["squash"]
      required_approving_review_count   = 0
      required_review_thread_resolution = true
    }

    required_status_checks {
      strict_required_status_checks_policy = true

      required_check {
        context = var.required_check
        # 15368 is the GitHub Actions app: the check must come from Actions,
        # so another app or a commit status cannot spoof it.
        integration_id = 15368
      }
    }
  }
}
