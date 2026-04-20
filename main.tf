provider "aws" {
  region = "us-east-1"
}

terraform {
  backend "s3" {
    bucket         = "otms-dev-state7864582"
    key            = "env/dev/backend/instances/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-lock"
  }
}

# Fetch VPC
data "aws_vpc" "selected" {
  filter {
    name   = "tag:Name"
    values = ["OTMS-vpc"]
  }
}

# Fetch Subnet
data "aws_subnets" "available" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.selected.id]
  }

  filter {
    name   = "tag:Name"
    values = ["private-subnet-2"]
  }
}

# Fetch Key Pair (correct way)
data "aws_key_pair" "selected" {
  key_name = "my-terraform-key"  
}

# Security Group (you missed this)
resource "aws_security_group" "ec2_sg" {
  name   = "ec2-sg"
  vpc_id = data.aws_vpc.selected.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] 
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Variables
variable "ami_id" {
  default = "ami-0b73ce37f347c345b"
}

variable "instance_type" {
  default = "t3.small"
}

# EC2 Instance
resource "aws_instance" "my_ec2" {
  ami           = var.ami_id
  instance_type = var.instance_type

  subnet_id = data.aws_subnets.available.ids[0]

  vpc_security_group_ids = [aws_security_group.ec2_sg.id]

  key_name = data.aws_key_pair.selected.key_name

  tags = {
    Name = "MyTerraformEC2"
  }
}
output "vpc_id" {
  description = "VPC ID being used"
  value       = data.aws_vpc.selected.id
}

output "subnet_ids" {
  description = "List of subnet IDs"
  value       = data.aws_subnets.available.ids
}

output "instance_id" {
  description = "EC2 Instance ID"
  value       = aws_instance.my_ec2.id
}