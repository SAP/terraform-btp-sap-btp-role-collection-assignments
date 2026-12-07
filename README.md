[![REUSE status](https://api.reuse.software/badge/github.com/SAP/terraform-btp-sap-btp-role-collection-assignments)](https://api.reuse.software/info/github.com/SAP/terraform-btp-sap-btp-role-collection-assignments)
[![OpenSSF Best Practices](https://www.bestpractices.dev/projects/12772/badge)](https://www.bestpractices.dev/projects/12772)
[![CodeQL](https://github.com/SAP/terraform-btp-sap-btp-role-collection-assignments/actions/workflows/github-code-scanning/codeql/badge.svg)](https://github.com/SAP/terraform-btp-sap-btp-role-collection-assignments/actions/workflows/github-code-scanning/codeql)

# Terraform Module for Role Collection Assignments on SAP BTP

This module manages [role collection assignments](https://registry.terraform.io/providers/SAP/btp/latest/docs/resources/subaccount_role_collection_assignment) on SAP BTPat the subaccount level.

## Motivation

The SAP BTP Terraform provider resource `btp_subaccount_role_collection_assignment` assigns a single role collection to exactly one user or one group per resource instance. In practice, organizations need to assign multiple role collections to multiple groups and users, which leads to repetitive and error-prone configurations:

```terraform
resource "btp_subaccount_role_collection_assignment" "viewer_group_a" {
  subaccount_id        = var.subaccount_id
  role_collection_name = "Subaccount Viewer"
  group_name           = "Group A"
  origin               = "sap.default"
}

resource "btp_subaccount_role_collection_assignment" "viewer_group_b" {
  subaccount_id        = var.subaccount_id
  role_collection_name = "Subaccount Viewer"
  group_name           = "Group B"
  origin               = "sap.default"
}

# ... and so on for every combination
```

This module eliminates that boilerplate. You provide a list of role collections, each with its associated groups or users, and the module flattens these into individual `for_each`-managed resources. Composite keys derived from the role collection name, the assignee, and the identity provider origin ensure **stable resource addresses** — reordering or extending the input lists does not cause unintended drift or resource re-creation.

## Usage

### Authentication and security

This module uses the SAP BTP provider configured by the calling root module and supports all authentication mechanisms offered by that provider. It does not require `BTP_USERNAME`/`BTP_PASSWORD` or implement its own authentication. See the [provider authentication documentation](https://registry.terraform.io/providers/SAP/btp/latest/docs#authentication) for configuration and prerequisites for your selected provider version.

**Automation and CI/CD should use the provider's more secure authentication options instead of a long-lived user password:**

- Prefer short-lived JWT bearer assertions with a trusted custom identity provider, supplied at runtime through `BTP_ASSERTION`. Configure the identity provider's trust for the intended automation workload.
- Alternatively, use X.509 authentication with SAP Cloud Identity Services and the provider's `tls_client_certificate`, `tls_client_key`, and `tls_idp_url` settings. Protect the private key, use limited certificate lifetimes, and automate certificate renewal and rotation.
- For local testing and interactive desktop use, use the provider's [Single Sign-On support](https://registry.terraform.io/providers/SAP/btp/latest/docs#single-sign-on) (`BTP_ENABLE_SSO=true`) with MFA enforced by your identity provider. This SSO flow is not intended for CI/CD. The provider's username/password flow does not support MFA.

The executing identity requires the `Subaccount Administrator` role collection in the target subaccount to manage role collection assignments. This authorization requirement comes from SAP BTP and is enforced by the platform. Use a dedicated automation identity and limit its access to the subaccounts it needs to manage. A compromised identity with assignment permissions can make unauthorized grants within that scope, regardless of whether the attacker uses Terraform or calls SAP BTP directly.

Keep passwords, tokens, and private keys out of source control and committed `.tfvars` files. Supply them at runtime from a protected CI secret store or secret manager, restrict access to runners and logs, and rotate or revoke credentials according to your organization's policy and immediately on suspected exposure. Environment variables are a delivery mechanism, not protection against a compromised runner. Review planned role collection grants before applying and monitor authorization changes through SAP BTP audit logs.

### Assignment data, state, and CI logs

Treat assignment data as confidential: Terraform state contains usernames (often email addresses), group names, role collection names, and identity provider origins. Together these identify who holds which permissions, including administrator roles. Plans and apply logs can expose the same information. The module's `for_each` resource addresses also contain assignee names with character substitutions; these substitutions provide no meaningful confidentiality. The `assignments_by_user_keys` and `assignments_by_group_keys` outputs expose these addresses' keys. Child-module outputs are printed when re-exported by a root module, as both runnable examples do.

The module currently does not mark its assignment inputs or key outputs sensitive. Its existing input format, resource addresses, and output sensitivity are retained for compatibility. Marking the entire assignment input sensitive would make the derived `for_each` keys invalid. Changing to opaque keys requires a planned state migration to avoid destroying and recreating assignments; marking existing module outputs sensitive can require callers to update their root outputs.

Consumers can omit identifying root outputs or mark them sensitive to suppress their normal CLI display. For example, in a root configuration using the module name shown below:

```terraform
output "assignments_by_user_keys" {
  description = "Assignment keys; restricted to authorized operators."
  value       = module.role_collection_assignment.assignments_by_user_keys
  sensitive   = true
}
```

This only hides that output in normal CLI summaries. It does not hide usernames in resource attributes or instance addresses. Terraform's `sensitive` flag does not encrypt or remove data from state or saved plans. JSON exports and explicitly querying a sensitive output by name can reveal its value. See [Terraform sensitive data guidance](https://developer.hashicorp.com/terraform/language/manage-sensitive-data).

Configure protection in the **calling root configuration and its execution environment**; this reusable module does not select or secure a backend:

- For shared or production use, configure a remote backend with encryption at rest and TLS in transit. Restrict state reads to identities authorized to see the assignment inventory, and state writes to trusted deployment and recovery operators. Scope access by environment and subaccount; encryption alone does not restrict authorized readers.
- Enable backend-supported locking, versioning or backups, and audit logging for state access and changes. Protect historical snapshots with the same access controls and retention policy, and test recovery. Locking prevents concurrent writes; it does not prevent an authorized writer from tampering with state.
- Restrict CI runners, logs, plan artifacts, and pull-request plan comments to the same authorized audience. Avoid publishing plans to public logs or broadly accessible artifacts. Limit retention and avoid debug logging during normal runs. Masking literal email addresses alone misses their transformed forms in resource addresses.
- Keep real assignment inputs, local state and backups, saved plans, and JSON exports out of source control. Use protected runtime inputs and storage; `.gitignore` is only an accidental-commit safeguard. Before using this module with real identities, verify who can read the backend, CI logs, and artifacts.
- Review planned grants and revocations in a restricted environment and apply the reviewed saved plan through a protected deployment workflow. Monitor both backend writes and SAP BTP authorization audit events. State tampering does not itself change BTP grants, but can affect subsequent Terraform operations performed with an authorized provider identity.

These controls also apply to local runs: secure the workstation and any local state, plan files, or terminal recordings. New controls do not remove data from existing logs, artifacts, backups, or repository history; review their access and retention separately.

### Assign role collections to groups

```terraform
module "role_collection_assignment" {
  source  = "SAP/rolecollection/btp"
  version = "0.1.0"

  subaccount_id     = "5cb53b0d-a5fc-44db-955e-9a72488fed74"
  default_origin_id = "sap.default"

  role_collection_assignments_by_group = [
    {
      role_collection_name = "Subaccount Viewer"
      group_names          = ["Platform Viewers", "Auditors"]
    },
    {
      role_collection_name = "Subaccount Administrator"
      group_names          = ["Platform Admins"]
    },
    {
      role_collection_name = "Destination Administrator"
      origin_id            = "sap.custom"
      group_names          = ["Integration Team"]
    }
  ]
}
```

### Assign role collections to users

```terraform
module "role_collection_assignment" {
  source  = "SAP/rolecollection/btp"
  version = "0.1.0"

  subaccount_id     = "5cb53b0d-a5fc-44db-955e-9a72488fed74"
  default_origin_id = "sap.default"

  role_collection_assignments_by_user = [
    {
      role_collection_name = "Subaccount Administrator"
      user_names           = ["alice@example.com", "bob@example.com"]
    },
    {
      role_collection_name = "Connectivity and Destination Administrator"
      origin_id            = "sap.custom"
      user_names           = ["carol@example.com"]
    }
  ]
}
```

### Origin handling

Each assignment entry supports an optional `origin_id` that overrides `default_origin_id` for that specific entry. A null or empty-string `origin_id` falls back to `default_origin_id`. Each resulting assignment must resolve to a non-empty origin.

### Assignment input validation

The module rejects null or empty role collection, group, and user names in resulting assignments and reports unusable origin fallbacks before resource creation. These inputs already failed in the module or provider. Subaccount ID validation remains delegated to the provider and BTP API. Names may contain spaces, punctuation, and Unicode, and usernames need not be email addresses. Whitespace-only names and origins remain accepted by the module for compatibility; operators should verify that they are intentional. Values are passed through unchanged; validation does not trim, lowercase, or otherwise rewrite identities. Existing resource addresses, origin fallback behavior, and empty per-entry user/group lists are preserved. An unused default origin is not validated.

These checks catch malformed inputs, not incorrect identities. They do not verify that a subaccount, role collection, origin, user, or group exists or belongs to the intended owner. Before applying, verify the complete subaccount, role collection, origin, and principal mapping against your authoritative BTP and IdP configuration. Use approved mappings in the calling configuration or deployment policy where available. Restrict who can create groups, change membership, or issue matching identity claims in the trusted IdP, and remove stale mappings before reusing identity names. Creating a matching group in an unrelated IdP does not grant access through the configured origin.

An accepted name-based mapping can still grant unintended access if a matching identity claim is later issued by the trusted IdP. String validation and one-time existence checks cannot prevent that lifecycle risk; BTP authorization and trusted-IdP controls remain the enforcement boundaries.

### Provider dependency locking

The repository and runnable examples include `.terraform.lock.hcl` files that record the selected provider version and checksums for macOS, Linux, and Windows on AMD64 and ARM64. CI uses `terraform init -lockfile=readonly` to enforce the committed selection and checksums. See [Updating provider lock files](CONTRIBUTING.md#updating-provider-lock-files) for the update procedure.

When you consume this module, Terraform uses **your root configuration's lock file**, not this module's lock file. Generate and commit your own `.terraform.lock.hcl`, include checksums for your execution platforms, and use `terraform init -lockfile=readonly` in CI. The provider range in `versions.tf` declares compatibility; your root lock file determines the selected version.

Terraform verifies registry provider packages against published checksums even on the first installation. A committed lock file additionally lets subsequent installations verify against previously recorded checksums and prevents unreviewed provider version changes. It does not establish that a provider release is safe; review provider updates and their provenance before accepting new checksums.

## Examples

- [Role collection assignment by group](examples/role-collection-assignment-by-group)
- [Role collection assignment by user](examples/role-collection-assignment-by-user)

## Support, Feedback, Contributing

❓ - If you have a *question* you can ask it here in [GitHub Discussions](https://github.com/SAP/terraform-btp-sap-btp-role-collection-assignments/discussions/).

🐞 - If you find a bug, feel free to create a [bug report](https://github.com/SAP/terraform-btp-sap-btp-role-collection-assignments/issues/new?assignees=&labels=bug%2Cneeds-triage&projects=&template=bug_report.yml&title=%5BBUG%5D).

💡 - If you have an idea for improvement or a feature request, please open a [feature request](https://github.com/SAP/terraform-btp-sap-btp-role-collection-assignments/issues/new?assignees=&labels=enhancement%2Cneeds-triage&projects=&template=feature_request.yml&title=%5BFEATURE%5D).

For more information about how to contribute, the project structure, and additional contribution information, see our [Contribution Guidelines](CONTRIBUTING.md).

> **Note**: We take Terraform's security and our users' trust seriously. If you believe you have found a security issue in the Terraform Module for Role Collection Assignments on SAP BTP, please responsibly disclose it. You find more details on the process in [our security policy](https://github.com/SAP/terraform-btp-sap-btp-role-collection-assignments/security/policy).

## Code of Conduct

Members, contributors, and leaders pledge to make participation in our community a harassment-free experience. By participating in this project, you agree to always abide by its [Code of Conduct](https://github.com/SAP/.github/blob/main/CODE_OF_CONDUCT.md).

## Licensing

Copyright 2026 SAP SE or an SAP affiliate company and `terraform-btp-sap-btp-role-collection-assignments` contributors. See our [LICENSE](LICENSE) for copyright and license information. Detailed information, including third-party components and their licensing/copyright information, is available [via the REUSE tool](https://api.reuse.software/info/github.com/SAP/).

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.14 |
| <a name="requirement_btp"></a> [btp](#requirement\_btp) | >= 1.22.0, < 2.0.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_btp"></a> [btp](#provider\_btp) | 1.22.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [btp_subaccount_role_collection_assignment.by_group](https://registry.terraform.io/providers/SAP/btp/latest/docs/resources/subaccount_role_collection_assignment) | resource |
| [btp_subaccount_role_collection_assignment.by_user](https://registry.terraform.io/providers/SAP/btp/latest/docs/resources/subaccount_role_collection_assignment) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_default_origin_id"></a> [default\_origin\_id](#input\_default\_origin\_id) | The default origin ID used when no specific origin ID is provided in a role collection assignment. | `string` | `null` | no |
| <a name="input_role_collection_assignments_by_group"></a> [role\_collection\_assignments\_by\_group](#input\_role\_collection\_assignments\_by\_group) | List of role collection assignments. Each entry defines a role collection and the groups to assign to it. | <pre>list(object({<br/>    role_collection_name = string<br/>    origin_id            = optional(string)<br/>    group_names          = list(string)<br/>  }))</pre> | `[]` | no |
| <a name="input_role_collection_assignments_by_user"></a> [role\_collection\_assignments\_by\_user](#input\_role\_collection\_assignments\_by\_user) | List of role collection assignments. Each entry defines a role collection and the users to assign to it. | <pre>list(object({<br/>    role_collection_name = string<br/>    origin_id            = optional(string)<br/>    user_names           = list(string)<br/>  }))</pre> | `[]` | no |
| <a name="input_subaccount_id"></a> [subaccount\_id](#input\_subaccount\_id) | The ID of the subaccount. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_assignments_by_group_count"></a> [assignments\_by\_group\_count](#output\_assignments\_by\_group\_count) | The number of role collection assignments that have been made using the group attribute. |
| <a name="output_assignments_by_group_keys"></a> [assignments\_by\_group\_keys](#output\_assignments\_by\_group\_keys) | The list of keys identifying each role collection assignment that have been made using the group attribute. |
| <a name="output_assignments_by_user_count"></a> [assignments\_by\_user\_count](#output\_assignments\_by\_user\_count) | The number of role collection assignments that have been made using the user attribute. |
| <a name="output_assignments_by_user_keys"></a> [assignments\_by\_user\_keys](#output\_assignments\_by\_user\_keys) | The list of keys identifying each role collection assignment that have been made using the user attribute. |
<!-- END_TF_DOCS -->
