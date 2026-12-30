# TerraSpawn

**Spawn. Experiment. Destroy.**

A configurable, Terraform-native EC2 provisioning toolkit for developers, DevOps engineers and cloud enthusiasts. Select your own AMI, instance type, region and bootstrap method; launch an environment, experiment, then destroy it.

TerraSpawn is an independently named community project. It is not an official AWS, HashiCorp, Terraform or Canonical product and does not imply endorsement or affiliation. The name is used as a project identifier; the `project_name` variable lets users customize AWS tags. No claim of exclusive rights to that name is made.

## Supported modes

| Mode | AMI | Bootstrap | Access |
| --- | --- | --- | --- |
| linux-password | Linux cloud images with cloud-init, systemd, OpenSSH, shadow tools and an existing non-root login user | Built-in password/hostname/SSH setup; optional shell/YAML | Password SSH, no PEM |
| custom | Any compatible, launchable EC2 HVM EBS AMI, including Windows or custom appliances | Raw OS-specific user data, or none | User-defined; optional existing EC2 key pair |

EC2 infrastructure is OS-independent. OS initialization is not: Windows uses an agent such as EC2Launch and is not automatically password-SSH enabled by the Linux script. In custom mode configure operating system access and user data using the AMI's own documentation. Non-HVM and instance-store root AMIs are outside this project's scope.

## Quick start

Requirements: Terraform >= 1.5, AWS credentials, SSH client and OpenSSL for Linux password mode. Use an existing accessible subnet, or a healthy default VPC with compatible default subnets. Ensure IAM allows EC2 lifecycle/discovery and optional SSM GetParameter, and EBS encryption.

```bash
cp terraform.tfvars.example terraform.tfvars
chmod 600 terraform.tfvars
terraform init
```

Edit your configuration. The included Ubuntu settings are examples, not restrictions. To use an explicit AMI:

```hcl
ami_id            = "ami-REPLACE_WITH_REAL_ID"
ami_ssm_parameter = null
ami_owners        = ["REPLACE_WITH_TRUSTED_OWNER"]
```

Alternatively supply an SSM parameter that contains a regional AMI ID. Set **exactly one** source. The chosen instance type must support the AMI architecture. Set architecture to null to infer it.

For Linux password mode, set the existing user appropriate for the image (e.g. ubuntu or ec2-user), and set allowed_ssh_cidr to your own trusted public IPv4/32.

```bash
openssl passwd -6
terraform validate
terraform plan -out=tfplan
terraform show tfplan
terraform apply tfplan
terraform output -raw ssh_command
```

Paste the generated hash at the plan prompt. Use the original password for SSH. Verify the host key before login; wait for Cloud-init to finish. You may instead provide the same hash through TF_VAR_ssh_password_hash. Never use plaintext in configuration.

For Amazon Linux 2023 see `examples/amazon-linux.tfvars.example`. For other AMIs see `examples/custom-os.tfvars.example`. Copy a chosen example into terraform.tfvars, replace placeholders and adjust the region, architecture, hardware and access settings.

In custom mode set `ssh_password_hash = null` explicitly (Terraform cannot conditionally prompt for a required input), `bootstrap_mode = "custom"`, and optionally supply `custom_init_file` using the format accepted by that AMI. No built-in Linux bootstrap runs. Configure additional TCP/UDP ingress, key_name or other OS-specific access as appropriate.

## Architecture

```mermaid
flowchart TD
  A[terraform.tfvars] --> B[Terraform Core]
  B --> C[AMI ID or SSM lookup]
  C --> D[AMI and instance architecture validation]
  B --> E{Bootstrap mode}
  E -->|linux-password| F[Cloud-init multipart payload]
  E -->|custom| G[Raw user data or none]
  D --> H[EC2 and security group]
  F --> H
  G --> H
  H --> I[AMI boot and OS-specific initialization]
```

## Destroy

Use the original configuration and same working directory:

```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan
```

If prompted, provide the same original password hash. This project supports manual teardown, not automatic TTL expiry.

## Security and operational scope

- Choose only trusted AMIs and scripts. Check ownership, architecture, region, launch permissions and image requirements; optionally constrain ami_owners.
- Restrict password-based SSH to one trusted public IP/32; 0.0.0.0/0 exposes it to the internet. Use a strong unique password. The built-in mode disables root and public-key SSH and allows only the selected existing user; it does not create users or grant sudo privileges.
- Terraform state and plans, EC2 user data and Cloud-init caches can contain the hash and other secrets. Protect them; do not commit them. Base64 and gzip are not encryption.
- IMDSv2 and encrypted EBS are enforced. No recovery role is created or key pair generated. Custom mode can attach a user-specified existing key. Some appliance, Windows, Marketplace or older AMIs have additional requirements; verify them before launch.
- Changing the AMI, user data or hash can replace the instance. Pin an AMI ID and keep the same hash for normal changes. Root EBS is deleted on termination. Use separate state directories for separate VMs; do not migrate the old Ubuntu-only project state blindly to this edition.
- The public IP can change after stop/start. A private subnet requires your own access path. AZ offerings are not a capacity guarantee. Compute, storage and public IPv4 can incur charges.
- Commit the reviewed .terraform.lock.hcl generated by terraform init. No lock file or credentials are shipped.
- Static source checks and Bash syntax checks were performed. Live Terraform provider validation and cross-distro AWS deployment have not been performed in the packaging environment.

## References

- https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/user-data.html
- https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2launch-v2.html
- https://developer.hashicorp.com/terraform
- https://cloudinit.readthedocs.io/
