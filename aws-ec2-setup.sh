#!/bin/bash
# Run on a fresh Ubuntu 22.04/24.04 EC2 instance (or paste as EC2 "User data").
# Installs Docker + Jenkins. Jenkins is moved to port 9090 because
# the web app container needs port 8080.
set -e

apt-get update -y
apt-get install -y ca-certificates curl gnupg git fontconfig openjdk-21-jre

# ---- Docker ----
apt-get install -y docker.io
systemctl enable --now docker

# ---- Jenkins ----
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key \
  -o /usr/share/keyrings/jenkins-keyring.asc
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  > /etc/apt/sources.list.d/jenkins.list
apt-get update -y
apt-get install -y jenkins

# Move Jenkins UI from 8080 -> 9090 (app uses 8080)
mkdir -p /etc/systemd/system/jenkins.service.d
cat > /etc/systemd/system/jenkins.service.d/override.conf <<'CONF'
[Service]
Environment="JENKINS_PORT=9090"
CONF

# Let Jenkins run docker commands
usermod -aG docker jenkins

systemctl daemon-reload
systemctl enable jenkins
systemctl restart jenkins

echo "Jenkins initial admin password:"
cat /var/lib/jenkins/secrets/initialAdminPassword
