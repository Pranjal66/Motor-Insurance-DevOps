variable "aws_region" {
  description = "AWS deployment region"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Insurance project name"
  type        = string
  default     = "Motor-Insurance"
}

variable "vpc_cidr" {
  description = "VPC network range"
  type        = string
  default     = "10.20.0.0/16"
}

variable "key_name" {
  description = "Existing AWS EC2 key pair"
  type        = string
  default     = "pranjal_key"
}
