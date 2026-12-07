<!-- BEGIN_TF_DOCS -->
# wanted-cloud/terraform-aws-kms-key

Terraform building block managing an AWS KMS Customer-Managed Key (CMK) with inline key policy and zero or more aliases.

## Table of contents

- [Requirements](#requirements)
- [Providers](#providers)
- [Variables](#inputs)
- [Outputs](#outputs)
- [Resources](#resources)
- [Usage](#usage)
- [Importing existing resources](#importing-existing-resources)
- [Gotchas](#gotchas)
- [Contributing](#contributing)

## Requirements

The following requirements are needed by this module:

- <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) (>= 1.9)

- <a name="requirement_aws"></a> [aws](#requirement\_aws) (5.100.0)

## Providers

The following providers are used by this module:

- <a name="provider_aws"></a> [aws](#provider\_aws) (5.100.0)

## Required Inputs

No required inputs.

## Optional Inputs

The following input variables are optional (have default values):

### <a name="input_alias_names"></a> [alias\_names](#input\_alias\_names)

Description: Set of alias names (each must start with `alias/`, must NOT start with `alias/aws/`, 1-250 chars after the prefix from the AWS allowed charset `[a-zA-Z0-9/_-]`). Empty set = no aliases. The for\_each key in the underlying `aws_kms_alias` resource is the alias name itself, so state addresses are human-readable (e.g. `module.kms.aws_kms_alias.this["alias/my-app-prod"]`). Supports multi-alias scenarios: a single key can carry both an old and a new alias during migration.

Type: `set(string)`

Default: `[]`

### <a name="input_bypass_policy_lockout_safety_check"></a> [bypass\_policy\_lockout\_safety\_check](#input\_bypass\_policy\_lockout\_safety\_check)

Description: Whether to bypass AWS's safety check that prevents you from deploying a key policy that grants no principal access to the key (which would render the key unusable forever, since key policies cannot be edited without `kms:PutKeyPolicy` permission on the policy itself). Default false — flip to true only when you are CERTAIN the policy is correct. Setting true can produce an unusable key.

Type: `bool`

Default: `false`

### <a name="input_custom_key_store_id"></a> [custom\_key\_store\_id](#input\_custom\_key\_store\_id)

Description: Identifier of a custom key store (typically a CloudHSM-backed store) where the key material lives. Optional; null = standard AWS-managed KMS (the common case). Setting this implicitly switches the underlying AWS API `Origin` to `AWS_CLOUDHSM`. v0.1 does NOT expose the `xks_key_id` knob for external key stores (EXTERNAL\_KEY\_STORE origin) — that is a niche flow and would be a separate module if needed. Forces replacement when changed.

Type: `string`

Default: `null`

### <a name="input_deletion_window_in_days"></a> [deletion\_window\_in\_days](#input\_deletion\_window\_in\_days)

Description: Number of days the key remains in PENDING\_DELETION state after `terraform destroy` before AWS actually deletes it. AWS hard bounds 7-30 inclusive. The window is NON-SKIPPABLE: during the window the key is unusable but recoverable via `kms:CancelKeyDeletion`. Default 30 (the AWS maximum) is the safest choice — full month to recover from accidental destroy.

Type: `number`

Default: `30`

### <a name="input_description"></a> [description](#input\_description)

Description: Human-readable description of the KMS key. Optional. 8192 characters or fewer. Description can be updated in place — no replacement is required.

Type: `string`

Default: `null`

### <a name="input_enable_key_rotation"></a> [enable\_key\_rotation](#input\_enable\_key\_rotation)

Description: Whether AWS automatically rotates the underlying key material on the configured `rotation_period_in_days` (default 365). The key ID and ARN stay the same; old ciphertext remains decryptable forever. CIS-recommended default `true`. ONLY valid for `key_spec = SYMMETRIC_DEFAULT` — AWS rejects rotation on asymmetric (RSA\_*, ECC\_*, SM2) and HMAC (HMAC\_*) keys at the API level; module enforces this constraint at plan time.

Type: `bool`

Default: `true`

### <a name="input_is_enabled"></a> [is\_enabled](#input\_is\_enabled)

Description: Whether the key is enabled for cryptographic operations. Default true. Disabling a key (false) preserves the key material but blocks every `kms:Encrypt`/`kms:Decrypt`/`kms:Sign`/`kms:Verify`/etc. call with `KMSDisabledException` — useful for break-glass procedures.

Type: `bool`

Default: `true`

### <a name="input_key_spec"></a> [key\_spec](#input\_key\_spec)

Description: Cryptographic algorithm / key type. Surfaced as `key_spec` (matching the AWS API) but maps to the v5.x provider attribute `customer_master_key_spec`. Default `SYMMETRIC_DEFAULT` (256-bit AES-GCM) covers the most common use case. Other values: `RSA_2048`/`RSA_3072`/`RSA_4096` (asymmetric encrypt/sign), `ECC_NIST_P256`/`ECC_NIST_P384`/`ECC_NIST_P521`/`ECC_SECG_P256K1` (asymmetric signing), `HMAC_224`/`HMAC_256`/`HMAC_384`/`HMAC_512` (HMAC), `SM2` (China region SM2 signing/encrypt). Forces replacement when changed.

Type: `string`

Default: `"SYMMETRIC_DEFAULT"`

### <a name="input_key_usage"></a> [key\_usage](#input\_key\_usage)

Description: Cryptographic operations the key supports. One of: `ENCRYPT_DECRYPT` (default; symmetric encryption keys + asymmetric encrypt/decrypt keys), `SIGN_VERIFY` (asymmetric signing keys), `GENERATE_VERIFY_MAC` (HMAC keys). Forces replacement when changed.

Type: `string`

Default: `"ENCRYPT_DECRYPT"`

### <a name="input_metadata"></a> [metadata](#input\_metadata)

Description: Metadata definitions for the module, this is optional construct allowing override of the module defaults defintions of validation expressions, error messages, resource timeouts and default tags.

Type:

```hcl
object({
    resource_timeouts = optional(
      map(
        object({
          create = optional(string, "30m")
          read   = optional(string, "5m")
          update = optional(string, "30m")
          delete = optional(string, "30m")
        })
      ), {}
    )
    tags                     = optional(map(string), {})
    validator_error_messages = optional(map(string), {})
    validator_expressions    = optional(map(string), {})
  })
```

Default: `{}`

### <a name="input_multi_region"></a> [multi\_region](#input\_multi\_region)

Description: Whether to create a multi-region primary key (replicable into other regions via `aws_kms_replica_key`, a SIBLING module not yet shipped in v0.1). Default false — opt in consciously: multi-region keys have different pricing, different ARN semantics (`mrk-...` key IDs), and different operational model. Forces replacement when changed.

Type: `bool`

Default: `false`

### <a name="input_policy"></a> [policy](#input\_policy)

Description: Inline key policy as a JSON string. Optional — when null, AWS attaches its default policy which grants `kms:*` to the AWS account root (full access). Build via `jsonencode({...})` or the `aws_iam_policy_document` data source. For cross-account shared keys, ALWAYS set an explicit policy. NOTE: do NOT also declare a sibling `aws_kms_key_policy` resource targeting the same key — the two patterns conflict and produce perpetual diffs.

Type: `string`

Default: `null`

### <a name="input_rotation_period_in_days"></a> [rotation\_period\_in\_days](#input\_rotation\_period\_in\_days)

Description: Number of days between automatic key-material rotations. Only meaningful when `enable_key_rotation = true`. AWS hard bounds 90-2560 inclusive. Leave null (the default) to use AWS's built-in default of 365 days.

Type: `number`

Default: `null`

### <a name="input_tags"></a> [tags](#input\_tags)

Description: Tags applied to the KMS key. Merged with module-level wanted-cloud:* tags (lower precedence) — caller tags win on key conflict. The `aws_kms_alias` resource is NOT taggable, so aliases inherit no tags.

Type: `map(string)`

Default: `{}`

## Outputs

The following outputs are exported:

### <a name="output_alias_arns"></a> [alias\_arns](#output\_alias\_arns)

Description: Flat list of alias ARNs (format: `arn:aws:kms:<region>:<account-id>:alias/<name>`). Use when a consumer requires the fully-qualified alias ARN rather than the bare alias name.

### <a name="output_aliases"></a> [aliases](#output\_aliases)

Description: Flat list of resolved alias names (e.g. `["alias/my-app-prod", "alias/legacy-app-name"]`). Useful for downstream resources that reference the key by alias rather than by id (e.g. S3 bucket encryption can take `alias/<name>` directly).

### <a name="output_arn"></a> [arn](#output\_arn)

Description: ARN of the KMS key (format: `arn:aws:kms:<region>:<account-id>:key/<key-id>`). The canonical reference for cross-service wiring (S3 bucket encryption, CloudWatch log group encryption, RDS storage encryption, EBS volume encryption, etc.).

### <a name="output_description"></a> [description](#output\_description)

Description: Resolved description of the key. Pass-through of var.description; null when unset.

### <a name="output_id"></a> [id](#output\_id)

Description: KMS key id (UUID format, e.g. `a1b2c3d4-...`). Same value as `key_id` — kept for naming consistency across wanted-cloud modules where `id` is the canonical Terraform identifier.

### <a name="output_key_id"></a> [key\_id](#output\_key\_id)

Description: KMS key id (UUID format). Same value as `id` but explicitly named to match AWS API terminology — most KMS SDK / CLI calls accept this value (or its alias name, or its ARN).

### <a name="output_key_spec"></a> [key\_spec](#output\_key\_spec)

Description: Resolved key spec. Pass-through of var.key\_spec; under the hood this is the v5.x provider attribute `customer_master_key_spec` (the AWS API still calls it `key_spec`, which is why the module surfaces the AWS-API-aligned name).

### <a name="output_key_usage"></a> [key\_usage](#output\_key\_usage)

Description: Resolved key\_usage of the key. Pass-through of var.key\_usage.

### <a name="output_multi_region"></a> [multi\_region](#output\_multi\_region)

Description: Whether the key is a multi-region primary. Pass-through of var.multi\_region — `false` for standard single-region keys (the default).

### <a name="output_policy"></a> [policy](#output\_policy)

Description: Key policy as stored by AWS. Pass-through of var.policy when set; otherwise the AWS-generated default policy (which grants `kms:*` to the AWS account root). Normalized by the provider (whitespace stripped, key order canonicalized).

### <a name="output_rotation_enabled"></a> [rotation\_enabled](#output\_rotation\_enabled)

Description: Whether automatic key-material rotation is enabled. Pass-through of `enable_key_rotation`. Only meaningful for symmetric keys (AWS rejects rotation on asymmetric and HMAC keys; the module enforces this constraint at plan time).

### <a name="output_tags_all"></a> [tags\_all](#output\_tags\_all)

Description: Full tag set on the key, including any provider-level default tags inherited from the AWS provider's `default_tags` block. Use this output (not var.tags) when asserting the effective tag state, e.g. in org-level tag-policy compliance checks. The `aws_kms_alias` resource is not taggable, so aliases inherit no tags at all.

## Resources

The following resources are used by this module:

- [aws_kms_alias.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/kms_alias) (resource)
- [aws_kms_key.this](https://registry.terraform.io/providers/hashicorp/aws/5.100.0/docs/resources/kms_key) (resource)

## Usage

> For more detailed examples navigate to `examples` folder of this repository.

Module was also published via Terraform Registry and can be used as a module from the registry.

```hcl
module "kms" {
  source  = "wanted-cloud/kms-key/aws"
  version = "~> 0.1"

  description = "Application data encryption key"

  alias_names = toset([
    "alias/my-app-prod",
  ])
}
```

This module is intentionally a **single-key building block** — one
`aws_kms_key` per module instance, plus a `for_each`-driven set of
`aws_kms_alias` resources keyed by alias name. The N-to-1 mapping
(declaring many keys) lives at the root / composition layer: callers
`for_each` the module or stamp explicit named instances. The building
block stays pure, so dependency inversion is preserved.

This module covers the CMK + its aliases only. The following sibling
concerns are **deliberately out of scope** for v0.1:

- **`aws_kms_replica_key`** — multi-region replica keys (sibling module,
  not yet shipped). When `var.multi_region = true` you can declare
  replicas in other regions out-of-band; v0.1 doesn't yet provide the
  `terraform-aws-kms-replica-key` building block.
- **`aws_kms_grant`** — programmatic per-principal grants. Grants are
  often managed at runtime by application code (not declaratively at
  deploy time) and would belong in a separate module if shipped.
- **`aws_kms_external_key`** — BYOK / imported key material. The flow
  requires importing material via a separate AWS API call AFTER resource
  creation, which Terraform won't manage.
- **`aws_kms_key_policy`** — separate-resource key policy management.
  The key policy is owned by this module via the inline `var.policy`
  argument; declaring a sibling `aws_kms_key_policy` against the same
  key produces perpetual diffs (both sides try to own the policy).

### Minimal — symmetric encrypt/decrypt key with two aliases

```hcl
terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

# Minimal example: a symmetric (SYMMETRIC_DEFAULT) Customer-Managed Key for
# application data encryption — the most common KMS use case. No explicit
# `policy` is set, so AWS attaches its default policy which grants `kms:*`
# to the AWS account root. This is the right choice for a single-account
# key consumed by services within the same account (S3, RDS, EBS, Secrets
# Manager, CloudWatch Logs, etc. — all of which call KMS via the calling
# principal's identity). For CROSS-ACCOUNT shared keys, ALWAYS set an
# explicit `policy` that grants access to the foreign account/principal.
#
# Two aliases are configured to demonstrate the multi-alias use case: a
# stable production alias (`alias/my-app-prod`) plus a legacy alias name
# (`alias/legacy-app-name`) preserved during a migration. Pointing both
# aliases at the same key id avoids any consumer code change while the
# migration is in flight.
module "kms" {
  source = "../.."

  description = "Application data encryption key"

  alias_names = toset([
    "alias/my-app-prod",
    "alias/legacy-app-name",
  ])

  tags = {
    Environment = "production"
    Owner       = "platform-team"
    Service     = "my-app"
  }
}
```

### Asymmetric — RSA-2048 sign/verify key with explicit key policy

```hcl
terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "5.100.0"
    }
  }
}

data "aws_caller_identity" "current" {}

# Asymmetric RSA_2048 signing key with an EXPLICIT policy that grants a
# specific IAM role permission to sign/verify with the key, plus the
# standard "allow account root full access" statement (which preserves the
# IAM-policy-driven access model on top of the key policy — without it, the
# only way to grant access to additional principals would be to edit the
# key policy itself, which requires kms:PutKeyPolicy).
#
# IMPORTANT: enable_key_rotation MUST be false for asymmetric keys. AWS
# rejects automatic rotation on any non-SYMMETRIC_DEFAULT key spec at the
# API level; the module enforces this cross-variable constraint at plan
# time. The explicit `enable_key_rotation = false` below is required even
# though false is conceptually the "default" for this key type.
data "aws_iam_policy_document" "signer_policy" {
  # Standard "root account full access" statement — preserves IAM-driven
  # access model on top of the key policy. Strongly recommended on every
  # CMK; without it, the key policy becomes the ONLY way to grant access.
  statement {
    sid    = "EnableIAMUserPermissions"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
    }
    actions   = ["kms:*"]
    resources = ["*"]
  }

  # Grant a specific Signer role permission to sign / verify / read the
  # public key. Replace the placeholder ARN with the real signing role ARN
  # in production usage.
  statement {
    sid    = "AllowSignerRoleToSignAndVerify"
    effect = "Allow"
    principals {
      type        = "AWS"
      identifiers = ["arn:aws:iam::111111111111:role/Signer"]
    }
    actions = [
      "kms:Sign",
      "kms:Verify",
      "kms:GetPublicKey",
      "kms:DescribeKey",
    ]
    resources = ["*"]
  }
}

module "kms" {
  source = "../.."

  description = "Document signing key (RSA-2048)"
  key_usage   = "SIGN_VERIFY"
  key_spec    = "RSA_2048"

  # REQUIRED: AWS rejects key rotation on every non-SYMMETRIC_DEFAULT spec.
  # The module's cross-variable validator enforces this at plan time.
  enable_key_rotation = false

  policy = data.aws_iam_policy_document.signer_policy.json

  alias_names = toset([
    "alias/document-signer",
  ])

  tags = {
    Environment = "production"
    Owner       = "security-team"
    Service     = "document-signer"
  }
}
```

## Importing existing resources

When a KMS key already exists in the account (it predates Terraform
management, or was created via the console / a different tool), import
the key AND each of its aliases before the first `terraform apply`. The
key and the aliases are separate Terraform resources and must be
imported separately.

Import the key itself — the import id is the key id (UUID format), NOT
an alias or ARN:

```bash
terraform import 'module.kms.aws_kms_key.this' a1b2c3d4-5e6f-7890-abcd-ef0123456789
```

Import each `aws_kms_alias` — the for_each key in this module is the
alias name itself (including the `alias/` prefix), and the import id is
also the alias name:

```bash
terraform import \
  'module.kms.aws_kms_alias.this["alias/my-app-prod"]' \
  'alias/my-app-prod'
```

After import, run `terraform plan` and reconcile any drift on
`description`, `policy`, `key_usage`, `key_spec`, `enable_key_rotation`,
`rotation_period_in_days`, `multi_region`, `deletion_window_in_days`,
`is_enabled`, `tags`, and the set of aliases.

## Gotchas

Read these before applying in any account that matters.

| # | Gotcha | Mitigation |
|---|---|---|
| 1 | **`terraform destroy` does NOT immediately delete the key** — AWS enforces a mandatory 7-30 day pending-deletion window. During the window the key is unusable but recoverable via `kms:CancelKeyDeletion`. There is no override — the AWS API rejects shorter values, and there is no "delete now" call. | The default `deletion_window_in_days = 30` is the AWS maximum and the safest choice: a full month to recover from accidental destroy. Lower the window only for ephemeral / sandbox environments where you accept the recovery budget shrinking. |
| 2 | **`alias/aws/*` is RESERVED for AWS-managed keys** — the AWS KMS service rejects any attempt to create a customer alias under that prefix. The module's alias validator rejects the prefix at plan time so the error surfaces before `terraform apply` instead of as a service-side API rejection. | Pick alias names like `alias/my-app-prod`, `alias/team/service`, etc. Never start with `alias/aws/`. |
| 3 | **Aliases must start with `alias/`** — the full alias is `alias/my-app-prod`, not `my-app-prod`. Common consumer mistake (especially first-time KMS users coming from S3 / CloudWatch bucket naming where there's no required prefix). | The module validates each alias_names entry against the AWS-canonical regex. Use the full prefixed form everywhere — in `var.alias_names`, in import commands, in cross-module wiring. |
| 4 | **Key policy is OWNED by this module via the inline `var.policy` argument** — do NOT also declare a sibling `aws_kms_key_policy` resource targeting the same key. The two resources fight to own the policy and produce perpetual diffs on every plan. (Same footgun shape as the `managed_policy_arns` inline-vs-standalone issue in `terraform-aws-iam-role`.) | Manage the key policy through `var.policy` on this module. If you need to dynamically rewrite the policy after key creation, use `jsonencode(...)` on a `data.aws_iam_policy_document` rendered from inputs — that still flows through `var.policy` and avoids the conflict. |
| 5 | **`enable_key_rotation = true` is rejected by AWS for any non-SYMMETRIC_DEFAULT key spec** — asymmetric (RSA_*, ECC_*, SM2) and HMAC (HMAC_*) keys do not support automatic rotation at the AWS API level. The module enforces this cross-variable constraint at plan time. | When picking a non-symmetric `key_spec`, explicitly set `enable_key_rotation = false` (overriding the module default). The validator will catch the mismatch at plan time with a clear error. |
| 6 | **`multi_region = true` is opt-in** — multi-region keys have different pricing, different ARN/key-id semantics (`mrk-...` prefix), and only become useful once you also declare replica keys in other regions via `aws_kms_replica_key` (sibling module, not yet shipped in v0.1). Defaulting `false` avoids the cost / complexity surprise. | Only flip `multi_region = true` when you have a concrete cross-region replication requirement AND you are prepared to add the replica wiring out-of-band (or wait for the wanted-cloud `terraform-aws-kms-replica-key` module). |
| 7 | **`bypass_policy_lockout_safety_check = true` is a footgun** — AWS's safety check prevents you from deploying a key policy that grants no principal access to the key. Bypassing the check can produce a key that nobody can use AND that cannot be modified (because modifying the key policy itself requires `kms:PutKeyPolicy` access — which the broken policy doesn't grant). | Leave `bypass_policy_lockout_safety_check = false` (the default). Flip to `true` only when you are CERTAIN the policy is correct AND you have a documented reason to bypass — typically only for highly specialized organizational policies that the safety check misinterprets. |
| 8 | **Empty `var.policy` uses the AWS-generated default policy** — which grants `kms:*` to the AWS account root (full access). This is the right choice for single-account keys consumed by services within the same account; it is the WRONG choice for cross-account shared keys (the foreign account/principal has no access). | For single-account keys, accept the AWS default (leave `var.policy = null`). For cross-account shared keys, ALWAYS set an explicit policy that grants the foreign account/principal the operations they need (`kms:Decrypt`, `kms:GenerateDataKey`, etc.) plus the standard root-account-allow-all statement. |
| 9 | **Key-material rotation keeps the key id, ARN, and existing ciphertext** — AWS rotates the underlying material on the configured `rotation_period_in_days` (default 365). Old ciphertext stays decryptable forever (AWS keeps every old material version). This is DIFFERENT from rotating an alias's `target_key_id` — that's a manual operation that doesn't move existing ciphertext. | Use automatic rotation for opacity / compliance with rotation requirements. To migrate ciphertext to a new key, you must re-encrypt the data application-side; pointing an alias at a new key is necessary but not sufficient. |
| 10 | **Aliases are mutable references** — pointing an alias at a different `target_key_id` is supported but does NOT migrate existing ciphertext. Old ciphertext still references the old key by id; calling `kms:Decrypt` on it succeeds only if the old key still exists and the caller still has access. | Treat aliases as application-facing handles for "the current key for X". On key rotation, repoint the alias AND keep the old key alive until all ciphertext has been re-encrypted under the new key. Tag the old key with a deprecation date to drive the cleanup. |
| 11 | **`origin = "EXTERNAL"` (BYOK) is NOT exposed in v0.1** — even though AWS supports importing your own key material, the flow requires a separate `kms:ImportKeyMaterial` API call AFTER the key is created (with the key in PendingImport state until the material is uploaded). Terraform won't manage the import, and the wanted-cloud v0.1 module intentionally doesn't expose the `origin` knob (the AWS provider 5.x doesn't expose it either — the underlying API field is derived from `custom_key_store_id` / `xks_key_id` instead). | If you need BYOK, manage the key material import out-of-band via the AWS CLI / SDK and accept that the Terraform-managed lifecycle ends at "key created, awaiting material". A dedicated `terraform-aws-kms-external-key` module would be a separate concern. |
| 12 | **`tags_all` includes provider-inherited tags; `aws_kms_alias` is NOT taggable** — when the AWS provider has a `default_tags` block, those tags are merged in at apply time and appear in `tags_all` on the key but not in `tags`. Aliases inherit no tags at all (the AWS API doesn't accept tags on alias resources). | Use the `tags_all` output (not `tags`) when asserting effective tag state on the key, e.g. in org-level tag-policy compliance checks. Do not expect tags on aliases — tag the key and rely on alias-to-key resolution for any tag-driven tooling. |

## Contributing

_Contributions are welcomed and must follow [Code of Conduct](https://github.com/wanted-cloud/.github?tab=coc-ov-file) and common [Contributions guidelines](https://github.com/wanted-cloud/.github/blob/main/docs/CONTRIBUTING.md)._

> If you'd like to report security issue please follow [security guidelines](https://github.com/wanted-cloud/.github?tab=security-ov-file).
---
<sup><sub>_2025 &copy; All rights reserved - WANTED.solutions s.r.o._</sub></sup>
<!-- END_TF_DOCS -->
