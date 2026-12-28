terraform {
  backend "s3" {
    bucket       = "gitops-terraform-state231"
    key          = "vprofile/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}