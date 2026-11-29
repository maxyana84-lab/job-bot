variable "aws_region" {
  description = "Region for the bot host."
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "Free-tier eligible x86 type (the image is built for linux/amd64)."
  type        = string
  default     = "t3.micro"
}

variable "image" {
  description = "Public container image the host runs."
  type        = string
  default     = "ghcr.io/maxyana84-lab/job-bot"
}

variable "github_repo" {
  description = "GitHub repo (owner/name) allowed to deploy via OIDC."
  type        = string
  default     = "maxyana84-lab/job-bot"
}

variable "github_repo_immutable" {
  description = "Same repo in GitHub's immutable 'owner@id/repo@id' form, which newer OIDC tokens use in 'sub'."
  type        = string
  default     = "maxyana84-lab@269995205/job-bot@1409142275"
}

variable "ssm_prefix" {
  description = "Parameter Store path holding TELEGRAM_TOKEN and ALLOWED_CHAT_IDS (SecureString, created outside Terraform so the token never lands in state)."
  type        = string
  default     = "/job-bot"
}
