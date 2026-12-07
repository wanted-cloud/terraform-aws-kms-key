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
