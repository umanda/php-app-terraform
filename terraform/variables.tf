variable "aws_region" {
  description = "AWS region for deployment."
  type        = string
  default     = "us-east-1"
}

variable "instance_type" {
  description = "EC2 instance type. Use free tier eligible type."
  type        = string
  default     = "t3.micro"
}

variable "key_name" {
  description = "Existing EC2 Key Pair name for SSH access."
  type        = string
}

variable "private_key_path" {
  description = "Path to the private key file that matches key_name."
  type        = string
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to SSH to EC2."
  type        = string
  default     = "0.0.0.0/0"
}
