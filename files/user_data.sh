#!/bin/bash
set -euxo pipefail

dnf install -y docker
systemctl enable --now docker

TOKEN=$(curl -sS -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
AZ=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)
ID=$(curl -sS -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)

mkdir -p /opt/site /opt/nginx
curl -fsSL "https://raw.githubusercontent.com/adwait888-coder/scaling-guide/44c7f84c5980e21310df6e7f0d44ceb8040f7f1a/files/index.html" -o /opt/site/index.html
sed -i "s/__AZ__/$AZ/g; s/__INSTANCE_ID__/$ID/g" /opt/site/index.html

cat > /opt/nginx/default.conf <<'CONF'
server {
    listen 80;
    server_name _;
    root /usr/share/nginx/html;
    index index.html;
    add_header Cache-Control "no-store" always;
    location / {
        try_files $uri $uri/ =404;
    }
}
CONF

docker run -d --name web --restart always -p 80:80 \
  -v /opt/site:/usr/share/nginx/html:ro \
  -v /opt/nginx/default.conf:/etc/nginx/conf.d/default.conf:ro \
  nginx:1.27
