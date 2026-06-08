output "id" {
  description = "KMS key id (UUID format, e.g. `a1b2c3d4-...`). Same value as `key_id` — kept for naming consistency across wanted-cloud modules where `id` is the canonical Terraform identifier."
  value       = aws_kms_key.this.id
}

output "key_id" {
  description = "KMS key id (UUID format). Same value as `id` but explicitly named to match AWS API terminology — most KMS SDK / CLI calls accept this value (or its alias name, or its ARN)."
  value       = aws_kms_key.this.key_id
}

output "arn" {
  description = "ARN of the KMS key (format: `arn:aws:kms:<region>:<account-id>:key/<key-id>`). The canonical reference for cross-service wiring (S3 bucket encryption, CloudWatch log group encryption, RDS storage encryption, EBS volume encryption, etc.)."
  value       = aws_kms_key.this.arn
}

output "description" {
  description = "Resolved description of the key. Pass-through of var.description; null when unset."
  value       = aws_kms_key.this.description
}

output "key_usage" {
  description = "Resolved key_usage of the key. Pass-through of var.key_usage."
  value       = aws_kms_key.this.key_usage
}

output "key_spec" {
  description = "Resolved key spec. Pass-through of var.key_spec; under the hood this is the v5.x provider attribute `customer_master_key_spec` (the AWS API still calls it `key_spec`, which is why the module surfaces the AWS-API-aligned name)."
  value       = aws_kms_key.this.customer_master_key_spec
}

output "policy" {
  description = "Key policy as stored by AWS. Pass-through of var.policy when set; otherwise the AWS-generated default policy (which grants `kms:*` to the AWS account root). Normalized by the provider (whitespace stripped, key order canonicalized)."
  value       = aws_kms_key.this.policy
}

output "multi_region" {
  description = "Whether the key is a multi-region primary. Pass-through of var.multi_region — `false` for standard single-region keys (the default)."
  value       = aws_kms_key.this.multi_region
}

output "rotation_enabled" {
  description = "Whether automatic key-material rotation is enabled. Pass-through of `enable_key_rotation`. Only meaningful for symmetric keys (AWS rejects rotation on asymmetric and HMAC keys; the module enforces this constraint at plan time)."
  value       = aws_kms_key.this.enable_key_rotation
}

output "aliases" {
  description = "Flat list of resolved alias names (e.g. `[\"alias/my-app-prod\", \"alias/legacy-app-name\"]`). Useful for downstream resources that reference the key by alias rather than by id (e.g. S3 bucket encryption can take `alias/<name>` directly)."
  value       = [for a in aws_kms_alias.this : a.name]
}

output "alias_arns" {
  description = "Flat list of alias ARNs (format: `arn:aws:kms:<region>:<account-id>:alias/<name>`). Use when a consumer requires the fully-qualified alias ARN rather than the bare alias name."
  value       = [for a in aws_kms_alias.this : a.arn]
}

output "tags_all" {
  description = "Full tag set on the key, including any provider-level default tags inherited from the AWS provider's `default_tags` block. Use this output (not var.tags) when asserting the effective tag state, e.g. in org-level tag-policy compliance checks. The `aws_kms_alias` resource is not taggable, so aliases inherit no tags at all."
  value       = aws_kms_key.this.tags_all
}
