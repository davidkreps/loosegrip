output "repository_url" {
  description = "URL of the repository on GitHub."
  value       = github_repository.this.html_url
}

output "ruleset_id" {
  description = "ID of the main branch ruleset (needed to edit or disable it through the API in an emergency)."
  value       = github_repository_ruleset.main.ruleset_id
}
