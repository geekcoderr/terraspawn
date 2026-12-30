output "instance_id" {
  value = aws_instance.vm.id
}

output "instance_name" {
  value = var.instance_name
}

output "region" {
  value = var.aws_region
}

output "availability_zone" {
  value = aws_instance.vm.availability_zone
}

output "architecture" {
  value = data.aws_ami.selected.architecture
}

output "instance_type" {
  value = aws_instance.vm.instance_type
}

output "ami_id" {
  value = aws_instance.vm.ami
}

output "ami_name" {
  value = data.aws_ami.selected.name
}

output "public_ip" {
  value = aws_instance.vm.public_ip
}

output "private_ip" {
  value = aws_instance.vm.private_ip
}

output "security_group_id" {
  value = aws_security_group.vm.id
}

output "ssh_command" {
  value = var.bootstrap_mode == "linux-password" ? "ssh ${var.ssh_username}@${coalesce(aws_instance.vm.public_ip, aws_instance.vm.private_ip)}" : null
}
