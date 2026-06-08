variable "description" {
  description = "Human-readable description of the KMS key. Optional. 8192 characters or fewer. Description can be updated in place — no replacement is required."
  type        = string
  default     = null

  validation {
    condition     = var.description == null || length(var.description == null ? "" : var.description) <= tonumber(local.metadata.validator_expressions["aws_kms_key_description"])
    error_message = local.metadata.validator_error_messages["aws_kms_key_description"]
  }
}

variable "key_usage" {
  description = "Cryptographic operations the key supports. One of: `ENCRYPT_DECRYPT` (default; symmetric encryption keys + asymmetric encrypt/decrypt keys), `SIGN_VERIFY` (asymmetric signing keys), `GENERATE_VERIFY_MAC` (HMAC keys). Forces replacement when changed."
  type        = string
  default     = "ENCRYPT_DECRYPT"

  validation {
    condition     = contains(split(",", local.metadata.validator_expressions["aws_kms_key_key_usage"]), var.key_usage)
    error_message = local.metadata.validator_error_messages["aws_kms_key_key_usage"]
  }
}

variable "key_spec" {
  description = "Cryptographic algorithm / key type. Surfaced as `key_spec` (matching the AWS API) but maps to the v5.x provider attribute `customer_master_key_spec`. Default `SYMMETRIC_DEFAULT` (256-bit AES-GCM) covers the most common use case. Other values: `RSA_2048`/`RSA_3072`/`RSA_4096` (asymmetric encrypt/sign), `ECC_NIST_P256`/`ECC_NIST_P384`/`ECC_NIST_P521`/`ECC_SECG_P256K1` (asymmetric signing), `HMAC_224`/`HMAC_256`/`HMAC_384`/`HMAC_512` (HMAC), `SM2` (China region SM2 signing/encrypt). Forces replacement when changed."
  type        = string
  default     = "SYMMETRIC_DEFAULT"

  validation {
    condition     = contains(split(",", local.metadata.validator_expressions["aws_kms_key_key_spec"]), var.key_spec)
    error_message = local.metadata.validator_error_messages["aws_kms_key_key_spec"]
  }
}

variable "policy" {
  description = "Inline key policy as a JSON string. Optional — when null, AWS attaches its default policy which grants `kms:*` to the AWS account root (full access). Build via `jsonencode({...})` or the `aws_iam_policy_document` data source. For cross-account shared keys, ALWAYS set an explicit policy. NOTE: do NOT also declare a sibling `aws_kms_key_policy` resource targeting the same key — the two patterns conflict and produce perpetual diffs."
  type        = string
  default     = null

  validation {
    condition     = var.policy == null || can(jsondecode(var.policy == null ? "{}" : var.policy))
    error_message = local.metadata.validator_error_messages["aws_kms_key_policy_json"]
  }

  validation {
    condition     = var.policy == null || length(replace(var.policy == null ? "" : var.policy, "/\\s/", "")) <= tonumber(local.metadata.validator_expressions["aws_kms_key_policy_size"])
    error_message = local.metadata.validator_error_messages["aws_kms_key_policy_size"]
  }
}

variable "deletion_window_in_days" {
  description = "Number of days the key remains in PENDING_DELETION state after `terraform destroy` before AWS actually deletes it. AWS hard bounds 7-30 inclusive. The window is NON-SKIPPABLE: during the window the key is unusable but recoverable via `kms:CancelKeyDeletion`. Default 30 (the AWS maximum) is the safest choice — full month to recover from accidental destroy."
  type        = number
  default     = 30

  validation {
    condition     = var.deletion_window_in_days >= tonumber(local.metadata.validator_expressions["aws_kms_key_deletion_window_min"]) && var.deletion_window_in_days <= tonumber(local.metadata.validator_expressions["aws_kms_key_deletion_window_max"])
    error_message = local.metadata.validator_error_messages["aws_kms_key_deletion_window"]
  }
}

variable "is_enabled" {
  description = "Whether the key is enabled for cryptographic operations. Default true. Disabling a key (false) preserves the key material but blocks every `kms:Encrypt`/`kms:Decrypt`/`kms:Sign`/`kms:Verify`/etc. call with `KMSDisabledException` — useful for break-glass procedures."
  type        = bool
  default     = true
}

