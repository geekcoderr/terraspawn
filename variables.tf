variable "project_name" {
  description = "Custom project name used in AWS tags."
  type        = string
  default     = "TerraSpawn"
}

variable "aws_region" {
  type = string
}

variable "account_id" {
  type    = string
  default = null
}

variable "instance_name" {
  type = string
  validation {
    condition     = can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", var.instance_name))
    error_message = "Use a lowercase DNS-compatible instance name (1–63 characters)."
  }
}

variable "instance_type" {
  type = string
}

variable "architecture" {
  description = "Optional architecture assertion. Null uses the selected AMI architecture."
  type        = string
  default     = null
  validation {
    condition     = var.architecture == null || contains(["x86_64", "arm64"], coalesce(var.architecture, "auto"))
    error_message = "Choose x86_64, arm64 or null for automatic detection."
  }
}

variable "ami_id" {
  description = "Any trusted, launchable region-specific HVM EBS AMI ID. Set either this or ami_ssm_parameter."
  type        = string
  default     = null
  validation {
    condition     = var.ami_id == null || can(regex("^ami-[0-9a-f]+$", var.ami_id))
    error_message = "Provide a valid AMI ID, or null."
  }
}

variable "ami_ssm_parameter" {
  description = "Optional public or authorized SSM parameter containing a region-specific AMI ID."
  type        = string
  default     = null
}

variable "ami_owners" {
  description = "Optional trusted image owner account IDs or AWS owner aliases."
  type        = list(string)
  default     = null
}

variable "subnet_id" {
  description = "Optional existing subnet. Null selects a compatible default subnet."
  type        = string
  default     = null
}

variable "associate_public_ip_address" {
  type    = bool
  default = true
}

variable "root_volume_size" {
  description = "Root EBS volume in GiB. Null uses the AMI default."
  type        = number
  default     = null
  validation {
    condition     = var.root_volume_size == null ? true : (var.root_volume_size > 0 && floor(var.root_volume_size) == var.root_volume_size)
    error_message = "Root volume size must be a positive integer or null."
  }
}

variable "root_volume_type" {
  description = "Root EBS volume type."
  type        = string
  default     = "gp3"
}

variable "root_volume_iops" {
  type    = number
  default = null
}

variable "root_volume_throughput" {
  description = "Optional gp3 throughput in MiB/s."
  type        = number
  default     = null
}

variable "allowed_ssh_cidr" {
  description = "Trusted IPv4 CIDR for TCP 22. Null disables SSH ingress; prefer a public IP/32."
  type        = string
  default     = null
  validation {
    condition     = var.allowed_ssh_cidr == null || can(cidrnetmask(var.allowed_ssh_cidr))
    error_message = "Provide a valid IPv4 CIDR or null."
  }
}

variable "additional_ingress_rules" {
  description = "Optional additional IPv4 TCP or UDP ingress rules."
  type = list(object({
    description = string
    protocol    = string
    from_port   = number
    to_port     = number
    cidr        = string
  }))
  default = []
  validation {
    condition = alltrue([
      for rule in var.additional_ingress_rules :
      contains(["tcp", "udp"], rule.protocol) &&
      rule.from_port >= 0 && rule.to_port <= 65535 &&
      rule.from_port <= rule.to_port &&
      floor(rule.from_port) == rule.from_port && floor(rule.to_port) == rule.to_port &&
      can(cidrnetmask(rule.cidr))
    ])
    error_message = "Use valid TCP/UDP port ranges and IPv4 CIDRs."
  }
}

variable "bootstrap_mode" {
  description = "linux-password: cloud-init-managed password SSH. custom: send raw user data or none."
  type        = string
  default     = "linux-password"
  validation {
    condition     = contains(["linux-password", "custom"], var.bootstrap_mode)
    error_message = "Choose linux-password or custom."
  }
}

variable "ssh_username" {
  description = "Existing non-root Linux login user. Required in linux-password mode."
  type        = string
  default     = null
  validation {
    condition     = var.ssh_username == null ? true : (var.ssh_username != "root" && can(regex("^[a-z_][a-z0-9_-]{0,31}$", var.ssh_username)))
    error_message = "Select a valid non-root Linux username."
  }
}

variable "ssh_password_hash" {
  description = "SHA-512 crypt hash from openssl passwd -6. Explicitly set null in custom mode."
  type        = string
  sensitive   = true
  nullable    = true
  validation {
    condition     = var.ssh_password_hash == null || can(regex("^\\$6\\$[A-Za-z0-9./]+\\$[A-Za-z0-9./]+$", var.ssh_password_hash))
    error_message = "Provide a SHA-512 crypt hash (not plaintext), or null in custom mode."
  }
}

variable "custom_init_file" {
  description = "Optional relative file: Bash/YAML for linux-password mode, any raw OS-supported format for custom mode."
  type        = string
  default     = ""
}

variable "key_name" {
  description = "Optional existing EC2 key pair, for custom mode only. TerraSpawn never creates a key pair."
  type        = string
  default     = null
}
