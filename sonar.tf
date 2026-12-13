resource "aws_instance" "mySonarInstance" {
  ami                    = "ami-0ee23bfc74a881de5"
  key_name               = var.key_name
  instance_type          = "t3.micro"
  iam_instance_profile   = aws_iam_instance_profile.sonar_profile.name
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.sonar-sg-2022.id]

  monitoring    = true
  ebs_optimized = true

  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    encrypted = true
  }

  tags = {
    Name = "sonar_instance"
  }
}
resource "aws_security_group" "sonar-sg-2022" {
  name        = "security_sonar_group_2022"
  description = "Security group for Sonar"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "SonarQube administrator access"
    from_port   = 9000
    to_port     = 9000
    protocol    = "tcp"
    cidr_blocks = [var.allowed_admin_cidr]
  }

  ingress {
    description     = "Jenkins to SonarQube access"
    from_port       = 9000
    to_port         = 9000
    protocol        = "tcp"
    security_groups = [aws_security_group.jenkins-sg-2022.id]
  }

  ingress {
    description = "Authorized SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_admin_cidr]
  }

  egress {
    description = "Outbound HTTPS traffic"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Outbound HTTP for package updates"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "security_sonar"
  }
}
# Create Elastic IP address for Sonar instance
resource "aws_eip" "mySonarInstance" {
  domain   = "vpc"
  instance = aws_instance.mySonarInstance.id
  tags = {
    Name = "sonar_elastic_ip"
  }
}
