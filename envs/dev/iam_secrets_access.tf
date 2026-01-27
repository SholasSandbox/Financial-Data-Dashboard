data "aws_iam_policy_document" "app_read_db_secret" {
  statement {
    sid       = "ReadDbSecret"
    effect    = "Allow"
    actions   = ["secretsmanager:GetSecretValue", "secretsmanager:DescribeSecret"]
    resources = [data.aws_secretsmanager_secret.db_creds.arn]
  }
}

resource "aws_iam_policy" "app_read_db_secret" {
  name   = "${local.name}-read-db-secret"
  policy = data.aws_iam_policy_document.app_read_db_secret.json
}

resource "aws_iam_role_policy_attachment" "attach_app_read_db_secret" {
  # Attach to the role used by the app/SSM instance profile
  role       = aws_iam_role.ssm_ec2_role.name
  policy_arn = aws_iam_policy.app_read_db_secret.arn
}
