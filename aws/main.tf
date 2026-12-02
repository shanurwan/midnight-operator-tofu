# One Midnight node host on AWS: EC2 plus a separate encrypted gp3 data volume, a security group
# that opens only Midnight p2p (30333), no SSH (Session Manager instead) and IMDSv2 only.
terraform {
  required_version = ">= 1.8"
  required_providers {
    aws = { source = "hashicorp/aws", version = ">= 5.60, < 7.0" }
  }
}

locals {
  # Preview is measured on a 12-day-old node (about 90 GB used: Postgres 38, node 32, cardano 17,
  # db-sync 2; cardano-node 3.8 GiB RSS). Preprod and Mainnet are estimates; check before relying on them.
  sizes = {
    preview = { instance_type = "m7i.xlarge", data_gb = 250, iops = 3000 }
    preprod = { instance_type = "m7i.xlarge", data_gb = 500, iops = 3000 }
    mainnet = { instance_type = "r7i.xlarge", data_gb = 2000, iops = 6000 }
  }
  size          = local.sizes[var.network]
  instance_type = coalesce(var.instance_type, local.size.instance_type)
  data_gb       = coalesce(var.data_volume_gb, local.size.data_gb)
  tags          = merge({ Name = var.name, "midnight:network" = var.network, "managed-by" = "opentofu" }, var.tags)
}

module "cloud_init" {
  source     = "../modules/cloud-init"
  network    = var.network
  kit_repo   = var.kit_repo
  kit_ref    = var.kit_ref
  monitoring = var.monitoring
}

data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

data "aws_subnet" "selected" {
  id = var.subnet_id
}

resource "aws_security_group" "node" {
  #checkov:skip=CKV_AWS_382:A p2p node dials Cardano and Midnight peers on arbitrary ports.
  name_prefix = "${var.name}-"
  description = "Midnight node: p2p in, everything out"
  vpc_id      = data.aws_subnet.selected.vpc_id
  tags        = local.tags

  ingress {
    description = "Midnight p2p"
    from_port   = 30333
    to_port     = 30333
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Cardano and Midnight peers, image pulls, package updates"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  lifecycle { create_before_destroy = true }
}

resource "aws_iam_role" "node" {
  name_prefix = "${var.name}-"
  tags        = local.tags
  assume_role_policy = jsonencode({
    Version   = "2012-10-17"
    Statement = [{ Effect = "Allow", Principal = { Service = "ec2.amazonaws.com" }, Action = "sts:AssumeRole" }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.node.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "node" {
  name_prefix = "${var.name}-"
  role        = aws_iam_role.node.name
}

resource "aws_instance" "node" {
  ami                    = data.aws_ssm_parameter.ubuntu.value
  instance_type          = local.instance_type
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [aws_security_group.node.id]
  iam_instance_profile   = aws_iam_instance_profile.node.name
  user_data              = module.cloud_init.user_data
  monitoring             = true
  ebs_optimized          = true
  tags                   = local.tags

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    http_endpoint               = "enabled"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 30
    encrypted   = true
    kms_key_id  = var.kms_key_id
  }

  lifecycle { ignore_changes = [ami, user_data] }
}

# Kept separate from the instance so the chain data survives an instance replacement.
resource "aws_ebs_volume" "data" {
  #checkov:skip=CKV_AWS_189:Encrypted with the AWS-managed key unless kms_key_id names a customer-managed key.
  availability_zone = data.aws_subnet.selected.availability_zone
  type              = "gp3"
  size              = local.data_gb
  iops              = local.size.iops
  throughput        = 250
  encrypted         = true
  kms_key_id        = var.kms_key_id
  tags              = merge(local.tags, { Name = "${var.name}-data" })
}

resource "aws_volume_attachment" "data" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.data.id
  instance_id = aws_instance.node.id
}
