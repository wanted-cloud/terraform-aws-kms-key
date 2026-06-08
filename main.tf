/*
 * # wanted-cloud/terraform-aws-kms-key
 *
 * Terraform building block managing an AWS KMS Customer-Managed Key (CMK) with inline key policy and zero or more aliases.
 */

resource "aws_kms_key" "this" {
  description                        = var.description
  key_usage                          = var.key_usage
  customer_master_key_spec           = var.key_spec
  policy                             = var.policy
  deletion_window_in_days            = var.deletion_window_in_days
  is_enabled                         = var.is_enabled
  enable_key_rotation                = var.enable_key_rotation
  rotation_period_in_days            = var.rotation_period_in_days
  multi_region                       = var.multi_region
  bypass_policy_lockout_safety_check = var.bypass_policy_lockout_safety_check
  custom_key_store_id                = var.custom_key_store_id

  # NOTE: `origin` is NOT exposed as a v5.x provider attribute on
  # `aws_kms_key` (verified via `terraform providers schema -json` against
  # AWS provider 5.100.0). The provider derives the underlying AWS API
  # `Origin` field internally from `custom_key_store_id` (AWS_CLOUDHSM) and
  # `xks_key_id` (EXTERNAL_KEY_STORE). The wanted-cloud v0.1 module ships
  # only the standard AWS_KMS origin — EXTERNAL (BYOK) and AWS_CLOUDHSM
  # flows are intentionally out of scope (BYOK requires importing key
  # material via a separate AWS API call after creation, which Terraform
  # does not manage; CloudHSM additionally requires a custom key store).

  tags = merge(local.metadata.tags, var.tags)

  # The aws_kms_key resource exposes ONLY a `create` op in its `timeouts {}`
  # block in the AWS provider schema (v5.x) — verified via `terraform
  # providers schema -json`. No read/update/delete timeouts are wired (and
  # wiring them would error). Resource-type-keyed timeout overrides remain
  # surfaced through var.metadata.resource_timeouts for cross-module
  # consistency.
  timeouts {
    create = try(local.metadata.resource_timeouts["aws_kms_key"]["create"], local.metadata.resource_timeouts["default"]["create"])
  }
}

resource "aws_kms_alias" "this" {
  for_each = var.alias_names

  name          = each.value
  target_key_id = aws_kms_key.this.key_id

  # NOTE: `aws_kms_alias` exposes neither `tags` nor a `timeouts {}` block in
  # the AWS provider schema (v5.x) — verified via `terraform providers
  # schema -json`. The for_each key is the alias name itself, so the state
  # address (e.g. `module.kms.aws_kms_alias.this["alias/my-app-prod"]`) is
  # human-readable and stable across plans.
}
