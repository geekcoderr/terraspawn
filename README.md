# TerraSpawn

**Spawn. Experiment. Destroy.**

A lightweight, Terraform-native framework to spin up disposable EC2 environments for development, experimentation, and testing — with password-based SSH access and no PEM key management.

## Quick Start

> These are the only steps required to provision, access, and destroy a temporary Linux server.

### 1. Setup

```bash
git clone https://github.com/geekcoderr/terraspawn.git
cd terraspawn

cp terraform.tfvars.example terraform.tfvars
vim terraform.tfvars
```

Configure your preferred region, AMI, instance type, storage, SSH username, and trusted IP address.

### 2. Spawn

```bash
terraform init

export TF_VAR_ssh_password_hash="$(openssl passwd -6)"

terraform plan -out=tfplan
terraform apply tfplan
```

### 3. Connect

```bash
terraform output -raw ssh_command
```

Execute the displayed SSH command and enter your original password.

**No PEM key required.**

Allow Cloud-init to complete before connecting.

### 4. Destroy

Done experimenting? Remove the infrastructure:

```bash
terraform destroy
```

Confirm the destruction when prompted.

---

## Prerequisites

Before getting started, ensure you have:

- Terraform
- Configured AWS credentials
- OpenSSL
- SSH client
- An accessible AWS subnet or a compatible default VPC

## Features

- Configurable EC2 instance types and AWS regions
- Dynamic ARM64 and x86_64 architecture support
- Direct AMI selection or SSM-based AMI discovery
- Password-based Linux SSH authentication
- Optional custom OS initialization
- Encrypted EBS storage
- IMDSv2 enforcement
- Native Terraform lifecycle management

## Configuration

All infrastructure parameters are managed through `terraform.tfvars`.

| Parameter | Purpose |
|-----------|---------|
| `project_name` | Custom project identifier |
| `aws_region` | AWS deployment region |
| `instance_name` | EC2 instance name |
| `instance_type` | CPU and memory specification |
| `architecture` | ARM64, x86_64, or automatic detection |
| `ami_id` | Custom AMI |
| `ami_ssm_parameter` | Dynamic AMI discovery |
| `root_volume_size` | Storage size |
| `subnet_id` | Optional existing subnet |
| `ssh_username` | Linux login user |
| `allowed_ssh_cidr` | Allowed SSH source |
| `bootstrap_mode` | OS initialization method |
| `custom_init_file` | Optional initialization file |

Set `architecture = null` to derive the architecture automatically from the selected AMI.

## Bootstrap Modes

| Mode | Description |
|------|-------------|
| `linux-password` | Configures password-based SSH on compatible Linux cloud images |
| `custom` | Allows OS-specific initialization through custom user data |

Linux password mode requires Cloud-init, systemd, OpenSSH, and an existing non-root user.

For custom mode, set `ssh_password_hash = null` and configure the appropriate access method for your chosen operating system.

## Supported Instance Examples

| Instance | Architecture | vCPU | RAM |
|----------|-------------|------|-----|
| t2.small | x86_64 | 1 | 2 GiB |
| t3.small | x86_64 | 2 | 2 GiB |
| t3a.small | x86_64 | 2 | 2 GiB |
| t4g.small | ARM64 | 2 | 2 GiB |

TerraSpawn is not limited to these instance types or a specific operating system.

## Optional Verification

The following commands are useful for troubleshooting, learning, and validating your deployment. They are not mandatory for the quick-start workflow.

### Validate Terraform

```bash
terraform fmt -recursive
terraform validate
terraform show tfplan
```

### Inspect Infrastructure

```bash
terraform output
terraform state list
```

### Verify Operating System

Run inside the provisioned server:

```bash
cat /etc/os-release
uname -m
nproc
free -h
df -h
```

### Verify Cloud-init

```bash
sudo cloud-init status --wait
sudo cloud-init status --long
```

### Verify SSH Authentication

```bash
sudo sshd -T | grep -E \
'passwordauthentication|pubkeyauthentication|permitrootlogin'
```

## Architecture

```mermaid
flowchart LR
    A[Configuration] --> B[Terraform]
    B --> C[AWS EC2]
    C --> D[OS Initialization]
    D --> E[SSH / Custom Access]
    E --> F[Experiment]
    F --> G[Destroy]
```

## Security Notes

- Restrict SSH access to trusted IP addresses.
- Use strong, unique passwords.
- Never commit credentials, password hashes, state files, or saved plans.
- Keep the same password hash for subsequent Terraform operations.
- Review execution plans before applying.
- Destroy unused infrastructure to avoid AWS charges.

TerraSpawn provides manually managed disposable infrastructure, not automatic expiration.

## Disclaimer

TerraSpawn is an independently named community project and is not affiliated with or endorsed by AWS, HashiCorp, Canonical, or any other vendor.

Users are responsible for managing, securing, and paying for the infrastructure they provision.

## License

MIT License

---

**Spawn. Experiment. Destroy.**
