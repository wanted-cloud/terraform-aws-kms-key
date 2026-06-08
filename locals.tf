locals {
  // Here you can define module metadata
  definitions = {
    tags = {
      ManagedBy             = "Terraform"
      "wanted-cloud:module" = "terraform-aws-kms-key"
      "wanted-cloud:tier"   = "T3.02"
    }
    validator_expressions = {
      // AWS KMS Key resource
      // Description length limit (chars). AWS allows up to 8192 chars on the
      // key description. Validator is null-tolerant (description is optional).
      aws_kms_key_description = "8192"
      // Allowed values for the `key_usage` attribute (comma-separated enum,
      // expanded in the validator). v5.x provider exposes three usages:
      // ENCRYPT_DECRYPT (default, symmetric encryption + asymmetric encrypt),
      // SIGN_VERIFY (asymmetric signing), GENERATE_VERIFY_MAC (HMAC).
      aws_kms_key_key_usage = "ENCRYPT_DECRYPT,SIGN_VERIFY,GENERATE_VERIFY_MAC"
      // Allowed values for the `customer_master_key_spec` attribute (v5.x
      // canonical name; AWS API also calls this `key_spec`). Comma-separated
      // enum, expanded in the validator. Covers symmetric, RSA, ECC, HMAC, SM2.
      aws_kms_key_key_spec = "SYMMETRIC_DEFAULT,RSA_2048,RSA_3072,RSA_4096,ECC_NIST_P256,ECC_NIST_P384,ECC_NIST_P521,ECC_SECG_P256K1,HMAC_224,HMAC_256,HMAC_384,HMAC_512,SM2"
      // AWS hard floor on the pending-deletion window. 7 days.
      aws_kms_key_deletion_window_min = "7"
      // AWS hard ceiling on the pending-deletion window. 30 days. Module
      // default is the ceiling (safest choice — full month to recover from
      // accidental destroy).
      aws_kms_key_deletion_window_max = "30"
      // AWS hard floor on rotation_period_in_days. 90 days.
      aws_kms_key_rotation_period_min = "90"
      // AWS hard ceiling on rotation_period_in_days. 2560 days (~7 years).
      aws_kms_key_rotation_period_max = "2560"
      // Marker-only entry: JSON validity is checked via can(jsondecode(...)).
      aws_kms_key_policy_json = "can-jsondecode"
      // AWS hard limit on key policy size: 32 KB = 32768 chars (after
      // whitespace removal). Lenient sanity check — most real-world key
      // policies are far smaller; failing here catches accidental blobs.
      aws_kms_key_policy_size = "32768"
      // Marker-only entry: cross-variable check that enable_key_rotation only
      // ever pairs with SYMMETRIC_DEFAULT key_spec. AWS rejects rotation on
      // asymmetric and HMAC keys at the API level; surface this at plan time.
      aws_kms_key_rotation_requires_symmetric = "marker"
      // AWS KMS Alias resource
      // Aliases must start with `alias/`, allowed chars are [a-zA-Z0-9/_-],
      // total length is 1-250 chars AFTER the required `alias/` prefix
      // (256-char ceiling on the full alias name). Terraform's `regex()`
      // function uses RE2, which does NOT support negative lookahead — the
      // `alias/aws/` reservation check is done as a separate startswith()
      // validator on the variable, using the marker key below for its
      // error message.
      aws_kms_alias_name = "^alias/[a-zA-Z0-9/_-]{1,250}$"
      // Marker-only entry: the "alias name must not start with alias/aws/"
      // check is computed with startswith() in the variable validator
      // condition; this key exists so the error_message is sourced from
      // metadata like every other validator.
      aws_kms_alias_name_reserved_prefix = "marker"
    }
    validator_error_messages = {
      // AWS KMS Key resource
      aws_kms_key_description                 = "description must be 8192 characters or fewer."
      aws_kms_key_key_usage                   = "key_usage must be one of: ENCRYPT_DECRYPT, SIGN_VERIFY, GENERATE_VERIFY_MAC. Default is ENCRYPT_DECRYPT (symmetric encryption keys). Pick SIGN_VERIFY for asymmetric signing keys, GENERATE_VERIFY_MAC for HMAC keys."
      aws_kms_key_key_spec                    = "key_spec must be one of: SYMMETRIC_DEFAULT, RSA_2048, RSA_3072, RSA_4096, ECC_NIST_P256, ECC_NIST_P384, ECC_NIST_P521, ECC_SECG_P256K1, HMAC_224, HMAC_256, HMAC_384, HMAC_512, SM2. Default is SYMMETRIC_DEFAULT. NOTE: the v5.x provider attribute is named `customer_master_key_spec`; this module surfaces it as `key_spec` (matching the AWS API)."
      aws_kms_key_deletion_window             = "deletion_window_in_days must be between 7 and 30 inclusive (AWS hard bounds). The pending-deletion window is non-skippable — `terraform destroy` schedules the key for deletion but does NOT immediately delete it. Default 30 is the safest choice (full month to recover)."
      aws_kms_key_rotation_period             = "rotation_period_in_days must be between 90 and 2560 inclusive (AWS hard bounds). Leave null to use the AWS default (365 days). Only valid when enable_key_rotation is true."
      aws_kms_key_policy_json                 = "policy must be a valid JSON string. Use jsonencode(...) or the aws_iam_policy_document data source to build it."
      aws_kms_key_policy_size                 = "policy document must be 32768 characters or fewer after whitespace removal (AWS hard limit on KMS key policies; far higher than the IAM identity-policy 6144-char limit, but still finite). Use jsonencode(...) to keep documents compact."
      aws_kms_key_rotation_requires_symmetric = "enable_key_rotation = true is only valid for key_spec = SYMMETRIC_DEFAULT. AWS rejects automatic key rotation on asymmetric (RSA_*, ECC_*, SM2) and HMAC (HMAC_*) keys at the API level. Either flip enable_key_rotation = false for non-symmetric keys, or change key_spec to SYMMETRIC_DEFAULT."
      // AWS KMS Alias resource
      aws_kms_alias_name                 = "alias name must start with `alias/`, can be 1-250 characters AFTER the `alias/` prefix, and may only contain alphanumerics, slashes, underscores, and hyphens. Example: `alias/my-app-prod`."
      aws_kms_alias_name_reserved_prefix = "alias name must NOT start with `alias/aws/` — that prefix is RESERVED for AWS-managed keys. Pick a different prefix, e.g. `alias/my-app-prod`, `alias/team/service`."
    }
  }
}
