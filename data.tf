# Resolve either a user-specified AMI ID or an SSM parameter.
data "aws_ssm_parameter" "selected" {
  count = var.ami_id == null && var.ami_ssm_parameter != null ? 1 : 0
  name  = var.ami_ssm_parameter
}

locals {
  selected_ami_id = var.ami_id != null ? var.ami_id : try(nonsensitive(data.aws_ssm_parameter.selected[0].value), "ami-00000000000000000")
}

data "aws_ami" "selected" {
  owners = var.ami_owners

  filter {
    name   = "image-id"
    values = [local.selected_ami_id]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }

  lifecycle {
    precondition {
      condition     = (var.ami_id != null) != (var.ami_ssm_parameter != null)
      error_message = "Set exactly one of ami_id or ami_ssm_parameter."
    }
  }
}

data "aws_ec2_instance_type" "selected" {
  instance_type = var.instance_type
}

data "aws_ec2_instance_type_offerings" "selected" {
  location_type = "availability-zone"
  filter {
    name   = "instance-type"
    values = [var.instance_type]
  }
}

# If an explicit subnet is provided, no default VPC is required.
data "aws_subnet" "explicit" {
  count = var.subnet_id != null ? 1 : 0
  id    = var.subnet_id
}

data "aws_vpc" "default" {
  count   = var.subnet_id == null ? 1 : 0
  default = true
}

data "aws_subnets" "default" {
  count = var.subnet_id == null ? 1 : 0
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default[0].id]
  }
  filter {
    name   = "default-for-az"
    values = ["true"]
  }
  filter {
    name   = "state"
    values = ["available"]
  }
}

data "aws_subnet" "default" {
  for_each = var.subnet_id == null ? toset(data.aws_subnets.default[0].ids) : toset([])
  id       = each.value
}

locals {
  compatible_subnets = sort([
    for id, subnet in data.aws_subnet.default :
    id if contains(data.aws_ec2_instance_type_offerings.selected.locations, subnet.availability_zone)
  ])

  selected_subnet_id = var.subnet_id != null ? var.subnet_id : try(local.compatible_subnets[0], null)
  selected_vpc_id    = var.subnet_id != null ? data.aws_subnet.explicit[0].vpc_id : data.aws_vpc.default[0].id
}
