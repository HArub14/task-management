variable "aws_region" {
  default = "ap-northeast-1"
}

variable "project_name" {
  default = "task-management"
}

variable "key_pair_name" {
  description = "EC2 SSH 接続用のキーペア名（AWS 上に作成済みのもの）"
}

variable "my_ip" {
  description = "アクセスを許可する自分の IP（CIDR 形式 例: 203.0.113.1/32）。IP が変わったら terraform apply で更新する"
}

variable "db_username" {
  description = "RDS の管理者ユーザー名"
  default     = "taskadmin"
}

variable "db_password" {
  description = "RDS の管理者パスワード"
  sensitive   = true
}

variable "db_name" {
  description = "RDS のデータベース名"
  default     = "taskmanagement"
}
