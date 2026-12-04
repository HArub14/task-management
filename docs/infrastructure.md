# インフラ構成

> 技術スタック → [tech-stack.md](tech-stack.md)

---

## AWS 構成図

```
                          ┌─────────────────────────────────────────────────┐
                          │  AWS ap-northeast-1（東京）                      │
                          │                                                 │
                          │  ┌──────────────────────────────────────────┐  │
                          │  │  VPC (10.0.0.0/16)                       │  │
                          │  │                                          │  │
                          │  │  ┌───────────────────────────────────┐  │  │
                          │  │  │  Public Subnet (10.0.1.0/24)      │  │  │
                          │  │  │                                   │  │  │
インターネット  ──── IGW ──────│──│── Elastic IP                       │  │  │
                          │  │  │       │                           │  │  │
                          │  │  │       ▼                           │  │  │
                          │  │  │  ┌─────────────────────────────┐  │  │  │
                          │  │  │  │  EC2 (t2.micro)             │  │  │  │
                          │  │  │  │  Amazon Linux 2023          │  │  │  │
                          │  │  │  │                             │  │  │  │
                          │  │  │  │  Nginx (port 80)            │  │  │  │
                          │  │  │  │    /api/* → :8080           │  │  │  │
                          │  │  │  │    /     → dist/            │  │  │  │
                          │  │  │  │                             │  │  │  │
                          │  │  │  │  Spring Boot (port 8080)    │  │  │  │
                          │  │  │  │  systemd サービス           │  │  │  │
                          │  │  │  │                             │  │  │  │
                          │  │  │  │  React SPA (dist/)          │  │  │  │
                          │  │  │  └──────────────┬──────────────┘  │  │  │
                          │  │  └─────────────────│─────────────────┘  │  │
                          │  │                    │ JDBC (port 5432)   │  │
                          │  │  ┌─────────────────│─────────────────┐  │  │
                          │  │  │  Private Subnets │                 │  │  │
                          │  │  │  (10.0.2.0/24,  │  10.0.3.0/24)  │  │  │
                          │  │  │                 ▼                 │  │  │
                          │  │  │  ┌──────────────────────────────┐ │  │  │
                          │  │  │  │  RDS PostgreSQL 16           │ │  │  │
                          │  │  │  │  (db.t3.micro)               │ │  │  │
                          │  │  │  └──────────────────────────────┘ │  │  │
                          │  │  └───────────────────────────────────┘  │  │
                          │  └──────────────────────────────────────────┘  │
                          └─────────────────────────────────────────────────┘
```

---

## コンポーネント概要

| コンポーネント | サービス | 役割 |
|--------------|---------|------|
| EC2 | t2.micro / Amazon Linux 2023 | アプリサーバー（Nginx + Spring Boot + React） |
| Elastic IP | — | EC2 への固定パブリック IP |
| RDS | db.t3.micro / PostgreSQL 16 | データベース（プライベートサブネット） |
| VPC | — | ネットワーク分離 |
| Security Group (EC2) | — | HTTP (80) のみ外部公開 |
| Security Group (RDS) | — | EC2 からのみ DB 接続を許可 |

---

## ネットワーク構成

| リソース | CIDR / 設定 | 備考 |
|---------|-------------|------|
| VPC | 10.0.0.0/16 | — |
| Public Subnet | 10.0.1.0/24 | EC2 配置 |
| Private Subnet 1 | 10.0.2.0/24 | RDS 配置 (AZ-a) |
| Private Subnet 2 | 10.0.3.0/24 | RDS サブネットグループ用 (AZ-c) |

---

## セキュリティグループ

### EC2 セキュリティグループ

| 方向 | ポート | 送信元 | 用途 |
|------|--------|--------|------|
| Inbound | 22 (SSH) | 管理者 IP のみ | SSH アクセス |
| Inbound | 80 (HTTP) | 0.0.0.0/0 | Web アクセス |
| Outbound | すべて | 0.0.0.0/0 | — |

### RDS セキュリティグループ

| 方向 | ポート | 送信元 | 用途 |
|------|--------|--------|------|
| Inbound | 5432 (PostgreSQL) | EC2 セキュリティグループ | EC2 からのみ接続許可 |

---

## EC2 上のアプリ配置

```
/opt/app/
├── backend/
│   └── task-management-*.jar     # Spring Boot JAR
└── frontend/
    ├── index.html
    └── assets/                   # Vite ビルド成果物
```

### Spring Boot（systemd サービス）

- サービス名: `taskmanagement.service`
- 起動コマンド: `java -jar /opt/app/backend/task-management-*.jar`
- DB 接続情報は環境変数 (`DB_URL`, `DB_USERNAME`, `DB_PASSWORD`) で注入

### Nginx 設定概要

```nginx
server {
    listen 80;
    root /opt/app/frontend;

    location /api {
        proxy_pass http://localhost:8080;
    }

    location / {
        try_files $uri $uri/ /index.html;  # SPA ルーティング対応
    }
}
```

---

## Terraform ディレクトリ構成

```
terraform/
├── main.tf                    # プロバイダー・バージョン設定
├── variables.tf               # 変数定義
├── vpc.tf                     # VPC・サブネット・IGW・ルートテーブル
├── security_groups.tf         # EC2・RDS セキュリティグループ
├── ec2.tf                     # EC2 インスタンス・Elastic IP
├── rds.tf                     # RDS サブネットグループ・インスタンス
├── outputs.tf                 # 出力値（IP・接続文字列等）
├── terraform.tfvars.example   # 変数テンプレート（実値なし）
└── terraform.tfvars           # 実際の変数値（.gitignore 対象）
```

### 必要な変数（`terraform.tfvars` に記載）

| 変数名 | 説明 |
|--------|------|
| `key_pair_name` | EC2 SSH キーペア名 |
| `my_ip` | SSH / 管理アクセスを許可する IP（CIDR形式） |
| `db_password` | RDS 管理者パスワード |

---

## AWS フリーティア利用範囲

| サービス | スペック | フリーティア上限 |
|---------|---------|----------------|
| EC2 | t2.micro | 750 時間/月 |
| RDS | db.t3.micro | 750 時間/月 |
| EBS | 20GB (gp3) | 30GB/月 |

---

最終更新：2026-12-04
