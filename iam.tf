# EC2 trust policy
data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

# Jenkins IAM role
resource "aws_iam_role" "jenkins_role" {
  name               = "devsecops-jenkins-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

# Jenkins instance profile
resource "aws_iam_instance_profile" "jenkins_profile" {
  name = "devsecops-jenkins-profile"
  role = aws_iam_role.jenkins_role.name
}

# SonarQube IAM role
resource "aws_iam_role" "sonar_role" {
  name               = "devsecops-sonar-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

# SonarQube instance profile
resource "aws_iam_instance_profile" "sonar_profile" {
  name = "devsecops-sonar-profile"
  role = aws_iam_role.sonar_role.name
}
