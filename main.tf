terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = "us-east-1" 
}
# This creates a Security Group (The Firewall)
resource "aws_security_group" "tf_web_sg" {
  name        = "terraform-web-sg"
  description = "Allow HTTP and SSH traffic"

  # Rule 1: Allow SSH (Port 22) so we can talk to the server
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Rule 2: Allow HTTP (Port 80) so the world can see our site
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Rule 3: Allow the server to talk to the internet (Outbound)
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # "-1" means ALL protocols
    cidr_blocks = ["0.0.0.0/0"]
  }
}

data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Official Canonical (Ubuntu) ID

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}


resource "aws_instance" "my_automated_server" {
  ami           = data.aws_ami.ubuntu.id # Ensures latest ami for (Ubuntu 24.04)
  instance_type = "t3.micro"
# The Automation Script
  user_data = <<-EOF
              #!/bin/bash
              sudo apt update -y
              sudo apt install docker.io -y
              sudo systemctl start docker
              sudo usermod -aG docker ubuntu
              # Pulling your specific image from GitHub
              sudo docker run -d -p 80:80 ghcr.io/riskirishiii/my-devops-ascent:latest
              EOF

  tags = {
    Name = "Terraform-Virginia-Server"
  }  
  # This line "links" the server to the firewall you just built
  vpc_security_group_ids = [aws_security_group.tf_web_sg.id]

}
# This will print your Public IP to the terminal so you don't have to look it up!
output "public_ip" {
  value = aws_instance.my_automated_server.public_ip
}
