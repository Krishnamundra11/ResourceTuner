data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_ami" "ubuntu_24_04" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# ------------------------------------------------------------------------------
# Security Groups
# ------------------------------------------------------------------------------

resource "aws_security_group" "proxy" {
  name        = "${var.project_name}-proxy-sg"
  description = "Public HTTP access to HAProxy and restricted SSH / HAProxy stats access"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "Public HTTP traffic to ResourceTuner via HAProxy"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HAProxy live failover statistics dashboard"
    from_port   = 8404
    to_port     = 8404
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  ingress {
    description = "SSH administration"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-proxy-sg"
    Project = var.project_name
  }
}

resource "aws_security_group" "app_nodes" {
  name        = "${var.project_name}-app-nodes-sg"
  description = "Backend ResourceTuner nodes: port 8000 allowed only from HAProxy SG"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description     = "Dashboard & SSE traffic exclusively from HAProxy"
    from_port       = 8000
    to_port         = 8000
    protocol        = "tcp"
    security_groups = [aws_security_group.proxy.id]
  }

  ingress {
    description = "SSH for GitHub Actions CI/CD deployment and administration"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name    = "${var.project_name}-app-nodes-sg"
    Project = var.project_name
  }
}

# ------------------------------------------------------------------------------
# ResourceTuner App Nodes (Index 0 = Primary, Index 1 = Failover Backup)
# ------------------------------------------------------------------------------

resource "aws_instance" "app_node" {
  count                  = 2
  ami                    = data.aws_ami.ubuntu_24_04.id
  instance_type          = var.app_instance_type
  key_name               = var.key_name
  subnet_id              = data.aws_subnets.default.ids[count.index % length(data.aws_subnets.default.ids)]
  vpc_security_group_ids = [aws_security_group.app_nodes.id]

  root_block_device {
    volume_type = "gp3"
    volume_size = 30
  }

  credit_specification {
    cpu_credits = "standard"
  }

  user_data = templatefile("${path.module}/templates/app_userdata.sh.tftpl", {
    repo_url = var.repo_url
    branch   = var.branch
    node_id  = count.index + 1
  })

  tags = {
    Name    = "${var.project_name}-node-${count.index + 1}"
    Role    = count.index == 0 ? "primary" : "backup"
    Project = var.project_name
  }
}

# ------------------------------------------------------------------------------
# HAProxy Active-Passive Failover Proxy
# ------------------------------------------------------------------------------

resource "aws_instance" "proxy" {
  ami                    = data.aws_ami.ubuntu_24_04.id
  instance_type          = var.proxy_instance_type
  key_name               = var.key_name
  subnet_id              = data.aws_subnets.default.ids[0]
  vpc_security_group_ids = [aws_security_group.proxy.id]

  depends_on = [aws_instance.app_node]

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
  }

  credit_specification {
    cpu_credits = "standard"
  }

  user_data = templatefile("${path.module}/templates/haproxy_userdata.sh.tftpl", {
    node1_ip = aws_instance.app_node[0].private_ip
    node2_ip = aws_instance.app_node[1].private_ip
  })

  tags = {
    Name    = "${var.project_name}-haproxy"
    Role    = "load-balancer"
    Project = var.project_name
  }
}