variable "enable_key_rotation" {
  description = "Whether AWS automatically rotates the underlying key material on the configured `rotation_period_in_days` (default 365). The key ID and ARN stay the same; old ciphertext remains decryptable forever. CIS-recommended default `true`. ONLY valid for `key_spec = SYMMETRIC_DEFAULT` — AWS rejects rotation on asymmetric (RSA_*, ECC_*, SM2) and HMAC (HMAC_*) keys at the API level; module enforces this constraint at plan time."
  type        = bool
  default     = true

  # Cross-variable constraint: enable_key_rotation = true is only valid for
  # SYMMETRIC_DEFAULT key_spec. AWS rejects rotation on every other spec.
  # Marker key `aws_kms_key_rotation_requires_symmetric` exists so the
  # error_message is sourced from metadata like every other validator.
  validation {
    condition     = var.enable_key_rotation == false || var.key_spec == "SYMMETRIC_DEFAULT"
    error_message = local.metadata.validator_error_messages["aws_kms_key_rotation_requires_symmetric"]
  }
}

variable "rotation_period_in_days" {
  description = "Number of days between automatic key-material rotations. Only meaningful when `enable_key_rotation = true`. AWS hard bounds 90-2560 inclusive. Leave null (the default) to use AWS's built-in default of 365 days."
  type        = number
  default     = null

  validation {
    condition     = var.rotation_period_in_days == null || (try(var.rotation_period_in_days, 0) >= tonumber(local.metadata.validator_expressions["aws_kms_key_rotation_period_min"]) && try(var.rotation_period_in_days, 0) <= tonumber(local.metadata.validator_expressions["aws_kms_key_rotation_period_max"]))
    error_message = local.metadata.validator_error_messages["aws_kms_key_rotation_period"]
  }
}

variable "multi_region" {
  description = "Whether to create a multi-region primary key (replicable into other regions via `aws_kms_replica_key`, a SIBLING module not yet shipped in v0.1). Default false — opt in consciously: multi-region keys have different pricing, different ARN semantics (`mrk-...` key IDs), and different operational model. Forces replacement when changed."
  type        = bool
  default     = false
}

variable "bypass_policy_lockout_safety_check" {
  description = "Whether to bypass AWS's safety check that prevents you from deploying a key policy that grants no principal access to the key (which would render the key unusable forever, since key policies cannot be edited without `kms:PutKeyPolicy` permission on the policy itself). Default false — flip to true only when you are CERTAIN the policy is correct. Setting true can produce an unusable key."
  type        = bool
  default     = false
}

variable "custom_key_store_id" {
  description = "Identifier of a custom key store (typically a CloudHSM-backed store) where the key material lives. Optional; null = standard AWS-managed KMS (the common case). Setting this implicitly switches the underlying AWS API `Origin` to `AWS_CLOUDHSM`. v0.1 does NOT expose the `xks_key_id` knob for external key stores (EXTERNAL_KEY_STORE origin) — that is a niche flow and would be a separate module if needed. Forces replacement when changed."
  type        = string
  default     = null
}

variable "alias_names" {
  description = "Set of alias names (each must start with `alias/`, must NOT start with `alias/aws/`, 1-250 chars after the prefix from the AWS allowed charset `[a-zA-Z0-9/_-]`). Empty set = no aliases. The for_each key in the underlying `aws_kms_alias` resource is the alias name itself, so state addresses are human-readable (e.g. `module.kms.aws_kms_alias.this[\"alias/my-app-prod\"]`). Supports multi-alias scenarios: a single key can carry both an old and a new alias during migration."
  type        = set(string)
  default     = []

  validation {
    condition     = alltrue([for n in var.alias_names : can(regex(local.metadata.validator_expressions["aws_kms_alias_name"], n))])
    error_message = local.metadata.validator_error_messages["aws_kms_alias_name"]
  }

  # `alias/aws/...` is reserved by AWS for AWS-managed keys. Terraform's
  # `regex()` function uses RE2 which does NOT support negative lookahead,
  # so the reservation check is a separate startswith() validator. Marker
  # key `aws_kms_alias_name_reserved_prefix` exists so the error message is
  # sourced from metadata like every other validator.
  validation {
    condition     = alltrue([for n in var.alias_names : !startswith(n, "alias/aws/")])
    error_message = local.metadata.validator_error_messages["aws_kms_alias_name_reserved_prefix"]
  }
}

variable "tags" {
  description = "Tags applied to the KMS key. Merged with module-level wanted-cloud:* tags (lower precedence) — caller tags win on key conflict. The `aws_kms_alias` resource is NOT taggable, so aliases inherit no tags."
  type        = map(string)
  default     = {}
}
