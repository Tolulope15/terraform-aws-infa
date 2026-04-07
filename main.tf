terraform {
    required_version = ">= 1.14.7"
    required_providers {
      aws = {
        source = "hashicorp/aws"
        version = "6.38.0"
      }
    }
}

provider "aws" {
    region = "us-east-1"
}

resource "aws_vpc" "techcorp" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "techcorp-vpc"
  }
}

resource "aws_subnet" "public1" {
  vpc_id            = aws_vpc.techcorp.id
  cidr_block        = "10.0.1.0/24"
  availability_zone = "us-east-1a"
}

resource "aws_subnet" "public2" {
  vpc_id            = aws_vpc.techcorp.id
  cidr_block        = "10.0.2.0/24"
  availability_zone = "us-east-1b"
}

resource "aws_subnet" "private1" {
  vpc_id            = aws_vpc.techcorp.id
  cidr_block        = "10.0.3.0/24"
  availability_zone = "us-east-1a"
}

resource "aws_subnet" "private2" {
  vpc_id            = aws_vpc.techcorp.id
  cidr_block        = "10.0.4.0/24"
  availability_zone = "us-east-1b"
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.techcorp.id
}


resource "aws_eip" "nat1" {}
resource "aws_eip" "nat2" {}

resource "aws_nat_gateway" "nat1" {
  subnet_id     = aws_subnet.public1.id
  allocation_id = aws_eip.nat1.id
}

resource "aws_nat_gateway" "nat2" {
  subnet_id     = aws_subnet.public2.id
  allocation_id = aws_eip.nat2.id
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.techcorp.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }
}

resource "aws_route_table" "private1" {
  vpc_id = aws_vpc.techcorp.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat1.id
  }
}

resource "aws_route_table" "private2" {
  vpc_id = aws_vpc.techcorp.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat2.id
  }
}

resource "aws_security_group" "bastion_sg" {
  vpc_id = aws_vpc.techcorp.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }
}

resource "aws_security_group" "web_sg" {
  vpc_id = aws_vpc.techcorp.id

  ingress {
    from_port = 80
    to_port   = 80
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port = 443
    to_port   = 443
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port       = 22
    to_port         = 22
    protocol = "tcp"
    security_groups = [aws_security_group.bastion_sg.id]
  }
}

resource "aws_security_group" "db_sg" {
  vpc_id = aws_vpc.techcorp.id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol = "tcp"
    security_groups = [aws_security_group.web_sg.id]
  }

 ingress {
  from_port   = 22
  to_port     = 22
  protocol    = "tcp"
  cidr_blocks = ["${var.my_ip}/32"]
}
}

resource "aws_instance" "bastion" {
  ami           = "ami-0c02fb55956c7d316"
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.public1.id
  key_name      = var.key_name

  associate_public_ip_address = true
  vpc_security_group_ids = [aws_security_group.bastion_sg.id]
}


resource "aws_instance" "web1" {
  ami           = "ami-0c02fb55956c7d316"
  instance_type = var.instance_type_web
  subnet_id     = aws_subnet.private1.id

  user_data = file("user_data/web_server_setup.sh")

  vpc_security_group_ids = [aws_security_group.web_sg.id]
}

resource "aws_instance" "web2" {
  ami           = "ami-0c02fb55956c7d316"
  instance_type = var.instance_type_web
  subnet_id     = aws_subnet.private2.id

  user_data = file("user_data/web_server_setup.sh")

  vpc_security_group_ids = [aws_security_group.web_sg.id]
}

resource "aws_instance" "db" {
  ami           = "ami-0c02fb55956c7d316"
  instance_type = var.instance_type_db
  subnet_id     = aws_subnet.private1.id

  user_data = file("user_data/db_server_setup.sh")

  vpc_security_group_ids = [aws_security_group.db_sg.id]
}

resource "aws_lb" "alb" {
  name               = "techcorp-alb"
  subnets            = [aws_subnet.public1.id, aws_subnet.public2.id]
}


resource "aws_lb_target_group" "tg" {
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.techcorp.id
}


resource "aws_lb_target_group_attachment" "web1" {
  target_group_arn = aws_lb_target_group.tg.arn
  target_id        = aws_instance.web1.id
}

resource "aws_lb_listener" "listener" {
  load_balancer_arn = aws_lb.alb.arn
  port              = 80

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tg.arn
  }
}

