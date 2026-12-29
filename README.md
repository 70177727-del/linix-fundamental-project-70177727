# Linux Fundamentals Semester Project — Jahangir Hassan

**Project:** Deploy and Harden Your Portfolio Website on AWS

This repository contains a four-page static portfolio, an Nginx Docker image, three Bash automation scripts, and deployment/security instructions. The website is intended to run on Ubuntu Server LTS EC2.

## Repository structure

```text
linux-fundamentals-project-70177727/
├── site/ (index.html, about.html, projects.html, contact.html, style.css, health.txt)
├── scripts/ (deploy.sh, healthcheck.sh, backup.sh)
├── evidence/ (add genuine screenshots and command outputs here)
├── logs/ (created by healthcheck.sh)
├── Dockerfile
├── .dockerignore
├── .gitignore
└── README.md
```

## Run locally with Docker

```bash
docker build -t mysite:1.0 .
docker run -d --name portfolio-site --restart unless-stopped -p 80:80 mysite:1.0
docker ps
curl -i http://localhost/health.txt
```

Open `http://localhost` in a browser. To stop/remove: `docker stop portfolio-site && docker rm portfolio-site`.

## EC2 deployment (Ubuntu)

1. Launch an Ubuntu Server LTS EC2 instance using a free-tier-eligible size after checking current AWS terms. Create a key pair and save the `.pem` file privately.
2. Security group inbound rules: SSH TCP 22 from **your current public IP/32 only** and HTTP TCP 80 from `0.0.0.0/0` (and `::/0` only if IPv6 is configured). Do not add other inbound ports.
3. On your own computer: `chmod 400 key.pem` then `ssh -i key.pem ubuntu@PUBLIC_IP`. Never upload the key.
4. Install tools: `sudo apt update && sudo apt upgrade -y`; `sudo apt install -y docker.io curl git`; `sudo systemctl enable --now docker`; `sudo usermod -aG docker "$USER"`. Log out and reconnect before using Docker without sudo.
5. Copy this repository to the server using a secure method (for example `scp -i key.pem -r linux-fundamentals-project-70177727 ubuntu@PUBLIC_IP:~/`). Then run `cd ~/linux-fundamentals-project-70177727 && ./scripts/deploy.sh`.
6. Verify `docker ps`, `curl -I http://localhost`, `curl http://localhost/health.txt`, and open `http://PUBLIC_IP` from another device.

## Server hardening (perform carefully)

**A. Updates and automatic security updates**
```bash
sudo apt update && sudo apt full-upgrade -y
sudo apt install -y unattended-upgrades
sudo dpkg-reconfigure -plow unattended-upgrades
cat /etc/apt/apt.conf.d/20auto-upgrades
apt list --upgradable
```

**B. SSH keys only — do not lock yourself out**
First open a second SSH session and prove key login works. Then configure `/etc/ssh/sshd_config` (or a valid file in `sshd_config.d`) with `PermitRootLogin no` and `PasswordAuthentication no`. Validate before reload:
```bash
sudo sshd -t
sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'
sudo systemctl reload ssh
```
Keep the original session open until the new key-only session succeeds.

**C. UFW firewall** — allow SSH before enabling it:
```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw enable
sudo ufw status verbose
```

**D. Listening ports and Docker**
```bash
sudo ss -tulpn
docker ps
```
Only required services should listen publicly. Docker-published ports can bypass UFW rules; publish only `-p 80:80` and control exposure with the EC2 security group too.

**E. Unneeded packages/services**
```bash
systemctl list-units --type=service --state=running
systemctl list-unit-files --type=service
```
Inspect each candidate first. Remove only software you know is unnecessary (`sudo apt remove PACKAGE`) and disable only an identified unused service (`sudo systemctl disable --now SERVICE`). Record the exact service/package and reason; do not disable SSH, Docker, networking or required system services.

**F. Failed SSH login monitoring**
```bash
sudo journalctl -u ssh --since '24 hours ago' | grep -Ei 'failed password|invalid user|authentication failure'
sudo journalctl -u ssh --since '24 hours ago' | grep -Ei 'failed password|invalid user' | awk '{print $(NF-3)}' | sort | uniq -c | sort -nr
```
If `/var/log/auth.log` exists, it can also be inspected with grep/awk/sort/uniq. Review the actual log format before interpreting source addresses.

**G. Least privilege and secret checks**
```bash
chmod 400 /path/to/key.pem
chmod 750 scripts/*.sh
ls -l scripts/ /path/to/key.pem
cat .gitignore
cat .dockerignore
git status --short
```
Never commit `.pem`, passwords, access keys or `.env` secrets.

**H. Lynis audit**
```bash
sudo apt install -y lynis
sudo lynis audit system
```
Save the report and apply at least one relevant suggestion from the actual audit, then record the change and rerun the audit. Do not claim an improvement without evidence.

## Scripts and cron

```bash
chmod 750 scripts/*.sh
./scripts/healthcheck.sh
./scripts/backup.sh
./scripts/deploy.sh
echo $?
```
The deploy script accepts optional image and container names: `./scripts/deploy.sh mysite:1.0 portfolio-site`. To test a failure, stop the container (`docker stop portfolio-site`), run the health check and inspect `echo $?` (expected non-zero), then redeploy.

Set cron using `crontab -e` (replace `ubuntu` with the actual Linux username and use the actual absolute repository path):
```cron
*/5 * * * * /home/ubuntu/linux-fundamentals-project-70177727/scripts/healthcheck.sh >> /home/ubuntu/linux-fundamentals-project-70177727/logs/cron-health.log 2>&1
0 2 * * * /home/ubuntu/linux-fundamentals-project-70177727/scripts/backup.sh >> /home/ubuntu/linux-fundamentals-project-70177727/logs/cron-backup.log 2>&1
```
Create the log folder first: `mkdir -p ~/linux-fundamentals-project-70177727/logs`. Verify with `crontab -l`, inspect logs, and check `ls -lh ~/backups`.

## Git history (make genuine commits as work is completed)

```bash
git init
git add site Dockerfile .dockerignore .gitignore scripts README.md
git commit -m "Create portfolio website pages and styling"
git add Dockerfile .dockerignore && git commit -m "Add nginx Docker configuration"
git add scripts && git commit -m "Add deployment health and backup scripts"
git add README.md && git commit -m "Document deployment and hardening steps"
git add evidence && git commit -m "Add deployment and security evidence"
git log --oneline
git status
```
These are example commit messages; create commits as you actually complete each stage. Create a GitHub repository named `linux-fundamentals-project-70177727`, add it as `origin`, and push only after checking that no secrets are present.

## Evidence to collect

Save genuine screenshots/outputs in `evidence/`: EC2 instance and security group, SSH connection and key permissions (hide sensitive paths/details as needed), Docker build/images/ps/curl, website in browser, all eight hardening checks, script test runs including failed exit code, cron list and logs, backup listing, Lynis audit and applied suggestion, `git log --oneline`, `git status`, and repository page. Do not fabricate outputs or screenshots.

## Important

This package supplies the project files and repeatable instructions. AWS deployment, real command outputs, screenshots, GitHub URL and public IP must be produced from your own account/server; they cannot be truthfully pre-filled. Stop the EC2 instance when not needed and terminate it after viva, after saving evidence.
