
# ==========================================
# DATA SOURCES
# ==========================================

data "aws_availability_zones" "available" {
  state = "available"
}

# ==========================================
# LOCALS
# ==========================================

locals {
  availability_zones = slice(
    data.aws_availability_zones.available.names,
    0,
    2
  )

  common_tags = {
    Project     = "VProfile"
    Environment = var.environment
    ManagedBy   = "Terraform"
    Repository  = "vprofile-infra"
  }
}
