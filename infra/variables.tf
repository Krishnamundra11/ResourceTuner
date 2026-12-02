variable "aws_region" {
  description = "AWS region to deploy ResourceTuner nodes and HAProxy load balancer."
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Resource name prefix for EC2 instances and security groups."
  type        = string
  default     = "resourcetuner"
}

variable "key_name" {
  description = "Name of an existing AWS EC2 Key Pair for SSH access and GitHub Actions deployments."
  type        = string
}

variable "admin_cidr" {
  description = "CIDR block allowed for SSH (port 22) and HAProxy stats (port 8404). Restrict to YOUR_IP/32 in production."
  type        = string
  default     = "0.0.0.0/0"
}

variable "app_instance_type" {
  description = "EC2 instance type for ResourceTuner backend nodes (2 vCPUs recommended for Docker build workloads)."
  type        = string
  default     = "t3.small"
}

variable "proxy_instance_type" {
  description = "EC2 instance type for the HAProxy active-passive failover proxy (Free Tier eligible t3.micro)."
  type        = string
  default     = "t3.micro"
}

variable "repo_url" {
  description = "Git repository URL cloned during initial EC2 bootstrap."
  type        = string
  default     = "https://github.com/Krishnamundra11/ResourceTuner.git"
}

variable "branch" {
  description = "Git branch deployed on initial EC2 bootstrap."
  type        = string
  default     = "main"
}
