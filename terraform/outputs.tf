output "public_ip" {
  description = "EC2 の Elastic IP"
  value       = aws_eip.app.public_ip
}

output "ssh_command" {
  description = "SSH 接続コマンド"
  value       = "ssh -i task-management-key.pem ec2-user@${aws_eip.app.public_ip}"
}

output "app_url" {
  description = "アプリの URL（nginx 設定後）"
  value       = "http://${aws_eip.app.public_ip}"
}

output "rds_endpoint" {
  description = "RDS の接続エンドポイント"
  value       = aws_db_instance.main.endpoint
}

output "rds_connect_command" {
  description = "EC2 から RDS に接続するコマンド"
  value       = "psql -h ${aws_db_instance.main.address} -U ${var.db_username} -d ${var.db_name}"
}
