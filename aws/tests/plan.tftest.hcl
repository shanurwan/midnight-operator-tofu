# Plan-time checks with a mocked AWS provider: no account needed.
mock_provider "aws" {
  mock_data "aws_subnet" {
    defaults = { vpc_id = "vpc-0123", availability_zone = "eu-west-1a" }
  }
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }
}

variables {
  subnet_id = "subnet-0123"
  kit_ref   = "main"
}

run "only_p2p_is_reachable" {
  command = plan
  assert {
    condition     = length(aws_security_group.node.ingress) == 1
    error_message = "the security group must have exactly one ingress rule"
  }
  assert {
    condition     = one(aws_security_group.node.ingress).from_port == 30333 && one(aws_security_group.node.ingress).to_port == 30333
    error_message = "the only ingress must be Midnight p2p on 30333"
  }
}

run "host_is_hardened" {
  command = plan
  assert {
    condition     = aws_instance.node.metadata_options[0].http_tokens == "required"
    error_message = "IMDSv2 must be required"
  }
  assert {
    condition     = aws_instance.node.root_block_device[0].encrypted && aws_ebs_volume.data.encrypted
    error_message = "root and data volumes must be encrypted"
  }
  assert {
    condition     = aws_iam_role_policy_attachment.ssm.policy_arn == "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    error_message = "access is through Session Manager, not SSH"
  }
}

run "preview_defaults_fit_the_measured_node" {
  command = plan
  assert {
    condition     = aws_instance.node.instance_type == "m7i.xlarge" && aws_ebs_volume.data.size == 250
    error_message = "preview should default to m7i.xlarge and 250 GB"
  }
}

run "mainnet_gets_more_memory_and_disk" {
  command = plan
  variables {
    network = "mainnet"
  }
  assert {
    condition     = aws_instance.node.instance_type == "r7i.xlarge" && aws_ebs_volume.data.size == 2000
    error_message = "mainnet should default to r7i.xlarge and 2000 GB"
  }
}

run "user_data_selects_the_network_and_monitoring" {
  command = plan
  variables {
    network = "preprod"
  }
  assert {
    condition     = strcontains(module.cloud_init.provision_script, "CFG_PRESET=preprod")
    error_message = "the provisioning script must set the preprod preset"
  }
  assert {
    condition     = strcontains(module.cloud_init.provision_script, "compose-monitoring.yml")
    error_message = "monitoring is on by default"
  }
}

run "unknown_network_is_rejected" {
  command = plan
  variables {
    network = "testnet-02"
  }
  expect_failures = [var.network]
}
