provider "aws" {
  region = var.aws_region
}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "laravel_sg" {
  name        = "laravel12-docker-sg"
  description = "Allow HTTP and SSH"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "laravel12-docker-sg"
  }
}

resource "aws_instance" "laravel_app" {
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.default.ids[0]
  vpc_security_group_ids      = [aws_security_group.laravel_sg.id]
  associate_public_ip_address = true
  key_name                    = var.key_name

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
  }

  user_data = <<-EOF_SCRIPT
              #!/bin/bash
              set -eux
              dnf update -y
              dnf install -y docker git docker-compose-plugin
              systemctl enable docker
              systemctl start docker
              usermod -aG docker ec2-user
              mkdir -p /opt/laravel-app
              chown ec2-user:ec2-user /opt/laravel-app
              EOF_SCRIPT

  tags = {
    Name = "laravel12-docker-ec2"
  }
}

resource "null_resource" "deploy_app" {
  depends_on = [aws_instance.laravel_app]

  triggers = {
    app_checksum = sha256(join("", [
      for f in fileset("${path.module}/..", "**") : filesha256("${path.module}/../${f}")
      if !startswith(f, "vendor/") &&
      !startswith(f, "node_modules/") &&
      !startswith(f, ".git/") &&
      !startswith(f, "terraform/.terraform/") &&
      !startswith(f, "storage/logs/") &&
      !startswith(f, "storage/framework/cache/") &&
      !startswith(f, "storage/framework/sessions/") &&
      !startswith(f, "storage/framework/views/") &&
      !startswith(f, "bootstrap/cache/")
    ]))
  }

  connection {
    type        = "ssh"
    user        = "ec2-user"
    host        = aws_instance.laravel_app.public_ip
    private_key = file(var.private_key_path)
    timeout     = "10m"
  }

  provisioner "local-exec" {
    command = <<-EOF_CMD
      tar \
      --exclude='./vendor' \
      --exclude='./node_modules' \
      --exclude='./.git' \
      --exclude='./terraform/.terraform' \
      --exclude='./terraform/terraform.tfstate' \
      --exclude='./terraform/terraform.tfstate.backup' \
      --exclude='./storage/logs/*' \
      --exclude='./storage/framework/cache/*' \
      --exclude='./storage/framework/sessions/*' \
      --exclude='./storage/framework/views/*' \
      -czf ${path.module}/app.tar.gz -C ${path.module}/.. .
    EOF_CMD
  }

  provisioner "file" {
    source      = "${path.module}/app.tar.gz"
    destination = "/tmp/app.tar.gz"
  }

  provisioner "remote-exec" {
    inline = [
      "while ! command -v docker >/dev/null 2>&1; do sleep 5; done",
      "sudo rm -rf /opt/laravel-app/*",
      "sudo tar -xzf /tmp/app.tar.gz -C /opt/laravel-app",
      "sudo chown -R ec2-user:ec2-user /opt/laravel-app",
      "cd /opt/laravel-app && [ -f .env ] || cp .env.example .env",
      "cd /opt/laravel-app && sed -i 's|^APP_URL=.*|APP_URL=http://${aws_instance.laravel_app.public_dns}|' .env",
      "cd /opt/laravel-app && sudo docker compose down || true",
      "cd /opt/laravel-app && sudo docker compose up -d --build"
    ]
  }
}
