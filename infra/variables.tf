variable "region" {
  default = "us-east-2"
}

variable "ami_id" {
  # Ubuntu 22.04 LTS (update with latest for your AWS region)
  # default = "ami-0360c520857e3138f" # us-east-1
  default = "ami-0cfde0ea8edd312d4" # us-east-2
}

variable "instance_type" {
  default = "t3.medium"
}

variable "my_ip" {
  description = "Your public IP with /32 (for SSH)"
  default     = "0.0.0.0/0" # replace with your real IP for security
}

variable "worker_count" {
  default = 1
}
