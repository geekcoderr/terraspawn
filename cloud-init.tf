locals {
  custom_is_shell = endswith(var.custom_init_file, ".sh")
  custom_is_yaml  = endswith(var.custom_init_file, ".yaml") || endswith(var.custom_init_file, ".yml")
}

# Only Linux password mode uses the built-in cloud-init bootstrap.
data "cloudinit_config" "bootstrap" {
  count         = var.bootstrap_mode == "linux-password" ? 1 : 0
  gzip          = true
  base64_encode = true

  dynamic "part" {
    for_each = local.custom_is_yaml ? [1] : []
    content {
      filename     = "custom.yaml"
      content_type = "text/cloud-config"
      content      = file("${path.module}/${var.custom_init_file}")
    }
  }

  part {
    filename     = "00-access.sh"
    content_type = "text/x-shellscript"
    content = templatefile("${path.module}/cloud-init/base.sh.tftpl", {
      hostname      = var.instance_name
      username      = var.ssh_username == null ? "" : var.ssh_username
      password_hash = var.ssh_password_hash == null ? "" : var.ssh_password_hash
    })
  }

  dynamic "part" {
    for_each = local.custom_is_shell ? [1] : []
    content {
      filename     = "10-custom.sh"
      content_type = "text/x-shellscript"
      content      = file("${path.module}/${var.custom_init_file}")
    }
  }
}

# Custom mode bypasses cloud-init packaging: supply data in the image's own format.
locals {
  user_data_base64 = var.bootstrap_mode == "linux-password" ? data.cloudinit_config.bootstrap[0].rendered : (
    var.custom_init_file == "" ? null : filebase64("${path.module}/${var.custom_init_file}")
  )
}
