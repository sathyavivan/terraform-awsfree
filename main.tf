terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.0"
    }
  }
}

provider "aws" {}

# 1. Generate a new RSA private key
resource "tls_private_key" "windows_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# 2. Register the public key in AWS
resource "aws_key_pair" "generated_key" {
  key_name   = "windows-2019-core-key"
  public_key = tls_private_key.windows_key.public_key_openssh
}

# 3. Save the private key locally as a .pem file
resource "local_file" "private_key_pem" {
  content         = tls_private_key.windows_key.private_key_pem
  filename        = "${path.module}/windows-2019-core-key.pem"
  file_permission = "0400"
}

# Security Group to allow RDP access
resource "aws_security_group" "windows_rdp_sg" {
  name        = "windows-2019-core-rdp-sg"
  description = "Allow RDP inbound traffic"

  ingress {
    description = "RDP from anywhere (restrict to your IP in production)"
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name  = "windows-2019-base-sg"
    Owner = "sathya"
  }
}

# EC2 Instance (Free Tier Eligible)
# EC2 Instance (Free Tier Eligible)
resource "aws_instance" "windows_2019_Base" {
  ami                    = "ami-0e58a424890ecfd93"
  instance_type          = "t3.micro" # Updated from t2.micro
  vpc_security_group_ids = [aws_security_group.windows_rdp_sg.id]
  key_name               = aws_key_pair.generated_key.key_name

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  tags = {
    Name  = "Windows-2019-Datacenter-Base"
    Owner = "sathya"
  }
}


output "instance_id" {
  value = aws_instance.windows_2019_Base.id
}

output "public_ip" {
  value = aws_instance.windows_2019_Base.public_ip
}
