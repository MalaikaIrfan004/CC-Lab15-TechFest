terraform {
  backend "s3" {
    bucket       = "cc-lab15-tfstate-002762801375"
    key          = "techfest/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }
}
