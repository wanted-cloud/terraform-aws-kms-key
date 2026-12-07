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
