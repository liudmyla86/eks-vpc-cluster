terraform {
  backend "s3" {
    bucket  = "mlops-tfstate-178076227455"
    key     = "argocd/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true
  }
}