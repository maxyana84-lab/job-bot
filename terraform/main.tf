# One small EC2 host that runs the bot container 24/7.
# No inbound ports: the bot long-polls Telegram, and admin/deploys go through SSM.

data "aws_caller_identity" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_security_group" "bot" {
  name        = "job-bot"
  description = "job-bot host: egress only"
  vpc_id      = data.aws_vpc.default.id

  egress {
    description      = "Telegram, job boards, ghcr.io, AWS APIs"
    from_port        = 0
    to_port          = 0
    protocol         = "-1"
    cidr_blocks      = ["0.0.0.0/0"]
    ipv6_cidr_blocks = ["::/0"]
  }
}

# --- Instance role: SSM agent + read the bot's own parameters ---

data "aws_iam_policy_document" "ec2_assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "bot" {
  name               = "job-bot-host"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume.json
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  role       = aws_iam_role.bot.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

data "aws_iam_policy_document" "bot_params" {
  statement {
    actions   = ["ssm:GetParameter", "ssm:GetParameters"]
    resources = ["arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.ssm_prefix}/*"]
  }
}

resource "aws_iam_role_policy" "bot_params" {
  name   = "read-job-bot-params"
  role   = aws_iam_role.bot.id
  policy = data.aws_iam_policy_document.bot_params.json
}

resource "aws_iam_instance_profile" "bot" {
  name = "job-bot-host"
  role = aws_iam_role.bot.name
}

# --- The host ---

resource "aws_instance" "bot" {
  ami                         = data.aws_ssm_parameter.al2023.value
  instance_type               = var.instance_type
  iam_instance_profile        = aws_iam_instance_profile.bot.name
  vpc_security_group_ids      = [aws_security_group.bot.id]
  associate_public_ip_address = true # egress without a NAT gateway

  user_data = templatefile("${path.module}/user_data.sh.tftpl", {
    region     = var.aws_region
    image      = var.image
    ssm_prefix = var.ssm_prefix
  })

  metadata_options {
    http_tokens   = "required" # IMDSv2 only
    http_endpoint = "enabled"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 30 # AL2023 AMI minimum; inside the 30 GB free-tier EBS allowance
    encrypted   = true
  }

  credit_specification {
    cpu_credits = "standard" # never bill for burst credits
  }

  lifecycle {
    # A newer AMI or edited user data must not silently recreate the host and wipe the SQLite volume.
    ignore_changes = [ami, user_data]
  }

  tags = {
    Name = "job-bot"
    App  = "job-bot"
  }
}
