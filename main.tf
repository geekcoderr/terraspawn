locals {
  ssh_rules = var.allowed_ssh_cidr == null ? [] : [{
    description = "SSH access"
    protocol    = "tcp"
    from_port   = 22
    to_port     = 22
    cidr        = var.allowed_ssh_cidr
  }]

  ingress_rules = concat(local.ssh_rules, var.additional_ingress_rules)
}

resource "aws_security_group" "vm" {
  name_prefix = "${var.instance_name}-"
  description = "TerraSpawn instance security group"
  vpc_id      = local.selected_vpc_id

  dynamic "ingress" {
    for_each = local.ingress_rules
    content {
      description = ingress.value.description
      protocol    = ingress.value.protocol
      from_port   = ingress.value.from_port
      to_port     = ingress.value.to_port
      cidr_blocks = [ingress.value.cidr]
    }
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name      = "${var.instance_name}-sg"
    Project   = var.project_name
    ManagedBy = "Terraform"
  }
}

resource "aws_instance" "vm" {
  ami                         = data.aws_ami.selected.id
  instance_type               = var.instance_type
  subnet_id                   = local.selected_subnet_id
  associate_public_ip_address = var.associate_public_ip_address
  vpc_security_group_ids      = [aws_security_group.vm.id]
  key_name                    = var.key_name
  user_data_base64            = local.user_data_base64
  user_data_replace_on_change = true

  root_block_device {
    volume_type           = var.root_volume_type
    volume_size           = var.root_volume_size
    iops                  = var.root_volume_iops
    throughput            = var.root_volume_throughput
    encrypted             = true
    delete_on_termination = true
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  lifecycle {
    precondition {
      condition     = contains(data.aws_ec2_instance_type.selected.supported_architectures, data.aws_ami.selected.architecture)
      error_message = "The instance type does not support the selected AMI architecture."
    }

    precondition {
      condition     = var.architecture == null || var.architecture == data.aws_ami.selected.architecture
      error_message = "The selected AMI architecture does not match the architecture override."
    }

    precondition {
      condition = var.subnet_id == null ? length(local.compatible_subnets) > 0 : contains(
        data.aws_ec2_instance_type_offerings.selected.locations, data.aws_subnet.explicit[0].availability_zone
      )
      error_message = "No selected/compatible subnet in an AZ offering this instance type."
    }

    precondition {
      condition = var.bootstrap_mode != "linux-password" || (
        var.ssh_username != null && var.ssh_password_hash != null &&
        var.allowed_ssh_cidr != null && var.key_name == null
      )
      error_message = "Linux password mode requires a non-root username, password hash and SSH CIDR, and no key pair."
    }

    precondition {
      condition     = var.bootstrap_mode != "linux-password" || try(data.aws_ami.selected.platform != "windows", true)
      error_message = "Windows images require custom bootstrap mode."
    }

    precondition {
      condition     = var.bootstrap_mode != "linux-password" || var.custom_init_file == "" || local.custom_is_shell || local.custom_is_yaml
      error_message = "Linux password mode accepts optional .sh, .yaml or .yml initialization files."
    }

    precondition {
      condition     = var.bootstrap_mode != "custom" || var.ssh_password_hash == null
      error_message = "Set ssh_password_hash = null in custom bootstrap mode."
    }

    precondition {
      condition = local.user_data_base64 == null ? true : (
        length(local.user_data_base64) * 3 / 4 -
        (endswith(local.user_data_base64, "==") ? 2 : endswith(local.user_data_base64, "=") ? 1 : 0)
      ) <= 16384
      error_message = "EC2 user data exceeds the 16 KiB decoded size limit."
    }
  }

  tags = {
    Name         = var.instance_name
    Project      = var.project_name
    Architecture = data.aws_ami.selected.architecture
    ManagedBy    = "Terraform"
  }
}
