data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "app" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.ec2.id]
  key_name               = var.key_pair_name

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  # Java 25（バックエンド）と Node.js 20（フロントエンド配信）をインストール
  user_data = <<-EOF
    #!/bin/bash
    dnf update -y
    dnf clean all
    dnf install -y java-25-amazon-corretto-headless nodejs20
    mkdir -p /opt/app/backend
    mkdir -p /opt/app/frontend
    chown -R ec2-user:ec2-user /opt/app
  EOF

  tags = { Name = "${var.project_name}-app" }
}

# 再起動しても IP が変わらないように Elastic IP を割り当てる
resource "aws_eip" "app" {
  instance = aws_instance.app.id
  domain   = "vpc"
  tags     = { Name = "${var.project_name}-eip" }
}
